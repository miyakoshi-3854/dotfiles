# enable completion system (defines compdef, used by the completions below)
autoload -Uz compinit && compinit

# history: set the file and sizes here, since the system defaults differ
# (macOS keeps only 1000 lines; Ubuntu sets no HISTFILE, so nothing is saved).
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt SHARE_HISTORY        # write each command at once and read other shells' ones
setopt HIST_IGNORE_ALL_DUPS # drop the older copy when a command repeats
setopt HIST_IGNORE_SPACE    # a command starting with a space is not saved
setopt HIST_REDUCE_BLANKS   # squeeze extra spaces before saving

# tool integrations (prompt, runtimes, completions, fzf key bindings)
eval "$(starship init zsh)"
eval "$(mise activate zsh)"
eval "$(mise completion zsh)"
source <(gwq completion zsh)
source <(fzf --zsh)

# pick a repo from ghq list via fzf
function _select_repo() {
  local root=$(ghq root)
  ghq list | fzf --layout=reverse --query="$1" --cycle \
    --preview "tree -a -C -L 2 -I .git $root/{}" \
    --preview-window=right:50%
}

# r: cd into a repo picked with fzf
function ghq-fzf() {
  local repo=$(_select_repo "$1")
  if [ -n "$repo" ]; then
    cd "$(ghq root)/$repo"
  fi
}
alias r=ghq-fzf

# rrm: remove a repo by name, or pick one with fzf
function ghq-rm-fzf() {
  if (( $# > 0 )); then
    command ghq rm "$@"
    return
  fi

  local repo
  repo=$(_select_repo "") || return 0
  [[ -n "$repo" ]] || return 0
  command ghq rm -- "$repo"
}
alias rrm=ghq-rm-fzf

# wn: pick a repo, create a worktree for a new branch, copy .env files into it, and cd there
function gwq-fzf() {
  local repo=$(_select_repo "$1")
  if [ -z "$repo" ]; then return; fi

  local repo_path=$(ghq root)/$repo
  cd "$repo_path"

  local branch
  echo -n "New branch name: "
  read -r branch
  if [ -z "$branch" ]; then
    echo "Cancelled"
    return
  fi

  # No -s: with cd.launch_shell = true it opens a subshell, and the .env files
  # would be copied only after leaving it. cd at the end instead.
  if ! gwq add -b "$branch"; then
    echo "Failed to create branch"
    return
  fi

  # Resolve the new worktree path from git (gwq sanitizes "/" in branch names)
  local new_path=$(git -C "$repo_path" worktree list --porcelain \
    | awk -v ref="refs/heads/${branch}" '/^worktree /{p=substr($0,10)} $0=="branch "ref{print p; exit}')
  if [ -z "$new_path" ]; then
    echo "Could not find worktree for ${branch}; skipped copying .env files"
    return
  fi

  # Copy all .env* files (e.g. .env, .env.local) from the original worktree
  local copied=0 env_file
  while IFS= read -r env_file; do
    local relative="${env_file#${repo_path}/}"
    local dest="${new_path}/${relative}"
    mkdir -p "$(dirname "$dest")"
    cp "$env_file" "$dest"
    copied=$((copied + 1))
  done < <(find "${repo_path}" \( -name .git -o -name node_modules \) -prune -o \
    -type f -name ".env*" -not -name "*.example" -print)
  if [ "$copied" -gt 0 ]; then
    echo "Copied ${copied} .env file(s)"
  fi

  cd "$new_path"
}
alias wn=gwq-fzf

# worktree: remove it together with its branch / prune stale entries
alias wr="gwq remove -b"
alias wp="gwq prune"

alias g="git"
alias mr="mise run"
alias c="cursor ."
alias z="zed ."

# dotfiles auto-update: once a day, pull what Renovate merged and install the
# pinned mise tools, in the background. Only fast-forwards main when there are
# no local changes; a failure is reported once at the next shell start.
function _dotfiles_autoupdate() {
  local dir=$1
  local state=${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles
  local log=$state/update.log

  if [[ -s $state/failed ]]; then
    print -u2 "dotfiles: auto-update failed at $(<$state/failed) (see $log)"
    rm -f $state/failed
  fi

  # Skip if it ran in the last 24 hours (N: no error when the file is missing).
  local -a recent=($state/last-run(Nmh-24))
  (( $#recent )) && return
  mkdir -p $state && touch $state/last-run

  (
    [[ $(git -C $dir symbolic-ref --short -q HEAD) == main ]] || exit 0
    [[ -z $(git -C $dir status --porcelain) ]] || exit 0
    if ! GIT_TERMINAL_PROMPT=0 git -C $dir pull -q --ff-only; then
      print "git pull" >$state/failed
      exit 1
    fi
    # From $HOME, so that only the global config is installed, not the current project's.
    cd ~ && mise install -q || print "mise install" >$state/failed
  ) </dev/null >$log 2>&1 &!
}
# The repo is where ~/.zshrc links to.
_dotfiles_autoupdate ${${(%):-%x}:A:h}
