package mods.hall_of_heroes;

import brain.uI.UIButton;
import dBGlobals.DBGlobal;
import facade.DBFacade;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/**
 * The Hall of Heroes board: the game's town popup stretched to a table of the eight heroes, with
 * three tabs: Ultimate Rampage trophies, boss trophies, experience. Layout after Ultimate Records'.
 */
class Board {
	static inline final W = 860.0;

	static inline final H = 530.0;

	static inline final SCALE = 1.7;

	static inline final CX = 380.0;

	static inline final CY = 253.0;

	static inline final POPUP_LAYER = 105;

	static inline final NAV_LAYER = "HALL_OF_HEROES";

	static inline final ESCAPE = 27;

	/** Above the game's key listeners (priority 0), so Esc reaches the board first. */
	static inline final ESC_PRIORITY = 1000;

	/** The Ultimate Rampage floors worth knowing, from the game's data (GemRewardAmount 25); 55 as players find it. */
	static inline final LEGENDARY_FLOOR = 16;

	static inline final GEM_FLOOR = 21;

	static inline final GEMS = 25;

	static inline final LAST_FLOOR = 55;

	static inline final MARGIN = 36.0;

	static inline final NAME_COLUMN = 150.0;

	static inline final BOSS_NAME_COLUMN = 250.0;

	/** The first column's width on the tab being built. */
	var nameColumn:Float = NAME_COLUMN;

	static inline final HEADER = 62.0;

	static inline final ICON = 34.0;

	static inline final BADGE = 20.0;

	/** A hero at both is complete: counted on the experience page's total. */
	static inline final MAX_ASCENSION = 10;

	static inline final MAX_LEVEL = 150;

	/** The stars beside the numbers of the level and ascension rows. */
	static inline final STAR = 22.0;

	static inline final GOLD = 0xFFCC00;

	static inline final WHITE = 0xFFFFFF;

	static inline final DIM = 0xB8A48C;

	/** The kill switches' table: where its rows start, slots per map, and the description box. */
	static inline final KILL_TOP = 100.0;

	static inline final KILL_SLOTS = 4;

	static inline final TIP_WIDTH = 280.0;

	static final TABS =["UR TROPHIES", "BOSS TROPHIES", "KILL SWITCHES", "EXPERIENCE"];

	/** The kill switches tab's views: this week by map, this week by floor, and every kill switch. */
	static final VIEWS = ["BY MAP", "BY FLOOR", "ALL"];

	static final VIEW_WIDTHS = [46.0, 56.0, 38.0];

	var facade:DBFacade;

	var art:Art;

	var data:Data;

	var onClose:Void->Void;

	var holder:Sprite;

	var frame:MovieClip;

	var body:Sprite;

	var texts:Sprite;

	var bodies:Array<Null<Sprite>> = [for (_ in TABS) null];

	var closeButton:UIButton;

	var tabs:Array<UIButton> = [];

	var artBounds:Null<Rectangle>;

	var open:Bool = true;

	/** Told the tab shown, so the board opens on it next time. */
	var onTab:Int->Void;

	/** The kill switches tab's view, and who is told when it changes, so it stays next time. */
	var killView:Int;

	var onView:Int->Void;

	/**
	 * Full screen, for a screenshot: no banner, tabs or buttons, and the table laid out again as wide as the
	 * screen's shape, so it fills the screen without being stretched. Esc or a click on it leaves.
	 */
	var full:Bool = false;

	/** The board's width: W, or wider in full screen. */
	var boardWidth:Float = W;

	/** In full screen the banner and the tabs' row are gone: the board's top moves down by this. */
	static inline final FULL_CUT = 44.0;

	/** In full screen, room left around the board, so its whole border shows on every side (8 cut the right one). */
	static inline final FULL_MARGIN = 20.0;

	/** In full screen the view buttons are gone: the table starts higher. */
	static inline final FULL_KILL_TOP = 78.0;

	/** In full screen the table's rows stretch down to here, above the notes. */
	static inline final FULL_ROWS_END = CY + H / 2 - 52;

	var resizeListener:Event->Void;

	var escListener:KeyboardEvent->Void;

	var clickListener:MouseEvent->Void;

	/** When the last click on the board was, in full screen: a second one soon after leaves it. */
	var lastClick:Float = 0;

	/** The game's menu layers under the board when it opened. */
	var below:Array<String> = [];

	/** The game's layers that the board took away on leaving, for the log. */
	public var freed(default, null):Array<String> = [];


	public function new(facade:DBFacade, art:Art, data:Data, firstTab:Int, onTab:Int->Void, firstView:Int, onView:Int->Void, onClose:Void->Void) {
		this.facade = facade;
		this.art = art;
		this.data = data;
		this.onTab = onTab;
		this.killView = firstView >= 0 && firstView < VIEWS.length ? firstView : 0;
		this.onView = onView;
		this.onClose = onClose;
		frame = art.popup();
		layoutFrame();
		for (i in 0...frame.numChildren) {
			var child = frame.getChildAt(i);
			if (child.visible)
				artBounds = artBounds == null ? child.getBounds(frame) : artBounds.union(child.getBounds(frame));
		}
		holder = new Sprite();
		holder.addChild(frame);
		// A press on the board stops here: in a dungeon the game would also take it as a click to walk or attack.
		for (type in [MouseEvent.MOUSE_DOWN, MouseEvent.RIGHT_MOUSE_DOWN, MouseEvent.MIDDLE_MOUSE_DOWN])
			holder.addEventListener(type, keepPress);
		clickListener = onClick;
		holder.addEventListener(MouseEvent.CLICK, clickListener);
		facade.sceneGraphManager.showPopupCurtain();
		facade.sceneGraphManager.addChild(holder, POPUP_LAYER);
		// Kept in fields, so the very same listeners are removed when the board closes.
		resizeListener = resize;
		escListener = onEsc;
		facade.stageRef.addEventListener(Event.RESIZE, resizeListener);
		// Esc is the board's own while it is open: before the game's listeners, so it never opens the game's menu.
		facade.stageRef.addEventListener(KeyboardEvent.KEY_DOWN, escListener, true, ESC_PRIORITY);
		facade.stageRef.addEventListener(KeyboardEvent.KEY_DOWN, escListener, false, ESC_PRIORITY);
		below = layers();
		facade.menuNavigationController.pushNewLayer(NAV_LAYER, back, closeButton);
		show(firstTab >= 0 && firstTab < TABS.length ? firstTab : 0);
	}

	/** The game's menu layers now, bottom first. */
	function layers():Array<String> {
		return [for (layer in facade.menuNavigationController.getAllCurrentLayers().split(", ")) if (layer != "") layer];
	}

	/** In full screen, two clicks on the board close together leave it, as RETURN does. */
	function onClick(_:MouseEvent):Void {
		if (!full)
			return;
		var now = haxe.Timer.stamp();
		if (now - lastClick < 0.4) {
			lastClick = 0;
			setFull(false);
		} else
			lastClick = now;
	}

	static function keepPress(event:MouseEvent):Void
		event.stopPropagation();

	function onEsc(event:KeyboardEvent):Void {
		if (event.keyCode != ESCAPE)
			return;
		event.stopImmediatePropagation();
		event.preventDefault();
		back();
	}

	/** Esc: out of full screen first, then the board closes. */
	function back():Void {
		if (full)
			setFull(false);
		else
			close();
	}

	function setFull(on:Bool):Void {
		full = on;
		closeButton.root.visible = !on;
		for (tab in tabs)
			tab.root.visible = !on;
		for (name in ["banner_title_label", "title_label"]) {
			var part = frame.getChildByName(name);
			if (part != null)
				part.visible = !on;
		}
		layoutFull();
	}

	/** Sizes the board for the screen's shape in full screen (or back to normal) and builds the tab again. */
	function layoutFull():Void {
		var wanted = full ? fullWidth() : W;
		var base = frame.getChildByName("popup_base");
		fit(base, wanted, full ? H - FULL_CUT : H);
		base.y = full ? CY + FULL_CUT / 2 : CY;
		boardWidth = wanted;
		hideTip();
		var old = bodies[2];
		if (old != null)
			frame.removeChild(old);
		bodies[2] = null;
		show(2);
	}


	/**
	 * Closes the board. `leaving`: the town or the dungeon is ending. The game then takes its own menu layers
	 * away, but cannot while the board's layer is on top of them; left behind, they keep a controller in its
	 * menu mode (the stick no longer moves the hero). So the layers that were under the board when it opened
	 * go with it.
	 */
	public function close(leaving:Bool = false):Void {
		if (!open)
			return;
		open = false;
		for (type in [MouseEvent.MOUSE_DOWN, MouseEvent.RIGHT_MOUSE_DOWN, MouseEvent.MIDDLE_MOUSE_DOWN])
			holder.removeEventListener(type, keepPress);
		holder.removeEventListener(MouseEvent.CLICK, clickListener);
		facade.stageRef.removeEventListener(KeyboardEvent.KEY_DOWN, escListener, true);
		facade.stageRef.removeEventListener(KeyboardEvent.KEY_DOWN, escListener, false);
		facade.stageRef.removeEventListener(Event.RESIZE, resizeListener);
		// Removed wherever it is: when a floor ends with the board open, the game's summary sits on top of it, and
		// popLayer only takes the top layer. Left behind, the layer kept the controller in its menu mode.
		facade.menuNavigationController.removeLayer(NAV_LAYER);
		if (leaving)
			for (layer in below)
				if (layers().indexOf(layer) >= 0) {
					facade.menuNavigationController.removeLayer(layer);
					freed.push(layer);
				}
		facade.sceneGraphManager.removeChild(holder);
		facade.sceneGraphManager.removePopupCurtain();
		closeButton.destroy();
		for (tab in tabs)
			tab.destroy();
		holder.removeChildren();
		onClose();
	}

	/** Fits the board to the screen, centred, at most at SCALE; in full screen, as big as the screen allows. */
	function resize(event:Event):Void {
		if (!open || holder.parent == null || artBounds == null)
			return;
		var stage = facade.stageRef;
		var a = holder.globalToLocal(stage.localToGlobal(new Point(0, 0)));
		var b = holder.globalToLocal(stage.localToGlobal(new Point(stage.stageWidth, stage.stageHeight)));
		var vw = Math.abs(b.x - a.x), vh = Math.abs(b.y - a.y);
		var bounds = artBounds;
		var scale = 1.0;
		if (full) {
			// The screen's shape changed (a resized window): lay the table out again for it.
			if (event != null && Math.abs(fullWidth() - boardWidth) > 1) {
				layoutFull();
				return;
			}
			bounds = frame.getChildByName("popup_base").getBounds(frame);
			scale = Math.min((vw - FULL_MARGIN * 2) / bounds.width, (vh - FULL_MARGIN * 2) / bounds.height);
		} else {
			var margin = Math.min(16.0, Math.min(vw, vh) * 0.04);
			scale = Math.min(SCALE, Math.min((vw - margin * 2) / bounds.width, (vh - margin * 2) / bounds.height));
		}
		frame.scaleX = frame.scaleY = scale;
		frame.x = Math.min(a.x, b.x) + vw / 2 - (bounds.x + bounds.width / 2) * scale;
		frame.y = Math.min(a.y, b.y) + vh / 2 - (bounds.y + bounds.height / 2) * scale;
	}

	function layoutFrame():Void {
		for (name in ["message_label", "left_button", "center_button", "right_button", "content"]) {
			var child = frame.getChildByName(name);
			if (child != null)
				child.visible = false;
		}
		var top = CY - H / 2;
		var base = frame.getChildByName("popup_base");
		fit(base, W, H);
		base.x = CX;
		base.y = CY;
		var banner = frame.getChildByName("banner_title_label");
		fit(banner, W * 0.7, banner.height * 1.3);
		banner.x = CX;
		banner.y = top - 4;
		var title = Art.field(frame, "title_label");
		var format = title.defaultTextFormat;
		format.size = 26;
		format.align = TextFormatAlign.CENTER;
		title.defaultTextFormat = format;
		title.width = W * 0.7;
		title.height = 42;
		title.x = CX - title.width / 2;
		title.y = banner.y - 17;
		title.text = "HALL OF HEROES";

		var cross:MovieClip = cast frame.getChildByName("close");
		cross.x = CX + W / 2 - 6;
		cross.y = top + 8;
		closeButton = new UIButton(facade, cross);
		closeButton.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
		closeButton.releaseCallback = function() close();

		for (i in 0...TABS.length) {
			var clip = art.tab();
			// Four tabs, right of the page total at the top left.
			clip.x = CX + 45 + (i - 1.5) * 148.0;
			clip.y = top + 56;
			var label = Art.field(clip, "label");
			if (label != null)
				label.text = TABS[i];
			frame.addChild(clip);
			var button = new UIButton(facade, clip);
			button.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
			button.selectedFilter = DBGlobal.UI_SELECTED_FILTER;
			button.releaseCallback = function() show(i);
			tabs.push(button);
		}
	}

	static function fit(art:DisplayObject, width:Float, height:Float):Void {
		art.scaleX = art.scaleY = 1;
		art.scaleX = width / art.width;
		art.scaleY = height / art.height;
	}

	/** Shows a tab, built the first time only. */
	function show(tab:Int):Void {
		onTab(tab);
		hideTip();
		for (i in 0...tabs.length) {
			tabs[i].selected = i == tab;
			if (bodies[i] != null)
				bodies[i].visible = i == tab;
		}
		if (bodies[tab] == null) {
			body = new Sprite();
			body.mouseEnabled = false;
			body.mouseChildren = false;
			bodies[tab] = body;
			frame.addChild(body);
			texts = art.labels();
			var top = CY - H / 2;
			switch (tab) {
				case 0:
					nameColumn = NAME_COLUMN;
					trophies(top, "ALL UR TROPHIES", Data.UR_NAMES, h -> h.urTrophies, 26, true, "ULTIMATE RAMPAGE: ONE TROPHY PER HERO AND MAP, ONCE EVER");
				case 1:
					// The bosses' names are long: a wider first column, and no level rows to make room.
					nameColumn = BOSS_NAME_COLUMN;
					trophies(top, "ALL BOSS TROPHIES", data.bossNames, h -> h.bossTrophies, 25, false, "CAMPAIGN BOSSES: ONE TROPHY PER HERO AND BOSS, ONCE EVER");
				case 2:
					nameColumn = NAME_COLUMN;
					killSwitches(top);
				default:
					nameColumn = NAME_COLUMN;
					experience(top);
			}
			body.addChild(texts);
		}
		resize(null);
	}

	function trophies(top:Float, title:String, rows:Array<String>, flags:HeroRow->Array<Bool>, rowHeight:Float, levels:Bool, explanation:String):Void {
		var earned = 0;
		for (hero in data.heroes)
			if (hero.owned)
				earned += Data.count(flags(hero));
		summary(top, title, earned, data.heroes.length * rows.length);
		var y = header(top);
		var total:HeroRow->String = h -> h.owned ? Data.count(flags(h)) + "/" + rows.length : "-";
		// With the level rows, the hero's numbers come first, under the heroes, then the maps.
		if (levels) {
			y = levelRow(y);
			y = ascensionRow(y);
			// The count with a small trophy, as the rows above have their stars.
			y = starRow("TROPHIES", y, total, (into) -> art.trophy(STAR - 2, into, true));
			y = line(y + 4) + 2;
		}
		for (r in 0...rows.length) {
			rowName(rows[r], y, rowHeight, r);
			for (h in 0...data.heroes.length) {
				var hero = data.heroes[h];
				if (!hero.owned) {
					value("-", columnX(h), y, rowHeight, DIM);
					continue;
				}
				var badge = new Sprite();
				badge.x = columnX(h);
				badge.y = y + rowHeight / 2;
				art.trophy(BADGE, badge, flags(hero)[r]);
				body.addChild(badge);
			}
			y += rowHeight;
		}
		y = line(y + 4);
		if (!levels)
			y = footer(y, "TROPHIES", total);
		var heroes = data.heroes.length, ur = Data.UR_NAMES.length, boss = data.bosses.length;
		notes(y + 4, [
			explanation + ": TROPHIES STAY AFTER ASCENDING",
			(heroes * (ur + boss)) + " TROPHIES IN ALL: " + (heroes * ur) + " UR + " + (heroes * boss) + " BOSS, " + (ur + boss) + " PER HERO ("
			+ ur + " UR + " + boss + " BOSS)"
		]);
	}

	/**
	 * Each Ultimate Rampage map's kill switches this week: icon, name and the floor it starts on. The
	 * pointer on one shows what it does.
	 */
	function killSwitches(top:Float):Void {
		body.mouseChildren = true;
		var week = art.text(true, 12, WHITE, NAME_COLUMN + 40, TextFormatAlign.LEFT);
		week.text = killView == 2 ? "EVERY ONE" : "THIS WEEK";
		week.x = left() + 4;
		week.y = top + 56;
		texts.addChild(week);
		var x = left() + 4;
		for (v in 0...(full ? 0 : VIEWS.length)) {
			button(VIEWS[v], x, top + 78, VIEW_WIDTHS[v], v == killView, function() {
				if (v == killView)
					return;
				killView = v;
				onView(v);
				// The tab is built again in the new view; its old texts and pictures go with it.
				hideTip();
				var old = bodies[2];
				if (old != null)
					frame.removeChild(old);
				bodies[2] = null;
				show(2);
			});
			x += VIEW_WIDTHS[v] + 4;
		}
		var any = Lambda.exists(data.killSwitches, s -> s.length > 0);
		var y = killView == 1 ? killsByFloor(top) : killView == 2 ? killsAll(top) : killsUnderFloors(top);
		y = line(y + 4);
		var lines = [
			killView == 2 ? "EVERY KILL SWITCH IN THE GAME, NOT ONLY THIS WEEK'S" : any ? "KILL SWITCHES CHANGE EVERY WEEK: POINT AT ONE TO SEE WHAT IT DOES" : "THE GAME HAS NOT RECEIVED THIS WEEK'S KILL SWITCHES YET"
		];
		if (killView != 2)
			lines.push("FLOOR " + LEGENDARY_FLOOR + ": A LEGENDARY CHEST, ONCE. FLOOR " + GEM_FLOOR + ": " + GEMS + " GEMS, ONCE. FLOOR " + LAST_FLOOR
				+ " IS THE LAST.");
		notes(y + 4, lines);
		button(full ? "RETURN" : "FULL SCREEN", right() - 110, y + 4, 110, false, function() setFull(!full));
	}

	/** A small button of the tab: gold when chosen. Returns its label. */
	function button(text:String, x:Float, y:Float, width:Float, chosen:Bool, pressed:Void->Void):TextField {
		var button = new Sprite();
		button.x = x;
		button.y = y;
		button.buttonMode = true;
		button.mouseChildren = false;
		button.graphics.beginFill(chosen ? 0x6B3A12 : 0x000000, chosen ? 0.9 : 0.35);
		button.graphics.lineStyle(1, GOLD, chosen ? 1 : 0.4);
		button.graphics.drawRoundRect(0, 0, width, 18, 6, 6);
		button.graphics.endFill();
		var label = art.text(true, 9, chosen ? GOLD : WHITE, width, TextFormatAlign.CENTER);
		label.text = text;
		fitOneLine(label, width, 9);
		label.y = 1;
		button.addChild(label);
		button.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
			event.stopPropagation();
			pressed();
		});
		body.addChild(button);
		return label;
	}

	/** Every kill switch the game has, two columns of icon, name and what it does; read when the view opens. */
	function killsAll(top:Float):Float {
		var all = Data.allKillSwitches(facade);
		var perColumn = Math.ceil(all.length / 2);
		var width = (right() - left()) / 2;
		var y = top + killTop();
		var row = full ? Math.min(40.0, (FULL_ROWS_END - y) / Math.max(1, perColumn)) : Math.min(28.0, 390.0 / Math.max(1, perColumn));
		for (i in 0...all.length) {
			var kill = all[i];
			var x = left() + width * Std.int(i / perColumn);
			var at = y + row * (i % perColumn);
			if (i < perColumn && i % 2 == 0) {
				var stripe = new Sprite();
				stripe.graphics.beginFill(0x000000, 0.12);
				stripe.graphics.drawRect(left(), at, right() - left(), row);
				stripe.graphics.endFill();
				body.addChild(stripe);
			}
			var icon = new Sprite();
			icon.x = x + 14;
			icon.y = at + row / 2;
			art.icon(kill.iconFile, kill.iconName, row - 6, icon);
			body.addChild(icon);
			var name = art.text(true, 10, GOLD, width - 36, TextFormatAlign.LEFT);
			name.text = kill.name;
			fitOneLine(name, width - 36, 10);
			name.x = x + 30;
			name.y = at - 1;
			texts.addChild(name);
			var what = art.text(false, 9, WHITE, width - 36, TextFormatAlign.LEFT);
			what.text = kill.description == "" ? "-" : kill.description;
			fitOneLine(what, width - 36, 9);
			what.x = x + 30;
			what.y = at + row / 2 - 2;
			texts.addChild(what);
		}
		return y + row * perColumn;
	}

	/** By floor: the maps across the top, a row per first floor, icon over name in each cell. */
	function killsByFloor(top:Float):Float {
		var floorColumn = 90.0;
		var width = (right() - left() - floorColumn) / Data.UR_NAMES.length;
		var y = top + killTop() + 6;
		for (m in 0...Data.UR_NAMES.length) {
			var name = art.text(true, 10, GOLD, width, TextFormatAlign.CENTER);
			name.text = Data.UR_NAMES[m];
			fitOneLine(name, width, 10);
			name.x = left() + floorColumn + width * m;
			name.y = y;
			texts.addChild(name);
		}
		y += 26;
		var row = full ? Math.max(76.0, (FULL_ROWS_END - y) / KILL_SLOTS) : 76.0;
		for (k in 0...KILL_SLOTS) {
			rowName("FLOOR " + floorOf(k), y, row, k);
			for (m in 0...Data.UR_NAMES.length) {
				var switches = data.killSwitches[m];
				var x = left() + floorColumn + width * m;
				if (k >= switches.length) {
					value("-", x + width / 2, y, row, DIM);
					continue;
				}
				var kill = switches[k];
				hitArea(kill, x, y, width - 2, row, function(cell) {
					var icon = new Sprite();
					icon.x = (width - 2) / 2;
					icon.y = 22;
					art.icon(kill.iconFile, kill.iconName, 32, icon);
					cell.addChild(icon);
				});
				var name = art.text(true, 8, WHITE, width - 2, TextFormatAlign.CENTER);
				name.multiline = true;
				name.wordWrap = true;
				name.height = 30;
				name.text = kill.name;
				name.x = x;
				name.y = y + 42;
				texts.addChild(name);
			}
			y += row;
		}
		return y;
	}

	/** By map (the first view): a row per map under one header of first floors; names on one line. */
	function killsUnderFloors(top:Float):Float {
		var y = top + killTop();
		for (k in 0...KILL_SLOTS) {
			var head = art.text(true, 11, GOLD, killWidth(), TextFormatAlign.LEFT);
			head.text = "FLOOR " + floorOf(k);
			head.x = left() + nameColumn + killWidth() * k + 6;
			head.y = y;
			texts.addChild(head);
		}
		y += 22;
		var row = full ? Math.max(38.0, (FULL_ROWS_END - y) / Data.UR_NAMES.length) : 38.0;
		for (m in 0...Data.UR_NAMES.length) {
			rowName(Data.UR_NAMES[m], y, row, m);
			var switches = data.killSwitches[m];
			if (switches.length == 0)
				value("-", left() + nameColumn + killWidth() / 2, y, row, DIM);
			for (k in 0...switches.length) {
				var kill = switches[k];
				var x = left() + nameColumn + killWidth() * k;
				hitArea(kill, x, y, killWidth() - 4, row, function(cell) {
					var icon = new Sprite();
					icon.x = 18;
					icon.y = row / 2;
					art.icon(kill.iconFile, kill.iconName, 32, icon);
					cell.addChild(icon);
				});
				var name = art.text(true, 11, WHITE, killWidth() - 44, TextFormatAlign.LEFT);
				name.text = kill.name;
				fitOneLine(name, killWidth() - 44, 11);
				name.x = x + 38;
				centre(name, y, row);
				texts.addChild(name);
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

	/** A smaller font for a text too wide for one line, the whole text on it. */
	static function fitOneLine(label:TextField, width:Float, size:Int):Void {
		if (label.textWidth <= width - 4)
			return;
		var format = label.getTextFormat();
		format.size = Std.int(Math.max(7, Math.floor(size * (width - 4) / label.textWidth)));
		label.setTextFormat(format);
	}

	/** A kill switch's hit area, for its description; `fill` adds its art. */
	function hitArea(kill:KillSwitch, x:Float, y:Float, width:Float, height:Float, fill:Sprite->Void):Void {
		var cell = new Sprite();
		cell.x = x;
		cell.y = y;
		cell.mouseChildren = false;
		cell.graphics.beginFill(0x000000, 0);
		cell.graphics.drawRect(0, 0, width, height);
		cell.graphics.endFill();
		fill(cell);
		cell.addEventListener(MouseEvent.MOUSE_OVER, function(_) showTip(kill, cell, height));
		cell.addEventListener(MouseEvent.MOUSE_OUT, function(_) hideTip());
		body.addChild(cell);
	}

	inline function killWidth():Float
		return (right() - left() - nameColumn) / KILL_SLOTS;

	/** The description box, made once per board and moved to the kill switch pointed at. */
	var tip:Null<Sprite>;

	var tipTitle:TextField;

	var tipText:TextField;

	function showTip(kill:KillSwitch, cell:Sprite, cellHeight:Float):Void {
		if (tip == null) {
			tip = new Sprite();
			tip.mouseEnabled = false;
			tip.mouseChildren = false;
			tipTitle = art.text(true, 13, GOLD, TIP_WIDTH - 16, TextFormatAlign.LEFT);
			tipText = art.text(false, 12, WHITE, TIP_WIDTH - 16, TextFormatAlign.LEFT);
			tipText.multiline = true;
			tipText.wordWrap = true;
			tipTitle.x = tipText.x = 8;
			tipTitle.y = 6;
			tipText.y = 28;
			tip.addChild(tipTitle);
			tip.addChild(tipText);
		}
		tipTitle.text = kill.name;
		tipText.text = kill.description == "" ? "-" : kill.description;
		tipText.height = tipText.textHeight + 8;
		var height = tipText.y + tipText.height + 6;
		tip.graphics.clear();
		tip.graphics.lineStyle(1.5, GOLD, 0.8);
		tip.graphics.beginFill(0x1E120A, 0.95);
		tip.graphics.drawRoundRect(0, 0, TIP_WIDTH, height, 12, 12);
		tip.graphics.endFill();
		tip.x = Math.min(cell.x, right() - TIP_WIDTH);
		// Under the kill switch, or above it near the bottom of the board.
		tip.y = cell.y + cellHeight + height > CY + H / 2 - 10 ? cell.y - height - 2 : cell.y + cellHeight + 2;
		tip.visible = true;
		frame.addChild(tip);
	}

	function hideTip():Void {
		if (tip != null)
			tip.visible = false;
	}

	function experience(top:Float):Void {
		summary(top, "ALL MAXED HEROES", Lambda.count(data.heroes, h -> h.owned && h.ascension >= MAX_ASCENSION && h.level >= MAX_LEVEL), data.heroes.length);
		var y = header(top);
		var rowHeight = 30.0;
		// Ascension first: it sets the level cap the rows under it count to.
		y = ascensionRow(y);
		y = levelRow(y);
		var rows:Array<{name:String, text:HeroRow->String}> = [
			{name: "EXPERIENCE", text: h -> thousands(h.xp)},
			{name: "NEXT LEVEL AT", text: h -> h.capped ? "MAX" : h.nextXp < 0 ? "-" : thousands(h.nextXp)},
			{name: "TO NEXT LEVEL", text: h -> h.capped ? "ASCEND" : h.nextXp < 0 ? "-" : thousands(h.nextXp - h.xp)},
			// At the cap, XP past the level's start counts for nothing: ascending starts again at level 1.
			{name: "LOST PAST CAP", text: h -> h.capped && h.xp > h.levelXp ? thousands(h.xp - h.levelXp) : "-"}
		];
		for (r in 0...rows.length) {
			rowName(rows[r].name, y, rowHeight, r);
			for (h in 0...data.heroes.length) {
				var hero = data.heroes[h];
				var text = hero.owned ? rows[r].text(hero) : "-";
				value(text, columnX(h), y, rowHeight, text == "MAX" || text == "ASCEND" ? GOLD : hero.owned ? WHITE : DIM);
			}
			y += rowHeight;
		}
		y = line(y + 4);
		y = guide(y + 4, "LEVEL CAP AND XP", [
			"LEVEL CAP: 100, +5 PER ASCENSION, UP TO 150 AT ASCENSION " + MAX_ASCENSION + ".",
			"XP PAST THE CAP IS LOST: ASCENDING SENDS THE HERO BACK TO LEVEL 1, AND NONE OF IT IS GIVEN BACK.",
			"AT LEVEL 100 OR MORE A HERO CAN USE WEAPONS OF ANY LEVEL, EVEN LEVEL 150."
		]);
		y = guide(y + 4, "ASCENSION", [
			"UP TO ASCENSION " + MAX_ASCENSION + ": EACH ONE RAISES THE LEVEL CAP BY 5, AND THOSE 5 LEVELS GIVE +10 TRAINING POINTS.",
			"AFTER ASCENSION " + MAX_ASCENSION + ": NO NEW TRAINING POINTS, THE CAP STAYS 150, WEAPONS STAY AT LEVEL 150 MAX.",
			"ASCENDING PAST " + MAX_ASCENSION + " STILL COUNTS: GEMS ON LEVEL UP.",
			"AFTER ASCENDING, THE WEEKLY UR RESETS: EVERY CHEST AND THE GEMS CAN BE WON AGAIN THE SAME WEEK.",
			"A TROPHY IS ONCE EVER PER HERO AND MAP: IT DOES NOT RESET WHEN ASCENDING. UNLOCKED MAPS LOCK AGAIN.",
			"EACH ASCENSION NOW GIVES YOUR HERO 5% MORE XP FROM ENEMIES KILLED, UP TO 50%."
		]);
		notes(y + 2, []);
	}

	/** A titled group of short lines, for the experience page's room under its table. */
	function guide(y:Float, title:String, lines:Array<String>):Float {
		var head = art.text(true, 12, GOLD, right() - left(), TextFormatAlign.LEFT);
		head.text = title;
		head.x = left() + 8;
		head.y = y;
		texts.addChild(head);
		y += 20;
		for (text in lines) {
			var note = art.text(false, 11, WHITE, right() - left() - 16, TextFormatAlign.LEFT);
			note.text = "- " + text;
			fitOneLine(note, right() - left() - 16, 11);
			note.x = left() + 16;
			note.y = y;
			texts.addChild(note);
			y += 16;
		}
		return y;
	}

	/**
	 * The page's total at its top left: its title, "72/72", and "(100%)" under it. A hero not unlocked
	 * yet counts as missing.
	 */
	function summary(top:Float, title:String, done:Int, all:Int):Void {
		var y = top + 52;
		for (line in [
			{text: title, size: 12, color: WHITE},
			{text: done + "/" + all, size: 20, color: GOLD},
			{text: "(" + (all == 0 ? 0 : Math.floor(done * 100 / all)) + "%)", size: 16, color: GOLD}
		]) {
			var label = art.text(true, line.size, line.color, NAME_COLUMN + 40, TextFormatAlign.LEFT);
			label.text = line.text;
			label.x = left() + 4;
			label.y = y;
			texts.addChild(label);
			y += line.size * 1.5;
		}
	}

	/** Hero icons and names; returns where the rows start. */
	function header(top:Float):Float {
		var headerTop = top + 82;
		for (h in 0...data.heroes.length) {
			var hero = data.heroes[h];
			var x = columnX(h);
			var icon = new Sprite();
			icon.x = x;
			icon.y = headerTop + ICON / 2;
			art.hero(hero.constant, hero.skinId, ICON, icon);
			if (!hero.owned)
				Art.grey(icon);
			body.addChild(icon);
			// Two words may take two lines, but a word is never split: when its longest word is too
			// wide for the column, the whole name gets a smaller font.
			var name = art.text(true, 10, hero.owned ? WHITE : DIM, columnWidth(), TextFormatAlign.CENTER);
			var widest = 0.0;
			for (word in hero.name.split(" ")) {
				name.text = word;
				widest = Math.max(widest, name.textWidth);
			}
			var size = widest > columnWidth() - 4 ? Math.max(7, Math.floor(10 * (columnWidth() - 4) / widest)) : 10;
			name.multiline = true;
			name.wordWrap = true;
			name.height = 30;
			name.text = hero.name;
			var format = name.getTextFormat();
			format.size = size;
			name.setTextFormat(format);
			name.x = x - columnWidth() / 2;
			name.y = headerTop + ICON + 4;
			texts.addChild(name);
		}
		return headerTop + HEADER;
	}

	/** Each hero's level, then the blue star: "150 ★", easier to read than a number inside the star. */
	function levelRow(y:Float):Float {
		return starRow("LEVEL", y, h -> "" + h.level, (into) -> art.levelStar("", STAR, into));
	}

	/** Each hero's ascension, then the purple star. */
	function ascensionRow(y:Float):Float {
		return starRow("ASCENSION", y, h -> "" + h.ascension, (into) -> art.star("", STAR, into));
	}

	function starRow(title:String, y:Float, number:HeroRow->String, icon:Sprite->Void):Float {
		rowLabel(title, y, 30);
		for (h in 0...data.heroes.length) {
			var hero = data.heroes[h];
			if (!hero.owned) {
				value("-", columnX(h), y, 30, DIM);
				continue;
			}
			var x = columnX(h);
			var label = art.text(false, 14, WHITE, 40, TextFormatAlign.RIGHT);
			label.text = number(hero);
			label.x = x - 40;
			centre(label, y, 30);
			texts.addChild(label);
			var star = new Sprite();
			star.x = x + 2 + STAR / 2;
			star.y = y + 15;
			icon(star);
			body.addChild(star);
		}
		return y + 30;
	}

	function footer(y:Float, title:String, text:HeroRow->String):Float {
		rowLabel(title, y, 26);
		for (h in 0...data.heroes.length) {
			var t = text(data.heroes[h]);
			value(t, columnX(h), y, 26, t == "-" ? DIM : WHITE);
		}
		return y + 26;
	}

	/** The explanation's lines, then a line for each hero not unlocked yet. */
	function notes(y:Float, explanation:Array<String>):Void {
		var lines = explanation.copy();
		for (hero in data.heroes)
			if (!hero.owned)
				lines.push(hero.name + " NOT UNLOCKED YET: BUY IT IN THE SHOP TO UNLOCK IT" + (hero.cost == "" ? "" : " (COST: " + hero.cost + ")"));
		for (text in lines) {
			var note = art.text(false, 11, GOLD, right() - left(), TextFormatAlign.LEFT);
			note.text = text;
			note.x = left() + 8;
			note.y = y;
			texts.addChild(note);
			y += 18;
		}
	}

	function rowName(name:String, y:Float, height:Float, index:Int):Void {
		if (index % 2 == 0) {
			var stripe = new Sprite();
			stripe.graphics.beginFill(0x000000, 0.12);
			stripe.graphics.drawRect(left(), y, right() - left(), height);
			stripe.graphics.endFill();
			body.addChild(stripe);
		}
		var label = art.text(true, 12, GOLD, nameColumn, TextFormatAlign.LEFT);
		label.text = name;
		label.x = left() + 8;
		centre(label, y, height);
		texts.addChild(label);
	}

	function rowLabel(name:String, y:Float, height:Float):Void {
		var label = art.text(true, 11, GOLD, nameColumn, TextFormatAlign.LEFT);
		label.text = name;
		label.x = left() + 8;
		centre(label, y, height);
		texts.addChild(label);
	}

	function value(text:String, x:Float, y:Float, height:Float, color:Int):Void {
		var label = art.text(false, 14, color, columnWidth(), TextFormatAlign.CENTER);
		label.text = text;
		label.x = x - columnWidth() / 2;
		centre(label, y, height);
		texts.addChild(label);
	}

	function line(y:Float):Float {
		var rule = new Sprite();
		rule.graphics.lineStyle(1.5, GOLD, 0.6);
		rule.graphics.moveTo(left(), y);
		rule.graphics.lineTo(right(), y);
		body.addChild(rule);
		return y + 2;
	}

	static function centre(label:TextField, y:Float, height:Float):Void
		label.y = y + (height - label.textHeight) / 2 - 2;

	static function thousands(n:Int):String {
		var s = Std.string(n);
		var out = "";
		while (s.length > 3) {
			out = "," + s.substr(s.length - 3) + out;
			s = s.substr(0, s.length - 3);
		}
		return s + out;
	}

	/** Where the kill switches' table starts under the board's top. */
	inline function killTop():Float
		return full ? FULL_KILL_TOP : KILL_TOP;

	/** The board's width in full screen: the screen's shape, inside its margin, at the board's height. */
	function fullWidth():Float {
		var stage = facade.stageRef;
		var a = holder.globalToLocal(stage.localToGlobal(new Point(0, 0)));
		var b = holder.globalToLocal(stage.localToGlobal(new Point(stage.stageWidth, stage.stageHeight)));
		var vw = Math.abs(b.x - a.x) - FULL_MARGIN * 2, vh = Math.abs(b.y - a.y) - FULL_MARGIN * 2;
		return Math.max(W, (H - FULL_CUT) * vw / Math.max(1, vh));
	}

	inline function left():Float
		return CX - boardWidth / 2 + MARGIN;

	inline function right():Float
		return CX + boardWidth / 2 - MARGIN;

	function columnWidth():Float
		return (right() - left() - nameColumn) / Data.HERO_IDS.length;

	function columnX(h:Int):Float
		return left() + nameColumn + columnWidth() * h + columnWidth() / 2;
}
