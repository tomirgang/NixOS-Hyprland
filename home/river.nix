# river/kwm user configuration (session itself: modules/river.nix).
#
# The config files are store symlinks, so changes go through this repo:
#   ~/.config/kwm/config.zon          window manager, keybinds, startup
#   ~/.config/kwim/config.zon         keyboard, touchpad
#   ~/.config/way-displays/cfg.yaml   monitors, lid
#   ~/.config/kwm/waybar.{jsonc,css}  status bar with tray
# What was taken over from Hyprland is listed at the top of each file.
#
# Session tools (started by kwm, home/kwm/config.zon) instead of the Hyprland
# ones: way-displays (nwg-displays/monitors.lua/user_laptops.lua), swayidle
# with wlopm (hypridle), satty (swappy/hyprshot), soteria (hyprpolkitagent,
# modules/river.nix). Shared with Hyprland unchanged: hyprlock (PAM prompt
# for the YubiKey), swaync, Nextcloud, XDG autostart (home/autostart.nix).
{pkgs, ...}: {
  home.packages = with pkgs; [
    way-displays
    swayidle
    wlopm
    satty
    swaybg
  ];

  xdg.configFile = {
    "kwm/config.zon".source = ./kwm/config.zon;
    "kwim/config.zon".source = ./kwm/kwim.zon;
    "kwm/waybar.jsonc".source = ./kwm/waybar.jsonc;
    "kwm/waybar.css".source = ./kwm/waybar.css;

    # monitors.lua: laptop left, HP ...16S6 in the middle, HP ...80P8K right
    # and rotated (transform 3 = 270), all at scale 1. Matched by description
    # because both HPs are the same model and their DP-n names swap between
    # boots.
    # way-displays only arranges in a row with one alignment, it cannot place
    # outputs at the exact positions of monitors.lua (laptop and HP ...16S6 at
    # y 816, rotated HP at y 0). MIDDLE comes closest: laptop y 528, HP ...16S6
    # y 560, rotated HP y 0.
    # user_laptops.lua: the panel goes off only with the lid closed AND an HP
    # connected. Lid state via libinput needs the input group (tom is a
    # member).
    "way-displays/cfg.yaml".text = ''
      ARRANGE: ROW
      ALIGN: MIDDLE
      ORDER:
        - '!^eDP-1$'
        - 'HP Inc. HP Z27n G2 6CM94516S6'
        - 'HP Inc. HP Z27n G2 6CM9480P8K'
      SCALING: TRUE
      AUTO_SCALE: FALSE
      MODE:
        '!^eDP-1$':
          WIDTH: 2256
          HEIGHT: 1504
          HZ: 60
        'HP Inc. HP Z27n G2 6CM94516S6':
          WIDTH: 2560
          HEIGHT: 1440
          HZ: 60
        'HP Inc. HP Z27n G2 6CM9480P8K':
          WIDTH: 2560
          HEIGHT: 1440
          HZ: 60
      TRANSFORM:
        'HP Inc. HP Z27n G2 6CM9480P8K': 270
      LAPTOP_LID_MONITOR: TRUE
      DISABLED:
        '!^eDP-1$':
          IF:
            - LID: CLOSED
              PLUGGED:
                - '!^HP Inc\. HP Z27n G2'
    '';
  };
}
