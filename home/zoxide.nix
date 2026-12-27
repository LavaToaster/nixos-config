{ lib, ... }:

{
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
    options = [ "--cmd cd" ];
  };

  # home-manager's zsh module emits other integrations (carapace, direnv, etc.)
  # after zoxide, tripping its doctor check. Nothing actually overrides `cd`,
  # so silence the warning instead of fighting the ordering.
  home.sessionVariables._ZO_DOCTOR = "0";

  # zoxide decides whether an argument is a real path by probing `builtin cd`.
  # A tilde zsh never expanded fails that probe and silently degrades into a
  # database query, so the failure surfaces as "zoxide: no match found" rather
  # than naming the missing directory. Unexpanded tildes are easy to produce:
  # zsh expands `~` to find completion matches but inserts it literally, so
  # completing inside double quotes yields `cd "~/dir with space/"` — which
  # looks right and cannot work, because `~` is never expanded when quoted.
  programs.zsh.initContent = lib.mkAfter ''
    cd() {
      (( $# )) || { __zoxide_z; return }

      local -a args=( "$@" )
      case $args[1] in
        '~') args[1]=$HOME ;;
        '~/'*) args[1]=$HOME/''${args[1]#'~/'} ;;
      esac

      # Only reject things that cannot be anything but a path; a bare
      # `foo/bar` is still a legitimate multi-component zoxide query.
      if (( $# == 1 )) && [[ $args[1] == (/*|./*|../*) && ! -d $args[1] ]]; then
        print -ru2 "cd: no such directory: $1"
        return 1
      fi

      __zoxide_z "''${args[@]}"
    }
  '';
}
