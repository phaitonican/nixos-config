{
  description = "NixOS configuration for host \"nixos\"";

  # Usage:
  #   nh os switch . --update     # update inputs and activate
  #   nh os switch .
  #   nh os build .
  #   nix flake update            # update flake.lock without rebuilding
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    {
      self,
      nixpkgs,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        modules = [ ./hosts/nixos ];
      };

      # `nix build` builds the complete system closure.
      packages.${system}.default = self.nixosConfigurations.nixos.config.system.build.toplevel;

      # `nix fmt` formats the Nix files in this repository.
      formatter.${system} = pkgs.nixfmt-tree;
    };
}
