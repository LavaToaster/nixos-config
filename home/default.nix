{
  pkgs,
  lib,
  userConfig,
  ...
}:

{
  imports = [
    ./shell.nix
    ./git.nix
    ./ssh.nix
    ./tmux.nix
    ./editors.nix
    ./ghostty.nix
    ./eza.nix
    ./zoxide.nix
    ./tealdeer.nix
    ./gh.nix
    ./direnv.nix
    ./carapace.nix
    ./pay-respects.nix
  ];

  home = {
    enableNixpkgsReleaseCheck = false;
    packages = pkgs.callPackage ../modules/darwin/packages.nix { };
    file = {
      ".config/nvim" = {
        source = ../modules/shared/config/nvim;
        recursive = true;
      };
      ".local/bin/bazel" = {
        source = "${pkgs.bazelisk}/bin/bazelisk";
      };
    };
    stateVersion = "23.11";
  };

  home.activation.installAzureCli = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    let
      sslCertFile = userConfig.sslCertFile or null;
      sslEnv = if sslCertFile != null then ''
        export REQUESTS_CA_BUNDLE="${sslCertFile}"
        export SSL_CERT_FILE="${sslCertFile}"
        export PIP_CERT="${sslCertFile}"
      '' else "";
      extensions = [
        "azure-devops"
      ];
      installExtensions = lib.concatMapStringsSep "\n" (ext: ''
        if ! "$HOME/.local/bin/az" extension show --name ${ext} &>/dev/null 2>&1; then
          run "$HOME/.local/bin/az" extension add --name ${ext}
        fi
      '') extensions;
    in ''
      ${sslEnv}
      if ! "$HOME/.local/bin/az" version &>/dev/null 2>&1; then
        run ${pkgs.pipx}/bin/pipx install azure-cli
      fi
      ${installExtensions}
    ''
  );

  # Homebrew rather than pkgs.podman: nixpkgs-unstable still ships podman 5.x for
  # aarch64-darwin, and a 5.x client against a 6.x machine skews the API version.
  home.activation.podmanMachine = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    let
      sslCertFile = userConfig.sslCertFile or null;
      # podman 6 no longer defaults Rosetta on for applehv; it is only read at machine
      # creation and on start, so this has to be in place before init runs.
      containersConf = pkgs.writeText "containers.conf" ''
        [containers]
        [engine]
        env = []

        [machine]
        rosetta = true
        [network]
        [secrets]
        [configmaps]
      '';
      # machine init --import-native-ca ignores admin-added roots in the System
      # keychain, so the BP CAs have to be written to the anchors directly. A machine
      # reprovision wipes them, hence the presence check rather than a one-shot.
      caInject = lib.optionalString (sslCertFile != null) ''
        anchor=/etc/pki/ca-trust/source/anchors/custom-ca.pem
        if ! "$podman_bin" machine ssh -- test -f "$anchor" &>/dev/null; then
          run "$podman_bin" machine ssh -- "sudo tee $anchor > /dev/null" < "${sslCertFile}"
          run "$podman_bin" machine ssh -- "sudo update-ca-trust"
        fi
      '';
    in ''
      # machine init shells out to ssh-keygen for the machine keypair
      export PATH="${pkgs.openssh}/bin:$PATH"

      # Copied rather than symlinked: the machine bind-mounts this directory as
      # /etc/containers and /nix is not mounted inside it, so a store symlink dangles.
      run install -Dm644 "${containersConf}" "$HOME/.config/containers/containers.conf"

      podman_bin="/opt/homebrew/bin/podman"
      if [ -x "$podman_bin" ]; then
        if ! "$podman_bin" machine inspect podman-machine-default &>/dev/null; then
          run "$podman_bin" machine init \
            --cpus 7 \
            --memory 7630 \
            --disk-size 93 \
            --rootful \
            --now
        fi
        ${caInject}
      fi
    ''
  );

  # Marked broken Oct 20, 2022 check later to remove this
  # https://github.com/nix-community/home-manager/issues/3344
  manual.manpages.enable = false;
}
