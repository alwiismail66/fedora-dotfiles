####################################
# 1. ENVIRONMENT & PATH
####################################
export PATH="$(bash -i -c 'echo $PATH'):$PATH"
export PATH="${ASDF_DATA_DIR:-$HOME/.asdf}/shims:$PATH"
fpath=(${ASDF_DATA_DIR:-$HOME/.asdf}/completions $fpath)

# Default editor 
export EDITOR=micro

####################################
# 2. COMPLETION
####################################
autoload -Uz compinit && compinit

####################################
# 3. ZLE Functions: Region Selection
####################################
r-delregion() {
  if ((REGION_ACTIVE)); then
    zle kill-region
  else
    local widget_name=$1
    shift
    zle $widget_name -- "$@"
  fi
}

r-deselect() {
  ((REGION_ACTIVE = 0))

  local widget_name=$1
  shift
  zle $widget_name -- "$@"
}

r-select() {
  ((REGION_ACTIVE)) || zle set-mark-command

  local widget_name=$1
  shift
  zle $widget_name -- "$@"
}

####################################
# 4. Key Bindings with Region Support
####################################
for key kcap seq mode widget in \
  sleft   kLFT   $'\e[1;2D' select   backward-char \
  sright  kRIT   $'\e[1;2C' select   forward-char \
  sup     kri    $'\e[1;2A' select   up-line-or-history \
  sdown   kind   $'\e[1;2B' select   down-line-or-history \
  send    kEND   $'\E[1;2F' select   end-of-line \
  send2   x      $'\E[4;2~' select   end-of-line \
  shome   kHOM   $'\E[1;2H' select   beginning-of-line \
  shome2  x      $'\E[1;2~' select   beginning-of-line \
  left    kcub1  $'\EOD'    deselect backward-char \
  right   kcuf1  $'\EOC'    deselect forward-char \
  end     kend   $'\EOF'    deselect end-of-line \
  end2    x      $'\E4~'    deselect end-of-line \
  home    khome  $'\EOH'    deselect beginning-of-line \
  home2   x      $'\E1~'    deselect beginning-of-line \
  csleft  x      $'\E[1;6D' select   backward-word \
  csright x      $'\E[1;6C' select   forward-word \
  csend   x      $'\E[1;6F' select   end-of-line \
  cshome  x      $'\E[1;6H' select   beginning-of-line \
  cleft   x      $'\E[1;5D' deselect backward-word \
  cright  x      $'\E[1;5C' deselect forward-word \
  del     kdch1  $'\E[3~'  delregion delete-char \
  bs      x      $'^?'     delregion backward-delete-char; do
  
  eval "key-$key() { r-$mode $widget \"\$@\" }"
  zle -N key-$key
  bindkey ${terminfo[$kcap]-$seq} key-$key
done

# Restore backward-delete-char for Backspace in the incremental search keymap
  bindkey '\e[3;5~' kill-word         
  bindkey '\C-H' backward-kill-word  
  bindkey -M isearch '^?' backward-delete-char

# Enable Ctrl-X Ctrl-E to edit current command in editor
autoload -U edit-command-line
zle -N edit-command-line
bindkey '^x^e' edit-command-line

# Prefix-filtered history navigation with Up/Down
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
for seq in "${terminfo[kcuu1]}" $'\e[A' $'\eOA'; do
  [[ -n "$seq" ]] && bindkey "$seq" up-line-or-beginning-search
done
for seq in "${terminfo[kcud1]}" $'\e[B' $'\eOB'; do
  [[ -n "$seq" ]] && bindkey "$seq" down-line-or-beginning-search
done

# Enable History (isolate AI/agent shells from personal history)
if [[ -n ${ANTIGRAVITY_AGENT:-}${ANTIGRAVITY_CONVERSATION_ID:-}${CLAUDECODE:-}${CODEX_CI:-}${CODEX_SANDBOX:-}${CURSOR_AGENT:-}${AIDER:-}${WINDSURF_AGENT:-}${VSCODE_RESOLVING_ENVIRONMENT:-} ]]; then
  HISTFILE=~/.zsh_history_agent
  HISTSIZE=1000
  SAVEHIST=1000
  unsetopt SHARE_HISTORY
else
  HISTFILE=~/.zsh_history
  HISTSIZE=10000
  SAVEHIST=10000
  setopt APPEND_HISTORY
  setopt SHARE_HISTORY
  setopt EXTENDED_HISTORY
  setopt HIST_IGNORE_ALL_DUPS
  setopt HIST_IGNORE_SPACE
  setopt HIST_REDUCE_BLANKS
fi

zshaddhistory() {
  emulate -L zsh
  setopt extendedglob
  local cmd=${1%%$'\n'}
  # Skip empty, multiline, heredoc, oversized pasted/agent scripts, and trivial noise
  [[ -z "${cmd// }" ]] && return 1
  [[ "$cmd" == *$'\n'* || "$cmd" == *'<<'* ]] && return 1
  (( ${#cmd} > 250 )) && return 1
  [[ "$cmd" == (ls|ll|la|clear|cls|exit|quit|fzf|pwd|history) ]] && return 1
  return 0
}
####################################
# 5. Enable Custom Rrompt
####################################
eval "$(oh-my-posh init zsh --config $HOME/.config/ohmyposh/.mytheme.omp.json)"

####################################
# 6. Custom Git 
####################################
git() {
    if [[ -z $(command git status 2>&1 >/dev/null) ]]; then
        if [[ "$1" = "checkout" && -n "$2" && -z "$(echo "$2" | grep -E '\b--[[:alnum:]]+')" && -z "$(echo "$2" | grep -E '\b-[[:alnum:]]+')" && -z "$3" ]]; then
            if [[ -n "$(git status --porcelain)" ]]; then
                echo "$(git status --porcelain)"
                echo -e "\e[31;mThere are changes, please stash or commit first before changing branch."
            else
                # command git fetch 2>/dev/null
                if command git checkout "$2" && [[ -n "$(git stash list | grep "stash from branch $2")" ]]; then
                    echo -e "\e[31;mThere is stash on this branch."
                fi
            fi

        elif [[ "$1" = "branch" && -n "$2" && -z "$3" && -z "$(echo "$2" | grep -E '\b--[[:alnum:]]+')" && -z "$(echo "$2" | grep -E '\b-[[:alnum:]]+')" && -n "$(git branch)" ]]; then
            if [[ "$2" != -* ]] && [[ -z "$(git branch | grep -i "$2")" ]]; then
                # command git branch $2
                if [[ -n "$(git status --porcelain)" ]] && command git branch "$2"; then
                    echo -e "New branch \e[36;1m$2\e[97;0m created."
                    echo -e "\e[31;mbut don't forget to commit the changes before changing branches."
                fi
                if [[ -z "$(git branch | grep -i "$2")" ]] && [[ -z "$(git status --porcelain)" ]] && command git branch "$2"; then
                    echo -e "New branch \e[36;1m$2\e[97;0m created."
                    # echo "$(echo "$2" | grep -E '\b--[[:alnum:]]+')"
                fi
            else
                command git "$@"
            fi

        elif [[ "$1" = "stash" && -z "$2" ]]; then
            echo -n "Please provide a stash message: "
            read message
            command git stash push -m "$message (stash from branch $(git branch --show-current),hash when stash $(git rev-parse --short HEAD))"
        elif [[ "$1" = "stash" && "$2" = "drop" && -n "$3" && -z "$4" ]]; then
            # Determine stash ID
            stash_id="$3"

            # Extract the stash message
            stash_message=$(git stash list | grep "$stash_id" | awk -F': ' '{print substr($0, index($0,$2))}')

            # Confirmation to delete the stash
            echo -n -e "\nAre you sure you want to delete stash ID \e[38;5;12m$stash_id\e[0m with message: \e[38;5;3m$stash_message\e[0m (y/n): "
            read delete_answer

            if [[ "$delete_answer" = "y" ]]; then
                if command git stash drop "$stash_id"; then
                    echo -e "\e[38;5;9mStash \e[38;5;12m$stash_id\e[38;5;9m has been deleted.\e[0m"
                else
                    echo -e "\nFailed to drop stash."
                fi
            else
                echo -e "\nStash not deleted."
            fi

        elif [[ "$1" = "stash" && "$2" = "-m" && -n "$3" && -z "$4" || "$1" = "stash" && "$2" = "push" && "$3" = "-m" && -n "$4" && -z "$5" ]]; then
            command git stash push -m "$3 (stash from branch $(git branch --show-current))"

        elif [[ "$1" = "stash" && ("$2" = "apply" && -n "$3" && -z "$4") || ("$1" = "stash" && "$2" = "pop" && -n "$3" && -z "$4") || ("$1" = "stash" && ("$2" = "pop" || "$2" = "apply") && -z "$3") ]]; then
            # Determine stash ID
            if [[ -n "$3" ]]; then
                stash_id="$3"
            else
                stash_id="stash@{0}" # Default to the most recent stash if no ID is provided
            fi

            # Check if the stash ID exists in the list
            if git stash list | grep -q "$stash_id"; then
                # Display stash message
                echo -e "Stash from ID \e[38;5;3m$stash_id\e[0m:\n"
                git stash list | grep "$stash_id" | awk -F': ' '{print "\033[38;5;3mmessage\033[0m: " substr($0, index($0,$2))}'

                # Display stash content
                echo -e "\nStash content:"
                git stash show -p "$stash_id"

                # Confirmation for apply or pop stash
                echo -n -e "\n\033[38;5;9mAre you sure you want to ${2} this stash\033[0m \033[38;5;12m(y/n)\033[0m: "
                read answer

                if [[ "$answer" = "y" ]]; then
                    if command git stash apply "$stash_id"; then
                        # Ask if the user wants to delete the stash
                        echo -n -e "\nDo you want to \e[38;5;9mdelete\e[0m this stash with stash ID \e[38;5;12m$stash_id\e[0m (y/n): "
                        read delete_answer
                        if [[ "$delete_answer" = "y" ]]; then
                            command git stash drop "$stash_id"
                            echo -e "\e[38;5;9mStash \e[38;5;12m$stash_id\e[38;5;9m has been deleted.\e[0m"
                        else
                            echo -e "\nStash not deleted."
                        fi
                    else
                        echo -e "\n\e[38;5;9mFailed to apply stash.\e[0m"
                    fi
                else
                    echo -e "\nStash action canceled."
                fi
            else
                echo -e "\nStash ID \e[38;5;9m$stash_id\e[0m does not exist."
            fi

        elif [[ "$1" = "reset" ]]; then
            if [[ -n "$2" && -n "$3" && -n "$(git reflog | grep "$3")" ]]; then
                lognow="$(git log --oneline -1 | cut -d' ' -f1)"
                if command git "$@"; then
                    echo -e "\nReset commit from \e[36;1m$(echo "$2" | cut -d'-' -f3)\e[36;0mmode from \e[38;1m$lognow\e[97;0m to \e[38;1m$3\e[97;0m\n"
                fi
            elif [[ -n "$2" && -z "$3" ]]; then
                lognow2="$(git log --oneline -1 | cut -d' ' -f1)"
                if command git "$@"; then
                    echo -e "\nReset commit from \e[38;1m$lognow2\e[97;0m to \e[38;1m$2\e[97;0m\n"
                fi
            else
                command git "$@"
            fi

        else
            command git "$@"
        fi
    else
        command git "$@"
    fi
}

####################################
# 7. Add SSH for Git 
####################################
if [ -z "$SSH_AUTH_SOCK" ]; then
    eval "$(ssh-agent -s)" >/dev/null 2>&1
    # Tambahkan kunci SSH
    ssh-add ~/.ssh/id_rsa_ohmydummy > /dev/null 2>&1
    ssh-add ~/.ssh/id_rsa_alwiismail66 >/dev/null 2>&1
    ssh-add ~/.ssh/id_rsa_ismaelalwi66 >/dev/null 2>&1
fi
####################################
# 8. Extension 
####################################
source ~/.zsh/zsh-autosuggestions/zsh-autosuggestions.zsh
# source ~/.zsh/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh
source ~/.zsh/zsh-syntax-highlighting/F-Sy-H.plugin.zsh

eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
# Set up fzf key bindings and fuzzy completion
export FZF_CTRL_R_OPTS="--height=45% --layout=reverse --border=rounded --preview 'echo {}' --preview-window=down:3:wrap:hidden --bind '?:toggle-preview'"
source <(fzf --zsh)
source ~/.zsh/fzf-tab/fzf-tab.plugin.zsh
# [[ -f ~/.inshellisense/zsh/init.zsh ]] && source ~/.inshellisense/zsh/init.zsh
####################################
# 9. Other Function
####################################
__wezterm_set_user_var() {
  if hash base64 2>/dev/null ; then
    if [[ -z "${TMUX}" ]] ; then
      printf "\033]1337;SetUserVar=%s=%s\007" "$1" `echo -n "$2" | base64`
    else
      # <https://github.com/tmux/tmux/wiki/FAQ#what-is-the-passthrough-escape-sequence-and-how-do-i-use-it>
      # Note that you ALSO need to add "set -g allow-passthrough on" to your tmux.conf
      printf "\033Ptmux;\033\033]1337;SetUserVar=%s=%s\007\033\\" "$1" `echo -n "$2" | base64`
    fi
  fi
}

_run_prog() {
    local arg="$1" # Ambil nama program dari argumen pertama

    # Periksa jika argumen pertama adalah 'sudo'
    if [[ "$1" == "sudo" ]]; then
        # Gunakan argumen kedua sebagai nama program
        arg="$2"
    fi

    # Periksa apakah program ada di PATH
    if whence -p "$arg" >/dev/null 2>&1; then
        __wezterm_set_user_var "PROG" "$arg" # Set variabel dengan nama program
    fi

    # Pasang trap untuk mereset variabel saat keluar
    trap '__wezterm_set_user_var PROG ""' EXIT SIGINT

    # Jalankan perintah yang diberikan
    command "$@"
}




# alias tmux="_run_prog tmux"
# alias nano="_run_prog nano"
# alias nvim="_run_prog nvim"
alias dnf="_run_prog dnf"
alias sudo="_run_prog sudo"


export PATH="$HOME/.config/herd-lite/bin:$PATH"
export PHP_INI_SCAN_DIR="$HOME/.config/herd-lite/bin:$PHP_INI_SCAN_DIR"

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Program metadata for WezTerm titles/status (also works through Inshellisense).
[[ -r "$HOME/.config/wezterm/shell-program.zsh" ]] && source "$HOME/.config/wezterm/shell-program.zsh"

# Inshellisense themed autocomplete (interactive sessions only).
[[ -r "$HOME/.config/inshellisense-themed/autostart.zsh" ]] && source "$HOME/.config/inshellisense-themed/autostart.zsh"
