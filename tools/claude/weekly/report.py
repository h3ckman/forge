# SPDX-License-Identifier: MPL-2.0
"""Where the weekly run's jobs report: the job summary, and each repo's own open issue labeled
weekly-maintenance, with one comment per job edited in place each week. The issue and the label
are created when missing, so nobody opens them by hand (docs/guides/weekly-run.md).
"""
import os

import outside

LABEL = "weekly-maintenance"
LABEL_COLOR = "c5def5"
LABEL_DESCRIPTION = "The weekly run's standing report (docs/guides/weekly-run.md in h3ckman/forge)"
TITLE = "Weekly maintenance"
ISSUE_BODY = (
    "The weekly run's report: one comment per job, edited in place each Monday. It changes "
    "nothing in the repo. How to read and act on it: "
    "https://github.com/h3ckman/forge/blob/main/docs/guides/weekly-run.md\n\n"
    "Keep this issue open; the run opens a new one if it's closed."
)
def marker(job):
    """The first line of a job's comment, which finds it again next week."""
    return f"<!-- weekly-run:{job} -->"


def run_link():
    """A link to this workflow run, when running in Actions."""
    server, repo, run = (os.environ.get(k) for k in ("GITHUB_SERVER_URL", "GITHUB_REPOSITORY", "GITHUB_RUN_ID"))
    return f"{server}/{repo}/actions/runs/{run}" if server and repo and run else None


def body(job, title, lines):
    """A job's report as Markdown: its marker, a heading, then a line per finding or "Nothing to report"."""
    today = outside.now().date().isoformat()
    out = [marker(job), f"### {title}, {today}"]
    link = run_link()
    if link:
        out.append(f"From [this run]({link}).")
    out.append("")
    out += [f"- {line}" for line in lines] if lines else ["Nothing to report."]
    return "\n".join(out) + "\n"


def summarize(text, summary_path):
    """Append the report to the job summary, when there is one."""
    if summary_path:
        with open(summary_path, "a", encoding="utf-8") as f:
            f.write(text + "\n")


def ensure_label(slug):
    try:
        outside.gh_api(f"repos/{slug}/labels/{LABEL}")
    except outside.OutsideError as e:
        if e.status != 404:
            raise
        try:
            outside.gh_api(f"repos/{slug}/labels", "POST",
                           {"name": LABEL, "color": LABEL_COLOR, "description": LABEL_DESCRIPTION})
        except outside.OutsideError as e:
            if e.status != 422:   # 422: the other job created it first
                raise


def _open_issues(slug):
    return sorted(i["number"] for i in outside.gh_list(f"repos/{slug}/issues?labels={LABEL}&state=open")
                  if "pull_request" not in i)


def find_or_create_issue(slug):
    """The repo's open weekly-maintenance issue (the oldest, if there are several), created if missing.
    The run's jobs start together, so two may each create one on the first run: after creating, the
    oldest open one wins, and this job closes its own if that isn't it."""
    ensure_label(slug)
    issues = _open_issues(slug)
    if issues:
        return issues[0]
    mine = outside.gh_api(f"repos/{slug}/issues", "POST", {"title": TITLE, "body": ISSUE_BODY, "labels": [LABEL]})["number"]
    oldest = (_open_issues(slug) or [mine])[0]
    if oldest < mine:
        outside.gh_api(f"repos/{slug}/issues/{mine}", "PATCH", {"state": "closed", "state_reason": "not_planned"})
    return min(oldest, mine)


def post(slug, job, text):
    """Write a job's report into the issue: edit its comment in place, or add it. Returns the comment's URL."""
    number = find_or_create_issue(slug)
    mine = [c for c in outside.gh_list(f"repos/{slug}/issues/{number}/comments") if c["body"].startswith(marker(job))]
    if mine:
        comment = outside.gh_api(f"repos/{slug}/issues/comments/{mine[0]['id']}", "PATCH", {"body": text})
    else:
        comment = outside.gh_api(f"repos/{slug}/issues/{number}/comments", "POST", {"body": text})
    return comment["html_url"]
