# Keep titles independent of an outer PTY wrapper such as Inshellisense.
if [[ -o interactive && -n ${WEZTERM_PANE:-} ]]; then
  autoload -Uz add-zsh-hook
  _alwi_wezterm_shell_ready() {
    __wezterm_set_user_var WEZTERM_ACTIVE_PROG ""
    __wezterm_set_user_var WEZTERM_SHELL zsh
    __wezterm_set_user_var PROG ""
    __wezterm_set_user_var WEZTERM_PROG ""
  }
  _alwi_wezterm_command_start() {
    __wezterm_set_user_var WEZTERM_ACTIVE_PROG ""
    local -a words
    words=( ${(z)1} )
    local name=${(Q)words[1]}
    # Skip shell prefixes and environment assignments without evaluating input.
    while (( ${#words} > 1 )) && [[ $name == *=* || $name == command || $name == exec || $name == noglob || $name == builtin ]]; do
      words=( "${words[@]:1}" )
      name=${(Q)words[1]}
    done
    __wezterm_set_user_var WEZTERM_PROG "$name"
  }
  # Replace only the official program-name hook; other integration hooks remain.
  add-zsh-hook -d preexec __wezterm_user_vars_preexec
  add-zsh-hook -d preexec _alwi_wezterm_command_start
  add-zsh-hook -d precmd _alwi_wezterm_shell_ready
  add-zsh-hook preexec _alwi_wezterm_command_start
  add-zsh-hook precmd _alwi_wezterm_shell_ready
fi
