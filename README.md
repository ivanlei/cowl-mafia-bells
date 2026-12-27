# cowl-mafia-bells

For the [Hell's Bell Choir](https://wiki.kingdomofloathing.com/Hell%27s_Bell_Choir):
a relay override showing what every arrangement of the bells does, and an
`hbell` gCLI command for which monster each one replaces.

## Install

In KoLmafia's gCLI:

```
git checkout ivanlei/cowl-mafia-bells
```

This also installs [Ezandora's Choice-Override](https://github.com/Ezandora/Choice-Override)
(`dependencies.txt`), which lets several scripts decorate one choice.

## The page

Under KoL's own buttons:

- **A line for the arrangement** — chord name, combat buff, cenobite. It reads
  `Set:` only for the arrangement the page arrived at, and `Not set yet:` for
  any other, because nothing reaches the game until you press Lock in.
- **Bells 1-4**, sixteen rows: bells, chord name, combat buff.
- **Bells 5-7**, eight rows: bells, the cenobite's picture and name, the word
  it adds to the chord, what it gives. The tremolo row counts down the
  vibrating demon's seven free fights.
- **A stuck line** when the bells will not move.

Clicking a bell re-marks both tables and rewrites the line. Clicking a row sets
that half of the arrangement, by clicking KoL's own bell buttons. The script
submits nothing.

## The `hbell` command

```
hbell            the arrangement set, and what it replaces where you last adventured
hbell <zone>     what each of the sixteen arrangements replaces in that zone
```

A zone is a name, matched as loosely as anywhere in KoLmafia, or its snarfblat:
`hbell pantry` and `hbell 113` are the same zone.

Both answers are an HTML table, as mafia's own `banishes` and `absorptions`
print theirs; the gCLI's font is proportional, so padded columns line up only
in the session log. Each row carries its combat buff beside its monster — the
same four bells pick both — and the one you have set is bold.

The replacement is KoLmafia's `hells_bells_demon_replacement()`, and the
arrangement is its `hellsBellChoirBells`. This command computes neither.

## How the bells read

The seven bells are a number: bell 1 is 64 down to bell 7 is 1, a raised bell
counting. That is what the page posts as `bells` and carries as `data-value`.

- **Bells 1-4**, the number over 8, pick the combat buff.
- **Bells 5-7**, the remainder, pick the cenobite — monster id `2546` plus the
  remainder, picture `cenobite<remainder>.gif`.

Bells 1-4 also pick *which* monster in a zone is replaced: by position in that
zone's monsters sorted on the MD5 of `hellsbells:<zone id>:<monster id>`. Under
sixteen replaceable monsters the arrangements repeat, so a target usually
offers a choice of buff; over sixteen, the rest cannot be reached.

Up to 66 replacements a day. In a run the bells move once every 30 turns
(`data-stuck`); in aftercore, freely.

## Data

`data/hellsbells_base.txt` (16 rows, 2 columns) and `data/hellsbells_demons.txt`
(8 rows, 5 columns) are the wiki's, from
[the workshed's page](https://wiki.kingdomofloathing.com/Hell%27s_Bell_Choir_%28Your_Workshed%29).
Nothing in them is a guess. A `#` in a note is a count the page fills in; only
the tremolo row has one. Chord names live in the page's own `HB.names`.

Ours: `hellsBellsRelayChord` (0-127) and `hellsBellsRelayChordName`, neither
prefixed `_`, since an arrangement survives rollover. Read but not written:
`hellsBellChoirBells`, `_vibratingDemonsDefeated`,
`_hellsBellChoirDemonsDefeated`, `lastAdventure`.

## Tests

`tools/dev-install.sh` copies `relay/`, `scripts/`, `data/` and the fixture
into KoLmafia — set `KOLMAFIA_ROOT` if yours is not the macOS default — after
which the gCLI runs:

```
hellsbells.test.ash
```

```
hbell.test.ash
```

The first checks the page against `testdata/bell_choir.html`, a copy of the
real one; the second checks the command against KoLmafia's replacement
function, pinning invariants rather than monster names, which change when KoL
adds a monster. `python3 .github/check.py` covers imports, ASH symbols and
reserved words, the page's script, the dependency and both data files.

No `manifest.json`, deliberately: KoLmafia installs `relay/`, `scripts/` and
`data/` and ignores the rest.

## License

[0BSD](LICENSE). Use it for anything, with or without attribution.
`testdata/bell_choir.html` is a captured Kingdom of Loathing page, and the
item, monster and zone names throughout are Asymmetric Publications'.
