#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
GS_DIR="${VSCODE_GLOBAL_STORAGE:-$HOME/.config/Code/User/globalStorage}"
ACC_DIR="$GS_DIR/accounts"
REF_DIR="$ACC_DIR/ref"
ACTIVE_FILE="$ACC_DIR/.active"
RESERVED_NAMES=(list ls current use add remove rm update-ref help -h --help ref)

die() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

is_code_running() {
  pgrep -u "$USER" -f '^/usr/share/code/code([[:space:]]|$)' >/dev/null 2>&1
}

validate_name() {
  local name="$1"
  [[ -n "$name" ]] || die "Account name cannot be empty."
  [[ "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] || die "Invalid account name '$name'."
  local r
  for r in "${RESERVED_NAMES[@]}"; do
    [[ "$name" != "$r" ]] || die "'$name' is a reserved name."
  done
}

usage() {
  cat <<'EOF'
Usage:
  ./setup.sh [options] [account1 account2 ...]

Defaults to creating: acc1 (active). Pass extra names if you want more initial accounts.

Options:
  --force       Re-initialize accounts directory even if already set up
  --no-path     Do not modify ~/.bashrc or ~/.profile for PATH
  -h, --help    Show this help
EOF
}

ensure_path_entry() {
  local file="$1"
  local line="export PATH=\"$SCRIPT_DIR:\$PATH\""
  [[ -f "$file" ]] || return 0
  if grep -Fq "$SCRIPT_DIR" "$file"; then
    return 0
  fi
  printf '\n# Added by vscode-account-switcher\n%s\n' "$line" >> "$file"
  printf 'Added %s to PATH in %s\n' "$SCRIPT_DIR" "$file"
}

main() {
  local force=0
  local add_path=1
  local accounts=()

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --force) force=1 ;;
      --no-path) add_path=0 ;;
      -h|--help) usage; exit 0 ;;
      -*) die "Unknown option: $1" ;;
      *) accounts+=("$1") ;;
    esac
    shift
  done

  if [[ ${#accounts[@]} -eq 0 ]]; then
    accounts=(acc1)
  fi

  local name seen=""
  for name in "${accounts[@]}"; do
    validate_name "$name"
    case " $seen " in
      *" $name "*) die "Duplicate account name '$name'." ;;
    esac
    seen="$seen $name"
  done

  ! is_code_running || die "VS Code is running. Close VS Code before running setup."
  [[ -f "$GS_DIR/state.vscdb" ]] || die "Missing $GS_DIR/state.vscdb."

  if [[ -e "$ACTIVE_FILE" || -d "$REF_DIR" ]] && [[ "$force" != "1" ]]; then
    die "Accounts already initialized in $ACC_DIR. Use 'code-acc add <name>' to add more, or pass --force to re-initialize."
  fi

  if [[ "$force" == "1" ]]; then
    rm -rf "$ACC_DIR"
  fi

  mkdir -p "$REF_DIR"
  cp -a "$GS_DIR/state.vscdb" "$REF_DIR/state.vscdb"
  if [[ -f "$GS_DIR/state.vscdb.backup" ]]; then
    cp -a "$GS_DIR/state.vscdb.backup" "$REF_DIR/state.vscdb.backup"
  fi

  local first="${accounts[0]}"
  printf '%s\n' "$first" > "$ACTIVE_FILE"

  local i
  for (( i = 1; i < ${#accounts[@]}; i++ )); do
    name="${accounts[$i]}"
    mkdir -p "$ACC_DIR/$name"
    cp -a "$REF_DIR/state.vscdb" "$ACC_DIR/$name/state.vscdb"
    if [[ -f "$REF_DIR/state.vscdb.backup" ]]; then
      cp -a "$REF_DIR/state.vscdb.backup" "$ACC_DIR/$name/state.vscdb.backup"
    fi
  done

  chmod +x "$SCRIPT_DIR/code-acc"

  if [[ "$add_path" == "1" ]]; then
    ensure_path_entry "$HOME/.bashrc"
    ensure_path_entry "$HOME/.profile"
  fi

  printf 'Initialized %d accounts (%s) in %s\n' "${#accounts[@]}" "${accounts[*]}" "$ACC_DIR"
  printf 'Active account: %s\n' "$first"
}

main "$@"
