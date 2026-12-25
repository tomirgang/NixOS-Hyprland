# river/kwm user configuration (session itself: modules/river.nix).
#
# The config files are store symlinks, so changes go through this repo:
#   ~/.config/kwm/config.zon          window manager, keybinds, startup
#   ~/.config/kwim/config.zon         keyboard, touchpad
#   ~/.config/way-displays/cfg.yaml   monitors, lid
#   ~/.config/kwm/waybar.{jsonc,css}  status bar with tray
#   ~/.config/rofi/config.rasi        launcher, clipboard, emoji, calculator
#   ~/.config/swaync/config.json      notifications (default style)
#   ~/.config/hypr/hyprlock.conf      lock screen
#
# Session tools, all started by kwm (home/kwm/config.zon): way-displays
# (monitors), swayidle with wlopm (idle, outputs off), swaybg (wallpaper),
# waybar (status, tray), cliphist (clipboard history), satty (screenshots),
# soteria (polkit agent, modules/river.nix), hyprlock (lock screen). hyprlock
# is the only tool from the Hyprland project that stays: it shows the PAM
# prompt, which pam_u2f needs for the YubiKey PIN and touch messages
# (swaylock answers every PAM prompt with the typed text and shows no
# messages). It pulls Hyprland's libraries, not the compositor.
{
  config,
  pkgs,
  ...
}: let
  # One wallpaper for swaybg and hyprlock. To change it, point the link in
  # home.file below at another picture.
  wallpaper = "${config.home.homeDirectory}/Pictures/wallpapers/current";

  # rofi with calculator (libqalculate) and emoji picker as modi, instead of
  # the KooL scripts RofiCalc.sh and RofiEmoji.sh
  rofi = pkgs.rofi.override {
    plugins = with pkgs; [rofi-calc rofi-emoji];
  };

  # Catppuccin Mocha, the palette of the kwm bar and waybar.css
  mocha = {
    text = "rgb(cdd6f4)";
    subtext = "rgb(a6adc8)";
    blue = "rgb(89b4fa)";
    lavender = "rgb(b4befe)";
  };
in {
  home.packages = with pkgs; [
    way-displays
    swayidle
    wlopm
    satty
    swaybg
    # Lock screen. Installed here instead of programs.hyprlock, which also
    # enables hypridle. PAM service hyprlock: local/security.nix.
    hyprlock
    waybar
    swaynotificationcenter
    rofi
    cliphist
    wl-clipboard
    grim
    slurp
    playerctl
    pamixer
    libqalculate # qalc, called by rofi-calc
    xdg-user-dirs # xdg-user-dir PICTURES in the screenshot binds
  ];

  home.file."Pictures/wallpapers/current".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Pictures/wallpapers/Nature - Flower.png";

  xdg.configFile = {
    "rofi/config.rasi".text = ''
      configuration {
        modi: "drun,run,window,filebrowser,calc,emoji";
        show-icons: true;
        icon-theme: "Papirus-Dark";
        terminal: "kitty";
        font: "JetBrainsMono Nerd Font 12";
        drun-display-format: "{name}";
      }
      @theme "Arc-Dark"
    '';

    # KooL's swaync config without the buttons that called KooL scripts and
    # without its wallust style; swaync then uses its built-in style.
    "swaync/config.json".text = builtins.toJSON {
      "$schema" = "${pkgs.swaynotificationcenter}/etc/xdg/swaync/configSchema.json";
      positionX = "center";
      positionY = "top";
      layer = "overlay";
      control-center-layer = "top";
      layer-shell = true;
      control-center-margin-top = 5;
      notification-2fa-action = true;
      notification-icon-size = 24;
      notification-window-width = 300;
      # crow-translate-selection shows its result for twice this timeout
      timeout = 6;
      timeout-low = 3;
      timeout-critical = 0;
      control-center-width = 450;
      control-center-height = 720;
      keyboard-shortcuts = true;
      image-visibility = "when-available";
      transition-time = 200;
      hide-on-action = true;
      widgets = ["dnd" "mpris" "volume" "backlight" "title" "notifications"];
      widget-config = {
        title = {
          text = "Notifications";
          clear-all-button = true;
          button-text = "Clear";
        };
        dnd.text = "Do Not Disturb";
        mpris = {
          image-size = 96;
          image-radius = 8;
        };
        volume.label = "󰕾";
        backlight.label = "󰃟";
      };
    };

    # Lock screen of the kwm session (swayidle and Ctrl+Alt+L). The input
    # field shows the PAM prompt ($PAMPROMPT), so it asks for the YubiKey PIN
    # or the password, whichever PAM wants (local/security.nix).
    "hypr/hyprlock.conf".text = ''
      general {
          immediate_render = true
          # An empty Enter would be sent to PAM as an empty PIN and end the U2F step
          ignore_empty_input = true
      }

      background {
          monitor =
          path = ${wallpaper}
          color = rgb(1e1e2e)
          blur_size = 3
          blur_passes = 2
          noise = 0.0117
          contrast = 1.3
          brightness = 0.8
          vibrancy = 0.21
          vibrancy_darkness = 0.0
      }

      # Date
      label {
          monitor =
          text = cmd[update:60000] echo "<b>$(date +'%A, %-d. %B')</b>"
          color = ${mocha.lavender}
          font_size = 48
          font_family = JetBrainsMono Nerd Font
          position = 0, -60
          halign = center
          valign = center
      }

      # Time
      label {
          monitor =
          text = cmd[update:1000] echo "$(date +'%H:%M')"
          color = ${mocha.text}
          font_size = 130
          font_family = JetBrainsMono Nerd Font ExtraBold
          position = 0, -250
          halign = center
          valign = top
      }

      # User
      label {
          monitor =
          text =   $USER
          color = ${mocha.blue}
          font_size = 36
          font_family = JetBrainsMono Nerd Font
          position = 0, 275
          halign = center
          valign = bottom
      }

      input-field {
          monitor =
          size = 300, 70
          outline_thickness = 2
          dots_size = 0.2
          dots_spacing = 0.2
          dots_center = true
          outer_color = ${mocha.blue}
          inner_color = rgba(255, 255, 255, 0.1)
          capslock_color = rgb(255, 255, 255)
          font_color = ${mocha.text}
          fade_on_empty = false
          font_family = JetBrainsMono Nerd Font
          placeholder_text = <i><span foreground="##ffffff99">🔒 $PAMPROMPT</span></i>
          hide_input = false
          position = 0, 100
          halign = center
          valign = bottom
      }

      # Keyboard layout
      label {
          monitor =
          text = $LAYOUT
          color = ${mocha.subtext}
          font_size = 14
          font_family = JetBrainsMono Nerd Font
          position = 0, 70
          halign = center
          valign = bottom
      }

      # Battery
      label {
          monitor =
          text = cmd[update:10000] echo "<b>󰁹 $(cat /sys/class/power_supply/BAT1/capacity)% $(cat /sys/class/power_supply/BAT1/status)</b>"
          color = ${mocha.subtext}
          font_size = 16
          font_family = JetBrainsMono Nerd Font
          position = -20, 20
          halign = right
          valign = bottom
      }
    '';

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
