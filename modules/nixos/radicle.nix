{ config, options, lib, pkgs, ... }:

with lib;

let
  cfg = config.personal.radicle;
  keyDir = "/var/lib/radicle-key";
in
{
  options.personal.radicle = {
    enable = mkEnableOption "radicle seed node";

    # Repositories to seed, with scope `followed`: only their delegates' refs are
    # fetched, and each against the delegate's signed refs.
    seeds = mkOption {
      type = types.listOf types.str;
      # PengVIn (packages/pengvin.nix).
      default = [ "rad:z2K8fticzSEZb5PF9YDFk2GHY3V3b" ];
    };
  };

  config = mkIf cfg.enable {
    services.radicle = {
      enable = true;
      # Made on the first start by radicle-keygen below, never in the store.
      privateKey = "${keyDir}/radicle";
      publicKey = "${keyDir}/radicle.pub";
      settings = {
        node.alias = config.networking.hostName;
        # Only what's listed in `seeds`, and only from the listed delegates.
        node.seedingPolicy.default = "block";
        # PengVIn's maintainer's own seed, which its installer reaches first, and
        # Radicle's public seeds (which seed PengVIn too) for when it's down. Any
        # copy is checked against the delegate's signed refs, and the node serves
        # what it fetched to the peers it's connected to.
        node.connect = [
          "z6MkoD4tKh4U8QKLQi5c91QMrAPJNVKsXEmfXEWHnZN5YenP@hkm0b4ywrts.sn.mynetname.net:8776"
          "z6MkrLMMsiPWUcNPHcRajuMi9mDfYckSoJyPwwnknocNYPm7@iris.radicle.xyz:8776"
          "z6Mkmqogy2qEM2ummccUthFEaaHvyYmYBYh3dbe9W4ebScxo@rosa.radicle.xyz:8776"
        ];
      };
      # git clone http://127.0.0.1:8786/<rid without rad:>.git (8080 is guacamole's)
      httpd.enable = true;
      httpd.listenPort = 8786;
    };

    systemd.services.radicle-keygen = {
      description = "Radicle node key";
      wantedBy = [ "radicle-node.service" "radicle-httpd.service" ];
      before = [ "radicle-node.service" "radicle-httpd.service" ];
      unitConfig.ConditionPathExists = "!${keyDir}/radicle";
      serviceConfig.Type = "oneshot";
      script = ''
        install -d -m 700 ${keyDir}
        ${pkgs.openssh}/bin/ssh-keygen -q -t ed25519 -N "" -C "" -f ${keyDir}/radicle
        chmod 644 ${keyDir}/radicle.pub
      '';
    };

    # Seeding and follow policies live in the node's database, not config.json.
    systemd.services.radicle-seeds = {
      description = "Radicle seeding policies";
      wantedBy = [ "radicle-node.service" ];
      after = [ "radicle-node.service" ];
      requires = [ "radicle-node.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "30";
      };
      path = [ "/run/current-system/sw" ];
      # The first fetch may time out; the node keeps fetching on announcements.
      script = concatMapStrings (rid: ''
        rad-system seed ${rid} --scope followed --timeout 5min || rad-system seed ${rid} --scope followed --no-fetch
      '') cfg.seeds;
    };
  };
}
