#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/rpm-helpers.sh
rpm() {
  [[ "$*" == "-q --whatprovides wget" ]]
}
command() {
  [[ "$*" == "-v node" || "$*" == "-v npm" ]]
}
vanta_package_present wget
vanta_package_present nodejs
vanta_package_present npm
if vanta_package_present missing-package; then exit 1; fi
rpm-ostree() { printf '%s\n' '{"deployments":[{"booted":true}]}'; }
[[ "$(vanta_pending_deployment)" == no ]]
rpm-ostree() { printf '%s\n' '{"deployments":[{"staged":true},{"booted":true}]}'; }
[[ "$(vanta_pending_deployment)" == yes ]]
