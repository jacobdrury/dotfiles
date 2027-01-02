# Chezmoi data conventions

- This checkout is public. Check `chezmoi source-path <path>` and, on work machines, `~/.local/bin/cw source-path <path>` before editing. Use the owning profile to review the diff, merge local changes into the source, then apply and verify the affected paths.
- Keep company data, work host settings, project preferences and private agent instructions in `~/.local/share/chezmoi-work`. Public templates can read those inputs. Never commit the rendered output or private checkout URL here.
- Put values shared by every machine in `.chezmoidata/shared.toml`.
- Put personal machine values in `.chezmoidata/host-<label>.toml`, nested under `[hosts."<hostname>"]`.
- Keep secrets out of chezmoi data. Public identifiers, such as a GPG key ID, are safe to store there.
- In templates, select the current machine once with `{{ $host := index .hosts .chezmoi.hostname }}` and read machine-specific values from `$host`. Do not add hostname conditionals or role aliases.
- When adding a host, define every host value required by existing templates so chezmoi's `missingkey=error` validation remains useful.
- Use a `.chezmoidata/*.json` file, nested the same way, when an app's settings are already JSON. Do not embed JSON as strings in TOML.
- Mark generic work tools in `.chezmoiignore` under `if not $host.is_work`. Use `$host.is_work` inside templates only for work-only lines in a shared file.
- Put snippets used by more than one template in `.chezmoitemplates/`. Modify templates must call them with `includeTemplate`, because `template` is not available there.

# App-owned files and settings

- When an app also writes a JSON settings file, use a modify template that calls `merge-json` with only the keys chezmoi should enforce. Do not manage the whole file, or every app update and window move shows as drift.
- For macOS preferences, add entries to `[macos]` in `shared.toml` or the host's tables. Do not add a new script per setting. Only add values that differ from the macOS default.
- Read secrets with `onepasswordRead` or `op` at apply time. Never commit a secret, even to a private file.
- Start a `run_` script that applies to only some machines with an OS or host guard, so it renders empty elsewhere. Embed a hash or the applied data in `run_onchange_` scripts so they re-run only when that changes.

# Dependency management (Renovate)

Prefer pins Renovate can bump. When adding or changing a dependency, choose a Renovate-readable form when a clean datasource exists. Keep `renovate.json` in sync if a new pattern needs a manager or package rule. Do not install repo-root files such as `renovate.json` into `$HOME`; they belong in `.chezmoiignore`.

## Prefer these patterns

- **Toolchain versions:** pin in `dot_proto/dot_prototools.tmpl` (`tool = "x.y.z"`). Keep template directives inside TOML comments so Renovate can parse the file. Renovate's `proto` manager covers this file.
- **Git checkouts** (plugins, TPM, similar): use a `.chezmoiexternal.toml` `git-repo` entry with a full 40-char `revision` SHA. Put the Renovate annotation on the line immediately above the `[...]` section, matching existing externals:

  ```toml
  # renovate: datasource=git-refs depName=owner/repo packageName=https://github.com/owner/repo versioning=git
  ["plugins/repo"]
      type = "git-repo"
      url = "https://github.com/owner/repo.git"
      revision = "<full-sha>"
  ```

  Source the installed files from shell config; do not clone tip at runtime.
- **Release artifacts in `run_onchange_*.tmpl`:** pin a version variable used by the download URL, with a Renovate comment on the line immediately above:

  ```bash
  # renovate: datasource=github-releases depName=owner/repo
  version="v1.2.3"
  ```

## Do not fake Renovate coverage

- **Arch package lists** in `.chezmoidata/packages.toml` stay unversioned for the same reason as the Brewfile.
- **Homebrew Brewfile** entries stay unversioned. Homebrew is rolling and has no lockfile Renovate can update; leave `brew` / `cask` lines as package names only.
- Do not add a version string only as a reinstall/cache-buster if the install command ignores it (for example marketplace plugins that always install latest). Either pin a real artifact Renovate can track, or leave it untracked and document why.
- Prefer not to tip-track with `git clone` / `git pull` in shell startup when a pinned chezmoi external works.
