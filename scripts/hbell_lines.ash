// hbell_lines.ash -- what the hbell command prints, apart from the printing,
// so that a test can read the lines.
//
// The replacement is KoLmafia's: hells_bells_demon_replacement() runs the MD5
// sort KoL runs over the zone's encounterable monsters, and ASH has no MD5 of
// its own.  It is called here with an explicit seven characters every time --
// the one-argument form reads hellsBellChoirBells and takes substring(0, 4) of
// it with no guard, so a cleared preference aborts the script.
//
// The words for what a bell does come from the same two data files the relay
// page reads, so the command and the page cannot disagree.

import "relay/hellsbells.ash";

// The wiki's figure, and KoLmafia counts cenobites defeated rather than
// replacements made, so the two need not be the same number.
int HBELL_DAILY_CAP = 66;

// KoLmafia trims every line it prints (RequestLogger.printLine), so a line
// cannot be indented and a column has to be reached by padding what precedes
// it.
int HBELL_LABEL_WIDTH = 16;

string hbellTrim(string s) {
	return create_matcher("^\\s+|\\s+$", s).replace_all("");
}

string hbellPad(string s, int width) {
	string out = s;
	while (out.length() < width) out = out + " ";
	return out;
}

// A binary string as a number.  ASH has no base-2 parse.
int hbellValue(string bits) {
	// `for ... to` picks its own direction, so 0 to -1 counts down and reaches
	// an index no empty string has.
	if (bits == "") return 0;
	int n = 0;
	for i from 0 to bits.length() - 1 {
		n = n * 2 + (bits.substring(i, i + 1) == "1" ? 1 : 0);
	}
	return n;
}

// The four leftmost bells as the four characters KoLmafia's own hellsbells
// command speaks.
string hbellFour(int n) {
	string out = "";
	for b from 3 downto 0 {
		out = out + ((n >> b) & 1);
	}
	return out;
}

// hellsBellChoirBells is the one to read: KoLmafia keeps it current from the
// choice page, the /hellsbells chat command and its own hellsbells command,
// where our hellsBellsRelayChord only follows a visit to the relay page.  The
// preference is read in main and its value passed here, so that these lines
// can be checked without a logged-in user to hold one.
string hbellBells(string raw) {
	if (create_matcher("^[01]{7}$", raw).find()) return raw;
	return "0000000";
}

// KoL names all 128 arrangements, but only the relay page ever sees the names,
// so a name is available only for the arrangement that page last recorded.
string hbellChordName(string bells, string recorded, string name) {
	if (recorded != hbellValue(bells).to_string()) return "";
	return name;
}

// The widest bonus in the data file decides the column, rather than a number
// written here: a bonus longer than that number would be printed with the
// monster butted straight onto it.
int hbellBuffWidth(string [int] base) {
	int w = "after a fight".length();
	foreach n, bonus in base {
		if (bonus.length() > w) w = bonus.length();
	}
	return w + 2;
}

string hbellSay(string label, string value) {
	return label.hbellPad(HBELL_LABEL_WIDTH) + value;
}

location hbellZone(string arg) {
	string want = arg.hbellTrim();
	if (want == "") return $location[none];
	if (create_matcher("^[0-9]+$", want).find()) return want.to_int().to_location();
	return want.to_location();
}

// The arrangement that is set, and what it is doing.
string [int] hbellNowLines(string bells, string name, location where, int defeated) {
	string [int] base = hbBaseFacts();
	hb_demon [int] demons = hbDemonFacts();
	int b = hbellValue(bells.substring(0, 4));
	int m = hbellValue(bells.substring(4, 7));

	string [int] out;
	out[count(out)] = "hbell: " + bells + (name == "" ? "" : " -- " + name);
	out[count(out)] = hbellSay("after a fight", base[b]);
	if (m == 0) {
		out[count(out)] = hbellSay("cenobite", "none set, so no monster is being replaced");
	} else {
		out[count(out)] = hbellSay("cenobite", demons[m].monster + " -- " + demons[m].note);
		if (where == $location[none]) {
			out[count(out)] = hbellSay("last zone", "not known -- adventure somewhere, or name a zone");
		} else {
			out[count(out)] = hbellSay("last zone", where + " (zone " + where.id + ")");
			out[count(out)] = hbellSay("replacing",
				hells_bells_demon_replacement(where, bells).to_string());
		}
	}
	out[count(out)] = hbellSay("today",
		defeated + " cenobites defeated of about " + HBELL_DAILY_CAP);
	return out;
}

// The sixteen arrangements in a zone.  The buff sits beside the monster
// because the same four bells pick both: a row cannot be had for its target
// without taking its buff.
string [int] hbellTableLines(location where, string bells) {
	string [int] base = hbBaseFacts();
	int width = hbellBuffWidth(base);
	int now = hbellValue(bells.substring(0, 4));

	string [int] rows;
	int [string] targets;
	for n from 0 to 15 {
		string bits = hbellFour(n);
		// The last three bells pick the cenobite and are read by nothing here.
		monster m = hells_bells_demon_replacement(where, bits + "000");
		targets[m.to_string()] = targets[m.to_string()] + 1;
		rows[n] = bits + "   " + base[n].hbellPad(width) + m
			+ (n == now ? "   <- set now" : "");
	}

	string [int] out;
	out[count(out)] = "hbell: " + where + " (zone " + where.id + ") -- " + count(targets)
		+ (count(targets) < 16
			? " monsters can be replaced, so arrangements repeat and a target usually offers a choice of buff."
			: " monsters can be replaced, one to an arrangement; a zone with more than sixteen cannot reach the rest.");
	out[count(out)] = "Bells 5-7 pick the cenobite and make no difference to which monster it replaces.";
	out[count(out)] = "";
	out[count(out)] = "bells".hbellPad(7) + "after a fight".hbellPad(width) + "replaces";
	foreach n, row in rows {
		out[count(out)] = row;
	}
	return out;
}
