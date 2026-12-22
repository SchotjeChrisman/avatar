#!/bin/sh
# Runs a command in the development container, on the project folder.
# Build the container once with: podman build -t avatar-dev dev
set -eu
cd "$(dirname "$0")/.."
exec podman run --rm --init -v "$PWD":/work avatar-dev "$@"
