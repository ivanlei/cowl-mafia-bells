// hellsbells_zone.ash -- the replacement table for one zone, for the page's
// Replacements tab to fetch.
//
// A page of its own rather than part of the choice override: there are 603
// zones and sixteen lookups each, which is far too much to render on every
// visit to the workshed, and the replacement is KoLmafia's own function rather
// than anything the browser could work out.

import "scripts/hbell_lines.ash";

// By exact name, not to_location(), which matches loosely enough to answer a
// zone's name with a different zone.
location hbZoneNamed(string name) {
	foreach l in $locations[] {
		if (l.to_string() == name) return l;
	}
	return $location[none];
}

string hbZoneTable(location where) {
	string [int] base = hbBaseFacts();
	if (count(base) == 0) return "The bell data file is missing.";
	int now = get_property("hellsBellChoirBells").hbellValue() / 8;

	buffer out;
	out.append('<table class="hbzone">');
	out.append('<colgroup><col style="width: 72px" /><col style="width: 38%" /><col /></colgroup>');
	out.append('<tr><th colspan="3">' + where.to_string().hbZoneText()
		+ where.hbZoneNumber() + '<span> &mdash; click a row to ring it</span></th></tr>');
	out.append("<tr><th>Bells</th><th>Combat buff</th><th>Replaces</th></tr>");
	for n from 0 to 15 {
		// The last three bells pick the cenobite and are read by nothing here.
		monster m = hells_bells_demon_replacement(where, hbellFour(n) + "000");
		out.append('<tr data-base="' + n + '"' + (n == now ? ' class="hbon"' : "") + ">");
		out.append('<td class="hbb">' + hbBells(n, 4) + "</td>");
		out.append("<td>" + base[n] + "</td>");
		out.append("<td>" + m.to_string().entity_encode() + "</td></tr>");
	}
	out.append("</table>");
	return out.to_string();
}

void main() {
	location where = form_field("zone").hbZoneNamed();
	write(where == $location[none]
		? "That zone is not one KoLmafia knows."
		: where.hbZoneTable());
}
