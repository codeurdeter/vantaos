#!/usr/bin/env bash
# Package names can be virtual RPM capabilities on Fedora.
vanta_package_present() {
  case "$1" in
    wget) command -v wget >/dev/null 2>&1 && return 0 ;;
    nodejs) command -v node >/dev/null 2>&1 && return 0 ;;
    npm) command -v npm >/dev/null 2>&1 && return 0 ;;
  esac
  rpm -q --whatprovides "$1" >/dev/null 2>&1
}
vanta_pending_deployment() {
  rpm-ostree status --json | python3 -c 'import json,sys; print("yes" if any(d.get("staged") for d in json.load(sys.stdin)["deployments"]) else "no")'
}
