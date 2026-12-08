{
  config,
  lib,
  pkgs,
  ...
}:
let
  atuinMcp = pkgs.writeShellScriptBin "atuin-mcp" ''
    exec ${lib.getExe config.programs.atuin.package} mcp "$@"
  '';
in
{
  imports = [ ./atuin-server-sync.nix ];

  home.file.".local/bin/atuin".source = lib.getExe config.programs.atuin.package;
  home.file.".local/bin/atuin-mcp".source = "${atuinMcp}/bin/atuin-mcp";
  systemd.user.services.atuin-daemon.Unit.Requires = lib.mkForce [ "atuin-daemon.socket" ];
}
