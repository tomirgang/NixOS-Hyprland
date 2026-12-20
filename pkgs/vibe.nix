# Vibe: offline transcription (whisper.cpp) with speaker diarization, Tauri app.
# Not in nixpkgs and not on Flathub, so the upstream .deb is repackaged.
# The GUI (vibe) starts the sidecar vibe-server from its own bin directory;
# vibe-server does the transcription and the diarization (diarize_rs). Whisper
# and diarization models are downloaded by the app at runtime into ~/.local/share.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  makeWrapper,
  alsa-lib,
  cairo,
  ffmpeg,
  gdk-pixbuf,
  glib,
  gst_all_1,
  gtk3,
  libayatana-appindicator,
  libgcc,
  libsoup_3,
  openssl,
  vulkan-loader,
  webkitgtk_4_1,
  xdotool,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "vibe";
  version = "3.4.0";

  src = fetchurl {
    url = "https://github.com/thewh1teagle/vibe/releases/download/v${finalAttrs.version}/vibe_${finalAttrs.version}_amd64.deb";
    hash = "sha256-tw3VA3tQ3TzQZ0J4Bd9hUS1vw1BRDg2E+aKLynz+QUI=";
  };

  nativeBuildInputs = [dpkg autoPatchelfHook wrapGAppsHook3 makeWrapper];

  buildInputs = [
    alsa-lib
    cairo
    gdk-pixbuf
    glib
    gtk3
    libgcc # libgomp for whisper.cpp
    libsoup_3
    openssl
    webkitgtk_4_1
    xdotool # libxdo
    # Audio playback in the webview
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
  ];

  # Loaded with dlopen: tray icon, and Vulkan for whisper.cpp on the iGPU
  # (Mesa ANV comes from hardware.graphics).
  runtimeDependencies = [libayatana-appindicator vulkan-loader];

  unpackCmd = "dpkg-deb -x $curSrc source";

  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r usr/* $out/
    runHook postInstall
  '';

  # Built against libxdo.so.3, nixpkgs xdotool ships libxdo.so.4. Vibe uses
  # only xdo_new, xdo_free, xdo_enter_text_window and xdo_send_keysequence_*
  # (paste of the transcript) with xdo_t as an opaque pointer; their
  # signatures are unchanged, so the soname is redirected.
  preFixup = ''
    patchelf --replace-needed libxdo.so.3 libxdo.so.4 $out/bin/vibe
  '';

  # Only the GUI is wrapped; vibe-server stays a plain ELF next to it, where
  # the GUI looks for the sidecar. ffmpeg converts the input to 16 kHz WAV.
  postFixup = ''
    wrapProgram $out/bin/vibe \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${lib.makeBinPath [ffmpeg]} \
      --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : $out/lib/vibe/gstreamer-1.0
  '';

  meta = {
    description = "Offline audio and video transcription with speaker diarization";
    homepage = "https://github.com/thewh1teagle/vibe";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    platforms = ["x86_64-linux"];
    mainProgram = "vibe";
  };
})
