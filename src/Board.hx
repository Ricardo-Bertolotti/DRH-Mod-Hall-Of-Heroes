package mods.heroes_info;

import brain.uI.UIButton;
import dBGlobals.DBGlobal;
import facade.DBFacade;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/**
 * The Heroes Information board: the game's town popup stretched to a table of the eight heroes, with
 * three tabs: Ultimate Rampage trophies, boss trophies, experience. Layout after Ultimate Records'.
 */
class Board {
	static inline final W = 860.0;

	static inline final H = 530.0;

	static inline final SCALE = 1.7;

	static inline final CX = 380.0;

	static inline final CY = 253.0;

	static inline final POPUP_LAYER = 105;

	static inline final NAV_LAYER = "HEROES_INFORMATION";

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

	/** The kill switches' table: where its rows start, their height, icons, slots per row, and the description box. */
	static inline final KILL_TOP = 100.0;

	static inline final KILL_ROW = 40.0;

	static inline final KILL_ICON = 28.0;

	static inline final KILL_SLOTS = 4;

	static inline final TIP_WIDTH = 280.0;

	static final TABS =["UR TROPHIES", "BOSS TROPHIES", "KILL SWITCHES", "EXPERIENCE"];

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

	public function new(facade:DBFacade, art:Art, data:Data, firstTab:Int, onTab:Int->Void, onClose:Void->Void) {
		this.facade = facade;
		this.art = art;
		this.data = data;
		this.onTab = onTab;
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
		facade.sceneGraphManager.showPopupCurtain();
		facade.sceneGraphManager.addChild(holder, POPUP_LAYER);
		facade.stageRef.addEventListener(Event.RESIZE, resize);
		facade.menuNavigationController.pushNewLayer(NAV_LAYER, close, closeButton);
		show(firstTab >= 0 && firstTab < TABS.length ? firstTab : 0);
	}

	public function close():Void {
		if (!open)
			return;
		open = false;
		facade.stageRef.removeEventListener(Event.RESIZE, resize);
		facade.menuNavigationController.popLayer(NAV_LAYER);
		facade.sceneGraphManager.removeChild(holder);
		facade.sceneGraphManager.removePopupCurtain();
		closeButton.destroy();
		for (tab in tabs)
			tab.destroy();
		holder.removeChildren();
		onClose();
	}

	/** Fits the board to the screen, centred, at most at SCALE. */
	function resize(_):Void {
		if (!open || holder.parent == null || artBounds == null)
			return;
		var stage = facade.stageRef;
		var a = holder.globalToLocal(stage.localToGlobal(new Point(0, 0)));
		var b = holder.globalToLocal(stage.localToGlobal(new Point(stage.stageWidth, stage.stageHeight)));
		var vw = Math.abs(b.x - a.x), vh = Math.abs(b.y - a.y);
		var margin = Math.min(16.0, Math.min(vw, vh) * 0.04);
		var scale = Math.min(SCALE, Math.min((vw - margin * 2) / artBounds.width, (vh - margin * 2) / artBounds.height));
		frame.scaleX = frame.scaleY = scale;
		frame.x = Math.min(a.x, b.x) + vw / 2 - (artBounds.x + artBounds.width / 2) * scale;
		frame.y = Math.min(a.y, b.y) + vh / 2 - (artBounds.y + artBounds.height / 2) * scale;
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
		title.text = "HEROES INFORMATION";

		var cross:MovieClip = cast frame.getChildByName("close");
		cross.x = CX + W / 2 - 6;
		cross.y = top + 8;
		closeButton = new UIButton(facade, cross);
		closeButton.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
		closeButton.releaseCallback = close;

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
					trophies(top, "ALL UR TROPHIES", Data.UR_NAMES, h -> h.urTrophies, 26, true, "ULTIMATE RAMPAGE: ONE TROPHY PER HERO AND MAP");
				case 1:
					// The bosses' names are long: a wider first column, and no level rows to make room.
					nameColumn = BOSS_NAME_COLUMN;
					trophies(top, "ALL BOSS TROPHIES", data.bossNames, h -> h.bossTrophies, 26, false, "CAMPAIGN BOSSES: ONE TROPHY PER HERO AND BOSS, ONCE EVER");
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
		y = footer(y, "TROPHIES", h -> h.owned ? Data.count(flags(h)) + "/" + rows.length : "-");
		if (levels) {
			y = levelRow(y);
			y = ascensionRow(y);
		}
		notes(y + 4, explanation);
	}

	/**
	 * Each Ultimate Rampage map's kill switches this week: icon, name and the floor it starts on. The
	 * pointer on one shows what it does.
	 */
	function killSwitches(top:Float):Void {
		body.mouseChildren = true;
		var week = art.text(true, 12, WHITE, NAME_COLUMN + 40, TextFormatAlign.LEFT);
		week.text = "THIS WEEK";
		week.x = left() + 4;
		week.y = top + 64;
		texts.addChild(week);
		var y = top + KILL_TOP;
		var any = false;
		for (m in 0...Data.UR_NAMES.length) {
			rowName(Data.UR_NAMES[m], y, KILL_ROW, m);
			var switches = data.killSwitches[m];
			if (switches.length == 0)
				value("-", left() + nameColumn + killWidth() / 2, y, KILL_ROW, DIM);
			for (k in 0...switches.length) {
				any = true;
				killCell(switches[k], left() + nameColumn + killWidth() * k, y);
			}
			y += KILL_ROW;
		}
		y = line(y + 4);
		notes(y + 4, any ? "KILL SWITCHES CHANGE EVERY WEEK: POINT AT ONE TO SEE WHAT IT DOES" : "THE GAME HAS NOT RECEIVED THIS WEEK'S KILL SWITCHES YET");
	}

	/** One kill switch, `KILL_SLOTS` to a row; its own hit area, for the description. */
	function killCell(kill:KillSwitch, x:Float, y:Float):Void {
		var cell = new Sprite();
		cell.x = x;
		cell.y = y;
		cell.mouseChildren = false;
		cell.graphics.beginFill(0x000000, 0);
		cell.graphics.drawRect(0, 0, killWidth() - 4, KILL_ROW);
		cell.graphics.endFill();
		var icon = new Sprite();
		icon.x = 16;
		icon.y = KILL_ROW / 2;
		art.icon(kill.iconFile, kill.iconName, KILL_ICON, icon);
		cell.addChild(icon);
		cell.addEventListener(MouseEvent.MOUSE_OVER, function(_) showTip(kill, cell));
		cell.addEventListener(MouseEvent.MOUSE_OUT, function(_) hideTip());
		body.addChild(cell);
		var name = art.text(true, 10, WHITE, killWidth() - 40, TextFormatAlign.LEFT);
		name.multiline = true;
		name.wordWrap = true;
		name.height = 28;
		name.text = kill.name;
		name.x = x + 34;
		name.y = y + 1;
		texts.addChild(name);
		if (kill.floor > 0) {
			var floor = art.text(false, 10, GOLD, killWidth() - 40, TextFormatAlign.LEFT);
			floor.text = "FROM FLOOR " + kill.floor;
			floor.x = x + 34;
			floor.y = y + KILL_ROW - 17;
			texts.addChild(floor);
		}
	}

	inline function killWidth():Float
		return (right() - left() - nameColumn) / KILL_SLOTS;

	/** The description box, made once per board and moved to the kill switch pointed at. */
	var tip:Null<Sprite>;

	var tipTitle:TextField;

	var tipText:TextField;

	function showTip(kill:KillSwitch, cell:Sprite):Void {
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
		tip.y = cell.y + KILL_ROW + height > CY + H / 2 - 10 ? cell.y - height - 2 : cell.y + KILL_ROW + 2;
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
		var rowHeight = 34.0;
		// Ascension first: it sets the level cap the rows under it count to.
		y = ascensionRow(y);
		y = levelRow(y);
		var rows:Array<{name:String, text:HeroRow->String}> = [
			{name: "EXPERIENCE", text: h -> thousands(h.xp)},
			{name: "NEXT LEVEL AT", text: h -> h.capped ? "MAX" : h.nextXp < 0 ? "-" : thousands(h.nextXp)},
			{name: "TO NEXT LEVEL", text: h -> h.capped ? "ASCEND" : h.nextXp < 0 ? "-" : thousands(h.nextXp - h.xp)},
			{name: "BANKED AT MAX", text: h -> h.capped && h.nextXp >= 0 && h.xp > h.nextXp ? "+" + thousands(h.xp - h.levelXp) : "-"}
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
		notes(y + 4, "LEVEL CAP IS 100, +5 PER ASCENSION: XP PAST IT WAITS FOR THE NEXT ASCENSION");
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
		return starRow("LEVEL", y, h -> h.level, (into) -> art.levelStar("", STAR, into));
	}

	/** Each hero's ascension, then the purple star. */
	function ascensionRow(y:Float):Float {
		return starRow("ASCENSION", y, h -> h.ascension, (into) -> art.star("", STAR, into));
	}

	function starRow(title:String, y:Float, number:HeroRow->Int, icon:Sprite->Void):Float {
		rowLabel(title, y, 30);
		for (h in 0...data.heroes.length) {
			var hero = data.heroes[h];
			if (!hero.owned) {
				value("-", columnX(h), y, 30, DIM);
				continue;
			}
			var x = columnX(h);
			var label = art.text(false, 14, WHITE, 40, TextFormatAlign.RIGHT);
			label.text = "" + number(hero);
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

	/** The explanation, then a line for each hero not unlocked yet. */
	function notes(y:Float, explanation:String):Void {
		var lines = [explanation];
		for (hero in data.heroes)
			if (!hero.owned)
				lines.push(hero.name + " NOT UNLOCKED YET: BUY IT IN THE SHOP TO UNLOCK IT" + (hero.cost == "" ? "" : " (COST: " + hero.cost + ")"));
		for (text in lines) {
			var note = art.text(false, 11, GOLD, W - MARGIN * 2, TextFormatAlign.LEFT);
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

	inline function left():Float
		return CX - W / 2 + MARGIN;

	inline function right():Float
		return CX + W / 2 - MARGIN;

	function columnWidth():Float
		return (right() - left() - nameColumn) / Data.HERO_IDS.length;

	function columnX(h:Int):Float
		return left() + nameColumn + columnWidth() * h + columnWidth() / 2;
}
