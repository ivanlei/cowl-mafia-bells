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
		// The tab strip. Spans rather than buttons: the block is injected into
		// KoL's own form, where a button defaults to submit and would answer
		// the choice.
		+ '#hbfacts .hbtabs { border-bottom: 1px solid currentColor; margin-bottom: 10px; padding-left: 4px; }'
		// Pulled down a pixel so each tab's own bottom edge lies on the
		// strip's line, which is what lets the open one erase it below.
		+ '#hbfacts .hbtab { background: rgba(128,128,128,0.18); border: 1px solid currentColor;'
		+ ' border-radius: 4px 4px 0 0; cursor: pointer; display: inline-block;'
		+ ' margin: 0 2px -1px 0; padding: 3px 12px; }'
		+ '#hbfacts .hbtab:hover { background: rgba(128,128,128,0.32); }'
		// The open tab paints its own bottom edge out in the page's colour, so
		// it reads as part of the panel below rather than a box above it.
		// CanvasText over Canvas for the same reason the list below uses them.
		+ '#hbfacts .hbtab.hbon { background: #fff; background: Canvas; color: CanvasText;'
		+ ' border-bottom-color: #fff; border-bottom-color: Canvas; font-weight: bold; }'
		// Dimmed while a zone is being read.  Deliberately not emptied: the
		// table is 400 pixels tall, and taking it away shrinks the page under
		// the reader, which the browser answers by moving them up it.
		+ '#hbfacts .hbwait { opacity: 0.45; }'
		+ '#hbfacts .hbpanel[hidden] { display: none; }'
		+ '#hbfacts .hbpick { margin: 0 0 10px 0; }'
		// The combo box, styled here rather than in a file of its own so the
		// block carries one stylesheet. CanvasText over Canvas is the system
		// pairing, so the list follows light and dark without being told
		// which the page is; the flat colour before it is for anything that
		// does not know those keywords.
		+ '#hbfacts .hbcombo { display: inline-block; position: relative; }'
		+ '#hbfacts select.hbcombo-source { display: none; }'
		+ '#hbfacts .hbcombo-box { width: 22em; }'
		// Over the page rather than in it: a list that pushed the table down
		// would move what you were about to click.
		+ '#hbfacts .hbcombo-list { background: #fff; background: Canvas; color: CanvasText;'
		+ ' border: 1px solid currentColor; display: none; left: 0; max-height: 16em;'
		+ ' max-width: min(90vw, 44em); min-width: 100%; overflow-y: auto;'
		+ ' position: absolute; top: 100%; width: max-content; z-index: 100; }'
		+ '#hbfacts .hbcombo-item { cursor: pointer; padding: 2px 4px; white-space: nowrap; }'
		// Hover and keyboard share one highlight: two marks for "pointing at"
		// and "on" is two things to read in a list you are scanning.
		+ '#hbfacts .hbcombo-item:hover, #hbfacts .hbcombo-item.hbcombo-on { background: rgba(128,128,128,0.3); }'
		+ '#hbfacts .hbcombo-more { border-top: 1px solid currentColor; cursor: default;'
		+ ' font-size: 11px; opacity: 0.75; padding: 3px 4px; }'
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
	// Scoped to the first panel.  The zone table's rows carry data-base too,
	// and cell() below takes the first row it finds -- which in that table is
	// a different column.
	out.append("var base = box.querySelectorAll(\"#hbbells tr[data-base]\");");
	out.append("var demon = box.querySelectorAll(\"#hbbells tr[data-demon]\");");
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
	// Re-queried rather than captured: the zone table arrives after this runs.
	out.append("mark(box.querySelectorAll(\"#hbzonetable tr[data-base]\"), \"data-base\", b);");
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
	out.append("var tabs = box.querySelectorAll(\".hbtab\");");
	out.append("function show(which) {");
	out.append("for (var i = 0; i < tabs.length; i++) {");
	out.append("var name = tabs[i].getAttribute(\"data-panel\");");
	out.append("tabs[i].className = \"hbtab\" + (name === which ? \" hbon\" : \"\");");
	out.append("var panel = document.getElementById(name);");
	out.append("if (panel) panel.hidden = name !== which;");
	out.append("}");
	// Fetched when the tab is first opened rather than at load: a zone nobody
	// asked to see is sixteen lookups for nothing.
	out.append("if (which === \"hbzone\" && !asked) load();");
	out.append("}");
	out.append("for (var t = 0; t < tabs.length; t++) {");
	out.append("tabs[t].onclick = function () { show(this.getAttribute(\"data-panel\")); };");
	out.append("}");
	out.append("var pick = document.getElementById(\"hbzonepick\");");
	out.append("var into = document.getElementById(\"hbzonetable\");");
	// The table is the server's: the replacement is KoLmafia's own function
	// and the sixteen answers for one zone are a lookup this page cannot do.
	// Set when a load is under way or done, and cleared again if it failed, so
	// that opening the tab after a failure tries once more rather than leaving
	// the error sitting there.
	out.append("var asked = false;");
	out.append("function load() {");
	out.append("if (!pick || !into) return;");
	out.append("asked = true;");
	out.append("var want = pick.value;");
	// Dimmed rather than replaced, so the page keeps its height.  Only the
	// first read has nothing to dim, and growing a page moves nobody.
	out.append("into.className = \"hbwait\";");
	out.append("if (!into.innerHTML) into.innerHTML = \"Reading the bells&hellip;\";");
	out.append("fetch(\"/hellsbells_zone.ash?zone=\" + encodeURIComponent(want))");
	out.append(".then(function (r) { return r.text(); })");
	out.append(".then(function (html) {");
	// A zone answered while another was already asked for: the later answer is
	// the one wanted, so an earlier one that lands late is dropped.
	out.append("if (pick.value !== want) return;");
	out.append("into.className = \"\";");
	out.append("into.innerHTML = html;");
	out.append("arm(into.querySelectorAll(\"tr[data-base]\"), \"data-base\", 0, 4);");
	out.append("refresh();");
	out.append("})");
	// The old table names a zone the box no longer shows, so it goes even
	// though replacing it costs the jump above.  A wrong answer that looks
	// right is worse than a page that moves.
	out.append(".catch(function () { asked = false; into.className = \"\";");
	out.append("into.innerHTML = \"The zone could not be read.\"; });");
	out.append("}");
	out.append("if (pick) pick.onchange = load;");
	out.append("if (window.hbCombo && pick) window.hbCombo(pick);");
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

string HB_TAB_BELLS = "Set the Bells";
string HB_TAB_ZONE = "Replacements";

string hbTabs() {
	return '<div class="hbtabs">'
		+ '<span class="hbtab hbon" data-panel="hbbells">' + HB_TAB_BELLS + '</span>'
		+ '<span class="hbtab" data-panel="hbzone">' + HB_TAB_ZONE + '</span>'
		+ '</div>';
}

// A zone's name as an attribute value.  The invariant, which the test checks
// over every zone, is that this decodes back to exactly the name it was given:
// the browser hands hellsbells_zone.ash whatever the attribute decodes to, and
// that script matches it against the zone's own name.
//
// entity_encode alone does not get there.  It leaves a double quote as it is,
// and The "Fun" House has two -- a quote inside a double-quoted attribute
// closes it, leaving the picker holding half a name.
string hbZoneValue(string name) {
	return name.entity_encode().replace_string("\"", "&quot;").to_string();
}

// The same name as something to read, where a quote is harmless and only the
// encoding matters.  Decoded first so a name that already carries an entity is
// not encoded twice and read as the characters spelling it.
string hbZoneText(string name) {
	return name.entity_decode().entity_encode();
}

// Every zone KoLmafia knows, as the <select> hbcombo.js turns into a box you
// can type at.  Opens on where you last adventured, which is the zone bare
// `hbell` reports and the one most likely being asked about.
string hbZonePicker() {
	location here = get_property("lastAdventure").to_location();
	buffer out;
	out.append('<p class="hbpick"><select id="hbzonepick" data-hb-ask="type to find a zone">');
	foreach l in $locations[] {
		string name = l.to_string();
		out.append('<option value="' + name.hbZoneValue() + '"'
			+ (l == here ? " selected" : "") + ">" + name.hbZoneText() + "</option>");
	}
	out.append("</select></p>");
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
	// Above the tabs, not in one: what is set is worth reading while picking a
	// zone on the other tab.
	out.append(hbNowLine(value, name, base, demons));
	if (page.hbStuck()) out.append('<p class="hbnow">The bells are stuck and will not move.</p>');
	out.append(hbTabs());
	out.append('<div class="hbpanel" id="hbbells">');
	out.append(hbBaseTable(value, names, base));
	out.append(hbDemonTable(value, demons));
	out.append("</div>");
	out.append('<div class="hbpanel" id="hbzone" hidden>');
	out.append(hbZonePicker());
	out.append('<div id="hbzonetable"></div>');
	out.append("</div>");
	out.append("</div>");
	out.append('<script src="/hbcombo.js"></script>');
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
