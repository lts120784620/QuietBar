#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/cache
xcrun swiftc -swift-version 5 -module-cache-path "$PWD/.build/cache" \
    Sources/{Engine,Monitor,Strings,Login}.swift Tests/Tests.swift -o .build/tests
.build/tests
