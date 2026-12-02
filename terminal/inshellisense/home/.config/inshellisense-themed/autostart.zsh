# Local Inshellisense theme: interactive Zsh autostart for this account.
# Disable: touch ~/.config/inshellisense-themed/disabled
if [[ -o interactive && -t 0 && -t 1 && -z ${ISTERM:-} &&
      ${+ZSH_EXECUTION_STRING} -eq 0 && -z ${VSCODE_RESOLVING_ENVIRONMENT:-} &&
      ${INSHELLISENSE_DISABLE:-0} != 1 &&
      ! -e "$HOME/.config/inshellisense-themed/disabled" ]]; then
  if [[ -x "$HOME/.local/bin/inshellisense-themed" &&
        -x "$HOME/.local/share/inshellisense-themed/runtime/bin/node" &&
        -f "$HOME/.local/share/inshellisense-themed/current/build/index.js" ]]; then
    if [[ -o login ]]; then
      "$HOME/.local/bin/inshellisense-themed" --login
    else
      "$HOME/.local/bin/inshellisense-themed"
    fi
    _inshellisense_start_status=$?
    if (( _inshellisense_start_status == 0 )); then
      exit 0
    fi
    print -u2 -- "Inshellisense exited with status $_inshellisense_start_status; continuing with Zsh."
    unset _inshellisense_start_status
  fi
fi
