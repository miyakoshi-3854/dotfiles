# dotfiles

Personal dotfiles for WSL2 / macOS.

## Directory Structure

```
dotfiles/
├── .claude/
│   └── CLAUDE.md
├── .codex/
│   └── AGENTS.md -> ../.claude/CLAUDE.md
├── .config/
│   ├── gh/config.yml
│   ├── ghostty/
│   │   ├── config
│   │   └── themes/OneHunter-Material
│   ├── git/config
│   ├── grok-build/
│   │   ├── extensions.txt
│   │   ├── keybindings.json
│   │   └── settings.json
│   ├── gwq/config.toml
│   ├── karabiner/karabiner.json
│   ├── mise/config.toml
│   ├── starship/config.toml
│   └── zed/
│       ├── settings.json
│       ├── keymap.json
│       └── themes/
│           ├── grok-build.json
│           └── OneHunter-LICENSE.txt
├── .github/workflows/ci.yml
├── .local/bin/copy-env-files
├── .zshenv
├── .zshrc
├── Brewfile
├── apt.txt
├── install.sh
└── renovate.json
```

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/miyakoshi-3854/dotfiles/main/install.sh | bash && source ~/.zshrc
```

This single command will:

1. Clone this repo (installs `git` via apt on Linux if missing)
2. (Linux only) Install base packages listed in `apt.txt`
3. Install [Homebrew](https://brew.sh) (if not already installed)
4. Install CLI tools (and GUI apps on macOS) via `brew bundle` (`Brewfile`)
5. (macOS only) Start `brew autoupdate` to upgrade Homebrew packages daily
6. Install [Claude Code](https://claude.com/claude-code) via the official installer (auto-updates; `~/.local/bin/claude`)
7. Install [Codex CLI](https://github.com/openai/codex) via the official installer (offers "Update now" at startup; `~/.local/bin/codex`)
8. Symlink config files to `$HOME`
9. Prompt for your Git `user.name` / `user.email` and save them to `~/.config/git/config.local` (untracked, included from `.config/git/config`)
10. Install language runtimes via `mise install`

### Package management

| File | Manager | Scope |
|------|---------|-------|
| `apt.txt` | apt | Base packages for Linux (build tools, zsh, etc.) |
| `Brewfile` | Homebrew | CLI tools (shared by macOS and Linux), GUI apps (macOS only) |
| `.config/mise/config.toml` | mise | Language runtimes, and agent-browser (see below) |

### CLI tools (Brewfile)

| Tool | Description |
|------|-------------|
| [starship](https://starship.rs) | Shell prompt |
| [mise](https://mise.jdx.dev) | Language runtime manager |
| [fzf](https://github.com/junegunn/fzf) | Fuzzy finder |
| [tree](https://oldmanprogrammer.net/source.php?dir=projects/tree) | Directory listing |
| [git](https://git-scm.com) | Version control |
| [gh](https://cli.github.com) | GitHub CLI |
| [ghq](https://github.com/x-motemen/ghq) | Git repository manager |
| [gwq](https://github.com/d-kuro/gwq) | Git worktree manager |
| [ast-grep](https://ast-grep.github.io) | Structural code search and rewrite |
| [actionlint](https://github.com/rhysd/actionlint) | GitHub Actions workflow linter |
| [shellcheck](https://www.shellcheck.net) | Shell script linter |
| [ffmpeg](https://ffmpeg.org) | Audio / video converter |
| [poppler](https://poppler.freedesktop.org) | PDF utilities (`pdftotext`, `pdftoppm`, etc.) |
| [awscli](https://aws.amazon.com/cli/) | AWS CLI |
| [libpq](https://www.postgresql.org/docs/current/libpq.html) | PostgreSQL client (`psql`) |

macOS only:

| Tool | Description |
|------|-------------|
| [colima](https://github.com/abiosoft/colima) | VM that runs Docker on macOS (on Linux, install Docker Engine by hand: see Notes) |
| [docker](https://www.docker.com) | Docker CLI |
| [docker-compose](https://docs.docker.com/compose/) | Docker Compose CLI plugin |
| [session-manager-plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) | AWS CLI plugin for `aws ssm start-session` |

### GUI apps (Brewfile, macOS only)

Installed as Homebrew casks. All apps update themselves, so `brew upgrade` skips them (use `brew upgrade --greedy` to force).

| App | Description |
|-----|-------------|
| [Ghostty](https://ghostty.org) | Terminal emulator (One Hunter Material colors, matching Cursor's terminal) |
| Grok Build | AI code editor (formerly Cursor) |
| [Zed](https://zed.dev) | Code editor |
| [Orca](https://orca.dev) | IDE for running AI coding agents in parallel across worktrees (also installs the `orca` CLI) |
| [Google Chrome](https://www.google.com/chrome/) | Web browser |
| [Zen](https://zen-browser.app) | Web browser |
| [Karabiner-Elements](https://karabiner-elements.pqrs.org) | Keyboard remapper (Caps Lock → F18 for input source toggle, left Control + IJKL → arrow keys) |

### Languages (mise)

Versions are pinned in `.config/mise/config.toml` and updated by [Renovate](https://docs.renovatebot.com) (Node.js stays on LTS releases).

| Tool | Description |
|------|-------------|
| [Node.js](https://nodejs.org) | JavaScript runtime |
| [TypeScript](https://www.typescriptlang.org) | TypeScript compiler |
| [pnpm](https://pnpm.io) | Node.js package manager |
| [Python](https://www.python.org) | Python runtime |
| [Terraform](https://www.terraform.io) | Infrastructure as code (a project's `.terraform-version` takes precedence) |
| [uv](https://docs.astral.sh/uv/) | Python package and project manager |

C compilers (`gcc`, `make`) come from `build-essential` in `apt.txt` on Linux, and from Xcode Command Line Tools on macOS.

### agent-browser (mise)

[agent-browser](https://agent-browser.dev) is a browser automation CLI for AI agents. It is a CLI tool, but it is installed from npm with mise, not with Homebrew:

- Homebrew's formula depends on Homebrew's own Node.js, a second one beside mise's.
- The native binaries on GitHub Releases come without the skill files that `agent-browser skills get core` reads.

Its version is pinned and updated by Renovate, like the languages above.

## CI

`.github/workflows/ci.yml` runs on pull requests, pushes to `main`, and weekly:

- Lint: `shellcheck install.sh`, `actionlint`, and `zsh -n` on `.zshrc` / `.zshenv`
- Install: runs `install.sh` on macOS and Ubuntu (standing in for WSL2), then runs it again and fails if the second run backs up files, installs anything again, or changes files in this repo

Renovate (`renovate.json`) opens PRs on Monday mornings for mise tools and GitHub Actions, with non-major updates grouped into one PR each.
Non-major PRs are merged by Renovate once every CI check passes (`platformAutomerge` is off: this repo has no branch protection, and GitHub's native auto-merge could merge before CI finishes). Major updates are merged by hand.
Vulnerability fixes skip the schedule and are merged once CI passes, whatever the update type: GitHub's Dependabot alerts cover GitHub Actions, and OSV covers the `npm:` tools in mise. Node.js, Python, pnpm, uv and Terraform are not in either database, so they get fixes through the weekly updates.

## Grok Build on macOS

Grok Build still uses `~/Library/Application Support/Cursor/User`. The macOS installer links `keybindings.json` and merges the [shared settings](.config/grok-build/settings.json) into the local settings file. Shared values take precedence on each run. The installer backs up files before replacing them and leaves commented JSON and existing settings symlinks untouched.

Edit the shared settings in this repo to carry changes to other machines. Keep machine-specific paths, credentials and profile data on each Mac.

The bundled CLI installs missing IDs from [extensions.txt](.config/grok-build/extensions.txt). Existing extensions keep their versions. Sign in to Claude and Codex locally. To match this setup, disable Python Debugger (`ms-python.debugpy`) in the Extensions view on a new Mac.

## Zed on macOS

`install.sh` links the settings, keymap and theme individually. Zed installs HTML and Material Icon Theme on startup. The dark theme adapts [One Hunter Material](.config/zed/themes/OneHunter-LICENSE.txt) by Railly Hugo, and the light theme uses colors from Grok Build Light.

- Press ⌘B to toggle the right dock for files, Git, outline and agents. Use ⌘+ and ⌘− to resize the editor and UI together, or ⌘0 to reset both to 17 px.
- Open a project and press ⌃⌘C for Claude or ⇧⌘X for Codex. Sign in locally as needed. Press ⌘Enter to send.
- Changes to linked files appear in `git status`. Review them for secrets before committing. Credentials, prompt databases and conversation history stay local.

## Notes

- Once a day, the first new shell pulls this repo in the background (`git pull --ff-only`) and runs `mise install`, so the updates Renovate merges reach this machine. It does nothing when the repo is not on `main` or has local changes. If it fails, the next shell prints one line; the last run's output is in `~/.local/state/dotfiles/update.log`. To run it again right away, delete `~/.local/state/dotfiles/last-run` and open a new shell.
- On Linux (WSL2), install [Docker Engine](https://docs.docker.com/engine/install/ubuntu/) and [session-manager-plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/install-plugin-debian-and-ubuntu.html) manually when needed. Homebrew's `docker` CLI would shadow the apt one on PATH. The `gwq` cask supports both Linux and macOS.
- `.claude/CLAUDE.md` is linked to `~/.claude/CLAUDE.md` (user-level instructions for Claude Code): it tells Claude to use the tools installed here (ghq, gwq, gh, ast-grep, etc.).
- `.codex/AGENTS.md` is a symlink to `.claude/CLAUDE.md` and is linked to `~/.codex/AGENTS.md`, so Codex CLI gets the same instructions. Edit `.claude/CLAUDE.md`.
- `wn` (`gwq-fzf`) creates a new worktree and automatically copies all `.env*` files (e.g. `.env`, `.env.local`; `*.example` and `node_modules` are skipped) from the original worktree into it. Be aware that this includes any secrets stored in those files.
- The copy is done by `copy-env-files` (linked to `~/.local/bin`). Use it as each repo's setup script in Orca too, so worktrees Orca creates get the same files: `copy-env-files "$ORCA_WORKTREE_PATH"`.
- `.config/karabiner` is linked as a whole directory: Karabiner-Elements saves `karabiner.json` by replacing the file, which would break a file symlink. Changes made in the Karabiner GUI show up as diffs in this repo.
- After installing Karabiner-Elements, allow its background items, driver extension, and Input Monitoring in System Settings. To make Caps Lock toggle the input source, set System Settings → Keyboard → Keyboard Shortcuts → Input Sources → "Select the previous input source" to F18 (press Caps Lock).
