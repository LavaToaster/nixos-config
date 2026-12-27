{ ... }:

{
  # Disabled: carapace's zsh integration double-escapes special characters. A
  # value is shell-escaped by `defaultReplacer` (`my file` -> `my\ file`), then
  # `describeReplacer` escapes the backslash again (-> `my\\ file`). Its
  # completer inserts with `_describe -Q` (unquoted), so zsh reads the literal
  # backslash and splits the path into two words. Since carapace compdefs ~700
  # commands, this broke path completion for ls/cp/git/nvim/tar/... everywhere.
  #
  # carapace-sh/carapace#1207, present in the vendored library v1.13.0. The fix
  # (PR #1212) was still unmerged as of 2026-08-25 — recheck before re-enabling.
  programs.carapace = {
    enable = false;
    enableZshIntegration = false;
  };
}
