# river/kwm user configuration (session itself: modules/river.nix).
#
# The config files are store symlinks, so changes go through this repo:
#   ~/.config/kwm/config.zon          window manager, keybinds, startup
#   ~/.config/kwim/config.zon         keyboard, touchpad
#   ~/.config/kanshi/config           monitors (services.kanshi below)
#   ~/.config/kwm/waybar.{jsonc,css}  status bar with tray
#   ~/.config/rofi/config.rasi        launcher, clipboard, emoji, calculator
#   ~/.config/swaync/config.json      notifications (default style)
#   ~/.config/hypr/hyprlock.conf      lock screen
#
# Session tools started by kwm (home/kwm/config.zon): swayidle with wlopm (idle, outputs off), swaybg (wallpaper),
# waybar (status, tray), cliphist (clipboard history), satty (screenshots),
# soteria (polkit agent, modules/river.nix), hyprlock (lock screen). hyprlock
# is the only tool from the Hyprland project that stays: it shows the PAM
# prompt, which pam_u2f needs for the YubiKey PIN and touch messages
# (swaylock answers every PAM prompt with the typed text and shows no
# messages). It pulls Hyprland's libraries, not the compositor.
# Monitors: kanshi and kanshi-lid, user units bound to graphical-session.target
# and limited to the kwm session (below).
{
  config,
  lib,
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
  # Lid helper for kanshi (services.kanshi below)
  kanshiLid = pkgs.writeShellApplication {
    name = "kanshi-lid";
    runtimeInputs = with pkgs; [wlr-randr jq kanshi libinput.bin gnugrep coreutils];
    text = ''
      lid_closed() {
        grep -q closed /proc/acpi/button/lid/*/state
      }
      docked() {
        [ "$(wlr-randr --json | jq '[.[] | select(.name != "eDP-1")] | length')" -gt 0 ]
      }
      sync() {
        if lid_closed && docked; then
          wlr-randr --output eDP-1 --off
        fi
      }
      case "''${1:-}" in
        sync) sync ;;
        watch)
          sync
          libinput debug-events 2>/dev/null |
            while read -r line; do
              case "$line" in
                *"switch lid state 1"*) sync ;;
                *"switch lid state 0"*)
                  wlr-randr --output eDP-1 --on || true
                  kanshictl reload
                  ;;
              esac
            done
          ;;
        *) echo "usage: kanshi-lid sync|watch" >&2; exit 2 ;;
      esac
    '';
  };

  # Keyboard layout for waybar (custom/layout in home/kwm/waybar.jsonc).
  # waybar's own language modules only support other compositors. The short
  # names come from the kwim config, so the list is kept in one place.
  # river tracks the layout per keyboard: shown is the built-in one (the first
  # one if it is missing), next and menu set all keyboards.
  kwimLayout = pkgs.writeShellApplication {
    name = "kwim-layout";
    runtimeInputs = with pkgs; [kwim rofi gawk gnused coreutils procps];
    text = ''
      config="''${XDG_CONFIG_HOME:-$HOME/.config}/kwim/config.zon"
      IFS=, read -ra layouts < <(sed -n 's/^ *\.layout = "\([^"]*\)".*/\1/p' "$config")

      # prints "<index> <name>"
      current() {
        kwim list xkb-keyboard | awk '
          /^name: / { builtin = /AT Translated Set 2/ }
          /^layout: / {
            sub(/^layout: \(index: /, ""); sub(/, name: /, " "); sub(/\)$/, "")
            if (result == "" || builtin) result = $0
          }
          END { print result }
        '
      }
      apply() {
        # Not "kwim apply xkb-keyboard --layout": without --keymap-options it
        # also replaces the keymap with plain "us", which drops the other
        # layouts. A config with only .layout leaves the keymap alone.
        rule="$(mktemp --suffix=.zon)"
        trap 'rm -f "$rule"' EXIT
        echo ".{ .xkb_keyboard_rules = .{ .{ .layout = .{ .index = $1 } } } }" > "$rule"
        # kwim logs every keyboard to stderr
        kwim -c "$rule" 2>/dev/null
      }

      read -r index name < <(current)
      case "''${1:-}" in
        status)
          # waybar: first line text, second line tooltip
          label="''${layouts[index]}"
          printf '%s\n%s\n' "''${label^^}" "$name"
          ;;
        next) apply "$(((index + 1) % ''${#layouts[@]}))" ;;
        menu)
          pkill '^[.]?rofi' && exit 0
          choice="$(printf '%s\n' "''${layouts[@]^^}" |
            rofi -dmenu -i -no-custom -format i -selected-row "$index" -p layout)" || exit 0
          apply "$choice"
          ;;
        *) echo "usage: kwim-layout status|next|menu" >&2; exit 2 ;;
      esac
    '';
  };

  mocha = {
    text = "rgb(cdd6f4)";
    subtext = "rgb(a6adc8)";
    blue = "rgb(89b4fa)";
    lavender = "rgb(b4befe)";
  };
in {
  home.packages = with pkgs; [
    kanshi # kanshictl
    wlr-randr
    swayidle
    wlopm
    satty
    swaybg
    # Lock screen. Installed here instead of programs.hyprlock, which also
    # enables hypridle. PAM service hyprlock: local/security.nix.
    hyprlock
    waybar
    kwimLayout # keyboard layout in waybar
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
  };

  # Monitor layout of the kwm session. The laptop lies flat in front, HP
  # ...16S6 stands behind it, HP ...80P8K (if connected) stands portrait
  # (transform 270) right of HP ...16S6. All at scale 1. The HPs are matched by
  # description because both are the same model and their DP-n names swap
  # between boots. way-displays, used before, only arranges outputs in one row
  # or column and cannot place the laptop below the HP pair.
  # Coordinates: HP ...16S6 2560x1440, HP ...80P8K rotated 1440x2560, laptop
  # 2256x1504, centred below HP ...16S6 (x 152). The landscape HP sits 816 px
  # below the top edge of the portrait HP, as in the former Hyprland
  # monitors.lua.
  services.kanshi = let
    laptop = "eDP-1";
    hpFront = "HP Inc. HP Z27n G2 6CM94516S6";
    hpSide = "HP Inc. HP Z27n G2 6CM9480P8K";
    hp = criteria: position: {
      inherit criteria position;
      mode = "2560x1440@60Hz";
      scale = 1.0;
    };
    panel = position: {
      criteria = laptop;
      mode = "2256x1504@60Hz";
      scale = 1.0;
      inherit position;
    };
    lidSync = "${kanshiLid}/bin/kanshi-lid sync";
  in {
    enable = true;
    settings = [
      {
        profile = {
          name = "desk";
          outputs = [
            (hp hpFront "0,816")
            ((hp hpSide "2560,0") // {transform = "270";})
            (panel "152,2256")
          ];
          exec = lidSync;
        };
      }
      {
        profile = {
          name = "desk-front";
          outputs = [
            (hp hpFront "0,0")
            (panel "152,1440")
          ];
          exec = lidSync;
        };
      }
      {
        profile = {
          name = "desk-side";
          outputs = [
            ((hp hpSide "408,0") // {transform = "270";})
            (panel "0,2560")
          ];
          exec = lidSync;
        };
      }
      {
        profile = {
          name = "mobile";
          outputs = [(panel "0,0")];
        };
      }
    ];
  };
  # kanshi needs wlr-output-management, which mutter lacks; GNOME keeps its
  # own layout in ~/.config/monitors.xml.
  systemd.user.services.kanshi.Unit.ConditionEnvironment = lib.mkForce [
    "WAYLAND_DISPLAY"
    "XDG_CURRENT_DESKTOP=kwm:wlroots"
  ];

  # Lid handling, taken over from way-displays (user_laptops.lua before): the
  # panel goes off only with the lid closed AND an external monitor
  # connected. kanshi has no lid support, so kanshi-lid follows the lid switch
  # through libinput (needs the input group, tom is a member): closing turns
  # eDP-1 off when another output exists, opening reapplies the kanshi profile.
  # Each docked profile also runs "kanshi-lid sync", which covers a monitor
  # plugged in or a session started while the lid is closed.
  systemd.user.services.kanshi-lid = {
    Unit = {
      Description = "Turn the laptop panel off while the lid is closed and docked";
      ConditionEnvironment = "XDG_CURRENT_DESKTOP=kwm:wlroots";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target" "kanshi.service"];
    };
    Service = {
      ExecStart = "${kanshiLid}/bin/kanshi-lid watch";
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
