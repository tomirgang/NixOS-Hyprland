# MarkFlowy: Markdown editor with AI features, Tauri app.
# Not in nixpkgs, so the upstream .deb is repackaged (same scheme as vibe.nix).
# The .deb contains only the binary, the desktop file and icons; the web
# frontend is embedded in the binary.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  cairo,
  dbus,
  fontconfig,
  gdk-pixbuf,
  glib,
  glib-networking,
  gtk3,
  libgcc,
  libsoup_3,
  openssl,
  wayland,
  webkitgtk_4_1,
  xdg-utils,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "markflowy";
  version = "1.6.0";

  src = fetchurl {
    url = "https://github.com/drl990114/MarkFlowy/releases/download/v${finalAttrs.version}/MarkFlowy_v${finalAttrs.version}_amd64.deb";
    hash = "sha256-jc94EFZYtpshsy4ONYJBXcRv7QmCzGunQozA2mgKZv0=";
  };

  nativeBuildInputs = [dpkg autoPatchelfHook wrapGAppsHook3];

  buildInputs = [
    cairo
    dbus
    fontconfig
    gdk-pixbuf
    glib
    glib-networking # TLS for libsoup (AI providers, update check)
    gtk3
    libgcc
    libsoup_3
    openssl
    wayland
    webkitgtk_4_1
  ];

  unpackCmd = "dpkg-deb -x $curSrc source";

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r usr/* $out/
    # Absolute path: the app writes its own launcher to ~/.local/bin/markflowy
    # with a fixed store path, which shadows this package in PATH after updates.
    substituteInPlace $out/share/applications/*.desktop \
      --replace-fail "Exec=markflowy" "Exec=$out/bin/markflowy"
    runHook postInstall
  '';

  # xdg-open for links opened from the editor
  preFixup = ''
    gappsWrapperArgs+=(--prefix PATH : ${lib.makeBinPath [xdg-utils]})
  '';

  meta = {
    description = "Markdown editor with AI features";
    homepage = "https://www.markflowy.cc/";
    license = lib.licenses.agpl3Only;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    platforms = ["x86_64-linux"];
    mainProgram = "markflowy";
  };
})
