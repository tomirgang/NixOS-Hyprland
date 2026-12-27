# river (0.5, non-monolithic compositor) with the kwm window manager, NixOS
# level. nixpkgs' programs.river module now means river-classic, so river,
# kwm and kwim (pkgs/kwm.nix, pkgs/kwim.nix) are installed directly.
#
# The session runs under UWSM: graphical-session.target, XDG autostart and
# the user units (swaync, Nextcloud) start through it. uwsm takes Exec
# (river -c kwm) from the desktop entry kwm installs; -e -D sets
# XDG_CURRENT_DESKTOP to kwm:wlroots only, so a value left over from a GNOME
# login does not leak in. kwm runs `uwsm finalize` at startup
# (home/kwm/config.zon).
#
# User configuration (kwm, kwim, kanshi, swayidle, waybar, rofi,
# swaync, hyprlock) lives in home/river.nix.
{
  config,
  lib,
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

  # soteria exits without XDG_SESSION_ID, and UWSM never exports that variable
  # to the user manager. Take the graphical session of the user from logind.
  soteriaSession = pkgs.writeShellScript "soteria-session" ''
    XDG_SESSION_ID=$(${config.systemd.package}/bin/loginctl show-user "$UID" --property=Display --value)
    export XDG_SESSION_ID
    exec ${lib.getExe config.security.soteria.package}
  '';
in {
  environment.systemPackages = with pkgs; [
    river
    kwm
    kwim
  ];

  programs.uwsm.enable = true;
  # river starts Xwayland on demand for X11 clients
  programs.xwayland.enable = true;

  services.displayManager.sessionPackages = [kwmUwsmSession];

  # Polkit agent for kwm. The module starts polkit-soteria with
  # graphical-session.target; GNOME has its own agent in gnome-shell.
  security.soteria.enable = true;
  systemd.user.services.polkit-soteria.unitConfig.ConditionEnvironment = "XDG_CURRENT_DESKTOP=kwm:wlroots";
  systemd.user.services.polkit-soteria.serviceConfig.ExecStart = lib.mkForce soteriaSession;
  # Polkit agents register with polkitd once at startup; a polkitd restart
  # (nixos-rebuild switch) drops the registration. Restart the agent of the
  # user session once polkitd is ready again; try-restart is a no-op when the
  # agent is not running, "+" runs it as root, "-" ignores failures (no user
  # manager at boot). Whether soteria loses its registration is not verified.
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
