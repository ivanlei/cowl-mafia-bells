#!/usr/bin/env python3
"""What CI checks, and what you can run yourself: python3 .github/check.py

Lives in .github/ because KoLmafia installs scripts/, relay/, data/, images/,
ccs/ and planting/ (ScriptManager.java), and a checker in any of those would be
copied into whoever's mafia folder.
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

# Where KoLmafia resolves a bare `import <x.ash>` from.
IMPORT_DIRS = ("relay", "scripts")


def tracked():
    # Uncommitted files count: run by hand before `git add`, every new file
    # would otherwise look like a missing one.
    out = subprocess.run(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard"],
        capture_output=True, text=True, check=True
    ).stdout
    return sorted(p for p in out.split("\n") if p and Path(p).exists())


def read(path):
    return Path(path).read_text(errors="replace")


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

# One type token, optional aggregate brackets, the name, the paren. One token
# only, or `return count(` reads as a definition of count.
DEF = re.compile(
    r"^\s*([A-Za-z_][A-Za-z0-9_]*)(?:\s*\[[^\]]*\])?\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*\(",
    re.M,
)
CALL = re.compile(r"(?<![A-Za-z0-9_$.])(?<!new )([a-zA-Z_][a-zA-Z0-9_]*)\s*\(")
RECORD = re.compile(r"^\s*record\s+([a-zA-Z_][a-zA-Z0-9_]*)", re.M)
# Both spellings KoLmafia accepts, bare or with a folder.
IMPORT = re.compile(r'import\s+[<"]([^>"]+)[>"]')


def import_targets(name, shipped):
    if "/" in name:
        return [name]
    return [f"{d}/{name}" for d in IMPORT_DIRS]


def check_imports(files, fail, shipped):
    # An unresolved import aborts the script at load, in a page that otherwise
    # looks fine.
    for f in files:
        if not f.endswith((".ash", ".js")):
            continue
        for m in IMPORT.finditer(read(f)):
            name = m.group(1)
            if name in EXTERNAL_IMPORTS:
                continue
            if not any(t in shipped for t in import_targets(name, shipped)):
                fail(f, f"import {name} resolves to nothing we ship")


def ash_strip(text):
    # Comments and string literals, so a name written in either is not read as
    # code. ASH has no block comment, and takes both quotes. Comments go first:
    # an apostrophe in prose would otherwise pair with the next one anywhere in
    # the file and blank everything between them.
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
    # A relay script that will not compile is served as a one-byte 404 -- no
    # error, just a page that stopped.
    ash = sorted(f for f in files if f.endswith(".ash"))
    raw = {f: read(f) for f in ash}
    text = {f: ash_strip(raw[f]) for f in ash}
    defines = {f: ash_defines(text[f]) for f in ash}

    # Whose function is this? Not "is it defined somewhere" -- a deleted
    # function is defined nowhere, and that is the case to catch. ASH's own
    # library is lower_snake_case, so a capital letter means ours.
    ours = set()
    for names in defines.values():
        ours |= names

    def is_ours(raw):
        return raw != raw.lower() or raw.lower() in ours

    by_name = {}
    for f in ash:
        for d in defines[f]:
            by_name.setdefault(d, set()).add(f)

    def reachable(start):
        seen, queue = {start}, [start]
        while queue:
            f = queue.pop()
            # The raw source: `import "relay/x.ash"` is a string literal, and
            # the stripped copy has nothing left to resolve.
            for m in IMPORT.finditer(raw.get(f, "")):
                for cand in import_targets(m.group(1), shipped):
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

# Every word Parser.reservedWords refuses as a variable name.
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

# A declaration or a parameter: a type, a name, and the thing that ends it. The
# trailing [;=,)] keeps `foreach i, x in f(...)` out, where `in` follows a name
# but an expression follows IN.
DECL = re.compile(
    r"\b([A-Za-z_][A-Za-z0-9_]*)(\s*\[[^\]]*\])?\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?=[;=,)])"
)

# A record body and a $type[...] literal read as declarations and are not. A
# record FIELD may be a reserved word where a variable may not.
RECORD_BODY = re.compile(r"\brecord\s+[A-Za-z_][A-Za-z0-9_]*\s*\{[^}]*\}", re.S)
PLURAL = re.compile(r"\$[A-Za-z_][A-Za-z0-9_]*\s*\[[^\]]*\]", re.S)


def ash_mask(text):
    # A placeholder rather than spaces: blanking to nothing leaves the
    # surrounding tokens adjacent and DECL matches across the gap.
    def mask(m):
        return "0" + "\n" * m.group(0).count("\n")

    return PLURAL.sub(mask, RECORD_BODY.sub(mask, text))


def check_ash_reserved(files, fail):
    # A reserved word as a variable name does not compile, and nothing else
    # here can see it: a name that cannot exist is never called.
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
# .js file and nothing else would parse it. A syntax error there leaves the
# tables sitting still with no sign of why.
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
        done = subprocess.run(["node", "--check", "-"], input=js,
                              capture_output=True, text=True)
        if done.returncode != 0:
            fail(f, "hbScript() builds JavaScript that will not parse: "
                    + done.stderr.strip().split("\n")[0])


# ---- the library this needs ----

# KoLmafia installs what dependencies.txt names when the project is checked
# out. A line it cannot parse installs nothing and says nothing, and the
# override then never runs: Choice-Override owns relay/choice.php.
DEPENDENCIES = "dependencies.txt"
DEP_LINE = re.compile(r"^(?:github\s+[\w.-]+/[\w.-]+|https?://\S+\.git)(?:\s+\S+)?$")


def check_dependencies(files, fail):
    if not EXTERNAL_IMPORTS:
        return
    if DEPENDENCIES not in files:
        fail(DEPENDENCIES, f"is missing, but {len(EXTERNAL_IMPORTS)} import(s) "
                           "come from another project")
        return
    lines = [l.strip() for l in read(DEPENDENCIES).split("\n")]
    named = [l for l in lines if l and not l.startswith("#")]
    if not named:
        fail(DEPENDENCIES, "names no project")
    for n, line in enumerate(lines, 1):
        if not line or line.startswith("#"):
            continue
        if not DEP_LINE.match(line):
            fail(f"{DEPENDENCIES}:{n}",
                 f"{line!r} is not a git url ending in .git, or "
                 "`github owner/repo`, with at most a branch after it")


def check_js_syntax(files, fail):
    for f in files:
        if not f.endswith(".js"):
            continue
        done = subprocess.run(["node", "--check", f], capture_output=True, text=True)
        if done.returncode != 0:
            fail(f, done.stderr.strip().split("\n")[0])


# ---- the facts ----

# Both halves of an arrangement index these files directly, so a gap is a blank
# row on the page and a short line is a field read as empty.
DATA = {
    "data/hellsbells_base.txt": (16, 2),
    "data/hellsbells_demons.txt": (8, 5),
}


def check_data_files(files, fail):
    for path, (rows, columns) in DATA.items():
        if path not in files:
            fail(path, "is not here")
            continue
        seen = {}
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
            seen[int(parts[0])] = parts
        missing = sorted(set(range(rows)) - set(seen))
        if missing:
            fail(path, f"has no row for {', '.join(str(m) for m in missing)}")
        for n in sorted(seen):
            if n >= rows:
                fail(path, f"has a row {n}, above the {rows - 1} the bells reach")

    # A cenobite's monster id and its picture both follow its number.
    demons = "data/hellsbells_demons.txt"
    if demons in files:
        for line in read(demons).split("\n"):
            if not line.strip() or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) != 5 or not parts[0].isdigit():
                continue
            n, want = int(parts[0]), 0 if parts[0] == "0" else 2546 + int(parts[0])
            if parts[3] != str(want):
                fail(demons, f"row {n} has monster id {parts[3]}, not {want}")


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
    check_dependencies(files, fail)
    check_data_files(files, fail)

    if problems:
        print(f"{len(problems)} problem(s):", file=sys.stderr)
        for p in problems:
            print(f"  {p}", file=sys.stderr)
        return 1

    ash = sum(1 for f in files if f.endswith(".ash"))
    print(f"ok: imports, ash symbols and reserved words check out across {ash}"
          f" ash files; the page's script parses; the dependency is named and"
          f" both data files are complete")
    return 0


if __name__ == "__main__":
    sys.exit(main())
