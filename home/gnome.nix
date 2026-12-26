# GNOME user settings: keyboard, touchpad, keybindings and idle, taken over
# from the former Hyprland configuration; autostart in home/autostart.nix.
# Theme, icons and cursor come from modules/theme.nix and home/tom.nix.
#
# Not managed here:
#   - monitor layout: GNOME keeps it in ~/.config/monitors.xml, written by
#     Settings > Displays; a Nix-managed copy would be read-only.
#   - clipboard history (cliphist): needs wlr-data-control, mutter lacks it.
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib.hm.gvariant) mkTuple mkUint32;

  # Custom launchers, name -> [binding command]
  custom = {
    terminal = ["<Super>Return" "kitty"];
    files = ["<Super>e" "thunar"];
    translate = ["<Super>y" "${config.home.profileDirectory}/bin/crow-translate-selection"];
  };
  customPath = name: "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/${name}/";
in {
  # Tray icons (KeePassXC, Nextcloud, nm-applet): StatusNotifierWatcher for
  # GNOME, which the Nextcloud unit and the KeePassXC autostart wait for.
  home.packages = [
    pkgs.gnomeExtensions.appindicator
    # Settings GNOME Settings does not expose (fonts, titlebar buttons, extensions)
    pkgs.gnome-tweaks
  ];

  # swaync would compete with gnome-shell for org.freedesktop.Notifications.
  # Drop-in only, the unit itself comes from the swaync package.
  xdg.configFile."systemd/user/swaync.service.d/not-gnome.conf".text = ''
    [Unit]
    ConditionEnvironment=!XDG_CURRENT_DESKTOP=GNOME
  '';

  # GDM preselects the session stored in AccountsService, which it sets to
  # the last one used. After a GNOME login it goes back to river/kwm, so GNOME
  # stays an explicit choice (services.displayManager.defaultSession in
  # local/security.nix). The user may change their own entry (polkit
  # org.freedesktop.accounts.change-own-user-data), no prompt.
  systemd.user.services.gdm-default-session = {
    Unit = {
      Description = "Preselect river/kwm in GDM for the next login";
      ConditionEnvironment = "XDG_CURRENT_DESKTOP=GNOME";
      After = ["graphical-session.target"];
    };
    Service = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "gdm-default-session" ''
        user=$(${pkgs.systemd}/bin/busctl --system call org.freedesktop.Accounts \
          /org/freedesktop/Accounts org.freedesktop.Accounts FindUserByName s "$USER" \
          | ${pkgs.gawk}/bin/awk '{gsub(/"/, "", $2); print $2}')
        exec ${pkgs.systemd}/bin/busctl --system call org.freedesktop.Accounts "$user" \
          org.freedesktop.Accounts.User SetSession s kwm-uwsm
      '';
    };
    Install.WantedBy = ["graphical-session.target"];
  };

  dconf.settings =
    {
      "org/gnome/shell".enabled-extensions = [pkgs.gnomeExtensions.appindicator.extensionUuid];

      # Keyboard: kb_layout "eu,us,de", kb_model pc105, repeat 50/s after
      # 300 ms, numlock on. Left Alt + left Shift switches the layout; the
      # right-hand pair is left out because right Alt is AltGr in EurKEY and
      # AltGr+Shift types uppercase special characters (home/kwm/kwim.zon).
      "org/gnome/desktop/input-sources" = {
        sources = [(mkTuple ["xkb" "eu"]) (mkTuple ["xkb" "us"]) (mkTuple ["xkb" "de"])];
        xkb-options = ["grp:lalt_lshift_toggle"];
        per-window = false;
        # EurKEY ("eu") is listed only in xkeyboard-config's evdev.extras.xml.
        # gnome-desktop reads the extras only with show-all-sources; without
        # it gnome-shell treats "eu" as unknown and silently drops the source.
        show-all-sources = true;
      };
      "org/gnome/desktop/peripherals/keyboard" = {
        repeat = true;
        delay = mkUint32 300;
        repeat-interval = mkUint32 20;
        numlock-state = true;
        remember-numlock-state = false;
      };

      # Touchpad: tap to click, natural scroll, disable while typing, button
      # areas instead of clickfinger, no middle button emulation.
      "org/gnome/desktop/peripherals/touchpad" = {
        tap-to-click = true;
        natural-scroll = true;
        disable-while-typing = true;
        click-method = "areas";
        tap-and-drag-lock = false;
      };
      "org/gnome/desktop/interface".gtk-enable-primary-paste = true;

      # follow_mouse = 1: focus follows the pointer
      "org/gnome/desktop/wm/preferences".focus-mode = "sloppy";

      # Idle (hypridle.conf): lock after 10 min. GNOME blanks and locks at
      # idle-delay; the 12 min DPMS step has no separate setting.
      "org/gnome/desktop/session".idle-delay = mkUint32 600;
      "org/gnome/desktop/screensaver" = {
        lock-enabled = true;
        lock-delay = mkUint32 0;
      };

      # Fixed workspaces 1-10 like the Hyprland workspace binds
      "org/gnome/mutter".dynamic-workspaces = false;
      "org/gnome/desktop/wm/preferences".num-workspaces = 10;

      # Window binds
      "org/gnome/desktop/wm/keybindings" =
        {
          close = ["<Super>q" "<Alt>F4"];
          toggle-maximized = ["<Super>f"];
          toggle-fullscreen = ["<Super><Shift>f"];
          cycle-windows = ["<Alt>Tab"];
          switch-applications = ["<Super>Tab"]; # Alt+Tab cycles windows
          switch-to-workspace-left = ["<Super>comma"];
          switch-to-workspace-right = ["<Super>period"];
          move-to-workspace-left = ["<Super><Shift>bracketleft"];
          move-to-workspace-right = ["<Super><Shift>bracketright"];
          # Alt+Shift is the layout toggle, Super+Space stays free
          switch-input-source = [];
          switch-input-source-backward = [];
        }
        // lib.listToAttrs (lib.concatMap (n: let
          key = toString (lib.mod n 10);
        in [
          (lib.nameValuePair "switch-to-workspace-${toString n}" ["<Super>${key}"])
          (lib.nameValuePair "move-to-workspace-${toString n}" ["<Super><Shift>${key}"])
        ]) (lib.range 1 10));
      "org/gnome/shell/keybindings" =
        {
          toggle-application-view = ["<Super>d"]; # app launcher (rofi drun)
          toggle-message-tray = ["<Super><Shift>n" "<Super>v"]; # notification panel
        }
        # Super+1..9 belong to the workspaces
        // lib.listToAttrs (map (n: lib.nameValuePair "switch-to-application-${toString n}" []) (lib.range 1 9));
      "org/gnome/settings-daemon/plugins/media-keys" = {
        www = ["<Super>b"]; # default browser
        home = []; # Super+E opens Thunar (custom below)
        screensaver = ["<Super>l" "<Control><Alt>l"];
        logout = ["<Control><Alt>Delete"];
        custom-keybindings = map customPath (lib.attrNames custom);
      };
    }
    // lib.mapAttrs' (name: v:
      lib.nameValuePair (lib.removePrefix "/" (lib.removeSuffix "/" (customPath name))) {
        inherit name;
        binding = lib.elemAt v 0;
        command = lib.elemAt v 1;
      })
    custom;
}
