// hbell_lines.ash -- what the hbell command prints, apart from the printing,
// so that a test can read it.
//
// The replacement is KoLmafia's: hells_bells_demon_replacement() runs the MD5
// sort KoL runs over the zone's encounterable monsters, and ASH has no MD5 of
// its own.  It is called here with an explicit seven characters every time --
// the one-argument form reads hellsBellChoirBells and takes substring(0, 4) of
// it with no guard, so a cleared preference aborts the script.
//
// The words for what a bell does come from the same two data files the relay
// page reads, so the command and the page cannot disagree.
//
// EVERYTHING HERE IS HTML, for print_html.  The gCLI is an HTML pane whose
// body is font-family: sans-serif (StyledChatBuffer.getStyle), so a column
// reached by padding with spaces lines up in the session log and nowhere a
// reader is looking.  A table is also what mafia's own banishes, accordions
// and absorptions commands print, down to `border=2 cols=N`.
//
// No newline goes inside a table: RequestLogger.printLine turns every \n into
// a <br>, html or not, and a <br> between rows is not a thing a table can hold.

import "relay/hellsbells.ash";

// The wiki's figure, and KoLmafia counts cenobites defeated rather than
// replacements made, so the two need not be the same number.
int HBELL_DAILY_CAP = 66;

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
// preference is read in main and its value passed here, so that this can be
// checked without a logged-in user to hold one.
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

string hbellTrim(string s) {
	return create_matcher("^\\s+|\\s+$", s).replace_all("");
}

location hbellZone(string arg) {
	string want = arg.hbellTrim();
	if (want == "") return $location[none];
	if (create_matcher("^[0-9]+$", want).find()) return want.to_int().to_location();
	return want.to_location();
}

// A monster's or a zone's name is KoL's, so it is encoded rather than trusted
// to carry no ampersand.
string hbellCell(string text, boolean set) {
	return set ? "<td><b>" + text.entity_encode() + "</b></td>"
		: "<td>" + text.entity_encode() + "</td>";
}

// The cenobite's own picture, as mafia's EdServantCommand prints one: a path
// from the root of its image cache, which the relay page fills when the choice
// is looked at.  The relay page writes the same file as /images/adventureimages
// because the browser's root is a different one.  100x100 as KoL draws it, so
// a height is given to keep the row the height of its text.
//
// It is closed, which no img needs, because ChatBuffer.balanceTags stacks every
// opening tag and exempts only br: left open, the img is closed after the text
// beside it and the </td> that follows is swallowed, which costs the rest of
// the table its shape.
string hbellPicture(int n) {
	return "<img src=\"/adventureimages/cenobite" + n + ".gif\" width=20 height=20 alt=\"\"></img> ";
}

// The arrangement that is set, and what it is doing, as a reading of two
// columns.
string hbellNowHtml(string bells, string name, location where, int defeated) {
	string [int] base = hbBaseFacts();
	hb_demon [int] demons = hbDemonFacts();
	int b = hbellValue(bells.substring(0, 4));
	int m = hbellValue(bells.substring(4, 7));

	buffer out;
	out.append("<table border=2 cols=2>");
	out.append("<tr><th colspan=2>" + bells.entity_encode());
	// The name is written by the relay page and already carries entities --
	// A flat is A&#9837; -- so it is brought back to characters before being
	// encoded, or the ampersand gets encoded and the reader sees the entity.
	if (name != "") out.append(" &mdash; " + name.entity_decode().entity_encode());
	out.append("</th></tr>");
	out.append("<tr>" + hbellCell("combat buff", false) + hbellCell(base[b], false) + "</tr>");
	if (m == 0) {
		out.append("<tr>" + hbellCell("cenobite", false)
			+ hbellCell("none set, so no monster is being replaced", false) + "</tr>");
	} else {
		out.append("<tr>" + hbellCell("cenobite", false)
			+ "<td>" + hbellPicture(m) + demons[m].monster.entity_encode() + "</td></tr>");
		if (where == $location[none]) {
			out.append("<tr>" + hbellCell("last zone", false)
				+ hbellCell("not known -- adventure somewhere, or name a zone", false) + "</tr>");
		} else {
			out.append("<tr>" + hbellCell("last zone", false)
				+ hbellCell(where + " (zone " + where.id + ")", false) + "</tr>");
			out.append("<tr>" + hbellCell("replacing", false)
				+ hbellCell(hells_bells_demon_replacement(where, bells).to_string(), false) + "</tr>");
		}
	}
	out.append("<tr>" + hbellCell("today", false)
		+ hbellCell(defeated + "/" + HBELL_DAILY_CAP + " fights", false) + "</tr>");
	out.append("</table>");
	return out.to_string();
}

// The sixteen arrangements in a zone.  The bonus sits beside the monster
// because the same four bells pick both: a row cannot be had for its target
// without taking its bonus.
string hbellTableHtml(location where, string bells) {
	string [int] base = hbBaseFacts();
	int now = hbellValue(bells.substring(0, 4));

	buffer rows;
	int [string] targets;
	for n from 0 to 15 {
		string bits = hbellFour(n);
		// The last three bells pick the cenobite and are read by nothing here.
		monster m = hells_bells_demon_replacement(where, bits + "000");
		targets[m.to_string()] = targets[m.to_string()] + 1;
		boolean set = n == now;
		rows.append("<tr>");
		rows.append(hbellCell(bits + (set ? " (set)" : ""), set));
		rows.append(hbellCell(base[n], set));
		rows.append(hbellCell(m.to_string(), set));
		rows.append("</tr>");
	}

	buffer out;
	out.append(where.to_string().entity_encode() + " (zone " + where.id + ") &mdash; "
		+ count(targets));
	out.append(count(targets) < 16
		? " monsters can be replaced, so arrangements repeat and a target usually offers a choice of bonus."
		: " monsters can be replaced, one to an arrangement; a zone with more than sixteen cannot reach the rest.");
	out.append("<br>Bells 5-7 pick the cenobite and make no difference to which monster it replaces.");
	out.append("<table border=2 cols=3>");
	out.append("<tr><th>Bells</th><th>Combat buff</th><th>Replaces</th></tr>");
	out.append(rows);
	out.append("</table>");
	return out.to_string();
}
