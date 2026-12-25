# river (0.5, non-monolithic compositor) with the kwm window manager, NixOS
# level. nixpkgs' programs.river module now means river-classic, so river,
# kwm and kwim (pkgs/kwm.nix, pkgs/kwim.nix) are installed directly.
#
# The session runs under UWSM like Hyprland: graphical-session.target, XDG
# autostart and the user units (swaync, Nextcloud) start the same way. uwsm
# takes Exec (river -c kwm) from the desktop entry kwm installs; -e -D sets
# XDG_CURRENT_DESKTOP to kwm:wlroots only, as the Hyprland entry does, so a
# value left over from a GNOME login does not leak in. kwm runs
# `uwsm finalize` at startup (home/kwm/config.zon).
#
# User configuration (kwm, kwim, way-displays, swayidle, waybar) lives in
# home/river.nix. Plan for removing Hyprland: docs/HYPRLAND-REMOVAL.md.
{
  config,
  pkgs,
  username,
  ...
}: let
  kwmUwsmSession = pkgs.writeTextFile {
    name = "kwm-uwsm-session";
    destination = "/share/wayland-sessions/kwm-uwsm.desktop";
    text = ''
      [Desktop Entry]
      Name=River/kwm (UWSM)
      Comment=river compositor with the kwm window manager, managed by UWSM
      Exec=uwsm start -e -D kwm:wlroots -- kwm.desktop
      Type=Application
      DesktopNames=kwm;wlroots
    '';
    derivationArgs.passthru.providedSessions = ["kwm-uwsm"];
  };
in {
  environment.systemPackages = with pkgs; [
    river
    kwm
    kwim
  ];

  # Explicit, so the session keeps working once programs.hyprland (withUWSM)
  # is gone.
  programs.uwsm.enable = true;

  services.displayManager.sessionPackages = [kwmUwsmSession];

  # Polkit agent for kwm (replaces hyprpolkitagent there). The module starts
  # polkit-soteria with graphical-session.target; GNOME and Hyprland have their
  # own agent.
  security.soteria.enable = true;
  systemd.user.services.polkit-soteria.unitConfig.ConditionEnvironment = "XDG_CURRENT_DESKTOP=kwm:wlroots";
  # Same re-registration after a polkitd restart as for hyprpolkitagent
  # (modules/hyprland.nix); try-restart is a no-op when the agent is not
  # running. Whether soteria loses its registration as well is not verified.
  systemd.services.polkit.serviceConfig.ExecStartPost = [
    "+-${config.systemd.package}/bin/systemctl --user --machine=${username}@.host try-restart polkit-soteria.service"
  ];

  # XDG_CURRENT_DESKTOP=kwm:wlroots; xdg-desktop-portal reads kwm-portals.conf.
  # Screencast/screenshot through the wlroots portal, the rest through GTK.
  xdg.portal.config.kwm = {
    default = ["gtk"];
    "org.freedesktop.impl.portal.ScreenCast" = ["wlr"];
    "org.freedesktop.impl.portal.Screenshot" = ["wlr"];
  };
}
