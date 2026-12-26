# cowl-mafia-bells

A relay override for the [Hell's Bell Choir](https://wiki.kingdomofloathing.com/Hell%27s_Bell_Choir)'s
workshed choice, which adds a table of what each arrangement of the bells does
and marks the one you have set.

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

## Playing Jingle Bells

A **Play Jingle Bells** button, which rings the chorus on the bells and swings
them as it goes. It costs nothing: all of the choir's sound is made in the
browser, so the button posts nothing, spends no turn, and works while the bells
are stuck.

The seven bells are G, A&#9837;, B&#9837;, C, D&#9837;, E&#9837; and F &mdash;
`HB.tuning` on the page says so, 196 Hz being G3. That is the A&#9837; major
scale with the G below it, and the chorus of Jingle Bells needs five notes,
do to sol. Only one bell has those five above it, so the key is not a choice
anyone made: the tune lands on bells 2 to 6, and `relay/hbtune.js` works that
out from `HB.tuning` rather than naming bells, so a retune follows.

The verse cannot be played and is not in the file. It wants sol and la below
the tonic &mdash; E&#9837;3 and F3 &mdash; and the lowest bell is G3. Its range
is a twelfth and the choir spans a minor seventh.

The player is its own Web Audio voice rather than a run of clicks on KoL's
bells: a click on a raised bell makes no sound, a click on a resting one moves
what `Lock in` would submit, and when the bells are stuck a click makes no sound
at all. It takes the tuning, partials, decay and twiddles from `HB` so it
sounds like the page, shortens the decay so the melody is legible, and mixes
above the choir's own chord, which goes on chiming underneath. KoL's mute
silences it, and the bells still move.

Clicking a bell, or the big eye, re-marks both tables and rewrites the line
above them, so the block always describes the arrangement on the altar rather
than the one you arrived with.

Clicking a row sets that half of the arrangement and leaves the other half
alone. It does so by clicking KoL's own bell buttons, so the bells rise and
ring exactly as if you had moved them yourself, and the bells refuse to move
when the page says they are stuck.

The script submits nothing. An arrangement is not locked in until you press
the button.

## How the bells read

The seven bells are a number: bell 1 is 64, bell 2 is 32, down to bell 7 is 1,
and a raised bell counts. That number is what the page posts as `bells`, and it
is `data-value` on the page before you touch anything.

Bells 1-4 are that number divided by 8 and pick the bonus after a fight. Bells
5-7 are the remainder and pick the cenobite, whose monster id is `2546` plus
the remainder and whose picture is `cenobite<remainder>.gif`.

## The facts

**These are not the wiki's.** The choir was released on 2026-12-01 and the wiki
has a stub for it and nothing else; KoLmafia has no support for the choice
either. What the two data files say comes from play, worked out in
[this spreadsheet](https://docs.google.com/spreadsheets/d/1246LyTtltmoHxFrWTdNBViADrou-nqW4xrSPz62Rehc/edit).
Read a row as somebody's observation rather than a settled fact, and correct it
when you know better.

`data/hellsbells_base.txt` and `data/hellsbells_demons.txt` hold what each half
does, a row a number. Edit them as the wiki learns more: the checker asks only
that the rows are complete, that the columns are there, and that each cenobite
has a monster id of its own.

They do not hold the chord names. Those are read out of the `HB.names` array
the page itself carries, so there is one copy of each name and it is KoL's.

Three entries are not yet known: the attentive demon's effect, whether
sympathetic G really gives familiar experience, and the monster names for the
knife-faced and collector demons, which follow the pattern of the five that
have been met. As released the ids run 2547 to 2553, the seven after the last
monster KoLmafia knew.

## Preferences

- `hellsBellsRelayChord` - the arrangement, 0-127
- `hellsBellsRelayChordName` - the name KoL gave it

Neither starts with `_`, because the arrangement survives rollover.

## Tests

`node tests/hbtune.test.js` checks the tune: sixteen bars of four beats, the
chorus as the source writes it, and that A&#9837; is the only key KoL's tuning
can play it in.

`tests/hellsbells.test.ash` checks the block against `testdata/bell_choir.html`,
a copy of the real page. `tools/dev-install.sh` copies the scripts, the data
files and that fixture into KoLmafia, after which the test runs from the gCLI:

```
hellsbells.test.ash
```

Set `KOLMAFIA_ROOT` if your mafia folder is not the macOS default.

`python3 .github/check.py` is the rest: imports, ASH symbols and reserved
words, the script the page carries, every `.js` file and that the ASH and
`relay/` agree on its name, the node suites above, the dependency, and both
data files.

There is no `manifest.json`, and there should not be. KoLmafia installs
`relay/` and `data/` and ignores `tests/`, `testdata/`, `tools/` and
`.github/`, which is what we want.

## License

[0BSD](LICENSE). Use it for anything, with or without attribution.

That covers the files here that are ours. `testdata/bell_choir.html` is a
captured Kingdom of Loathing page, kept so the tests have something real to run
against, and the item, monster and zone names throughout are Asymmetric
Publications'.
