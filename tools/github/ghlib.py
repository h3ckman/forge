# SPDX-License-Identifier: MPL-2.0
"""Small helpers over the GitHub CLI for setup.py and track.py (D-37)."""
import datetime, json, re, subprocess

OWNER = "h3ckman"
PROJECT_TITLE = "Forge"
STATUSES = [  # name, color, description (the Project's Status field)
    ("Backlog", "GRAY", "Not planned yet: ideas and later work"),
    ("Next", "BLUE", "Planned; starts soon"),
    ("In progress", "YELLOW", "Being worked on now"),
    ("Done", "GREEN", "Finished; the issue is closed"),
]
SIZES = {"S": 1, "M": 3, "L": 8}   # Size field: S = a session or less, M = a few sessions, L = multi-week
ITERATION_START = "2026-12-07"      # weekly iterations, Monday to Sunday
# A repo's earlier names, still accepted: sampo-3d was ViewportKit, then briefly forge-core (2026-12-19).
REPO_ALIASES = {"ViewportKit": "sampo-3d", "forge-core": "sampo-3d"}
PRODUCTS = {  # Product field (D-57) by repo; forge's family-wide work has none
    "forge-ios": "Forge iOS", "forge-android": "Forge Android", "SlicerKit": "SlicerKit",
    # The Project's option keeps its old name until it's renamed in the Project.
    "sampo-3d": "ViewportKit", "OrcaCore": "OrcaCore", "OrcaSlicer": "OrcaCore",
}


def repo_name(name):
    """A repo's current name for one of ours given by an earlier name ('ViewportKit' → 'sampo-3d')."""
    return REPO_ALIASES.get(name, name)


def full_repo(repo):
    """'forge-ios' or 'h3ckman/ViewportKit' → 'h3ckman/<current name>'; another owner's repo as given."""
    owner, _, name = repo.rpartition("/")
    owner = owner or OWNER
    return f"{owner}/{repo_name(name) if owner.lower() == OWNER else name}"


class GhError(RuntimeError):
    pass


def gh(*args, input=None, check=True):
    r = subprocess.run(["gh", *args], input=input, capture_output=True, text=True)
    if check and r.returncode:
        raise GhError(f"gh {' '.join(args[:4])}…: {r.stderr.strip()}")
    return r.stdout.strip()


def graphql(query, **variables):
    args = ["api", "graphql", "-f", f"query={query}"]
    for k, v in variables.items():
        args += ["-F" if isinstance(v, int) else "-f", f"{k}={v}"]
    out = json.loads(gh(*args))
    if out.get("errors"):
        raise GhError(json.dumps(out["errors"])[:400])
    return out["data"]


def parse_ref(ref):
    """'forge#8', 'h3ckman/forge#8', or an issue URL → (owner/repo, number)."""
    m = re.match(r"(?:https://github\.com/)?(?:([\w.-]+)/)?([\w.-]+)(?:#|/issues/)(\d+)$", ref)
    if not m:
        raise ValueError(f"not an issue reference: {ref}")
    return full_repo(f"{m.group(1) or OWNER}/{m.group(2)}"), int(m.group(3))


def project():
    """The Forge project: {'number', 'id', 'fields': {name: field}}."""
    data = graphql("""query($login:String!){ user(login:$login){ projectsV2(first:20){ nodes{ id number title
        fields(first:50){ nodes{
          ... on ProjectV2Field{ id name dataType }
          ... on ProjectV2SingleSelectField{ id name dataType options{ id name } }
          ... on ProjectV2IterationField{ id name dataType configuration{ iterations{ id title startDate duration } } }
        } } } } } }""", login=OWNER)
    for p in data["user"]["projectsV2"]["nodes"]:
        if p["title"] == PROJECT_TITLE:
            p["fields"] = {f["name"]: f for f in p["fields"]["nodes"] if f}
            return p
    return None


def current_iteration(field, day=None):
    day = day or datetime.date.today()
    for it in (field.get("configuration") or {}).get("iterations", []):
        start = datetime.date.fromisoformat(it["startDate"])
        if start <= day < start + datetime.timedelta(days=it["duration"]):
            return it
    return None


def item_for(proj, repo, number):
    """The project item for an issue, adding the issue to the project if needed."""
    data = graphql("""query($owner:String!,$name:String!,$n:Int!){ repository(owner:$owner,name:$name){
        issue(number:$n){ id url projectItems(first:20){ nodes{ id project{ id } } } } } }""",
                   owner=repo.split("/")[0], name=repo.split("/")[1], n=number)
    issue = data["repository"]["issue"]
    for it in issue["projectItems"]["nodes"]:
        if it["project"]["id"] == proj["id"]:
            return it["id"]
    out = graphql("""mutation($p:ID!,$c:ID!){ addProjectV2ItemById(input:{projectId:$p,contentId:$c}){ item{ id } } }""",
                  p=proj["id"], c=issue["id"])
    return out["addProjectV2ItemById"]["item"]["id"]


def field_values(item_id):
    """{field name: value} already set on a project item (dates as yyyy-mm-dd, options by name)."""
    data = graphql("""query($i:ID!){ node(id:$i){ ... on ProjectV2Item{ fieldValues(first:30){ nodes{
        ... on ProjectV2ItemFieldDateValue{ date field{ ... on ProjectV2FieldCommon{ name } } }
        ... on ProjectV2ItemFieldSingleSelectValue{ name field{ ... on ProjectV2FieldCommon{ name } } }
        ... on ProjectV2ItemFieldNumberValue{ number field{ ... on ProjectV2FieldCommon{ name } } } } } } } }""", i=item_id)
    out = {}
    for v in data["node"]["fieldValues"]["nodes"]:
        if v and v.get("field"):
            out[v["field"]["name"]] = v.get("date") or v.get("name") or v.get("number")
    return out


def set_field(proj, item_id, name, value):
    """Set a project field by name: Status (option name), Size (S/M/L or number), dates, Iteration ('current')."""
    f = proj["fields"].get(name)
    if not f:
        return False
    if f["dataType"] == "SINGLE_SELECT":
        opt = next((o for o in f["options"] if o["name"].lower() == str(value).lower()), None)
        if not opt:
            raise GhError(f"{name} has no option {value!r}")
        val = '{singleSelectOptionId:"%s"}' % opt["id"]
    elif f["dataType"] == "NUMBER":
        val = "{number:%s}" % (SIZES.get(str(value).upper(), value))
    elif f["dataType"] == "DATE":
        val = '{date:"%s"}' % value
    elif f["dataType"] == "ITERATION":
        it = current_iteration(f) if value == "current" else None
        if not it:
            return False
        val = '{iterationId:"%s"}' % it["id"]
    else:
        val = '{text:"%s"}' % str(value).replace('"', "'")
    graphql("""mutation($p:ID!,$i:ID!,$f:ID!){ updateProjectV2ItemFieldValue(input:{projectId:$p,itemId:$i,fieldId:$f,value:%s}){ projectV2Item{ id } } }""" % val,
            p=proj["id"], i=item_id, f=f["id"])
    return True
