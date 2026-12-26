#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
swiftc -import-objc-header Sources/Bridge.h Sources/{Monitor,History}.swift Tests/main.swift -o build/check
build/check
