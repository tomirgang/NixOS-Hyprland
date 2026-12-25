# AGENTS.md

Guidance for coding agents working in this repository.

## Commands

- Build only (evaluation and toplevel derivation):
  `nix build .#nixosConfigurations.frame.config.system.build.toplevel`
- Switch: `sudo nixos-rebuild switch --flake .#frame`
- Test VM: `nixos-rebuild build-vm --flake .#frame-vm`
- Format: `nix fmt` (Alejandra)
- Checks: `nix flake check` (includes the borgmatic configuration check)

## Architecture

- `flake.nix` builds `nixosConfigurations.frame` and `frame-vm` with `mkHost`;
  both share `hosts/frame/config.nix` and all modules, `frame` adds hardware,
  LUKS, network and the nixos-hardware profile.
- Own packages come from the overlay `localOverlay` in `flake.nix`
  (`pkgs/*.nix`) and are available as `pkgs.<name>` everywhere.
- Sessions: `modules/gnome.nix` (GNOME, GDM) and `modules/river.nix`
  (river 0.5 with kwm under UWSM). User side: `home/gnome.nix`,
  `home/river.nix`, `home/kwm/`.
- Login and PAM (YubiKey via pam_u2f): `local/security.nix`.
- Home Manager runs as NixOS module; `home/tom.nix` is the entry point.
- Not managed by Nix: `~/.config/starship.toml`, yazi, btop, fastfetch.

## Conventions

- Comments explain why a setting exists, in English.
- Changes are recorded in `CHANGELOG.md`.
