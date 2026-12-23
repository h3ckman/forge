# Release notes and releases

_D-57. Applies to forge, forge-ios, forge-android, SlicerKit and sampo-3d; OrcaCore keeps its commit-based developer notes. Claude follows this automatically (the `track-work` skill and each repo's agent file)._

## In every pull request
The description's **Release note** block (from the PR template) holds one line per change, for the people who use it:

````
```release-note
Fixed: The G-code legend shows every line type on a phone.
```
````

| Category | When | Example |
|---|---|---|
| **New** | Something people can do now that they couldn't | `New: Slice OBJ and 3MF files, not just STL.` |
| **Improved** | Something they could do works better or faster | `Improved: The plate turns smoothly at 120 Hz on ProMotion iPhones.` |
| **Fixed** | A bug is gone | `Fixed: Help pages no longer open blank.` |
| **Under the hood** | Dependencies, build, CI, refactors, docs: worth listing for developers, left out of App Store text | `Under the hood: SlicerKit 0.1.1.` |

Or the single word `none`, for changes nobody outside would notice (a typo in a plan, a docs rule).

**Writing the line:** say what the person gets, not what the code does ("Slicing no longer stops at 99%", not "Fix race in progress callback"). Use one sentence in plain words, with no issue numbers (the tools add the PR link). For a library, the people are developers: name the API (`` New: `SlicingEngine.settingsSchema` lists every setting with its limits. ``).

**The check:** `release-note / check` (forge's reusable `.github/workflows/release-note.yml`, called by the `release-note` job in each repo's `ci.yml`, or in its `pr-release-note.yml` until the repo takes D-70's four files) is required on `main`. It fails until the block is filled in, re-runs when the description is edited, and labels the PR `note:new`, `note:improved`, `note:fixed`, `note:under-the-hood` or `note:none`. Bot PRs pass. Workflows that open PRs with the built-in token (which starts no workflows) write the block and post the check's status themselves.

## Making a release
`tools/release/notes.py assemble <repo> <from> [<to>]` collects the notes of every PR merged between two refs and renders them:

| `--format` | For |
|---|---|
| `github` (default) | The GitHub release body: grouped by category, each line with its PR link, then the compare link. `--intro "…"` opens it with a hand-written paragraph |
| `changelog` | A `CHANGELOG.md` entry, Keep a Changelog style (New → Added, Improved → Changed, Fixed, Under the hood). `--write-changelog CHANGELOG.md` adds it to the file; a hand-written `## Unreleased` section becomes the version's entry instead |
| `appstore` | App Store "What's New": plain text, New, Better, Fixed; no internals, no numbers; at most 4000 characters |
| `testflight` | TestFlight "What to Test": what to try, then the fixes to check |
| `json` | The entries, for other tools |

PRs from before D-57 fall back to their title, categorized by their labels, or by the type or labels of the issue they fix (a Feature is New, a Bug is Fixed). Runs need `gh` signed in (or `GH_TOKEN`).

| Repo | How a release is made |
|---|---|
| **SlicerKit** | Release PR: `notes.py assemble SlicerKit <last> main --version X.Y.Z --write-changelog CHANGELOG.md --format changelog`, merge; then the **Release** workflow with the version (and an optional intro) tags it and writes the body. The workflow builds and tests the engine binary and attaches it to the same release; there are no separate `engine-orca-*` releases |
| **sampo-3d** | `scripts/release-binaries.sh X.Y.Z`, merge the lock files; the **Release** workflow drafts the release with the notes; attach the zips and `SHA256SUMS`, publish |
| **forge-ios** | Bump `MARKETING_VERSION` in `Config/Base.xcconfig` (SemVer, from 0.1.0); the **Tester release** workflow archives and signs the app, uploads it to TestFlight, creates the pre-release `ios-v<version>` with the notes, `whats-new.txt` and `what-to-test.txt`, and sets the build's What to Test. The build number is the workflow's run number. Only Alex runs it; setup in forge-ios `docs/guides/testflight.md`. App Store submission stays by hand (Alex) |
| **forge** (the kit) | `kit-vX.Y.Z` releases of `tools/claude/`, `tools/docs/` and the issue forms and PR template in `tools/github/templates/`, which reach every kit repo but OrcaCore (D-66). Its notes are the version's entry in `tools/claude/CHANGELOG.md`, written by hand under `## Unreleased` in each kit PR and renamed to the version by a PR before the release; `notes.py` isn't used for it. The director starts the **Kit release** workflow with the version (a dry run first, the default); Alex approves the run in the `kit-release` environment, and it tags the version, moves `kit-v<major>`, publishes the release, and writes the kit into each public kit repo's live branches by PRs with the note `Under the hood: Kit X.Y.Z.` Steps: [`plans/done/kit-releases.md`](../plans/done/kit-releases.md), "Cutting a release"; how a repo uses it: [`claude-config.md`](claude-config.md), "Releases" |
| **forge-android** | No releases yet; the notes still go in every PR |

Library and asset releases are routine; anything that ships the app to the public needs Alex first ([`working-with-claude.md`](working-with-claude.md), *Ask Alex first*).

## Milestones and the Project
Milestones are versions ("Forge 0.1 beta", "SlicerKit 0.2.0"); the gate an item serves is the Project's **Gate** field and the product is **Product** (`github.md`). The **Releases** view groups the Project by milestone.

## Numbers over time
The `metrics` job of forge's **Weekly** workflow (`.github/workflows/weekly.yml`, `tools/metrics/collect.py`) runs every Monday, or by hand, and keeps stars, forks, watchers, open issues, traffic (views and clones; GitHub keeps 14 days), release downloads and the iOS app's App Store size as CSV on forge's `metrics` branch, with charts on [`metrics/README.md`](https://github.com/h3ckman/forge/blob/metrics/metrics/README.md) there. Traffic needs the `METRICS_TOKEN` secret, even for forge (a workflow's own token can't read it): a fine-grained token, read-only Administration permission on the h3ckman repos.
