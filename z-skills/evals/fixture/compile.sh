#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
rm -rf target/classes
mkdir -p target/classes
find src/main/java -name '*.java' -print0 | xargs -0 javac --release 21 -d target/classes
echo "COMPILE_OK"
