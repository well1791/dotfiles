# AGENTS.md

Personal dotfiles repository managed with [chezmoi](https://chezmoi.io). Source files live in `home/`; chezmoi renders them to `~`.

## Environment

- **Shell:** fish
- **Terminal:** ghostty
- **Editors:** emacs (primary, Spacemacs holy mode), helix (fallback), doom-emacs (legacy)
- **Key-remapper:** kanata
- **AI Agent:** pi (terminal coding agent)
- **Fuzzy finder:** television (replaces fzf for shell integration)

## Commands

```sh
chezmoi apply          # apply source → target
chezmoi diff           # preview changes without applying
chezmoi edit <file>    # edit a target's source file
chezmoi add <file>     # add a new file to chezmoi management
```

**NEVER run `chezmoi apply` yourself — always defer it to the user.** Make source edits, verify with read-only commands (`chezmoi diff`, `chezmoi cat`, `chezmoi managed`), and report the pending changes so the user can run `chezmoi apply` themselves.

No automated tests — verify changes manually (start a new shell, reload the tool, etc).

## Critical Rule: All Config Through Chezmoi

**NEVER create or edit config files directly in `~` or `~/.config/`.** All configuration for every CLI tool, shell, editor, or service MUST be managed through chezmoi source files in this repository. When adding, modifying, or troubleshooting any tool's config:

1. Locate or create the source file under `home/` (e.g., `home/dot_config/<tool>/`)
2. Edit the chezmoi source, not the target
3. Run `chezmoi apply` to deploy
4. If a config file already exists in `~` but not in chezmoi, run `chezmoi add <file>` first

This applies to dotfiles, shell configs, editor settings, tool configs — everything.

## Chezmoi Naming Conventions

| Prefix/Suffix | Effect |
|---|---|
| `dot_` | → `.` in target path |
| `executable_` | sets `+x` permission |
| `.tmpl` | processed as Go template |
| `private_` | sets `0600` permission |
| `run_onchange_before_` | install script, re-runs when content changes |
| `run_onchange_after_` | post-install script, re-runs when content changes |
| `run_once_before_` | one-shot script, runs exactly once ever |
| `run_once_after_` | one-shot post-install script, runs exactly once ever |

## Repository Structure

```
.chezmoiroot                    ← Points chezmoi source to home/
.chezmoiversion                 ← Minimum chezmoi version
home/                           ← The actual chezmoi source dir (via .chezmoiroot)
├── .chezmoi.toml.tmpl          ← Config template: feature flags + distro detection. MUST live here —
│                                  `chezmoi init` only looks for it in the source dir, never the repo root
├── .chezmoiexternal.toml.tmpl  ← Declarative external deps (GitHub releases, fonts)
├── .chezmoiignore.tmpl         ← Distro + feature-flag exclusions
├── .chezmoiremove.tmpl         ← Files chezmoi actively removes from target
├── .chezmoiscripts/            ← ALL install/configure scripts (not in home/ root)
│   ├── run_onchange_before_*   ← Generic install scripts (distro-agnostic)
│   ├── run_once_after_*        ← One-shot configure scripts
│   ├── arch/                   ← Arch/CachyOS-specific scripts (paru/AUR)
│   ├── debian/                 ← Debian/Ubuntu-specific (future)
│   └── fedora/                 ← Fedora/RHEL-specific (future)
├── .chezmoitemplates/          ← Shared library + script snippets
├── dot_config/                 ← Tool configurations
├── dot_local/                  ← User-local binaries and data
└── ...                         ← Other dotfiles
```

## Feature Flags

Defined in `.chezmoi.toml.tmpl`, auto-detected or prompted on first `chezmoi init`:

| Flag | Type | Purpose |
|---|---|---|
| `distro` | string | Distro family for template branching, from `/etc/os-release`: the `ID` when known (`cachyos`, `arch`, `manjaro`, `endeavouros`, `ubuntu`, `debian`, `linuxmint`, `pop`, `fedora`, `rhel`, `centos`, `rocky`, `almalinux`), otherwise the first `ID_LIKE` entry (e.g. Omarchy → `arch`). Mirrors the `ID_LIKE` fallback in `install-lib.sh`; add an ID to `$knownDistros` in the template to branch on it directly. |
| `ephemeral` | bool | Cloud/VM/container instance — skip heavy installs |
| `headless` | bool | No screen/keyboard — skip GUI configs |
| `work` | bool | Work machine — include work-specific configs |
| `personal` | bool | Personal machine — include personal secrets |

Use in templates: `{{ if .headless }}`, `{{ if eq .distro "cachyos" }}`, etc.
Use in `.chezmoiignore.tmpl` to exclude entire config trees per machine type.

## Code Style

- **Shell scripts:** POSIX `sh` with `set -e`. Use `snake_case` for variables. chezmoi runs every script with stdout **piped** (never a TTY), so `curl | sh` installers must be given their non-interactive flag (e.g. Nix: `install --no-confirm`); `sudo` prompts are unaffected (they use the controlling terminal). Scripts are separate processes — the library's `load_tool_paths` runs on every `source` and puts nix, `~/.cargo/bin`, `~/.bun/bin`, `~/.local/bin`, … on PATH, so a tool installed by an earlier script in the same `apply` is visible to later ones without a shell restart (call it again after installing if the *same* script needs the new tool).
- **Chezmoi templates:** follow existing Go template patterns in `.tmpl` files.
- **Config files:** follow the tool's documented format. Check docs before guessing syntax.
- Guard against missing commands before using them (see `install.sh` for patterns).

## Adding CLI Tools

### 1. Installation Script

Create the script in `home/.chezmoiscripts/`:
- **Distro-agnostic** (uses `install_packages`): `home/.chezmoiscripts/run_onchange_before_<NN>-install-<tool>.sh.tmpl`
- **Distro-specific** (uses paru/AUR directly): `home/.chezmoiscripts/arch/run_onchange_before_<NN>-install-<tool>.sh.tmpl`

**Numbering ranges** (lower runs first):
- `00-09` System prerequisites — `10-29` Language/runtime managers — `30-49` Language toolchains
- `50-59` Container tools — `60-69` Runtime tools — `70-79` CLI tools/utilities
- `80-89` Desktop/system integration — `90-99` Tools with dependencies on earlier installs

**Ordering rule:** chezmoi runs scripts in alphabetical order of their target path within each phase (`run_onchange_before_*` → files → `run_*_after_*`), and `.chezmoiscripts/arch/` sorts **after** every generic script. So anything that must run early — or that generic scripts depend on — lives in the generic directory with a runtime distro guard (`[ "$(get_os_family)" = arch ]`), like `00-install-aur-helper`, `01-install-kanata`, `02-install-helium-browser`. Pick the number by when it should run, not by category.

**Conditional scripts:** `.chezmoiignore.tmpl` does **not** apply to scripts (an exact script path there is silently ignored; verified on v2.73.3). Skip a script by machine type with a guard inside the script itself: `{{ if .headless -}} log_info "…"; exit 0; {{ end -}}` — see `01-install-kanata`, `02-install-helium-browser`, `62a-install-laya`, `arch/80-install-fuse2`.

**Use `run_onchange_` for installs** (re-runs when script content changes).
**Use `run_once_` only for one-shot configure** scripts that must never re-run.

**Template:**
```sh
{{ template "install-header.sh.tmpl" . }}
# Install <tool> (<short description>)
# <upstream URL>

if log_version <cmd>; then exit 0; fi

log_info "Installing <tool>..."
install_packages <package-name>

if ! check_command <cmd>; then die "<tool> installation failed"; fi
log_success "<tool> installed" "$(get_version <cmd>)"
```

For `curl | sh` installers use `download_and_run "<url>" "Installing <tool>..." <non-interactive-args...>` (extra args are forwarded as `sh -s -- <args>`) instead of `install_packages`.

**Available helpers** (`install-lib.sh`): `check_command`, `require_command`, `check_any_command`, `install_packages` (repo packages — delegates to Omarchy's `omarchy-pkg-add` when present, else paru/yay/pacman/apt/dnf/apk), `install_aur_packages` (AUR packages — `omarchy-pkg-aur-add`, else paru/yay, dies without a helper), `download_and_run` (curl/wget → `sh -s --`, forwards installer args), `load_tool_paths` (auto-run on source; puts nix, cargo, bun, uv tools on this script's PATH), `log_success`, `log_info`, `log_warn`, `log_error`, `die`, `log_version`, `is_dry_run`, `get_version`.

**Package manager preference (Arch): use the distro's defaults.** On Omarchy, `install_packages` and `install_aur_packages` delegate to `omarchy-pkg-add` / `omarchy-pkg-aur-add` (pacman + `yay`, skipping what is present and verifying the result; `omarchy-pkg-install`/`pkg-aur-install` are interactive fzf TUIs and not for scripts). On CachyOS that means `paru`, on plain Arch whatever helper `00-install-aur-helper` had to bootstrap. The library fallback order is `paru` → `yay` → `pacman` for repo packages, and AUR packages always go through `install_aur_packages` (`pacman` cannot install them). Never add a script that insists on a specific helper.

### 2. Configuration

Place config in `home/dot_config/<tool>/` using chezmoi naming conventions above.

### 3. Fish Shell Integration

If the tool needs shell init, create `home/dot_config/fish/conf.d/<tool>.fish`:
```fish
if not command -v <cmd> >/dev/null 2>&1; exit; end
<cmd> init fish | source
```

### 4. Documentation and Updates

After adding, removing, or modifying any CLI tool installation, **all** of these must be updated in the same change:

- Add to `README.md` under "What Gets Installed"
- If the tool has self-update capability, add a section to `home/dot_local/bin/executable_update-all`
- If the tool is updated via system packages only, verify it's covered by the system package step in `update-all`
- Update the header comment in `executable_update-all` to list all managed tools
- Document dependencies in the table below
- Update this `AGENTS.md` file if the change affects conventions, dependencies, or integration patterns

### 5. Navi Cheatsheet

`navi --tldr <query>` is configured (`client.tealdeer: true` in `config.yaml`) to pull live tldr-pages through tealdeer. **A hand-written cheat is NOT required for every tool.**

Write a `.cheat` file at `home/dot_config/navi/custom-cheats/<tool>.cheat` only when at least one applies:
- **Dynamic selectors** (`$ variable:` lines, e.g. picking a git branch or container) — tldr is static text and can't do this.
- **Personal/internal tool** with no tldr page (e.g. twg, lazyjira, absurd, update-all).
- **Personal or environment-specific commands** beyond tldr basics (e.g. kanata layers, home-manager flake path).

For a generic public tool already on tldr (devenv, duf, nix, zoxide, ...), skip the cheat and run `ntldr <tool>` (fish alias for `navi --tldr <tool>`) instead.

**Format:**
```cheat
% <tool>, <tag1>, <tag2>

# <Description of command>
<command-with-placeholders>

# <Description of another command>
<another-command>

$ variable: <command that produces selectable options> | fzf
```

**Rules:**
- First line is `%` followed by tool name and comma-separated tags for discovery
- Each snippet starts with a `# comment` description, followed by the command on the next line
- Use `<placeholder>` for user-provided values
- Use `$ variable:` lines at the bottom to define interactive selectors (piped through fzf)
- Include the 3-5 most common operations — not an exhaustive reference
- Check the tool's `--help` or `tldr` output for the most useful commands
- Look at existing cheats in `home/dot_config/navi/custom-cheats/` for style reference

## Tool Dependencies

| Tool | Depends On | Reason |
|---|---|---|
| AUR helper (yay on Omarchy, paru on CachyOS) | base-devel, git (Arch) | Required by every AUR package (`aim-bin`, `lazyjira-bin`, `kdotool`, `tuios-bin`, `lean-ctx-bin`, `leaf-markdown-viewer-bin`). **Use the distro's default — never force one.** Omarchy ships `yay` in its own repo and the scripted installers `omarchy-pkg-add` (repos) / `omarchy-pkg-aur-add` (AUR), which `install_packages`/`install_aur_packages` delegate to when present; CachyOS preinstalls `paru`. `run_onchange_before_00-install-aur-helper.sh.tmpl` only guarantees *some* helper exists and bootstraps `paru` from the AUR solely on plain Arch (prebuilt `paru-bin` first, source build as fallback — the prebuilt one is linked against the maintainer's libssl and is rejected when the system's openssl is a major behind). Must be the first Arch script — `arch/` scripts sort after all generic ones, too late for `74-install-aim`/`78-install-lazyjira`. |
| fish | — | Primary shell, installed as a system package by `run_onchange_before_70-install-cli-tools.sh.tmpl` (not home-manager). Switching the login shell (`chsh -s /usr/bin/fish`) is manual. Nix's fish PATH integration is owned by `config.fish` because the Determinate installer only writes it when fish exists at install time. |
| nix | — | Installed by the Determinate Systems installer in `run_onchange_before_10-install-nix.sh.tmpl`, non-interactively (`install --no-confirm` — chezmoi pipes script stdout, so the installer's default TTY confirmation fails). Later scripts see it automatically through the library's PATH loader (`load_tool_paths`). |
| navi | fzf (system) | Uses fzf as pipe filter backend. Cannot use television (TUI, not a unix filter). |
| devenv | nix, home-manager | Declared in `home.nix` home.packages; tracks nixpkgs, updated via `update-all`'s `home-manager switch` step |
| direnv | — | Auto-loads .envrc; integrates with devenv for automatic shell activation |
| pi | — | Terminal coding agent; native system package `pi-coding-agent` (Omarchy repo, self-contained binary — no Node/bun), installed by `run_onchange_after_60-install-pi.sh`; extensions updated via `update-all` step 12 (`pi update --extensions`), binary via system packages. The packaged binary is bun-compiled (pi reports `/$bunfs/root/pi`), so `pi update --self`/`--all` refuse to self-update — the `selfUpdateCommand` setting in `dot_pi/agent/settings.json` delegates binary updates to `paru -S --noconfirm pi-coding-agent` (runs only when pi.dev reports a newer release). Pi rewrites `settings.json` at runtime (`extensionChangelogVersions` bumps on every `pi update --extensions`, plus its own JSON formatting — multi-line arrays, no trailing newline), so re-adopt the live target into the chezmoi source after extension updates instead of hand-editing, or `chezmoi diff` shows permanent drift. Retired the old bun-global install + `~/.pi/agent/bin/pi` nix-node wrapper (bun's global tree vanished → `MODULE_NOT_FOUND`). `dot_pi/agent/extensions/omarchy/` holds the Omarchy-bundle slot with backdrop+footer only (symlinked to `/usr/share/omarchy/default/agents/pi`) — Omarchy's web tools are skipped because the `pi-smart-*` npm packages own those tool names and pi hard-errors on duplicates. |
| distrobox | podman | Container manager that uses podman as backend |
| fuse-overlayfs | podman | Rootless podman overlay mount helper — REQUIRED by `~/.config/containers/storage.conf` (`mount_program`); the graphroot at `/mnt/storage/containers/storage` stores layer whiteouts in fuse (`.wh.*`) format, so native kernel overlay cannot mount those layers (phantom files break container boots). Installed by `run_onchange_before_53-install-fuse-overlayfs.sh.tmpl`. |
| podman-compose | podman | docker-compose-compatible multi-container orchestrator for podman |
| television | — | Standalone. Replaces fzf for shell integration (Ctrl-T, Ctrl-R) only. |
| avahi | nss-mdns | mDNS responder for .local hostname resolution on local network |
| tuios | — | Terminal multiplexer/window manager, installed via AUR package `tuios-bin`; pi agent-state integration via `.chezmoiscripts/run_onchange_after_93-integrate-tuios-pi.sh` (tuios-owned files, re-run keyed on tuios version) |
| vortix | openvpn | VPN TUI that manages tunnels via system openvpn binary |
| nordvpn | — | Commercial VPN CLI + daemon + official GUI tray app; AUR packages `nordvpn-bin` + `nordvpn-gui-bin` via generic `run_onchange_before_76a-install-nordvpn` (Arch-family guard inside; depends on the 00 AUR helper). Script enables `nordvpnd`, adds the user to the `nordvpn` group (re-login needed), and kicks tray registration with `nordvpn set tray off/on` (the bar icon is drawn by `norduserd` and its first-start registration can silently fail — repeat the toggle if it ever disappears); GUI autostarts via `dot_config/autostart/nordvpn-gui.desktop`; updated by `update-all` step 1. |
| opentabletdriver | AUR helper | Userspace tablet driver + GUI (`otd-gui`) for the Huion H420X (`256c:0064`); generic install and enable scripts have headless and Arch-family guards. User service: `opentabletdriver.service`. The package installs system-wide `wacom` and `hid_uclogic` modprobe overrides and udev rules that can hide supported physical devices from libinput even when the daemon is stopped. Detection, express keys and pressure need device testing; see README for rollback considerations. Updated by `update-all` step 1. |
| sqlit | uv | Installed via uv tool with mssql-python driver |
| lazyjira | — | Standalone Go binary; uses Jira REST API directly |
| twg | — | Atlassian Teamwork Graph CLI — one CLI for Jira, Confluence, and Bitbucket; replaces the retired atlcli + bkt. Official installer via `run_onchange_before_78a-install-twg` with `--skip-login` (OAuth needs a TTY + browser, so it cannot run inside `chezmoi apply`; skipped on headless). Run `twg login` once manually, `twg doctor` verifies auth. The installer links the bundled `twg` / `twg-jira` / `twg-confluence` / `twg-setup` skills into `~/.agents/skills/` (universal Agent Skills layout that pi reads, like the omarchy/superwhisper links there) — **twg-owned, never `chezmoi add`**. Updated by `update-all` step 17 (`twg upgrade` + `twg skills install`). House rules for agents: the `atlassian-routing` skill (`~/.agents/skills/`). |
| hunk | bun | Review-first terminal diff viewer, installed via bun global (npm: hunkdiff) |
| pdf-inspector | bun | Firecrawl PDF → Markdown CLI (Rust core via napi); bun global `@firecrawl/pdf-inspector`; agent rule: prefer over pdftotext (`APPEND_SYSTEM.md` → PDF Reading); updated by update-all step 14b |
| little-coder | bun, node (nix/home-manager) | pi-based coding agent tuned for small local models; installed via bun global (npm: little-coder); wrapper at `~/.pi/agent/bin/little-coder` execs the launcher under `~/.nix-profile/bin/node` so direnv/devenv-forced old Node can't trip the Node ≥ 22.19 preflight. **Currently skipped** by an explicit `exit 0` at the top of its script (its `bun add -g` stopped the first bootstrap, not yet diagnosed). |
| delta | — | Syntax-highlighting pager for git; installed via system package `git-delta`, configured as the default `core.pager` in `dot_gitconfig.tmpl` |
| mergiraf | — | Syntax-aware git merge driver; installed via system package, configured in `dot_gitconfig.tmpl` + `dot_gitattributes` |
| gh | — | GitHub CLI (PRs, issues, releases from the terminal); installed via system package `github-cli` by `70-install-cli-tools`; updated by system packages (update-all step 1) |
| lean-ctx | — | Context intelligence layer for AI agents; AUR package `lean-ctx-bin` (`arch/92-install-lean-ctx`), upgraded by `update-all` step 1 — never `lean-ctx update` (pacman-owned binary; it also rewrites shell hooks and the lean-ctx block in `~/.pi/agent/AGENTS.md`). Daemon autostart `lean-ctx-daemon.service` (tool-owned) enabled by `run_onchange_after_94-enable-lean-ctx-daemon`. |
| pi-lean-ctx | lean-ctx, bun | Pi extension that routes built-in tools through lean-ctx CLI. At every session start lean-ctx syncs its `<!-- lean-ctx-rules -->` block into `~/.pi/agent/AGENTS.md`; that block is adopted byte-exact in the chezmoi source `home/dot_pi/agent/private_AGENTS.md` (which, like lean-ctx's output, has no trailing newline; `private_` keeps the 0600 lean-ctx sets). After a rules version bump `lean-ctx rules diff` + `chezmoi diff` show drift — re-adopt the target's block into the source, never strip it. |
| choose | rust (cargo) | Human-friendly alternative to cut/awk; installed via `cargo install choose` |
| serena | uv, python 3.13 | Semantic code tools via LSP; provided by the @bacnh85/pi-serena pi extension, which spawns its own worker. lean-ctx's gateway spawns a second, pinned copy (`uvx serena-agent==<pin>` in `~/.config/lean-ctx/config.toml` — `update-all` warns when the pin trails the uv tool). lean-ctx never compresses `serena_*` output: its API proxy is off, and `live_compress_exclude` is unset so Serena's tools stay protected by default. |
| python-lsp-server | uv | Python LSP; installed via `uv tool install python-lsp-server` |
| gopls | nix, home-manager | Go LSP; declared in `~/.config/home-manager/home.nix` |
| postgresql | nix, home-manager | User-level instance for Absurd; declared in home.nix, systemd user service on port 5433 |
| absurdctl | uv, postgresql | Durable workflow CLI; installed via `uv tool install`, connects to user-level postgres on port 5433 |
| emacs | (standalone) | Primary editor: Spacemacs develop clone at `~/.emacs.d` — upstream-managed (not chezmoi-tracked), `git -C ~/.emacs.d pull --ff-only` via `update-all` step 18. Chezmoi tracks only `~/.spacemacs` (`home/dot_spacemacs`, holy mode — no evil). Direct launch (no daemon, no client plumbing); packages managed by Spacemacs itself (package.el) on first launch. Emacs binary updated by the system package step. |
| helium-browser | — | GUI web browser (Chromium-based, by imput); system package `helium-browser-bin` via the Omarchy/CachyOS repo or AUR, installed by `run_onchange_before_02-install-helium-browser.sh.tmpl` (generic dir + Arch guard so it runs early; `arch/` scripts sort last), updated by `update-all` step 1. Skipped on headless machines. |
| kanata | udev, uinput group | Keyboard remapper; AUR package `kanata-bin` (upstream prebuilt) via `run_onchange_before_01-install-kanata.sh.tmpl` (generic dir + Arch guard, runs right after the AUR helper). The script also writes kanata's documented udev rule (`/etc/udev/rules.d/99-input.rules`, `MODE=0660 GROUP=uinput`, `static_node=uinput`) and adds the user to `uinput` — a re-login is needed before `systemctl --user enable --now kanata.service` works. Config is an external git repo; the user unit is chezmoi-managed. Skipped on headless machines. |
| neo | chezmoi, fuse2 (Arch) | GUI word processor; upstream Linux AppImage managed from GitHub releases with a desktop launcher, refreshed via `update-all`; Arch-family FUSE 2 dependency is installed by `arch/run_onchange_before_80-install-fuse2.sh.tmpl`; skipped on headless and ephemeral machines. |
| billion-context | pi | Context-compression layer for pi: declared as `npm:billion-context` in the chezmoi-managed `settings.json` (native pi plugin, so no `bili` CLI; updated via `update-all`'s `pi update --extensions` step). Since 0.1.219 the engine runs in-process (inline lane) — no proxy or port is spawned; `BILI_PI_INLINE=0` restores the proxy posture. Config chezmoi-managed at `dot_config/billion-context/` with built-in subagents disabled (`pi.subagents: false`, keeps `pi-subagents` as the only delegate surface); state `~/.local/share/billion-context/sessions/`, log `~/.local/state/billion-context/bili.log`. Never add the legacy standalone `billion-context-pi` package (double compression). |
| laya-serve | uv, python 3.13, HF checkpoints (~1.6 GiB) | Local decision engine for pi ask_laya; systemd user unit on 127.0.0.1:8082; updated via `LAYA_VERSION` pin bump in `run_onchange_before_62a-install-laya` + `chezmoi apply` (not covered by update-all); ops doc `docs/laya-serve.md`. Skipped on ephemeral machines. |
| age | — | X25519 encryption for chezmoi secrets (`.age` files); installed by `run_onchange_before_05-install-age.sh.tmpl`; identity at `~/.config/chezmoi/key.txt` (never committed), recipient baked into `.chezmoi.toml.tmpl`. Required because chezmoi's built-in age only supports passphrase mode. |

Do NOT replace fzf with television for tools that pipe through fzf. Television is a full-screen TUI requiring `--source-command`, not stdin piping.

## Critical Rule: Keep PII Out of Source Files

**This repository is PUBLIC.** Never commit personally identifiable information (PII) directly into source files. This includes:

- Email addresses (personal, work, or third-party)
- Full names
- Employer names or work domains
- Hardcoded absolute home-directory paths (e.g., `/home/<user>/...`)
- API keys, tokens, or secrets (use `age` encryption via chezmoi)

A home-relative path written as `~/...` is **not PII**. Do not treat it as a personal home-directory path or replace it just to avoid exposing the home directory; `~` does not identify the user or their machine.

### Home-Directory Path Notation

Choose notation based on what the consuming shell or file format actually supports:

- Prefer `~/...` in documentation, command examples, and config formats that support tilde expansion.
- Use `$HOME/...` only when the consuming shell or application expands the environment variable.
- Prefer a target system's native home-directory setting or variable when it has one.
- Use chezmoi's built-in `.chezmoi.homeDir` value only when the rendered target genuinely requires an absolute home path and no native runtime/home-relative notation is appropriate. Keep the source path-independent by making it a `.tmpl` file.
- Do not assume that arbitrary config parsers expand `~` or `$HOME`; verify the target format before changing a path.

### How to Handle PII

Personal data is stored in `~/.config/chezmoi/chezmoi.toml` under `[data]` and referenced via Go template variables in `.tmpl` files:

| Variable | Purpose |
|---|---|
| `{{ .name }}` | Full name |
| `{{ .email }}` | Personal email |
| `{{ .work_email }}` | Work email |
| `{{ .partner_email }}` | Partner's email |
| `{{ .chezmoi.homeDir }}` | Built-in home directory value; use only when an absolute path is required |

New data fields are added via `promptStringOnce` in `.chezmoi.toml.tmpl`.

### When Adding Config That Contains PII

1. Name the file with `.tmpl` suffix (e.g., `dot_gitconfig.tmpl`)
2. Replace literal PII with the appropriate template variable; for home paths, follow the notation rules above
3. If the config uses `{{` for its own syntax, escape with `{{ "{{" }}`
4. Verify with `chezmoi cat <target-path>` that output is correct
5. Verify with `chezmoi diff` that no unintended changes occur

### Secrets and API Keys

Secrets MUST use chezmoi's age encryption:

```sh
chezmoi add --encrypt ~/.config/fish/api-keys.fish
```

This produces an `.age` file (e.g., `encrypted_api-keys.fish.age`) that is safe to commit. The age recipient is baked into `.chezmoi.toml.tmpl` and the matching identity lives at `~/.config/chezmoi/key.txt` — never commit it, and keep a backup outside the repo (losing it forces re-encrypting every secret). Chezmoi's built-in age only supports passphrase mode, so `chezmoi add --encrypt` needs the external `age` binary (installed by `run_onchange_before_05-install-age.sh.tmpl`). The SSH private key is managed the same way (`encrypted_private_id_ed25519.age` under `private_dot_ssh`); its `.pub` file is a `.tmpl` using `{{ .email }}` as the comment so no PII is committed.


## lean-ctx Integration

Dependency rows live in the Tool Dependencies table above. The block below is injected and managed by lean-ctx — do not hand-edit it.

<!-- lean-ctx -->
Prefer lean-ctx MCP tools over native equivalents for token savings:
`ctx_read` > Read/cat, `ctx_search` > Grep/rg, `ctx_shell` > bash, `ctx_tree` > ls/find.
Native Edit/Write/Glob stay as-is; use `ctx_edit` only when Edit needs an unavailable Read.
<!-- /lean-ctx -->
