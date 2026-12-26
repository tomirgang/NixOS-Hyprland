# frame-update: update routine of host frame (alias nix_update).
#   1. flake inputs update (nixpkgs with security fixes, Home Manager, ...)
#   2. own packages in pkgs/ with nix-update (version, source and dependency
#      hashes from upstream)
#   3. build and switch with nh (shows the package diff, asks before switch)
#   4. commit flake.lock and pkgs/ (signed) and push to origin
#   5. hint when a new NixOS release is branched (release_hint)
#   6. vulnxscan of the running system, results in ~/.local/state/frame-update
# On a failed build or a declined switch flake.lock and pkgs/ are reset.
# Options: --no-push, --no-scan, --no-pkgs (skip step 2), --claude
# (pre-assessment of new findings)
set -euo pipefail

repo="${NH_FLAKE:-$HOME/git/nixos-config}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/frame-update"
whitelist="$repo/home/vulnxscan-whitelist.csv"
push=1
scan=1
pkgs=1
claude=0
for arg in "$@"; do
  case "$arg" in
    --no-push) push=0 ;;
    --no-scan) scan=0 ;;
    --no-pkgs) pkgs=0 ;;
    --claude) claude=1 ;;
    *) echo "usage: nix_update [--no-push] [--no-scan] [--no-pkgs] [--claude]" >&2; exit 2 ;;
  esac
done

# Own packages (packages.<system> in flake.nix, file pkgs/<name>.nix): name
# and nix-update version mode. Releases follow the newest stable tag; kwim and kwm
# have no usable releases and track their default branch (x.y.z-unstable-DATE).
# nix-update also rewrites cargoHash (lean-ctx) and zigDeps (kwim, kwm).
local_pkgs=(
  "lean-ctx stable"
  "markflowy stable"
  "vibe stable"
  "kwim branch"
  "kwm branch"
)

# A package that fails to update is reset and reported; the others go on, so
# one broken upstream release does not block the system update.
update_local_pkgs() {
  local entry name mode failed=()
  for entry in "${local_pkgs[@]}"; do
    read -r name mode <<< "$entry"
    echo "--> $name ($mode)"
    if ! nix-update --flake --version="$mode" "$name"; then
      git checkout -- "pkgs/$name.nix"
      failed+=("$name")
    fi
  done
  if [ "${#failed[@]}" -gt 0 ]; then
    echo "==> nix-update failed for: ${failed[*]} (left unchanged)" >&2
  fi
}

# vulnxscan (sbomnix) runs vulnix, grype and OSV on the runtime closure and
# applies the whitelist from the repo (no rebuild needed for new entries).
# vulnxscan-report keeps only confirmed findings (vulnix or OSV, or two
# scanners agree) and compares with the previous scan. Results stay in $state
# for manual analysis.
scan_system() {
  local tmp rc=0
  mkdir -p "$state"
  [ -f "$state/vulns.csv" ] && mv "$state/vulns.csv" "$state/vulns.prev.csv"
  tmp=$(mktemp -d)
  # vulnxscan writes intermediate files into the working directory
  (cd "$tmp" && vulnxscan /run/current-system --whitelist "$whitelist" \
    --out "$state/vulns.csv") > "$state/vulnxscan.log" 2>&1 || rc=$?
  rm -rf "$tmp"
  [ "$rc" -eq 0 ] || return "$rc"
  python3 -I "$VULNXSCAN_REPORT" report "$state/vulns.csv" "$state/vulns.prev.csv"
}

# --claude: pre-assessment of new confirmed findings with Claude Code (claude
# from PATH, account of the logged-in user). Annotations and whitelist
# candidates only, see vulnxscan-report.py. Environment:
# FRAME_UPDATE_CLAUDE_MODEL (sonnet), FRAME_UPDATE_CLAUDE_MAX (60 findings
# per run), FRAME_UPDATE_CLAUDE_BUDGET (1.00 USD, --max-budget-usd).
assess_findings() {
  if ! command -v claude > /dev/null 2>&1; then
    echo "==> claude not found, skipping the pre-assessment"
    return 0
  fi
  python3 -I "$VULNXSCAN_REPORT" assess "$state" \
    || echo "==> claude pre-assessment failed, the scan above stands" >&2
}

# Release switch hint (flake.nix, "Release switch"): reports a stable release
# with both nixpkgs nixos-YY.MM and Home Manager release-YY.MM branches that is
# not older than the running system (no hint for a downgrade from unstable).
release_hint() {
  local pinned running newest
  pinned=$(jq -r '.nodes[.nodes.root.inputs.nixpkgs].original.ref // "nixos-unstable"' flake.lock)
  running=$(cut -d. -f1,2 /run/current-system/nixos-version)
  newest=$(timeout 20 git ls-remote --heads https://github.com/NixOS/nixpkgs 'refs/heads/nixos-[0-9][0-9].[0-9][0-9]' \
    | sed 's|.*refs/heads/nixos-||' | sort -V | tail -n 1)
  [ -n "$newest" ] && [ "$pinned" != "nixos-$newest" ] || return 0
  [ "$(printf '%s\n' "$running" "$newest" | sort -V | head -n 1)" = "$running" ] || return 0
  timeout 20 git ls-remote --exit-code --heads https://github.com/nix-community/home-manager \
    "refs/heads/release-$newest" > /dev/null || return 0
  echo "==> NixOS $newest is branched (nixpkgs nixos-$newest, Home Manager release-$newest)," \
    "pinned is $pinned; see \"Release switch\" in flake.nix"
}

cd "$repo"
if [ -n "$(git status --porcelain)" ]; then
  echo "Uncommitted changes in $repo; commit or stash them first:" >&2
  git status --short >&2
  exit 1
fi

echo "==> nix flake update"
nix flake update

if [ "$pkgs" -eq 1 ]; then
  echo "==> nix-update for own packages in pkgs/"
  update_local_pkgs
fi

if git diff --quiet flake.lock pkgs/; then
  echo "==> flake.lock and pkgs/ unchanged, nothing to switch"
else
  git --no-pager diff --stat flake.lock pkgs/
  echo "==> nh os switch"
  if ! nh os switch --ask "$repo"; then
    echo "Switch failed or declined; resetting flake.lock and pkgs/" >&2
    git checkout -- flake.lock pkgs/
    exit 1
  fi
  # Subject names the updated packages, e.g. "update 2026-12-26: flake.lock, markflowy"
  changed=$(git diff --name-only flake.lock pkgs/ | sed 's|^pkgs/||; s|\.nix$||' | paste -sd, - | sed 's/,/, /g')
  git add flake.lock pkgs/
  git commit -m "update $(date +%F): $changed"
  if [ "$push" -eq 1 ]; then
    git push
  fi
fi

release_hint || true

if [ "$scan" -eq 1 ]; then
  echo "==> vulnxscan /run/current-system (vulnix, grype, OSV; takes a few minutes)"
  if scan_system; then
    if [ "$claude" -eq 1 ]; then assess_findings; fi
  else
    echo "==> vulnxscan failed, see $state/vulnxscan.log" >&2
  fi
fi

echo "==> user tools (flatpak, rustup, cargo/go/uv/krew) are covered by update_all"
