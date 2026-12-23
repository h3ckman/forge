# SPDX-License-Identifier: MPL-2.0
"""Test helpers: run track.py against the stand-in gh (testing/gh), offline, and read what it was asked."""
import datetime, json, os, re, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
TRACK = os.path.join(HERE, "track.py")
TODAY = datetime.date.today().isoformat()

# The Forge project as GitHub returns it, with an iteration that covers today.
FIELDS = [
    {"id": "F_status", "name": "Status", "dataType": "SINGLE_SELECT", "options": [
        {"id": "O_backlog", "name": "Backlog"}, {"id": "O_next", "name": "Next"},
        {"id": "O_inprogress", "name": "In progress"}, {"id": "O_done", "name": "Done"}]},
    {"id": "F_size", "name": "Size", "dataType": "NUMBER"},
    {"id": "F_start", "name": "Start date", "dataType": "DATE"},
    {"id": "F_target", "name": "Target date", "dataType": "DATE"},
    {"id": "F_iter", "name": "Iteration", "dataType": "ITERATION", "configuration": {"iterations": [
        {"id": "I_now", "title": "This week", "startDate": TODAY, "duration": 7}]}},
    {"id": "F_product", "name": "Product", "dataType": "SINGLE_SELECT", "options": [
        {"id": "O_ios", "name": "Forge iOS"}, {"id": "O_android", "name": "Forge Android"},
        {"id": "O_slicerkit", "name": "SlicerKit"}, {"id": "O_viewportkit", "name": "ViewportKit"},
        {"id": "O_orcacore", "name": "OrcaCore"}]},
]
PROJECT = {"data": {"user": {"projectsV2": {"nodes": [
    {"id": "P_forge", "number": 1, "title": "Forge", "fields": {"nodes": FIELDS}}]}}}}


class StandIn:
    """A temp folder with the stand-in's fixtures and call log; add rules, run track.py, read calls."""

    def __init__(self):
        self.dir = tempfile.TemporaryDirectory()
        self.fixtures = os.path.join(self.dir.name, "fixtures.json")
        self.log = os.path.join(self.dir.name, "calls.jsonl")
        self.rules = []
        self._write()

    def close(self):
        self.dir.cleanup()

    def _write(self):
        with open(self.fixtures, "w") as f:
            json.dump(self.rules, f)

    def on(self, *match, stdout="", exit=0, stderr="", once=False):
        """Answer calls containing every one of `match` with `stdout` (a str, or JSON for anything else)."""
        out = stdout if isinstance(stdout, str) else json.dumps(stdout)
        self.rules.append({"match": list(match), "stdout": out, "exit": exit, "stderr": stderr, "once": once})
        self._write()

    def project(self, issue_id="I_issue", item_id="PVTI_item", values=None):
        """The Forge project, an issue already on it as item_id, its field values, and field writes."""
        self.on("projectsV2(first:20)", stdout=PROJECT)
        self.on("projectItems(first:20)", stdout={"data": {"repository": {"issue": {
            "id": issue_id, "url": "", "projectItems": {"nodes": [{"id": item_id, "project": {"id": "P_forge"}}]}}}}})
        nodes = [{"field": {"name": k}, **({"date": v} if re.match(r"\d{4}-", str(v)) else {"name": v})}
                 for k, v in (values or {}).items()]
        self.on("node(id:$i)", stdout={"data": {"node": {"fieldValues": {"nodes": nodes}}}})
        self.on("updateProjectV2ItemFieldValue", stdout={"data": {"updateProjectV2ItemFieldValue": {"projectV2Item": {"id": item_id}}}})

    def issue_types(self, names=("Task", "Bug", "Feature", "Research", "Docs", "Idea")):
        """The account's issue types, as a repository lists them."""
        self.on("issueTypes(first:25)", stdout={"data": {"repository": {"issueTypes": {
            "nodes": [{"id": f"IT_{n}", "name": n} for n in names]}}}})

    def env(self):
        bin_dir = os.path.join(HERE, "testing")
        return {**os.environ, "PATH": bin_dir + os.pathsep + os.environ.get("PATH", ""),
                "FAKE_GH_FIXTURES": self.fixtures, "FAKE_GH_LOG": self.log}

    def track(self, *args):
        """Run track.py with the stand-in first on PATH: (exit code, stdout, stderr)."""
        r = subprocess.run([sys.executable, TRACK, *args], env=self.env(), capture_output=True, text=True,
                           stdin=subprocess.DEVNULL)
        return r.returncode, r.stdout, r.stderr

    def calls(self):
        if not os.path.exists(self.log):
            return []
        with open(self.log) as f:
            return [json.loads(line) for line in f]

    def calls_with(self, *words):
        """The calls whose joined arguments contain every one of `words`."""
        return [c for c in self.calls() if all(w in " ".join(c["args"]) for w in words)]

    def field_writes(self):
        """[(field id, value fragment)] for every project field the run set, in order."""
        out = []
        for c in self.calls_with("updateProjectV2ItemFieldValue"):
            joined = " ".join(c["args"])
            field = re.search(r"\bf=(\S+)", joined).group(1)
            value = re.search(r"value:(\{[^}]*\})", joined).group(1)
            out.append((field, value))
        return out

    def writes(self):
        """Calls that change something on GitHub (comments, closes, edits, creates, mutations)."""
        words = ("issue comment", "issue close", "issue edit", "issue create", "mutation", "-X DELETE", "-X POST", "-X PATCH")
        return [c for c in self.calls() if any(w in " ".join(c["args"]) for w in words)]
