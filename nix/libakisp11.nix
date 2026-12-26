# PKCS#11 driver for AKİS cards, taken from TÜBİTAK's Akia package.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  dpkg,
  unzip,
  pcsclite,
}:
let
  source = (lib.importJSON ./sources.json).libakisp11;
in
stdenv.mkDerivation {
  pname = "libakisp11";
  inherit (source) version;

  src = fetchurl { inherit (source) url hash; };

  __structuredAttrs = true;
  strictDeps = true;

  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    unzip
  ];

  buildInputs = [
    (lib.getLib pcsclite)
    (lib.getLib stdenv.cc.cc)
  ];

  unpackPhase = ''
    runHook preUnpack

    unzip -q "$src" -d archive
    dpkg-deb -x "$(find archive -type f -name '*.deb')" .

    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 opt/Akia/libakisp11.so "$out/lib/libakisp11.so"
    runHook postInstall
  '';

  meta = {
    description = "PKCS#11 driver for TÜBİTAK AKİS smart cards";
    homepage = "https://akiskart.bilgem.tubitak.gov.tr";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
  };
}
