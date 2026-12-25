# GNOME session (NixOS level), alongside river/kwm.
#
# Login through GDM (local/security.nix). gnome-shell authenticates its lock
# screen through GDM (gdm-password, YubiKey via the login substack), so
# Super+L and the idle lock need GDM running.
#
# User settings (keyboard, touchpad, keybindings, idle) live in
# home/gnome.nix, autostart in home/autostart.nix.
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

  # Window decorations for Qt apps (KeePassXC, Nextcloud). mutter offers no
  # server-side decorations, so Qt draws them itself through a decoration
  # plugin; the adwaita plugin matches the GNOME look. Compositors with
  # server-side decorations (kwm) never load it. Qt finds the plugin in
  # /run/current-system/sw/lib/qt-6/plugins (nixpkgs qtbase searches the
  # profiles in NIX_PROFILES).
  environment.systemPackages = [pkgs.qadwaitadecorations-qt6];
  environment.sessionVariables.QT_WAYLAND_DECORATION = "adwaita";

  # soteria (polkit agent) runs only under kwm (modules/river.nix); swaync is
  # kept out of GNOME in home/gnome.nix.
}
