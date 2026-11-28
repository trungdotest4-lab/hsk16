#!/bin/bash
# Kiểm lõi bản macOS bằng bộ ca app/test-vectors.json. Dùng: tools/cad-assistant/mac/test.sh
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
swiftc -swift-version 5 -parse-as-library -O -o build/tests Sources/Core.swift Tests/Tests.swift
build/tests "$(cd .. && pwd)"
