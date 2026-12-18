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

# Two separate shells with no inherited agent must end up on the same one, and
# an agent that is already set (desktop keyring, forwarding) must be kept.
check_ssh_agent_shared() {
  local name="zsh shells share one ssh-agent"
  local snippet="$REPO_ROOT/home/dot_config/zsh/ssh-agent.zsh"

  if ! command -v zsh >/dev/null 2>&1; then
    fail "$name" "zsh not installed"
    return
  fi

  local tmp_home first second inherited
  tmp_home=$(mktemp -d)
  mkdir -m 700 "$tmp_home/.ssh"
  # A leftover socket file, as after a reboot, must not get in the way.
  touch "$tmp_home/.ssh/agent.sock"

  # shellcheck disable=SC2016 # expanded by the inner zsh
  local report='source "$1" && ssh-add -l >/dev/null 2>&1; echo "$? ${SSH_AGENT_PID:-none}"'
  first=$(env -u SSH_AUTH_SOCK -u SSH_AGENT_PID HOME="$tmp_home" zsh -fc "$report" zsh "$snippet" 2>&1) || true
  second=$(env -u SSH_AUTH_SOCK -u SSH_AGENT_PID HOME="$tmp_home" zsh -fc "$report" zsh "$snippet" 2>&1) || true
  # shellcheck disable=SC2016
  inherited=$(env SSH_AUTH_SOCK=/existing HOME="$tmp_home" zsh -fc 'source "$1"; echo "$SSH_AUTH_SOCK"' zsh "$snippet" 2>&1) || true

  # ssh-add exits 1 when it reaches an agent that holds no keys.
  if [[ "$first" =~ ^1\ ([0-9]+)$ ]]; then
    kill "${BASH_REMATCH[1]}"
    if [ "$second" = "1 none" ] && [ "$inherited" = "/existing" ]; then
      pass "$name"
    else
      fail "$name" "second shell: $second" "inherited socket: $inherited"
    fi
  else
    fail "$name" "first shell: $first"
  fi
  rm -rf "$tmp_home"
}

check_ssh_config() {
  local name="ssh config adds keys to the agent"
  local config="$REPO_ROOT/home/private_dot_ssh/private_config"
  local effective

  if ! effective=$(ssh -G -F "$config" github.com 2>&1); then
    fail "$name" "$effective"
  elif grep -qx 'addkeystoagent true' <<<"$effective"; then
    pass "$name"
  else
    fail "$name" "AddKeysToAgent is not enabled"
  fi
}

main() {
  check_shellcheck
  check_templates_render
  check_ssh_agent_shared
  check_ssh_config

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
