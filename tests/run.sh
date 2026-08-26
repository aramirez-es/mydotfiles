#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

FAILURES=0

pass() {
  printf 'PASS  %s\n' "$1"
}

fail() {
  local name="$1"
  shift
  printf 'FAIL  %s\n' "$name"
  for line in "$@"; do
    printf '      %s\n' "$line"
  done
  FAILURES=$((FAILURES + 1))
}

check_shellcheck() {
  local name="shellcheck on rendered install scripts"

  if ! command -v shellcheck >/dev/null 2>&1; then
    fail "$name" "shellcheck not installed (run: sudo apt-get install -y shellcheck)"
    return
  fi
  if ! command -v chezmoi >/dev/null 2>&1; then
    fail "$name" "chezmoi not installed"
    return
  fi

  local failed_files=()
  local tmpl_file

  while IFS= read -r -d '' tmpl_file; do
    if ! chezmoi execute-template --source "$REPO_ROOT/home" -f "$tmpl_file" | shellcheck -x -; then
      failed_files+=("$(basename "$tmpl_file")")
    fi
  done < <(find "$REPO_ROOT/home" -maxdepth 1 -name 'run_*.sh.tmpl' -print0)

  if [ "${#failed_files[@]}" -eq 0 ]; then
    pass "$name"
  else
    fail "$name" "shellcheck findings in: ${failed_files[*]}"
  fi
}

check_templates_render() {
  local name="chezmoi templates render"

  if ! command -v chezmoi >/dev/null 2>&1; then
    fail "$name" "chezmoi not installed"
    return
  fi

  local failed_files=()
  local tmpl_file
  local log_file
  log_file=$(mktemp)

  while IFS= read -r -d '' tmpl_file; do
    if ! chezmoi execute-template --init --source "$REPO_ROOT/home" \
        --override-data '{"email":"test@example.com","signingkey":"TESTKEY"}' \
        -f "$tmpl_file" >"$log_file" 2>&1; then
      failed_files+=("$(basename "$tmpl_file"): $(cat "$log_file")")
    fi
  done < <(find "$REPO_ROOT/home" -name '*.tmpl' -print0)

  rm -f "$log_file"

  if [ "${#failed_files[@]}" -eq 0 ]; then
    pass "$name"
  else
    fail "$name" "${failed_files[@]}"
  fi
}

main() {
  check_shellcheck
  check_templates_render

  echo
  if [ "$FAILURES" -eq 0 ]; then
    echo "All checks passed."
    exit 0
  else
    echo "$FAILURES check(s) failed."
    exit 1
  fi
}

main "$@"
