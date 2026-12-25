package mods.hall_of_heroes;

import facade.DBFacade;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextFormatAlign;

/** The KILL SWITCHES page: this week's by map or by floor, and a guide to every one in the game. */
class Kills {
	/** The floors to finish for the legendary chest, the gems and the trophy, as Ultimate Records shows them. */
	static inline final LEGENDARY_FLOOR = 15;

	static inline final GEM_FLOOR = 20;

	static inline final GEMS = 25;

	static inline final TROPHY_FLOOR = 25;

	/** The icons beside them. */
	static inline final GOAL_ICON = 19.0;

	static final VIEWS = ["BY MAP", "BY FLOOR", "ALL"];

	/** Their buttons: this week's two side by side, ALL under the middle of them. */
	static inline final VIEW_TOP = 56.0;

	static inline final VIEW_STEP = 20.0;

	static inline final VIEW_WIDTH = 62.0;

	static inline final VIEW_GAP = 4.0;

	static inline final BY_FLOOR = 1;

	static inline final ALL = 2;

	/** Where the table starts under the board's top; in full screen it is all there is, from its top to its bottom. */
	static inline final TOP = 84.0;

	static inline final FULL_TOP = 60.0;

	/** The guide to every one starts lower, under the buttons, and its rows share this height. */
	static inline final ALL_TOP = 100.0;

	static inline final ALL_HEIGHT = 372.0;

	/** Kill switches a map has. */
	static inline final SLOTS = 4;

	/** By floor: a map's picture over its name. */
	static inline final PICTURE = 24.0;

	var ui:Ui;

	var facade:DBFacade;

	var data:Data;

	var picks:Picks;

	/** The view shown, and who is told when it changes, so it stays next time. */
	var view:Int;

	var onView:Int->Void;

	/** Draws the pages again, after a choice. */
	var redraw:Void->Void;

	public function new(ui:Ui, facade:DBFacade, data:Data, picks:Picks, firstView:Int, onView:Int->Void, redraw:Void->Void) {
		this.ui = ui;
		this.facade = facade;
		this.data = data;
		this.picks = picks;
		this.view = firstView >= 0 && firstView < VIEWS.length ? firstView : 0;
		this.onView = onView;
		this.redraw = redraw;
	}

	public function build(top:Float):Void {
		if (ui.bare) {
			table(top + FULL_TOP);
			return;
		}
		var week = ui.art.text(true, 12, Ui.WHITE, Ui.NAME_COLUMN + 40, TextFormatAlign.LEFT);
		week.text = view == ALL ? "EVERY ONE" : "THIS WEEK";
		week.x = ui.left() + 4;
		week.y = top + 35;
		ui.texts.addChild(week);
		var y = ui.line(table(top + (view == ALL ? ALL_TOP : TOP)) + 4);
		// After the table: by floor, the first map's place to click reaches under ALL.
		for (v in 0...VIEWS.length) {
			var x = ui.left() + 4 + (VIEW_WIDTH + VIEW_GAP) * (v == ALL ? 0.5 : v);
			ui.button(ui.body, VIEWS[v], x, top + VIEW_TOP + (v == ALL ? VIEW_STEP : 0), VIEW_WIDTH, v == view, function() {
				if (v == view)
					return;
				view = v;
				onView(v);
				redraw();
			});
		}
		var any = Lambda.exists(data.killSwitches, s -> s.length > 0);
		ui.notes(y + 4, [
			view == ALL ? "EVERY KILL SWITCH IN THE GAME, NOT ONLY THIS WEEK'S" : any ? "KILL SWITCHES CHANGE EVERY WEEK: POINT AT ONE TO SEE WHAT IT DOES" : "THE GAME HAS NOT RECEIVED THIS WEEK'S KILL SWITCHES YET"
		]);
		if (view == ALL)
			return;
		var next = ui.left() + 8;
		next = goal(0, "LEGENDARY CHEST: FINISH FLOOR " + LEGENDARY_FLOOR, next, y + 23);
		next = goal(1, GEMS + " GEMS: FINISH FLOOR " + GEM_FLOOR, next, y + 23);
		goal(2, "TROPHY: FINISH FLOOR " + TROPHY_FLOOR, next, y + 23);
	}

	/**
	 * Where the rows end in full screen. Not a constant: made from another class's constants, it came out wrong
	 * when that class was not loaded yet.
	 */
	static function fullRowsEnd():Float
		return Ui.CY + Ui.H / 2 - 18;

	/** The view's table from `y`; returns where it ends. */
	function table(y:Float):Float
		return view == BY_FLOOR ? byFloor(y) : view == ALL ? everyOne(y) : byMap(y);

	/** A goal's icon and text at `x`; returns where the next one starts. */
	function goal(which:Int, text:String, x:Float, y:Float):Float {
		var icon = new Sprite();
		icon.x = x + GOAL_ICON / 2;
		icon.y = y + 8;
		ui.art.goal(which, GOAL_ICON, icon);
		ui.body.addChild(icon);
		var label = ui.art.text(false, 11, Ui.GOLD, 260, TextFormatAlign.LEFT);
		label.text = text;
		label.x = x + GOAL_ICON + 4;
		label.y = y;
		ui.texts.addChild(label);
		return label.x + label.textWidth + 24;
	}

	function pickMaps(picked:Array<Int>):Void {
		picks.maps = picked;
		redraw();
	}

	/** Every kill switch the game has, two columns of icon, name and what it does; read when the view opens. */
	function everyOne(y:Float):Float {
		var all = Data.allKillSwitches(facade);
		var perColumn = Math.ceil(all.length / 2);
		var width = (ui.right() - ui.left()) / 2;
		var row = ui.bare ? Math.min(40.0, (fullRowsEnd() - y) / Math.max(1, perColumn)) : Math.min(28.0, ALL_HEIGHT / Math.max(1, perColumn));
		for (i in 0...all.length) {
			var kill = all[i];
			var x = ui.left() + width * Std.int(i / perColumn);
			var at = y + row * (i % perColumn);
			if (i < perColumn && i % 2 == 0)
				ui.stripe(at, row);
			var icon = new Sprite();
			icon.x = x + 14;
			icon.y = at + row / 2;
			ui.art.icon(kill.iconFile, kill.iconName, row - 6, icon);
			ui.body.addChild(icon);
			var name = ui.art.text(true, 10, Ui.GOLD, width - 36, TextFormatAlign.LEFT);
			name.text = kill.name;
			Ui.fitOneLine(name, width - 36, 10);
			name.x = x + 30;
			name.y = at - 1;
			ui.texts.addChild(name);
			var what = ui.art.text(false, 9, Ui.WHITE, width - 36, TextFormatAlign.LEFT);
			what.text = kill.description == "" ? "-" : kill.description;
			Ui.fitOneLine(what, width - 36, 9);
			what.x = x + 30;
			what.y = at + row / 2 - 2;
			ui.texts.addChild(what);
		}
		return y + row * perColumn;
	}

	/** By floor: the maps to choose across the top, a row per first floor, icon over name in each cell. */
	function byFloor(y:Float):Float {
		var floorColumn = 90.0;
		var width = (ui.right() - ui.left() - floorColumn) / Data.UR_NAMES.length;
		for (m in 0...Data.UR_NAMES.length)
			mapHead(m, ui.left() + floorColumn + width * m, y, width);
		y += PICTURE + 24;
		var row = ui.bare ? Math.max(76.0, (fullRowsEnd() - y) / SLOTS) : 76.0;
		// The icon over a name of up to two lines, in the middle of the row; bigger in full screen's taller rows.
		var size = ui.bare ? 44.0 : 32.0;
		var font = ui.bare ? 10 : 8;
		var lines = font * 2.6;
		var iconTop = (row - size - 3 - lines) / 2;
		for (k in 0...SLOTS) {
			ui.rowName("FLOOR " + floorOf(k), y, row, k);
			for (m in 0...Data.UR_NAMES.length) {
				if (!Picks.shows(picks.maps, m))
					continue;
				var switches = data.killSwitches[m];
				var x = ui.left() + floorColumn + width * m;
				if (k >= switches.length) {
					ui.value("-", x + width / 2, y, row, Ui.DIM);
					continue;
				}
				var kill = switches[k];
				cell(kill, x, y, width - 2, row, (width - 2) / 2, iconTop + size / 2, size);
				var name = ui.art.text(true, font, Ui.WHITE, width - 2, TextFormatAlign.CENTER);
				// A size its longest word fits at, or that word would break in two.
				var fits = font;
				for (word in kill.name.split(" ")) {
					name.text = word;
					if (name.textWidth > width - 7)
						fits = Std.int(Math.min(fits, font * (width - 7) / name.textWidth));
				}
				name.multiline = true;
				name.wordWrap = true;
				name.height = lines + 8;
				name.text = kill.name;
				if (fits < font) {
					var format = name.getTextFormat();
					format.size = fits;
					name.setTextFormat(format);
				}
				name.x = x;
				name.y = y + iconTop + size + 1;
				ui.texts.addChild(name);
			}
			y += row;
		}
		return y;
	}

	/** A map to choose at the head of its column: its picture over its name. */
	function mapHead(m:Int, x:Float, y:Float, width:Float):Void {
		var shown = Picks.shows(picks.maps, m);
		var chosen = picks.maps.indexOf(m) >= 0;
		var head = new Sprite();
		head.x = x;
		head.y = y;
		head.graphics.beginFill(0x000000, 0);
		head.graphics.drawRect(0, 0, width, PICTURE + 20);
		head.graphics.endFill();
		ui.nodePicture(Data.UR_PICTURES[m], (width - PICTURE) / 2, 1, PICTURE, chosen, shown, head);
		Ui.clickable(head, function(ctrl:Bool) pickMaps(Picks.clicked(picks.maps, m, ctrl)));
		ui.body.addChild(head);
		var name = ui.art.text(true, 10, !shown ? Ui.DIM : chosen ? Ui.WHITE : Ui.GOLD, width, TextFormatAlign.CENTER);
		name.text = Data.UR_NAMES[m];
		Ui.fitOneLine(name, width, 10);
		name.x = x;
		name.y = y + PICTURE + 3;
		if (!shown)
			name.alpha = 0.6;
		ui.texts.addChild(name);
	}

	/** By map (the first view): a row per map to choose, under one header of first floors; names on one line. */
	function byMap(y:Float):Float {
		var width = (ui.right() - ui.left() - ui.nameColumn) / SLOTS;
		var first = ui.left() + ui.nameColumn;
		for (k in 0...SLOTS) {
			var head = ui.art.text(true, 11, Ui.GOLD, width, TextFormatAlign.LEFT);
			head.text = "FLOOR " + floorOf(k);
			head.x = first + width * k + 6;
			head.y = y;
			ui.texts.addChild(head);
		}
		y += 22;
		var row = ui.bare ? Math.max(38.0, (fullRowsEnd() - y) / Data.UR_NAMES.length) : 38.0;
		for (m in 0...Data.UR_NAMES.length) {
			ui.rowChoice(Data.UR_NAMES[m], y, row, m, picks.maps, Data.UR_PICTURES[m], pickMaps);
			var switches = Picks.shows(picks.maps, m) ? data.killSwitches[m] : [];
			if (switches.length == 0 && Picks.shows(picks.maps, m))
				ui.value("-", first + width / 2, y, row, Ui.DIM);
			for (k in 0...switches.length) {
				var kill = switches[k];
				var x = first + width * k;
				cell(kill, x, y, width - 4, row, 18, row / 2, 32);
				var name = ui.art.text(true, 11, Ui.WHITE, width - 44, TextFormatAlign.LEFT);
				name.text = kill.name;
				Ui.fitOneLine(name, width - 44, 11);
				name.x = x + 38;
				Ui.centre(name, y, row);
				ui.texts.addChild(name);
			}
			y += row;
		}
		return y;
	}

	/** The first floor of the kill switches in slot `k`: the same for every map. */
	function floorOf(k:Int):String {
		for (switches in data.killSwitches)
			if (k < switches.length && switches[k].floor > 0)
				return "" + switches[k].floor;
		return "?";
	}

	/** A kill switch's cell, with its icon of a `size` centred on a point of it; the mouse on it shows what it does. */
	function cell(kill:KillSwitch, x:Float, y:Float, width:Float, height:Float, iconX:Float, iconY:Float, size:Float):Void {
		var area = new Sprite();
		area.x = x;
		area.y = y;
		area.mouseChildren = false;
		area.graphics.beginFill(0x000000, 0);
		area.graphics.drawRect(0, 0, width, height);
		area.graphics.endFill();
		var icon = new Sprite();
		icon.x = iconX;
		icon.y = iconY;
		ui.art.icon(kill.iconFile, kill.iconName, size, icon);
		area.addChild(icon);
		area.addEventListener(MouseEvent.ROLL_OVER, function(_) ui.showTip(kill, area, height));
		area.addEventListener(MouseEvent.ROLL_OUT, function(_) ui.hideTip());
		ui.body.addChild(area);
	}
}
