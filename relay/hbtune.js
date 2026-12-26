// Plays the chorus of Jingle Bells on the bells, in the page's own voice: the
// tuning, partials and decay come from HB, and the bells that sound get KoL's
// own ring animation. Nothing on the page is changed and nothing is posted.

(function () {
	// do, re, mi, fa, sol, in semitones.
	var SCALE = [0, 2, 4, 5, 7];

	// Bars of [degree, beats]. A degree indexes SCALE; -1 is a rest.
	var TUNE = [
		[[2, 1], [2, 1], [2, 2]],
		[[2, 1], [2, 1], [2, 2]],
		[[2, 1], [4, 1], [0, 1.5], [1, 0.5]],
		[[2, 3], [-1, 1]],
		[[3, 1], [3, 1], [3, 1.5], [3, 0.5]],
		[[3, 1], [2, 1], [2, 1], [2, 0.5], [2, 0.5]],
		[[2, 1], [1, 1], [1, 1], [2, 1]],
		[[1, 2], [4, 2]],
		[[2, 1], [2, 1], [2, 2]],
		[[2, 1], [2, 1], [2, 2]],
		[[2, 1], [4, 1], [0, 1.5], [1, 0.5]],
		[[2, 3], [-1, 1]],
		[[3, 1], [3, 1], [3, 1.5], [3, 0.5]],
		[[3, 1], [2, 1], [2, 1], [2, 0.5], [2, 0.5]],
		[[4, 1], [4, 1], [3, 1], [1, 1]],
		[[0, 3], [-1, 1]]
	];

	var BPM = 200;
	var KEEP = 0.35;	// how much of the choir's decay a melody note keeps
	var LOUD = 1.6;		// the melody's level against the choir's own chord
	var LEAD = 0.12;	// seconds before the first note
	var SWING = 820;	// ms, a shade longer than KoL's ring animation
	var TAIL = 400;		// ms after the last note before the button comes back

	// The bells that carry do to sol, as indexes into HB.tuning.notes, or null
	// if no bell in this tuning has the five above it.
	function bellsFor(notes) {
		for (var t = 0; t < notes.length; t++) {
			var map = [], ok = true;
			for (var d = 0; d < SCALE.length; d++) {
				var at = notes.indexOf(notes[t] + SCALE[d]);
				if (at < 0) { ok = false; break; }
				map.push(at);
			}
			if (ok) return map;
		}
		return null;
	}

	if (typeof module !== 'undefined' && module.exports) {
		module.exports = {SCALE: SCALE, TUNE: TUNE, BPM: BPM, bellsFor: bellsFor};
		return;
	}

	function start() {
		var root = document.getElementById('hb');
		var btn = document.getElementById('hbplay');
		var box = document.getElementById('hbtunebox');
		if (!root || !btn || !box || !window.HB || !HB.tuning || !HB.twiddles) return;
		var bells = root.querySelectorAll('.hbbell');
		var map = bellsFor(HB.tuning.notes);
		if (!map) return;

		var ctx = null, master = null, out = null, playing = false;

		// The twiddles KoL keeps in the browser, every name defaulted: HB.apply
		// reads each one, and an absent name makes every frequency NaN.
		function twiddles() {
			var t = {}, k;
			for (k in HB.twiddles) t[HB.twiddles[k].name] = 0;
			try {
				var saved = JSON.parse(localStorage.getItem('hellsbells_twiddles') || '{}');
				for (k in saved) if (k in t && typeof saved[k] === 'number') t[k] = saved[k];
			} catch (e) {}
			return t;
		}

		function muted() {
			try { return localStorage.getItem('hellsbells_mute') === '1'; } catch (e) { return false; }
		}

		function open() {
			if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
			var AC = window.AudioContext || window.webkitAudioContext;
			if (!AC) return;
			ctx = new AC();
			master = ctx.createGain();
			master.connect(ctx.destination);
			// The melody is mixed above the choir's own chord, so the two together
			// can ask for more than the output has.
			var comp = ctx.createDynamicsCompressor();
			comp.connect(master);
			out = ctx.createGain();
			out.connect(comp);
		}

		// KoL's strike(), shortened and raised by the two constants above.
		function strike(i, at, c) {
			var f = c.pitch * Math.pow(2, (c.notes[i] + c.shift) / 12);
			var bell = ctx.createGain();
			bell.gain.value = c.volume * LOUD;
			bell.connect(out);
			for (var p = 0; p < c.partials.length; p++) {
				var pr = c.partials[p], o = ctx.createOscillator(), g = ctx.createGain();
				var end = at + c.decay * KEEP * pr[2];
				o.type = c.wave;
				o.frequency.value = f * Math.pow(pr[0], 1 + c.clang);
				g.gain.setValueAtTime(0.0001, at);
				g.gain.exponentialRampToValueAtTime(pr[1], at + 0.004);
				g.gain.exponentialRampToValueAtTime(0.0001, end);
				o.connect(g);
				g.connect(bell);
				o.start(at);
				o.stop(end + 0.05);
			}
		}

		// KoL animates .hbbell.up.ring, so a resting bell handed `ring` does not
		// move. hbswing is the same animation with no raised bell required, and
		// it comes off on a timer rather than on animationend: a raised bell
		// that KoL has already rung computes that same animation, so adding the
		// class there starts nothing and no end would ever arrive.
		var off = [];
		function swing(i) {
			var el = bells[i];
			el.classList.remove('hbswing');
			void el.offsetWidth;
			el.classList.add('hbswing');
			clearTimeout(off[i]);
			off[i] = setTimeout(function () { el.classList.remove('hbswing'); }, SWING);
		}

		function play() {
			open();
			if (!ctx || playing) return;
			master.gain.value = muted() ? 0 : 1;
			var c = HB.apply(HB.configure({up: []}), twiddles());
			var beat = 60 / BPM, t0 = ctx.currentTime + LEAD, at = 0;
			for (var b = 0; b < TUNE.length; b++) {
				for (var n = 0; n < TUNE[b].length; n++) {
					var deg = TUNE[b][n][0];
					if (deg >= 0) {
						strike(map[deg], t0 + at * beat, c);
						setTimeout(swing.bind(null, map[deg]), 1000 * (LEAD + at * beat));
					}
					at += TUNE[b][n][1];
				}
			}
			playing = true;
			btn.disabled = true;
			setTimeout(function () {
				playing = false;
				btn.disabled = false;
			}, 1000 * (LEAD + at * beat) + TAIL);
		}

		btn.onclick = function (e) { e.preventDefault(); play(); };
		box.removeAttribute('hidden');
	}

	// The tag is deferred, but the page's own script defines HB inline further
	// down, so a browser that runs this early waits for the document instead.
	if (document.readyState === 'loading') {
		document.addEventListener('DOMContentLoaded', start);
	} else {
		start();
	}
})();
