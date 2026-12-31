#!/usr/bin/env bash
# Installs Ansible, then runs site.yml against this machine only.
set -euo pipefail

REPO="${LLM_DEPLOY_REPO:-suleymenb/llm-deploy}"
REF="${LLM_DEPLOY_REF:-main}"

die() { echo "ERROR: $*" >&2; exit 1; }

install_packages() {
  if command -v apt-get >/dev/null; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq curl ca-certificates tar gawk
    apt-get install -y -qq ansible-core || apt-get install -y -qq ansible
  elif command -v dnf >/dev/null; then
    # curl may already be provided by curl-minimal, which conflicts with curl
    command -v curl >/dev/null || dnf install -y -q curl
    dnf install -y -q tar gawk util-linux
    dnf install -y -q ansible-core || dnf install -y -q ansible
  elif command -v zypper >/dev/null; then
    zypper --non-interactive install curl tar gawk
    zypper --non-interactive install ansible-core || zypper --non-interactive install ansible
  elif command -v pacman >/dev/null; then
    pacman -Sy --noconfirm --needed curl tar gawk ansible-core
  else
    die "No supported package manager (apt, dnf, zypper, pacman)."
  fi
}

main() {
  [ "$(uname -s)" = Linux ] || die "This only runs on Linux."
  [ "$(id -u)" = 0 ] || die "Run this as root (use sudo)."
  [ -d /run/systemd/system ] || die "systemd is required."
  if ! command -v ansible-playbook >/dev/null || ! command -v curl >/dev/null || ! command -v awk >/dev/null; then
    install_packages
  fi

  local dir
  dir="$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" && pwd)"
  if [ ! -f "$dir/site.yml" ] || [ ! -f "$dir/models.yml" ]; then
    dir="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$dir'" EXIT
    curl -fsSL "https://codeload.github.com/$REPO/tar.gz/$REF" | tar -xz -C "$dir" --strip-components=1
  fi

  cd "$dir"
  export LC_ALL=C.UTF-8 ANSIBLE_LOCALHOST_WARNING=False ANSIBLE_INVENTORY_UNPARSED_WARNING=False
  # stdin is this script when piped from curl, so keep Ansible away from it
  ansible-playbook -i localhost, -c local site.yml "$@" </dev/null
}

main "$@"
