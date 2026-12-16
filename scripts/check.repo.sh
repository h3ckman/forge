# SPDX-License-Identifier: MPL-2.0
# shellcheck shell=bash
# forge's layer for scripts/check.sh (tools/claude/check.repo.example.sh shows the rest): the
# tests of the tools that changed, where they run in seconds. The pitch kit's tests need uv to
# download their dependencies, so they stay with uv run --with pytest pytest tools/pitch.
repo_checks() {
  if changed '^tools/claude/'; then
    run tests "tools/claude/test.sh" ./tools/claude/test.sh
  fi
  if changed '^tools/release/'; then
    run tests "tools/release" python3 -m unittest discover -s tools/release -p 'test_*.py'
  fi
  if changed '^tools/docs/|^docs/layout\.toml$'; then
    run tests "tools/docs" python3 -m unittest discover -s tools/docs/tests
  fi
  if changed '^spec/|^tools/spec/'; then
    if python3 -c 'import jsonschema' 2>/dev/null; then
      run tests "tools/spec/check.py" python3 tools/spec/check.py
    else
      note tests "tools/spec/check.py needs jsonschema (pip install jsonschema); CI runs it"
    fi
  fi
}
