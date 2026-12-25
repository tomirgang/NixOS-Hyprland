# Replacing Hyprland with GNOME and river/kwm

Host frame. Goal: GNOME and river/kwm as the only sessions, Hyprland and the
KooL Hyprland dotfiles (`~/.config/hypr`) gone. Each step is a separate
rebuild; Hyprland stays bootable until step 6.

## Done

### Step 1: sessions

- `modules/gnome.nix`, `home/gnome.nix`: GNOME with keyboard, touchpad,
  keybinds, idle settings taken over from Hyprland.
- `modules/river.nix`, `home/river.nix`, `home/kwm/`: river 0.5 with kwm and
  kwim (`pkgs/kwm.nix`, `pkgs/kwim.nix`), session under uwsm.
- `home/autostart.nix`: KeePassXC and FrameData mount for GNOME and kwm.
- `local/security.nix`: tuigreet offers all sessions (F3).
- `modules/theme.nix`: dconf defaults through `programs.dconf`.

### Step 2: session tools independent of Hyprland (kwm session)

- way-displays replaces nwg-displays, `monitors.lua` and `user_laptops.lua`.
- swayidle with wlopm replaces hypridle (DPMS works on river).
- satty replaces swappy and hyprshot.
- soteria replaces hyprpolkitagent.
- hypridle and hyprpolkitagent are bound to `XDG_CURRENT_DESKTOP=Hyprland`,
  soteria to `kwm:wlroots`.
- `programs.uwsm.enable` is set in `modules/river.nix` itself.

## Open

### Step 3: test in the real sessions

Before anything is removed. Per session (GNOME, river/kwm):

- Login with YubiKey (PIN + touch) and without (password).
- Lock and unlock: hyprlock under kwm, GNOME lock screen (GDM, step 4),
  each with and without YubiKey; unlock without key must not wait.
- Idle: notice at 9 min, lock at 10 min, outputs off at 12 min (kwm).
- Suspend on lid close, lock before sleep, outputs back after resume.
- Docked: way-displays layout, panel off with lid closed (kwm). GNOME:
  arrange once in Settings > Displays.
- Polkit prompt (for example `pkexec true`), also after `nixos-rebuild
  switch` (polkitd restart).
- Tray: KeePassXC, Nextcloud, nm-applet, blueman.
- Screen sharing in Chrome (portal: wlr under kwm, gnome under GNOME).
- Screenshots, clipboard history, emoji and calculator menus (kwm).
- Notifications (swaync under kwm).
- Keyboard layout switch with Alt+Shift.

### Step 4: login manager, GDM instead of greetd (done, untested)

Needed for the GNOME lock screen, which authenticates through GDM.
Implemented in `local/security.nix` (`useGdm = true`, false switches back to
greetd):

- `services.displayManager.gdm.enable = true`, greetd disabled but kept.
- YubiKey: NixOS builds the GDM service `gdm-password` as a substack of
  `login`. The existing `login` rules (pam_u2f with `/etc/u2f/login`, PIN +
  touch, `nouserok`) therefore apply to GDM login and to the GNOME unlock
  without further changes. GDM shows PAM conversation messages, so the PIN
  prompt and the touch cue appear in the greeter. Not tested yet.
- The YubiKey wait (`yubikey-wait`, now on `greetd`) moves to `gdm-password`,
  before the `login` substack. `gdm-password` also runs for every GNOME
  unlock, so the script returns at once when `$PAM_USER` already has a
  session of class `user` (`loginctl`), otherwise an unlock without the key
  would wait 2 minutes. Side effect: with a tty login open, the GDM login
  does not wait either.
- Sessions in GDM: GNOME, Hyprland (UWSM), River/kwm (UWSM), from
  `services.displayManager.sessionPackages`.
- Keyboard layout in the greeter: from `services.xserver.xkb.layout` (eu).
- Fallback: tty login (`login` service) stays unchanged.

### Step 5: move what the remaining sessions still take from Hyprland

`modules/home/hyprland.nix` holds packages the kwm session uses. Split it:

- New `modules/home/wayland.nix` (or in `home/river.nix`): waybar, rofi,
  cliphist, wl-clipboard, grim, slurp, wlr-randr, wdisplays, swaync,
  brightnessctl, playerctl, pamixer, xdg-user-dirs, qt6ct, qtwayland, kvantum,
  socat, ddcutil, mesa.
- Decide waybar source: flake input `waybar` (git) or nixpkgs `waybar`. The
  kwm bar uses no git-only module, so nixpkgs is enough and the flake input
  can go.
- Stays Hyprland-only, removed in step 6: hypridle, hyprlang, hyprshot,
  hyprshutdown, hyprcursor, hyprland-qt-support, nwg-displays,
  nwg-dock-hyprland, grimblast, swappy, wlogout, awww, wallust (see step 5b).

#### Step 5b: KooL files the kwm session reads from `~/.config/hypr`

Copy into the repo (for example `home/scripts/`, `home/rofi/`) and point
`home/kwm/config.zon` at them, before `~/.config/hypr` is deleted:

- `UserScripts/MountFrameData.sh` (also `home/autostart.nix`)
- `UserScripts/CrowTranslate.py`, `UserScripts/RofiCalc.sh`
- `scripts/ClipManager.sh`, `scripts/RofiEmoji.sh`
- `rofi/config.rasi` and the theme it includes
- wallpaper `wallpaper_effects/.wallpaper_current` (to `~/Pictures/wallpapers`)
- hyprlock configs are already in the repo (`home/hyprlock/`), but they
  read `~/.config/hypr`: background `wallpaper_effects/.wallpaper_current`,
  colours `wallust/wallust-hyprland.conf`, and KooL scripts via `$Scripts`
  (Battery.sh and others). Replace the colours with fixed values and copy the
  scripts used.

Other KooL directories outside `~/.config/hypr` are touched by Hyprland
scripts too:

- kitty includes `kitty-themes/01-Wallust.conf`, generated by wallust from the
  wallpaper. Replace with a fixed theme (catppuccin module or a static
  kitty theme) before wallust goes.
- swaync, rofi, waybar styles from KooL: check for wallust includes.

### Step 6: remove Hyprland

- `flake.nix`: drop `./modules/hyprland.nix`, `hyprmod-src`, `hyprmodPkg`,
  `hyprlandBindings`, `customPkgs`, the commented Hyprland input, description
  "NixOS-Hyprland".
- Delete `modules/hyprland.nix`, `modules/home/hyprland.nix`,
  `pkgs/hyprmod.nix`, `pkgs/hyprland-python-bindings.nix`, `docs/HYPRMOD.md`,
  `home/hypr/user_laptops.lua`.
- `home/tom.nix`: drop the import of `modules/home/hyprland.nix`, the
  `hypr/UserConfigs/user_laptops.lua` link, alias `waybar_refresh`; move the
  hyprlock links to their new location if hyprlock stays (step 7).
- `hosts/frame/config.nix`: drop `hyprland-qt-support` from
  `QML_IMPORT_PATH` and the Hyprland cachix comment.
- `local/apps.nix`: drop the hypridle overrides; rename the
  `gnome-control-center-hyprland` wrapper (still needed under kwm, not under
  GNOME).
- `local/security.nix`: greetd fallback command (`hyprland-uwsm.desktop`,
  switch to `kwm-uwsm.desktop` or drop greetd), PAM service `hyprlock` only
  if hyprlock stays.
- `local/framework.nix`: comment on hypridle locking before sleep.
- `modules/quickshell.nix`: used by the KooL overview (`OverviewToggle.sh`
  starts `qs` with `~/.config/quickshell/overview`); drop with it.
- `modules/packages.nix`, `modules/nh.nix`: `~/NixOS-Hyprland` paths.
- `hosts/frame/variables.nix`: comment on the KooL keyboard layout.
- `modules/portals.nix`: keep gtk and wlr; the Hyprland portal goes with
  `programs.hyprland`.
- `AGENTS.md`: architecture section.
- `home/autostart.nix`: `NotShowIn=Hyprland` can go.
- After the rebuild: delete `~/.config/hypr` (keep a backup), the stale
  `~/.config/systemd/user/waybar.service` and `tray.target`.

### Step 7: lock screen

hyprlock is the only Hyprland tool left. It runs on river and shows the PAM
prompt, which pam_u2f needs for PIN and touch messages. It pulls Hyprland's
libraries, not Hyprland itself, and can stay.

Alternative to evaluate, kwm session only: gtklock. Test whether it shows the
pam_u2f PIN prompt and the touch cue; swaylock answers every PAM prompt with
the typed text and shows no messages. A switch needs
`security.pam.services.gtklock` with the same `u2fLogin` rules as
`hyprlock` and the `lock` command in swayidle.
