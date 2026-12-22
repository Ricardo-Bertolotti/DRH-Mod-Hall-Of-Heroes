package mods.hall_of_heroes;

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/** The pages with a column per hero: UR TROPHIES, BOSS TROPHIES and EXPERIENCE. */
class Tables {
	static inline final HEADER = 62.0;

	static inline final ICON = 32.0;

	static inline final BADGE = 20.0;

	/** The stars beside the numbers of the level and ascension rows. */
	static inline final STAR = 22.0;

	/** The last ascension that raises the level cap: a hero capped at it is maxed. */
	static inline final MAX_ASCENSION = 10;

	var ui:Ui;

	var data:Data;

	var picks:Picks;

	/** Draws the pages again, after a choice. */
	var redraw:Void->Void;

	public function new(ui:Ui, data:Data, picks:Picks, redraw:Void->Void) {
		this.ui = ui;
		this.data = data;
		this.picks = picks;
		this.redraw = redraw;
	}

	public function urTrophies(top:Float):Void {
		trophies(top, "UR TROPHIES", Data.UR_NAMES, h -> h.urTrophies, 26, true, picks.maps, function(picked) picks.maps = picked,
			"ULTIMATE RAMPAGE: ONE TROPHY PER HERO AND MAP, ONCE EVER");
	}

	/** The bosses' names are long: a wider first column, and no level rows to make room. */
	public function bossTrophies(top:Float):Void {
		trophies(top, "BOSS TROPHIES", data.bossNames, h -> h.bossTrophies, 25, false, picks.bosses, function(picked) picks.bosses = picked,
			"CAMPAIGN BOSSES: ONE TROPHY PER HERO AND BOSS, ONCE EVER");
	}

	/** `picked`: the rows chosen, all counts follow them and the heroes chosen; `keep` gets a new choice. */
	function trophies(top:Float, title:String, rows:Array<String>, flags:HeroRow->Array<Bool>, rowHeight:Float, ur:Bool, picked:Array<Int>,
			keep:Array<Int>->Void, explanation:String):Void {
		var shown = [for (r in 0...rows.length) if (Picks.shows(picked, r)) r];
		var count:HeroRow->Int = h -> Lambda.count(shown, r -> flags(h)[r]);
		var earned = 0;
		var heroes = 0;
		for (h in 0...data.heroes.length)
			if (showsHero(h)) {
				heroes++;
				earned += count(data.heroes[h]);
			}
		var all = heroes == data.heroes.length && shown.length == rows.length;
		ui.summary(top, (all ? "ALL " : "") + title, earned, heroes * shown.length);
		var y = header(top);
		var rowsTop = y;
		var total:HeroRow->String = h -> count(h) + "/" + shown.length;
		// With the level rows, the hero's numbers come first, under the heroes, then the maps.
		if (ur) {
			y = levelRow(y);
			y = ascensionRow(y);
			// The count with a small trophy, as the rows above have their stars.
			y = starRow("TROPHIES", y, total, (into) -> ui.art.trophy(STAR - 2, into, true));
			y = ui.line(y + 4) + 2;
		}
		for (r in 0...rows.length) {
			ui.rowChoice(rows[r], y, rowHeight, r, picked, ur ? Data.UR_PICTURES[r] : data.bosses[r].Constant, function(chosen:Array<Int>) {
				keep(chosen);
				redraw();
			});
			if (Picks.shows(picked, r))
				for (h in 0...data.heroes.length) {
					var hero = data.heroes[h];
					if (!hero.owned || !showsHero(h))
						continue;
					var badge = new Sprite();
					badge.x = ui.columnX(h);
					badge.y = y + rowHeight / 2;
					ui.art.trophy(BADGE, badge, flags(hero)[r]);
					ui.body.addChild(badge);
				}
			y += rowHeight;
		}
		locked(rowsTop, y);
		y = ui.line(y + 4);
		if (!ur)
			y = footer(y, "TROPHIES", total);
		var heroCount = data.heroes.length, maps = Data.UR_NAMES.length, bosses = data.bosses.length;
		ui.notes(y + 4, [
			explanation + ": TROPHIES STAY AFTER ASCENDING",
			(heroCount * (maps + bosses)) + " TROPHIES IN ALL: " + (heroCount * maps) + " UR + " + (heroCount * bosses) + " BOSS, " + (maps + bosses)
				+ " PER HERO (" + maps + " UR + " + bosses + " BOSS)"
		]);
	}

	public function experience(top:Float):Void {
		var heroes = [for (h in 0...data.heroes.length) if (showsHero(h)) data.heroes[h]];
		ui.summary(top, (heroes.length == data.heroes.length ? "ALL " : "") + "MAXED HEROES",
			Lambda.count(heroes, h -> h.capped && h.ascension >= MAX_ASCENSION), heroes.length);
		var y = header(top);
		var rowsTop = y;
		var rowHeight = 30.0;
		// Ascension first: it sets the level cap the rows under it count to.
		y = ascensionRow(y);
		y = levelRow(y);
		var rows:Array<{name:String, text:HeroRow->String}> = [
			{name: "EXPERIENCE", text: h -> thousands(h.xp)},
			{name: "NEXT LEVEL AT", text: h -> h.capped ? "MAX" : h.nextXp < 0 ? "-" : thousands(h.nextXp)},
			{name: "TO NEXT LEVEL", text: h -> h.capped ? "ASCEND" : h.nextXp < 0 ? "-" : thousands(h.nextXp - h.xp)},
			{name: "LOST PAST CAP", text: h -> h.capped && h.xp > h.nextXp ? thousands(h.xp - h.nextXp) : "-"}
		];
		for (r in 0...rows.length) {
			ui.rowName(rows[r].name, y, rowHeight, r);
			for (h in 0...data.heroes.length) {
				var hero = data.heroes[h];
				if (!hero.owned || !showsHero(h))
					continue;
				var text = rows[r].text(hero);
				ui.value(text, ui.columnX(h), y, rowHeight, text == "MAX" || text == "ASCEND" ? Ui.GOLD : Ui.WHITE);
			}
			y += rowHeight;
		}
		locked(rowsTop, y);
		y = ui.line(y + 4);
		y = guide(y + 4, "LEVEL CAP AND XP", [
			"LEVEL CAP: 100, +5 PER ASCENSION, UP TO 150 AT ASCENSION " + MAX_ASCENSION + ".",
			"AT THE CAP, FILL THE XP BAR TO ASCEND. XP PAST THAT IS LOST, AS ASCENDING SENDS THE HERO BACK TO LEVEL 1.",
			"AT LEVEL 100 OR MORE A HERO CAN USE WEAPONS OF ANY LEVEL, EVEN LEVEL 150."
		]);
		guide(y + 4, "ASCENSION", [
			"UP TO ASCENSION " + MAX_ASCENSION + ": EACH ONE RAISES THE LEVEL CAP BY 5, AND THOSE 5 LEVELS GIVE +10 TRAINING POINTS.",
			"AFTER ASCENSION " + MAX_ASCENSION + ": NO NEW TRAINING POINTS, THE CAP STAYS 150, WEAPONS STAY AT LEVEL 150 MAX.",
			"ASCENDING PAST " + MAX_ASCENSION + " STILL COUNTS: GEMS ON LEVEL UP.",
			"AFTER ASCENDING, THE WEEKLY UR RESETS: EVERY CHEST AND THE GEMS CAN BE WON AGAIN THE SAME WEEK.",
			"A TROPHY IS ONCE EVER PER HERO AND MAP: IT DOES NOT RESET WHEN ASCENDING. UNLOCKED MAPS LOCK AGAIN.",
			"EACH ASCENSION NOW GIVES YOUR HERO 5% MORE XP FROM ENEMIES KILLED, UP TO 50%."
		]);
	}

	/** A titled group of short lines, for the experience page's room under its table. */
	function guide(y:Float, title:String, lines:Array<String>):Float {
		var width = ui.right() - ui.left();
		var head = ui.art.text(true, 12, Ui.GOLD, width, TextFormatAlign.LEFT);
		head.text = title;
		head.x = ui.left() + 8;
		head.y = y;
		ui.texts.addChild(head);
		y += 20;
		for (text in lines) {
			var note = ui.art.text(false, 11, Ui.WHITE, width - 16, TextFormatAlign.LEFT);
			note.text = "- " + text;
			Ui.fitOneLine(note, width - 16, 11);
			note.x = ui.left() + 16;
			note.y = y;
			ui.texts.addChild(note);
			y += 16;
		}
		return y;
	}

	inline function showsHero(h:Int):Bool
		return Picks.shows(picks.heroes, h);

	function pickHeroes(picked:Array<Int>):Void {
		picks.heroes = picked;
		redraw();
	}

	/**
	 * The heroes to choose from: each one's icon in a square over its name, ALL before them, and the game's
	 * arrows at both ends. The heroes left out are faded. Returns where the rows start.
	 */
	function header(top:Float):Float {
		var headerTop = top + 82;
		var middle = headerTop + 17;
		var allX = ui.left() + ui.nameColumn - Ui.TILE / 2 - 2;
		var allLit = picks.heroes.length == 0;
		var all = ui.tile(allX, middle, allLit, function(_) {
			if (!allLit)
				pickHeroes([]);
		});
		var word = ui.art.text(true, 13, Ui.GOLD, Ui.TILE, TextFormatAlign.CENTER);
		word.text = "ALL";
		word.x = -Ui.TILE / 2;
		word.y = -word.textHeight / 2 - 2;
		var outlined = ui.art.labels();
		outlined.addChild(word);
		all.addChild(outlined);
		ui.arrows(allX - Ui.TILE / 2 - 12, ui.right() + 12, middle, function(step:Int) pickHeroes(Picks.stepped(picks.heroes, data.heroes.length, step)));
		for (h in 0...data.heroes.length) {
			var hero = data.heroes[h];
			var square = ui.tile(ui.columnX(h), middle, picks.heroes.indexOf(h) >= 0, function(ctrl:Bool) pickHeroes(Picks.clicked(picks.heroes, h, ctrl)));
			var icon = new Sprite();
			ui.art.hero(hero.constant, hero.skinId, ICON, icon);
			if (!hero.owned)
				Art.grey(icon);
			square.addChild(icon);
			if (!showsHero(h))
				square.alpha = 0.4;
			heroName(hero, h, headerTop + 38);
		}
		return headerTop + HEADER;
	}

	/**
	 * Two words may take two lines, but a word is never split: when its longest word is too wide for the
	 * column, the whole name gets a smaller font.
	 */
	function heroName(hero:HeroRow, h:Int, y:Float):Void {
		var width = ui.columnWidth();
		var name = ui.art.text(true, 10, hero.owned && showsHero(h) ? Ui.WHITE : Ui.DIM, width, TextFormatAlign.CENTER);
		var widest = 0.0;
		for (word in hero.name.split(" ")) {
			name.text = word;
			widest = Math.max(widest, name.textWidth);
		}
		name.multiline = true;
		name.wordWrap = true;
		name.height = 30;
		name.text = hero.name;
		if (widest > width - 4) {
			var format = name.getTextFormat();
			format.size = Std.int(Math.max(7, Math.floor(10 * (width - 4) / widest)));
			name.setTextFormat(format);
		}
		name.x = ui.columnX(h) - width / 2;
		name.y = y;
		if (!showsHero(h))
			name.alpha = 0.6;
		ui.texts.addChild(name);
	}

	/** Each hero's level, then the blue star: "150 ★", easier to read than a number inside the star. */
	function levelRow(y:Float):Float
		return starRow("LEVEL", y, h -> "" + h.level, (into) -> ui.art.levelStar("", STAR, into));

	/** Each hero's ascension, then the purple star. */
	function ascensionRow(y:Float):Float
		return starRow("ASCENSION", y, h -> "" + h.ascension, (into) -> ui.art.star("", STAR, into));

	function starRow(title:String, y:Float, number:HeroRow->String, icon:Sprite->Void):Float {
		ui.rowLabel(title, y, 30);
		for (h in 0...data.heroes.length) {
			var hero = data.heroes[h];
			if (!hero.owned || !showsHero(h))
				continue;
			var x = ui.columnX(h);
			var label = ui.art.text(false, 14, Ui.WHITE, 40, TextFormatAlign.RIGHT);
			label.text = number(hero);
			label.x = x - 40;
			Ui.centre(label, y, 30);
			ui.texts.addChild(label);
			var star = new Sprite();
			star.x = x + 2 + STAR / 2;
			star.y = y + 15;
			icon(star);
			ui.body.addChild(star);
		}
		return y + 30;
	}

	function footer(y:Float, title:String, text:HeroRow->String):Float {
		ui.rowLabel(title, y, 26);
		for (h in 0...data.heroes.length)
			if (data.heroes[h].owned && showsHero(h))
				ui.value(text(data.heroes[h]), ui.columnX(h), y, 26, Ui.WHITE);
		return y + 26;
	}

	/**
	 * A hero not unlocked yet: one note in the middle of its empty column, from the header to the table's
	 * end, so it never adds lines under the board (with six such heroes they ran off its bottom).
	 */
	function locked(top:Float, bottom:Float):Void {
		// As big as the longest word allows, so no word is cut in two.
		var width = ui.columnWidth();
		var probe = ui.art.text(false, 11, Ui.GOLD, 200, TextFormatAlign.LEFT);
		probe.text = "UNLOCKED";
		var size = Std.int(Math.min(11, 11 * (width - 7) / probe.textWidth));
		var notes:Array<TextField> = [];
		var tallest = 0.0;
		for (h in 0...data.heroes.length) {
			var hero = data.heroes[h];
			if (hero.owned || !showsHero(h))
				continue;
			var note = ui.art.text(false, size, Ui.GOLD, width, TextFormatAlign.CENTER);
			note.multiline = true;
			note.wordWrap = true;
			note.text = "NOT UNLOCKED YET\n\nBUY IT IN THE SHOP" + (hero.cost == "" ? "" : "\n\n" + hero.cost);
			note.height = note.textHeight + 6;
			note.x = ui.columnX(h) - width / 2;
			tallest = Math.max(tallest, note.height);
			notes.push(note);
			ui.texts.addChild(note);
		}
		for (note in notes)
			note.y = top + (bottom - top - tallest) / 2;
	}

	static function thousands(n:Int):String {
		var s = Std.string(n);
		var out = "";
		while (s.length > 3) {
			out = "," + s.substr(s.length - 3) + out;
			s = s.substr(0, s.length - 3);
		}
		return s + out;
	}
}
