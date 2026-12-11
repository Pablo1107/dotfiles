{ config, options, lib, myLib, pkgs, ... }:

with lib;
with myLib;

let
  cfg = config.personal.adventurelog;
  nginxCfg = config.personal.reverse-proxy;
  alCfg = config.services.adventurelog;

  frontendHost = "adventurelog.${nginxCfg.localDomain}";
  backendHost = "adventurelog-api.${nginxCfg.localDomain}";
in
{
  options.personal.adventurelog = {
    enable = mkEnableOption "adventurelog";
  };

  config = mkIf cfg.enable {
    services.adventurelog = {
      enable = true;
      backend = {
        enable = true;
        host = "127.0.0.1";
        port = 2000;
        publicUrl = "https://${backendHost}";
        frontendUrl = "https://${frontendHost}";
        # Contains DJANGO_ADMIN_USERNAME, DJANGO_ADMIN_PASSWORD and DJANGO_ADMIN_EMAIL.
        # Create it by hand, it is kept out of the store.
        admin.envFile = "/etc/adventurelog/admin.env";
      };
      frontend = {
        enable = true;
        # upstream uses pnpm_9 (removed, EOL) and fetcherVersion = 1 (removed in nixpkgs 26.11)
        package = (pkgs.adventurelog-frontend.override { pnpm_9 = pkgs.pnpm_10; }).overrideAttrs (old: {
          pnpmDeps = pkgs.fetchPnpmDeps {
            inherit (old) pname version;
            inherit (old) src;
            pnpm = pkgs.pnpm_10;
            fetcherVersion = 5;
            hash = "sha256-dlFB7yP+CSyPcWCmmx2HxWU/L0K/7HUMViYHOY9h0cc=";
          };
        });
        host = "127.0.0.1";
        port = 2104;
        origin = "https://${frontendHost}";
        publicServerUrl = "https://${backendHost}";
      };
      database.createLocally = true;
      # the vhosts are defined below to go through the shared reverse proxy
      nginx.enable = false;
    };

    # the adventurelog module sets a mkDefault postgresql_16, which clashes with
    # the stateVersion default; keep the major version the existing data uses
    services.postgresql.package = pkgs.postgresql_15;
    # the adventurelog module also mkForces the extension list to just postgis,
    # dropping immich's, while its shared_preload_libraries still wants vchord.so.
    # Same priority, so the lists merge.
    services.postgresql.extensions = mkIf config.services.immich.enable (mkForce (ps: [
      ps.pgvector
      ps.vectorchord
    ]));

    # ReadWritePaths in the units needs the media dir to exist before the
    # namespace is set up, which is earlier than the pre-start script
    systemd.tmpfiles.rules = [
      "d ${alCfg.dataDir} 0750 ${alCfg.user} ${alCfg.group} - -"
      "d ${alCfg.dataDir}/media 0750 ${alCfg.user} ${alCfg.group} - -"
    ];

    # postgresql-setup is what creates the database, the units are only
    # ordered after postgresql.service
    systemd.services = {
      adventurelog-postgis = {
        after = [ "postgresql-setup.service" ];
        requires = [ "postgresql-setup.service" ];
      };
      adventurelog-backend = {
        after = [ "postgresql-setup.service" "adventurelog-postgis.service" ];
        requires = [ "postgresql-setup.service" ];
        # The flake never creates the DJANGO_ADMIN_* user, only upstream's docker
        # entrypoint does. Same as there: create it (with the verified allauth
        # email) if it doesn't exist yet, after the migrations.
        preStart = mkAfter ''
          if [ -n "$DJANGO_ADMIN_USERNAME" ] && [ -n "$DJANGO_ADMIN_PASSWORD" ] && [ -n "$DJANGO_ADMIN_EMAIL" ]; then
            ${alCfg.backend.package}/bin/adventurelog-manage shell <<'EOF'
          import os
          from django.contrib.auth import get_user_model
          from allauth.account.models import EmailAddress

          User = get_user_model()
          username = os.environ["DJANGO_ADMIN_USERNAME"]
          email = os.environ["DJANGO_ADMIN_EMAIL"]
          if not User.objects.filter(username=username).exists():
              user = User.objects.create_superuser(
                  username=username,
                  email=email,
                  password=os.environ["DJANGO_ADMIN_PASSWORD"],
              )
              EmailAddress.objects.create(user=user, email=email, verified=True, primary=True)
              print("Created superuser " + username)
          else:
              print("Superuser " + username + " already exists")
          EOF
          fi
        '';
      };
    };

    services.nginx.virtualHosts =
      (createVirtualHosts {
        inherit nginxCfg;
        subdomain = "adventurelog";
        port = toString alCfg.frontend.port;
      })
      // (createVirtualHosts {
        inherit nginxCfg;
        subdomain = "adventurelog-api";
        port = toString alCfg.backend.port;
        extraConfig = ''
          client_max_body_size ${alCfg.nginx.clientMaxBodySize};
        '';
        extraLocations = {
          "/static/".alias = "${alCfg.backend.staticDir}/";
          "/protectedMedia/" = {
            alias = "${alCfg.dataDir}/media/";
            extraConfig = ''
              internal;
              try_files $uri =404;
            '';
          };
        };
      });

    services.gatus.settings.endpoints = [{
      name = "AdventureLog";
      url = "https://${frontendHost}";
      interval = "5m";
      conditions = [
        "[STATUS] == 200"
        "[RESPONSE_TIME] < 300"
      ];
    }];
  };
}
