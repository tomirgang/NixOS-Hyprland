# nixos-config

NixOS flake for the host `frame` (Framework Laptop 13, 13th Gen Intel).
Sessions: GNOME and river/kwm, login through GDM. Started as a fork of
KooL's NixOS-Hyprland (GPL-3.0-or-later); Hyprland and the KooL dotfiles are
removed (docs/HYPRLAND-REMOVAL.md).

## Layout

- `flake.nix`: inputs, overlay with own packages, `nixosConfigurations.frame`
  (real host) and `frame-vm` (test VM), devShells
- `hosts/frame/`: host profile, hardware, LUKS, network, VM variant
- `modules/`: shared system modules (packages, fonts, portals, theme, nh,
  overlays) and the sessions (`gnome.nix`, `river.nix`)
- `local/`: own system modules (security, framework, apps, dev, backup, ...)
- `home/`: Home Manager for tom (`tom.nix`), session settings (`gnome.nix`,
  `river.nix`, `kwm/`), autostart, scripts
- `pkgs/`: own packages (kwm, kwim, lean-ctx, markflowy, vibe)
- `devshells/`: development shells (`nix develop .#cpp` and others)

## Commands

- Switch: `sudo nixos-rebuild switch --flake .#frame` or `rebuild` (nh)
- Build only: `nix build .#nixosConfigurations.frame.config.system.build.toplevel`
- Test VM: `nixos-rebuild build-vm --flake .#frame-vm`
- Update inputs and switch: `frame-update` (alias `nix_update`)
- Format: `nix fmt`
