{ flake }:
let
  inherit (flake.inputs.nixpkgs) lib;
  homes = {
    oppy = flake.homeConfigurations."amunoz@oppy".config;
    spirit = flake.homeConfigurations."amunoz@spirit".config;
    karkinos = flake.homeConfigurations."amunoz@karkinos".config;
    mobyStandalone = flake.homeConfigurations."amunoz@moby".config;
    mobyIntegrated = flake.nixosConfigurations.moby.config.home-manager.users.amunoz;
    ix = flake.nixosConfigurations.ix.config.home-manager.users.amunoz;
  };
  checks = lib.mapAttrs (
    name: home:
    !(home.systemd.user.services ? pi-msg)
    && !(home.age.secrets ? pi-msg)
    && !(home.home.file ? ".config/systemd/user/pi-msg.service")
    && !(builtins.any (package: lib.hasPrefix "pi-msg" (lib.getName package)) home.home.packages)
  ) homes;
in
assert lib.assertMsg (builtins.all (passed: passed) (builtins.attrValues checks)) (
  builtins.toJSON checks
);
checks
