// hbcombo.js -- a <select> of several hundred options, as a box you can type in.
//
// Not a <datalist>: Safari draws the native popup in the wrong place when the
// page is in a frame, which in the relay browser it always is.
//
// Only what the page asks for is converted. A choice override sits inside KoL's
// own markup, and a sweep of every <select> on the page would take KoL's too.

(function () {
	'use strict';

	if (window.hbCombo) return;

	// How many rows are drawn at a time. Matching several hundred strings is
	// cheap; several hundred rows of DOM per keystroke is not, so the list
	// draws a chunk and says how much of the match it is.
	var CHUNK = 60;

	// What is matched against, which is not the name as written. An apostrophe
	// is dropped rather than spaced, so "whiteys grove" finds Whitey's Grove;
	// everything else becomes a space, so a parenthesis does not have to be
	// typed. An accent comes off the letter rather than out of the word.
	function flatten(text) {
		return String(text == null ? '' : text).toLowerCase()
			.normalize('NFD').replace(/[\u0300-\u036f]/g, '')
			.replace(/['\u2019"]/g, '')
			.replace(/[^a-z0-9]+/g, ' ').replace(/^ | $/g, '');
	}

	// Every word has to appear, in any order, so the words need not be typed in
	// the order the name puts them. Nothing typed is no words, which matches.
	function matches(hay, words) {
		for (var i = 0; i < words.length; i++) {
			if (hay.indexOf(words[i]) < 0) return false;
		}
		return true;
	}

	function wordsOf(query) {
		return flatten(query).split(' ').filter(function (w) { return w; });
	}

	// Read once: the list cannot change under us, and re-reading several
	// hundred options per keystroke is the difference between a box that
	// answers as you type and one that does not.
	function optionsOf(select) {
		var out = [];
		for (var i = 0; i < select.options.length; i++) {
			var o = select.options[i];
			if (o.value === '' || o.value === '0') continue;
			out.push({value: o.value, text: o.text, find: flatten(o.text)});
		}
		return out;
	}

	function combo(select) {
		if (select.hbCombo) return select.hbComboBox || null;
		select.hbCombo = true;

		var all = optionsOf(select);
		if (!all.length) return null;

		var wrap = document.createElement('span');
		wrap.className = 'hbcombo';

		var box = document.createElement('input');
		box.type = 'text';
		box.className = 'hbcombo-box';
		box.setAttribute('autocomplete', 'off');
		box.setAttribute('spellcheck', 'false');
		box.placeholder = select.getAttribute('data-hb-ask') || 'type to find a zone';
		// Deliberately nameless: the select is the answer, and two controls
		// under one name would submit twice.
		box.removeAttribute('name');

		var list = document.createElement('div');
		list.className = 'hbcombo-list';

		select.parentNode.insertBefore(wrap, select);
		wrap.appendChild(box);
		wrap.appendChild(list);
		wrap.appendChild(select);
		select.className += (select.className ? ' ' : '') + 'hbcombo-source';

		var shown = [];   // every option that matches, uncapped
		var drawn = 0;    // how many of them are rows in the list
		var active = -1;

		function rowOf(n) {
			var row = document.createElement('div');
			row.className = 'hbcombo-item' + (n === active ? ' hbcombo-on' : '');
			row.textContent = shown[n].text;
			// mousedown rather than click: the box's own blur would close the
			// list before a click landed.
			row.addEventListener('mousedown', function (event) {
				event.preventDefault();
				choose(n);
			});
			return row;
		}

		// Where you are in the list, said rather than left to be discovered: a
		// list that stops at sixty with nothing at the bottom is a list that
		// has silently lost the rest.
		function footer() {
			var old = list.querySelector('.hbcombo-more');
			if (old) list.removeChild(old);
			if (drawn >= shown.length) return;
			var note = document.createElement('div');
			note.className = 'hbcombo-more';
			note.textContent = drawn + ' of ' + shown.length + ', scroll for more';
			list.appendChild(note);
		}

		// Appended rather than redrawn: rebuilding would put scrollTop back to
		// 0, which is the one thing that must not happen to somebody who got
		// here by scrolling.
		function grow() {
			if (drawn >= shown.length) return;
			var old = list.querySelector('.hbcombo-more');
			if (old) list.removeChild(old);
			var to = Math.min(drawn + CHUNK, shown.length);
			for (var n = drawn; n < to; n++) list.appendChild(rowOf(n));
			drawn = to;
			footer();
		}

		// Which row Enter would take, without rebuilding any of them.
		function paint() {
			var rows = list.querySelectorAll('.hbcombo-item');
			for (var i = 0; i < rows.length; i++) {
				rows[i].className = 'hbcombo-item' + (i === active ? ' hbcombo-on' : '');
			}
		}

		// `everything` is focus: the box opens holding the zone the select
		// already has, so narrowing by it would offer that one zone and you
		// would have to empty the box to reach any other.
		function narrow(everything) {
			var words = everything ? [] : wordsOf(box.value);
			shown = [];
			for (var i = 0; i < all.length; i++) {
				if (matches(all[i].find, words)) shown.push(all[i]);
			}
			active = shown.length ? 0 : -1;
			list.innerHTML = '';
			drawn = 0;
			list.scrollTop = 0;
			grow();
			list.style.display = shown.length ? 'block' : 'none';
		}

		list.addEventListener('scroll', function () {
			if (list.scrollTop + list.clientHeight >= list.scrollHeight - 40) grow();
		});

		function choose(n) {
			if (n < 0 || n >= shown.length) return;
			select.value = shown[n].value;
			select.dispatchEvent(new Event('change', {bubbles: true}));
			box.value = shown[n].text;
			list.style.display = 'none';
		}

		// The text of whatever the select holds now. optionsOf copies o.text
		// verbatim and choose assigns it straight back, so after a pick the two
		// are equal to the byte.
		function heldText() {
			var opt = select.options[select.selectedIndex];
			return opt ? opt.text : '';
		}

		box.addEventListener('input', function () { narrow(false); });
		box.addEventListener('focus', function () {
			// Selected, so typing replaces the zone rather than appending to it.
			box.select();
			narrow(true);
		});
		box.addEventListener('blur', function () {
			// After the mousedown above has had its turn.
			setTimeout(function () { list.style.display = 'none'; }, 0);
			// Half-typed text left in the box is a box disagreeing with the
			// table below it about which zone is being shown.
			if (box.value !== heldText()) box.value = heldText();
		});

		box.addEventListener('keydown', function (event) {
			if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
				if (shown.length) {
					if (event.key === 'ArrowDown') {
						if (active + 1 >= drawn) grow();
						active = active + 1 < drawn ? active + 1 : 0;
					} else {
						active = active > 0 ? active - 1 : drawn - 1;
					}
					paint();
					var on = list.querySelector('.hbcombo-on');
					if (on && on.scrollIntoView) on.scrollIntoView({block: 'nearest'});
				}
				event.preventDefault();
				return;
			}
			if (event.key === 'Escape') {
				list.style.display = 'none';
				event.preventDefault();
				return;
			}
			if (event.key === 'Enter') {
				// Always stopped. The box sits in KoL's own form, where Enter
				// submits -- and on a choice page that answers the choice.
				choose(active);
				event.preventDefault();
			}
		});

		// Whatever the select already says, so the box opens agreeing with it.
		var now = select.options[select.selectedIndex];
		if (now && now.value !== '' && now.value !== '0') box.value = now.text;

		select.hbComboBox = box;
		return box;
	}

	window.hbCombo = combo;
})();
