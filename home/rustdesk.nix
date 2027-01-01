# RustDesk client: own server and attended sessions only.
# RustDesk rewrites RustDesk2.toml at runtime, so the options are merged into
# the file instead of linking a read-only copy. A running client keeps its
# options in memory and may write them back: quit it before a switch.
{
  lib,
  pkgs,
  config,
  ...
}: let
  options = {
    # ID server; the relay (hbbr) has the same name and stays empty, the API
    # server exists only in the Pro edition.
    custom-rendezvous-server = "rustdesk.irgang.eu";
    relay-server = "";
    api-server = "";
    # Incoming sessions need a click on this machine; the default also
    # accepts a password.
    approve-mode = "click";
  };
  merge = pkgs.writers.writePython3Bin "rustdesk-merge-options" {
    libraries = [pkgs.python3Packages.tomli-w];
    flakeIgnore = ["E501"];
  } (builtins.readFile ./scripts/rustdesk-merge-options.py);
  optionsFile = pkgs.writeText "rustdesk-options.json" (builtins.toJSON options);
in {
  # The public key of the server is not in this repository (public on GitHub,
  # and the key admits clients to the relay). It is entered once in the client
  # (Settings, Network, Key) and kept by the merge; the script warns without it.
  home.activation.rustdeskOptions = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${lib.getExe merge} ${optionsFile} "${config.xdg.configHome}/rustdesk/RustDesk2.toml"
  '';
}
