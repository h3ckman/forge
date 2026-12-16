# Plan: `track.py` as a `gh` extension, `gh track` ([h3ckman/forge#184](https://github.com/h3ckman/forge/issues/184))

**Status:** proposed, not started · **Updated:** 2026-12-16

**Goal:** tracking commands run as `gh track open|start|note|close`, so they match the sandbox's `gh *` exclusion and run without a prompt. Today `python3 tools/github/track.py` needs its own exclusions, because `gh` can't read its config inside the sandbox.

**Who runs it:** the parent session, as with tracking today. `agent-guard.sh` denies `gh` to the engineer and verifier agents, and so `gh track` too.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Package `tools/github/track.py` as a `gh` extension: a `gh-track` entry script that runs `track.py` with its arguments (`gh track open`, `start`, `note`, `close`) | forge#184 | not started |
| 2 | `tools/claude/install.sh` copies `gh-track`, `track.py` and `ghlib.py` into `~/.local/share/gh/extensions/gh-track/`, a folder the sandbox can't write; `--check` reports it when it differs | forge#184 | not started |
| 3 | The `track-work` skill and the session rules say `gh track …` instead of `python3 … track.py …`; `tools/claude/test.sh` gets a case for the wrapper | forge#184 | not started |
| 4 | Alex removes the `python3 track.py` exclusions from the sandbox settings | forge#184 | not started |

## How we'll know it's done
- `gh track note h3ckman/forge#<n> "…"` runs in a sandboxed session with no prompt.
- `./tools/claude/install.sh --check` names `gh-track` when its copy differs from `tools/github/`.
- `./tools/claude/test.sh` passes, with the wrapper's case.
- No rule, skill or guide still says `python3 … track.py`.
