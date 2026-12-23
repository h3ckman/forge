# SPDX-License-Identifier: MPL-2.0
"""Small helpers over the GitHub CLI for setup.py and track.py (D-37).

The family's repos and the Project's settings come from family.json (its shape: family.schema.json).
"""
import datetime, json, os, re, subprocess

FAMILY_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "family.json")
FAMILY_VERSIONS = (1,)
REPO_KEYS = {"product", "aliases", "fork", "private", "localDir"}


class FamilyError(ValueError):
    pass


def load_family(path=FAMILY_FILE):
    """family.json, checked against the shape family.schema.json describes; a bad file fails loudly."""
    with open(path) as f:
        fam = json.load(f)
    if fam.get("version") not in FAMILY_VERSIONS:
        raise FamilyError(f"{path}: version {fam.get('version')!r}; this reader knows {FAMILY_VERSIONS}")
    for key in ("owner", "project", "labels", "repos"):
        if key not in fam:
            raise FamilyError(f"{path}: no {key!r}")
    for key in ("title", "iterationStart", "status", "sizes"):
        if key not in fam["project"]:
            raise FamilyError(f"{path}: project has no {key!r}")
    if not fam["repos"]:
        raise FamilyError(f"{path}: no repos")
    seen = {}
    for name, repo in fam["repos"].items():
        if "product" not in repo:
            raise FamilyError(f"{path}: repo {name!r} has no 'product' (null for none)")
        extra = set(repo) - REPO_KEYS
        if extra:
            raise FamilyError(f"{path}: repo {name!r} has unknown keys {sorted(extra)}")
        for n in [name, *repo.get("aliases", [])]:
            if n in seen:
                raise FamilyError(f"{path}: {n!r} names both {seen[n]!r} and {name!r}")
            seen[n] = name
    return fam


FAMILY = load_family()
OWNER = FAMILY["owner"]
PROJECT_TITLE = FAMILY["project"]["title"]
STATUSES = [(s["name"], s["color"], s["description"]) for s in FAMILY["project"]["status"]]
SIZES = FAMILY["project"]["sizes"]  # Size field: S = a session or less, M = a few sessions, L = multi-week
ITERATION_START = FAMILY["project"]["iterationStart"]  # weekly iterations, Monday to Sunday
LABELS_FILE = os.path.join(os.path.dirname(FAMILY_FILE), FAMILY["labels"])
REPOS = FAMILY["repos"]
# A repo's earlier names, still accepted.
REPO_ALIASES = {alias: name for name, r in REPOS.items() for alias in r.get("aliases", [])}
# The Product field (D-57) by repo and its earlier names; forge's family-wide work has none.
PRODUCTS = {n: r["product"] for name, r in REPOS.items() if r["product"] for n in [name, *r.get("aliases", [])]}


def load_labels(path=None):
    """labels.tsv, the one label table: [(name, color, description, repos)], where repos is the set of
    repo names a label belongs to (empty for every repo). A row that isn't 3 or 4 columns fails loudly."""
    rows = []
    with open(path or LABELS_FILE) as f:
        for n, line in enumerate(f, 1):
            if not line.strip() or line.startswith("#"):
                continue
            cells = line.rstrip("\n").split("\t")
            if len(cells) not in (3, 4):
                raise FamilyError(f"{path or LABELS_FILE}:{n}: wants name, color, description and optional repos, tab-separated")
            repos = {repo_name(r.strip()) for r in cells[3].split(",") if r.strip()} if len(cells) == 4 else set()
            unknown = repos - set(REPOS)
            if unknown:
                raise FamilyError(f"{path or LABELS_FILE}:{n}: repos {sorted(unknown)} aren't in family.json")
            rows.append((cells[0], cells[1], cells[2], repos))
    return rows


def labels_for(repo, rows=None):
    """The label names that belong in a repo ('forge-ios' or 'h3ckman/forge-ios')."""
    name = repo_name(repo.rpartition("/")[2])
    return {r[0] for r in (rows if rows is not None else load_labels()) if not r[3] or name in r[3]}


def family_repos(fork=None, private=None):
    """'owner/name' of the family's repos, optionally only forks (or not) and private ones (or not)."""
    return [f"{OWNER}/{name}" for name, r in REPOS.items()
            if (fork is None or r.get("fork", False) == fork) and (private is None or r.get("private", False) == private)]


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
    """'forge#8', 'h3ckman/forge#8', or an issue or pull request URL → (owner/repo, number)."""
    m = re.match(r"(?:https://github\.com/)?(?:([\w.-]+)/)?([\w.-]+)(?:#|/issues/|/pull/)(\d+)$", ref)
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
