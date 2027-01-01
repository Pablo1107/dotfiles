{
  description = "A Home Manager flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    # enchilada's own unstable: the mobile-nixos fork's camera patches assert
    # libcamera 0.7.2 (unstable has 0.8.0). Move it back to nixos-unstable once
    # the fork rebases them.
    nixpkgs-enchilada.url = "github:nixos/nixpkgs/d5cc6833999746cffdfe0598f7bc801a57b887a9";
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
    # mwlaboratories' fork: newer sdm845 kernel and more OnePlus 6 (enchilada) hardware
    mobile-nixos = {
      url = "github:mwlaboratories/mobile-nixos/main";
      flake = false;
    };
    gnome-mobile = {
      url = "github:chuangzhu/nixpkgs-gnome-mobile";
    };
    nix-software-center.url = "github:snowfallorg/nix-software-center";
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    easyanticheat-eos = {
      url = "github:nonetrix/eac-services-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # don't follow our nixpkgs: the pinned overlay needs its own revision for cache hits
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel";
    adventurelog = {
      url = "git+https://codeberg.org/totoroot/adventurelog-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, nixpkgs-stable, nixpkgs-24_11, nixpkgs-23_11, home-manager, darwin, nur, emacs-overlay, nixgl, nix-on-droid, impermanence, hyprland, nix-index-database, disko, chaotic, agenix, spicetify-nix, mobile-nixos, gnome-mobile, nix-software-center, nix-minecraft, nix-flatpak, adventurelog, easyanticheat-eos, nix-cachyos-kernel, ... }@inputs:
    let
      nixpkgsConfig = {
        config = {
          allowUnfree = true;
          # windows.sdk (MSVC CRT + Windows SDK) for vodka-coop's host build
          microsoftVisualStudioLicenseAccepted = true;
          # gtk2 is still in the steam runtime; nixpkgs plans to drop it in 27.05
          problems.handlers."gtk+".broken = "warn";
          # buildPlatform.system = "x86_64-linux";
          # hostPlatform.system = "aarch64-linux";
          permittedInsecurePackages = [
            "immich-2.7.5"
            # only private repositories are insecure (unencrypted between nodes);
            # the server's seed (modules/nixos/radicle.nix) only seeds public ones
            "radicle-node-1.10.3"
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
          easyanticheat-eos.nixosModules.default
          nix-cachyos-kernel.nixosModules.cachyos-eac
          { nixpkgs.overlays = [ nix-cachyos-kernel.overlays.pinned ]; }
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
      # unstable, like the fork's own config (pinned: see nixpkgs-enchilada)
      nixosConfigurations.enchilada = inputs.nixpkgs-enchilada.lib.nixosSystem rec {
        system = "aarch64-linux";
        modules = (nixosModules system) ++ [
          (import "${mobile-nixos}/lib/configuration.nix" { device = "oneplus-enchilada"; })
          gnome-mobile.nixosModules.gnome-mobile
          ./hosts/enchilada/nixos.nix
          {
            # cross-compile the kernel on the PC instead of under aarch64 emulation
            mobile.boot.stage-1.kernel.buildOn = "x86_64-linux";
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
          # Not jailed.
          epic-games-launcher = pkgs.callPackage ./packages/epic-games-launcher.nix { };
          # Jailed with jail.nix: only the War of Dots replays, map images (read-only)
          # and ~/videos/wod-replays (read-write, seen as ~/Videos, the default
          # export dir) are visible. The app finds the replays through the fake
          # Steam roots set in STEAM_DIR / STEAM_PATH.
          more-of-dots =
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/more-of-dots.nix { };
              game = "steamapps/common/War of Dots";
              jailed = jail "more-of-dots" app (_: [
              c.gui
              c.gpu
              # Needed to upload a replay to the share service (copy link).
              c.network
              (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/local.more-of-dots ~/.cache/local.more-of-dots ~/videos/wod-replays'')
              (c.rw-bind (c.noescape "~/.local/share/local.more-of-dots") (c.noescape "~/.local/share/local.more-of-dots"))
              (c.rw-bind (c.noescape "~/.cache/local.more-of-dots") (c.noescape "~/.cache/local.more-of-dots"))
              (c.rw-bind (c.noescape "~/videos/wod-replays") (c.noescape "~/Videos"))
              (c.ro-bind "/games/SteamLibrary/${game}/replays" "/steam/0/${game}/replays")
              # Map images used for the replay thumbnails.
              (c.ro-bind "/games/SteamLibrary/${game}/assets" "/steam/0/${game}/assets")
              (c.ro-bind "/games/SteamLibrary/${game}/map_editor" "/steam/0/${game}/map_editor")
              (c.set-env "STEAM_DIR" "/steam/0")
            ]);
            in
            pkgs.symlinkJoin {
              inherit (app) name meta;
              # First path wins on conflicts, so the jailed bin/ shadows the
              # original; the desktop entry and icon come from the app.
              paths = [ jailed app ];
            };
          # Jailed with jail.nix: only its own config/data/cache dirs, ~/Emulation
          # (ROMs, keys, firmware; read-write) and /dev/input (controllers) are
          # visible. No network. It runs through the host XWayland (QT_QPA_PLATFORM=xcb).
          lichii =
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/lichii.nix { };
              jailed = jail "lichii" app (_: [
                c.gui
                c.gpu
                # Host X (xwayland-satellite) instead of c.xwayland: the in-jail
                # Xwayland has no glamor/DRI3, so Vulkan can't present and the
                # emulator crashes on game start. Weaker isolation, X isn't a boundary.
                c.unsafe-x11
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.config/lichii ~/.local/share/lichii ~/.cache/lichii'')
                (c.rw-bind (c.noescape "~/.config/lichii") (c.noescape "~/.config/lichii"))
                (c.rw-bind (c.noescape "~/.local/share/lichii") (c.noescape "~/.local/share/lichii"))
                (c.rw-bind (c.noescape "~/.cache/lichii") (c.noescape "~/.cache/lichii"))
                (c.rw-bind (c.noescape "~/Emulation") (c.noescape "~/Emulation"))
                # c.gpu only binds DRI nodes; the RTX 3090 needs the NVIDIA ones.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/nvidiactl /dev/nvidiactl --dev-bind-try /dev/nvidia0 /dev/nvidia0 --dev-bind-try /dev/nvidia-modeset /dev/nvidia-modeset --dev-bind-try /dev/nvidia-uvm /dev/nvidia-uvm --dev-bind-try /dev/nvidia-uvm-tools /dev/nvidia-uvm-tools --dev-bind-try /dev/nvidia-caps /dev/nvidia-caps")
                (c.try-ro-bind "/proc/driver/nvidia" "/proc/driver/nvidia")
                # Gamepads / controllers.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/input /dev/input")
                (c.try-ro-bind "/run/udev" "/run/udev")
                # SDL/udev enumerate controllers via sysfs and talk to many of them over hidraw.
                (c.try-ro-bind "/sys/class/input" "/sys/class/input")
                (c.try-ro-bind "/sys/class/hidraw" "/sys/class/hidraw")
                (c.try-ro-bind "/sys/devices" "/sys/devices")
                (c.add-runtime ''
                  for d in /dev/hidraw*; do
                    [ -e "$d" ] && RUNTIME_ARGS+=(--dev-bind "$d" "$d")
                  done
                '')
              ]);
            in
            pkgs.symlinkJoin {
              inherit (app) name meta;
              paths = [ jailed app ];
            };
          # Jailed with jail.nix: only its own config/data/cache dirs, the GE-Proton
          # installs (read-only) and the game files (read-only) are visible. No
          # network by default: umu's Steam runtime, the shader compiler and the
          # optional runtimes must already be installed, and in-launcher downloads
          # and update checks fail. vodka.override { network = true; } allows them.
          # The launcher wants a writable install dir, so the release is copied to
          # ~/.local/share/vodka/app inside the jail on first run and after updates.
          vodka = pkgs.lib.makeOverridable ({ network ? false }:
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/vodka.nix { };
              streamline = pkgs.callPackage ./packages/streamline.nix { };
              game = c.noescape "~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
              entry = pkgs.writeShellApplication {
                name = "vodka";
                runtimeInputs = [ pkgs.coreutils ];
                text = ''
                  # Without GSettings schemas GTK has no font DPI (gtk-xft-dpi -1) and
                  # WebKitGTK derives a negative devicePixelRatio, breaking the layout.
                  export XDG_DATA_DIRS="${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}:${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
                  dir=~/.local/share/vodka/app
                  if [ "$(cat "$dir/.nix-store-path" 2>/dev/null)" != "${app}" ]; then
                    mkdir -p "$dir"
                    cp -rfT ${app}/share/vodka "$dir"
                    chmod -R u+w "$dir"
                    echo "${app}" > "$dir/.nix-store-path"
                  fi
                  exec "$dir/vodka-launcher" "$@"
                '';
              };
              jailed = jail "vodka" entry (_: [
                c.gui
                c.gpu
                c.time-zone
                # Wine/Proton window through host X (same reason as lichii).
                c.unsafe-x11
                c.open-urls-in-browser
                # The launcher hardcodes /usr/bin/xdg-open; only http(s) links reach
                # the host browser, opening folders is a no-op.
                (c.bind-pkg "/usr/bin/xdg-open" (pkgs.writeShellScript "xdg-open" ''exec browserchannel "$@"''))
                # The launcher runs the scripts as /bin/bash and resolves paths with
                # /usr/bin/realpath.
                (c.ro-bind "${pkgs.bash}/bin/bash" "/bin/bash")
                (c.ro-bind "${pkgs.coreutils}/bin/realpath" "/usr/bin/realpath")
                # Used by linux/setup.sh and linux/run.sh, and umu-run for Proton.
                (c.add-pkg-deps (with pkgs; [
                  bash gnugrep gnused gawk findutils which curl cabextract
                  gnutar gzip xz unzip umu-launcher glibcLocales
                ]))
                (c.set-env "LOCALE_ARCHIVE" "${pkgs.glibcLocales}/lib/locale/locale-archive")
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.config/vodka ~/.config/app.skuza.vodka ~/.local/share/vodka/umu ~/.local/share/app.skuza.vodka ~/.cache/vodka/umu ~/.cache/vodka/nvidia ~/.cache/app.skuza.vodka'')
                (c.rw-bind (c.noescape "~/.config/vodka") (c.noescape "~/.config/vodka"))
                (c.rw-bind (c.noescape "~/.config/app.skuza.vodka") (c.noescape "~/.config/app.skuza.vodka"))
                # App copy, saves (data/) and the Proton/Wine prefixes.
                (c.rw-bind (c.noescape "~/.local/share/vodka") (c.noescape "~/.local/share/vodka"))
                (c.rw-bind (c.noescape "~/.local/share/app.skuza.vodka") (c.noescape "~/.local/share/app.skuza.vodka"))
                (c.rw-bind (c.noescape "~/.cache/vodka") (c.noescape "~/.cache/vodka"))
                (c.rw-bind (c.noescape "~/.cache/app.skuza.vodka") (c.noescape "~/.cache/app.skuza.vodka"))
                # umu's own Steam runtime, kept apart from the host's.
                (c.rw-bind (c.noescape "~/.local/share/vodka/umu") (c.noescape "~/.local/share/umu"))
                (c.rw-bind (c.noescape "~/.cache/vodka/umu") (c.noescape "~/.cache/umu"))
              ] ++ (if network then [
                c.network
              ] else [
                # Offline: skip umu's runtime update check without HTTP retries.
                (c.set-env "UMU_RUNTIME_UPDATE" "0")
                (c.set-env "UMU_HTTP_RETRIES" "0")
              ]) ++ [
                # protonfixes' upscaler upgrades fetch a DLSS/Streamline/FSR manifest
                # every launch; VODKA brings its own DLLs.
                (c.set-env "PROTONFIXES_DISABLE_UPSCALERS" "1")
                # NVIDIA's driver shader cache; VODKA's pipeline blobs lean on it, so
                # without it most pipelines are rebuilt every run. No 1 GiB size cap.
                (c.rw-bind (c.noescape "~/.cache/vodka/nvidia") (c.noescape "~/.cache/nvidia"))
                (c.set-env "__GL_SHADER_DISK_CACHE_SKIP_CLEANUP" "1")
                # Proton's nvcuda.dll bridge to the host CUDA driver.
                (c.set-env "PROTON_NVIDIA_NVCUDA" "1")
                # Temporarily disabled: uses the launcher's own Streamline download.
                # Streamline 2.12 instead of the launcher's newer download, which
                # vkd3d-proton mishandles (packages/streamline.nix).
                # (c.ro-bind "${streamline}" "${streamline}")
                # (c.set-env "LARP_STREAMLINE_DIR" "${streamline}")
                # linux/common.sh looks for GE-Proton here.
                (c.ro-bind (c.noescape "~/.local/share/Steam/compatibilitytools.d") (c.noescape "~/.local/share/Steam/compatibilitytools.d"))
                (c.ro-bind game game)
                # c.gpu only binds DRI nodes; the RTX 3090 needs the NVIDIA ones.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/nvidiactl /dev/nvidiactl --dev-bind-try /dev/nvidia0 /dev/nvidia0 --dev-bind-try /dev/nvidia-modeset /dev/nvidia-modeset --dev-bind-try /dev/nvidia-uvm /dev/nvidia-uvm --dev-bind-try /dev/nvidia-uvm-tools /dev/nvidia-uvm-tools --dev-bind-try /dev/nvidia-caps /dev/nvidia-caps")
                (c.try-ro-bind "/proc/driver/nvidia" "/proc/driver/nvidia")
                # GPU detection: the launcher runs /usr/bin/nvidia-smi, else reads
                # /sys/class/drm/*/device and the driver's /sys/module version.
                (c.runtime-deep-ro-bind "/run/current-system/sw/bin/nvidia-smi")
                (c.unsafe-add-raw-args "--ro-bind-try /run/current-system/sw/bin/nvidia-smi /usr/bin/nvidia-smi")
                # It only queries nvidia-smi (name, VRAM) when it sees a single card,
                # so list just the NVIDIA ones; the iGPU stays usable via /dev/dri.
                (c.add-runtime ''
                  RUNTIME_ARGS+=(--tmpfs /sys/class/drm)
                  for card in /sys/class/drm/card[0-9]*; do
                    [[ $card == *-* ]] && continue
                    [ "$(cat "$card/device/vendor" 2>/dev/null)" = 0x10de ] || continue
                    RUNTIME_ARGS+=(--symlink "$(${pkgs.coreutils}/bin/realpath "$card")" "$card")
                  done
                '')
                (c.try-ro-bind "/sys/module" "/sys/module")
                (c.runtime-deep-ro-bind "/etc/os-release")
                # NVML needs it for the PCI bus id.
                (c.try-ro-bind "/sys/bus/pci" "/sys/bus/pci")
                # Gamepads / controllers.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/input /dev/input")
                (c.try-ro-bind "/run/udev" "/run/udev")
                (c.try-ro-bind "/sys/class/input" "/sys/class/input")
                (c.try-ro-bind "/sys/class/hidraw" "/sys/class/hidraw")
                (c.try-ro-bind "/sys/devices" "/sys/devices")
                (c.add-runtime ''
                  for d in /dev/hidraw*; do
                    [ -e "$d" ] && RUNTIME_ARGS+=(--dev-bind "$d" "$d")
                  done
                '')
              ]);
              desktop = pkgs.makeDesktopItem {
                name = "vodka";
                desktopName = "VODKA";
                exec = "vodka";
                categories = [ "Game" ];
              };
            in
            pkgs.symlinkJoin {
              inherit (app) name;
              meta = app.meta // { mainProgram = "vodka"; };
              paths = [ jailed desktop ];
            }) { };
          # 4PlayersCoop, jailed like vodka. It shares vodka's files: saves (data/),
          # the Proton prefix and umu runtime (read-write), launcher-config.json and
          # the optional runtimes in ~/.local/share/vodka/app (read-only). Its own
          # pipeline cache is ~/.cache/vodka-coop. Don't run it while vodka is
          # running: they share the prefix, and the jails can't see each other.
          # The release is copied to ~/.local/share/vodka-coop/app (ScriptHook VI
          # writes its logs and coop.ini under runtime/), keeping coop.ini on updates.
          # Run vodka once first (game path, Proton prefix, shader compiler).
          # nix run .#vodka-coop -- --check checks the setup without starting the game.
          vodka-coop = pkgs.lib.makeOverridable ({ network ? false }:
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/vodka-coop.nix { };
              streamline = pkgs.callPackage ./packages/streamline.nix { };
              game = c.noescape "~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
              entry = pkgs.writeShellApplication {
                name = "vodka-coop";
                runtimeInputs = [ pkgs.coreutils ];
                text = ''
                  dir=~/.local/share/vodka-coop/app
                  if [ "$(cat "$dir/.nix-store-path" 2>/dev/null)" != "${app}" ]; then
                    ini=$dir/runtime/shvi/coop.ini
                    [ ! -f "$ini" ] || cp "$ini" ~/.local/share/vodka-coop/coop.ini.keep
                    mkdir -p "$dir"
                    cp -rfT ${app}/share/vodka-coop "$dir"
                    chmod -R u+w "$dir"
                    [ ! -f ~/.local/share/vodka-coop/coop.ini.keep ] || mv ~/.local/share/vodka-coop/coop.ini.keep "$ini"
                    echo "${app}" > "$dir/.nix-store-path"
                  fi
                  exec bash "$dir/linux/play-coop.sh" "$@"
                '';
              };
              jailed = jail "vodka-coop" entry (_: [
                c.gui
                c.gpu
                c.time-zone
                # Wine/Proton window through host X (same reason as lichii).
                c.unsafe-x11
                # The scripts run as /bin/bash and resolve paths with /usr/bin/realpath.
                (c.ro-bind "${pkgs.bash}/bin/bash" "/bin/bash")
                (c.ro-bind "${pkgs.coreutils}/bin/realpath" "/usr/bin/realpath")
                # Used by play-coop.sh and linux/run.sh, and umu-run for Proton.
                (c.add-pkg-deps (with pkgs; [
                  bash gnugrep gnused gawk findutils which coreutils umu-launcher glibcLocales
                ]))
                (c.set-env "LOCALE_ARCHIVE" "${pkgs.glibcLocales}/lib/locale/locale-archive")
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/vodka-coop ~/.cache/vodka-coop ~/.local/share/vodka/data ~/.local/share/vodka/proton ~/.local/share/vodka/umu ~/.cache/vodka/umu ~/.cache/vodka/nvidia ~/.config/vodka ~/.local/share/vodka/app'')
                # App copy (ScriptHook VI logs, coop.ini) and the co-op pipeline cache.
                (c.rw-bind (c.noescape "~/.local/share/vodka-coop") (c.noescape "~/.local/share/vodka-coop"))
                (c.rw-bind (c.noescape "~/.cache/vodka-coop") (c.noescape "~/.cache/vodka-coop"))
                # vodka's saves, bindings.ini and coop-input.cfg.
                (c.rw-bind (c.noescape "~/.local/share/vodka/data") (c.noescape "~/.local/share/vodka/data"))
                # vodka's Proton prefix (it has the shader compiler).
                (c.rw-bind (c.noescape "~/.local/share/vodka/proton") (c.noescape "~/.local/share/vodka/proton"))
                (c.rw-bind (c.noescape "~/.local/share/vodka/umu") (c.noescape "~/.local/share/umu"))
                (c.rw-bind (c.noescape "~/.cache/vodka/umu") (c.noescape "~/.cache/umu"))
                # launcher-config.json, and DLSS, FSR, Streamline, MFG from vodka's install.
                (c.ro-bind (c.noescape "~/.config/vodka") (c.noescape "~/.config/vodka"))
                (c.ro-bind (c.noescape "~/.local/share/vodka/app") (c.noescape "~/.local/share/vodka/app"))
              ] ++ (if network then [
                c.network
              ] else [
                # Offline: skip umu's runtime update check without HTTP retries.
                (c.set-env "UMU_RUNTIME_UPDATE" "0")
                (c.set-env "UMU_HTTP_RETRIES" "0")
              ]) ++ [
                # protonfixes' upscaler upgrades fetch a DLSS/Streamline/FSR manifest
                # every launch; VODKA brings its own DLLs.
                (c.set-env "PROTONFIXES_DISABLE_UPSCALERS" "1")
                # NVIDIA's driver shader cache, shared with vodka, no size cap.
                (c.rw-bind (c.noescape "~/.cache/vodka/nvidia") (c.noescape "~/.cache/nvidia"))
                (c.set-env "__GL_SHADER_DISK_CACHE_SKIP_CLEANUP" "1")
                (c.set-env "PROTON_NVIDIA_NVCUDA" "1")
                # Temporarily disabled: uses the launcher's own Streamline download.
                # Streamline 2.12 instead of the launcher's newer download, which
                # vkd3d-proton mishandles (packages/streamline.nix).
                # (c.ro-bind "${streamline}" "${streamline}")
                # (c.set-env "LARP_STREAMLINE_DIR" "${streamline}")
                (c.ro-bind (c.noescape "~/.local/share/Steam/compatibilitytools.d") (c.noescape "~/.local/share/Steam/compatibilitytools.d"))
                (c.ro-bind game game)
                # c.gpu only binds DRI nodes; the RTX 3090 needs the NVIDIA ones.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/nvidiactl /dev/nvidiactl --dev-bind-try /dev/nvidia0 /dev/nvidia0 --dev-bind-try /dev/nvidia-modeset /dev/nvidia-modeset --dev-bind-try /dev/nvidia-uvm /dev/nvidia-uvm --dev-bind-try /dev/nvidia-uvm-tools /dev/nvidia-uvm-tools --dev-bind-try /dev/nvidia-caps /dev/nvidia-caps")
                (c.try-ro-bind "/proc/driver/nvidia" "/proc/driver/nvidia")
                (c.try-ro-bind "/sys/module" "/sys/module")
                (c.try-ro-bind "/sys/bus/pci" "/sys/bus/pci")
                # Up to four gamepads; the PlayStation ones are read over hidraw.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/input /dev/input")
                (c.try-ro-bind "/run/udev" "/run/udev")
                (c.try-ro-bind "/sys/class/input" "/sys/class/input")
                (c.try-ro-bind "/sys/class/hidraw" "/sys/class/hidraw")
                (c.try-ro-bind "/sys/devices" "/sys/devices")
                (c.add-runtime ''
                  for d in /dev/hidraw*; do
                    [ -e "$d" ] && RUNTIME_ARGS+=(--dev-bind "$d" "$d")
                  done
                '')
              ]);
              desktop = pkgs.makeDesktopItem {
                name = "vodka-coop";
                desktopName = "VODKA 4PlayersCoop";
                exec = "vodka-coop";
                terminal = true;
                categories = [ "Game" ];
              };
            in
            pkgs.symlinkJoin {
              inherit (app) name;
              meta = app.meta // { mainProgram = "vodka-coop"; };
              paths = [ jailed desktop ];
            }) { };
          # larp-more-better, jailed like vodka: only its own data/cache dirs, the
          # GE-Proton installs (read-only) and the game files (read-only) are
          # visible. It's Windows-only, so larp-launcher.exe runs through umu with
          # the newest GE-Proton (or PROTONPATH) in its own prefix. No network by
          # default: umu's Steam runtime must already be installed (first run:
          # nix run .#larp-more-better-online, which also lets the launcher download
          # the MFG Unlocker and VISE), update checks fail.
          # The launcher keeps lmb.toml, data/ and logs/ next to itself, so the
          # release is copied to ~/.local/share/larp-more-better/app on first run
          # and after updates. The launcher rejects folders under a reparse point,
          # and Wine reports the mounts behind X:\ (home) and Z:\ (/) as junctions,
          # so the game is bound to G:\XboxGames\GTA6, where it auto-detects it.
          larp-more-better = pkgs.lib.makeOverridable ({ network ? false }:
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/larp-more-better.nix { };
              game = c.noescape "~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
              entry = pkgs.writeShellApplication {
                name = "larp-more-better";
                runtimeInputs = with pkgs; [ coreutils findutils gnugrep umu-launcher ];
                text = ''
                  base=~/.local/share/larp-more-better
                  dir=$base/app
                  if [ "$(cat "$dir/.nix-store-path" 2>/dev/null)" != "${app}" ]; then
                    mkdir -p "$dir"
                    cp -rfT ${app}/share/larp-more-better "$dir"
                    chmod -R u+w "$dir"
                    echo "${app}" > "$dir/.nix-store-path"
                  fi
                  if [ -z "''${PROTONPATH:-}" ]; then
                    PROTONPATH=$(find ~/.local/share/Steam/compatibilitytools.d -mindepth 1 -maxdepth 1 -name 'GE-Proton*' | sort -V | tail -n1)
                    [ -n "$PROTONPATH" ] || { echo 'larp-more-better: no GE-Proton in ~/.local/share/Steam/compatibilitytools.d' >&2; exit 1; }
                  fi
                  export PROTONPATH WINEPREFIX=$base/proton GAMEID=umu-default
                  export STEAM_COMPAT_INSTALL_PATH=$dir
                  # bin/d3dcompiler_47.dll is Microsoft's, not Proton's builtin.
                  export WINEDLLOVERRIDES="''${WINEDLLOVERRIDES:+$WINEDLLOVERRIDES;}d3dcompiler_47=n"
                  # fault: on device loss vkd3d-proton reports the faulting address
                  # and command (VK_EXT_device_fault) in logs/vkd3d.log.
                  export VKD3D_CONFIG=''${VKD3D_CONFIG-pipeline_library_app_cache,fault}
                  export VKD3D_DEBUG=''${VKD3D_DEBUG-err} VKD3D_LOG_FILE=''${VKD3D_LOG_FILE-"Z:''${dir//\//\\}\\logs\\vkd3d.log"}
                  # The launcher raises the NVIDIA shader heap (DRS 0x1ABC0F) to the
                  # 2048 MiB it needs through a UAC prompt that never fires under
                  # Wine, so dxvk-nvapi reports it instead (larp-more-better#820).
                  export DXVK_NVAPI_DRS_SETTINGS=''${DXVK_NVAPI_DRS_SETTINGS-0x1ABC0F=0x80000000}
                  mkdir -p "$WINEPREFIX/pfx/dosdevices"
                  # G:\XboxGames\GTA6 is the game (bound by the jail), see above.
                  ln -sfn "$base/drive-g" "$WINEPREFIX/pfx/dosdevices/g:"
                  # Frame generation is blocked unless the registry says HAGS is on.
                  grep -qs '"HwSchMode"=dword:00000002' "$WINEPREFIX/pfx/system.reg" ||
                    umu-run reg add 'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' /v HwSchMode /t REG_DWORD /d 2 /f
                  cd "$dir"
                  # A Windows path keeps GE-Proton from routing it through a GUI shim.
                  exec umu-run "Z:''${dir//\//\\}\\larp-launcher.exe" "$@"
                '';
              };
              jailed = jail "larp-more-better" entry (_: [
                c.gui
                c.gpu
                c.time-zone
                # Wine/Proton window through host X (same reason as lichii).
                c.unsafe-x11
                c.open-urls-in-browser
                # Wine's winebrowser opens links with xdg-open.
                (c.add-pkg-deps [ (pkgs.writeShellScriptBin "xdg-open" ''exec browserchannel "$@"'') ])
                (c.ro-bind "${pkgs.bash}/bin/bash" "/bin/bash")
                (c.add-pkg-deps (with pkgs; [
                  bash coreutils gnugrep gnused gawk findutils which umu-launcher glibcLocales
                ]))
                (c.set-env "LOCALE_ARCHIVE" "${pkgs.glibcLocales}/lib/locale/locale-archive")
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/larp-more-better/umu ~/.cache/larp-more-better/umu ~/.cache/larp-more-better/nvidia'')
                # App copy (lmb.toml, saves, logs, shader cache) and the Proton prefix.
                (c.rw-bind (c.noescape "~/.local/share/larp-more-better") (c.noescape "~/.local/share/larp-more-better"))
                (c.rw-bind (c.noescape "~/.cache/larp-more-better") (c.noescape "~/.cache/larp-more-better"))
                # vodka's saves (same GDK containers), shared with vodka and vodka-coop:
                # don't run them at the same time.
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/vodka/data/7952987A/saves ~/.local/share/larp-more-better/app/data/7952987A/saves'')
                (c.rw-bind (c.noescape "~/.local/share/vodka/data/7952987A/saves") (c.noescape "~/.local/share/larp-more-better/app/data/7952987A/saves"))
                # umu's own Steam runtime, kept apart from the host's.
                (c.rw-bind (c.noescape "~/.local/share/larp-more-better/umu") (c.noescape "~/.local/share/umu"))
                (c.rw-bind (c.noescape "~/.cache/larp-more-better/umu") (c.noescape "~/.cache/umu"))
              ] ++ (if network then [
                c.network
              ] else [
                # Offline: skip umu's runtime update check without HTTP retries.
                (c.set-env "UMU_RUNTIME_UPDATE" "0")
                (c.set-env "UMU_HTTP_RETRIES" "0")
              ]) ++ [
                # protonfixes' upscaler upgrades fetch a DLSS/Streamline/FSR manifest
                # every launch; the release brings its own DLLs.
                (c.set-env "PROTONFIXES_DISABLE_UPSCALERS" "1")
                # NVIDIA's driver shader cache, no 1 GiB size cap.
                (c.rw-bind (c.noescape "~/.cache/larp-more-better/nvidia") (c.noescape "~/.cache/nvidia"))
                (c.set-env "__GL_SHADER_DISK_CACHE_SKIP_CLEANUP" "1")
                # Proton's nvcuda.dll bridge to the host CUDA driver (MFG-Unlocker).
                (c.set-env "PROTON_NVIDIA_NVCUDA" "1")
                (c.ro-bind (c.noescape "~/.local/share/Steam/compatibilitytools.d") (c.noescape "~/.local/share/Steam/compatibilitytools.d"))
                (c.ro-bind game game)
                (c.ro-bind game (c.noescape "~/.local/share/larp-more-better/drive-g/XboxGames/GTA6"))
                # c.gpu only binds DRI nodes; the RTX 3090 needs the NVIDIA ones.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/nvidiactl /dev/nvidiactl --dev-bind-try /dev/nvidia0 /dev/nvidia0 --dev-bind-try /dev/nvidia-modeset /dev/nvidia-modeset --dev-bind-try /dev/nvidia-uvm /dev/nvidia-uvm --dev-bind-try /dev/nvidia-uvm-tools /dev/nvidia-uvm-tools --dev-bind-try /dev/nvidia-caps /dev/nvidia-caps")
                (c.try-ro-bind "/proc/driver/nvidia" "/proc/driver/nvidia")
                (c.try-ro-bind "/sys/module" "/sys/module")
                (c.try-ro-bind "/sys/bus/pci" "/sys/bus/pci")
                # Gamepads / controllers (DualSense haptics over hidraw).
                (c.unsafe-add-raw-args "--dev-bind-try /dev/input /dev/input")
                (c.try-ro-bind "/run/udev" "/run/udev")
                (c.try-ro-bind "/sys/class/input" "/sys/class/input")
                (c.try-ro-bind "/sys/class/hidraw" "/sys/class/hidraw")
                (c.try-ro-bind "/sys/devices" "/sys/devices")
                (c.add-runtime ''
                  for d in /dev/hidraw*; do
                    [ -e "$d" ] && RUNTIME_ARGS+=(--dev-bind "$d" "$d")
                  done
                '')
              ]);
              desktop = pkgs.makeDesktopItem {
                name = "larp-more-better";
                desktopName = "LarpMoreBetter";
                exec = "larp-more-better";
                categories = [ "Game" ];
              };
            in
            pkgs.symlinkJoin {
              inherit (app) name;
              meta = app.meta // { mainProgram = "larp-more-better"; };
              paths = [ jailed desktop ];
            }) { };
          # Darner, jailed like larp-more-better: only its own data/cache dirs, the
          # GE-Proton installs (read-only) and the game files (read-only) are
          # visible. darner.exe runs through umu with the newest GE-Proton (or
          # PROTONPATH) in its own prefix, which holds saves, settings, logs and the
          # pipeline cache (AppData/Local/darner). No network by default: umu's
          # Steam runtime must already be installed (first run: nix run
          # .#darner-online, which also lets Darner fetch DLSS/FSR/XeSS).
          # darner.exe writes native/ (its program, render.pack, D3D12/) and reads
          # dlss/ and mods/ beside itself, so it's copied to
          # ~/.local/share/darner/app; native/ survives updates, and only changed
          # shaders are made again. Arguments go to darner.exe (nix run .#darner --
          # config checks the setup without game files); none starts the game.
          # nix run .#darner -- --prepare makes render.pack and compiles the
          # pipelines, then stops everything in the jail once the game launches.
          darner = pkgs.lib.makeOverridable ({ network ? false }:
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/darner.nix { };
              game = c.noescape "~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
              entry = pkgs.writeShellApplication {
                name = "darner";
                runtimeInputs = with pkgs; [ coreutils findutils gnugrep umu-launcher ];
                text = ''
                  base=~/.local/share/darner
                  dir=$base/app
                  if [ "$(cat "$dir/.nix-store-path" 2>/dev/null)" != "${app}" ]; then
                    mkdir -p "$dir"
                    install -m644 ${app}/share/darner/darner.exe "$dir/darner.exe"
                    echo "${app}" > "$dir/.nix-store-path"
                  fi
                  if [ -z "''${PROTONPATH:-}" ]; then
                    PROTONPATH=$(find ~/.local/share/Steam/compatibilitytools.d -mindepth 1 -maxdepth 1 -name 'GE-Proton*' | sort -V | tail -n1)
                    [ -n "$PROTONPATH" ] || { echo 'darner: no GE-Proton in ~/.local/share/Steam/compatibilitytools.d' >&2; exit 1; }
                  fi
                  export PROTONPATH WINEPREFIX=$base/proton GAMEID=umu-default
                  export STEAM_COMPAT_INSTALL_PATH=$dir
                  # Started without arguments, darner.exe looks for the game here.
                  game=~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK
                  export DARNER_GAME_DIR="Z:''${game//\//\\}"
                  # Darner raises the NVIDIA shader heap (DRS 0x1ABC0F) to 2048 MiB
                  # through a UAC prompt that never fires under Wine, so dxvk-nvapi
                  # reports it instead.
                  export DXVK_NVAPI_DRS_SETTINGS=''${DXVK_NVAPI_DRS_SETTINGS-0x1ABC0F=0x80000000}
                  cd "$dir"
                  # A Windows path keeps GE-Proton from routing it through a GUI shim.
                  exe="Z:''${dir//\//\\}\\darner.exe"
                  if [ "''${1:-}" != --prepare ]; then
                    exec umu-run "$exe" "$@"
                  fi
                  # --prepare: a plain start makes what's missing and compiles the
                  # pipelines (its "Preparing shaders" window), then starts the game
                  # and logs "native <...>\native\darner.exe". That line ends it:
                  # the jail has its own PID namespace, so kill -1 stops all of it.
                  logs=$WINEPREFIX/pfx/drive_c/users/steamuser/AppData/Local/darner/logs
                  since=$base/.prepare-started
                  touch "$since"
                  umu-run "$exe" &
                  run=$!
                  while kill -0 "$run" 2>/dev/null; do
                    if find "$logs" -name 'darner-play-*.log' ! -name '*-native*' -newer "$since" \
                        -exec grep -qsE 'native +.*[\\/]native[\\/]darner\.exe[[:space:]]*$' {} \; -print 2>/dev/null |
                        grep -q .; then
                      kill -TERM -1 2>/dev/null || true
                      sleep 3
                      kill -KILL -1 2>/dev/null || true
                      echo 'darner: shaders prepared; stopped as the game started'
                      exit 0
                    fi
                    sleep 1
                  done
                  status=0
                  wait "$run" || status=$?
                  echo "darner: ended before the game started (exit $status); see $logs" >&2
                  exit 1
                '';
              };
              jailed = jail "darner" entry (_: [
                c.gui
                c.gpu
                c.time-zone
                # Wine/Proton window through host X (same reason as lichii).
                c.unsafe-x11
                c.open-urls-in-browser
                # Wine's winebrowser opens links with xdg-open.
                (c.add-pkg-deps [ (pkgs.writeShellScriptBin "xdg-open" ''exec browserchannel "$@"'') ])
                (c.ro-bind "${pkgs.bash}/bin/bash" "/bin/bash")
                (c.add-pkg-deps (with pkgs; [
                  bash coreutils gnugrep gnused gawk findutils which umu-launcher glibcLocales
                ]))
                (c.set-env "LOCALE_ARCHIVE" "${pkgs.glibcLocales}/lib/locale/locale-archive")
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/darner/umu ~/.cache/darner/umu ~/.cache/darner/nvidia'')
                # App copy (native/, dlss/, mods/) and the Proton prefix.
                (c.rw-bind (c.noescape "~/.local/share/darner") (c.noescape "~/.local/share/darner"))
                (c.rw-bind (c.noescape "~/.cache/darner") (c.noescape "~/.cache/darner"))
                # vodka's saves (same Xbox save containers), shared with vodka,
                # vodka-coop and larp-more-better: don't run them at the same time.
                # Darner wants storage/ beside saves/ (without it the profile counts
                # as empty and is overwritten), so both are vodka's.
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/vodka/data/7952987A/{saves,storage} ~/.local/share/darner/proton/pfx/drive_c/users/steamuser/AppData/Local/darner/data/7952987A/{saves,storage}'')
                (c.rw-bind (c.noescape "~/.local/share/vodka/data/7952987A/saves") (c.noescape "~/.local/share/darner/proton/pfx/drive_c/users/steamuser/AppData/Local/darner/data/7952987A/saves"))
                (c.rw-bind (c.noescape "~/.local/share/vodka/data/7952987A/storage") (c.noescape "~/.local/share/darner/proton/pfx/drive_c/users/steamuser/AppData/Local/darner/data/7952987A/storage"))
                # umu's own Steam runtime, kept apart from the host's.
                (c.rw-bind (c.noescape "~/.local/share/darner/umu") (c.noescape "~/.local/share/umu"))
                (c.rw-bind (c.noescape "~/.cache/darner/umu") (c.noescape "~/.cache/umu"))
              ] ++ (if network then [
                c.network
              ] else [
                # Offline: skip umu's runtime update check without HTTP retries.
                (c.set-env "UMU_RUNTIME_UPDATE" "0")
                (c.set-env "UMU_HTTP_RETRIES" "0")
              ]) ++ [
                # protonfixes' upscaler upgrades fetch a DLSS/Streamline/FSR manifest
                # every launch; Darner fetches its own.
                (c.set-env "PROTONFIXES_DISABLE_UPSCALERS" "1")
                # The MFG Unlocker for the RTX 3090 (Darner's own is for RTX 40):
                # vodka's MFGUnlocker.dll, read-only, in mfg/ beside darner.exe. The
                # game loads it right before Streamline (darner get-dlss), so it needs
                # F1 > Frame generation > MFG Unlocker on and Frame generation pacing
                # on Streamline: Auto never picks Streamline under Wine.
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/vodka/app/mfg ~/.local/share/darner/app/mfg'')
                (c.ro-bind (c.noescape "~/.local/share/vodka/app/mfg") (c.noescape "~/.local/share/darner/app/mfg"))
                # Proton's nvcuda.dll bridge to the host CUDA driver (MFG Unlocker).
                (c.set-env "PROTON_NVIDIA_NVCUDA" "1")
                # NVIDIA's driver shader cache: the game's is ~1.7 GB, over the
                # default cap (linux-proton.md), so no cap and no cleanup.
                (c.rw-bind (c.noescape "~/.cache/darner/nvidia") (c.noescape "~/.cache/nvidia"))
                (c.set-env "__GL_SHADER_DISK_CACHE_SIZE" "4294967295")
                (c.set-env "__GL_SHADER_DISK_CACHE_SKIP_CLEANUP" "1")
                (c.ro-bind (c.noescape "~/.local/share/Steam/compatibilitytools.d") (c.noescape "~/.local/share/Steam/compatibilitytools.d"))
                (c.ro-bind game game)
                # c.gpu only binds DRI nodes; the RTX 3090 needs the NVIDIA ones.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/nvidiactl /dev/nvidiactl --dev-bind-try /dev/nvidia0 /dev/nvidia0 --dev-bind-try /dev/nvidia-modeset /dev/nvidia-modeset --dev-bind-try /dev/nvidia-uvm /dev/nvidia-uvm --dev-bind-try /dev/nvidia-uvm-tools /dev/nvidia-uvm-tools --dev-bind-try /dev/nvidia-caps /dev/nvidia-caps")
                (c.try-ro-bind "/proc/driver/nvidia" "/proc/driver/nvidia")
                (c.try-ro-bind "/sys/module" "/sys/module")
                (c.try-ro-bind "/sys/bus/pci" "/sys/bus/pci")
                # Gamepads / controllers (DualSense over hidraw).
                (c.unsafe-add-raw-args "--dev-bind-try /dev/input /dev/input")
                (c.try-ro-bind "/run/udev" "/run/udev")
                (c.try-ro-bind "/sys/class/input" "/sys/class/input")
                (c.try-ro-bind "/sys/class/hidraw" "/sys/class/hidraw")
                (c.try-ro-bind "/sys/devices" "/sys/devices")
                (c.add-runtime ''
                  for d in /dev/hidraw*; do
                    [ -e "$d" ] && RUNTIME_ARGS+=(--dev-bind "$d" "$d")
                  done
                '')
              ]);
              desktop = pkgs.makeDesktopItem {
                name = "darner";
                desktopName = "Darner";
                exec = "darner";
                categories = [ "Game" ];
              };
            in
            pkgs.symlinkJoin {
              inherit (app) name;
              meta = app.meta // { mainProgram = "darner"; };
              paths = [ jailed desktop ];
            }) { };
          # Mission & Moments Replay's "Get lists.cmd" (tools/get-lists.ps1), run
          # with PowerShell 7 and the Linux vicerpf instead of Windows PowerShell and
          # its vicerpf.exe download. Jailed with jail.nix: the game (read-only) and
          # the mod's folder (read-write; it writes only game/) are visible. Network
          # is on for the shared scene names from GitHub (asked before download);
          # vodka-get-lists.override { network = false; } skips them (-NoNames).
          vodka-get-lists = pkgs.lib.makeOverridable ({ network ? true }:
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              vicerpf = pkgs.callPackage ./packages/vicerpf.nix { };
              game = c.noescape "~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
              mod = c.noescape "~/.local/share/vodka/app/mods/MissionReplay";
              # Windows paths, cmd.exe for a byte-exact "vicerpf cat" and
              # System.Drawing (Windows only on .NET) for the recap pictures. On
              # PowerShell 7 -ReferencedAssemblies replaces the default references.
              patch = pkgs.writeText "get-lists-linux.sed" ''
                s|^Add-Type -ReferencedAssemblies System.Xml -TypeDefinition|Add-Type -TypeDefinition|
                /^\$startsIn = /s|\\|/|g
                /^\$rulesIn = /s|\\|/|g
                s|'data\\ttdb\\ui\\ttdb_ui.ttpf'|'data/ttdb/ui/ttdb_ui.ttpf'|
                /Add-Type -AssemblyName System.Drawing/d
                s|Set-Content \$bat "@|Set-Content $bat "|
                s|& \$env:ComSpec /d /c .*|\& sh $bat|
                /\$big = \[Drawing.Image\]/c\            \& magick $found.FullName -resize '512x256!' $png
                /\$small = New-Object Drawing.Bitmap/d
                /\$small.Save(/d
                s|^            \$small.Dispose(); \$big.Dispose(); \$pictures++|            $pictures++|
              '';
              entry = pkgs.writeShellApplication {
                name = "vodka-get-lists";
                runtimeInputs = with pkgs; [ coreutils gnused gnugrep powershell ];
                text = ''
                  mod=~/.local/share/vodka/app/mods/MissionReplay
                  # A copy in tools/ next to missions.txt; ../names.txt is the mod's.
                  work=$(mktemp -d)
                  mkdir "$work/tools"
                  sed -f ${patch} "$mod/tools/get-lists.ps1" > "$work/tools/get-lists.ps1"
                  if grep -qF -e ComSpec -e Drawing. -e ReferencedAssemblies -e "pack\\" -e "data\\" "$work/tools/get-lists.ps1"; then
                    echo "get-lists.ps1 changed upstream; update the patch in flake.nix (vodka-get-lists)." >&2
                    exit 1
                  fi
                  cp "$mod/tools/missions.txt" "$work/tools/"
                  [ ! -e "$mod/names.txt" ] || ln -s "$mod/names.txt" "$work/names.txt"
                  pwsh -NoProfile -File "$work/tools/get-lists.ps1" \
                    -Game ~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK -Vicerpf ${vicerpf}/bin/vicerpf \
                    -Out "$mod/game" ${pkgs.lib.optionalString (!network) "-NoNames"} "$@"
                '';
              };
            in
            jail "vodka-get-lists" entry (_: [
              c.time-zone
              (c.add-pkg-deps (with pkgs; [ bash coreutils imagemagick ]))
              (c.set-env "POWERSHELL_TELEMETRY_OPTOUT" "1")
              (c.set-env "POWERSHELL_UPDATECHECK" "Off")
              (c.set-env "DOTNET_CLI_TELEMETRY_OPTOUT" "1")
              (c.ro-bind game game)
              (c.rw-bind mod mod)
            ] ++ pkgs.lib.optional network c.network)) { };
          # Jailed with jail.nix: only its own config/state/data/cache dirs and the
          # game files (read-only, same install as vodka) are visible. No network by
          # default: the launcher's update check fails, updates are bumps of
          # packages/nativ64.nix. nativ64.override { network = true; } allows it.
          # Native Wayland (the AppImage bundles Qt's and SDL3's Wayland backends).
          # No user D-Bus, so run-title.sh's systemd-run memory bound is skipped.
          nativ64 = pkgs.lib.makeOverridable ({ network ? false }:
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/nativ64.nix { };
              game = c.noescape "~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
              jailed = jail "nativ64" app (_: pkgs.lib.optionals network [ c.network ] ++ [
                c.gui
                c.gpu
                c.time-zone
                # The launcher's links (issues, docs) go through the AppImage's
                # xdg-open, which falls back to $BROWSER; only http(s) URLs reach
                # the host browser.
                c.open-urls-in-browser
                (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.config/nativ64-launcher ~/.local/state/nativ64-launcher ~/.local/share/nativ64 ~/.cache/nativ64 ~/.cache/nativ64-nvidia'')
                # Settings and presets.
                (c.rw-bind (c.noescape "~/.config/nativ64-launcher") (c.noescape "~/.config/nativ64-launcher"))
                # Logs, run history and larp's pipeline cache.
                (c.rw-bind (c.noescape "~/.local/state/nativ64-launcher") (c.noescape "~/.local/state/nativ64-launcher"))
                # Saves, backups and optional runtimes (DLSS-NR).
                (c.rw-bind (c.noescape "~/.local/share/nativ64") (c.noescape "~/.local/share/nativ64"))
                # vkx pipeline cache.
                (c.rw-bind (c.noescape "~/.cache/nativ64") (c.noescape "~/.cache/nativ64"))
                # NVIDIA's driver shader cache, kept apart from the host's, no size cap.
                (c.rw-bind (c.noescape "~/.cache/nativ64-nvidia") (c.noescape "~/.cache/nvidia"))
                (c.set-env "__GL_SHADER_DISK_CACHE_SKIP_CLEANUP" "1")
                (c.ro-bind game game)
                # c.gpu only binds DRI nodes; the RTX 3090 needs the NVIDIA ones.
                (c.unsafe-add-raw-args "--dev-bind-try /dev/nvidiactl /dev/nvidiactl --dev-bind-try /dev/nvidia0 /dev/nvidia0 --dev-bind-try /dev/nvidia-modeset /dev/nvidia-modeset --dev-bind-try /dev/nvidia-uvm /dev/nvidia-uvm --dev-bind-try /dev/nvidia-uvm-tools /dev/nvidia-uvm-tools --dev-bind-try /dev/nvidia-caps /dev/nvidia-caps")
                (c.try-ro-bind "/proc/driver/nvidia" "/proc/driver/nvidia")
                # NGX checks the DLSS feature libraries' signatures against the CA
                # bundle; without it DLSS fails with FeatureNotFound.
                (c.runtime-deep-ro-bind "/etc/ssl")
                # Card detection reads /sys/class/drm/*/device; NVML the PCI bus id.
                (c.try-ro-bind "/sys/class/drm" "/sys/class/drm")
                (c.try-ro-bind "/sys/module" "/sys/module")
                (c.try-ro-bind "/sys/bus/pci" "/sys/bus/pci")
                # Gamepads / controllers (DualSense triggers, rumble, light bar over hidraw).
                (c.unsafe-add-raw-args "--dev-bind-try /dev/input /dev/input")
                (c.try-ro-bind "/run/udev" "/run/udev")
                (c.try-ro-bind "/sys/class/input" "/sys/class/input")
                (c.try-ro-bind "/sys/class/hidraw" "/sys/class/hidraw")
                (c.try-ro-bind "/sys/devices" "/sys/devices")
                (c.add-runtime ''
                  for d in /dev/hidraw*; do
                    [ -e "$d" ] && RUNTIME_ARGS+=(--dev-bind "$d" "$d")
                  done
                '')
              ]);
            in
            pkgs.symlinkJoin {
              inherit (app) name meta;
              # First path wins on conflicts, so the jailed bin/ shadows the
              # original; the desktop entry and icon come from the app.
              paths = [ jailed app ];
            }) { };
          # Jailed with jail.nix: only PengVIn's own config/data/cache/state dirs and
          # the game files (read-only, same install as nativ64) are visible. No
          # network by default: `pengvin setup` downloads (DLSS, FSR, XeSS, Mesa)
          # need .#pengvin-online. A Nix-store pengvin never self-updates (it only
          # checks when run from ~/.local/share/PengVIn/versions), so updates are
          # bumps of packages/pengvin.nix. Without arguments it opens the GUI;
          # otherwise they go to pengvin (nix run .#pengvin -- run --dry-run).
          # The title cuts its own network (nested user/net namespace, else
          # seccomp), and treats the offline jail's loopback-only net as cut.
          # pengvin.override { nightly = true; } is the Nightly channel, as
          # .#pengvin-nightly; it shares the dirs, as upstream's channel switch does.
          pengvin = pkgs.lib.makeOverridable ({ network ? false, nightly ? false }:
            let
              jail = inputs.jail-nix.lib.init pkgs;
              c = jail.combinators;
              app = pkgs.callPackage ./packages/pengvin.nix { inherit nightly; };
              name = if nightly then "pengvin-nightly" else "pengvin";
              game = "~/games/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
              # PengVIn bounds the title's memory with `systemd-run --user --scope
              # -p MemoryMax=…`, which needs the user bus, and the bus lets anything
              # start services outside the jail. Instead the jail runs in a
              # delegated scope, gets only that cgroup subtree (at /sys/fs/cgroup,
              # the cgroup namespace's root), and this stand-in applies the
              # properties to a child cgroup itself.
              systemd-run = pkgs.writeShellApplication {
                name = "systemd-run";
                runtimeInputs = [ pkgs.coreutils pkgs.gnugrep ];
                text = ''
                  cg=/sys/fs/cgroup
                  user=0 scope=0 unit=run-$$ props=()
                  while [ $# -gt 0 ]; do
                    case $1 in
                      --user) user=1 ;;
                      --scope) scope=1 ;;
                      --collect | -G | --quiet | -q) ;;
                      --unit) unit=$2; shift ;;
                      --unit=*) unit=''${1#--unit=} ;;
                      -p | --property) props+=("$2"); shift ;;
                      --property=*) props+=("''${1#--property=}") ;;
                      -p*) props+=("''${1#-p}") ;;
                      --) shift; break ;;
                      -*) echo "systemd-run (jail): unsupported option $1" >&2; exit 1 ;;
                      *) break ;;
                    esac
                    shift
                  done
                  if [ "$user" = 0 ] || [ "$scope" = 0 ]; then
                    echo "systemd-run (jail): only --user --scope works here" >&2
                    exit 1
                  fi
                  if [[ ! $unit =~ ^[A-Za-z0-9_.@-]+$ ]] || [ "$unit" = main ]; then
                    echo "systemd-run (jail): bad unit name $unit" >&2
                    exit 1
                  fi
                  # The host enables the controllers once the jail's processes have
                  # left the root (see scoped below); that's right after start.
                  for _ in $(seq 50); do
                    grep -qw memory $cg/cgroup.subtree_control 2>/dev/null && break
                    sleep 0.1
                  done
                  if ! grep -qw memory $cg/cgroup.subtree_control 2>/dev/null; then
                    echo "systemd-run (jail): no cgroup controllers, running $unit without limits" >&2
                    exec "$@"
                  fi
                  # Earlier titles' cgroups, empty once they exit.
                  for d in "$cg"/*/; do
                    [ "$d" = "$cg/main/" ] || rmdir "$d" 2>/dev/null || true
                  done
                  mkdir -p "$cg/$unit"
                  for prop in ''${props[@]+"''${props[@]}"}; do
                    key=''${prop%%=*} value=''${prop#*=}
                    [ "$value" != infinity ] || value=max
                    case $key in
                      MemoryMax) file=memory.max ;;
                      MemoryHigh) file=memory.high ;;
                      MemorySwapMax) file=memory.swap.max ;;
                      CPUWeight) file=cpu.weight ;;
                      TasksMax) file=pids.max ;;
                      *) continue ;;
                    esac
                    echo "$value" > "$cg/$unit/$file" || echo "systemd-run (jail): couldn't set $prop" >&2
                  done
                  echo $$ > "$cg/$unit/cgroup.procs"
                  exec "$@"
                '';
              };
              leaveRoot = ''
                cg=/sys/fs/cgroup
                if [ -w $cg/cgroup.procs ]; then
                  mkdir -p $cg/main
                  echo 0 > $cg/main/cgroup.procs
                  while read -r pid; do
                    [ "$pid" = 0 ] || echo "$pid" > $cg/main/cgroup.procs 2>/dev/null || true
                  done < $cg/cgroup.procs
                  export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
                fi
              '';
              entry = pkgs.writeShellApplication {
                inherit name;
                runtimeInputs = [ pkgs.coreutils systemd-run ];
                text = ''
                  # Leave the cgroup namespace's root (bwrap's init too) so the host
                  # can enable controllers for the title's cgroup, and point
                  # PengVIn's user bus check at the default address, where the
                  # jail has no bus.
                  ${leaveRoot}

                  # The game folder, and NVIDIA's own driver: under Auto, PengVIn
                  # sends NVIDIA cards to its NVK preview, which wants the card on a
                  # patched nouveau (the GUI's Play then does nothing). Both are in
                  # the GUI's settings; this only fills in a missing config.toml.
                  config=~/.config/PengVIn/config.toml
                  if [ ! -e "$config" ]; then
                    printf 'game = "%s"\n\n[driver]\nvulkan = "host"\n' ${game} > "$config"
                  fi
                  # On the nouveau specialisation NixOS loads the patched module
                  # (packages/pengvin-nouveau.nix). PengVIn's own `setup nouveau`
                  # can't build it here (no kernel headers, no modinfo), so stamp
                  # its build folder with the loaded module's version, as that step
                  # would. It's current only if that matches this PengVIn's patches.
                  if [ -r /sys/module/nouveau/version ]; then
                    stamp=~/.local/share/PengVIn/deps/nouveau/$(uname -r)/patches
                    mkdir -p "''${stamp%/*}"
                    tr -d '\n' < /sys/module/nouveau/version > "$stamp"
                  fi
                  [ $# -gt 0 ] || set -- gui
                  exec ${pkgs.lib.getExe app} "$@"
                '';
              };
              # The jail around entry (bin is its program), in a delegated scope.
              launch = bin: entry:
                let
                  jailed = jail bin entry (_: pkgs.lib.optionals network [ c.network ] ++ [
                    c.gui
                    c.gpu
                    c.time-zone
                    c.open-urls-in-browser
                    # The delegated cgroup, as the cgroup namespace's root.
                    (c.add-runtime ''[ -z "''${PENGVIN_CGROUP:-}" ] || RUNTIME_ARGS+=(--bind "$PENGVIN_CGROUP" /sys/fs/cgroup)'')
                    (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.config/PengVIn ~/.local/share/PengVIn ~/.cache/PengVIn ~/.local/state/PengVIn'')
                    # config.toml, GUI preferences, the diagnostics consent (iroh).
                    (c.rw-bind (c.noescape "~/.config/PengVIn") (c.noescape "~/.config/PengVIn"))
                    # Saves, mods, photos and `pengvin setup`'s deps/ (DLSS, FSR, Mesa).
                    (c.rw-bind (c.noescape "~/.local/share/PengVIn") (c.noescape "~/.local/share/PengVIn"))
                    # Shader caches, its own NVIDIA driver cache (cache/nvidia) included.
                    (c.rw-bind (c.noescape "~/.cache/PengVIn") (c.noescape "~/.cache/PengVIn"))
                    # Run logs, playtime, achievements, captures.
                    (c.rw-bind (c.noescape "~/.local/state/PengVIn") (c.noescape "~/.local/state/PengVIn"))
                    # vodka's saves (same Xbox save containers, user and folder), shared
                    # with vodka, vodka-coop, larp-more-better and darner. PengVIn keeps
                    # only each container's newest version and adds a .playthroughs
                    # folder beside the save folder. Profiles with separate saves don't
                    # use it.
                    (c.add-runtime ''${pkgs.coreutils}/bin/mkdir -p ~/.local/share/vodka/data/7952987A/saves ~/.local/share/PengVIn/saves/7952987A/saves'')
                    (c.rw-bind (c.noescape "~/.local/share/vodka/data/7952987A/saves") (c.noescape "~/.local/share/PengVIn/saves/7952987A/saves"))
                    # The title sees / as Z:, so keep the game read-only.
                    (c.ro-bind (c.noescape game) (c.noescape game))
                    # PengVIn looks for NVIDIA's manifest only in /etc/vulkan/icd.d and
                    # /usr/{local/,}share/vulkan/icd.d, NixOS keeps it in /run/opengl-driver.
                    (c.unsafe-add-raw-args "--ro-bind-try /run/opengl-driver/share/vulkan/icd.d /etc/vulkan/icd.d")
                    # `pengvin setup dlssg` runs NVIDIA's prebuilt ptxas (CUDA's, glibc
                    # only) from a temp dir; it wants the FHS loader, and Nix's glibc
                    # loader finds glibc's libraries itself.
                    (c.ro-bind "${pkgs.glibc}/lib/ld-linux-x86-64.so.2" "/lib64/ld-linux-x86-64.so.2")
                    # c.gpu only binds DRI nodes; the RTX 3090 needs the NVIDIA ones.
                    (c.unsafe-add-raw-args "--dev-bind-try /dev/nvidiactl /dev/nvidiactl --dev-bind-try /dev/nvidia0 /dev/nvidia0 --dev-bind-try /dev/nvidia-modeset /dev/nvidia-modeset --dev-bind-try /dev/nvidia-uvm /dev/nvidia-uvm --dev-bind-try /dev/nvidia-uvm-tools /dev/nvidia-uvm-tools --dev-bind-try /dev/nvidia-caps /dev/nvidia-caps --dev-bind-try /dev/udmabuf /dev/udmabuf")
                    (c.try-ro-bind "/proc/driver/nvidia" "/proc/driver/nvidia")
                    # Driver choice reads the cards' drivers and the NVIDIA module version.
                    (c.try-ro-bind "/sys/class/drm" "/sys/class/drm")
                    (c.try-ro-bind "/sys/module" "/sys/module")
                    (c.try-ro-bind "/sys/bus/pci" "/sys/bus/pci")
                    (c.try-ro-bind "/sys/kernel/mm/transparent_hugepage" "/sys/kernel/mm/transparent_hugepage")
                    (c.runtime-deep-ro-bind "/etc/os-release")
                    # Gamepads / controllers (DualSense over hidraw).
                    (c.unsafe-add-raw-args "--dev-bind-try /dev/input /dev/input")
                    (c.try-ro-bind "/run/udev" "/run/udev")
                    (c.try-ro-bind "/sys/class/input" "/sys/class/input")
                    (c.try-ro-bind "/sys/class/hidraw" "/sys/class/hidraw")
                    (c.try-ro-bind "/sys/devices" "/sys/devices")
                    (c.add-runtime ''
                      for d in /dev/hidraw*; do
                        [ -e "$d" ] && RUNTIME_ARGS+=(--dev-bind "$d" "$d")
                      done
                    '')
                  ]);
                  # Runs in the delegated scope, outside the jail. The jail starts in
                  # <scope>/jail, which becomes its cgroup namespace's root; once the
                  # jail has moved into <scope>/jail/main, the host processes (this
                  # script, the outer bwrap) move to <scope>/host, and controllers can
                  # be enabled for <scope>/jail's children (cgroup v2 allows that only
                  # without processes in it, and nsdelegate only from outside).
                  scoped = pkgs.writeShellApplication {
                    name = "${bin}-scoped";
                    runtimeInputs = [ pkgs.coreutils ];
                    text = ''
                      read -r line < /proc/self/cgroup
                      cg=/sys/fs/cgroup''${line#0::}
                      mkdir "$cg/host" "$cg/jail"
                      echo $$ > "$cg/jail/cgroup.procs"
                      echo "+memory +cpu +pids" > "$cg/cgroup.subtree_control"
                      (
                        echo 0 > "$cg/host/cgroup.procs"
                        ns=$(readlink /proc/self/ns/pid)
                        for _ in $(seq 600); do
                          kill -0 $$ 2>/dev/null || exit
                          if [ -n "$(cat "$cg/jail/main/cgroup.procs" 2>/dev/null)" ]; then
                            while read -r pid; do
                              [ "$(readlink "/proc/$pid/ns/pid" 2>/dev/null)" != "$ns" ] ||
                                echo "$pid" > "$cg/host/cgroup.procs" 2>/dev/null || true
                            done < "$cg/jail/cgroup.procs"
                            if [ -z "$(cat "$cg/jail/cgroup.procs")" ]; then
                              echo "+memory +cpu +pids" > "$cg/jail/cgroup.subtree_control"
                              exit
                            fi
                          fi
                          sleep 0.1
                        done
                      ) < /dev/null &
                      PENGVIN_CGROUP=$cg/jail exec ${jailed}/bin/${bin} "$@"
                    '';
                  };
                in
                pkgs.writeShellApplication {
                  name = bin;
                  text = ''
                    if [ -S "''${XDG_RUNTIME_DIR:-/nonexistent}/bus" ]; then
                      exec ${pkgs.systemd}/bin/systemd-run --user --scope --collect --quiet -p Delegate=yes -- ${pkgs.lib.getExe scoped} "$@"
                    fi
                    exec ${jailed}/bin/${bin} "$@"
                  '';
                };
              launcher = launch name entry;
              # The same jail and scope around a script that tries to get out (the
              # bus, the host's cgroups, files, processes, network) and checks the
              # title's memory limit: nix run .#pengvin.probe
              probe = launch "${name}-probe" (pkgs.writeShellApplication {
                name = "${name}-probe";
                runtimeInputs = [ pkgs.coreutils pkgs.gnugrep pkgs.util-linux systemd-run ];
                text = ''
                  ${leaveRoot}
                  fails=0
                  ok() { echo "ok    $1"; }
                  bad() { echo "FAIL  $1"; fails=$((fails + 1)); }
                  check() {
                    what=$1
                    shift
                    if "$@"; then ok "$what"; else bad "$what"; fi
                  }
                  listing() (shopt -s dotglob nullglob; cd "$1" && echo *)
                  denied() {
                    what=$1
                    shift
                    if "$@" > /dev/null 2>&1; then bad "$what"; else ok "$what"; fi
                  }
                  denied "user bus: real systemd-run can't start a service" ${pkgs.systemd}/bin/systemd-run --user true
                  denied "user bus: systemctl --user can't reach the manager" ${pkgs.systemd}/bin/systemctl --user is-system-running
                  denied "system bus: systemctl can't reach PID 1" ${pkgs.systemd}/bin/systemctl is-system-running
                  denied "user bus socket absent" test -e "$XDG_RUNTIME_DIR/bus"
                  denied "user manager's private socket absent" test -e "$XDG_RUNTIME_DIR/systemd/private"
                  denied "system bus socket absent" test -e /run/dbus/system_bus_socket
                  denied "stand-in refuses service units" systemd-run --user sh -c true
                  echo "      runtime dir: $(listing "$XDG_RUNTIME_DIR")"

                  check "cgroup: own subtree only ($(cat /proc/self/cgroup))" [ "$(cat /proc/self/cgroup)" = "0::/main" ]
                  denied "cgroup: can't lift the jail root's limits" sh -c 'echo max > /sys/fs/cgroup/memory.max'
                  # bwrap's /sys/fs is a tmpfs: writes there land in the jail only.
                  check "cgroup: the parent dir isn't cgroupfs" [ "$(stat -f -c %T /sys/fs/cgroup/..)" != cgroup2fs ]
                  denied "cgroup: can't mount cgroupfs" mount -t cgroup2 none /tmp
                  seen=$(unshare -Urmc sh -c 'mount -t cgroup2 none /tmp && ls /tmp' 2> /dev/null || true)
                  if echo "$seen" | grep -q 'user.slice\|init.scope\|app.slice'; then bad "cgroup: nested mount sees the host"; else ok "cgroup: a nested mount sees only the jail"; fi

                  pids=(/proc/[0-9]*)
                  check "processes: only the jail's (''${#pids[@]})" [ "''${#pids[@]}" -lt 20 ]
                  denied "processes: no host systemd visible" grep -qx systemd /proc/[0-9]*/comm

                  denied "files: ~/.ssh hidden" ls ~/.ssh
                  denied "files: ~/dotfiles hidden" ls ~/dotfiles
                  denied "files: /etc/shadow hidden" cat /etc/shadow
                  # /nix/store itself is bwrap's tmpfs, the paths in it are read-only binds.
                  denied "files: Nix store paths read-only" touch ${pkgs.coreutils}/.jail-probe
                  denied "files: game read-only" touch ${game}/.jail-probe
                  # Written where the host can check it didn't land in ~.
                  touch ~/.jail-probe 2> /dev/null || true
                  echo "      home: $(listing ~)"

                  if [ -z "''${PROBE_ONLINE:-}" ]; then
                    denied "network: no internet" timeout 5 bash -c 'exec 3<> /dev/tcp/1.1.1.1/443'
                  fi

                  # The title's limit, as PengVIn asks for it.
                  out=$(systemd-run --user --scope --collect --quiet --unit probe-limit -p MemoryMax=64M -p MemorySwapMax=0M -- sh -c 'cat /proc/self/cgroup /sys/fs/cgroup/probe-limit/memory.max')
                  check "limit: 64M scope ($(echo "$out" | tr '\n' ' '))" [ "$out" = "$(printf '0::/probe-limit\n67108864')" ]
                  if systemd-run --user --scope --quiet --unit probe-oom -p MemoryMax=64M -p MemorySwapMax=0M -- sh -c 'head -c 512M /dev/zero | tail > /dev/null' 2> /dev/null; then
                    bad "limit: 512M allocation survived a 64M limit"
                  else
                    ok "limit: 512M allocation killed at 64M"
                  fi

                  echo "$fails failed"
                  [ "$fails" = 0 ]
                '';
              });
              desktop = pkgs.makeDesktopItem {
                inherit name;
                desktopName = if nightly then "PengVIn Nightly" else "PengVIn";
                exec = name;
                categories = [ "Game" ];
              };
            in
            pkgs.symlinkJoin {
              inherit (app) name;
              paths = [ launcher desktop ];
              passthru = {
                inherit probe;
                # Its patched Nouveau for a kernel package set, as the server's
                # nouveau specialisation loads it (personal.nvidia.nouveau)
                nouveau = kernelPackages: kernelPackages.callPackage ./packages/pengvin-nouveau.nix { inherit (app) src; };
              };
              meta = app.meta // { mainProgram = name; };
            }) { };
          # Same jails with network, for installing runtimes or updating:
          # nix run .#vodka-online
          vodka-online = self.packages.${system}.vodka.override { network = true; };
          vodka-coop-online = self.packages.${system}.vodka-coop.override { network = true; };
          nativ64-online = self.packages.${system}.nativ64.override { network = true; };
          larp-more-better-online = self.packages.${system}.larp-more-better.override { network = true; };
          darner-online = self.packages.${system}.darner.override { network = true; };
          pengvin-online = self.packages.${system}.pengvin.override { network = true; };
          pengvin-nightly = self.packages.${system}.pengvin.override { nightly = true; };
          pengvin-nightly-online = self.packages.${system}.pengvin.override { nightly = true; network = true; };
        }
      ) // {
        "aarch64-linux" = {
          enchilada-mobile-images = self.nixosConfigurations.enchilada.config.mobile.outputs.android.android-fastboot-images;
        };
      };
    };
}
