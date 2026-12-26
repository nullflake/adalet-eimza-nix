{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.adalet-eimza;
in
{
  options.programs.adalet-eimza = {
    enable = lib.mkEnableOption "Adalet E-İmza, the e-signature client for the UYAP web portals";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./package.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ./package.nix { }";
      description = "Package to install.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Smart card readers and USB tokens, including the generic CCID driver
    services.pcscd.enable = true;

    environment.systemPackages = [ cfg.package ];
  };
}
