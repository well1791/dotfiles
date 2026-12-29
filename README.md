# github.com/well1791/dotfiles



Well's dotfiles, managed with [`chezmoi`](https://github.com/twpayne/chezmoi).

## Quick Start

On a machine keeping this repository on `/mnt/storage`, follow
[Repository on the storage drive](#repository-on-the-storage-drive) before
running the command below. Otherwise, use the default source location:

```sh
chezmoi init --apply well1791
```

On first init, chezmoi will prompt for:
- Machine classification (headless, work, personal)
- Personal data (name, emails)

The distro is auto-detected from `/etc/os-release` (unknown `ID`s fall back to the
first `ID_LIKE` entry, e.g. Omarchy → `arch`).

### Storage Drive Auto-Mount

On the first `chezmoi apply`, a `run_once` script sets up auto-mounting for the
drive labeled `storage` at `/mnt/storage`:

- Detects the drive via `/dev/disk/by-label/storage`, adds
  `UUID=<uuid> /mnt/storage <fstype> defaults 0 0` to `/etc/fstab`, and mounts it
- Skips silently on machines without a drive labeled `storage` (headless, VMs)
- Does nothing when the mount is already configured in `/etc/fstab`

If the privileged steps fail (e.g. no sudo available), the script prints the exact
manual commands and exits 1. chezmoi records `run_once_*` scripts as done only on
success, so `chezmoi apply` keeps retrying until the mount is configured:

```sh
sudo mkdir -p /mnt/storage
echo 'UUID=<uuid> /mnt/storage btrfs defaults 0 0' | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo mount /mnt/storage
findmnt /mnt/storage
```

> **Note:** the `/nix` bind mount (`/mnt/storage/nix` → `/nix`) is machine-specific
> and stays manual. If your machine keeps its nix store on the storage drive, add
> `/mnt/storage/nix /nix none bind 0 0` to `/etc/fstab` yourself.

### Repository on the storage drive

On machines using this layout, the repository lives at `/mnt/storage/chezmoi`;
`~/.local/share/chezmoi` is a symlink to it. The source directory inside the
repository is `home/` (via `.chezmoiroot`). The symlink keeps the usual chezmoi
and other tool paths working.

**After reinstalling, if the storage drive still contains the repository:**

1. Mount the intended storage drive at `/mnt/storage` **before** initializing
   chezmoi. The auto-mount script above runs during `apply`, so it cannot make
   the repository available for this initial step. Confirm the mount and inspect
   the existing repository, including any uncommitted changes:

   ```fish
   findmnt --mountpoint /mnt/storage
   git -C /mnt/storage/chezmoi status
   ```

2. Ensure `~/.local/share/chezmoi` does not already exist, including as a
   symlink. If it does, stop and inspect it rather than overwriting it. Then:

   ```fish
   mkdir -p ~/.local/share
   ln -sT /mnt/storage/chezmoi ~/.local/share/chezmoi
   chezmoi init --apply well1791
   ```

   This reuses the repository already on the drive; it does not replace it with
   a fresh clone. Run `chezmoi source-path` and `chezmoi diff` to check the setup.

**If there is no repository on the storage drive:** run the normal Quick Start
first, ensure the intended drive is mounted at `/mnt/storage`, and confirm
`/mnt/storage/chezmoi` does not exist. Stop if it does; do not overwrite an
existing repository. Close shells and applications using the repository, then:

```fish
mv -T ~/.local/share/chezmoi /mnt/storage/chezmoi
ln -sT /mnt/storage/chezmoi ~/.local/share/chezmoi
chezmoi source-path
chezmoi diff
```

If the drive is unavailable, the symlink is broken and chezmoi cannot access its
source until the drive is mounted again. This layout is machine-specific; other
machines can keep chezmoi's default source location.

## Architecture

- **Scripts** live in `home/.chezmoiscripts/` (not `home/` root), organized by distro
- **Feature flags** (`distro`, `ephemeral`, `headless`, `work`, `personal`) drive conditional behavior
- **`run_onchange_`** for install scripts (re-run on content change); **`run_once_`** for one-shot config
- **`.chezmoiexternal.toml.tmpl`** for declarative external deps (GitHub releases, fonts)
- **`.chezmoiignore.tmpl`** excludes configs and scripts by distro/machine type
- **`.chezmoiremove.tmpl`** actively removes obsolete files from target
- **Home Manager config** is a chezmoi template so its required absolute home path is rendered for the current user.

See `INSTALL-SCRIPTS.md` for the full installation system reference.
See `AGENTS.md` for conventions when adding new tools.

## What Gets Installed

sdf
During the initial setup, the following tools are automatically installed:

### 0. **[age](https://github.com/FiloSottile/age)** - Simple, modern encryption tool
- Required for chezmoi to decrypt encrypted secrets (API keys, etc.)
- Installed via system package manager (pacman/apt/dnf)
- Update: `sudo pacman -Syu` (or your distro's update command)

### 1. **[Nix](https://nixos.org/)** - Reproducible package manager
- Installed via [Determinate Systems installer](https://github.com/DeterminateSystems/nix-installer)
- Enables declarative, reproducible development environments
- Required for devenv
- Update: `sudo nix-channel --update && nix-env -u`

### 2. **[home-manager](https://github.com/nix-community/home-manager)** - Declarative user package management
- Manages global CLI tools via Nix (Node.js, Go, gopls)
- Config: `~/.config/home-manager/home.nix`
- Update: `nix flake update --flake ~/.config/home-manager && home-manager switch --flake ~/.config/home-manager`

### 3. **[devenv](https://devenv.sh)** - Declarative developer environments
- Built on Nix for reproducible project setups
- Includes LSPs, formatters, linters out of the box
- Update: `devenv update`

### 4. **[uv](https://github.com/astral-sh/uv)** - Fast Python package manager
- 10-100x faster than pip, replaces pip/pipx/poetry/pyenv
- Installed to `~/.local/bin/uv` and `~/.local/bin/uvx`
- Update: `uv self update`

### 5. **[Rust](https://www.rust-lang.org/)** - Systems programming language
- Installed via [rustup](https://rustup.rs) (official Rust toolchain installer)
- Includes: rustc (compiler), cargo (package manager), rustup (toolchain manager)
- Installed to `~/.cargo/bin/`
- Update: `rustup update`

### 6. **[Podman](https://podman.io)** - Daemonless container engine
- Docker-compatible, rootless container support
- Rootless storage uses `fuse-overlayfs` (see 6d) via `~/.config/containers/storage.conf`
- Installed via system package manager (pacman/apt/dnf)
- Update: `sudo pacman -Syu` (or your distro's update command)

### 6b. **[Distrobox](https://distrobox.it)** - Container manager on top of Podman
- Run any Linux distro in containers integrated with the host
- Uses Podman as backend (Docker also supported)
- Installed via system package manager (pacman/apt/dnf)
- Update: `sudo pacman -Syu` (or your distro's update command)

### 6c. **[podman-compose](https://github.com/containers/podman-compose)** - docker-compose-compatible orchestrator for Podman
- Runs multi-container `compose.yaml` stacks against the Podman backend
- Installed via system package manager (pacman/apt/dnf)
- Update: `sudo pacman -Syu` (or your distro's update command)

### 6d. **[fuse-overlayfs](https://github.com/containers/fuse-overlayfs)** - FUSE overlay for rootless Podman
- Required by `~/.config/containers/storage.conf` (`mount_program`); the graphroot at `/mnt/storage/containers/storage` stores layer whiteouts in fuse (`.wh.*`) format — do not switch to native kernel overlay for that store
- Installed via system package manager (pacman/apt/dnf)
- Update: `sudo pacman -Syu` (or your distro's update command)

### 7. **[Bun](https://bun.sh)** - Fast all-in-one JavaScript runtime
- Drop-in replacement for Node.js, with built-in bundler, test runner, package manager
- Installed to `~/.bun/bin/bun`
- Update: `bun upgrade`

### 8. **[atuin](https://atuin.sh/)** - Magical shell history
- Replaces default shell history with searchable, syncable database
- Installed via system package manager (pacman/apt/dnf) or shell script
- Fish shell integration: `atuin init fish | source`
- Update: `atuin update` or `sudo pacman -Syu`

### 9b. **[TUIOS](https://tuios.dev/docs/getting-started)** - Terminal UI operating system
- Terminal multiplexer and window manager with workspaces, tiling, and persistent sessions
- Installed on Arch/CachyOS via AUR (`tuios-bin`)
- Update: `paru -Syu` (or your distro's package update command)
- pi integration (agent-state extension + tuios skill, both tuios-owned) refreshed by
  `run_onchange_after_93-integrate-tuios-pi.sh` whenever the tuios version changes

### 10. **[pi](https://pi.dev)** - Terminal coding agent
- Minimal terminal coding harness with AI-powered assistance
- Installed as a native system package: `pi-coding-agent` (Omarchy repo; self-contained binary, no Node/bun)
- Update: extensions via `pi update --extensions` (`update-all` step 12); binary via system package updates (`paru -Syu`)
- Omarchy look override: `~/.pi/agent/extensions/omarchy/` (chezmoi-managed) loads only Omarchy's `backdrop.ts`/`footer.ts`, symlinked into `/usr/share/omarchy/default/agents/pi` so `omarchy-settings` updates flow through. Omarchy's `web_fetch`/`web_search` are skipped: the `pi-smart-fetch`/`pi-smart-web-search` npm packages own those tool names and pi errors on duplicates. The user-owned folder also claims the slot `omarchy-agent-pi-defaults` links into — it only links when the slot is empty, and a folder of the user's own wins.

### 11. **Essential CLI Tools** - Modern command-line utilities
Installed via system package manager (pacman/apt/dnf):
- **[Helix](https://helix-editor.com/)** - Modern modal text editor
- **[ripgrep](https://github.com/BurntSushi/ripgrep)** - Fast grep alternative (`rg`)
- **[Yazi](https://yazi-rs.github.io/)** - Terminal file manager
- **[bat](https://github.com/sharkdp/bat)** - Cat with syntax highlighting
- **[dust](https://github.com/bootandy/dust)** - Intuitive disk usage (`du` replacement)
- **[duf](https://github.com/muesli/duf)** - Disk free utility (`df` replacement)
- **[eza](https://eza.rocks/)** - Modern ls replacement
- **[sd](https://github.com/chmln/sd)** - Intuitive find & replace (`sed` replacement)
- **[leaf](https://github.com/RivoLink/leaf)** - Terminal markdown previewer with rich TUI (Arch: AUR `leaf-markdown-viewer-bin`)
- **[serpl](https://github.com/yassinebridi/serpl)** - TUI search and replace tool
- **[just](https://github.com/casey/just)** - Command runner (like make, but better)
- **[tealdeer](https://tealdeer-rs.github.io/tealdeer/)** - Fast tldr client in Rust (`tldr`)
- **[pass](https://www.passwordstore.org/)** - Standard Unix password manager (GPG-encrypted, git-tracked)
- **[gitu](https://github.com/altsem/gitu)** - TUI Git client inspired by Magit
- **[GitHub CLI](https://github.com/cli/cli)** - Official GitHub CLI (`gh`): pull requests, issues, and releases from the terminal
- Update: `sudo pacman -Syu` (or your distro's update command)

### 12. **[direnv](https://direnv.net)** - Auto-load environment on cd
- Automatically loads/unloads environment variables when entering/leaving directories
- Integrates with devenv for automatic shell activation in Nix-based projects
- Installed via system package manager
- Config: `~/.config/direnv/direnvrc`
- Usage: `direnv allow` in a project with `.envrc`
- Update: `sudo pacman -Syu` (or your distro's update command)

### 13. **[television](https://github.com/alexpasmantier/television)** - Fast, hackable fuzzy finder TUI
- Replaces fzf for shell integration (Ctrl-T smart autocomplete, Ctrl-R history)
- Context-aware: detects current command and picks appropriate channel (files, dirs, git branches, etc.)
- Built-in channels: files, dirs, git-branch, git-log, git-diff, env, procs, docker-images, and many more
- Installed via system package manager
- Config: `~/.config/television/config.toml`
- Update: `sudo pacman -Syu` (or your distro's update command)

### 14. **[vortix](https://github.com/Harry-kp/vortix)** - Terminal UI for WireGuard and OpenVPN
- Unified TUI for managing VPN connections with real-time telemetry and leak detection
- Supports both WireGuard (`.conf`) and OpenVPN (`.ovpn`) profiles
- Features: kill switch, IPv6/DNS leak detection, multi-tunnel, geo-location
- Runtime deps: `openvpn` (installed automatically; add `wireguard-tools` if using WireGuard profiles)
- Installed via system package manager
- Config: `~/.config/vortix/`
- Update: `sudo pacman -Syu` or `vortix update` (self-update from crates.io)

### 15. **[aim](https://github.com/mihaigalos/aim)** - Download/upload tool with resume
- Simple CLI: parameter order determines download vs upload
- Protocols: http(s), ftp, sftp, ssh, s3
- Features: resume, interactive mode, SHA256 verification, folder sharing
- Installed via AUR (`aim-bin`)
- Update: `paru -Syu aim-bin` or `aim --update` (self-update)

### 16. **[sqlit](https://github.com/Maxteabag/sqlit)** - Terminal UI for SQL databases
- The lazygit of SQL databases — connect and query from your terminal
- Supports: PostgreSQL, MySQL, SQLite, SQL Server, DuckDB, and 20+ more
- Features: connection manager, vim-style editing, query history, Docker discovery, SSH tunnels
- Config: `~/.config/sqlit/`
- Installed via `uv tool install sqlit-tui --with mssql-python`
- Update: `uv tool upgrade sqlit-tui`

### 17. **[lazyjira](https://github.com/textfuel/lazyjira)** - Terminal UI for Jira
- Fast keyboard-driven TUI — browse issues, transition statuses, comment, and more
- Vim-style navigation with fully remappable keybindings
- JQL search with autocomplete, syntax highlighting, and persistent history
- 4-panel layout: issues, projects, detail, status
- Inline editing via `$EDITOR` (descriptions, comments)
- Git integration: create branches from issues
- Themes: Catppuccin (4 flavors) + ANSI default
- Installed via AUR (`lazyjira-bin`)
- Config: `~/.config/lazyjira/config.yml`
- Update: `sudo pacman -Syu` (system package)

### 18. **[slumber](https://github.com/LucasPickering/slumber)** - Terminal-based HTTP/REST client
- TUI and CLI HTTP client — define, execute, and share configurable requests
- Source-first: YAML collection files designed for version control
- In-app editing via `$EDITOR` (configured for Helix)
- Features: profiles/environments, dynamic templates, JSONPath response filtering, request chaining
- Installed via system package manager
- Config: `~/.config/slumber/config.yml`
- Update: `sudo pacman -Syu` (or your distro's update command)

### 19. **[hunk](https://github.com/modem-dev/hunk)** - Review-first terminal diff viewer
- Multi-file review stream with sidebar navigation
- Inline AI/agent annotations beside the code
- Split, stack, and responsive auto layouts
- Watch mode for auto-reloading as the working tree changes
- Installed via bun global: `bun install -g hunkdiff`
- Config: `~/.config/hunk/config.toml`
- Update: `bun install -g hunkdiff` (or `update-all`)

### 20. **[lean-ctx](https://github.com/yvgude/lean-ctx)** - Context intelligence layer for AI agents
- Reduces LLM token consumption by 60-90% via shell hook compression and MCP server
- 77 MCP tools, 95+ shell compression patterns, persistent session cache
- Pi integration via `pi-lean-ctx` package (embedded MCP bridge)
- Installed via AUR (`lean-ctx-bin`, `arch/92-install-lean-ctx`); upgraded by `update-all` step 1 — do not run `lean-ctx update` (replaces the pacman-owned binary and rewrites shell hooks)
- Config: `~/.config/lean-ctx/config.toml`
- Fish hook: `lean-ctx init fish | source`
- Daemon: `lean-ctx-daemon.service` (tool-owned unit), autostart enabled by `run_onchange_after_94-enable-lean-ctx-daemon`
- Update: `lean-ctx update` (or `update-all`)

### 21. **[python-lsp-server](https://github.com/python-lsp/python-lsp-server)** - Python Language Server
- LSP implementation for Python editors (pylsp)
- Supports completions, diagnostics, formatting, refactoring
- Installed globally via `uv tool install python-lsp-server`
- Binary: `pylsp`
- Update: `uv tool upgrade python-lsp-server` (or `update-all`)

### 22. **[gopls](https://pkg.go.dev/golang.org/x/tools/gopls)** - Go Language Server
- Official LSP implementation for Go
- Supports completions, diagnostics, formatting, refactoring, code navigation
- Installed via home-manager (`home.nix`)
- Binary: `gopls`
- Update: `nix flake update --flake ~/.config/home-manager && home-manager switch --flake ~/.config/home-manager` (or `update-all`)

### 23. **[navi](https://github.com/denisidoro/navi)** - Interactive cheatsheet tool
- Browse and execute cheatsheets from the command line
- **Dependency:** Requires `fzf` (system package) as its interactive finder backend
  - navi uses fzf as a unix pipe filter (stdin → fuzzy select → stdout)
  - This CANNOT be replaced by television (tv is a TUI, not a pipe filter)
- Installed via AUR (paru/yay)
- Config: `~/.config/navi/config.yaml`
- Cheats: `~/.local/share/navi/cheats/` and `~/.config/navi/custom-cheats/`
- Fish widget: Ctrl+G
- Update: `paru -Syu navi` or `yay -Syu navi`

### 24. **[Avahi](https://avahi.org/)** - mDNS/DNS-SD for local network discovery
- Enables `.local` hostname resolution (e.g., `lenovo.local` from other devices)
- Packages: `avahi`, `nss-mdns`
- Config: `/etc/avahi/avahi-daemon.conf`
- Browse local services: `avahi-browse -at`
- Update: `sudo pacman -Syu` (system package)

### 25. **[serena](https://github.com/oraios/serena)** - Semantic code retrieval and editing via LSP
- MCP server providing IDE-grade symbol operations: find, rename, refactor, diagnostics
- Supports 40+ languages via language server protocol
- Installed via `uv tool install -p 3.13 serena-agent`
- Update: `uv tool upgrade serena-agent` (`update-all` step 3); lean-ctx's gateway spawns a second, pinned copy — `serena-agent==<pin>` in `~/.config/lean-ctx/config.toml`, `update-all` warns when the pin trails the uv tool
- Config: `~/.serena/serena_config.yml`
- Pi context: `~/.serena/contexts/pi.yml` (semantic tools only, overlapping tools disabled)
- Connected to pi via MCP (`~/.pi/agent/mcp.json`)

### 26. **[delta](https://github.com/dandavison/delta)** - Syntax-highlighting pager for git
- Default git pager for `git diff`, `git log`, `git show`, etc. (configured in `dot_gitconfig.tmpl`)
- Side-by-side diffs, syntax highlighting, line numbers, and navigable hunks
- Also powers interactive add (`git add -p`) via `interactive.diffFilter`
- Installed via system package manager (`git-delta`)
- Config: `[delta]` sections in `~/.gitconfig`
- Update: `sudo pacman -Syu` (or your distro's update command)

### 27. **[mergiraf](https://mergiraf.org)** - Syntax-aware git merge driver
- Resolves merge conflicts structurally using language-aware tree-sitter parsing
- Handles independent edits, moved code, and neighbouring insertions that line-based merge cannot
- Registered as a global git merge driver via `~/.gitconfig` + `~/.gitattributes`
- Falls back gracefully to line-based merge for unsupported languages
- Supports: Rust, Python, Java, JS/TS, Go, C/C++, YAML, JSON, HTML, and many more
- Installed via system package manager (`mergiraf`)
- Disable temporarily: `mergiraf=0 git rebase origin/main`
- Review auto-solved conflicts: `mergiraf review <merge_id>`
- Update: `sudo pacman -Syu` (or your distro's update command)

### 28. **[Spacemacs](https://www.spacemacs.org/)** - Emacs distribution (primary editor)
- Spacemacs `develop` clone at `~/.emacs.d` — upstream-managed (never chezmoi-tracked), updated by `update-all` step 18 (`git -C ~/.emacs.d pull --ff-only`); the emacs binary itself updates with system packages (step 1)
- User config `~/.spacemacs` is chezmoi-tracked (`home/dot_spacemacs`), pre-seeded from Spacemacs' own template — no first-launch questionnaire; packages install automatically on first launch
- Holy mode: standard Emacs keybindings (no evil/vim)
- Launch `emacs` (GUI) or `emacs -nw` (terminal); close with `C-x C-c`
- Install script: `run_onchange_before_70c-install-emacs.sh.tmpl` (also pulls `typescript-language-server`, `bash-language-server`, `nil`)
- `$EDITOR` is helix (see `editor.fish`); emacs is not the shell editor
- Packages: update occasionally with `M-x configuration-layer/update-packages` (interactive, then restart) — `update-all` step 18 only pulls the Spacemacs git checkout, not installed packages
- Spacemacs appends Customize (`M-x customize-save-customized`) settings to `~/.spacemacs`; re-adopt those into `home/dot_spacemacs` or the next `chezmoi apply` reverts them
- Other machines: verify `~/.emacs.d` (the Spacemacs clone) exists BEFORE applying this repo — `.chezmoiremove` deletes the old `~/.config/emacs` first, and nothing re-clones Spacemacs automatically

### 29. **[choose](https://github.com/theryangeary/choose)** - Human-friendly alternative to `cut` and `awk`
- Fast, terse field selection: Python-style slices, negative indexing, regex field separators
- Zero-indexed; character-wise or field-wise; much faster than `awk` for basic text processing
- Installed via cargo: `cargo install choose`; install script: `run_onchange_before_70d-install-choose.sh.tmpl`
- Update: `cargo install choose` (covered by `update-all`)

### 30. **[Helium](https://helium.computer/)** - Privacy-focused web browser
- Chromium-based browser by [imput](https://imput.net/): private, fast, and honest
- Installed via system package (`helium-browser-bin`, Omarchy/CachyOS repo, AUR elsewhere); install script: `run_onchange_before_02-install-helium-browser.sh.tmpl` — runs second so a fresh machine has a browser early (skipped on headless machines)
- Binary: `helium-browser` (upstream deb/tarball name it `helium`); config lives in `~/.config/helium` at runtime
- Update: system package step of `update-all` (`yay`/`paru -Syu`)

### 31. **[kanata](https://github.com/jtroo/kanata)** - Keyboard remapper
- The key remaps this setup depends on; installed first for that reason (`run_onchange_before_01-install-kanata.sh.tmpl`)
- Package `kanata-bin` (AUR, upstream prebuilt static binary); the script also applies kanata's documented udev rule + `uinput` group so the *user* service can open `/dev/uinput`
- Config: `~/.config/kanata` (external git repo, cloned by chezmoi); unit: `~/.config/systemd/user/kanata.service` — after the apply (and a re-login for the group): `systemctl --user enable --now kanata.service`
- Update: system package step of `update-all` (`yay`/`paru -Syu`)

### 31. **[NEO](https://github.com/hughhowey/neo)** - Distraction-free word processor for authors
- Installed as the upstream Linux AppImage in `~/.local/bin/neo.AppImage` via a chezmoi external; desktop launcher is managed under `~/.local/share/applications/`
- Requires FUSE 2 to run; the Arch-family install script installs `fuse2`
- Only installed on non-headless, non-ephemeral machines
- Update: `update-all` refreshes the AppImage from the latest GitHub release (checked every 168 hours)

### 32. **[little-coder](https://github.com/itayinbarr/little-coder)** - pi-based coding agent for small local models
- pi plus a curated extension set tuned for small local LLMs (llama.cpp, Ollama, LM Studio); cloud models also work
- Installed via bun global: `bun add -g little-coder`
- Wrapper at `~/.pi/agent/bin/little-coder` (PATH-precedence over `~/.bun/bin`) runs the launcher under `~/.nix-profile/bin/node`, so project dirs that force an old Node via direnv/devenv can't trip the launcher's Node ≥ 22.19 preflight
- User extensions and model overrides: `~/.config/little-coder/`
- Update: `bun add -g little-coder` (or `update-all`)

### 33. **[billion-context](https://github.com/ranxianglei/billion-context)** - Context-compression layer for pi
- Folds consumed conversation into layered summaries via model-driven `compress`/`decompress`/`search_context`/`acp_status` tools; `/acp` shows context usage and cache health
- Declared as `npm:billion-context` in the chezmoi-managed `~/.pi/agent/settings.json` — pi installs it on start; no `bili` CLI, env vars or URL edits needed. It is the native pi plugin: since 0.1.219 the compression engine runs in-process (inline lane), so no proxy or port is spawned; `BILI_PI_INLINE=0` (or `"pi": {"inline": false}`) restores the old proxy posture. Never add the legacy standalone `billion-context-pi` package — both active means double compression
- Config: `~/.config/billion-context/billion-context.json` (chezmoi-managed; built-in `acp_delegate` subagents disabled in favor of `pi-subagents`; session GC after 14 days)
- Session state: `~/.local/share/billion-context/sessions/` (created world-readable); log: `~/.local/state/billion-context/bili.log`. Each session also opens two loopback-only listeners (web UI, codex WS bridge) that close with it
- Health check in-session: `/acp` (status) and `/acp-cache` (prefix-cache hit report; healthy = 95-97%)
- Update: `pi update --extensions` (or `update-all`)

### 34. **[laya](https://github.com/NandhaKishorM/laya)** - Local decision engine (`laya-serve`) behind pi's `ask_laya` tool
- Answers typed questions (choice / score / bool) from local checkpoints — the agent's "ask instead of reason" shortcut, used by the `ask_laya` pi tool
- Installed into a uv-managed venv at `~/.local/share/laya/.venv` (python 3.13, CUDA torch via `laya[serve]`)
- Served by the `laya-serve` systemd **user** unit on `127.0.0.1:8082` (loopback only, bearer auth via `~/.local/share/laya/laya.env`, 0600 deploy-time generated)
- Checkpoints (~1.6 GiB) download into `~/.local/share/laya/hf` on first service start (~30 s fast link); cached boots take 4-7 s; cuda ≈ 43 ms/request, cpu fallback ≈ 1 s (`LAYA_DEVICE=cpu`)
- pi integration: `~/.pi/agent/extensions/laya-provider.ts` (provider `laya`) + `ask-laya.ts` (tool), both chezmoi-managed; laya classifiers intentionally don't show in `pi --list-models`
- Skipped on ephemeral machines; ops doc: [docs/laya-serve.md](docs/laya-serve.md)
- Update: bump the `LAYA_VERSION` pin in `run_onchange_before_62a-install-laya.sh.tmpl`, then `chezmoi apply` (not covered by `update-all`)

### 35. **[NordVPN](https://nordvpn.com/download/linux/)** - Commercial VPN client (CLI + daemon + GUI tray)
- AUR packages `nordvpn-bin` (CLI) + `nordvpn-gui-bin` (official NordVPN Linux GUI, from repo.nordvpn.com); daemon `nordvpnd` enabled at install
- User added to the `nordvpn` group (re-login required before the CLI works)
- GUI autostarts at login via `~/.config/autostart/nordvpn-gui.desktop` (XDG autostart → `xdg-desktop-autostart.target`)
- The bar tray icon is drawn by `norduserd` (spawned by `nordvpnd`), not the GUI; its registration can silently fail — if the icon is missing, run `nordvpn set tray off; and nordvpn set tray on` (the install script does this automatically)
- First use: `nordvpn login`, then `nordvpn connect` (see `ntldr nordvpn`)
- Update: covered by the system package step in `update-all` (AUR)

### 36. **[OpenTabletDriver](https://opentabletdriver.net/)** - Userspace tablet driver + configuration GUI
- AUR package for the **Huion Inspiroy H420X** (`256c:0064`); detection, pen buttons and express keys must be verified on the device
- GUI: `otd-gui`; user daemon: `opentabletdriver.service`. For pressure, select Artist Mode and clear the tip binding as described in the [Linux FAQ](https://opentabletdriver.net/Wiki/FAQ/Linux#tablet-is-working-but-there-is-no-pressure)
- **System-wide effects:** the package installs rules that prevent automatic loading of the `wacom` and `hid_uclogic` kernel drivers, potentially affecting other tablets. Its udev rules can hide the physical device from libinput even when the daemon is stopped. Keep a mouse available and verify input after installation.
- To roll back, disable and stop `opentabletdriver.service` before uninstalling the package. Reconnect the tablet or reboot if input does not return; review any initramfs changes separately.
- Update: covered by the system package step in `update-all` (AUR)

### 37. **[twg](https://developer.atlassian.com/cloud/twg-cli/)** - Atlassian Teamwork Graph CLI (Jira, Confluence, Bitbucket)
- Single CLI covering Jira, Confluence, and Bitbucket; replaces the retired `atlcli` + `bkt` wrappers
- Installed via the official installer (`https://teamwork-graph.atlassian.com/cli/install`); binary lands in `~/.local/bin/twg`
- The install script passes `--skip-login`: first-run consent + OAuth 2.1 need a terminal and a browser, so they cannot run inside `chezmoi apply`
- First use: `twg login` (OAuth 2.1 in the browser), then `twg doctor` to verify auth
- Bitbucket is **not** covered by that login (separate token): run `twg setup bitbucket` and confirm the clipboard prompt after creating the token at the URL it opens (Linux needs `wl-paste`, `xclip`, or `xsel`); `twg doctor` then reports Bitbucket connectivity
- Agent skills: the installer links `twg`, `twg-jira`, `twg-confluence`, `twg-setup` into `~/.agents/skills/` (universal Agent Skills layout, read by pi). **twg-owned links — never `chezmoi add` them**; repair/refresh with `twg skills install` (`update-all` runs it after each upgrade); `twg skills refresh` pulls profile updates once logged in
- Agent discovery: `twg help <terms>` / `twg help describe "<command path>"` / `twg help discover-skills "<topic>"` instead of guessing command names or flags
- House rules for agents live in `~/.agents/skills/atlassian-routing/SKILL.md` (`[agent] ` comment prefix, bounded JQL, jq reads)
- Update: `twg upgrade` + `twg skills install` (run by `update-all`)

### 38. **[pdf-inspector](https://firecrawl.github.io/pdf-inspector/)** - PDF to Markdown converter (Firecrawl)
- Rust core: document classification, reading order, table extraction, CID font decoding
- Outputs clean Markdown (headings, tables, links) — better than `pdftotext` for agent/LLM consumption
- Native-text PDFs only (no OCR); `pdf-inspector detect file.pdf --json` classifies before parsing
- Installed via bun global: `bun install -g @firecrawl/pdf-inspector`
- Agent rule: prefer over `pdftotext` (see `~/.pi/agent/APPEND_SYSTEM.md`)
- Update: `bun install -g @firecrawl/pdf-inspector` (or `update-all`)

**Note:** After installation, restart your shell to ensure all tools are in your PATH.

## Updating All Packages

To update all installed tools at once, run:

```bash
update-all
```

This single command updates:
- ✅ System packages (fish, age, aim-bin, avahi, nss-mdns, podman, podman-compose, distrobox, direnv, helix, ripgrep, yazi, bat, dust, duf, eza, sd, serpl, just, tealdeer, pass, slumber, vortix, openvpn, nordvpn-bin, nordvpn-gui-bin, lazyjira-bin, leaf-markdown-viewer-bin, git-delta, mergiraf, emacs, helium-browser-bin, fuse2, opentabletdriver) — installed through the distro's own tooling (`omarchy-pkg-add`/`omarchy-pkg-aur-add` on Omarchy, `paru`/`yay` elsewhere)
- ✅ hunk (review-first diff viewer, via bun)
- ✅ little-coder (coding agent for small local models, via bun)
- ✅ pdf-inspector (Firecrawl PDF → Markdown, via bun)
- ✅ lean-ctx (context intelligence, self-update)
- ✅ NEO AppImage (latest GitHub release via chezmoi)
- ✅ twg (Atlassian Jira/Confluence/Bitbucket CLI, self-update)
- ✅ home-manager packages (node, go, gopls)
- ✅ uv (Python package manager) and uv tools (sqlit, serena, etc.)
- ✅ Rust (rustup update) and cargo tools (choose)
- ✅ Nix channels, packages, and flake installs
- ✅ devenv
- ✅ Bun (if installed)
- ✅ atuin (shell history)
- ✅ pi coding agent (if installed via bun)

The script automatically detects your package manager and updates everything accordingly.

## Secrets (age encryption)

Secrets — the SSH private key, API keys — are encrypted with [age](https://github.com/FiloSottile/age) and committed as `*.age` files.

| Piece | Location | Committed? |
|---|---|---|
| Recipient (public key) | `.chezmoi.toml.tmpl` → `[age] recipient` | ✅ yes |
| Identity (`key.txt`) | `~/.config/chezmoi/key.txt` | ❌ never |
| Encrypted secrets | `home/**/encrypted_*.age` | ✅ yes |

**Back up `~/.config/chezmoi/key.txt`** (password manager / offline storage). If it is lost, every secret must be re-entered and re-encrypted (see below).

### On a new machine:

1. **Restore your age identity** (one-time setup):
   ```bash
   scp old-machine:~/.config/chezmoi/key.txt ~/.config/chezmoi/key.txt
   chmod 600 ~/.config/chezmoi/key.txt
   ```

2. **Bootstrap dotfiles** — `chezmoi init` bakes the recipient into the config, the `05-install-age` script installs `age`, then secrets decrypt automatically:
   ```bash
   chezmoi init --apply
   ```

3. **Verify**:
   ```bash
   chezmoi cat ~/.ssh/id_ed25519 | head -1   # -----BEGIN OPENSSH PRIVATE KEY-----
   fish -c 'echo $BRAVE_API_KEY'             # once api-keys.fish is restored
   ```

### If the identity is lost (fresh start):

1. Generate a new keypair and note the printed public key:
   ```bash
   age-keygen -o ~/.config/chezmoi/key.txt && chmod 600 ~/.config/chezmoi/key.txt
   ```
2. Replace `recipient` in `.chezmoi.toml.tmpl` `[age]` with the new public key.
3. Delete every `*.age` file in the source — they are undecryptable now.
4. Re-add each secret (see below), then commit + push.

### Adding or updating a secret:

```bash
chezmoi add --encrypt ~/.config/fish/api-keys.fish
cd ~/.local/share/chezmoi && git add -A && git commit -m "chore(secrets): update api-keys"
```

To edit one that is already managed: `chezmoi edit --watch ~/.config/fish/api-keys.fish`

### SSH keys:

- `~/.ssh/id_ed25519` — managed encrypted (`home/private_dot_ssh/encrypted_private_id_ed25519.age`), restored automatically by `chezmoi apply`.
- `~/.ssh/id_ed25519.pub` — managed as a template; the comment uses `{{ .email }}` so no PII lands in this public repo.
- Register the public key with hosts (GitHub, etc.) manually. To rotate: generate a new pair, re-register it, then `chezmoi add --encrypt ~/.ssh/id_ed25519` again.

### Available API integrations:

- **Brave Search API** - Used by the `brave-search` skill for web search
  - Get your key at: https://api-dashboard.search.brave.com/register
  - Already configured: `BRAVE_API_KEY`

**⚠️ Important:** Back up `~/.config/chezmoi/key.txt` securely! Without it, you cannot decrypt your API keys.

## System Configuration (CachyOS Post-Install)

Additional system-level configurations aligned with [CachyOS post-install recommendations](https://wiki.cachyos.org/configuration/post_install_setup/):

### Security

#### Firewall (UFW)

Enabled with default deny incoming, allow outgoing policy.

**Allowed Services:**
- ✅ mDNS (port 5353/UDP) — local network discovery (`.local` hostnames)
- ✅ SSH (port 22/TCP) — remote shell access and SCP file transfer
- ✅ KDE Connect (ports 1714-1764 TCP+UDP)

**What's Protected:**
- ✅ localhost/127.0.0.1 is unaffected (local dev servers work normally)
- ✅ All outgoing connections allowed (API calls, downloads, git, npm, cargo, etc.)
- ✅ Docker/Podman container networking unaffected
- ❌ Incoming connections from external network/internet are blocked

**Common Commands:**

```bash
# Check firewall status
sudo ufw status verbose
sudo ufw status numbered  # Show rule numbers for deletion

# Allow specific ports
sudo ufw allow 22         # SSH
sudo ufw allow 80         # HTTP
sudo ufw allow 443        # HTTPS
sudo ufw allow 8080       # Custom port

# Allow port range
sudo ufw allow 3000:9000/tcp

# Allow from specific network (for dev servers accessed from phone/tablet)
sudo ufw allow from 192.168.0.0/16 to any port 3000:9999 proto tcp

# Delete a rule
sudo ufw status numbered  # Find rule number
sudo ufw delete <number>  # Delete by number

# Disable/Enable firewall
sudo ufw disable          # Stop firewall (temporary until reboot)
sudo ufw enable           # Start firewall

# Disable on boot (permanent)
sudo systemctl disable ufw.service

# Enable on boot
sudo systemctl enable ufw.service

# Reset all rules (nuclear option)
sudo ufw reset

# Completely remove UFW
sudo ufw disable
sudo systemctl disable ufw.service
sudo pacman -Rs ufw
```

**Quick Reference:**

| Action | Command |
|--------|--------|
| Check status | `sudo ufw status verbose` |
| Stop firewall now | `sudo ufw disable` |
| Start firewall now | `sudo ufw enable` |
| Disable on boot | `sudo systemctl disable ufw.service` |
| Enable on boot | `sudo systemctl enable ufw.service` |
| Allow port | `sudo ufw allow <port>` |
| Delete rule | `sudo ufw delete <rule-number>` |
| Reset all rules | `sudo ufw reset` |

### Remote Access (SSH from iPad/Tablet)

SSH configured for local network access to zellij sessions from mobile devices.

**Setup:**
- Port: 2022 (non-standard)
- Auth: password (temporary), key-based (planned)
- Auto-attach: SSH login → attaches to last used zellij session (falls back to creating "remote" if none exist)
- Idle timeout: 30 minutes
- Access: local network only (192.168.0.0/16 via UFW)

**Connect from iPad (WebSSH app):**
- Host: `legion.local`
- Port: `2022`
- Username: `well`

**What happens on connect:**
1. SSH authenticates on port 2022
2. Fish shell detects SSH session (`$SSH_CONNECTION` is set)
3. Auto-attaches to the most recently used zellij session (or creates "remote" if no sessions exist)
4. On disconnect, session persists — reconnect picks up where you left off

**Sleep inhibition:**

A systemd user service (`ssh-sleep-inhibit`) prevents the laptop from suspending while inbound SSH sessions are active. It polls every 30s via `ss` and holds a `systemd-inhibit` lock on `sleep:idle` when connections are detected. User lingering is enabled so the service persists even when the local graphical session is inactive.

- Service: `~/.config/systemd/user/ssh-sleep-inhibit.service`
- Script: `~/.local/bin/ssh-sleep-inhibit`
- Verify: `systemd-inhibit --list | grep ssh`

**Switching to key-based auth (future):**
```bash
# On iPad: generate key in WebSSH app, copy public key
# On laptop: add the public key
echo "<public-key>" >> ~/.ssh/authorized_keys

# Then disable password auth
sudo sed -i 's/^PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config.d/local.conf
sudo systemctl restart sshd
```

### Desktop Integration
- **Global Menu Support**: Installed for GTK applications
  - Packages: `appmenu-gtk-module`, `libdbusmenu-glib`
  - Enables KDE Plasma global menu for GTK apps
  - Restart affected applications after installation

### Network Optimization
- **Wi-Fi Regulatory Domain**: Spain (ES)
  - ⚠️ Manual configuration required (country-specific)
  - See: `.chezmoiscripts/arch/run_once_after_85-configure-wifi-regdom.sh` output for instructions
  - Benefits: Unlock all Wi-Fi channels, enable full 5GHz/6GHz spectrum, optimize transmit power
  - Verify: `iw reg get` (should show `country ES: DFS-ETSI`)

### Documentation
See `cachyos-postinstall-audit.md` for the complete audit comparing this setup with CachyOS recommendations.
