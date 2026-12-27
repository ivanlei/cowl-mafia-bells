// Hell's Bell Choir (choice 1643): a table of what each half of the
// arrangement does, with the arrangement you have set marked.

record hb_demon {
	string word;
	string monster;
	int monsterid;
	string note;
};

string HB_BASE_FILE = "hellsbells_base.txt";
string HB_DEMON_FILE = "hellsbells_demons.txt";

// Written into the page once, as attributes the script reads back.
string HB_NO_BONUS = "nothing after a fight";
string HB_NO_DEMON = "no cenobite";
string HB_IN_ZONE = " in the zone";

// Bells 1-4 as a number -> the bonus after a fight.
string [int] hbBaseFacts() {
	string [int] facts;
	file_to_map(HB_BASE_FILE, facts);
	return facts;
}

// Bells 5-7 as a number -> the cenobite it brings.
hb_demon [int] hbDemonFacts() {
	hb_demon [int] facts;
	file_to_map(HB_DEMON_FILE, facts);
	return facts;
}

// The value of a data attribute on the page's bell div, or "" if it is absent.
string hbAttribute(string page, string name) {
	int div = page.index_of("id=\"hb\"");
	if (div < 0) return "";
	int start = page.index_of(name + "=\"", div);
	if (start < 0) return "";
	start = start + name.length() + 2;
	int stop = page.index_of("\"", start);
	if (stop < 0) return "";
	return page.substring(start, stop);
}

// The arrangement KoL rendered, 0-127, or -1 if the page has no bells.
int hbValue(string page) {
	string raw = page.hbAttribute("data-value");
	if (raw == "") return -1;
	return raw.to_int();
}

boolean hbStuck(string page) {
	return page.hbAttribute("data-stuck") == "1";
}

// KoL's own chord names, indexed by arrangement, read off the page.
string [int] hbChordNames(string page) {
	string [int] names;
	int start = page.index_of("HB.names = [");
	if (start < 0) return names;
	start = page.index_of("[", start) + 1;
	int stop = page.index_of("]", start);
	if (stop < 0) return names;
	string body = page.substring(start, stop);
	if (body.starts_with("\"")) body = body.substring(1);
	if (body.ends_with("\"")) body = body.substring(0, body.length() - 1);
	foreach i, part in body.split_string("\",\"") {
		names[i] = part;
	}
	return names;
}

string hbName(string [int] names, int value) {
	if (names contains value) return names[value];
	return "";
}

// `bits` drawn as `count` circles, filled where a bell is raised.
string hbBells(int bits, int count) {
	buffer out;
	if (count < 1) return "";
	int top = 1 << (count - 1);
	for i from 1 to count {
		out.append((bits & top) > 0 ? "&#9679;" : "&#9675;");
		top = top / 2;
	}
	return out.to_string();
}

string hbStyle() {
	return '<style>'
		+ '#hbfacts { margin: 12px auto 0; max-width: 720px; text-align: left; }'
		+ '#hbfacts table { border-collapse: collapse; width: 100%; margin-bottom: 12px; table-layout: fixed; }'
		+ '#hbfacts th { text-align: left; padding: 3px 6px; border-bottom: 1px solid currentColor; }'
		+ '#hbfacts td { padding: 2px 6px; vertical-align: middle; }'
		+ '#hbfacts tr[data-base], #hbfacts tr[data-demon] { cursor: pointer; }'
		+ '#hbfacts tr[data-base]:not(.hbon):hover, #hbfacts tr[data-demon]:not(.hbon):hover { background: rgba(128,128,128,0.15); }'
		+ '#hbfacts tr.hbon { background: rgba(128,128,128,0.3); font-weight: bold; }'
		+ '#hbfacts th span { font-weight: normal; opacity: 0.75; }'
		+ '#hbfacts .hbrule { border-top: 1px solid currentColor; padding-top: 10px; }'
		+ '#hbfacts .hbb { font-family: monospace; letter-spacing: 2px; white-space: nowrap; }'
		+ '#hbfacts .hbpic { text-align: center; }'
		// A stated line height, or a flat sign in the name grows the line.
		+ '#hbfacts .hbnow { margin: 0 0 10px 0; line-height: 1.6; }'
		// KoL's button, not ours: holds its height when the name has a flat sign.
		+ '#hbsave { line-height: 1.6; }'
		+ '</style>';
}

string HB_IS_SET = "Set";
string HB_NOT_SET = "Not set yet";

// The line naming the arrangement.  Its four spans are what the script
// rewrites when a bell is clicked.
//
// The first of them is the word the line opens with, because a bell moves on
// the page alone: nothing is set until the Lock in button submits the choice
// with bells=<value>, which is how KoLmafia's own hellsbells command sets them
// too.  So the line says Set only while it describes the arrangement the page
// arrived at, and says it is not set yet for every other one.
string hbNowLine(int value, string name, string [int] base, hb_demon [int] demons) {
	int b = value / 8;
	int m = value % 8;
	buffer out;
	out.append('<p class="hbnow hbrule"><span id="hbnowlabel" data-set="' + HB_IS_SET
		+ '" data-draft="' + HB_NOT_SET + '">' + HB_IS_SET + '</span>: <b id="hbnowname">');
	out.append(name == "" ? "arrangement " + value : name);
	out.append('</b> &mdash; <span id="hbnowbonus" data-none="' + HB_NO_BONUS + '">');
	out.append(b == 0 ? HB_NO_BONUS : base[b]);
	out.append('</span>; <span id="hbnowwho" data-none="' + HB_NO_DEMON + '" data-zone="' + HB_IN_ZONE + '">');
	out.append(m == 0 ? HB_NO_DEMON : demons[m].monster + HB_IN_ZONE);
	out.append("</span>.</p>");
	return out.to_string();
}

string hbBaseTable(int value, string [int] names, string [int] base) {
	buffer out;
	out.append('<table class="hbbase">');
	out.append('<colgroup><col style="width: 72px" /><col style="width: 38%" /><col /></colgroup>');
	out.append('<tr><th colspan="3">Bells 1&ndash;4 &mdash; after a fight <span>&mdash; click a row to ring it</span></th></tr>');
	foreach n, bonus in base {
		out.append('<tr data-base="' + n + '"' + (n == value / 8 ? ' class="hbon"' : "") + ">");
		out.append('<td class="hbb">' + hbBells(n, 4) + "</td><td>");
		out.append(names.hbName(n * 8));
		out.append("</td><td>" + bonus + "</td></tr>");
	}
	out.append("</table>");
	return out.to_string();
}

// A note with a # in it counts something down, which no data file can know:
// the vibrating demon's seven free fights a day.  KoLmafia counts the ones
// taken, so what is left is the rest of the seven, and never below none.
string hbNote(hb_demon d) {
	if (!d.note.contains_text("#")) return d.note;
	int left = 7 - get_property("_vibratingDemonsDefeated").to_int();
	return d.note.replace_string("#", (left < 0 ? 0 : left).to_string()).to_string();
}

string hbDemonTable(int value, hb_demon [int] demons) {
	buffer out;
	out.append('<table class="hbdemon">');
	out.append('<colgroup><col style="width: 60px" /><col style="width: 50px" /><col style="width: 96px" /><col style="width: 160px" /><col /></colgroup>');
	out.append('<tr><th colspan="5">Bells 5&ndash;7 &mdash; the cenobite <span>&mdash; click a row to ring it</span></th></tr>');
	foreach n, d in demons {
		out.append('<tr data-demon="' + n + '"' + (n == value % 8 ? ' class="hbon"' : "") + ">");
		out.append('<td class="hbb">' + hbBells(n, 3) + '</td><td class="hbpic">');
		if (d.monsterid > 0) {
			out.append('<img src="/images/adventureimages/cenobite' + n + '.gif" height="40" alt="' + d.monster + '" />');
		}
		out.append("</td><td>" + d.word + "</td>");
		out.append('<td class="hbwho">' + (d.monsterid > 0 ? d.monster : "") + "</td>");
		out.append("<td>" + hbNote(d) + "</td></tr>");
	}
	out.append("</table>");
	return out.to_string();
}

// KoL rewrites the Lock in button whenever the arrangement changes, so a
// watcher on it re-marks the rows and rewrites the line above them.
string hbScript() {
	buffer out;
	out.append("<script>");
	out.append("(function () {");
	out.append("var box = document.getElementById(\"hbfacts\");");
	out.append("var field = document.getElementById(\"hbvalue\");");
	out.append("var save = document.getElementById(\"hbsave\");");
	out.append("if (!box || !field || !save) return;");
	// What the page arrived at is what is set: read before any bell moves.
	out.append("var arrived = parseInt(field.value, 10) || 0;");
	out.append("var base = box.querySelectorAll(\"tr[data-base]\");");
	out.append("var demon = box.querySelectorAll(\"tr[data-demon]\");");
	out.append("function mark(rows, key, want) {");
	out.append("for (var i = 0; i < rows.length; i++) {");
	out.append("rows[i].className = +rows[i].getAttribute(key) === want ? \"hbon\" : \"\";");
	out.append("}");
	out.append("}");
	out.append("function cell(rows, key, want, n) {");
	out.append("for (var i = 0; i < rows.length; i++) {");
	out.append("if (+rows[i].getAttribute(key) === want) return rows[i].cells[n];");
	out.append("}");
	out.append("return null;");
	out.append("}");
	out.append("function said(id, key) {");
	out.append("var e = document.getElementById(id);");
	out.append("return e ? e.getAttribute(key) : \"\";");
	out.append("}");
	out.append("function put(id, html) {");
	out.append("var e = document.getElementById(id);");
	out.append("if (e) e.innerHTML = html;");
	out.append("}");
	out.append("function refresh() {");
	out.append("var v = parseInt(field.value, 10) || 0;");
	out.append("var b = Math.floor(v / 8), m = v % 8;");
	out.append("mark(base, \"data-base\", b);");
	out.append("mark(demon, \"data-demon\", m);");
	out.append("var named = window.HB && HB.names && HB.names[v];");
	out.append("put(\"hbnowname\", named || save.innerHTML.replace(/^Lock in /, \"\"));");
	out.append("put(\"hbnowlabel\", said(\"hbnowlabel\", v === arrived ? \"data-set\" : \"data-draft\"));");
	out.append("var bonus = cell(base, \"data-base\", b, 2);");
	out.append("put(\"hbnowbonus\", b === 0 ? said(\"hbnowbonus\", \"data-none\") : (bonus ? bonus.innerHTML : \"\"));");
	out.append("var who = cell(demon, \"data-demon\", m, 3);");
	out.append("put(\"hbnowwho\", m === 0 ? said(\"hbnowwho\", \"data-none\") : (who ? who.innerHTML + said(\"hbnowwho\", \"data-zone\") : \"\"));");
	out.append("}");
	out.append("var bells = document.querySelectorAll(\"#hb .hbbell\");");
	out.append("function ring(first, count, want) {");
	out.append("var v = parseInt(field.value, 10) || 0;");
	out.append("for (var i = 0; i < count; i++) {");
	out.append("var at = first + i;");
	out.append("var up = (v & (64 >> at)) !== 0;");
	out.append("var wanted = ((want >> (count - 1 - i)) & 1) !== 0;");
	out.append("if (up !== wanted && bells[at]) bells[at].click();");
	out.append("}");
	out.append("}");
	out.append("function arm(rows, key, first, count) {");
	out.append("for (var i = 0; i < rows.length; i++) {");
	out.append("rows[i].onclick = function () { ring(first, count, +this.getAttribute(key)); };");
	out.append("}");
	out.append("}");
	out.append("arm(base, \"data-base\", 0, 4);");
	out.append("arm(demon, \"data-demon\", 4, 3);");
	out.append("new MutationObserver(refresh).observe(save, {childList: true, subtree: true, characterData: true});");
	out.append("if (document.readyState === \"loading\") {");
	out.append("document.addEventListener(\"DOMContentLoaded\", refresh);");
	out.append("} else {");
	out.append("refresh();");
	out.append("}");
	out.append("})();");
	out.append("</script>");
	return out.to_string();
}

string hbFacts(string page) {
	int value = page.hbValue();
	if (value < 0) return "";
	string [int] names = page.hbChordNames();
	string [int] base = hbBaseFacts();
	hb_demon [int] demons = hbDemonFacts();
	// Reading a record out of a map writes a blank one back into it, so with no
	// facts to show the tables would gain a row rather than stay empty.
	if (count(base) == 0 || count(demons) == 0) return "";
	string name = names.hbName(value);

	buffer out;
	out.append(hbStyle());
	out.append('<div id="hbfacts">');
	out.append(hbNowLine(value, name, base, demons));
	if (page.hbStuck()) out.append('<p class="hbnow">The bells are stuck and will not move.</p>');
	out.append(hbBaseTable(value, names, base));
	out.append(hbDemonTable(value, demons));
	out.append("</div>");
	out.append(hbScript());
	return out.to_string();
}

// The arrangement and its name, as preferences.
void hbRecord(string page) {
	int value = page.hbValue();
	if (value < 0) return;
	set_property("hellsBellsRelayChord", value.to_string());
	set_property("hellsBellsRelayChordName", page.hbChordNames().hbName(value));
}

// The block goes below KoL's own buttons: after the centred section that ends
// with the sound link.
string hbDecorate(string page) {
	string facts = page.hbFacts();
	page.hbRecord();
	if (facts == "") return page;
	int sound = page.index_of('id="hbsound"');
	if (sound < 0) return page;
	int at = page.index_of("</center>", sound);
	if (at < 0) return page;
	at = at + 9;
	return page.substring(0, at) + facts + page.substring(at, page.length());
}
