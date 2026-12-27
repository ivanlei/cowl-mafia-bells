// Checks the Hell's Bell Choir tables against a copy of the real choice page.
// tools/dev-install.sh puts that page in KoLmafia's data folder.

import "relay/hellsbells.ash";

int hb_failures = 0;

void check(boolean ok, string what) {
	if (ok) {
		print("  ok   " + what);
	} else {
		print("  FAIL " + what, "red");
		hb_failures = hb_failures + 1;
	}
}

// split_string takes a regex, so a needle here must have no metacharacters.
int occurrences(string haystack, string needle) {
	return count(haystack.split_string(needle)) - 1;
}

void main() {
	string wasChord = get_property("hellsBellsRelayChord");
	string wasName = get_property("hellsBellsRelayChordName");

	string page = file_to_buffer("hellsbells_fixture.html").to_string();
	check(page.length() > 1000, "the fixture loaded");

	check(page.hbValue() == 8, "the arrangement reads 8");
	check(!page.hbStuck(), "the bells are not stuck");

	string [int] names = page.hbChordNames();
	check(count(names) == 128, "KoL named all 128 arrangements");
	check(names.hbName(0) == "silence", "0 is silence");
	check(names.hbName(8) == "veiny C", "8 is veiny C");
	check(names.hbName(127) == "irredeemable anticipatory G", "127 is irredeemable anticipatory G");

	string [int] base = hbBaseFacts();
	check(count(base) == 16, "the base file has 16 rows");
	check(base[1] == "+1-3 muscle substats", "base 1 is the muscle substats");
	check(base[9] == "+1 familiar experience", "base 9 is familiar experience");

	hb_demon [int] demons = hbDemonFacts();
	check(count(demons) == 8, "the demon file has 8 rows");
	check(demons[0].monster == "none", "0 brings no cenobite");
	check(demons[7].note == "drops black sunglasses case",
		"the attentive demon drops a black sunglasses case");
	// The vibrating demon's row counts down, so its note is the one that is
	// not finished until the page fills the # in.
	check(demons[2].note.contains_text("#"), "the tremolo note carries a count");
	check(hbNote(demons[2]).contains_text("/7 free fights remaining")
		&& !hbNote(demons[2]).contains_text("#"), "which hbNote fills in");
	check(hbNote(demons[4]) == "drops booze", "a note with no count is left alone");

	// Nothing is set until Lock in submits the choice, so the line carries both
	// words and the script picks between them.
	string line = hbNowLine(46, "A flat unnatural", base, demons);
	check(line.contains_text('data-set="Set"'), "the line knows the word for what is set");
	check(line.contains_text('data-draft="Not set yet"'), "and the word for what is not");
	check(line.contains_text('>Set</span>:'), "and opens on Set, the page having just arrived");
	check(demons[0].monsterid == 0, "row 0 names no monster");
	boolean ids = true;
	int [int] seen;
	for n from 1 to 7 {
		if (demons[n].monsterid <= 0 || (seen contains demons[n].monsterid)) ids = false;
		seen[demons[n].monsterid] = n;
	}
	check(ids, "every cenobite has a monster id of its own");
	boolean settled = true;
	foreach n, bonus in base {
		if (bonus.contains_text("?")) settled = false;
	}
	foreach n, d in demons {
		if (d.note.contains_text("?")) settled = false;
	}
	check(settled, "no row is still a guess");

	check(hbBells(8, 4) == "&#9679;&#9675;&#9675;&#9675;", "base 8 raises bell 1");
	check(hbBells(1, 3) == "&#9675;&#9675;&#9679;", "modifier 1 raises bell 7");
	check(hbBells(1, 1) == "&#9679;", "one raised bell on its own");
	check(hbBells(0, 1) == "&#9675;", "one resting bell on its own");
	check(hbBells(1, 0) == "", "no bells at all draws nothing");

	string facts = page.hbFacts();
	check(facts.contains_text("veiny C"), "the block names the arrangement");
	check(facts.contains_text("+1-3 muscle substats"), "the block gives the bonus");
	check(facts.contains_text("no cenobite"), "the block says no cenobite is set");
	check(occurrences(facts, "<tr") == 26, "16 base rows, 8 demon rows and 2 headings");
	check(occurrences(facts, "class=\"hbon\"") == 2, "one marked row in each table");
	check(facts.contains_text("data-base=\"1\""), "the base rows carry their number");
	check(facts.contains_text("data-demon=\"7\""), "the demon rows carry their number");
	check(facts.contains_text("hbnowname"), "the line above the tables can be rewritten");
	check(facts.contains_text("MutationObserver"), "a bell click re-marks the tables");
	check(facts.contains_text("cursor: pointer"), "the rows look clickable");
	check(facts.contains_text("table-layout: fixed"), "the columns cannot move");
	check(facts.contains_text("#hbsave { line-height"), "a flat sign cannot grow the button");
	check(occurrences(facts, "<colgroup>") == 2, "both tables fix their widths");
	check(occurrences(facts, "click a row to ring it") == 2, "both tables say so");
	check(facts.contains_text("bells[at].click()"), "a row click rings KoL's own bells");
	boolean pictures = true;
	for n from 1 to 7 {
		if (!facts.contains_text("cenobite" + n + ".gif")) pictures = false;
	}
	check(pictures, "every cenobite has its picture");
	check(!facts.contains_text("cenobite0.gif"), "the plain row has no picture");
	check(!page.hbFacts().contains_text("stuck"), "no stuck line when the bells move");

	string jammed = page.replace_string("data-stuck=\"0\"", "data-stuck=\"1\"");
	check(jammed.hbFacts().contains_text("stuck"), "a stuck line when they do not");

	// The fixture is arrangement 8, so neither end of the range is reached by
	// the checks above.
	string quiet = page.replace_string("data-value=\"8\"", "data-value=\"0\"");
	string loud = page.replace_string("data-value=\"8\"", "data-value=\"127\"");
	check(quiet.hbFacts().contains_text("nothing after a fight"),
		"silence gives nothing after a fight");
	check(quiet.hbFacts().contains_text("no cenobite"), "and brings no cenobite");
	check(loud.hbFacts().contains_text("irredeemable anticipatory G"),
		"127 is named in full");
	check(loud.hbFacts().contains_text("attentive demon" + HB_IN_ZONE),
		"and brings the attentive demon");
	check(occurrences(loud.hbFacts(), "class=\"hbon\"") == 2,
		"127 marks one row in each table too");

	// The script reads these three off the page rather than carrying its own
	// copy, so each is written exactly once.
	check(occurrences(facts, HB_NO_DEMON) == 2,
		"the no-cenobite words are the attribute and the text, and nothing else");
	check(facts.contains_text('data-zone="' + HB_IN_ZONE + '"'),
		"the zone words are an attribute the script reads");

	string done = page.hbDecorate();
	check(done.length() > page.length(), "the page grew");
	check(done.index_of("Lock in") < done.index_of("hbfacts"), "the block comes below the buttons");
	check(done.index_of("Silence the Bells") < done.index_of("hbfacts"), "and below Silence the Bells");
	check("".hbDecorate() == "", "a page without bells is left alone");

	set_property("hellsBellsRelayChord", wasChord);
	set_property("hellsBellsRelayChordName", wasName);

	if (hb_failures == 0) {
		print("hell's bells: all checks passed", "green");
	} else {
		print("hell's bells: " + hb_failures + " failed", "red");
	}
}
