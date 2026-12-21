# Dotfiles

Personal [chezmoi](https://www.chezmoi.io/)-managed dotfiles.

## Prerequisites (macOS)

Install these before the first `chezmoi init`:

1. **[Homebrew](https://brew.sh/)** — package manager; initialized in `.zprofile` via `brew shellenv`
2. **git** — usually already on macOS, or `brew install git`
3. **[chezmoi](https://www.chezmoi.io/install/)** — `brew install chezmoi`

Everything else is installed by `chezmoi apply` via Homebrew Bundle.

Templates pick machine values by the output of `hostname`, so it must match a `[hosts."<hostname>"]` key in `.chezmoidata/host-*.toml`. To reuse an existing entry on a new Mac, set the name before `chezmoi init`:

```sh
sudo scutil --set HostName Pulsar-MacBook-Pro
```

## Homebrew packages

Packages are declared in [`~/.config/homebrew/Brewfile`](dot_config/homebrew/Brewfile.tmpl), grouped into:

1. **Required by configs** — shell, prompt, editor aliases
2. **Dev tools** — `gh`, `git`
3. **Apps** — GUI / personal software

On apply, `run_onchange_before_brew-bundle` runs `brew bundle` whenever that file changes.

```sh
# edit the package list
ce ~/.config/homebrew/Brewfile

# install missing dependencies (also happens automatically on apply when it changes)
brew bundle --no-upgrade --file=~/.config/homebrew/Brewfile

# explicitly upgrade Brewfile dependencies
brew bundle upgrade --file=~/.config/homebrew/Brewfile
```

JetBrainsMono Nerd Font is installed automatically on apply via a separate `run_onchange_` script.

Rectangle settings live in [`~/.config/rectangle/RectangleConfig.json`](dot_config/rectangle/RectangleConfig.json). When that file changes, `run_onchange_after_import-rectangle-config` copies it to `~/Library/Application Support/Rectangle/` and restarts Rectangle, which imports it. To update it, export from Rectangle's App Settings tab and replace the file in this repo.

## macOS settings

On macOS, apply runs these scripts when their data changes:

- `run_onchange_after_set-macos-defaults` applies the `[macos]` tables in [`.chezmoidata/shared.toml`](.chezmoidata/shared.toml):
  - `defaults` covers appearance, tap to click, Finder, Dock behavior, window tiling, and login settings.
  - `symbolic_hotkeys` covers keyboard shortcuts. Spotlight's Cmd+Space is off so Tinycast can use it, and Cmd+Shift+3 copies a selection to the clipboard.
  - `keyboards` swaps Option and Command on external PC-layout keyboards, matched by USB vendor and product ID. macOS applies the swap the next time the keyboard connects.
- `run_onchange_after_set-dock` applies each host's `dock` table: autohide, the autohide delay, and tile size.
- `run_onchange_after_set-power` runs `sudo pmset -c` with the host's `power.ac` values. Only the work Mac sets them.
- `run_onchange_after_set-tinycast` applies the `[tinycast]` table: the Cmd+Space hotkey, compact mode, and apps whose clipboard history Tinycast skips.

To capture a new setting, change it in System Settings and find the key with `defaults read <domain>` or by diffing `defaults read` output before and after. Add it to `[macos].defaults` only if it differs from the macOS default.

Some settings stay manual because macOS does not expose them as stable `defaults` keys. These include menu bar icon visibility, Dock app order, and text replacements. The text replacements contain a personal email address and would not belong in this public repo anyway.

## Secrets from 1Password

Work hosts read secrets from the personal 1Password account (`[onepassword].account` in `shared.toml`). Each host's `onepassword` table names the items.

- **SSH:** the 1Password SSH agent holds the key. `~/.config/1Password/ssh/agent.toml` points the agent at the vaults in `ssh_key_vaults`. `~/.ssh/config` sends every host to the agent socket and names the key's public half, which this repo stores, so ssh offers only that key. On a new Mac, turn on Settings › Developer › "Use the SSH agent" in 1Password.
- **`~/.netrc`:** rendered from the `gitlab_token` item on each apply, because proto's GitLab package plugins read it. The token still lands on disk, but 1Password is the only place it is stored.
- **GPG:** `run_once_after_import-gpg-keys` imports each key in `gpg_keys` from a 1Password document titled `GPG secret key <fingerprint>` and marks it as ultimately trusted. It skips keys already in the keyring.
- **gh and glab:** 1Password shell plugins wrap both CLIs in shell functions that set `GH_TOKEN` or `GITLAB_TOKEN` from 1Password. gh reads the "GitHub token" item in Private on every host. glab reads the `gitlab_token` item on work hosts. `~/.config/op/plugins/*.json` holds the item and vault IDs, and zshrc sources `~/.config/op/plugins.sh`. Both CLIs also stay signed in with their own tokens, because scripts and apps call them outside an interactive shell. For example, frm's `deploy/local/environment/apps/gen2/build.sh` reads `glab config get token`.

Templates call `op`, so `chezmoi apply`, `diff`, and `status` ask for Touch ID when 1Password is locked.

## Toolchains

- git-lfs installs on every host, because the global gitconfig requires the LFS filter.
- On work hosts, `glab` is pinned in the global proto config with the same plugin file the frm repo uses, so it works outside frm. `run_onchange_after_install-proto-plugin-tools` installs it along with `jq`.

## Linux (CachyOS and other Arch systems)

The same repo supports Arch-based Linux. OS differences live in `.chezmoi.os` conditionals, and machine values live in `.chezmoidata/host-*.toml`.

Install these before the first `chezmoi init`:

```sh
sudo pacman -S --needed git chezmoi
```

The CachyOS desktop is already in chezmoi data as `gaming-pc` in [`.chezmoidata/host-cachy.toml`](.chezmoidata/host-cachy.toml). For another Linux machine, add a `[hosts."<hostname>"]` entry there, using the output of `hostnamectl hostname`.

Packages are listed in [`.chezmoidata/packages.toml`](.chezmoidata/packages.toml). `run_onchange_before_pacman` installs the official packages with `pacman` and the AUR packages with `paru`, and re-runs when the lists change. `run_onchange_after_configure-linux` sets zsh as the login shell and enables the Docker service.

Differences from macOS:

- No Homebrew. The Brewfile, `trust.json`, and `.zprofile` are ignored on Linux.
- `/etc/zsh/zshenv` replaces `/etc/zshenv` because Arch's zsh reads the former.
- The font script installs JetBrainsMono Nerd Font into `~/.local/share/fonts` and refreshes the font cache.
- Arch installs Zed as `zeditor`, so chezmoi links it to `~/.local/bin/zed`.
- Tinycast and Rectangle are skipped because KDE covers launching and tiling. Ardia has no Linux build, and Chrome is skipped because CachyOS ships Firefox.
- The Antigravity CLI (`agy`) comes from Google's install script, which is their recommended Linux method, instead of a package.
- `jq` comes from proto on every OS, pinned in `dot_proto/dot_prototools.tmpl` with a community plugin.

## Setup

```sh
chezmoi init --apply jacobdrury/dotfiles
```

Or, if this repo is already the chezmoi source directory:

```sh
chezmoi apply
```

The first apply:

1. Runs `brew bundle` from the Brewfile
2. Installs `/etc/zshenv` (sets `ZDOTDIR`; prompts for `sudo`)

Then open a new login shell:

```sh
exec zsh -l
```

## Day-to-day

```sh
c edit ~/.config/zsh/.zshrc          # edit a managed file (opens in Zed, then applies)
ce ~/.config/homebrew/Brewfile       # add/remove brew packages
c apply                              # apply pending changes (runs brew bundle if Brewfile changed)
c diff                               # preview what would change
c status                             # see managed file status
```

`c` is an alias for `chezmoi`. Auto-commit and auto-push are enabled, so edits made through `chezmoi edit` are committed and pushed automatically.
