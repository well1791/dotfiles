# |-- DEFAULT
set --global fish_greeting
set --global XDG_CONFIG_HOME "$HOME/.config"
set --global --export LESS "--no-init --RAW-CONTROL-CHARS --ignore-case --quit-if-one-screen --silent --tabs=4 --window=2"

fish_add_path -m ~/.local/bin

# |-- API KEYS
# Load API keys from separate file (not tracked in git)
if test -f $XDG_CONFIG_HOME/fish/api-keys.fish
    source $XDG_CONFIG_HOME/fish/api-keys.fish
end

# |-- BUN
set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH

# |-- RUST/CARGO
if test -d ~/.cargo/bin
    set --export PATH ~/.cargo/bin $PATH
end

# |-- NIX (Determinate Systems installer) — mirrors /etc/profile.d/nix-daemon.sh,
# which fish does not read. The installer writes its own fish snippet only when fish
# already exists at install time; on a fresh bootstrap nix (10-install-nix) lands
# before fish (70-install-cli-tools), so chezmoi owns this. ~/.nix-profile/bin is
# where home-manager puts nodejs, go, gopls, postgresql, devenv ...
if test -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
    set --export NIX_PROFILES "/nix/var/nix/profiles/default $HOME/.nix-profile"
    if test -f /nix/var/nix/profiles/default/etc/ssl/certs/ca-bundle.crt
        set --export NIX_SSL_CERT_FILE /nix/var/nix/profiles/default/etc/ssl/certs/ca-bundle.crt
    else if not set -q NIX_SSL_CERT_FILE
        set --export NIX_SSL_CERT_FILE /etc/ssl/certs/ca-certificates.crt
    end
    set --export PATH $HOME/.nix-profile/bin /nix/var/nix/profiles/default/bin $PATH
end

# |-- ~/.pi/agent/bin wrappers (little-coder; must come after BUN to take precedence)
set --export PATH ~/.pi/agent/bin $PATH

# |-- Podman
set --global --export PODMAN_COMPOSE_WARNING_LOGS false

# |-- TV
if status is-interactive
    tv init fish | source
end

# |-- ATUIN (shell history)
if status is-interactive
    atuin init fish | source
end

# |-- atlcli
fish_add_path $HOME/.atlcli/bin

# lean-ctx shell hook — begin
# Managed via conf.d/lean-ctx.fish; this marker prevents lean-ctx setup from injecting here.
# lean-ctx shell hook — end
