# Run from the repo root:
# nix eval --impure --json --expr 'import ./tests/atuin-threads.nix { flake = builtins.getFlake (toString ./.); }'
{ flake }:
let
  inherit (flake.inputs.nixpkgs) lib;
  mkConfig =
    system: extra:
    (flake.inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = flake.inputs.nixpkgs.legacyPackages.${system};
      modules = [
        flake.homeModules.atuin-threads
        {
          home = {
            username = "test";
            homeDirectory = if lib.hasSuffix "darwin" system then "/Users/test" else "/home/test";
            stateVersion = "24.05";
          };
          programs.atuin.enable = true;
        }
        extra
      ];
    }).config;
  disabled = mkConfig "x86_64-linux" { };
  ready = mkConfig "x86_64-linux" { programs.atuinThreads.enable = true; };
  capture = mkConfig "x86_64-linux" {
    programs.atuinThreads = {
      enable = true;
      capture = true;
    };
    programs.atuin.settings.key_path = "/home/test/custom-key";
  };
  tools = mkConfig "x86_64-linux" {
    programs.atuinThreads = {
      enable = true;
      capture = true;
      captureTools = true;
    };
  };
  darwin = mkConfig "aarch64-darwin" {
    programs.atuinThreads = {
      enable = true;
      capture = true;
    };
  };
  forcedOld = mkConfig "x86_64-linux" {
    programs.atuinThreads.enable = true;
    programs.atuin.package = lib.mkForce (
      flake.inputs.nixpkgs.legacyPackages.x86_64-linux.atuin // { version = "18.21.0"; }
    );
  };
  noAtuin = mkConfig "x86_64-linux" {
    programs.atuinThreads.enable = true;
    programs.atuin.enable = lib.mkForce false;
  };
  failed = cfg: map (a: a.message) (builtins.filter (a: !a.assertion) cfg.assertions);
  hasLauncher = cfg: builtins.any (p: lib.getName p == "atuin-mcp") cfg.home.packages;
  checks = {
    standaloneHindsightImportsHaveSiblings =
      builtins.all
        (
          name:
          let
            files = flake.homeConfigurations.${name}.config.home.file;
            cli = toString files.".local/share/hindsight-client/hindsight-memory.mjs".source;
            helper = toString files.".local/share/hindsight-client/hindsight.ts".source;
          in
          builtins.dirOf cli == builtins.dirOf helper
          && builtins.baseNameOf cli == "hindsight-memory.mjs"
          && builtins.baseNameOf helper == "hindsight.ts"
        )
        [
          "amunoz@spirit"
          "amunoz@karkinos"
        ];
    spiritBackupUsesCurrentListener =
      flake.homeConfigurations."amunoz@spirit".config.services.syncthing.settings.options.listenAddresses
      == [ "tcp://spirit.tail27b080.ts.net:22000" ];
    spiritCanDecryptHindsight =
      builtins.elem "age13fxnk3v6au9j2nvhuquzjam75nawndy7raltrqznxpfra509uu5swmyahw"
        (import ../secrets/secrets.nix)."hindsight-api-token.age".publicKeys;
    standaloneServersOwnLaunchers =
      builtins.all
        (
          name:
          let
            c = flake.homeConfigurations.${name}.config;
          in
          c.home.file.".local/bin/atuin".source == lib.getExe c.programs.atuin.package
          && lib.hasSuffix "/bin/atuin-mcp" c.home.file.".local/bin/atuin-mcp".source
          && c.systemd.user.services.atuin-daemon.Unit.Requires == [ "atuin-daemon.socket" ]
          && builtins.any (
            cmd: lib.hasSuffix "-s /home/amunoz/.local/share/atuin/key" cmd
          ) c.systemd.user.services.atuin-daemon.Service.ExecStartPre
        )
        [
          "amunoz@spirit"
          "amunoz@karkinos"
        ];
    standaloneServersExcludeZotero =
      builtins.all
        (
          name:
          !(builtins.any (
            package: lib.getName package == "zotero"
          ) flake.homeConfigurations.${name}.config.home.packages)
        )
        [
          "amunoz@spirit"
          "amunoz@karkinos"
        ];
    disabledIsInert = !(disabled.programs.atuin.settings ? threads) && !(hasLauncher disabled);
    captureIsOptIn =
      ready.programs.atuin.settings.threads == {
        capture = false;
        capture_tools = false;
      };
    readyDoesNotStartDaemon = !ready.programs.atuin.daemon.enable;
    versionSupported = lib.versionAtLeast (lib.getVersion ready.programs.atuin.package) "18.24";
    launcherInstalled = hasLauncher ready;
    captureStartsDaemon = capture.programs.atuin.daemon.enable;
    toolsAreOptIn =
      !capture.programs.atuin.settings.threads.capture_tools
      && tools.programs.atuin.settings.threads.capture_tools;
    linuxKeyGuard = builtins.any (
      cmd: lib.hasSuffix "-s /home/test/custom-key" cmd
    ) capture.systemd.user.services.atuin-daemon.Service.ExecStartPre;
    linuxPrivateState = capture.systemd.user.services.atuin-daemon.Service.UMask == "0077";
    darwinDaemon =
      darwin.programs.atuin.daemon.enable && darwin.launchd.agents.atuin-daemon.config.Umask == 63;
    darwinKeyGuard = lib.hasSuffix "atuin-threads-daemon-with-key" (
      builtins.head darwin.launchd.agents.atuin-daemon.config.ProgramArguments
    );
    validConfigurations = builtins.all (c: failed c == [ ]) [
      disabled
      ready
      capture
      tools
      darwin
    ];
    rejectsForcedOldPackage = !(builtins.tryEval forcedOld).success;
    requiresAtuin = !(builtins.tryEval noAtuin).success;
    spiritUsesLocalIdentity =
      let
        c = flake.homeConfigurations."amunoz@spirit".config;
      in
      builtins.elem "/home/amunoz/.config/agenix/spirit.agekey" c.age.identityPaths
      && lib.hasSuffix "/secrets/atuin-spirit.age" (toString c.age.secrets.atuin.file);
    serverProfilesCapture =
      builtins.all
        (
          name:
          let
            c = flake.homeConfigurations.${name}.config;
          in
          c.programs.atuin.settings.threads.capture
          && !c.programs.atuin.settings.threads.capture_tools
          && c.programs.atuin.settings.daemon.sync_frequency == 300
        )
        [
          "amunoz@oppy"
          "amunoz@spirit"
          "amunoz@karkinos"
        ];
    otherProfilesDoNotCapture =
      builtins.all
        (name: !flake.homeConfigurations.${name}.config.programs.atuin.settings.threads.capture)
        [
          "amunoz@moby"
          "alan@darwin001"
          "amunozgo@darwin002"
        ];
  };
in
assert lib.assertMsg (builtins.all (x: x) (builtins.attrValues checks)) (builtins.toJSON checks);
checks
