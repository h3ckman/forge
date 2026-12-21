#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Record the Forge repos' numbers over time (D-57): stars, forks, traffic, release downloads, app size.

  collect.py <dir>          # updates <dir>/*.csv and writes <dir>/README.md with the charts

GitHub keeps traffic for 14 days only, so a daily run stores each day's views and clones
(re-reading the last 14 days fixes partial days). Traffic needs push access, which a workflow's
own token never has, even for its repo: it needs a METRICS_TOKEN secret, a fine-grained token
with read access to Administration on the repos. Everything else is public.
"""
import csv, datetime, io, json, os, subprocess, sys, zipfile

OWNER = "h3ckman"
REPOS = ["forge", "forge-ios", "forge-android", "SlicerKit", "sampo-3d", "OrcaCore"]
RENAMED = {"ViewportKit": "sampo-3d", "forge-core": "sampo-3d"}  # earlier rows join the repo's history
TABLES = {  # file: (columns, key columns)
    "repos.csv": (["date", "repo", "stars", "forks", "watchers", "open_issues"], ["date", "repo"]),
    "traffic.csv": (["date", "repo", "views", "unique_views", "clones", "unique_clones"], ["date", "repo"]),
    "downloads.csv": (["date", "repo", "release", "asset", "downloads"], ["date", "repo", "release", "asset"]),
    "app-size.csv": (["date", "download_bytes", "install_bytes", "worst_download_bytes"], ["date"]),
}
TODAY = datetime.date.today().isoformat()


def api(path, token=None):
    env = dict(os.environ, GH_TOKEN=token) if token else None
    r = subprocess.run(["gh", "api", path], capture_output=True, text=True, env=env)
    if r.returncode:
        raise RuntimeError(r.stderr.strip()[:200])
    return json.loads(r.stdout)


def load(d, name):
    path = os.path.join(d, name)
    if not os.path.exists(path):
        return {}
    keys = TABLES[name][1]
    rows = {}
    with open(path) as f:
        for r in csv.DictReader(f):
            if "repo" in r:
                r["repo"] = RENAMED.get(r["repo"], r["repo"])
            rows[tuple(r[k] for k in keys)] = r
    return rows


def save(d, name, rows):
    cols, _ = TABLES[name]
    with open(os.path.join(d, name), "w", newline="") as f:
        w = csv.DictWriter(f, cols, lineterminator="\n")
        w.writeheader()
        for k in sorted(rows):
            w.writerow({c: rows[k].get(c, "") for c in cols})


def collect(d):
    tables = {n: load(d, n) for n in TABLES}
    traffic_token = os.environ.get("METRICS_TOKEN") or None
    notes = []
    for repo in REPOS:
        full = f"{OWNER}/{repo}"
        r = api(f"repos/{full}")
        tables["repos.csv"][(TODAY, repo)] = dict(date=TODAY, repo=repo, stars=r["stargazers_count"], forks=r["forks_count"],
                                                  watchers=r["subscribers_count"], open_issues=r["open_issues_count"])
        try:
            views = api(f"repos/{full}/traffic/views", traffic_token)["views"]
            clones = api(f"repos/{full}/traffic/clones", traffic_token)["clones"]
            days = {}
            for v in views:
                days.setdefault(v["timestamp"][:10], {}).update(views=v["count"], unique_views=v["uniques"])
            for c in clones:
                days.setdefault(c["timestamp"][:10], {}).update(clones=c["count"], unique_clones=c["uniques"])
            for day, vals in days.items():
                row = dict(date=day, repo=repo, views=0, unique_views=0, clones=0, unique_clones=0)
                row.update(vals)
                tables["traffic.csv"][(day, repo)] = row
        except RuntimeError as e:
            notes.append(f"{repo}: no traffic ({e.args[0][:80]})")
        for rel in api(f"repos/{full}/releases?per_page=100"):
            for a in rel.get("assets", []):
                tables["downloads.csv"][(TODAY, repo, rel["tag_name"], a["name"])] = dict(
                    date=TODAY, repo=repo, release=rel["tag_name"], asset=a["name"], downloads=a["download_count"])
    try:
        tables["app-size.csv"][(TODAY,)] = app_size()
    except Exception as e:  # no report yet, or the artifact expired
        notes.append(f"app size: {e}")
    for n, rows in tables.items():
        save(d, n, rows)
    return tables, notes


def own_main(run):
    """A run on forge-ios's own main: a fork's pull request from a branch named main doesn't count."""
    return run.get("head_branch") == "main" and run.get("repository_id") is not None \
        and run.get("head_repository_id") == run["repository_id"]


def app_size_artifact():
    """forge-ios's newest unexpired app-size-report artifact from a run on its own main, whichever
    workflow made it (the report's job may move between workflow files)."""
    page = 1
    while True:
        arts = api(f"repos/h3ckman/forge-ios/actions/artifacts?name=app-size-report&per_page=100&page={page}")["artifacts"]
        if not arts:
            raise LookupError("no unexpired app-size-report artifact from a run on main")
        on_main = [a for a in arts if not a["expired"] and own_main(a.get("workflow_run") or {})]
        if on_main:
            return max(on_main, key=lambda a: a["created_at"])
        page += 1


def app_size():
    """The App Store sizes from forge-ios's last App size report on main (docs/app/size.md there)."""
    art = app_size_artifact()
    raw = subprocess.run(["gh", "api", f"repos/h3ckman/forge-ios/actions/artifacts/{art['id']}/zip"], capture_output=True, check=True).stdout
    report = json.loads(zipfile.ZipFile(io.BytesIO(raw)).read("app-size.json"))
    t = report["totals"]
    return dict(date=TODAY, download_bytes=max(t["download"]), install_bytes=max(t["install"]), worst_download_bytes=max(t["worst"]))


# --- the page ------------------------------------------------------------------------------

def series(rows, value, days=None):
    """{date: number} summed over repos, oldest first, optionally the last N days."""
    out = {}
    for r in rows.values():
        out[r["date"]] = out.get(r["date"], 0) + float(r[value] or 0)
    dates = sorted(out)[-days:] if days else sorted(out)
    return dates, [out[x] for x in dates]


def chart(title, dates, values, kind="line", unit=""):
    if not dates:
        return f"_{title}: no data yet._\n"
    labels = ", ".join(f'"{x[5:]}"' for x in dates)
    top = max(values) or 1
    nums = ", ".join(f"{v:g}" for v in values)
    return (f"```mermaid\nxychart-beta\n    title \"{title}\"\n    x-axis [{labels}]\n"
            f"    y-axis \"{unit}\" 0 --> {top * 1.1:.4g}\n    {kind} [{nums}]\n```\n")


def latest(rows, repo, value):
    vals = [r for r in rows.values() if r["repo"] == repo]
    return max(vals, key=lambda r: r["date"])[value] if vals else ""


def page(tables, notes):
    repos, traffic, dl, size = (tables[n] for n in ("repos.csv", "traffic.csv", "downloads.csv", "app-size.csv"))
    out = ["# Forge in numbers",
           f"_Updated {TODAY} by the Metrics workflow in h3ckman/forge (D-57). The data is in the CSV files beside this page._", ""]
    out += ["| Repo | Stars | Forks | Watchers | Open issues and PRs | Downloads (all releases) |", "|---|---|---|---|---|---|"]
    for repo in REPOS:
        total = sum(int(r["downloads"]) for r in dl.values() if r["repo"] == repo and r["date"] == TODAY)
        out.append(f"| {repo} | {latest(repos, repo, 'stars')} | {latest(repos, repo, 'forks')} | "
                   f"{latest(repos, repo, 'watchers')} | {latest(repos, repo, 'open_issues')} | {total} |")
    out += ["", "## Stars, all repos", chart("Stars", *series(repos, "stars"), unit="stars")]
    out += ["## Traffic, all repos (last 60 days)", chart("Views per day", *series(traffic, "views", 60), "bar", "views"),
            chart("Clones per day", *series(traffic, "clones", 60), "bar", "clones")]
    dlrows = {k: v for k, v in dl.items()}
    out += ["## Release downloads, all repos", chart("Downloads (running total)", *series(dlrows, "downloads"), unit="downloads")]
    mb = {k: dict(v, mb=float(v["download_bytes"]) / 1e6) for k, v in size.items()}
    out += ["## Forge for iOS: App Store download size", chart("Download size (MB)", *series(mb, "mb"), unit="MB")]
    if notes:
        out += ["## Gaps in the last run"] + [f"- {n}" for n in notes]
    return "\n".join(out) + "\n"


def main():
    d = sys.argv[1] if len(sys.argv) > 1 else "metrics"
    os.makedirs(d, exist_ok=True)
    tables, notes = collect(d)
    with open(os.path.join(d, "README.md"), "w") as f:
        f.write(page(tables, notes))
    for n in notes:
        print(n)


if __name__ == "__main__":
    main()
