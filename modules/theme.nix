# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
{
  pkgs,
  lib,
  config,
  ...
}: {
  # Catppuccin theme configuration
  catppuccin.enable = true;
  catppuccin.autoEnable = true;

  # Install themes/cursors that we reference
  environment.systemPackages = with pkgs; [
    adwaita-icon-theme
    papirus-icon-theme
    bibata-cursors
    adwaita-qt
  ];

  # Environment variables as a fallback for apps not honoring gsettings
  # Avoid hard overrides so tools like nwg-look can preview/apply themes dynamically.
  environment.variables = {
    GTK2_RC_FILES = "${pkgs.gnome-themes-extra}/share/themes/Adwaita-dark/gtk-2.0/gtkrc"; # GTK2 fallback only
    QT_QPA_PLATFORMTHEME = "gtk3"; # Qt apps follow GTK portal/theme
  };

  # Cursor defaults for XDG/Wayland sessions
  environment.sessionVariables = {
    XCURSOR_THEME = "Bibata-Modern-Classic";
    XCURSOR_SIZE = "24";
  };

  # Set system dconf defaults so new users prefer dark by default.
  # Users can still override per-user via gsettings.
  # frame: through programs.dconf instead of files under /etc/dconf plus
  # `dconf update` at activation. The GNOME module (modules/gnome.nix) makes
  # /etc/dconf a single store path built by programs.dconf, which collides
  # with individual environment.etc entries below it.
  programs.dconf.profiles.user.databases = [
    {
      settings."org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        gtk-theme = "Adwaita-dark";
        icon-theme = "Papirus-Dark";
        cursor-theme = "Bibata-Modern-Classic";
      };
    }
  ];
}
