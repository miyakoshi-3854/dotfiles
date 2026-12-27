tap "d-kuro/tap"

# Shell
brew "starship"
brew "mise"
brew "fzf"
brew "tree"

# Git / GitHub
brew "git"
brew "gh"
brew "ghq"
cask "d-kuro/tap/gwq", trusted: true # upstream ships binaries for macOS and Linux

# Code search / lint
brew "ast-grep"
brew "actionlint"
brew "shellcheck"

# Media / documents
brew "ffmpeg"
brew "poppler"

# Cloud / database
brew "awscli"
brew "libpq" # keg-only: psql is put on PATH by mise's [env] _.path

if OS.mac?
  tap "domt4/autoupdate", trusted: true # `brew autoupdate` (started by install.sh)

  # Docker runs in a colima VM on macOS.
  # On Linux (WSL2), install Docker Engine by hand from Docker's apt repository
  # (install.sh does not); Homebrew's docker would shadow it on PATH.
  brew "colima", restart_service: :changed
  brew "docker"
  brew "docker-compose" # needs "cliPluginsExtraDirs" in ~/.docker/config.json

  # AWS CLI plugin for `aws ssm start-session`
  cask "session-manager-plugin"

  # macOS GUI apps
  # All apps update themselves, so `brew upgrade` skips them.
  cask "ghostty"
  cask "grok-build-app" # Cursor, renamed in Homebrew
  cask "zed"
  tap "stablyai/orca", trusted: true
  cask "stablyai/orca/orca" # agent IDE; also puts the `orca` CLI on PATH
  cask "google-chrome"
  cask "zen"
  cask "karabiner-elements" # its pkg installer asks for the sudo password
end
