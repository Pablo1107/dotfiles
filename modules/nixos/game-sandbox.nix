{ config, lib, pkgs, rootPath, ... }:

# Per-game Steam sandbox. Steam itself stays outside; the game's launch option
# runs `steam-game-sandbox %command%`. See packages/steam-game-sandbox.sh.

with lib;

let
  cfg = config.personal.game-sandbox;

  steamGameSandbox = pkgs.writeShellApplication {
    name = "steam-game-sandbox";
    runtimeInputs = [ pkgs.bubblewrap pkgs.coreutils ];
    text = builtins.readFile (rootPath + /packages/steam-game-sandbox.sh);
  };
in
{
  options.personal.game-sandbox.enable = mkEnableOption "per-game Steam sandbox (steam-game-sandbox)";

  config = mkIf cfg.enable {
    environment.systemPackages = [ pkgs.bubblewrap steamGameSandbox ];
  };
}
