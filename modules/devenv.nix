{
  lib,
  pkgs,
  config,
  ...
}: let
  cfg = config.programs.devenv;
in {
  programs.devenv = {
    enable = lib.mkDefault true;
    enableBashIntegration = lib.mkDefault false;
    enableZshIntegration = lib.mkDefault false;
    enableFishIntegration = lib.mkDefault false;
    enableNushellIntegration = lib.mkDefault false;
  };

  programs.direnv.stdlib = lib.mkIf (cfg.enable && config.programs.direnv.enable) ''
    export DEVENV_BIN=${lib.getExe cfg.package}
  '';

  xdg.configFile."direnv/lib/devenv.sh" = lib.mkIf (cfg.enable && config.programs.direnv.enable) {
    source = pkgs.runCommand "devenv-direnvrc" {} ''
      sed -E 's/(^|[^[:alnum:]_])_nix_/\1_devenv_nix_/g' ${cfg.package.src}/devenv/direnvrc > $out
    '';
  };
}
