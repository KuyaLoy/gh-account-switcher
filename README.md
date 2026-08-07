# GitHub Account Switcher

Switch between a personal and a work GitHub account on Windows without
re-typing config or fighting the credential manager.

One file: `switch.bat`. Double-click it.

It checks GitHub CLI, installs it if missing, verifies the account is really
signed in, then switches your **global** git identity — so every repo on the
machine uses that account from then on.

## The menu

| Key | Does |
|---|---|
| `1`, `2`, `3`… | Switch to that account |
| `A` | Add an account |
| `D` | Delete an account |
| `G` | GitHub CLI — check, install, sign in |
| `S` | Status, and saves `diagnostic.txt` next to the .bat |
| `L` | Log in, or clear the saved Windows credential |
| `Q` | Quit |

## What a switch actually does

**Step 1 — verify, before anything is changed:**

1. `gh auth switch --user <account>` — activates that account's saved token
2. If there's no saved login, it offers to sign you in right there
3. `gh api user` — asks github.com who the live token actually belongs to
4. Compares that answer to the username on the account

If any step fails — not signed in, wrong user, offline, gh not installed — it
stops and asks whether to change git config anyway. Nothing is touched until
you say yes.

**Step 2 — apply:**

| Setting | Command |
|---|---|
| Commit name | `git config --global user.name` |
| Commit email | `git config --global user.email` |
| Which login HTTPS uses | `git config --global credential.https://github.com.username` |
| SSH key | `git config --global core.sshCommand` (only if the account has a key path) |

## Installing GitHub CLI

Press `G`. It re-launches itself as administrator (UAC prompt), tries
`winget install --id GitHub.cli`, and falls back to downloading the official
MSI from the cli/cli releases page if winget isn't available.

It finds `gh.exe` by full path, not just PATH — so a fresh install is detected
immediately, without closing the window.

## First run

It reads whatever git is already configured — your AIIMS account — and offers
to save it as account 1. Then press `A` to add your personal one, and `G` if
`gh` isn't installed yet.

## If a push still uses the wrong account

Windows caches the GitHub login separately from gh. Press `L` → `2`. That
clears it, and your next push asks you to sign in.

## Where accounts are stored

`accounts.ini`, next to the .bat, one line per account:

```
label|github_user|commit_name|commit_email|ssh_key_or_dash
```

Editable by hand. Don't use `|` or `!` inside any value.

## Requirements

- Git for Windows — required
- GitHub CLI — press `G` to install. Without it, switching still works, but
  the account can't be verified before switching.

## push.bat

Publishes this folder to `github.com/KuyaLoy/gh-account-switcher`.

It refuses to push blind: it reads the account currently selected by
`switch.bat` first, and warns if it isn't the account that owns the repo. Then
it syncs with whatever is already on GitHub (rebase) before pushing, so it
works for the first push and for every update after.

## Other files

`install-gh.bat` and `check.bat` are redundant — everything they did is inside
`switch.bat` under `G` and `S`. Safe to delete.
