#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Generate a reference of OrcaSlicer's command-line options from its own source.

OrcaSlicer's CLI options are the `CLIActionsConfigDef`, `CLITransformConfigDef` and
`CLIMiscConfigDef` tables in `src/libslic3r/PrintConfig.cpp`; `--help` prints from the
same tables. This script reads them (it contains no OrcaSlicer code) and writes Markdown.

    python3 tools/orca/cli_reference.py <orca checkout> [-o docs/guides/orca-cli-flags.md]
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

SECTIONS = [
    ("CLIActionsConfigDef", "Actions", "What to do: slice, export, show info."),
    ("CLITransformConfigDef", "Transform", "What to do to the models first: arrange, orient, scale, assign."),
    ("CLIMiscConfigDef", "Misc", "Where things come from and how it runs: settings, data dir, limits, output."),
]


def strip_comments(src: str) -> str:
    """Remove // and /* */ comments, leaving string literals intact."""
    out, i, n = [], 0, len(src)
    in_str = False
    while i < n:
        c = src[i]
        if in_str:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(src[i + 1]); i += 2; continue
            if c == '"':
                in_str = False
            i += 1
        elif c == '"':
            in_str = True; out.append(c); i += 1
        elif src.startswith("//", i):
            j = src.find("\n", i); i = n if j < 0 else j
        elif src.startswith("/*", i):
            j = src.find("*/", i + 2); i = n if j < 0 else j + 2
        else:
            out.append(c); i += 1
    return "".join(out)


def body_of(src: str, cls: str) -> str:
    m = re.search(rf"^{cls}::{cls}\(\)\s*\{{", src, re.M)
    if not m:
        sys.exit(f"{cls} not found")
    depth, i = 1, m.end()
    while depth and i < len(src):
        depth += {"{": 1, "}": -1}.get(src[i], 0); i += 1
    return src[m.end():i - 1]


STR = r'"(?:[^"\\]|\\.)*"'


def strings(text: str) -> str:
    """Join adjacent C string literals ("a" "b") into one Python string."""
    parts = re.findall(STR, text)
    return "".join(bytes(p[1:-1], "utf-8").decode("unicode_escape") for p in parts)


def statements(body: str):
    buf, in_str, i = [], False, 0
    for c in body:
        buf.append(c)
        if c == '"' and (len(buf) < 2 or buf[-2] != "\\"):
            in_str = not in_str
        elif c == ";" and not in_str:
            yield "".join(buf).strip(); buf = []


def parse(body: str):
    opts, cur = [], None
    for st in statements(strip_comments(body)):
        m = re.match(r'def\s*=\s*this->add(?:_nullable)?\(\s*"([^"]+)"\s*,\s*(\w+)\s*\)', st)
        if m:
            cur = {"key": m.group(1), "type": m.group(2), "enum": []}
            opts.append(cur); continue
        if cur is None:
            continue
        m = re.match(r"def->(\w+)\s*=\s*(.*)$", st, re.S)
        if m and m.group(1) in ("label", "tooltip", "cli", "cli_params", "sidetext", "category"):
            cur[m.group(1)] = strings(m.group(2)); continue
        m = re.match(r"def->(min|max)\s*=\s*(.*);$", st, re.S)
        if m:
            cur[m.group(1)] = m.group(2).strip(); continue
        m = re.match(r"def->enum_values\.push_back\((.*)\);$", st, re.S)
        if m:
            cur["enum"].append(strings(m.group(1))); continue
        m = re.match(r"def->set_default_value\(\s*new\s+(\w+)(?:<[^>]*>)?\s*\((.*)\)\s*\);$", st, re.S)
        if m:
            cur["default"] = m.group(2).strip() or "(empty)"
    return opts


def flags(opt) -> str:
    cli = opt.get("cli")
    if cli == "~~~~~":  # ConfigOptionDef::nocli
        return ""
    names = cli.split("|") if cli else [opt["key"].replace("_", "-")]
    return ", ".join(f"`--{n}`" if len(n) > 1 else f"`-{n}`" for n in names)


TYPES = {"coBool": "switch", "coBools": "switches", "coInt": "int", "coInts": "ints", "coFloat": "number",
         "coFloats": "numbers", "coString": "text", "coStrings": "texts", "coPoint": "x,y",
         "coPoint3": "x,y,z", "coEnum": "choice", "coPercent": "%", "coFloatOrPercent": "number or %"}


def cell(s: str) -> str:
    return s.replace("|", "\\|").replace("\n", " ").strip()


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("orca", type=Path, help="OrcaSlicer (or OrcaCore) checkout")
    ap.add_argument("-o", "--out", type=Path, help="Markdown output (default: stdout)")
    a = ap.parse_args()
    src = (a.orca / "src/libslic3r/PrintConfig.cpp").read_text(encoding="utf-8")
    try:
        ver = subprocess.run(["git", "-C", str(a.orca), "describe", "--tags", "--always"],
                             capture_output=True, text=True).stdout.strip()
    except OSError:
        ver = "unknown"
    vfile = a.orca / "version.inc"
    orca_ver = ""
    if vfile.exists():
        m = re.search(r'SoftFever_VERSION\s+"([^"]+)"', vfile.read_text())
        orca_ver = m.group(1) if m else ""
    lines = [
        "# OrcaSlicer command-line options (generated)",
        "",
        f"_Generated by `tools/orca/cli_reference.py` from OrcaSlicer {orca_ver or '?'} source "
        f"(`{ver}`, `src/libslic3r/PrintConfig.cpp`: `CLIActionsConfigDef`, `CLITransformConfigDef`, "
        "`CLIMiscConfigDef`), the same tables `--help` prints. Don't edit by hand: re-run the script for each "
        "OrcaSlicer version we ship. How to use the CLI, recipes and gotchas: [`orca-cli.md`](orca-cli.md)._",
        "",
        "_**Licence of this file:** the option labels and help text are quoted from OrcaSlicer "
        "(© the OrcaSlicer, Bambu Studio, PrusaSlicer and Slic3r contributors, AGPL-3.0). This file is an "
        "excerpt under AGPL-3.0, not CC BY 4.0 like the rest of `docs/`._",
        "",
        "The settings inside the files that `--load-settings` and `--load-filaments` read aren't CLI flags: "
        "they're the print, printer and filament options elsewhere in `PrintConfig.cpp` (`PrintConfigDef`). Switches take no value; "
        "`texts` options can repeat or take `;`-separated lists.",
    ]
    total = 0
    for cls, title, blurb in SECTIONS:
        opts = [o for o in parse(body_of(src, cls)) if flags(o)]
        total += len(opts)
        lines += ["", f"## {title} ({len(opts)})", blurb, "", "| Flag | Takes | Default | What it does |", "|---|---|---|---|"]
        for o in opts:
            takes = o.get("cli_params") or TYPES.get(o["type"], o["type"])
            if o["enum"]:
                takes += ": " + " / ".join(o["enum"])
            if "min" in o or "max" in o:
                takes += f" ({o.get('min', '')}…{o.get('max', '')})"
            label, tip = o.get("label", ""), o.get("tooltip", "")
            what = f"**{cell(label)}.** {cell(tip)}" if label else cell(tip)
            default = cell(o.get("default", ""))
            lines.append(f"| {flags(o)} | {cell(takes)} | {('`' + default + '`') if default else ''} | {what} |")
    lines.insert(2, f"**{total} options**, every one OrcaSlicer's parser accepts in this version.")
    lines.insert(3, "")
    text = "\n".join(lines) + "\n"
    if a.out:
        a.out.write_text(text, encoding="utf-8")
        print(f"{total} options → {a.out}")
    else:
        sys.stdout.write(text)


if __name__ == "__main__":
    main()
