#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Offline tests for the weekly run's scripts (tools/claude/weekly): fixtures for HTTP, stand-ins
# for gh and cargo (tests/bin), a fixed clock. Nothing reaches the network. Exits non-zero on
# any failure. tools/claude/test.sh runs it too.
# Usage: tools/claude/weekly/test.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
python3 -m unittest discover -s "$here/tests" -t "$here/tests" -p 'test_*.py' "$@"
