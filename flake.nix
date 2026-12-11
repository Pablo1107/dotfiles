{
  description = "A Home Manager flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-25_11.url = "github:nixos/nixpkgs/nixos-25.11";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-25.05";
    nixpkgs-24_11.url = "github:nixos/nixpkgs/nixos-24.11";
    nixpkgs-23_11.url = "github:nixos/nixpkgs/nixos-23.11";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    darwin.url = "github:lnl7/nix-darwin/master";
    darwin.inputs.nixpkgs.follows = "nixpkgs";
    nur.url = "github:nix-community/NUR";
    nixgl.url = "github:guibou/nixGL";
    emacs-overlay.url = "github:nix-community/emacs-overlay";
    emacs-overlay.inputs.nixpkgs.follows = "nixpkgs";
    emacs-overlay.inputs.nixpkgs-stable.follows = "nixpkgs-stable";
    declarative-cachix.url = "github:jonascarpay/declarative-cachix";
    nix-on-droid.url = "github:t184256/nix-on-droid";
    nix-on-droid.inputs.nixpkgs.follows = "nixpkgs";
    nix-on-droid.inputs.home-manager.follows = "home-manager";
    impermanence.url = "github:nix-community/impermanence/home-manager-v1";
    nix-index-database.url = "github:Mic92/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
    hyprland.url = "github:hyprwm/Hyprland";
    jail-nix.url = "git+https://git.sr.ht/~alexdavid/jail.nix";
    emacs-copilot = {
      url = "github:copilot-emacs/copilot.el";
      flake = false;
    };
    firefox-csshacks = {
      url = "github:MrOtherGuy/firefox-csshacks";
      flake = false;
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    chaotic = {
      url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "darwin";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    secrets = {
      # https://github.com/NixOS/nix/issues/3991#issuecomment-687897594
      url = "git+file:///home/pablo/nix-secrets";
    };
    nix-std.url = "github:chessai/nix-std";
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    paisa = {
      url = "github:ananthakumaran/paisa";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvf = {
      url = "github:notashelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mobile-nixos = {
      url = "github:mobile-nixos/mobile-nixos";
      flake = false;
    };
    gnome-mobile = {
      url = "github:chuangzhu/nixpkgs-gnome-mobile";
    };
    nix-software-center.url = "github:snowfallorg/nix-software-center";
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    adventurelog = {
      url = "git+https://codeberg.org/totoroot/adventurelog-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, nixpkgs-stable, nixpkgs-24_11, nixpkgs-23_11, home-manager, darwin, nur, emacs-overlay, nixgl, declarative-cachix, nix-on-droid, impermanence, hyprland, nix-index-database, disko, chaotic, agenix, spicetify-nix, mobile-nixos, gnome-mobile, nix-software-center, nix-minecraft, nix-flatpak, adventurelog, ... }@inputs:
    let
      nixpkgsConfig = {
        config = {
          allowUnfree = true;
          # gtk2 is still in the steam runtime; nixpkgs plans to drop it in 27.05
          problems.handlers."gtk+".broken = "warn";
          # buildPlatform.system = "x86_64-linux";
          # hostPlatform.system = "aarch64-linux";
          permittedInsecurePackages = [
            "immich-2.7.5"
          ];
          # self.nixpkgs.lib.optional (self.nixpkgs.obsidian.version == "1.4.16")
        };
        overlays = with builtins; [
          nixgl.overlay
          emacs-overlay.overlay
          nix-index-database.overlays.nix-index
          nur.overlays.default
          gnome-mobile.overlays.default
          nix-software-center.overlay
          nix-minecraft.overlay
          (import ./overlays/wrapWine.nix)
          # python openexr 3.5.4 in nixos-26.11 needs build>=1.6.1 and scikit-build-core>=1.1.1,
          # which the release does not have, so immich-ml fails to build. Use the 3.5.2 source.
          (final: prev:
            let up = inputs.nixpkgs-unstable.legacyPackages.${prev.stdenv.hostPlatform.system}.python3Packages.openexr; in {
              pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
                (pyfinal: pyprev: {
                  openexr = pyprev.openexr.overrideAttrs { inherit (up) version src postPatch; };
                })
              ];
            })
        ] ++ map (n: import ("${./overlays}/${n}")) (filter (file: !isNull (match ".*\.nix$" file)) (attrNames (readDir ./overlays)));
      };
      nixConfig = {
        nix.registry.nixpkgs.flake = nixpkgs;
        nix.registry.dotfiles.flake = self;
        home.sessionVariables = {
          NIX_PATH = "nixpkgs=${nixpkgs}:dotfiles=${self}";
        };
      };

      # not ready yet :(
      # lib = nixpkgs.lib.extend
      #   (self: super: { my = import ./lib { inherit pkgs inputs; lib = self; }; });

      myLib = import ./lib { inherit nixpkgs; };

      hmModuleConfig = system: {
        home-manager = {
          backupFileExtension = "backup";
          useGlobalPkgs = true;
          useUserPackages = true;
          sharedModules = [ ] ++ hmModules;
          extraSpecialArgs = (commonSpecialArgs system);
        };
      };

      # creates a list of all the modules, e.g. [ ./modules/dunst.nix ./modules/emacs.nix etc... ]
      hmModules = with builtins; [
        declarative-cachix.homeManagerModules.declarative-cachix-experimental
        impermanence.nixosModules.home-manager.impermanence
        nix-index-database.homeModules.nix-index
        nixConfig
        agenix.homeManagerModules.default
        spicetify-nix.homeManagerModules.default
        nix-flatpak.homeManagerModules.nix-flatpak
        # ./secrets/default.nix
      ] ++ (map (n: "${./modules/home-manager}/${n}") (filter (name: nixpkgs.lib.hasSuffix ".nix" name) (attrNames (readDir ./modules/home-manager))));
      darwinModules = system: [
        home-manager.darwinModules.home-manager
        agenix.darwinModules.default
        (hmModuleConfig system)
        # ./secrets/default.nix
      ] ++ map (n: "${./modules/darwin}/${n}") (builtins.attrNames (builtins.readDir ./modules/darwin));
      nixosModules = system: [
        disko.nixosModules.disko
        declarative-cachix.nixosModules.declarative-cachix
        chaotic.nixosModules.default
        agenix.nixosModules.default
        home-manager.nixosModules.home-manager
        nix-minecraft.nixosModules.minecraft-servers
        adventurelog.nixosModules.adventurelog
        # impermanence.nixosModules.impermanence
        (hmModuleConfig system)
        { nixpkgs = nixpkgsConfig; }
        # ./secrets/default.nix
      ] ++ map (n: "${./modules/nixos}/${n}") (builtins.attrNames (builtins.readDir ./modules/nixos));

      nixpkgs-patched = with self.nixpkgs; applyPatches {
        name = "nixpkgs-patched";
        src = inputs.nixpkgs;
        patches = [
          # example
          # # https://github.com/NixOS/nixpkgs/pull/354969
          # (fetchpatch {
          #   name = "ollama: 0.3.12 -> 0.4.1";
          #   url = "https://patch-diff.githubusercontent.com/raw/NixOS/nixpkgs/pull/354969.patch";
          #   hash = "sha256-pehGTyLWQ6pxsEvNRIuRc+gtGvF7cUcP9md9G+osw3g=";
          # })
          # (fetchpatch {
          #   name = "ollama: 0.12.6 -> 0.12.9";
          #   url = "https://patch-diff.githubusercontent.com/raw/NixOS/nixpkgs/pull/458349.patch";
          #   hash = "sha256-ElJI2SY6d19Ulg5UYvwpJOKZNX+3LR/jk8GmrB16IFs=";
          # })
          # (fetchpatch {
          #   name = "opencode: 1.0.10 -> 1.0.20";
          #   url = "https://patch-diff.githubusercontent.com/raw/NixOS/nixpkgs/pull/458411.patch";
          #   hash = "sha256-vn8I0dWgFd11wqq4v1BqFqU602xw2bJeD0s49WHqk3k=";
          # })
          # (fetchpatch {
          #   name = "vaultwarden: 1.34.1 -> 1.34.3; vaultwarden.webvault: 2025.5.0.0 -> 2025.7.0.0";
          #   url = "https://patch-diff.githubusercontent.com/raw/NixOS/nixpkgs/pull/429138.patch";
          #   hash = "sha256-3sR1dOCbEAvOtTp4yWDzOsyu1Fq70CdhMZdOSO+6zUI=";
          # })
        ];
      };

      commonSpecialArgs = system: {
        inherit myLib;
        inherit inputs;
        inherit nixpkgs;
        rootPath = ./.;
        pkgs-patched = import nixpkgs-patched {
          inherit system;
          config = nixpkgsConfig.config;
          overlays = nixpkgsConfig.overlays;
        };
        pkgs-unstable = import nixpkgs-unstable {
          inherit system;
          config = nixpkgsConfig.config;
          overlays = nixpkgsConfig.overlays;
        };
        pkgs-stable = import nixpkgs-stable {
          inherit system;
          config = nixpkgsConfig.config;
          overlays = nixpkgsConfig.overlays;
        };
        pkgs-24_11 = import nixpkgs-24_11 {
          inherit system;
          config = nixpkgsConfig.config;
          overlays = nixpkgsConfig.overlays;
        };
        pkgs-23_11 = import nixpkgs-23_11 {
          inherit system;
          config = nixpkgsConfig.config;
          overlays = nixpkgsConfig.overlays;
        };
        packages = self.packages.${system};
      };

      # System types to support.
      supportedSystems = [ "x86_64-linux" "aarch64-darwin" ];

      # Helper function to generate an attrset '{ x86_64-linux = f "x86_64-linux"; ... }'.
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      # Nixpkgs instantiated for supported system types.
      nixpkgsFor = forAllSystems (system: import nixpkgs {
        inherit system;
        config = nixpkgsConfig.config;
        overlays = nixpkgsConfig.overlays;
      });
    in
    {
      homeConfigurations = {
        pablo = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgsFor.x86_64-linux;
          extraSpecialArgs = (commonSpecialArgs "x86_64-linux");
          modules = [
            ./hosts/t14s/home.nix
          ] ++ hmModules;
        };
        deck = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgsFor.x86_64-linux;
          extraSpecialArgs = (commonSpecialArgs "x86_64-linux");
          modules = [
            ./hosts/deck/home.nix
          ] ++ hmModules;
        };
        darwin = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgsFor.aarch64-darwin;
          extraSpecialArgs = (commonSpecialArgs "aarch64-darwin");
          modules = [
	    ./hosts/darwin/home.nix
            {
              home = {
                username = "pablo.dealbera";
                homeDirectory = "/Users/pablo.dealbera";
              };
            }
          ] ++ hmModules;
        };
        codespace = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgsFor.x86_64-linux;
          extraSpecialArgs = (commonSpecialArgs "x86_64-linux");
          modules = [
	    ./hosts/codespace/home.nix
            {
              home = {
                username = "codespace";
                homeDirectory = "/home/codespace";
              };
            }
          ] ++ hmModules;
        };
      };
      darwinConfigurations.FQ3VX4RWV4 = darwin.lib.darwinSystem rec {
        system = "aarch64-darwin";
        specialArgs = (commonSpecialArgs system);
        modules = (darwinModules system) ++ [
          ./hosts/darwin/nix-darwin.nix
          {
            home-manager.users."pablo.dealbera.ctr" = { pkgs, ... }: {
              imports = [
                ./hosts/darwin/home.nix
              ];
              home = {
                username = "pablo.dealbera.ctr";
                homeDirectory = "/Users/pablo.dealbera.ctr";
              };
            };
          }
        ];
      };
      nixOnDroidConfigurations = {
        default = nix-on-droid.lib.nixOnDroidConfiguration {
          modules = [
            ./hosts/sm-f936b/nix-on-droid.nix
            {
              home-manager.config = { pkgs, ... }: {
                imports = [ ./hosts/sm-f936b/home.nix ];
              };
            }
          ] ++ (hmModuleConfig "aarch64-linux");
          extraSpecialArgs = (commonSpecialArgs "aarch64-linux");
          # your own pkgs instance (see nix-on-droid.overlay for useful additions)
          pkgs = import nixpkgs {
            system = "aarch64-linux";
            config = nixpkgsConfig.config;
            overlays = [
              nix-on-droid.overlays.default
            ] ++ nixpkgsConfig.overlays;
          };
        };
      };
      nixosConfigurations.rpi = nixpkgs.lib.nixosSystem rec {
        system = "aarch64-linux";
        specialArgs = (commonSpecialArgs system);
        modules = (nixosModules system) ++ [
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
          ./hosts/rpi/nixos.nix
          {
            # Disable zstd compression
            sdImage.compressImage = false;

            home-manager.users.pablo = { pkgs, ... }: {
              imports = [ ./hosts/rpi/home.nix ];
            };
          }
        ];
      };
      nixosConfigurations.vm = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          "${nixpkgs}/nixos/modules/virtualisation/vmware-image.nix"
          ./hosts/vm/nixos.nix
          {
            config = {
              vmware.baseImageSize = 32 * 1024;
            };
          }
        ];
      };
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem rec {
        system = "x86_64-linux";
        specialArgs = (commonSpecialArgs system);
        modules = (nixosModules system) ++ [
          ./hosts/server/nixos.nix
          {
            home-manager.users.pablo = { pkgs, ... }: {
              imports = [ ./hosts/server/home.nix ];
            };
            home-manager.users.root = { pkgs, ... }: {
              imports = [ ./hosts/server/root-home.nix ];
            };
          }
        ];
      };
      nixosConfigurations.enchilada = nixpkgs.lib.nixosSystem rec {
        system = "aarch64-linux";
        modules = (nixosModules system) ++ [
          (import "${mobile-nixos}/lib/configuration.nix" { device = "oneplus-enchilada"; })
          gnome-mobile.nixosModules.gnome-mobile
          ./hosts/enchilada/nixos.nix
          {
            home-manager.users.pablo = { pkgs, ... }: {
              imports = [ ./hosts/rpi/home.nix ];
            };
          }
        ];
        specialArgs = (commonSpecialArgs system);
      };
      devShell = myLib.forAllSystems (system:
        let
          pkgs = myLib.nixpkgsFor.${system};
        in
        pkgs.mkShell {
          buildInputs = with pkgs; [
            # just
            # rpiboot
            nixos-rebuild
            # agenix.packages.${system}.default
          ];
        }
      );
      templates = {
        default = {
          description = "My flake template";
          path = ./template/default;
        };
        python = {
          description = "Python and Latex devenv template";
          path = ./template/python;
        };
      };
      nixpkgs = import nixpkgs {
        system = "x86_64-linux";
        config = nixpkgsConfig.config;
        overlays = nixpkgsConfig.overlays;
      };

      packages = forAllSystems (system:
        let
          pkgs = nixpkgsFor.${system};
        in
        {
          # default = (inputs.nvf.lib.neovimConfiguration {
          #   inherit pkgs;
          #   modules = [ ./packages/nvf.nix ];
          # }).neovim;
        } // {
          somewm = pkgs.callPackage ./packages/somewm.nix { };
          # Jailed with jail.nix: only the War of Dots replay folders (read-only)
          # and ~/videos/wod-replays (read-write, seen as ~/Videos, the default
          # export dir) are visible. The app finds the replays through the fake
          # Steam roots set in STEAM_DIR / STEAM_PATH.
          more-of-dots =
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/more-of-dots.nix { };
              wod = "steamapps/common/War of Dots/replays";
              jailed = jail "more-of-dots" app (_: [
              c.gui
              c.gpu
              (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/local.more-of-dots ~/.cache/local.more-of-dots ~/videos/wod-replays'')
              (c.rw-bind (c.noescape "~/.local/share/local.more-of-dots") (c.noescape "~/.local/share/local.more-of-dots"))
              (c.rw-bind (c.noescape "~/.cache/local.more-of-dots") (c.noescape "~/.cache/local.more-of-dots"))
              (c.rw-bind (c.noescape "~/videos/wod-replays") (c.noescape "~/Videos"))
              (c.ro-bind "/games/SteamLibrary/${wod}" "/steam/0/${wod}")
              (c.set-env "STEAM_DIR" "/steam/0")
            ]);
            in
            pkgs.symlinkJoin {
              inherit (app) name meta;
              # First path wins on conflicts, so the jailed bin/ shadows the
              # original; the desktop entry and icon come from the app.
              paths = [ jailed app ];
            };
          lichii = pkgs.callPackage ./packages/lichii.nix { };
        }
      ) // {
        "aarch64-linux" = {
          enchilada-mobile-images = self.nixosConfigurations.enchilada.config.mobile.outputs.android.android-fastboot-images;
        };
      };
    };
}
