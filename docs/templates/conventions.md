<!-- Copy to CONVENTIONS.md at the repo's root (forge DOC-15), then delete this comment.
Replace every <placeholder>. List every rulebook in docs/conventions/ in the first table, and
nothing else (the docs check's `rules-index`). Keep the repo-wide rules below that apply, drop the
rest, and add this repo's own; renumber only before the file is first merged, since numbers never
change after that. Keep it under 150 lines (`cap`). Each rule is `### N. Title`, at most three lines,
and a last `**Check:**` line (forge DOC-13). Paths are in backticks: make each one a link once its
file exists. forge-ios's CONVENTIONS.md is a filled-in example. -->
# Conventions

The rules for <repo>, for people and agents. `AGENTS.md` is the front door; this page is the index of rulebooks and holds the repo-wide rules no rulebook owns. One rule, one place: where another page owns a rule, the line here links it. Cite these as `CONV-n`. Numbers never change: a retired rule keeps its number and says so, and a new rule takes the next number. Each rule ends with the check that covers it; "Review" means a person looks in the PR.

## The rulebooks

| Prefix | Rulebook | Read it when you touch |
|---|---|---|
| `<PREFIX>` | `docs/conventions/<subject>.md` | <the files or areas it covers> |
| `DOC` | `docs/conventions/docs.md`, with forge's shared [doc rules](https://github.com/h3ckman/forge/blob/main/docs/conventions/docs.md) | any `.md` file |

A prefix alone means this repo's rulebook; another repo's rules are cited with its name first: "forge DOC-n", as with "forge D-46" (forge DOC-16).

## Repos and architecture

### 1. One repo per job
This repo holds <what it holds>. The plan, decisions and shared design live in forge; <other work> lives in <its repo>, and its changes happen there (forge D-02).
**Check:** Review.

### 2. Use as much or as little as you want
Every feature and package works alone and in any combination (forge D-36). <What that means here.>
**Check:** Review.

## Licensing and hygiene

### 3. SPDX lines and licenses
Every source file starts with its SPDX line. The repo is <license> (forge D-23); <what may not mix, such as MPL-2.0 code never taking AGPL-derived code>. Check every new dependency, snippet, asset or model against forge D-23 before it lands; third-party code lives in `third_party/` with its license.
**Check:** Review.

### 4. No secrets, signing identity or network details
Never commit API keys, signing identity, tailnet names, LAN ranges, IPs or serial-device IDs. Use `.example` files with gitignored local copies.
**Check:** `scripts/check.sh` (gitleaks).

### 5. Business detail stays private
Pricing, paid plans, partners, launch timing and legal work live in the private forge-business repo. Name it; never quote it (forge DOC-11).
**Check:** Review.

### 6. Comments say how it is and why, or nothing
No history, status, plans or "changed from X" in code; those go in commits, issues, plans and decisions. A comment may link the issue or decision behind a non-obvious why.
**Check:** Review.

### 7. No Claude attribution
No `Co-Authored-By: Claude` or similar lines in commits or pull requests.
**Check:** Review.

## Ask first

### 8. What needs Alex first
<The list for this repo, from forge's `docs/guides/working-with-claude.md`, "Ask Alex first": public posts, shipping an app to the public, paid APIs, new repos, and anything that touches a real printer.> Library and asset releases are routine once their tests pass.
**Check:** Review.

## Git, issues and pull requests

### 9. Forge's rules for the work
Issues, branches, pull requests, release notes, docs passes and changes across repos follow forge's session rules, forge D-37 and forge D-57. The rules below are this repo's only.
**Check:** the `release-note / check` job; Review.

### 10. Required checks
<The checks the ruleset on `main` requires, and when each runs.>
**Check:** the ruleset on `main`.

## Agents

### 11. Find the owner, link it
Find a doc with `rg -l <term> docs`, read its first lines, then open one to three files; the map is `docs/README.md`. State a fact once, in its owner, and link it everywhere else (forge DOC-1).
**Check:** Review.

## Done

### 12. Definition of done
Builds and tests pass; docs are updated (`docs/`, the roadmap, decisions in forge); no secrets in the diff; license notices intact; version bumps in the PR's release note.
**Check:** `scripts/check.sh`; the PR's checks.
