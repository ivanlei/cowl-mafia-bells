// Checks the hbell command's lines against KoLmafia's own replacement
// function.  The monsters themselves are not pinned: combats.txt changes when
// KoL adds a monster to a zone, and a pinned list would go red for that rather
// than for anything here being wrong.  What is pinned are the invariants --
// sixteen rows, one marked, the distinct count, and that bells 5-7 change
// nothing.

import <hbell_lines.ash>;

int hbell_failures = 0;

// split_string takes a regex, so a needle here is a pattern and a parenthesis
// in it has to be escaped.  Java drops a trailing empty field, so a needle at
// the very end of the haystack would count one short without the space.
int occurrences(string haystack, string needle) {
	return count((haystack + " ").split_string(needle)) - 1;
}

void check(boolean ok, string what) {
	if (ok) {
		print("  ok   " + what);
	} else {
		print("  FAIL " + what, "red");
		hbell_failures = hbell_failures + 1;
	}
}

// Nothing here reads or writes a preference: hbell_lines.ash takes the
// arrangement and the name as arguments, which is what lets these checks mean
// something without a logged-in user to hold a user-scoped preference.
void main() {
	// --- the binary helpers ---
	check(hbellValue("0000") == 0, "0000 is 0");
	check(hbellValue("1111") == 15, "1111 is 15");
	check(hbellValue("0110") == 6, "0110 is 6");
	check(hbellValue("1010") == 10, "1010 is 10");
	check(hbellValue("1111111") == 127, "all seven bells is 127");
	check(hbellValue("") == 0, "no bells at all is 0");
	boolean roundTrip = true;
	for n from 0 to 15 {
		if (hbellFour(n).length() != 4 || hbellValue(hbellFour(n)) != n) roundTrip = false;
	}
	check(roundTrip, "every number from 0 to 15 survives four bells and back");
	check(hbellFour(6) == "0110", "6 draws as 0110");

	check(hbellTrim("  x  ") == "x", "spaces come off both ends");
	check(hbellTrim("") == "", "an empty argument stays empty");
	check(hbellTrim("a b") == "a b", "a space inside is kept");

	// --- what counts as an arrangement ---
	check(hbellBells("0110010") == "0110010", "seven bits are an arrangement");
	check(hbellBells("0000000") == "0000000", "and so is silence");
	check(hbellBells("") == "0000000", "a cleared preference reads as silence");
	check(hbellBells("nonsense") == "0000000", "and so does one that is not bits");
	check(hbellBells("01100100") == "0000000", "eight characters are not an arrangement");
	check(hbellBells("011001") == "0000000", "nor are six");
	check(hbellBells("0110012") == "0000000", "nor seven with a digit that is not a bell");

	// --- naming a zone ---
	location pantry = $location[The Haunted Pantry];
	check(hbellZone(pantry.id) == pantry, "a snarfblat finds its zone");
	check(hbellZone("haunted pantry") == pantry, "so does a name");
	check(hbellZone("  haunted pantry  ") == pantry, "spaces around a name do not matter");
	check(hbellZone("zzzznope") == $location[none], "nonsense finds nothing");
	check(hbellZone("") == $location[none], "and so does nothing at all");

	// --- the table ---
	string table = hbellTableHtml(pantry, "0110000");
	check(occurrences(table, "<table") == 1, "one table");
	check(occurrences(table, "</table>") == 1, "and it is closed");
	// A heading row and the sixteen arrangements.
	check(occurrences(table, "<tr>") == 17, "a heading row and sixteen arrangements");
	check(occurrences(table, "</tr>") == 17, "each of them closed");
	// <td matches a plain cell and a bold one alike, where <td> would miss the
	// bold ones and <td> plus <td><b> would count them twice.
	check(occurrences(table, "<td") == 48, "three cells to a row");
	check(occurrences(table, "<th>") == 3, "three column headings");
	// A newline inside a table becomes a <br>, which a table cannot hold.
	check(table.index_of("\n") < 0 || table.index_of("\n") > table.index_of("<table"),
		"no newline sits inside the table");
	check(occurrences(table, " \\(set\\)") == 1, "exactly one arrangement is marked as set");
	check(occurrences(table, "<b>") == 3, "and its three cells are the only bold ones");
	check(table.contains_text("<td><b>0110 (set)</b></td>"), "the marked one is 0110");
	check(table.contains_text("zone " + pantry.id), "the words above name the zone");
	check(table.contains_text("Bells 5-7"), "and say the last three make no difference");
	boolean everyRow = true;
	for n from 0 to 15 {
		if (!table.contains_text(hbellFour(n))) everyRow = false;
	}
	check(everyRow, "every arrangement appears");

	// The last three bells are read by nothing in the table.
	check(table == hbellTableHtml(pantry, "0110111"),
		"the cenobite does not change which monster is replaced");
	// The first four move the marker.
	string silent = hbellTableHtml(pantry, "0000000");
	check(silent.contains_text("<td><b>0000 (set)</b></td>"), "0000 marks the first row");
	check(occurrences(silent, " \\(set\\)") == 1, "and only that one");
	string loud = hbellTableHtml(pantry, "1111000");
	check(loud.contains_text("<td><b>1111 (set)</b></td>"), "1111 marks the last row");

	// --- every monster the table names is in a cell of its own ---
	boolean celled = true;
	for n from 0 to 15 {
		monster m = hells_bells_demon_replacement(pantry, hbellFour(n) + "000");
		if (!table.contains_text("<td>" + m.to_string().entity_encode() + "</td>")
			&& !table.contains_text("<td><b>" + m.to_string().entity_encode() + "</b></td>")) {
			celled = false;
		}
	}
	check(celled, "every monster sits in a cell of its own");

	// --- what the replacements themselves look like ---
	boolean named = true;
	int [string] seen;
	for n from 0 to 15 {
		monster m = hells_bells_demon_replacement(pantry, hbellFour(n) + "000");
		if (m == $monster[none]) named = false;
		seen[m.to_string()] = seen[m.to_string()] + 1;
	}
	check(named, "every arrangement replaces some monster");
	check(count(seen) > 0 && count(seen) <= 16, "and names between one and sixteen of them");
	// Below sixteen the list cycles, which is what lets a target offer a choice
	// of buff.  Check the period rather than the names.
	if (count(seen) < 16) {
		boolean cycles = true;
		for n from 0 to 15 - count(seen) {
			if (hells_bells_demon_replacement(pantry, hbellFour(n) + "000")
				!= hells_bells_demon_replacement(pantry, hbellFour(n + count(seen)) + "000")) cycles = false;
		}
		check(cycles, "the arrangements cycle with the number of targets");
		check(table.contains_text("arrangements repeat"), "and the heading says so");
	} else {
		check(table.contains_text("cannot reach the rest"),
			"a zone of sixteen or more says the rest are unreachable");
	}

	// A zone with more monsters than the sixteen positions reach.
	string big = hbellTableHtml($location[The Hole in the Sky], "0000000");
	int [string] bigSeen;
	for n from 0 to 15 {
		bigSeen[hells_bells_demon_replacement($location[The Hole in the Sky],
			hbellFour(n) + "000").to_string()] = 1;
	}
	check(count(bigSeen) == 16, "a large zone fills all sixteen positions");
	check(big.contains_text("cannot reach the rest"), "and its heading says the rest are out of reach");

	// --- the reading of what is set ---
	string now = hbellNowHtml("0110010", "", pantry, 3);
	check(now.contains_text("vibrating demon"), "the cenobite is named");
	check(!now.contains_text(hbDemonFacts()[2].note), "and nothing but named");
	check(now.contains_text("cenobite2.gif"), "with its own picture beside it");
	// balanceTags closes every tag it is not told to leave alone, and the only
	// one it leaves alone is br.
	check(occurrences(now, "</img>") == 1, "the picture is closed, for the tag balancer");
	check(now.contains_text("height=20"), "sized to the height of a line");
	check(occurrences(now, "<img") == 1, "and it is the only picture");
	check(now.index_of("<img") < now.index_of("vibrating demon"),
		"the picture comes before the name");
	check(now.contains_text("restore 10 MP"), "and the combat buff");
	check(now.contains_text("3/66 fights"), "and the day's count as a fraction");
	// The chord name reaches us as HTML already, so it must not be encoded twice.
	check(hbellNowHtml("0110010", "A&#9837;", pantry, 3).contains_text("A&#9837;"),
		"a flat in the chord name stays a flat");
	check(!hbellNowHtml("0110010", "A&#9837;", pantry, 3).contains_text("&amp;#9837;"),
		"rather than being escaped into its own source");
	check(now.contains_text("replacing"), "and the monster it replaces");

	string quiet = hbellNowHtml("0110000", "", pantry, 0);
	check(quiet.contains_text("no monster is being replaced"),
		"with no cenobite set, nothing is replaced");
	check(!quiet.contains_text("replacing"), "and no monster is named");
	check(!quiet.contains_text("<img"), "and there is no picture");

	string nowhere = hbellNowHtml("0110010", "", $location[none], 0);
	check(nowhere.contains_text("not known"), "with no zone, the zone is not known");
	check(!nowhere.contains_text("replacing"), "and no monster is named");

	// The name is the relay page's, and only for the arrangement it recorded.
	// 0110010 is 50, so that is the only arrangement that recording names.
	check(hbellChordName("0110010", "50", "a chord") == "a chord",
		"the recorded arrangement is named");
	check(hbellChordName("0110011", "50", "a chord") == "",
		"another arrangement is not");
	check(hbellChordName("0110010", "", "") == "", "nothing recorded names nothing");
	check(hbellNowHtml("0110010", "a chord", pantry, 0).contains_text("a chord"),
		"and the name reaches the heading");
	check(!hbellNowHtml("0110010", "", pantry, 0).contains_text("&mdash;"),
		"with no name the heading stops at the bells");

	if (hbell_failures == 0) {
		print("hbell: all checks passed", "green");
	} else {
		print("hbell: " + hbell_failures + " failed", "red");
	}
}
