// The tune and the search that places it on the bells: node tests/hbtune.test.js

var tune = require("../relay/hbtune.js");

var checks = 0;
var bad = 0;

function check(what, got, want) {
	checks++;
	var a = JSON.stringify(got), b = JSON.stringify(want);
	if (a !== b) {
		bad++;
		console.error("FAIL " + what + "\n  got  " + a + "\n  want " + b);
	}
}

// ---- the tune ----

check("sixteen bars", tune.TUNE.length, 16);

var beats = 0;
tune.TUNE.forEach(function (bar, i) {
	var sum = 0;
	bar.forEach(function (note) {
		check("bar " + (i + 1) + " degree " + note[0], note[0] >= -1 && note[0] <= 4, true);
		check("bar " + (i + 1) + " length " + note[1], note[1] > 0, true);
		sum += note[1];
	});
	check("bar " + (i + 1) + " is four beats", sum, 4);
	beats += sum;
});
check("sixty-four beats in all", beats, 64);

// The chorus as it is written in C major, which is how the source names it.
var LETTER = ["C", "D", "E", "F", "G"];
check("it is the chorus of Jingle Bells",
	tune.TUNE.map(function (bar) {
		return bar.map(function (note) {
			return note[0] < 0 ? "-" : LETTER[note[0]];
		}).join(" ");
	}).join(" | "),
	"E E E | E E E | E G C D | E - | F F F F | F E E E E | E D D E | D G"
	+ " | E E E | E E E | E G C D | E - | F F F F | F E E E E | G G F D | C -");

// ---- where it lands on the bells ----

var KOL = [0, 1, 3, 5, 6, 8, 10];	// HB.tuning.notes, as the page carries it

check("do to sol are bells 2 to 6",
	tune.bellsFor(KOL).map(function (i) { return i + 1; }),
	[2, 3, 4, 5, 6]);

// A{flat} is the only bell with a major pentachord above it, so the key is not
// a choice anyone made.
var tonics = [];
KOL.forEach(function (semitone, i) {
	if (tune.SCALE.every(function (step) { return KOL.indexOf(semitone + step) >= 0; })) tonics.push(i);
});
check("one bell can be the tonic", tonics, [1]);

check("a tuning without the notes plays nothing",
	tune.bellsFor([0, 1, 2, 3, 4, 5, 6]), null);
check("an empty tuning plays nothing", tune.bellsFor([]), null);

if (bad) {
	console.error(bad + " of " + checks + " checks failed");
	process.exit(1);
}
console.log("ok: " + checks + " checks");
