# mydotfiles

Personal dotfiles repo, transitioning from a long-time macOS setup to Ubuntu for testing purposes. Both platforms are supported.

## Layout

- `.chezmoiroot` / `home/` — [chezmoi](https://www.chezmoi.io) source
  root. Everything chezmoi manages lives under `home/`; `.chezmoiroot`
  scopes chezmoi to that subdirectory so it doesn't try to manage
  repo-level files (this README, `docs/`, `Aptfile`, etc.) as dotfiles.
  `chezmoi init --apply aramirez-es/mydotfiles` bootstraps a fresh
  machine: dotfiles placed, CLI packages installed, mise installed. Day-to-day
  edits happen in a regular clone of this repo (not chezmoi's own source
  directory) and get applied locally with `chezmoi apply --source
  <path-to-this-clone>` — see README's "Making changes" section.
  - `home/dot_zshrc`, `home/private_dot_gitconfig.tmpl`,
    `home/dot_gitignore_global`, `home/dot_vimrc` — the actual dotfiles.
    `private_dot_gitconfig.tmpl` templates `user.email`/`user.signingkey`
    per-machine (prompted once via `home/.chezmoi.toml.tmpl`, cached
    after) since those differ across machines/keys.
  - `home/private_dot_ssh/private_config`, `home/dot_config/zsh/ssh-agent.zsh`
    — cache ssh key passphrases in an agent. The zsh part is Linux-only and
    does nothing if the session already has an agent. Host entries go in the
    unmanaged `~/.ssh/config.local`, never in this repo.
  - `home/run_onchange_install-packages.sh.tmpl` — installs from
    `Aptfile`/`Brewfile` (see below), reruns only when either file
    changes.
  - `home/run_once_install-docker.sh.tmpl`, `-kubectl.sh.tmpl`,
    `-starship.sh.tmpl`, `-gh.sh.tmpl` — dedicated Linux-only installers
    for tools whose real apt packages need extra repo setup, or whose
    apt version lags upstream too much, so they can't be a plain line in
    `Aptfile`. None of these are gated by `Aptfile` — there's no
    "optional"/commented-out package concept in this repo; each always
    runs on Linux, and is a no-op if the tool is already on `PATH`.
    No-op on macOS, where all four install from `Brewfile` like
    everything else.
  - `home/dot_config/mise/config.toml`,
    `home/run_onchange_after_install-mise.sh.tmpl` — installs
    [mise](https://mise.jdx.dev) and syncs global tool versions. Starts
    empty; add `[tools]` entries as runtimes are actually needed.
  - `home/code/.chezmoikeep` — placeholder so chezmoi creates an empty
    `~/code` directory on every machine (chezmoi's recognized marker for
    an otherwise-empty directory; git needs the same trick separately to
    track it). `gclone`, in `home/dot_config/zsh/functions.zsh`, clones
    repos into it.
- `Aptfile` / `Brewfile` — CLI/terminal dependency lists, one package per
  line resp. `brew` DSL. Deliberately scoped to terminal tooling and
  language-agnostic general dev tools (git, jq, kubectl ecosystem, etc.) —
  no language toolchains (node, go, gradle, maven, ...) and no GUI apps.
  **Keep these two files in sync** — same tool set, just different syntax.
  Read directly by `home/run_onchange_install-packages.sh.tmpl`.
- `zsh/themes/`, `spectacle/` — other tool configs, mostly
  untouched/legacy, not managed by chezmoi. `zsh/.zshrc` itself moved to
  `home/dot_zshrc`, since rewritten to plain zsh + Starship + zoxide (no
  framework) to match the Ubuntu-first, low-latency terminal setup —
  Ghostty + zsh + Starship.
- `tests/run.sh`, `tests/e2e-docker.sh` — test harness. `run.sh` is fast
  (local checks: shellcheck on rendered scripts, template rendering).
  `e2e-docker.sh` is slower, opt-in, and validates a
  full bootstrap in a throwaway Ubuntu container with `.chezmoiroot`
  resolution.

## Conventions

- Prefer plain, explicitly-sourced config over heavier frameworks (e.g. no
  Oh My Zsh going forward) — startup speed is a priority.
- New terminal tooling choices so far: Ghostty (terminal), zsh (no
  framework), Starship (prompt), zoxide aliased to `j` (replaces autojump).
