# GNOME session (NixOS level), alongside Hyprland and river/kwm.
#
# Login through GDM (local/security.nix). gnome-shell authenticates its lock
# screen through GDM (gdm-password, YubiKey via the login substack), so
# Super+L and the idle lock need GDM running.
#
# User settings taken over from the Hyprland configuration (keyboard, touchpad,
# keybindings, idle, autostart) live in home/gnome.nix.
{
  lib,
  pkgs,
  ...
}: {
  services.desktopManager.gnome.enable = true;

  # KeePassXC is the Secret Service and gpg-agent the SSH agent
  # (local/security.nix). gcr-ssh-agent would set a second SSH_AUTH_SOCK.
  services.gnome.gcr-ssh-agent.enable = lib.mkForce false;

  # modules/portals.nix sets configPackages explicitly, which drops the
  # mkDefault [gnome-session] of the GNOME module. gnome-session ships
  # gnome-portals.conf (portal backends for XDG_CURRENT_DESKTOP=GNOME).
  xdg.portal.configPackages = [pkgs.gnome-session];

  # hypridle and hyprpolkitagent run only under Hyprland (modules/hyprland.nix),
  # soteria only under kwm (modules/river.nix); swaync is kept out of GNOME in
  # home/gnome.nix.
}
