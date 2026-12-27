# cowl-mafia-bells

A relay override for the [Hell's Bell Choir](https://wiki.kingdomofloathing.com/Hell%27s_Bell_Choir)'s
workshed choice, which adds a table of what each arrangement of the bells does
and marks the one you have set, and an `hbell` gCLI command for which monster
each arrangement replaces.

## Installation

In KoLmafia's gCLI:

```
git checkout ivanlei/cowl-mafia-bells
```

KoLmafia installs [Ezandora's Choice-Override](https://github.com/Ezandora/Choice-Override)
alongside it (see `dependencies.txt`), which is the library that lets several
scripts decorate choice adventures without colliding.

## What it adds

A block below KoL's own buttons:

- **One line for what is set**: the chord's name, the bonus you get after a
  fight, and the cenobite that will turn up in your zones.
- **Bells 1-4**, sixteen rows: the bells drawn raised or resting, the chord's
  name, and the bonus after a fight.
- **Bells 5-7**, eight rows: the bells, the cenobite's picture and name, the
  word it adds to the chord, and what it does.
- A line saying the bells are stuck, when the page says they are.

Clicking a bell, or the big eye, re-marks both tables and rewrites the line
above them, so the block always describes the arrangement on the altar rather
than the one you arrived with.

Clicking a row sets that half of the arrangement and leaves the other half
alone. It does so by clicking KoL's own bell buttons, so the bells rise and
ring exactly as if you had moved them yourself, and the bells refuse to move
when the page says they are stuck.

The script submits nothing. An arrangement is not locked in until you press
the button.

## The `hbell` command

The relay page covers the altar. The command covers the other half of what
bells 1-4 do: which monster in a zone the cenobite replaces.

```
hbell            the arrangement set, and what it replaces where you last adventured
hbell <zone>     what each of the sixteen arrangements replaces in that zone
```

A zone is a name, matched as loosely as anywhere else in KoLmafia, or its
snarfblat, so `hbell pantry` and `hbell 113` are the same zone.

Both answers come out as an HTML table, the way mafia's own `banishes`,
`accordions` and `absorptions` print theirs. The gCLI is an HTML pane in a
proportional font, so a column reached by padding with spaces lines up in the
session log and nowhere a reader is looking.

The table puts the bonus after a fight beside the monster, because the same
four bells pick both: a row cannot be had for its target without taking its
bonus, and the one you have set is the bold row. The words above it say how
many of the zone's monsters can be replaced at all -- below sixteen the
arrangements repeat, so a target usually offers a choice of bonus, and at
sixteen a zone with more monsters than that cannot reach the rest.

KoLmafia computes the replacement itself, through
`hells_bells_demon_replacement()`, so the command does no hashing and keeps no
list of monsters. It reads the arrangement from mafia's own
`hellsBellChoirBells`, which the choice page, the `/hellsbells` chat command
and mafia's `hellsbells` command all keep current.

## How the bells read

The seven bells are a number: bell 1 is 64, bell 2 is 32, down to bell 7 is 1,
and a raised bell counts. That number is what the page posts as `bells`, and it
is `data-value` on the page before you touch anything.

Bells 1-4 are that number divided by 8 and pick the bonus after a fight. Bells
5-7 are the remainder and pick the cenobite, whose monster id is `2546` plus
the remainder and whose picture is `cenobite<remainder>.gif`.

Bells 1-4 do a second thing: they also pick *which* monster in a zone the
cenobite replaces, by position in the zone's monsters sorted on the MD5 of
`hellsbells:<zone id>:<monster id>`, which is what `hbell` reports. The choir
replaces up to 66 monsters a day.

The bells can only be rearranged once every 30 turns in a run, which is what
the page's `data-stuck` says and what the stuck line reports. In aftercore they
move as often as you like.

## The facts

Both tables are the wiki's, from its page for
[the workshed](https://wiki.kingdomofloathing.com/Hell%27s_Bell_Choir_%28Your_Workshed%29),
and agree with KoLmafia's own data files, which now carry the seven cenobites,
their drops and the two effects. Nothing here is a guess.

`data/hellsbells_base.txt` and `data/hellsbells_demons.txt` hold what each half
does, a row a number. Edit them as the wiki learns more: the checker asks only
that the rows are complete, that the columns are there, and that each cenobite
has a monster id of its own.

They do not hold the chord names. Those are read out of the `HB.names` array
the page itself carries, so there is one copy of each name and it is KoL's.

The cenobites are monster ids 2547 to 2553 with pictures `cenobite1.gif` to
`cenobite7.gif`. Six of the seven scale to a cap of 250; the knife-faced demon
caps at 10,000.

## Preferences

- `hellsBellsRelayChord` - the arrangement, 0-127
- `hellsBellsRelayChordName` - the name KoL gave it

Neither starts with `_`, because the arrangement survives rollover.

## Tests

`tests/hellsbells.test.ash` checks the block against `testdata/bell_choir.html`,
a copy of the real page. `tests/hbell.test.ash` checks the command's lines
against KoLmafia's own replacement function; it pins the invariants rather than
the monsters, since a zone's monster list changes when KoL adds one.
`tools/dev-install.sh` copies the scripts, the data files and that fixture into
KoLmafia, after which both tests run from the gCLI:

```
hellsbells.test.ash
```

```
hbell.test.ash
```

Set `KOLMAFIA_ROOT` if your mafia folder is not the macOS default.

`python3 .github/check.py` is the rest: imports, ASH symbols and reserved
words, the script the page carries, the dependency, and both data files.

There is no `manifest.json`, and there should not be. KoLmafia installs
`relay/`, `scripts/` and `data/` and ignores `tests/`, `testdata/`, `tools/`
and `.github/`, which is what we want.

## License

[0BSD](LICENSE). Use it for anything, with or without attribution.

That covers the files here that are ours. `testdata/bell_choir.html` is a
captured Kingdom of Loathing page, kept so the tests have something real to run
against, and the item, monster and zone names throughout are Asymmetric
Publications'.
