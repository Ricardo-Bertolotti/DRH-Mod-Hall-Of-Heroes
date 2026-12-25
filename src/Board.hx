package mods.hall_of_heroes;

import brain.uI.UIButton;
import dBGlobals.DBGlobal;
import facade.DBFacade;
import mods.api.Context;
import mods.api.Subscription;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;
import openfl.ui.Keyboard;

/**
 * The Hall of Heroes board: the game's town popup stretched, with four tabs, a help page and full screen.
 * Each page is built when first shown and let go with the board. Layout after Ultimate Records'.
 */
class Board {
	static inline final SCALE = 1.7;

	static inline final POPUP_LAYER = 105;

	/** The menu layer that gives Escape to the board. */
	static inline final NAV_LAYER = "HALL_OF_HEROES";

	/** The kill switches in full screen are the table alone, for a screenshot: a double click or Escape leaves. The top is lower, without the tabs' row. */
	static inline final KILLS = 2;

	static inline final BARE_CUT = 44.0;

	/** In full screen, room left around the board, so its whole border shows on every side (8 cut the right one). */
	static inline final FULL_MARGIN = 20.0;

	/** Two clicks closer than this, in seconds, are a double click. */
	static inline final DOUBLE_CLICK = 0.4;

	static final TABS = ["UR TROPHIES", "BOSS TROPHIES", "KILL SWITCHES", "EXPERIENCE"];

	var facade:DBFacade;

	var art:Art;

	var ui:Ui;

	var tables:Tables;

	var kills:Kills;

	/** The key that opens the board, as the game's menu names it. */
	var shortcut:String;

	var onClose:Void->Void;

	/** Told the tab shown, so the board opens on it next time. */
	var onTab:Int->Void;

	var holder:Sprite;

	var frame:MovieClip;

	/** The tab shown, and each tab's page, once built. */
	var current:Int;

	var bodies:Array<Null<Sprite>> = [for (_ in TABS) null];

	var closeButton:UIButton;

	var tabs:Array<UIButton> = [];

	/** HELP, by the tabs. */
	var helpMark:Sprite;

	/** Full screen or back, at the bottom right of every page. */
	var fullButton:Sprite;

	var fullLabel:TextField;

	/** The help page and its close button, while open. */
	var help:Null<Help>;

	var helpClose:Null<UIButton>;

	var artBounds:Null<Rectangle>;

	var open:Bool = true;

	/** Full screen: no banner, and the page laid out as wide as the screen's shape. */
	var full:Bool = false;

	/** When the last click on the board itself was. */
	var lastClick:Float = 0;

	/** The game's menu layers under the board when it opened. */
	var below:Array<String>;

	/** The game's layers that the board took away on leaving, for the log. */
	public var freed(default, null):Array<String> = [];

	/** Escape, the board's own while it is open. */
	var keys:Subscription;

	/** Kept in a field, so the very same listener is removed when the board closes. */
	var resizeListener:Event->Void;

	public function new(ctx:Context, art:Art, data:Data, firstTab:Int, onTab:Int->Void, firstView:Int, onView:Int->Void, shortcut:String,
			onClose:Void->Void) {
		facade = ctx.core.facade;
		this.art = art;
		this.onTab = onTab;
		this.shortcut = shortcut;
		this.onClose = onClose;
		current = firstTab >= 0 && firstTab < TABS.length ? firstTab : 0;
		frame = art.popup();
		ui = new Ui(art, frame);
		var picks = new Picks();
		tables = new Tables(ui, data, picks, rebuild);
		kills = new Kills(ui, facade, data, picks, firstView, onView, rebuild);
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
			holder.addEventListener(type, stop);
		holder.addEventListener(MouseEvent.CLICK, onClick);
		facade.sceneGraphManager.showPopupCurtain();
		facade.sceneGraphManager.addChild(holder, POPUP_LAYER);
		resizeListener = resize;
		facade.stageRef.addEventListener(Event.RESIZE, resizeListener);
		keys = ctx.onKeyDown(keyDown);
		below = layers();
		facade.menuNavigationController.pushNewLayer(NAV_LAYER, back, closeButton);
		show(current);
	}

	/** The game's menu layers now, bottom first. */
	function layers():Array<String> {
		return [for (layer in facade.menuNavigationController.getAllCurrentLayers().split(", ")) if (layer != "") layer];
	}

	static function stop(event:MouseEvent):Void
		event.stopPropagation();

	/** Two clicks on the board itself, not on a button, are the full screen button. */
	function onClick(_:MouseEvent):Void {
		var now = haxe.Timer.stamp();
		var twice = now - lastClick < DOUBLE_CLICK;
		lastClick = twice ? 0 : now;
		if (twice)
			setFull(!full);
	}

	/** True keeps Escape from the game, whose menu it would open. */
	function keyDown(key:UInt):Bool {
		if (key != Keyboard.ESCAPE)
			return false;
		back();
		return true;
	}

	/** Escape: out of the help, then of full screen, then the board closes. */
	function back():Void {
		if (help != null)
			closeHelp();
		else if (full)
			setFull(false);
		else
			close();
	}

	function setFull(on:Bool):Void {
		full = on;
		for (name in ["banner_title_label", "title_label"]) {
			var part = frame.getChildByName(name);
			if (part != null)
				part.visible = !on;
		}
		fullLabel.text = on ? "NORMAL SIZE" : "FULL SCREEN";
		layout();
	}

	/** Sizes the board for the page shown, in full screen for the screen's shape too, and builds the page again. */
	function layout():Void {
		ui.bare = full && current == KILLS;
		var cut = ui.bare ? BARE_CUT : 0.0;
		ui.boardWidth = full ? fullWidth() : Ui.W;
		var base = frame.getChildByName("popup_base");
		fit(base, ui.boardWidth, Ui.H - cut);
		base.y = Ui.CY + cut / 2;
		closeButton.root.visible = helpMark.visible = fullButton.visible = !ui.bare;
		for (tab in tabs)
			tab.root.visible = !ui.bare;
		closeButton.root.x = Ui.CX + ui.boardWidth / 2 - 6;
		helpMark.x = Ui.CX + ui.boardWidth / 2 - 32;
		fullButton.x = ui.right() - 110;
		rebuild();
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
		keys.cancel();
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
		freeKeys(holder);
		facade.sceneGraphManager.removeChild(holder);
		facade.sceneGraphManager.removePopupCurtain();
		closeHelp();
		closeButton.destroy();
		for (tab in tabs)
			tab.destroy();
		art.releaseIcons();
		onClose();
	}

	/** Fits the board to the screen, centred, at most at SCALE; in full screen, as big as the screen allows. */
	function resize(event:Event):Void {
		if (!open || holder.parent == null || artBounds == null)
			return;
		var view = screen();
		var bounds = artBounds;
		var scale = 1.0;
		if (full) {
			// The screen's shape changed (a resized window): lay the page out again for it.
			if (event != null && Math.abs(fullWidth() - ui.boardWidth) > 1) {
				layout();
				return;
			}
			bounds = frame.getChildByName("popup_base").getBounds(frame);
			scale = Math.min((view.width - FULL_MARGIN * 2) / bounds.width, (view.height - FULL_MARGIN * 2) / bounds.height);
		} else {
			var margin = Math.min(16.0, Math.min(view.width, view.height) * 0.04);
			scale = Math.min(SCALE, Math.min((view.width - margin * 2) / bounds.width, (view.height - margin * 2) / bounds.height));
		}
		frame.scaleX = frame.scaleY = scale;
		frame.x = view.x + view.width / 2 - (bounds.x + bounds.width / 2) * scale;
		frame.y = view.y + view.height / 2 - (bounds.y + bounds.height / 2) * scale;
	}

	/** The window, in the popup layer's coordinates. */
	function screen():Rectangle {
		var stage = facade.stageRef;
		var a = holder.globalToLocal(stage.localToGlobal(new Point(0, 0)));
		var b = holder.globalToLocal(stage.localToGlobal(new Point(stage.stageWidth, stage.stageHeight)));
		return new Rectangle(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(b.x - a.x), Math.abs(b.y - a.y));
	}

	/** The board's width in full screen: the screen's shape, inside its margin, at the board's height. */
	function fullWidth():Float {
		var view = screen();
		return Math.max(Ui.W, (Ui.H - (ui.bare ? BARE_CUT : 0)) * (view.width - FULL_MARGIN * 2) / Math.max(1, view.height - FULL_MARGIN * 2));
	}

	/** The town popup, stretched to the board as the game stretches it for its larger popups. */
	function layoutFrame():Void {
		for (name in ["message_label", "left_button", "center_button", "right_button", "content"]) {
			var child = frame.getChildByName(name);
			if (child != null)
				child.visible = false;
		}
		var top = Ui.CY - Ui.H / 2;
		var base = frame.getChildByName("popup_base");
		fit(base, Ui.W, Ui.H);
		base.x = Ui.CX;
		base.y = Ui.CY;
		var banner = frame.getChildByName("banner_title_label");
		fit(banner, Ui.W * 0.7, banner.height * 1.3);
		banner.x = Ui.CX;
		banner.y = top - 4;
		var title = Art.field(frame, "title_label");
		var format = title.defaultTextFormat;
		format.size = 26;
		format.align = TextFormatAlign.CENTER;
		title.defaultTextFormat = format;
		title.width = Ui.W * 0.7;
		title.height = 42;
		title.x = Ui.CX - title.width / 2;
		title.y = banner.y - 13;
		title.text = "HALL OF HEROES";
		title.mouseEnabled = false;

		var cross:MovieClip = cast frame.getChildByName("close");
		cross.x = Ui.CX + Ui.W / 2 - 6;
		cross.y = top + 8;
		closeButton = gameButton(cross, function() close());

		for (i in 0...TABS.length) {
			// Four tabs, right of the page total at the top left.
			var tab = prompt(frame, TABS[i], Ui.CX + 45 + (i - 1.5) * 148.0, top + 56, false, function() show(i));
			tab.selectedFilter = DBGlobal.UI_SELECTED_FILTER;
			tabs.push(tab);
		}
		addHelpMark(Ui.CX + Ui.W / 2 - 32, top + 56);
		fullButton = ui.button(frame, "FULL SCREEN", ui.right() - 110, top + Ui.H - 28, 110, false, function() setFull(!full));
		fullLabel = cast fullButton.getChildAt(0);
	}

	/** One of the game's buttons; its clicks are its own, never part of a double click on the board. */
	function gameButton(clip:MovieClip, pressed:Void->Void):UIButton {
		var made = new UIButton(facade, clip);
		made.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
		made.releaseCallback = pressed;
		clip.addEventListener(MouseEvent.CLICK, stop);
		return made;
	}

	/** The game's prompt button centred on a point: green, or `red` and a size smaller. */
	function prompt(parent:Sprite, text:String, x:Float, y:Float, red:Bool, pressed:Void->Void):UIButton {
		var clip = art.tab();
		var label = Art.field(clip, "label");
		if (label != null)
			label.text = text;
		if (red) {
			clip.scaleX = clip.scaleY = 0.8;
			clip.filters = [Art.red()];
			// The button's highlight is a filter too: on a clip around this one, the red stays under it.
			var face = clip;
			clip = new MovieClip();
			clip.addChild(face);
		}
		clip.x = x;
		clip.y = y;
		parent.addChild(clip);
		return gameButton(clip, pressed);
	}

	static function fit(art:DisplayObject, width:Float, height:Float):Void {
		art.scaleX = art.scaleY = 1;
		art.scaleX = width / art.width;
		art.scaleY = height / art.height;
	}

	/** HELP and a round blue "?" centred on a point, right of the tabs: opens the help page. */
	function addHelpMark(x:Float, y:Float):Void {
		helpMark = new Sprite();
		helpMark.x = x;
		helpMark.y = y;
		// The word is part of the button.
		helpMark.graphics.beginFill(0x000000, 0);
		helpMark.graphics.drawRect(-44, -10, 54, 20);
		helpMark.graphics.endFill();
		helpMark.graphics.lineStyle(1.5, Ui.WHITE);
		helpMark.graphics.beginFill(0x1E78E0);
		helpMark.graphics.drawCircle(0, 0, 9);
		helpMark.graphics.endFill();
		var word = art.text(true, 10, Ui.WHITE, 34, TextFormatAlign.RIGHT);
		word.text = "HELP";
		word.x = -46;
		word.y = -word.textHeight / 2 - 2;
		var sign = art.text(true, 12, Ui.WHITE, 18, TextFormatAlign.CENTER);
		sign.text = "?";
		sign.x = -9;
		sign.y = -sign.textHeight / 2 - 2;
		var labels = art.labels();
		labels.addChild(word);
		labels.addChild(sign);
		helpMark.addChild(labels);
		Ui.clickable(helpMark, function(_) openHelp());
		frame.addChild(helpMark);
	}

	/** The help page in place of the tab's, under the title and beside the cross, on the topic of the tab shown. */
	function openHelp():Void {
		ui.hideTip();
		var width = Ui.W - 40;
		var height = Ui.H - 52;
		help = new Help(ui, width, height, shortcut, current + 1);
		help.panel.x = Ui.CX - width / 2;
		help.panel.y = Ui.CY - Ui.H / 2 + 36;
		helpClose = prompt(help.panel, "CLOSE", width / 2, height - 28, true, closeHelp);
		frame.addChild(help.panel);
		bodies[current].visible = fullButton.visible = false;
	}

	function closeHelp():Void {
		if (help == null)
			return;
		freeKeys(help.panel);
		helpClose.destroy();
		frame.removeChild(help.panel);
		help = null;
		helpClose = null;
		bodies[current].visible = fullButton.visible = true;
	}

	/** Shows a tab, built the first time only. */
	function show(tab:Int):Void {
		current = tab;
		if (ui.bare != (full && tab == KILLS)) {
			// To or from the kill switches in full screen: another size, and this page with it.
			layout();
			return;
		}
		onTab(tab);
		ui.hideTip();
		for (i in 0...tabs.length) {
			tabs[i].selected = i == tab;
			if (bodies[i] != null)
				bodies[i].visible = i == tab;
		}
		if (bodies[tab] == null) {
			bodies[tab] = ui.begin(tab == 1 ? Ui.BOSS_NAME_COLUMN : Ui.NAME_COLUMN);
			frame.addChild(bodies[tab]);
			var top = Ui.CY - Ui.H / 2;
			if (tab == 0)
				tables.urTrophies(top);
			else if (tab == 1)
				tables.bossTrophies(top);
			else if (tab == KILLS)
				kills.build(top);
			else
				tables.experience(top);
			ui.end();
		}
		// The full screen button stays over every page.
		frame.addChild(fullButton);
		resize(null);
	}

	/** Builds the page shown again, after a choice or a new size; the others, which share them, when next shown. */
	function rebuild():Void {
		ui.hideTip();
		for (tab in 0...bodies.length) {
			if (bodies[tab] == null)
				continue;
			freeKeys(bodies[tab]);
			frame.removeChild(bodies[tab]);
			bodies[tab] = null;
		}
		show(current);
	}

	/** Key presses go to what was last clicked: gone with a removed `part`, no key would work until the next click. */
	function freeKeys(part:Sprite):Void {
		var stage = facade.stageRef;
		if (stage.focus != null && part.contains(stage.focus))
			stage.focus = null;
	}
}
