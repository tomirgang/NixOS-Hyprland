# Login autostart for the GNOME and river/kwm sessions, taken over from the
# Hyprland startup (~/.config/hypr/UserConfigs/user_startup.lua). Hyprland
# keeps starting these itself, hence NotShowIn=Hyprland. GNOME runs XDG
# autostart through gnome-session, river/kwm through uwsm
# (xdg-desktop-autostart.target).
#
# Not taken over: AutostartLayout.sh (Hyprland workspaces and window
# placement via hyprctl).
{
  config,
  pkgs,
  ...
}: let
  # KeePassXC registers its tray icon once at startup. Wait up to 30 s for the
  # StatusNotifierWatcher (GNOME: AppIndicator extension, river: waybar), as in
  # user_startup.lua.
  keepassxcAfterTray = pkgs.writeShellScript "keepassxc-after-tray" ''
    for ((i = 0; i < 300; i++)); do
      ${pkgs.systemd}/bin/busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1 && break
      ${pkgs.coreutils}/bin/sleep 0.1
    done
    exec keepassxc
  '';

  entry = name: exec: {
    "autostart/${name}.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=${name}
      Exec=${exec}
      NotShowIn=Hyprland;
      X-GNOME-Autostart-enabled=true
    '';
  };
in {
  xdg.configFile =
    entry "keepassxc-after-tray" "${keepassxcAfterTray}"
    # Unlocks and mounts FrameData through GVfs and the Secret Service; no
    # compositor dependency.
    // entry "mount-framedata" "${config.home.homeDirectory}/.config/hypr/UserScripts/MountFrameData.sh";
}
