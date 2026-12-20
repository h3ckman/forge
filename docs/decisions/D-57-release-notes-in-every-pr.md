# D-57 · Release notes in every pull request; versions as milestones; numbers over time

**Status:** Decided (Alex, 2026-12-11) · **Updated:** 2026-12-12 · Plan: [release-notes](../plans/release-notes.md) · How-to: [releases](../guides/releases.md)

**Why:** the family now ships often: SlicerKit 0.1.0 and 0.1.1, engine binaries, sampo-3d 0.1.0, OrcaCore cores, and soon TestFlight builds every week or two (D-43). The notes were either GitHub's list of PR titles or hand-written after the fact. The app had no version (`1.0 (1)` hard-coded) and no releases. The Project showed status but not which gate or product an item serves. GitHub keeps traffic for only 14 days.

**Decision:**
- **The note is written in the pull request that makes the change** (as in Kubernetes' release-note blocks, towncrier and Changesets). Every PR template has a `release-note` block: one line per change for the people who use it, benefit first, prefixed with its category (**New**, **Improved**, **Fixed** or **Under the hood**), or `none`. forge's reusable workflow `release-note.yml` checks it; each repo calls it from its `ci.yml` (D-70; until a repo's kit 1.4 wave B PR, from `pr-release-note.yml`), and a `main` ruleset requires the check `release-note / check`. The check labels the PR `note:<category>`. Bot PRs pass. OrcaCore is exempt: it keeps its commit-based developer notes.
- **Releases are assembled from the notes** by `tools/release/notes.py`. It reads the PRs merged between two tags and writes the GitHub release body, a `CHANGELOG.md` entry (Keep a Changelog style; a hand-written `Unreleased` section wins) and, for the app, App Store "What's New" and TestFlight "What to Test" text. SlicerKit's Release workflow, sampo-3d's draft-release workflow and forge-ios's Tester release use it. `.github/release.yml` groups GitHub's generated notes the same way, as the fallback.
- **The app has a SemVer version:** forge-ios starts at `0.1.0`, and CI's run number is the build number. Every tester build gets a pre-release `ios-v<version>` with the assembled notes.
- **Milestones are versions** ("Forge 0.1 beta", "SlicerKit 0.2.0"). Phases and gates move to the Project's **Gate** field (G1, G2, Beta, Store, Own engine, 1.0), and the repo-level product to **Product**. Above the work sit a few **initiatives**, issues labelled `initiative` ("Forge public beta on TestFlight"), with every piece of work as a sub-issue of one. The **Overview** view lists them with their progress, and Roadmap draws them on a timeline. The other views are Product map, Releases, This week, Shipped and Backlog (`guides/github.md`). Status and dates are never edited by hand: `track.py` sets them and rolls them up to the initiatives.
- **Numbers over time:** a daily workflow records stars, forks, traffic, release downloads and the app's App Store size as CSV on forge's `metrics` branch, with Mermaid charts beside them.

**Alternatives:**
- **Generated notes only** (`--generate-notes`): these are PR titles, written for reviewers, not for users.
- **Changeset or towncrier fragment files:** a note in a file per PR conflicts less in big teams, but here it's an extra file in every PR. The PR description is already where the change is explained.
- **Conventional-commit changelogs:** commit subjects describe code, not benefits, and a squash or merge loses them.

**Consequences:**
- PR authors (Claude, mostly) write one more line, and a PR without it can't merge until it has one, even `none`. An admin can bypass the rule, so direct pushes to `main` still work.
- The PRs that the built-in token opens start no workflows, so the workflows that open them write a note and post the check's status themselves.
- Folding the `engine-orca-*` binary releases into SlicerKit's SemVer releases was a separate step (plan, step 8), done 2026-12-12 ([SlicerKit#62](https://github.com/h3ckman/SlicerKit/issues/62)): each SlicerKit release now carries its engine binary.
- Revisit if the check gets in the way of small docs PRs: `none` is the cheap answer.

Raised in [h3ckman/forge#43](https://github.com/h3ckman/forge/issues/43).
