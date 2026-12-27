{
  config,
  pkgs,
  userConfig,
  ...
}:

let
  user = userConfig.username;
in

{

  imports = [
    ../../modules/darwin/home-manager.nix
    ../../modules/shared
  ];

  # Nix is managed by Determinate Nix (uses macOS Keychain for CA certs)
  nix.enable = false;

  # Turn off NIX_PATH warnings now that we're using flakes

  # Home-manager's completionInit runs compinit itself; without this the system
  # /etc/zshrc runs a second, redundant compinit on every shell start.
  programs.zsh.enableGlobalCompInit = false;

  # Load configuration that is shared across systems
  environment.variables = {
    DOTNET_ROOT = "/opt/homebrew/opt/dotnet@8/libexec";
  };

  environment.systemPackages =
    with pkgs;
    (import ../../modules/shared/packages.nix { inherit pkgs; });

  system = {
    checks.verifyNixPath = false;
    primaryUser = user;
    stateVersion = 5;

    defaults = {
      NSGlobalDomain = {
        AppleShowAllExtensions = true;
        ApplePressAndHoldEnabled = false;

        # 120, 90, 60, 30, 12, 6, 2
        KeyRepeat = 2;

        # 120, 94, 68, 35, 25, 15
        InitialKeyRepeat = 35;

        "com.apple.mouse.tapBehavior" = 1;
        "com.apple.sound.beep.volume" = 0.0;
        "com.apple.sound.beep.feedback" = 0;
      };

      dock = {
        autohide = true;
        show-recents = false;
        launchanim = true;
        orientation = "bottom";
        tilesize = 48;
      };

      finder = {
        _FXShowPosixPathInTitle = false;
      };

      trackpad = {
        Clicking = true;
        TrackpadThreeFingerDrag = true;
      };

      CustomUserPreferences = {
        "com.apple.symbolichotkeys" = {
          AppleSymbolicHotKeys = {
            # Disable 'Cmd + Space' for Spotlight Search
            "64" = {
              enabled = false;
            };
            # Disable 'Cmd + Alt + Space' for Finder search window
            "65" = {
              enabled = false;
            };
          };
        };
      };
    };

    activationScripts.postActivation.text = ''
      # Following line should allow us to avoid a logout/login cycle when changing settings
      sudo -u ${user} /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

      # Symlink podman socket to /var/run/docker.sock for Docker compatibility
      user_tmp=$(sudo -u ${user} getconf DARWIN_USER_TEMP_DIR)
      ln -sf "''${user_tmp}podman/podman-machine-default-api.sock" /var/run/docker.sock

      # Podman Desktop is launched by launchd, which puts neither /opt/homebrew/bin nor
      # the nix store on PATH; /usr/local/bin is the only Homebrew-adjacent path it sees.
      # These point at the brew binaries so Desktop and the shell agree on one version.
      ln -sf /opt/homebrew/bin/podman /usr/local/bin/podman
      ln -sf /opt/homebrew/bin/podman-compose /usr/local/bin/podman-compose

      ln -sf "${pkgs.kubectl}/bin/kubectl" /usr/local/bin/kubectl
      ln -sf "${pkgs.kind}/bin/kind" /usr/local/bin/kind
    '';
  };
}
