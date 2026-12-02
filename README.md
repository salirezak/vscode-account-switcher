# vscode-account-switcher

Lightweight Linux CLI switcher for managing multiple isolated VS Code extension accounts (such as Google Colab or Google Drive extensions) by swapping `state.vscdb` in place.

Instead of maintaining separate `--user-data-dir` folders, VS Code continues to run normally (`code`, desktop shortcuts, file associations) while sharing your extensions, `settings.json`, `keybindings.json`, `snippets`, `History`, `workspaceStorage`, and caches. Only the `globalStorage` state database (`state.vscdb`) is swapped between accounts.

## Requirements

- Linux with `bash` and `procps` (`pgrep` / `pkill`)
- Visual Studio Code (`code` in `PATH`, process binary `/usr/share/code/code`)

## Setup

1. Before running setup, sign out of any account you do **not** want baked into the clean reference template (`ref/state.vscdb`), while keeping shared non-Google logins (e.g., GitHub) signed in if you want new accounts to inherit them.
2. **Close VS Code completely.**
3. Clone this repository and run `setup.sh`:

```bash
git clone https://github.com/salirezak/vscode-account-switcher.git
cd vscode-account-switcher
./setup.sh
```

By default, `./setup.sh` initializes a single active account (`acc1`) and adds this directory to `PATH` in `~/.bashrc` and `~/.profile`.

You can also specify initial account names directly:

```bash
./setup.sh acc1 acc2 acc3 acc4
```

### `setup.sh` Options

- `--force`: Re-initialize the `accounts` directory even if already set up
- `--no-path`: Do not modify `~/.bashrc` or `~/.profile`
- `-h`, `--help`: Show usage information

If you modified `~/.bashrc`, open a new terminal or run `source ~/.bashrc`.

## Usage

```bash
# List all accounts and show the active one
code-acc
code-acc list

# Print only the active account name
code-acc current

# Switch to another account (VS Code must be closed)
code-acc acc2
code-acc use acc2

# Switch and launch VS Code
code-acc acc2 --open        # or -o

# Gracefully close running VS Code, switch, and reopen it
code-acc acc2 --restart     # or -r

# Create a new account from the reference template
code-acc add acc5

# Delete an inactive account
code-acc remove acc5        # or rm

# Update the reference template from the currently active state.vscdb
code-acc update-ref
```

## How It Works

All account data is stored under `~/.config/Code/User/globalStorage/accounts/` (overrideable via `VSCODE_GLOBAL_STORAGE`):

- `ref/` — Reference copy of `state.vscdb` (and `state.vscdb.backup` if present) used when creating new accounts with `code-acc add`.
- `.active` — Plain-text file containing the currently active account name.
- `<name>/` — Stored `state.vscdb*` files for each inactive account.

When switching from `acc1` to `acc2`:

1. `code-acc` verifies that VS Code is not running (or gracefully stops it with `SIGTERM` when `--restart` is passed).
2. `state.vscdb`, `state.vscdb.backup`, `state.vscdb-wal`, and `state.vscdb-shm` are moved from `globalStorage/` into `accounts/acc1/`.
3. `accounts/acc2/state.vscdb*` files are moved into `globalStorage/`.
4. `.active` is updated to `acc2`.

`code-acc` only moves and copies files on disk; it never reads or modifies the SQLite contents of `state.vscdb`.

## Notes & Limitations

- **Single active account at a time:** This workflow assumes you do not run two VS Code accounts simultaneously.
- **Per-account `state.vscdb`:** Any extension state or new non-Google login added *after* an account is created is stored in that account's `state.vscdb` only. Run `code-acc update-ref` if you want future accounts created with `code-acc add` to start from your current active state.
- **External webview cookies:** Extensions that store authentication outside `state.vscdb` (for example in Chromium `Cookies`) will still share those cookies across accounts.

## License

This project is licensed under the [GNU General Public License v3.0](LICENSE).

---

*Built with AI assistance.*
