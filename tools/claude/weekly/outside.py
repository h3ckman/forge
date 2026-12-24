# SPDX-License-Identifier: MPL-2.0
"""The weekly run's one seam to the outside world: HTTP, gh, cargo and the clock.

Every network call and every subprocess that reaches the network goes through here, so the
offline tests (test.sh) replace the outside with fixture files and stand-in commands:
- WEEKLY_FIXTURES names a folder whose http.json maps each URL to a file beside it;
- gh and cargo are found on PATH, where the tests put stand-ins first;
- WEEKLY_NOW (an ISO 8601 time) fixes the clock.
"""
import datetime, json, os, re, subprocess, time, urllib.error, urllib.parse, urllib.request

# crates.io's crawler policy: at most one request a second, and a User-Agent that says who's asking.
_THROTTLE = {"crates.io": 1.0}
_last_request = {}


class OutsideError(RuntimeError):
    """A call outside failed; status is the HTTP status when there was one."""

    def __init__(self, message, status=None):
        super().__init__(message)
        self.status = status


def now():
    """The current time in UTC, or WEEKLY_NOW's."""
    fixed = os.environ.get("WEEKLY_NOW")
    if fixed:
        return datetime.datetime.fromisoformat(fixed.replace("Z", "+00:00"))
    return datetime.datetime.now(datetime.timezone.utc)


def pause(seconds):
    """Wait between calls; with WEEKLY_NOW's fixed clock (the tests), don't."""
    if not os.environ.get("WEEKLY_NOW"):
        time.sleep(seconds)


def user_agent(slug):
    """The User-Agent for public APIs: the workflow and the repo it runs for, nothing personal."""
    return f"forge-weekly-run (+https://github.com/h3ckman/forge/blob/main/.github/workflows/weekly-run.yml; for https://github.com/{slug})"


def fetch(url, agent):
    """GET url and return its body as bytes."""
    fixtures = os.environ.get("WEEKLY_FIXTURES")
    if fixtures:
        with open(os.path.join(fixtures, "http.json"), encoding="utf-8") as f:
            table = json.load(f)
        if url not in table:
            raise OutsideError(f"no fixture for {url}", 404)
        entry = table[url]
        if isinstance(entry, dict):
            raise OutsideError(entry.get("message", "fixture error"), entry.get("status"))
        with open(os.path.join(fixtures, entry), "rb") as f:
            return f.read()
    host = urllib.parse.urlparse(url).hostname or ""
    gap = next((g for h, g in _THROTTLE.items() if host == h or host.endswith("." + h)), 0)
    if gap:
        wait = _last_request.get(host, 0) + gap - time.monotonic()
        if wait > 0:
            time.sleep(wait)
        _last_request[host] = time.monotonic()
    request = urllib.request.Request(url, headers={"User-Agent": agent, "Accept": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return response.read()
    except urllib.error.HTTPError as e:
        raise OutsideError(f"GET {url}: HTTP {e.code}", e.code) from e
    except urllib.error.URLError as e:
        raise OutsideError(f"GET {url}: {e.reason}") from e


def gh_api(path, method="GET", body=None):
    """Call `gh api` and return the parsed JSON (None for an empty body)."""
    argv = ["gh", "api", "-X", method, path]
    data = None
    if body is not None:
        argv += ["--input", "-"]
        data = json.dumps(body)
    try:
        result = subprocess.run(argv, input=data, capture_output=True, text=True)
    except FileNotFoundError as e:
        raise OutsideError(f"gh isn't installed: {e}") from e
    if result.returncode != 0:
        status = re.search(r"\(HTTP (\d{3})\)", result.stderr)
        message = result.stderr.strip().splitlines()[-1] if result.stderr.strip() else "no output"
        raise OutsideError(f"gh api -X {method} {path}: {message}", int(status.group(1)) if status else None)
    return json.loads(result.stdout) if result.stdout.strip() else None


def gh_list(path):
    """Every item of a list endpoint, following GitHub's next links (page numbers or, as for
    Dependabot alerts, the `after` cursor) through `gh api --paginate`."""
    sep = "&" if "?" in path else "?"
    argv = ["gh", "api", "--paginate", "--slurp", f"{path}{sep}per_page=100"]
    try:
        result = subprocess.run(argv, capture_output=True, text=True)
    except FileNotFoundError as e:
        raise OutsideError(f"gh isn't installed: {e}") from e
    if result.returncode != 0:
        status = re.search(r"\(HTTP (\d{3})\)", result.stderr)
        message = result.stderr.strip().splitlines()[-1] if result.stderr.strip() else "no output"
        raise OutsideError(f"gh api --paginate {path}: {message}", int(status.group(1)) if status else None)
    return [item for page in json.loads(result.stdout or "[]") for item in page]


def gh_graphql(query, variables):
    """A GraphQL query through `gh api graphql`; returns its data."""
    answer = gh_api("graphql", "POST", {"query": query, "variables": variables})
    if answer.get("errors"):
        raise OutsideError("GraphQL: " + "; ".join(e.get("message", "?") for e in answer["errors"]))
    return answer["data"]


def cargo_update_dry_run(workspace, incompatible_rust_versions):
    """`cargo update --dry-run` in a workspace on stable cargo, with the resolver's
    incompatible-rust-versions setting ("fallback" keeps to rust-version, "allow" goes past it).
    Returns (exit code, stderr)."""
    env = dict(os.environ, CARGO_RESOLVER_INCOMPATIBLE_RUST_VERSIONS=incompatible_rust_versions,
               CARGO_TERM_COLOR="never")
    try:
        result = subprocess.run(["cargo", "+stable", "update", "--dry-run", "--manifest-path",
                                 os.path.join(workspace, "Cargo.toml")],
                                capture_output=True, text=True, env=env)
    except FileNotFoundError as e:
        raise OutsideError(f"cargo isn't installed: {e}") from e
    return result.returncode, result.stderr
