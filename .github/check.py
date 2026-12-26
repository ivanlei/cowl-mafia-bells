#!/usr/bin/env python3
"""What CI checks, and what you can run yourself: python3 .github/check.py

In .github/ because KoLmafia installs scripts/, relay/, data/, images/, ccs/
and planting/ (ScriptManager.permissibles) and would copy a checker in any of
them into whoever's mafia folder.
"""

import re
import subprocess
import sys
from pathlib import Path

# Imports that come from another installed project.
EXTERNAL_IMPORTS = {"relay/choice.ash"}

# Functions those imports provide, lower-cased: ASH identifiers are
# case-insensitive.
EXTERNAL_SYMBOLS = {"choiceoverridedecodepagetext"}

# Where a bare `import <x.ash>` is looked for among the folders we ship.
# KoLmafiaCLI.findScriptFile also searches the mafia root, planting/, and both
# scripts/ and relay/ recursively.
IMPORT_DIRS = ("relay", "scripts")


def tracked():
    # Uncommitted files count, so a new file is not read as a missing one.
    out = subprocess.run(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard"],
        capture_output=True, text=True, check=True
    ).stdout
    return sorted(p for p in out.split("\n") if p and Path(p).exists())


def read(path):
    return Path(path).read_text(errors="replace")


def node(args, **kwargs):
    # A contributor without node gets one line rather than a traceback.
    try:
        return subprocess.run(["node", *args], capture_output=True, text=True, **kwargs)
    except FileNotFoundError:
        return None


# ---- imports and symbols ----

# What a line can start with that makes it a statement rather than a definition.
STATEMENTS = {
    "if", "while", "foreach", "for", "switch", "case", "return", "repeat",
    "until", "else", "elseif", "try", "finally", "catch", "do", "in", "by",
    "remove", "new", "exit", "break", "continue", "sort", "default", "typedef",
    "static", "and", "or", "not", "delete", "print",
}

# Type tokens, which may start a definition and are never called.
TYPES = {
    "void", "boolean", "int", "float", "string", "buffer", "matcher", "item",
    "effect", "skill", "familiar", "location", "monster", "slot", "element",
    "class", "stat", "phylum", "coinmaster", "thrall", "servant", "vykea",
    "path", "bounty", "modifier", "record", "aggregate",
}

# One type token, optional aggregate brackets, the name, the paren.
DEF = re.compile(
    r"^\s*([A-Za-z_][A-Za-z0-9_]*)(?:\s*\[[^\]]*\])?\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*\(",
    re.M,
)
# A dot is allowed before the name: ASH's method syntax, `page.hbValue()`, is
# how most of this repository calls itself. is_ours() filters the builtins it
# lets through.
CALL = re.compile(r"(?<![A-Za-z0-9_$])(?<!new )([a-zA-Z_][a-zA-Z0-9_]*)\s*\(")
RECORD = re.compile(r"^\s*record\s+([a-zA-Z_][a-zA-Z0-9_]*)", re.M)
# Both spellings KoLmafia accepts, bare or with a folder.
IMPORT = re.compile(r'import\s+[<"]([^>"]+)[>"]')


def import_targets(name):
    if "/" in name:
        return [name]
    return [f"{d}/{name}" for d in IMPORT_DIRS]


def external_imports(files):
    found = set()
    for f in files:
        if f.endswith((".ash", ".js")):
            found |= {m.group(1) for m in IMPORT.finditer(read(f))} & EXTERNAL_IMPORTS
    return found


def check_imports(files, fail, shipped):
    # An unresolved import aborts the script at load.
    for f in files:
        if not f.endswith((".ash", ".js")):
            continue
        for m in IMPORT.finditer(read(f)):
            name = m.group(1)
            if name in EXTERNAL_IMPORTS:
                continue
            if not any(t in shipped for t in import_targets(name)):
                fail(f, f"import {name} resolves to nothing we ship")


def ash_strip(text):
    # Comments and string literals, so a name written in either is not read as
    # code. ASH has no block comment and takes both quotes. Comments go first,
    # or an apostrophe in prose pairs with the next one in the file.
    text = re.sub(r"//[^\n]*", "", text)
    text = re.sub(r'"(?:[^"\\\n]|\\.)*"', '""', text)
    return re.sub(r"'(?:[^'\\\n]|\\.)*'", "''", text)


def ash_defines(text):
    found = set()
    for m in DEF.finditer(text):
        if m.group(1).lower() in STATEMENTS:
            continue
        found.add(m.group(2).lower())
    # A record is a type, and `new hb_demon(...)` reads as a call to it.
    found |= {m.group(1).lower() for m in RECORD.finditer(text)}
    return found - STATEMENTS - TYPES


def check_ash_symbols(files, fail, shipped):
    # A relay script that will not compile is served as a one-byte 404.
    ash = sorted(f for f in files if f.endswith(".ash"))
    raw = {f: read(f) for f in ash}
    text = {f: ash_strip(raw[f]) for f in ash}
    defines = {f: ash_defines(text[f]) for f in ash}

    # Ours, by the name: ASH's own library is lower_snake_case. Being defined
    # somewhere is not the test, since a deleted function is defined nowhere
    # and that is the case to catch.
    ours = set()
    for names in defines.values():
        ours |= names

    def is_ours(raw_name):
        return raw_name != raw_name.lower() or raw_name.lower() in ours

    by_name = {}
    for f in ash:
        for d in defines[f]:
            by_name.setdefault(d, set()).add(f)

    def reachable(start):
        # The raw source: `import "relay/x.ash"` is itself a string literal.
        seen, queue = {start}, [start]
        while queue:
            f = queue.pop()
            for m in IMPORT.finditer(raw.get(f, "")):
                for cand in import_targets(m.group(1)):
                    if cand in shipped and cand not in seen:
                        seen.add(cand)
                        queue.append(cand)
        return seen

    for f in ash:
        have = set()
        for g in reachable(f):
            have |= defines.get(g, set())
        called = {}
        for m in CALL.finditer(text[f]):
            called.setdefault(m.group(1).lower(), m.group(1))
        for name in sorted(called):
            if name in STATEMENTS or name in TYPES or name in have:
                continue
            if name in EXTERNAL_SYMBOLS or not is_ours(called[name]):
                continue
            where = by_name.get(name)
            detail = (f"defined only in {', '.join(sorted(where))} -- not imported here"
                      if where else "is not defined anywhere in this repository")
            fail(f, f"calls {called[name]}(), which {detail}")


# ---- reserved words ----

# Parser.reservedWords, in full.
RESERVED = {
    "aggregate", "boolean", "bounty", "break", "buffer", "by", "case",
    "catch", "class", "coinmaster", "contains", "continue", "default",
    "downto", "effect", "element", "else", "exit", "false", "familiar",
    "finally", "float", "for", "foreach", "from", "if", "in", "int",
    "item", "location", "matcher", "modifier", "monster", "new", "path",
    "phylum", "record", "remove", "repeat", "return", "rng", "servant",
    "skill", "slot", "stat", "static", "string", "switch", "thrall",
    "true", "try", "typedef", "until", "upto", "var", "void", "vykea",
    "while",
}

# A declaration or a parameter: a type, a name, and the thing that ends it.
DECL = re.compile(
    r"\b([A-Za-z_][A-Za-z0-9_]*)(\s*\[[^\]]*\])?\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?=[;=,)])"
)

# A record body and a $type[...] literal read as declarations and are not.
# Parser.parseRecord does not check a field name against reservedWords.
RECORD_BODY = re.compile(r"\brecord\s+[A-Za-z_][A-Za-z0-9_]*\s*\{[^}]*\}", re.S)
PLURAL = re.compile(r"\$[A-Za-z_][A-Za-z0-9_]*\s*\[[^\]]*\]", re.S)


def ash_mask(text):
    # A placeholder, not spaces: blanking to nothing leaves the surrounding
    # tokens adjacent and DECL matches across the gap.
    def mask(m):
        return "0" + "\n" * m.group(0).count("\n")

    return PLURAL.sub(mask, RECORD_BODY.sub(mask, text))


def check_ash_reserved(files, fail):
    # A reserved word as a variable name does not compile, and a name that
    # cannot exist is never called, so no other check here sees it.
    for f in files:
        if not f.endswith(".ash"):
            continue
        text = ash_mask(ash_strip(read(f)))
        for n, line in enumerate(text.split("\n"), 1):
            for m in DECL.finditer(line):
                name = m.group(3)
                if name.lower() not in RESERVED:
                    continue
                # Reserved in the TYPE position is ordinary code: `int round`
                # is a declaration, `string from` is not.
                if m.group(1).lower() in RESERVED and m.group(1).lower() not in TYPES:
                    continue
                fail(f"{f}:{n}",
                     f"`{name}` is a reserved word and cannot be a variable"
                     f" or parameter name (Parser.reservedWords)")


# ---- the script the page carries ----

# hbScript() builds the page's JavaScript a line at a time, so it is never a
# .js file and nothing else parses it.
APPEND = re.compile(r'^\s*out\.append\("(.*)"\);\s*$')


def injected_js(text):
    body = text.split("string hbScript() {", 1)
    if len(body) < 2:
        return None
    lines = []
    for line in body[1].split("\n"):
        if line.startswith("}"):
            break
        m = APPEND.match(line)
        if m:
            lines.append(m.group(1).replace('\\"', '"').replace("\\\\", "\\"))
    js = "".join(lines)
    return js[len("<script>"):-len("</script>")] if js.startswith("<script>") else js


def check_injected_js(files, fail):
    for f in files:
        if not f.endswith(".ash"):
            continue
        js = injected_js(read(f))
        if not js:
            continue
        done = node(["--check", "-"], input=js)
        if done is None:
            fail(f, "needs node to parse the script hbScript() builds")
        elif done.returncode != 0:
            fail(f, "hbScript() builds JavaScript that will not parse: "
                    + done.stderr.strip().split("\n")[0])


def check_js_syntax(files, fail):
    for f in files:
        if not f.endswith(".js"):
            continue
        done = node(["--check", f])
        if done is None:
            fail(f, "needs node to parse this")
        elif done.returncode != 0:
            fail(f, done.stderr.strip().split("\n")[0])


# ---- the scripts the page loads, and the tests over them ----

# A name in the ash and a file in relay/ are two halves of one URL.
JS_LITERAL = re.compile(r'"([A-Za-z0-9_.-]+\.js)"')


def check_js_assets(files, fail, shipped):
    # KoLmafia serves relay/ as the web root, so a rename on one side alone is a
    # 404 the page never reports and a button that quietly does nothing.
    named = {}
    for f in files:
        if not f.endswith(".ash"):
            continue
        for m in JS_LITERAL.finditer(read(f)):
            named.setdefault(m.group(1), f)
    for name, where in sorted(named.items()):
        if f"relay/{name}" not in shipped:
            fail(where, f"names {name}, which is not a file we ship in relay/")
    for f in files:
        if f.startswith("relay/") and f.endswith(".js") and Path(f).name not in named:
            fail(f, "is shipped, but no ash names it, so no page loads it")


def check_node_tests(files, fail):
    # They are the only check over the melody and over where it lands on the
    # bells, so a run that skips them is a run that checks neither.
    for f in sorted(files):
        if not (f.startswith("tests/") and f.endswith(".test.js")):
            continue
        done = node([f])
        if done is None:
            fail(f, "needs node to run")
        elif done.returncode != 0:
            said = (done.stderr.strip() or done.stdout.strip()).split("\n")
            fail(f, "fails: " + (said[0] if said else "no output"))


# ---- the library this needs ----

# KoLmafia installs what dependencies.txt names when the project is checked
# out. ScriptManager.installDependencies splits each line on whitespace and
# skips it in silence when the first field is empty, so a line that begins with
# a space installs nothing and says nothing; relay/choice.ash then never
# arrives and the override is served as a one-byte 404.
DEPENDENCIES = "dependencies.txt"
DEP_LINE = re.compile(r"^(?:github\s+\S+/\S+(?:\s+\S+)*|\S+://\S+(?:\s+\S+)?)$")


def check_dependencies(files, fail):
    wanted = external_imports(files)
    if not wanted:
        return
    if DEPENDENCIES not in files:
        fail(DEPENDENCIES,
             f"is missing, but {', '.join(sorted(wanted))} comes from another project")
        return
    named = 0
    for n, line in enumerate(read(DEPENDENCIES).split("\n"), 1):
        if not line.strip() or line.strip().startswith("#"):
            continue
        named += 1
        if line != line.lstrip():
            fail(f"{DEPENDENCIES}:{n}",
                 "begins with whitespace, which KoLmafia skips without a word")
        elif not DEP_LINE.match(line.rstrip()):
            fail(f"{DEPENDENCIES}:{n}",
                 f"{line.strip()!r} is neither a url nor `github owner/repo`")
    if not named:
        fail(DEPENDENCIES, "names no project")


# ---- the facts ----

# Both halves of an arrangement index these files directly, so a gap is a blank
# row on the page and a short line is a field read as empty.
DATA = {
    "data/hellsbells_base.txt": (16, 2),
    "data/hellsbells_demons.txt": (8, 5),
}


def data_rows(path, columns, fail):
    rows = {}
    for n, line in enumerate(read(path).split("\n"), 1):
        if not line.strip() or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) != columns:
            fail(f"{path}:{n}", f"has {len(parts)} columns, not {columns}")
            continue
        if not parts[0].isdigit():
            fail(f"{path}:{n}", f"starts with {parts[0]!r}, not a number")
            continue
        key = int(parts[0])
        # file_to_map takes the last of a duplicate, so the first would be
        # shadowed in silence.
        if key in rows:
            fail(f"{path}:{n}", f"is a second row {key}")
        rows[key] = parts
    return rows


def check_data_files(files, fail):
    rows = {}
    for path, (count, columns) in DATA.items():
        if path not in files:
            fail(path, "is not here")
            continue
        rows[path] = data_rows(path, columns, fail)
        missing = sorted(set(range(count)) - set(rows[path]))
        if missing:
            fail(path, f"has no row for {', '.join(str(m) for m in missing)}")
        for n in sorted(rows[path]):
            if n >= count:
                fail(path, f"has a row {n}, above the {count - 1} the bells reach")

    # Row 0 brings no cenobite; the rest name one monster each. The ids
    # themselves are the wiki's to correct.
    demons = rows.get("data/hellsbells_demons.txt", {})
    ids = {}
    for n, parts in demons.items():
        if n == 0:
            if parts[3] != "0":
                fail("data/hellsbells_demons.txt", f"row 0 has monster id {parts[3]}, not 0")
            continue
        if not parts[3].isdigit() or int(parts[3]) <= 0:
            fail("data/hellsbells_demons.txt", f"row {n} has no monster id")
        elif parts[3] in ids:
            fail("data/hellsbells_demons.txt",
                 f"rows {ids[parts[3]]} and {n} share monster id {parts[3]}")
        else:
            ids[parts[3]] = n


def main():
    files = tracked()
    shipped = set(files)
    problems = []

    def fail(where, what):
        problems.append(f"{where}: {what}")

    check_imports(files, fail, shipped)
    check_ash_symbols(files, fail, shipped)
    check_ash_reserved(files, fail)
    check_injected_js(files, fail)
    check_js_syntax(files, fail)
    check_js_assets(files, fail, shipped)
    check_node_tests(files, fail)
    check_dependencies(files, fail)
    check_data_files(files, fail)

    if problems:
        print(f"{len(problems)} problem(s):", file=sys.stderr)
        for p in problems:
            print(f"  {p}", file=sys.stderr)
        return 1

    ash = sum(1 for f in files if f.endswith(".ash"))
    js = sum(1 for f in files if f.endswith(".js"))
    suites = sum(1 for f in files if f.startswith("tests/") and f.endswith(".test.js"))
    print(f"ok: imports, ash symbols and reserved words check out across {ash}"
          f" ash files; the page's script parses, {js} js files parse and every"
          f" one the ash names is here; {suites} node test suite(s) pass; the"
          f" dependency is named and both data files are complete")
    return 0


if __name__ == "__main__":
    sys.exit(main())
