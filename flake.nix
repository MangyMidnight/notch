{
  description = "A notch at the top of the screen: music, weather, temperatures and batteries";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      forAll =
        f: nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (s: f nixpkgs.legacyPackages.${s});
    in
    {
      packages = forAll (pkgs: rec {
        notchd = pkgs.callPackage ./nix/package.nix { };
        notch = notchd; # its name before 2026-12-15
        default = notchd;
      });
      overlays.default = final: _: rec {
        notchd = final.callPackage ./nix/package.nix { };
        notch = notchd;
      };
      nixosModules.default = ./nix/nixos.nix;
      homeManagerModules.default = ./nix/home-manager.nix;
      formatter = forAll (pkgs: pkgs.nixfmt);
      checks = forAll (
        pkgs:
        import ./nix/checks.nix {
          inherit pkgs;
          notch = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
          src = ./.;
        }
      );
    };
}
