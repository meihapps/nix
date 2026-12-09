{
  inputs = {
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    autoclicke-rs = {
      url = "github:meihapps/autoclicke-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # eglantine supplies the nix builder; selevet is the source tree it builds
    eglantine = {
      url = "github:Eglantine-Community/Eglantine";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    selevet-eglantine = {
      url = "github:sylvieistaken/selevet-eglantine";
      flake = false;
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    librepods = {
      url = "github:librepods-org/librepods/linux/rust";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # noctalia family: no nixpkgs follows so noctalia.cachix.org hits
    luciole.url = "github:noctalia-dev/luciole/cachix";
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    noctalia-plugins-community = {
      url = "github:noctalia-dev/community-plugins";
      flake = false;
    };
    noctalia-plugins-official = {
      url = "github:noctalia-dev/official-plugins";
      flake = false;
    };
    recomplauncher = {
      url = "github:elripalda/RecompLauncher";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    umbriel.url = "github:noctalia-dev/umbriel/cachix";
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.home-manager.follows = "home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

outputs = inputs@{ self, agenix, chaotic, eglantine, home-manager, nixpkgs, zen-browser, ... }:
let
  remoteHostsFor = name: builtins.filter (h: h != name) (builtins.attrNames self.nixosConfigurations);
  remoteHosts = remoteHostsFor "happuter";
in
  {
    nixosConfigurations.happuter = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs remoteHosts; };
      modules = [
        agenix.nixosModules.default
        chaotic.nixosModules.nyx-cache
        chaotic.nixosModules.nyx-overlay
        chaotic.nixosModules.nyx-registry
        ./devices/happuter
        home-manager.nixosModules.home-manager
      ];
    };

    nixosConfigurations.happtop = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        agenix.nixosModules.default
        chaotic.nixosModules.nyx-cache
        chaotic.nixosModules.nyx-overlay
        chaotic.nixosModules.nyx-registry
        ./devices/happtop
        home-manager.nixosModules.home-manager
      ];
    };

    nixosConfigurations.happserver = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        agenix.nixosModules.default
        ./devices/happserver
        home-manager.nixosModules.home-manager
      ];
    };

    devShells.x86_64-linux.playwright =
      let pkgs = nixpkgs.legacyPackages.x86_64-linux;
      in pkgs.mkShell {
        packages = [ pkgs.nodejs pkgs.playwright-driver.browsers ];
        PLAYWRIGHT_BROWSERS_PATH = "${pkgs.playwright-driver.browsers}";
        PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
      };

    templates = {
      rust = {
        path = ./templates/rust;
        description = "Rust dev shell with toolchain from rust-toolchain.toml";
      };
      rust-wasm = {
        path = ./templates/rust-wasm;
        description = "Rust wasm dev shell with trunk and the wasm32 target";
      };
    };
  };
}
