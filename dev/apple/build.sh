#!/usr/bin/env bash
# Run on a real Mac with Xcode selected, in the project's working directory.
set -euo pipefail
[[ $(uname -s) == Darwin ]] || { echo 'Apple SDK build must run on macOS (local Mac or macOS runner).' >&2; exit 1; }
[[ $# == 4 ]] || { echo 'Usage: build.sh project.xcodeproj|workspace.xcworkspace SCHEME ios|macos|watchos|tvos OUTPUT_DIR' >&2; exit 2; }
project=$1; scheme=$2; output=$4
case "$project" in *.xcodeproj) kind=-project;; *.xcworkspace) kind=-workspace;; *) exit 2;; esac
case "$3" in
 ios) destination='generic/platform=iOS Simulator';;
 macos) destination='generic/platform=macOS';;
 watchos) destination='generic/platform=watchOS Simulator';;
 tvos) destination='generic/platform=tvOS Simulator';;
 *) exit 2;;
esac
xcodebuild "$kind" "$project" -scheme "$scheme" -configuration Debug -destination "$destination" -derivedDataPath "$output" CODE_SIGNING_ALLOWED=NO build
