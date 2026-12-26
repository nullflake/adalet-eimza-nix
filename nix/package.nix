{
  lib,
  stdenvNoCC,
  fetchurl,
  copyDesktopItems,
  dpkg,
  makeDesktopItem,
  makeShellWrapper,
  callPackage,

  # Runtime
  jdk21,
  pcsclite,

  # Tray libraries loaded through JNA
  glib,
  gtk3,
  libappindicator,

  # Commands used by the bundled systemInfo.sh
  bash,
  coreutils,
  gawk,
  gnugrep,
  hostname,
  iproute2,
}:
let
  source = (lib.importJSON ./sources.json).adalet-eimza;

  trayLibs = lib.makeLibraryPath [
    glib
    gtk3
    libappindicator
  ];

  # The card scan starts a second Java process that inherits only the
  # environment, so the library path cannot be a plain launcher flag.
  javaToolOptions = "-Dsun.security.smartcardio.library=${lib.getLib pcsclite}/lib/libpcsclite.so.1";

  # Opened by bare file name, also from the card scan process.
  cardDrivers = lib.makeLibraryPath [ (callPackage ./libakisp11.nix { }) ];

  # Same options as the upstream launcher.
  javaFlags = [
    "--add-modules=java.logging,java.management,java.desktop,java.security.jgss,jdk.crypto.cryptoki"
    "--add-exports=jdk.crypto.cryptoki/sun.security.pkcs11.wrapper=ALL-UNNAMED"
    "--add-opens=java.base/java.lang=ALL-UNNAMED"
    "--add-opens=java.base/java.util=ALL-UNNAMED"
    "--add-opens=java.smartcardio/sun.security.smartcardio=ALL-UNNAMED"
    "-Xmx512m"
    "-Dfile.encoding=UTF-8"
    "-Djava.net.useSystemProxies=true"
    "-Djna.library.path=${trayLibs}"
  ];
in
stdenvNoCC.mkDerivation {
  pname = "adalet-eimza";
  inherit (source) version;

  src = fetchurl { inherit (source) url hash; };

  __structuredAttrs = true;
  strictDeps = true;

  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [
    copyDesktopItems
    dpkg
    makeShellWrapper
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "adalet-eimza";
      desktopName = "Adalet E-İmza";
      comment = "UYAP için elektronik imza uygulaması";
      exec = "adalet-eimza";
      icon = "adalet-eimza-tray";
      categories = [
        "Office"
        "Utility"
      ];
      keywords = [
        "uyap"
        "eimza"
        "imza"
      ];
    })
  ];

  # Only the application archive and icons are used; the bundled Java runtime,
  # apt source and systemd unit are left out.
  installPhase = ''
    runHook preInstall

    jar="$out/share/java/adalet-eimza.jar"
    install -Dm644 "usr/lib/adalet-eimza-tray/lib/app/eimza-tray-${source.version}.jar" "$jar"

    mkdir -p "$out/share/icons"
    cp -r usr/share/icons/hicolor "$out/share/icons"

    # Without the AWT variable, windows stay blank on compositors such as Umbriel
    # and Hyprland.
    makeShellWrapper ${lib.getExe jdk21} "$out/bin/adalet-eimza" \
      --set JAVA_TOOL_OPTIONS ${lib.escapeShellArg javaToolOptions} \
      --set-default _JAVA_AWT_WM_NONREPARENTING 1 \
      --prefix LD_LIBRARY_PATH : ${cardDrivers} \
      --prefix PATH : ${
        lib.makeBinPath [
          bash
          coreutils
          gawk
          gnugrep
          hostname
          iproute2
        ]
      } \
      --add-flags ${lib.escapeShellArg (lib.escapeShellArgs javaFlags)} \
      --add-flags "-jar $jar"

    runHook postInstall
  '';

  meta = {
    description = "Ministry of Justice e-signature client for the UYAP web portals";
    homepage = "https://eimza.adalet.gov.tr";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "adalet-eimza";
  };
}
