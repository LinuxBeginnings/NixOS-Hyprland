# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
{
  description = "KoolDots -- NixOS-Hyprland";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #  To build from source, not recommended
    # hyprland = {
    #   url = "git+https://github.com/hyprwm/Hyprland?submodules=1";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    waybar = {
      url = "github:alexays/waybar";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #  AGS v1 is pinned to an older nixpkgs because it still uses
    #  nodePackages.typescript, which nixpkgs 26.05 removed.
    nixpkgs-ags.url = "github:nixos/nixpkgs/nixos-24.11";

    ags = {
      type = "github";
      owner = "aylur";
      repo = "ags";
      ref = "v1";
      inputs.nixpkgs.follows = "nixpkgs-ags";
    };

    catppuccin = {
      url = "github:catppuccin/nix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #  ghee - git, as a place you leave open (packaged by upstream)
    #  v0.1.6 is the last tag built with zig_0_16, which 26.05 ships
    ghee = {
      url = "git+https://justaguy.dev/drew/ghee?ref=refs/tags/v0.1.6";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #  butterpal - wallpaper palette generator for the butter setups
    butterpal = {
      url = "git+https://justaguy.dev/drew/butterpal";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    ags,
    ...
  }: let
    system = "x86_64-linux";
    host = "jak-hl";
    username = "dwilliams";

    pkgs = import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
      };
    };
    waybarWeatherPkg = pkgs.callPackage ./pkgs/waybar-weather.nix {};
  in {
    packages.${system} = {
      waybar-weather = waybarWeatherPkg;
    };
    #  `nix flake check` builds these. Nix evaluates the nixosConfigurations
    #  output by itself, so the system is covered without a toplevel build.
    checks.${system} = {
      #  Fails when a .nix file is not Alejandra-formatted. Only the .nix files
      #  are copied into the store, not the assets.
      formatting = let
        nixSources = nixpkgs.lib.fileset.toSource {
          root = ./.;
          fileset = nixpkgs.lib.fileset.fileFilter (file: file.hasExt "nix") ./.;
        };
      in
        pkgs.runCommand "check-alejandra"
        {
          nativeBuildInputs = [pkgs.alejandra];
        } ''
          alejandra --check ${nixSources}
          touch $out
        '';
    };
    nixosConfigurations = {
      "${host}" = nixpkgs.lib.nixosSystem rec {
        specialArgs = {
          inherit system;
          inherit inputs;
          inherit username;
          inherit host;
        };
        modules = [
          ./hosts/${host}/config.nix
          # inputs.distro-grub-themes.nixosModules.${system}.default
          ./modules/overlays.nix # nixpkgs overlays (CMake policy fixes)
          ./modules/quickshell.nix # quickshell module
          ./modules/hyprland.nix # Hyprland session (enable, polkit agent, session pkgs)
          ./modules/packages.nix # Software packages
          # Allow broken packages (btop CUDA build needs this)
          {nixpkgs.config.allowBroken = true;}
          ./modules/fonts.nix # Fonts packages
          ./modules/portals.nix # portal
          ./modules/theme.nix # Set dark theme
          ./modules/ly.nix # ly greater with matrix animation
          ./modules/nh.nix # nix helper
          inputs.catppuccin.nixosModules.catppuccin
          # Integrate Home Manager as a NixOS module
          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "hm-bak";

            # Ensure HM modules can access flake inputs (e.g., inputs.nixvim)
            home-manager.extraSpecialArgs = {
              inherit
                inputs
                system
                username
                host
                ;
            };

            home-manager.users.${username} = {
              home.username = username;
              home.homeDirectory = "/home/${username}";
              home.stateVersion = "24.05";

              # Import your copied HM modules
              imports = [
                ./modules/home/default.nix
              ];
            };
          }
        ];
      };
    };
    # Code formatter (the same Alejandra run by checks.${system}.formatting)
    formatter.x86_64-linux = pkgs.alejandra;
  };
}
