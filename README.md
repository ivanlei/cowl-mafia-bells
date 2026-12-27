# cowl-mafia-bells

For the [Hell's Bell Choir](https://wiki.kingdomofloathing.com/Hell%27s_Bell_Choir):
a relay override showing what every arrangement of the bells does, and an
`hbell` gCLI command for which monster each one replaces.

## Install

In KoLmafia's gCLI:

```
git checkout ivanlei/cowl-mafia-bells
```

## The page

Under KoL's own buttons, a line for the arrangement — chord name, combat buff,
cenobite. It reads `Set:` for the arrangement in force and `Not set yet:` for
one you have clicked but not locked in, and a stuck line when the bells will
not move. Then two tabs.

**Set the Bells**

- **Bells 1-4**, sixteen rows: bells, chord name, combat buff.
- **Bells 5-7**, eight rows: bells, the cenobite's picture and name, the word
  it adds to the chord, what it gives. The tremolo row counts down the
  vibrating demon's seven free fights.

**Replacements** — type a zone into the box and see which monster each of the
sixteen bells-1-4 arrangements replaces there, the same answer `hbell <zone>`
prints. It opens on the zone you last adventured in.

Clicking a bell re-marks the tables. Clicking a row on any tab sets that half
of the arrangement and leaves the other half alone. Nothing is locked in until
you press the button.

## The `hbell` command

```
hbell            the arrangement set, and what it replaces where you last adventured
hbell <zone>     what each of the sixteen arrangements replaces in that zone
```

A zone is a name, matched as loosely as anywhere in KoLmafia, or its snarfblat:
`hbell pantry` and `hbell 113` are the same zone. Each row shows its combat
buff beside its monster, and the arrangement you have set is bold.

## How the bells read

The seven bells are a number: bell 1 is 64 down to bell 7 is 1, a raised bell
counting.

- **Bells 1-4**, the number over 8, pick the combat buff.
- **Bells 5-7**, the remainder, pick the cenobite — monster id `2546` plus the
  remainder.

Bells 1-4 also pick *which* monster in a zone is replaced, so a target cannot
be chosen without taking its buff. Under sixteen replaceable monsters the
arrangements repeat and a target usually offers a choice of buff; over sixteen,
the rest cannot be reached at all.

Up to 66 replacements a day. In a run the bells move once every 30 turns; in
aftercore, freely.

## Preferences

- `hellsBellsRelayChord` — the arrangement, 0-127
- `hellsBellsRelayChordName` — the name KoL gave it

## Working on it

`data/hellsbells_base.txt` and `data/hellsbells_demons.txt` hold what each half
of the bells does, from
[the wiki](https://wiki.kingdomofloathing.com/Hell%27s_Bell_Choir_%28Your_Workshed%29).

`tools/dev-install.sh` copies the scripts, data and fixture into KoLmafia; set
`KOLMAFIA_ROOT` if yours is not the macOS default. Then, in the gCLI:

```
hellsbells.test.ash
```

```
hbell.test.ash
```

`python3 .github/check.py` checks the rest.

## License

[0BSD](LICENSE). Use it for anything, with or without attribution.
`testdata/bell_choir.html` is a captured Kingdom of Loathing page, and the
item, monster and zone names throughout are Asymmetric Publications'.
