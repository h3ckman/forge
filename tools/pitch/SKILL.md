---
name: pitch
description: Refresh Thingforge's pitch kit (the deck, Thingforge-deck.pptx, and the two-page executive summary, Thingforge-executive-summary.pdf, built from docs/pitch/) so it tells the plan as it stands. Use when asked to refresh, rebuild or update the pitch kit, the deck, the slides or the executive summary; at milestones (G2, the public TestFlight beta, the free App Store release, 1.0, the first Android or web app); when D-38, D-58 or the brand changes; and before a particular audience sees the kit.
---
Refresh the pitch kit in forge's `docs/pitch/` (plan: `docs/plans/pitch-kit.md`; tools: `tools/pitch/README.md`). Quick and dirty, about one session. The facts live in the kept-current docs; the kit says them shortly, as of a date.

In Claude's sandbox: `export UV_CACHE_DIR=$TMPDIR/uv`, and every `uv run` below needs the network hosts `pypi.org` and `files.pythonhosted.org`.

1. **Gather.** Read `as-of` from the front matter of `docs/pitch/deck.md` and list what changed since:
   - `git log --since=<as-of> --oneline -- docs/roadmap.md docs/decisions/ docs/overview.md docs/summary.md design/brand/ docs/log/`
   - `gh release list -R h3ckman/SlicerKit`, `-R h3ckman/ViewportKit`, `-R h3ckman/OrcaCore` (releases since `as-of`)
   - `gh api repos/h3ckman/forge-ios/milestones?state=closed` (milestones closed since `as-of`)

   Write the list in chat before changing anything. If nothing changed, say "nothing to refresh" and stop.
2. **Fix the source of truth first.** If `docs/summary.md` › Where it stands or `docs/overview.md` › Status lags behind what you found, update those (one fact, one place), then the pitch.
3. **Update the sources** (`docs/pitch/deck.md`, `docs/pitch/executive-summary.md`):
   - always the "Where it stands" slide and section, and the gate timeline (`{layout=timeline}`; a gate that's passed ends with ` ✓`);
   - other slides and sections only where a decision or doc their `<!-- draws on: … -->` names has changed;
   - bump `as-of` and `milestone` in both front matters.
   Say "Thingforge", never "Forge", for the product. Speaker notes go in a trailing `Notes:` paragraph.
4. **Refresh the images.** Point `docs/pitch/images.json` at the newest forge-ios snapshots (`App/Tests/Snapshots/`) or, once they exist, the store screenshots (`docs/store/screenshots/`), each with `file`, `from`, `what` and `licence`. Never stock photos, the mockup kit's images, or anything from Downloads.
5. **Build and check, always pulling:** `uv run tools/pitch/build.py --pull`. It fetches the images, writes `Thingforge-deck.pptx`, `Thingforge-executive-summary.pdf` and `NOTICE.md`, and runs `check.py`. Fix every failure (a "Forge" name, an unlisted image, a missing source, an overflow, a file over 10 MB) and read the warnings (an Open decision described as settled, a missing image drawn as a placeholder).
6. **Look.** `uv run tools/pitch/preview.py` renders the summary's pages and a rough picture of every slide to `$TMPDIR/pitch-preview/`. Open each PNG with the Read tool and fix what looks wrong (crowded boxes, red frames marking overflow, a stray placeholder, a stretched screenshot). The deck preview only approximates Keynote, so ask Alex to open `docs/pitch/Thingforge-deck.pptx` in Keynote once and say what he sees.
7. **Ship.**
   - Branch `docs/pitch-<milestone>` from `origin/main`.
   - An issue: `python3 tools/github/track.py open forge "Refresh the pitch kit for <milestone>" --type docs --area docs --size S --parent forge#<initiative> --what "…" --done "…"`, then `track.py start`.
   - Commit with `Refs h3ckman/forge#<n>` and no Claude attribution; a PR whose `release-note` block says `none`; a dated entry in this month's `docs/log/` and the kit's "last refreshed" line in `docs/pitch/README.md`.
   - Merge when checks pass, then `track.py close`.
   - **Never post, upload or send the files anywhere.** Alex decides who sees them.

Until Alex links this skill (`ln -s ../../tools/pitch .claude/skills/pitch` from the forge checkout; the sandbox can't write `.claude/skills/`), "refresh the pitch kit, following `tools/pitch/SKILL.md`" works the same.
