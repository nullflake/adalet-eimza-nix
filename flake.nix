{
  description = "Adalet E-İmza, the e-signature client for the UYAP web portals, packaged for NixOS";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      # The upstream application and card driver are proprietary.
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate =
          pkg:
          builtins.elem (nixpkgs.lib.getName pkg) [
            "adalet-eimza"
            "libakisp11"
          ];
      };
    in
    {
      packages.${system}.default = pkgs.callPackage ./nix/package.nix { };

      # Run 'nix run .#update' to follow the upstream releases.
      apps.${system}.update = {
        type = "app";
        program = nixpkgs.lib.getExe (
          pkgs.writeShellApplication {
            name = "update";
            runtimeInputs = [
              pkgs.curl
              pkgs.jq
              pkgs.nix
            ];
            text = builtins.readFile ./nix/update.sh;
          }
        );
        meta.description = "Update the upstream versions in nix/sources.json";
      };

      nixosModules.default = ./nix/module.nix;

      checks.${system} = {
        default = self.packages.${system}.default;
        nixos = pkgs.testers.runNixOSTest ./nix/test.nix;
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
