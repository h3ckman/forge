<!-- Copy to docs/conventions/<subject>.md, one rulebook per subject (forge DOC-13), then delete
this comment, and add its row to CONVENTIONS.md's rulebook table (`rules-index`). Replace every
<placeholder>. Pick a short uppercase prefix that no other rulebook in the repo uses.
The shape the docs check's `rule` check reads: rules sit under `## ` topics; each rule is
`### N. Title` with a bare number (never `### <PREFIX>-12.`), unique in the file; at most three lines
of body; a last line `**Check:** …` naming the test or lint that enforces it, or "Review".
Numbers never change: a retired rule keeps its heading and number and says so, as below.
Keep it under 400 lines (`cap`). forge's docs/conventions/docs.md and forge-ios's rulebooks are
filled-in examples. -->
# <Title: what the rules are about>

**Status:** Current · **Updated:** <yyyy-mm-dd>

The rules for <the files or areas this rulebook covers> in <repo>. <What it leaves to other rulebooks, linked.> Cite these rules as `<PREFIX>-n`. Numbers never change: a retired rule keeps its number and says so, and a new rule takes the next number. Each rule ends with the check that covers it; "Review" means a person looks in the PR.

## <Topic>

### 1. <The rule, as a short statement>
<What to do, in one to three short lines. Link the decision or issue behind it if the why isn't obvious.>
**Check:** <the test, lint or CI job that enforces it, or Review>.

### 2. <The rule>
<What to do.>
Examples: `<path>:<line>`.
**Check:** Review.

## <Another topic>

### 3. <The rule> (retired)
Retired <yyyy-mm-dd>: <why>. <What replaces it, as `<PREFIX>-n`, if anything.>
**Check:** None.

### 4. <The rule>
<What to do.>
**Check:** <the check>.
