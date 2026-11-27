{
  description = "Brave Origin, nightly channel";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    # The only Linux build Brave publishes for this channel.
    system = "x86_64-linux";
  in {
    packages.${system} = {
      brave-origin-nightly = nixpkgs.legacyPackages.${system}.callPackage ./package.nix {};
      default = self.packages.${system}.brave-origin-nightly;
    };

    # Builds the browser against the nixpkgs of whoever applies the overlay.
    overlays.default = final: _prev: {
      brave-origin-nightly = final.callPackage ./package.nix {};
    };
  };
}
