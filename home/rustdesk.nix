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
    # ID server; the relay (hbbr) has the same name and stays empty.
    custom-rendezvous-server = "rustdesk.irgang.eu";
    relay-server = "";
    # The open source server has no API. Left empty, the client derives
    # http://<ID server>:21114 and keeps sending heartbeat, system information
    # and audit requests there. It skips all three for a host of rustdesk.com
    # (is_public in src/common.rs, heartbeat_url in src/hbbs_http/sync.rs,
    # checked in 1.5.5), so the public default is set and nothing is sent. Do
    # not log in to an account in the client, that would use this server.
    api-server = "https://admin.rustdesk.com";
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
