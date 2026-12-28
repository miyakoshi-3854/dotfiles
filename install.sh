#!/bin/bash

# Every command that may read stdin is given </dev/null, and prompts read from
# /dev/tty: under `curl ... | bash`, stdin is this script itself.

set -euo pipefail

OS="$(uname -s)"

# ── Ensure git (needed to clone) ──────────────────────────────────────────────
if ! command -v git &>/dev/null; then
  if [ "$OS" = "Linux" ]; then
    echo "Installing git..."
    sudo apt-get update </dev/null
    sudo apt-get install -y git </dev/null
  else
    echo "git not found. Run 'xcode-select --install' first." >&2
    exit 1
  fi
fi

# ── Clone dotfiles ────────────────────────────────────────────────────────────
DOTFILE_DIR="$HOME/ghq/github.com/miyakoshi-3854/dotfiles"

if [ ! -d "$DOTFILE_DIR" ]; then
  echo "Cloning dotfiles..."
  mkdir -p "$(dirname "$DOTFILE_DIR")"
  git clone "https://github.com/miyakoshi-3854/dotfiles.git" "$DOTFILE_DIR"
else
  echo "dotfiles: already cloned"
fi

cd "$DOTFILE_DIR"

# ── apt packages (Linux) ──────────────────────────────────────────────────────
if [ "$OS" = "Linux" ]; then
  echo "Installing apt packages..."
  sudo apt-get update </dev/null
  grep -vE '^\s*(#|$)' apt.txt | xargs sudo apt-get install -y
fi

# ── Install Homebrew ──────────────────────────────────────────────────────────
load_brew() {
  local brew
  for brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [ -x "$brew" ]; then
      eval "$("$brew" shellenv)"
      return
    fi
  done
}

load_brew
if ! command -v brew &>/dev/null; then
  echo "Installing Homebrew..."
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" </dev/null
  load_brew
else
  echo "Homebrew: already installed"
fi

# ── brew bundle ───────────────────────────────────────────────────────────────
echo "Running brew bundle..."
brew bundle --file="$DOTFILE_DIR/Brewfile" </dev/null

# ── brew autoupdate (macOS) ───────────────────────────────────────────────────
# Upgrades formulae and casks daily via launchd. No --greedy: GUI apps update themselves.
if [ "$OS" = "Darwin" ]; then
  if [ ! -e "$HOME/Library/LaunchAgents/com.github.domt4.homebrew-autoupdate.plist" ]; then
    echo "Starting brew autoupdate..."
    mkdir -p "$HOME/Library/LaunchAgents" # may not exist on a fresh Mac
    brew autoupdate start 1d --upgrade --cleanup </dev/null
  else
    echo "brew autoupdate: already configured"
  fi
fi

# ── Claude Code ───────────────────────────────────────────────────────────────
# Installed by the official installer (not Homebrew) so that it auto-updates.
# Check the installer's own path, not `command -v`: a claude from another
# manager (npm, Homebrew) would otherwise skip the install.
if [ ! -x "$HOME/.local/bin/claude" ]; then
  echo "Installing Claude Code..."
  bash -c "$(curl -fsSL https://claude.ai/install.sh)" </dev/null
else
  echo "Claude Code: already installed"
fi

# ── Codex CLI ─────────────────────────────────────────────────────────────────
# Installed by the official installer (not Homebrew/mise) so that Codex offers
# "Update now" at startup. ~/.local/bin is put on PATH first: otherwise the
# installer appends a PATH block to ~/.zshrc, which is symlinked to this repo
# (.zshenv already adds ~/.local/bin).
# As with Claude Code, check the installer's own path, not `command -v`.
export PATH="$HOME/.local/bin:$PATH"
if [ ! -x "$HOME/.local/bin/codex" ]; then
  echo "Installing Codex CLI..."
  CODEX_NON_INTERACTIVE=1 sh -c "$(curl -fsSL https://chatgpt.com/codex/install.sh)" </dev/null
else
  echo "Codex CLI: already installed"
fi

# ── Symlinks ──────────────────────────────────────────────────────────────────
link() {
  local src="$DOTFILE_DIR/$1"
  local dest="$HOME/${2:-$1}"
  mkdir -p "$(dirname "$dest")"
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    local backup backup_dir
    backup_dir="$(dirname "$dest")"
    # Zed loads every file in themes/, whatever its extension, so an old theme
    # left there can override the linked one of the same name.
    if [ "$(basename "$backup_dir")" = "themes" ]; then
      backup_dir="$(dirname "$backup_dir")"
    fi
    backup="$backup_dir/$(basename "$dest").bak.$(date +%Y%m%d%H%M%S)"
    mv "$dest" "$backup"
    echo "backup: $backup"
  fi
  ln -sfn "$src" "$dest"
  echo "linked: $dest"
}

install_grok_build() {
  local src=".config/grok-build"
  local user_dir="Library/Application Support/Cursor/User"
  local settings="$HOME/$user_dir/settings.json"
  local cli="/Applications/Grok Build.app/Contents/Resources/app/bin/cursor"
  local tmp backup installed id
  local -a missing=()

  link "$src/keybindings.json" "$user_dir/keybindings.json"

  # Keep machine-specific settings in Cursor's user file. Never write them to the repo.
  if [ -L "$settings" ]; then
    echo "Grok Build: leaving existing settings symlink alone" >&2
  elif [ ! -e "$settings" ]; then
    install -m 600 "$src/settings.json" "$settings"
  elif ! jq -se 'length == 1 and (.[0] | type == "object")' "$settings" >/dev/null 2>&1; then
    echo "Grok Build: merge $src/settings.json manually (existing settings may contain comments)" >&2
  elif ! jq -se '.[0] == (.[0] * .[1])' "$settings" "$src/settings.json" >/dev/null; then
    tmp=$(mktemp "$settings.tmp.XXXXXX")
    jq -se '.[0] * .[1]' "$settings" "$src/settings.json" >"$tmp"
    backup="$settings.bak.$(date +%Y%m%d%H%M%S)"
    cp -p "$settings" "$backup"
    echo "backup: $backup"
    mv "$tmp" "$settings"
  fi

  installed=$("$cli" --list-extensions </dev/null)
  while IFS= read -r id; do
    if [ -n "$id" ] && ! grep -Fqix -- "$id" <<<"$installed"; then
      missing+=(--install-extension "$id")
    fi
  done <"$src/extensions.txt"
  if [ "${#missing[@]}" -gt 0 ]; then
    "$cli" "${missing[@]}" </dev/null
  fi
}

link .config/ghostty/config
link .config/ghostty/themes/OneHunter-Material
if [ "$OS" = "Darwin" ]; then
  install_grok_build
  # Keep Zed's prompt database and other local state outside the repo.
  link .config/zed/themes/grok-build.json
  link .config/zed/keymap.json
  link .config/zed/settings.json
fi
link .zshenv
link .zshrc
link .config/starship/config.toml
link .config/mise/config.toml
link .config/git/config
link .config/gh/config.yml
link .config/gwq/config.toml
link .local/bin/copy-env-files
# Karabiner rewrites karabiner.json by replacing the file, which would turn a
# file symlink into a regular file. Link the whole directory instead.
link .config/karabiner
link .claude/CLAUDE.md
link .codex/AGENTS.md # symlink to .claude/CLAUDE.md in this repo

# ── Git identity ──────────────────────────────────────────────────────────────
GIT_LOCAL_CONFIG="$HOME/.config/git/config.local"
if [ ! -e "$GIT_LOCAL_CONFIG" ]; then
  echo ""
  read -rp "Git user.name: " git_user_name </dev/tty
  read -rp "Git user.email: " git_user_email </dev/tty
  cat >"$GIT_LOCAL_CONFIG" <<EOF
[user]
    name = $git_user_name
    email = $git_user_email
EOF
  echo "created: $GIT_LOCAL_CONFIG"
else
  echo "Git identity: already configured"
fi

# ── mise install ──────────────────────────────────────────────────────────────
echo "Running mise install..."
mise install </dev/null

echo ""
echo "Done!"
