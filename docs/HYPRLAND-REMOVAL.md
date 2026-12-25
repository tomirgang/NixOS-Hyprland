# Removal of Hyprland and the KooL desktop

Host frame. GNOME and river/kwm are the only sessions; Hyprland, its tools
and the KooL Hyprland dotfiles are removed (2026-12-25).

## What replaced what

- Session: GNOME (`modules/gnome.nix`, `home/gnome.nix`) and river/kwm
  (`modules/river.nix`, `home/river.nix`, `home/kwm/`), login through GDM
  (`local/security.nix`, greetd stays as fallback with kwm as default).
- Monitors: way-displays instead of nwg-displays, `monitors.lua` and
  `user_laptops.lua` (kwm); GNOME Settings > Displays.
- Idle: swayidle with wlopm instead of hypridle (kwm); GNOME itself.
- Polkit agent: soteria instead of hyprpolkitagent (kwm); gnome-shell.
- Screenshots: grim, slurp, satty instead of hyprshot, grimblast, swappy.
- Launcher, clipboard, emoji, calculator: rofi with the plugins rofi-calc
  and rofi-emoji plus cliphist, configured in `home/river.nix`, instead of
  the KooL scripts and themes.
- Notifications: swaync with its built-in style, config in `home/river.nix`.
- Bar: waybar from nixpkgs (flake input `waybar` removed).
- Wallpaper: swaybg with `~/Pictures/wallpapers/current` (link set in
  `home/river.nix`) instead of awww and wallust.
- Lock screen (kwm): hyprlock stays. It shows the PAM prompt, which pam_u2f
  needs for PIN and touch messages. Self-contained config in
  `home/river.nix`, fixed Catppuccin colours instead of wallust.
- Terminal: kitty through Home Manager (`programs.kitty`, Catppuccin Mocha)
  instead of the KooL `kitty.conf` with wallust colours.
- Scripts: `home/scripts/mount-framedata.sh` (`mount-framedata`) and
  `home/scripts/crow-translate.py` (`crow-translate-selection`) instead of
  `~/.config/hypr/UserScripts`.
- Qt window decorations under GNOME: `qadwaitadecorations-qt6` with
  `QT_WAYLAND_DECORATION=adwaita`. `QT_WAYLAND_DISABLE_WINDOWDECORATION=1`
  from `modules/quickshell.nix` is gone; it removed the title bars of Qt apps
  (KeePassXC) under GNOME.

## Removed

- Repo: `modules/hyprland.nix`, `modules/quickshell.nix`, `modules/home/`,
  `pkgs/hyprmod.nix`, `pkgs/hyprland-python-bindings.nix`, flake inputs
  `hyprmod-src` and `waybar`, the KooL installers, the upstream hosts
  (`default`, `nixos`, `nixos-test`, `jak-hl`), unused upstream modules
  (GPU drivers, ly, vm-guest-services, local-hardware-clock), `assets/` and
  the upstream community documents.
- Home: `~/Hyprland-Dots`, `~/.config/hypr` and its backups, the KooL
  configs for ags, quickshell, wallust, wlogout, swappy, swaync, rofi,
  kitty, Kvantum, qt5ct, qt6ct, nwg-displays, nwg-dock-hyprland, the waybar
  and portal unit overrides, Hyprland caches. Archive:
  `~/Archiv/kool-desktop-2026-12-25.tar.gz`.

## Open: tests in the real sessions

Per session (GNOME, river/kwm):

- Login with YubiKey (PIN + touch) and without (password).
- Lock and unlock (hyprlock under kwm, GNOME lock screen), each with and
  without YubiKey; unlock without key must not wait.
- Idle: notice at 9 min, lock at 10 min, outputs off at 12 min (kwm).
- Suspend on lid close, lock before sleep, outputs back after resume.
- Docked: way-displays layout, panel off with lid closed (kwm).
- Polkit prompt (`pkexec true`), also after `nixos-rebuild switch`.
- Tray: KeePassXC, Nextcloud, nm-applet, blueman.
- KeePassXC and Nextcloud with title bar under GNOME.
- Screen sharing in Chrome (portal: wlr under kwm, gnome under GNOME).
- Screenshots, clipboard history, emoji and calculator menus (kwm).
- Notifications (swaync under kwm).
- Keyboard layout switch with Alt+Shift.
