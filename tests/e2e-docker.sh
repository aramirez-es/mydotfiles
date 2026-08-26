#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE_TAG="mydotfiles-e2e-docker-image"
CONTAINER_NAME="mydotfiles-e2e-docker"

cleanup() {
  docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
  docker rmi "$IMAGE_TAG" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker build -t "$IMAGE_TAG" -f - "$REPO_ROOT" <<'DOCKERFILE'
FROM ubuntu:24.04
RUN apt-get update -qq \
    && apt-get install -y -qq systemd systemd-sysv curl git ca-certificates sudo >/dev/null \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*
# The nested dockerd this test installs would otherwise try overlay2, whose
# upper/lower dirs would sit on this container's own overlayfs root (since
# the host's Docker also uses the overlayfs driver) -- the kernel refuses
# that overlay-on-overlay mount. vfs has no such restriction. This is purely
# a nested-test artifact: a real Ubuntu machine's root filesystem isn't
# overlayfs, so the real installer never needs this and doesn't set it.
RUN mkdir -p /etc/docker && echo '{"storage-driver":"vfs"}' > /etc/docker/daemon.json
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
DOCKERFILE

docker run -d --name "$CONTAINER_NAME" \
  --privileged \
  -v "$REPO_ROOT:/mydotfiles:ro" \
  "$IMAGE_TAG" >/dev/null

echo "Waiting for systemd to come up in the container..."
ready=0
for _ in $(seq 1 30); do
  set +e
  docker exec "$CONTAINER_NAME" systemctl is-system-running --wait >/dev/null 2>&1
  rc=$?
  set -e
  # 0 = "running", 1 = "degraded" -- degraded is fine (e.g.
  # network-online.target doesn't come up cleanly in a container) as long
  # as systemd itself answered. Anything else means the bus isn't up yet.
  if [ "$rc" -eq 0 ] || [ "$rc" -eq 1 ]; then
    ready=1
    break
  fi
  sleep 1
done
if [ "$ready" -ne 1 ]; then
  echo "systemd never came up in the container." >&2
  exit 1
fi

docker exec "$CONTAINER_NAME" bash -c '
  set -eu
  for attempt in 1 2 3; do
    if curl -fsSL get.chezmoi.io | sh -s -- -b /usr/local/bin >/dev/null; then
      break
    fi
    [ "$attempt" -eq 3 ] && exit 1
    echo "chezmoi install failed (attempt $attempt/3), retrying..." >&2
    sleep 2
  done
  mkdir -p /root/.config/chezmoi
  cat > /root/.config/chezmoi/chezmoi.toml <<TOML
[data]
    email = "test@example.com"
    signingkey = "TESTKEY"
TOML
  chezmoi apply --source /mydotfiles --destination /root -v
'

echo "e2e-docker: bootstrap succeeded (including a real docker install + hello-world smoke test)."
