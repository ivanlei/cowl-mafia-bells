// hbell.ash -- the gCLI command.
//
//   hbell          the arrangement set, and what it replaces where you last adventured
//   hbell <zone>   what each of the sixteen arrangements replaces in that zone
//
// A zone is a name, matched loosely, or its snarfblat.  Install puts this in
// scripts/, so KoLmafia takes `hbell ...` as a call to it.  The lines
// themselves are in hbell_lines.ash, which has no main and so can be imported
// by a test.

import <hbell_lines.ash>;

// VARARGS, so that a bare `hbell` is a legal call.  With `void main(string
// rest)` KoLmafia has no value for the parameter and asks for one with a
// modal dialog, which for a command whose main use takes no argument would be
// every time.
void main(string ... words) {
	string rest = (count(words) > 0 ? words[0] : "").hbellTrim();

	if (my_name() != "" && get_workshed() != $item[Hell's Bell Choir]) {
		print("hbell: no Hell's Bell Choir in your workshed -- this is what it would do.");
	}

	string bells = hbellBells(get_property("hellsBellChoirBells"));
	string [int] lines;
	if (rest == "") {
		lines = hbellNowLines(bells,
			hbellChordName(bells, get_property("hellsBellsRelayChord"),
				get_property("hellsBellsRelayChordName")),
			get_property("lastAdventure").to_location(),
			get_property("_hellsBellChoirDemonsDefeated").to_int());
	} else {
		location where = rest.hbellZone();
		if (where == $location[none]) {
			print("hbell: no zone matches \"" + rest + "\" -- give a name or a snarfblat.", "red");
			return;
		}
		lines = hbellTableLines(where, bells);
	}
	foreach i, line in lines {
		print(line);
	}
}
