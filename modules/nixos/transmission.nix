{ config, options, lib, myLib, pkgs, pkgs-stable, pkgs-unstable, root-path, ... }:

with lib;
with myLib;

let
  cfg = config.personal.transmission;
  nginxCfg = config.personal.reverse-proxy;
in {
  options.personal.transmission = { enable = mkEnableOption "transmission"; };

  config = mkIf cfg.enable {
    services = {
      transmission = {
        enable = true; # Enable transmission daemon
        package = pkgs.transmission_4;
        user = "arr";
        group = "arr";
        openRPCPort = true; # Open firewall for RPC
        settings = {
          rpc-authentication-required = false;
          rpc-bind-address = "0.0.0.0";
          rpc-host-whitelist-enabled = false;
          rpc-whitelist-enabled = false;
          rpc-port = 9091;
          ratio-limit = 3;
          ratio-limit-enabled = true;
          download-dir = "/data/transmission/downloads";
          incomplete-dir = "/data/transmission/incomplete";
        };
      };
    };

    users.groups.arr = { };
    users.users.arr.group = "arr";
    users.users.arr.isSystemUser = true;
    users.users.pablo.extraGroups = [ "transmission" "arr" ];

    # HACK: until https://github.com/NixOS/nixpkgs/issues/360592 is resolved
    # needed for sonarr
    nixpkgs.config.permittedInsecurePackages = [
      "aspnetcore-runtime-6.0.36"
      "aspnetcore-runtime-wrapped-6.0.36"
      "dotnet-sdk-6.0.428"
      "dotnet-sdk-wrapped-6.0.428"
    ];

    services = {
      jellyfin = {
        enable = true;
        openFirewall = true;
        user = "arr";
        group = "arr";
        package = pkgs-unstable.jellyfin;
      };
      radarr = {
        enable = true;
        openFirewall = true;
        user = "arr";
        group = "arr";
      };
      sonarr = {
        enable = true;
        openFirewall = true;
        user = "arr";
        group = "arr";
        package = pkgs-stable.sonarr;
      };
      bazarr = {
        enable = true;
        openFirewall = true;
        user = "arr";
        group = "arr";
      };
      prowlarr = {
        enable = true;
        openFirewall = true;
        # 26.11's prowlarr needs .NET SDK 10.0.405, which only unstable has
        package = pkgs-unstable.prowlarr;
      };
      seerr = {
        enable = true;
        openFirewall = true;
      };

      nginx.virtualHosts = createVirtualHosts {
        inherit nginxCfg;
        subdomain = "transmission";
        port = "9091";
      } // createVirtualHosts {
        inherit nginxCfg;
        subdomain = "radarr";
        port = "7878";
      } // createVirtualHosts {
        inherit nginxCfg;
        subdomain = "sonarr";
        port = "8989";
      } // createVirtualHosts {
        inherit nginxCfg;
        subdomain = "bazarr";
        port = "6767";
      } // createVirtualHosts {
        inherit nginxCfg;
        subdomain = "prowlarr";
        port = "9696";
        # searches wait on every indexer; the default 60s cuts slow ones off with a 504
        extraConfig = ''
          proxy_read_timeout 300s;
          proxy_send_timeout 300s;
        '';
      } // createVirtualHosts {
        inherit nginxCfg;
        subdomain = "jellyfin";
        port = "8096";
      } // createVirtualHosts {
        inherit nginxCfg;
        subdomain = "jellyseerr";
        port = "5055";
      };

      gatus.settings.endpoints = [
        {
          name = "Transmission";
          url = "https://transmission." + nginxCfg.localDomain;
          interval = "5m";
          conditions = [ "[STATUS] == 200" "[RESPONSE_TIME] < 300" ];
        }
        {
          name = "Jellyfin";
          url = "https://jellyfin." + nginxCfg.localDomain;
          interval = "5m";
          conditions = [ "[STATUS] == 200" "[RESPONSE_TIME] < 300" ];
        }
        {
          name = "Radarr";
          url = "https://radarr." + nginxCfg.localDomain;
          interval = "5m";
          conditions = [ "[STATUS] == 200" "[RESPONSE_TIME] < 300" ];
        }
        {
          name = "Sonarr";
          url = "https://sonarr." + nginxCfg.localDomain;
          interval = "5m";
          conditions = [ "[STATUS] == 200" "[RESPONSE_TIME] < 300" ];
        }
        {
          name = "Bazarr";
          url = "https://bazarr." + nginxCfg.localDomain;
          interval = "5m";
          conditions = [ "[STATUS] == 200" "[RESPONSE_TIME] < 300" ];
        }
        {
          name = "Prowlarr";
          url = "https://prowlarr." + nginxCfg.localDomain;
          interval = "5m";
          conditions = [ "[STATUS] == 200" "[RESPONSE_TIME] < 300" ];
        }
        {
          name = "Jellyseerr";
          url = "https://jellyseerr." + nginxCfg.localDomain;
          interval = "5m";
          conditions = [ "[STATUS] == 200" "[RESPONSE_TIME] < 300" ];
        }
      ];
    };
    virtualisation = {
      podman = {
        enable = true;

        # Create a `docker` alias for podman, to use it as a drop-in replacement
        # dockerCompat = true;

        # Required for containers under podman-compose to be able to talk to each other.
        defaultNetwork.settings.dns_enabled = true;
      };

      # https://github.com/NixOS/nixpkgs/issues/294789#issuecomment-2016820757
      oci-containers = {
        backend = "podman";
        containers = {
          flare-solvarr = {
            image = "ghcr.io/flaresolverr/flaresolverr:latest";
            autoStart = true;
            ports = [ "127.0.0.1:8191:8191" ];
            environment = {
              LOG_LEVEL = "info";
              LOG_HTML = "false";
              CAPTCHA_SOLVER = "hcaptcha-solver";
              TZ = "America/New_York";
            };
          };
        };
      };
    };

    environment.systemPackages = with pkgs; [
      jellyfin
      jellyfin-web
      jellyfin-ffmpeg
      jellyfin-desktop
      # jellyfin-mpv-shim # produces a build if pywebview
    ];

    systemd.services.bazarr.serviceConfig = {
      KillSignal = "SIGINT";
      SuccessExitStatus = "0 156";
    };

    # i have a directory in config/prowlarr/Custom
    # make sure it gets linked to /var/lib/prowlarr/Definitions/Custom
    systemd.tmpfiles.rules = [
      "L /var/lib/prowlarr/Definitions/Custom - - - - ${config.users.users.pablo.home}/dotfiles/config/prowlarr/Custom"
    ];

    # systemd.tmpfiles.rules = let
    #   Prowlarr-Indexers = pkgs.fetchFromGitHub {
    #     owner = "dreulavelle";
    #     repo = "Prowlarr-Indexers";
    #     rev = "main";
    #     sha256 = "sha256-hKCvu/TLDNDf4UyqxHYK6hrvxWtWXTXOoo3+XLDaW9A=";
    #   };
    # in [
    #   "L /var/lib/prowlarr/Definitions/Custom - - - - ${Prowlarr-Indexers}/Custom"
    # ];
  };
}
