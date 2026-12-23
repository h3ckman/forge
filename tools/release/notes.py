#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Release notes from the Release note block in each pull request (D-57, docs/guides/releases.md).

  notes.py check                       # CI: is the PR body's block filled in? (PR_BODY, PR_AUTHOR, PR_TITLE, PR_LABELS env)
  notes.py assemble <repo> <from> [<to>] --version 0.1.1 [--format github|changelog|appstore|testflight|json]
                    [--tag 0.1.1] [--intro "…"] [--write-changelog CHANGELOG.md] [--date 2026-12-11] [--out FILE]

<repo> is SlicerKit, forge-ios, … (owner h3ckman) or owner/name. <from> and <to> are tags,
branches or commits (<to> defaults to the default branch). Every pull request merged between
them gives its note lines; pull requests from before D-57 fall back to their labels and title.

The block in the PR template:

    ```release-note
    Fixed: The legend shows every line type on a phone.
    ```

One line per note: a category (New, Improved, Fixed, Under the hood), a colon, and one line
for the people who use it, benefit first. Or the single word none.

Dependabot writes its own PR body and can't edit it, so a Dependabot PR with no block gets one
Under the hood line from its title: one per bump, or per bump group (h3ckman/forge#316); a
note:none label makes it none, and a block a person added is read as on any PR.
Other bots' PRs need no note and give none.
"""
import argparse, datetime, json, os, re, subprocess, sys

OWNER = "h3ckman"
CATEGORIES = ["New", "Improved", "Fixed", "Under the hood"]
LABELS = {c: "note:" + c.lower().replace(" ", "-") for c in CATEGORIES}   # note:new … note:under-the-hood
LABEL_NONE = "note:none"
# Labels, or an issue's type as type:<name>, that already say what kind of change a PR is, for PRs
# from before the block existed.
FALLBACK_LABELS = {"type:feature": "New", "type:bug": "Fixed"}
CHANGELOG_HEADINGS = {"New": "Added", "Improved": "Changed", "Fixed": "Fixed", "Under the hood": "Under the hood"}
APP_STORE_LIMIT = 4000      # App Store Connect: What's New and TestFlight What to Test

BLOCK = re.compile(r"```\s*release-note\s*\n(.*?)```", re.S | re.I)
LINE = re.compile(r"^\s*[-*]?\s*(new|improved|fixed|under the hood)\s*:\s*(\S.*?)\s*$", re.I)


class NoteError(ValueError):
    pass


DEPENDABOT = "dependabot[bot]"


def dependabot_notes(title, labels):
    """A Dependabot PR's note when its body has no block at all: none when it's labeled note:none,
    else its title, as Under the hood. A block a person added is read like any PR's."""
    if LABEL_NONE in labels:
        return []
    title = (title or "").strip()
    if not title:
        raise NoteError("a Dependabot pull request with no title and no release-note block")
    return [("Under the hood", title[0].upper() + title[1:])]


def parse(body):
    """The note lines in a PR body: [] for none, [(category, text), …], or NoteError."""
    m = BLOCK.search(body or "")
    if not m:
        raise NoteError("no ```release-note block in the description")
    text = re.sub(r"<!--.*?-->", "", m.group(1), flags=re.S)
    lines = [l.strip() for l in text.splitlines() if l.strip()]
    if len(lines) == 1 and lines[0].strip("`*_ .").lower() in ("none", "n/a"):
        return []
    if not lines:
        raise NoteError("the release-note block is empty: write a note or none")
    notes = []
    for l in lines:
        lm = LINE.match(l)
        if not lm:
            raise NoteError(f"can't read {l!r}: start it with New:, Improved:, Fixed: or Under the hood:, or write none")
        cat = next(c for c in CATEGORIES if c.lower() == lm.group(1).lower())
        notes.append((cat, lm.group(2)))
    return notes


# --- check (CI) ----------------------------------------------------------------------------

def cmd_check(_):
    author = os.environ.get("PR_AUTHOR", "")
    if author.endswith("[bot]") and author != DEPENDABOT:
        print(f"{author}: automated pull request, no note needed.")
        return 0
    try:
        try:
            notes = parse(os.environ.get("PR_BODY", ""))
        except NoteError:
            if author != DEPENDABOT or BLOCK.search(os.environ.get("PR_BODY", "")):
                raise
            labels = {l for l in os.environ.get("PR_LABELS", "").split(",") if l}
            notes = dependabot_notes(os.environ.get("PR_TITLE", ""), labels)
    except NoteError as e:
        print(f"::error title=Release note::{e}. See the Release note section of the PR template "
              "(docs/guides/releases.md in h3ckman/forge).")
        return 1
    label = LABELS[notes[0][0]] if notes else LABEL_NONE
    for cat, text in notes:
        print(f"{cat}: {text}")
    if not notes:
        print("none")
    if author == DEPENDABOT:
        # GitHub gives a run that Dependabot starts a read-only token, so the label can't be set;
        # the release notes take a Dependabot PR's line from its author and title, not the label.
        summary = os.environ.get("GITHUB_STEP_SUMMARY")
        if summary:
            with open(summary, "a") as f:
                f.write(f"Release note: {notes[0][0] if notes else 'none'} (from a Dependabot pull request). "
                        f"Not labeled {label}: a run Dependabot starts has a read-only token. "
                        "The release notes read Dependabot pull requests by author and title.\n")
        return 0
    out = os.environ.get("GITHUB_OUTPUT")
    if out:
        with open(out, "a") as f:
            f.write(f"label={label}\n")
    return 0


# --- assemble ------------------------------------------------------------------------------

def gh_json(path, paginate=False):
    args = ["gh", "api", path] + (["--paginate", "--slurp"] if paginate else [])
    r = subprocess.run(args, capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(f"gh api {path}: {r.stderr.strip()}")
    return json.loads(r.stdout)


def merged_prs(repo, base, head):
    """The pull requests merged into the default branch between two refs, oldest first."""
    pages = gh_json(f"repos/{repo}/compare/{base}...{head}?per_page=100", paginate=True)
    commits = [c for p in pages for c in p["commits"]]
    numbers, loose = [], []
    for c in commits:
        subject = c["commit"]["message"].splitlines()[0]
        m = re.search(r"\(#(\d+)\)\s*$", subject) or re.match(r"Merge pull request #(\d+)", subject)
        (numbers.append(int(m.group(1))) if m else loose.append(c["sha"]))
    prs = {}
    for n in dict.fromkeys(numbers):
        prs[n] = gh_json(f"repos/{repo}/pulls/{n}")
    covered = set()
    for n in prs:
        covered |= {c["sha"] for page in gh_json(f"repos/{repo}/pulls/{n}/commits?per_page=100", paginate=True) for c in page}
    for sha in loose:                       # rebased PRs and branch commits not covered above
        if sha in covered:
            continue
        for pr in gh_json(f"repos/{repo}/commits/{sha}/pulls"):
            if pr.get("merged_at") and pr["number"] not in prs:
                prs[pr["number"]] = pr
                covered |= {c["sha"] for page in gh_json(f"repos/{repo}/pulls/{pr['number']}/commits?per_page=100", paginate=True) for c in page}
    shas = {c["sha"] for c in commits}
    out = [p for p in prs.values() if p.get("merged_at") and p.get("merge_commit_sha") in shas | covered]
    return sorted(out, key=lambda p: p["merged_at"])


def fixed_issue_labels(repo, body):
    """Labels of the issues a PR body says it fixes or closes (same repo or h3ckman/<repo>#N), with each
    issue's type as `type:<name>` (Bug → type:bug): issues carry types now, older ones the labels."""
    labels = set()
    for owner_repo, n in re.findall(r"(?:fix(?:es|ed)?|close[sd]?|resolve[sd]?)\s+([\w.-]+/[\w.-]+)?#(\d+)", body or "", re.I):
        r = subprocess.run(["gh", "api", f"repos/{owner_repo or repo}/issues/{n}", "--jq",
                            '[.labels[].name] + (if .type then ["type:" + (.type.name | ascii_downcase)] else [] end)'],
                           capture_output=True, text=True)
        if r.returncode == 0:
            labels |= set(json.loads(r.stdout))
    return labels


def notes_for(prs, repo):
    """[(category, text, pr)] and the PRs that fell back to their title."""
    entries, fallback = [], []
    for pr in prs:
        labels = {l["name"] for l in pr.get("labels", [])}
        try:
            notes = parse(pr.get("body") or "")
        except NoteError:
            if pr["user"]["login"] == DEPENDABOT and not BLOCK.search(pr.get("body") or ""):
                entries += [(cat, text, pr) for cat, text in dependabot_notes(pr["title"], labels)]
                continue
            if pr["user"]["login"].endswith("[bot]") or LABEL_NONE in labels:
                continue
            labels |= fixed_issue_labels(repo, pr.get("body"))
            cat = next((c for c, l in LABELS.items() if l in labels), None) \
                or next((c for l, c in FALLBACK_LABELS.items() if l in labels), "Under the hood")
            notes = [(cat, pr["title"])]
            fallback.append(pr)
        entries += [(cat, text, pr) for cat, text in notes]
    return entries, fallback


def link(pr):
    return f"[#{pr['number']}]({pr['html_url']})"


def end(text):
    return text if text.endswith((".", "!", "?", ")")) else text + "."


def render_github(entries, repo, base, head, intro="", **_):
    out = [intro.strip()] if intro.strip() else []
    for cat in CATEGORIES:
        items = [e for e in entries if e[0] == cat]
        if items:
            out.append(f"## {cat}\n" + "\n".join(f"- {end(t)} ({link(p)})" for _, t, p in items))
    if len(out) == bool(intro.strip()):
        out.append("No user-facing changes.")
    out.append(f"**Full changelog:** https://github.com/{repo}/compare/{base}...{head}")
    return "\n\n".join(out) + "\n"


def render_changelog(entries, version, date, **_):
    out = [f"## {version} ({date})"]
    for cat in CATEGORIES:
        items = [e for e in entries if e[0] == cat]
        if items:
            out.append(f"### {CHANGELOG_HEADINGS[cat]}\n" + "\n".join(f"- {end(t)} ({link(p)})" for _, t, p in items))
    if len(out) == 1:
        out.append("No user-facing changes.")
    return "\n\n".join(out) + "\n"


def fit(lines, limit):
    """Join lines, dropping whole lines from the end to stay within App Store Connect's limit."""
    text = "\n".join(lines)
    while len(text) > limit and len(lines) > 1:
        lines = lines[:-2] + ["…and more fixes and improvements."]
        text = "\n".join(lines)
    return text[:limit] + "\n"


def render_appstore(entries, **_):
    """App Store "What's New": plain text, what people get first, no issue numbers."""
    lines = []
    for cat, head in (("New", "New"), ("Improved", "Better"), ("Fixed", "Fixed")):
        items = [end(t) for c, t, _ in entries if c == cat]
        if items:
            lines += ([""] if lines else []) + [head] + [f"• {t}" for t in items]
    return fit(lines or ["Bug fixes and improvements."], APP_STORE_LIMIT)


def render_testflight(entries, version, **_):
    """TestFlight "What to Test": the new and changed things to try, then the fixes to check."""
    lines = [f"Forge {version}. Thanks for testing!"]
    tryout = [end(t) for c, t, _ in entries if c in ("New", "Improved")]
    fixes = [end(t) for c, t, _ in entries if c == "Fixed"]
    if tryout:
        lines += ["", "Please try:"] + [f"• {t}" for t in tryout]
    if fixes:
        lines += ["", "Check that these are fixed:"] + [f"• {t}" for t in fixes]
    lines += ["", "Report problems with TestFlight's feedback (take a screenshot in the app)."]
    return fit(lines, APP_STORE_LIMIT)


def render_json(entries, **_):
    return json.dumps([{"category": c, "text": t, "pr": p["number"], "url": p["html_url"]} for c, t, p in entries], indent=2) + "\n"


RENDER = {"github": render_github, "changelog": render_changelog, "appstore": render_appstore,
          "testflight": render_testflight, "json": render_json}

CHANGELOG_HEADER = """# Changelog

All notable changes, newest first, in the style of [Keep a Changelog](https://keepachangelog.com).
Each entry comes from the Release note in the pull requests of that release
([forge D-57](https://github.com/h3ckman/forge/blob/main/docs/decisions/D-57-release-notes-in-every-pr.md)).
"""


def write_changelog(path, entry, version):
    """Add the entry for a version. A hand-written "## Unreleased" section with content becomes
    the version's entry instead (it's the fuller text); an empty one is replaced."""
    text = open(path).read() if os.path.exists(path) else CHANGELOG_HEADER
    if re.search(rf"^## \[?{re.escape(version)}\]?[ (]", text, re.M):
        raise SystemExit(f"{path} already has {version}")
    heading = entry.splitlines()[0]
    m = re.search(r"^## \[?Unreleased\]?\s*\n(.*?)(?=^## |\Z)", text, re.M | re.S)
    if m and re.sub(r"^#+ .*$", "", m.group(1), flags=re.M).strip():
        print(f"{path}: kept the hand-written Unreleased section as {version}", file=sys.stderr)
        text = text[:m.start()] + heading + "\n" + text[m.start() + len(m.group(0).splitlines()[0]) + 1:]
    elif m:
        text = text[:m.start()] + entry + "\n" + text[m.end():]
    else:
        first = re.search(r"^## ", text, re.M)
        at = first.start() if first else len(text)
        text = text[:at].rstrip() + "\n\n" + entry + "\n" + text[at:]
    with open(path, "w") as f:
        f.write(text)


def cmd_assemble(a):
    repo = a.repo if "/" in a.repo else f"{OWNER}/{a.repo}"
    head = a.to or gh_json(f"repos/{repo}")["default_branch"]
    prs = merged_prs(repo, a.base, head)
    entries, fallback = notes_for(prs, repo)
    for pr in fallback:
        print(f"note: #{pr['number']} has no release-note block; used its title", file=sys.stderr)
    ctx = dict(repo=repo, base=a.base, head=a.tag or a.to or head, version=a.version or a.to or head,
               date=a.date or datetime.date.today().isoformat(), intro=a.intro)
    text = RENDER[a.format](entries, **ctx)
    if a.write_changelog:
        write_changelog(a.write_changelog, render_changelog(entries, **ctx), ctx["version"])
    if a.out:
        with open(a.out, "w") as f:
            f.write(text)
    else:
        sys.stdout.write(text)
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    s = sub.add_parser("assemble")
    s.add_argument("repo"); s.add_argument("base"); s.add_argument("to", nargs="?")
    s.add_argument("--version"); s.add_argument("--date")
    s.add_argument("--tag", help="the release's tag, for the compare link when <to> is a commit")
    s.add_argument("--intro", default="", help="a hand-written paragraph to open the GitHub release body")
    s.add_argument("--format", choices=sorted(RENDER), default="github")
    s.add_argument("--write-changelog"); s.add_argument("--out")
    a = ap.parse_args()
    return cmd_check(a) if a.cmd == "check" else cmd_assemble(a)


if __name__ == "__main__":
    sys.exit(main())
