{ inputs }:
{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.devHost;
in
{
  imports = [
    inputs.determinate.darwinModules.default
    inputs.nixos-common.darwinModules.default
  ];

  options.devHost = {
    username = mkOption {
      type = types.str;
      description = "The user this Mac is configured for (primary user, trusted nix user)";
    };
    upgradeFlake = mkOption {
      type = types.str;
      default = "github:Avunu/nix-dev-macos#default";
      description = ''
        The flake `system-upgrade` (and its daily launchd job) rebuilds from.
        The repository's revision is compared with the running system's, so a
        rebuild happens only when a merge (e.g. Dependabot's) landed.
      '';
    };
    autoUpgrade = mkOption {
      type = types.bool;
      default = true;
      description = "Run `system-upgrade` daily from launchd";
    };
    upgradeHour = mkOption {
      type = types.ints.between 0 23;
      default = 4;
      description = "Hour of day for the upgrade job; a run missed while asleep fires on wake";
    };
    stateVersion = mkOption {
      type = types.int;
      default = 6;
      description = "nix-darwin state version";
    };
    ccache = mkOption {
      type = types.bool;
      default = true;
      description = "Install ccache";
    };
    containers = mkOption {
      type = types.bool;
      default = true;
      description = "Install podman and compose tooling";
    };
    extraPackages = mkOption {
      type = types.listOf types.package;
      default = [ ];
      description = "Additional packages to install";
    };
  };

  config = {
    system.stateVersion = cfg.stateVersion;
    system.primaryUser = cfg.username;

    nixpkgs.config.allowUnfree = mkDefault true;

    nixosCommon = {
      devTools = {
        enable = true;
        inherit (cfg) ccache containers;
        python.packages = ps: [ ps.pip ];
      };
      # Nix itself belongs to the Determinate installer; these reach
      # /etc/nix/nix.custom.conf through its module.
      nix = {
        enable = true;
        caches.numtide = true;
        keepBuildInputs = true;
        trustedUsers = [
          cfg.username
          "@admin"
        ];
      };
      upgrade = {
        enable = true;
        automatic = cfg.autoUpgrade;
        flake = cfg.upgradeFlake;
        hour = cfg.upgradeHour;
        # The flake reads SUDO_USER to know whom to configure.
        rebuildFlags = [ "--impure" ];
      };
    };

    environment.systemPackages = [
      pkgs.ffmpeg
      pkgs.mosh
      pkgs.pre-commit
      pkgs.ruff
      pkgs.uv
    ]
    ++ cfg.extraPackages;

    programs.zsh.enable = true;
  };
}
