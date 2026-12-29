{ config, options, lib, pkgs, inputs, ... }:

with lib;

let
  cfg = config.personal.nix;
in
{
  options.personal.nix = {
    enable = mkEnableOption "nix";
  };

  config = mkIf cfg.enable {
    nix.settings = {
      experimental-features = [ "nix-command" "flakes" ];
      tarball-ttl = 86400;
      warn-dirty = false;
      keep-derivations = true;
      keep-outputs = true;
      extra-platforms = [ "aarch64-linux" "i686-linux" ];
      trusted-users = [ "${config.home.username}" "@admin" ];
      # builders = [ "ssh://root@nixos.local?ssh-key=${config.home.homeDirectory}/.ssh/id_rsa x86_64-linux" ];
      # builders-use-substitutes = true;

      # some issue with downloading cache binaries
      # https://github.com/NixOS/nix/issues/11352#issuecomment-2608698554
      http2 = false;

      extra-substituters = [
        "https://nix-community.cachix.org"
        "https://colmena.cachix.org"
        "https://devenv.cachix.org"
      ];
      extra-trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "colmena.cachix.org-1:7BzpDnjjH8ki2CT3f6GdOk7QAzPOl+1t3LvTLXqYcSg="
        "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      ];
    };
    # home-manager 26.11 asserts nix.package is set when nix.settings is used
    nix.package = mkDefault pkgs.nix;

    nix.registry.nixpkgs-stable.flake = inputs.nixpkgs-stable;

  };
}
