# Small tunables of host frame
{
  gitUsername = "Tom Irgang";
  gitEmail = "thomas@irgang.eu";

  # EurKEY (xkb "eu") system-wide: console, initrd (LUKS prompt), GDM.
  # GNOME (home/gnome.nix) and kwim (home/kwm/kwim.zon) set their own lists.
  keyboardLayout = "eu";

  browser = "google-chrome-stable";
  terminal = "kitty";
}
