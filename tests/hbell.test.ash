// Checks the hbell command's lines against KoLmafia's own replacement
// function.  The monsters themselves are not pinned: combats.txt changes when
// KoL adds a monster to a zone, and a pinned list would go red for that rather
// than for anything here being wrong.  What is pinned are the invariants --
// sixteen rows, one marked, the distinct count, and that bells 5-7 change
// nothing.

import <hbell_lines.ash>;

int hbell_failures = 0;

void check(boolean ok, string what) {
	if (ok) {
		print("  ok   " + what);
	} else {
		print("  FAIL " + what, "red");
		hbell_failures = hbell_failures + 1;
	}
}

boolean sameLines(string [int] a, string [int] b) {
	if (count(a) != count(b)) return false;
	foreach i, line in a {
		if (!(b contains i) || b[i] != line) return false;
	}
	return true;
}

string joined(string [int] lines) {
	buffer out;
	foreach i, line in lines {
		out.append(line);
		out.append("\n");
	}
	return out.to_string();
}

int marked(string [int] lines) {
	return count(joined(lines).split_string("<- set now")) - 1;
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

	check(hbellPad("ab", 5) == "ab   ", "a short string is padded");
	check(hbellPad("abcdef", 3) == "abcdef", "a long one is left alone");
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
	string [int] table = hbellTableLines(pantry, "0110000");
	// Two lines of heading, a blank, a column heading, then the sixteen rows.
	check(count(table) == 20, "the table is four lines of heading and sixteen rows");
	check(marked(table) == 1, "exactly one row is marked as set");
	check(table[4 + 6].contains_text("<- set now"), "and it is the row for 0110");
	check(table[0].contains_text("zone " + pantry.id), "the heading names the zone");
	check(table[1].contains_text("Bells 5-7"), "and says the last three make no difference");
	boolean everyRow = true;
	for n from 0 to 15 {
		if (!table[4 + n].contains_text(hbellFour(n))) everyRow = false;
	}
	check(everyRow, "every arrangement has its own row, in order");

	// The last three bells are read by nothing in the table.
	check(sameLines(table, hbellTableLines(pantry, "0110111")),
		"the cenobite does not change which monster is replaced");
	// The first four move the marker.
	string [int] silent = hbellTableLines(pantry, "0000000");
	check(silent[4].contains_text("<- set now"), "0000 marks the first row");
	check(marked(silent) == 1, "and only that one");
	string [int] loud = hbellTableLines(pantry, "1111000");
	check(loud[4 + 15].contains_text("<- set now"), "1111 marks the last row");

	// --- the columns line up, which a fixed width did not manage ---
	string [int] facts = hbBaseFacts();
	int width = hbellBuffWidth(facts);
	boolean fits = true;
	foreach n, bonus in facts {
		if (bonus.length() >= width) fits = false;
	}
	check(fits, "every bonus is narrower than the column it sits in");
	check(width > "after a fight".length(), "and so is the column heading");
	int at = -1;
	boolean aligned = true;
	for n from 0 to 15 {
		monster m = hells_bells_demon_replacement(pantry, hbellFour(n) + "000");
		int here = table[4 + n].index_of(m.to_string());
		if (here < 0) aligned = false;
		if (at < 0) at = here;
		if (here != at) aligned = false;
	}
	check(aligned, "the monster starts in the same column on every row");
	check(at > 0 && table[4].substring(at - 1, at) == " ",
		"with a space before it rather than butted onto the bonus");

	boolean labelled = true;
	foreach i, line in hbellNowLines("0110010", "", pantry, 3) {
		// The first line is the arrangement, not a labelled one.
		if (i == 0) continue;
		if (line.length() <= HBELL_LABEL_WIDTH
			|| line.substring(HBELL_LABEL_WIDTH - 1, HBELL_LABEL_WIDTH) != " "
			|| line.substring(HBELL_LABEL_WIDTH, HBELL_LABEL_WIDTH + 1) == " ") labelled = false;
	}
	check(labelled, "every labelled line starts its value in the same column");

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
		check(table[0].contains_text("arrangements repeat"), "and the heading says so");
	} else {
		check(table[0].contains_text("cannot reach the rest"),
			"a zone of sixteen or more says the rest are unreachable");
	}

	// A zone with more monsters than the sixteen positions reach.
	string [int] big = hbellTableLines($location[The Hole in the Sky], "0000000");
	int [string] bigSeen;
	for n from 0 to 15 {
		bigSeen[hells_bells_demon_replacement($location[The Hole in the Sky],
			hbellFour(n) + "000").to_string()] = 1;
	}
	check(count(bigSeen) == 16, "a large zone fills all sixteen positions");
	check(big[0].contains_text("cannot reach the rest"), "and its heading says the rest are out of reach");

	// --- the reading of what is set ---
	string [int] now = hbellNowLines("0110010", "", pantry, 3);
	check(joined(now).contains_text("vibrating demon"), "the cenobite is named");
	check(joined(now).contains_text("restore 10 MP"), "and the bonus after a fight");
	check(joined(now).contains_text("replacing"), "and the monster it replaces");
	check(joined(now).contains_text("3 cenobites defeated"), "and the day's count");
	check(joined(now).contains_text("about 66"), "against the wiki's figure");

	string [int] quiet = hbellNowLines("0110000", "", pantry, 0);
	check(joined(quiet).contains_text("no monster is being replaced"),
		"with no cenobite set, nothing is replaced");
	check(!joined(quiet).contains_text("replacing"), "and no monster is named");

	string [int] nowhere = hbellNowLines("0110010", "", $location[none], 0);
	check(joined(nowhere).contains_text("not known"), "with no zone, the zone is not known");
	check(!joined(nowhere).contains_text("replacing"), "and no monster is named");

	// The name is the relay page's, and only for the arrangement it recorded.
	// 0110010 is 50, so that is the only arrangement that recording names.
	check(hbellChordName("0110010", "50", "a chord") == "a chord",
		"the recorded arrangement is named");
	check(hbellChordName("0110011", "50", "a chord") == "",
		"another arrangement is not");
	check(hbellChordName("0110010", "", "") == "", "nothing recorded names nothing");
	check(joined(hbellNowLines("0110010", "a chord", pantry, 0)).contains_text("a chord"),
		"and the name reaches the first line");
	check(!hbellNowLines("0110010", "", pantry, 0)[0].contains_text(" -- "),
		"with no name the first line stops at the bells");

	if (hbell_failures == 0) {
		print("hbell: all checks passed", "green");
	} else {
		print("hbell: " + hbell_failures + " failed", "red");
	}
}
