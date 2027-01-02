# Dotfiles

Personal [chezmoi](https://www.chezmoi.io/)-managed dotfiles for macOS and Arch Linux.

## Profiles

The public profile lives in `~/.local/share/chezmoi`. Personal machines use it
alone. The private work checkout lives in `~/.local/share/chezmoi-work` and
owns the work host data, T3 preferences, SSH config and public key,
`~/.config/zsh/work.zsh`, the commands in `~/.config/zsh/work/`, and local agent
instructions. Each profile uses its own config and state file under
`~/.config/chezmoi`.

Templates select the current machine by hostname. The personal Mac uses
[`host-air.toml`](.chezmoidata/host-air.toml) for `Jacobs-Air`. The CachyOS
desktop uses [`host-cachy.toml`](.chezmoidata/host-cachy.toml) for `gaming-pc`.
On a work machine, `chezmoi init` reads the private `.chezmoidata/host-work.toml`
into the local public profile config. Run it again after changing that file.
The `t3-preferences` template reads the private `.chezmoidata/t3-work.json`
directly so JSON `null` values survive.

## How the repo is organized

- **Data** lives in `.chezmoidata/`. chezmoi merges every file there into one tree.
  - `shared.toml` holds values for every machine: git name, appearance, Tinycast, and macOS preferences.
  - `host-*.toml` holds one machine's values under `[hosts."<hostname>"]`.
  - `packages.toml` lists the Arch packages.
- **Work-only files** are listed in `.chezmoiignore` under `if not $host.is_work`, so other machines never receive them. Templates read `$host.is_work` for work-only lines inside shared files.
- **Shared template snippets** live in `.chezmoitemplates/`:
  - `merge-json` overlays chezmoi's keys onto a JSON file that an app also writes.
  - `proto-env.sh` puts proto and Homebrew on `PATH` for scripts.
- **Scripts** are `run_onchange_*` or `run_once_*` templates at the repo root. Scripts meant for some machines start with an OS or host guard and render empty elsewhere. `run_onchange_` scripts re-run when their rendered text changes, so they embed a hash or the data they apply.

## New machine setup

### macOS

1. Install [Homebrew](https://brew.sh/), then `brew install git chezmoi`.
2. Set the hostname to match a `[hosts."<hostname>"]` entry. For example, run `sudo scutil --set HostName Jacobs-Air` on the personal Mac.
3. On a work Mac, sign in to 1Password. Under Settings > Developer, turn on "Use the SSH agent" and "Integrate with 1Password CLI".
4. On a work Mac, authenticate to the private Git host first. Use a clone URL that works before the SSH config exists. Set `WORK_REPO` to that URL locally and bootstrap the private profile before running the public init.

   ```sh
   mkdir -p "$HOME/.config/chezmoi"
   chezmoi -S "$HOME/.local/share/chezmoi-work" \
     -c "$HOME/.config/chezmoi/work.toml" \
     --persistent-state "$HOME/.config/chezmoi/work-state.boltdb" \
     init --apply --guess-repo-url=false "${WORK_REPO:?Set WORK_REPO to the private clone URL}"
   ```

5. Initialize and apply the public profile on every Mac.

   ```sh
   chezmoi init --apply jacobdrury/dotfiles
   exec zsh -l
   ```

   The first apply runs `brew bundle`, installs `/etc/zshenv` with `sudo`, and applies the macOS settings.

6. Finish the manual steps.
   - `gh auth login`, and on work machines `glab auth login --hostname gitlab.com`.
   - On work machines, `aws sso login` for each SSO session.
   - In Ardia, turn on Settings › Advanced › "Let the ardia command control Ardia". Ardia then installs its agent skills.
   - Open Tinycast once and allow Accessibility access so its hotkeys work.

### Linux (CachyOS and other Arch systems)

```sh
sudo pacman -S --needed git chezmoi
chezmoi init --apply jacobdrury/dotfiles
```

For a new Linux machine, add a `[hosts."<hostname>"]` entry using `hostnamectl hostname`. See [Linux differences](#linux-differences).

## Day-to-day

```sh
c edit ~/.config/zsh/.zshrc          # edit a managed file (opens in Zed, then applies)
ce ~/.config/homebrew/Brewfile       # add or remove brew packages
c apply                              # apply pending changes
c diff                               # preview what would change
c status                             # list managed files that differ
```

`c` runs `chezmoi`. Public edits through chezmoi commit automatically. Review commits before pushing them manually.

On work machines, `~/.local/bin/cw` runs chezmoi with the private source, config, and state.
Use `c source-path <path>` and `cw source-path <path>` to find the owner before
editing. Run `cdiff` or `cdoctor` to check both profiles. On personal machines
they check only the public profile.

Run `cup` to pull each checkout with `--ff-only` and apply it. On a work machine
it updates and applies the private profile first. It stops if that checkout or
its data is missing. After pulling public changes, it runs `chezmoi init` to
refresh the local config before applying the public profile.

## Homebrew packages

Packages are declared in [`~/.config/homebrew/Brewfile`](dot_config/homebrew/Brewfile.tmpl). Shared entries come first, then a work-only block. `run_onchange_before_brew-bundle` runs `brew bundle` whenever the rendered Brewfile changes.

```sh
brew bundle --no-upgrade --file=~/.config/homebrew/Brewfile   # install missing entries
brew bundle upgrade --file=~/.config/homebrew/Brewfile        # upgrade entries
```

JetBrainsMono Nerd Font installs from its own `run_onchange_` script.

## macOS settings

- `run_onchange_after_set-macos-defaults` and `run_onchange_after_set-macos-keyboard` apply the `[macos]` tables in [`shared.toml`](.chezmoidata/shared.toml):
  - `defaults` covers appearance, tap to click, Finder, Dock behavior, window tiling, and login settings.
  - `symbolic_hotkeys` covers keyboard shortcuts. Spotlight's Cmd+Space is off so Tinycast can use it, and Cmd+Shift+3 copies a selection to the clipboard.
  - `keyboards` swaps Option and Command on external PC-layout keyboards, matched by USB vendor and product ID. The script asks macOS to reload the saved swap so Command sits next to the space bar.
- `run_onchange_after_set-dock` applies each host's `dock` table: autohide, the autohide delay, tile size, and the app order if the host lists one. Apps that are not installed are skipped.
- `run_onchange_after_set-power` runs `sudo pmset -c` with the host's `power.ac` values. Only the work Mac sets them.

To capture a new setting, change it in System Settings and diff `defaults read <domain>` before and after. Add it to `[macos].defaults` only if it differs from the macOS default.

Menu bar icon visibility and text replacements stay manual. macOS keeps the menu bar layout in a binary blob, and the text replacements contain a personal email address.

## App settings

- **Rectangle:** settings live in [`RectangleConfig.json`](dot_config/rectangle/RectangleConfig.json). When it changes, `run_onchange_after_import-rectangle-config` copies it to `~/Library/Application Support/Rectangle/` and restarts Rectangle, which imports it once. To update it, export from Rectangle's App Settings tab and replace the file.
- **Tinycast:** `run_onchange_after_set-tinycast` applies the `[tinycast]` table: hotkeys for the launcher, clipboard history and emoji, compact mode, and apps whose clipboard history Tinycast skips. The local.tinycast LaunchAgent opens Tinycast at login. To capture a new hotkey, set it in Tinycast and read `defaults read com.abueammar.tinycast`.
- **T3 Code:** T3 owns its settings files and adds keys as it updates. `settings.json`, `client-settings.json`, and `desktop-settings.json` are modify templates that use `merge-json`. chezmoi sets the theme and terminal font on every host, and the work Mac's saved preferences from `t3-work.json`. T3 keeps every other key, such as window bounds. When chezmoi's keys already match, the file is left alone. The private profile owns `keybindings.json` on the work Mac.

## Secrets from 1Password

Work machines read secrets from the personal 1Password account (`[onepassword].account` in `shared.toml`). Each host's `onepassword` table names the items.

- The 1Password SSH agent holds the private key. `~/.config/1Password/ssh/agent.toml` points the agent at the vaults in `ssh_key_vaults`. The private profile installs the public key and `~/.ssh/config` so SSH offers only that key through the agent socket.
- **`~/.netrc`:** rendered from the `gitlab_readonly_token` item on each apply, because proto's GitLab package plugins read it. The token has only the `read_api` scope, so the copy on disk can read the package registry and API but cannot write anything.
- **GPG:** `run_once_after_import-gpg-keys` imports each key in `gpg_keys` from a 1Password document titled `GPG secret key <fingerprint>` and marks it as ultimately trusted. It skips keys already in the keyring.

Templates call `op`, so `chezmoi apply`, `diff`, and `status` ask for Touch ID when 1Password is locked.

## Toolchains

- proto pins toolchains in [`dot_proto/dot_prototools.tmpl`](dot_proto/dot_prototools.tmpl). Template directives sit inside TOML comments so Renovate can still parse it.
- `jq` comes from proto on every OS, with a community plugin.
- git-lfs installs on every host, because the global gitconfig requires the LFS filter.
- On work machines, `glab` is pinned in the global proto config so it works in any directory. `run_onchange_after_install-proto-plugin-tools` installs it along with `jq`.

## Linux differences

- `run_onchange_before_pacman` installs the official packages in [`packages.toml`](.chezmoidata/packages.toml) with `pacman` and the AUR packages with `paru`. `run_onchange_after_configure-linux` sets zsh as the login shell, enables the Docker and Tailscale services, and lets the user run `tailscale` without `sudo`. Run `tailscale up` once to sign in.
- No Homebrew. The Brewfile, `trust.json`, and `.zprofile` are ignored on Linux.
- `/etc/zsh/zshenv` replaces `/etc/zshenv` because Arch's zsh reads the former.
- The font script installs JetBrainsMono Nerd Font into `~/.local/share/fonts` and refreshes the font cache.
- Arch installs Zed as `zeditor`, so chezmoi links it to `~/.local/bin/zed`.
- Tinycast and Rectangle are skipped because KDE covers launching and tiling. Ardia has no Linux build, and Chrome is skipped because CachyOS ships Firefox.
- The Antigravity CLI (`agy`) comes from Google's install script, their recommended Linux method, instead of a package.
