#!/usr/bin/env bash
# Test addonu proti simulovanemu WoW API (potrebuje lua5.1)
set -euo pipefail
cd "$(dirname "$0")"
lua5.1 test_addon.lua ../addon/DuoPlan wowmock.lua | grep -E '^(ok|FAIL)'
