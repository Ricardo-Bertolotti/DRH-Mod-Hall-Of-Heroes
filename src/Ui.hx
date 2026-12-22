package mods.hall_of_heroes;

import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/** The board's measures and colors, and the pieces its pages are drawn with, onto the page being built. */
class Ui {
	public static inline final W = 860.0;

	public static inline final H = 530.0;

	public static inline final CX = 380.0;

	public static inline final CY = 253.0;

	static inline final MARGIN = 36.0;

	public static inline final NAME_COLUMN = 150.0;

	public static inline final BOSS_NAME_COLUMN = 250.0;

	/** The square around a hero to choose. */
	public static inline final TILE = 38.0;

	static inline final ARROW_SIZE = 26.0;

	static inline final TIP_WIDTH = 280.0;

	public static inline final GOLD = 0xFFCC00;

	public static inline final WHITE = 0xFFFFFF;

	public static inline final DIM = 0xB8A48C;

	public var art:Art;

	/** The page being built, and its labels, over the rest of it. */
	public var body:Sprite;

	public var texts:Sprite;

	/** The first column's width on the page being built. */
	public var nameColumn:Float = NAME_COLUMN;

	/** The board's width: W, or wider in full screen. */
	public var boardWidth:Float = W;

	/** The table alone, no tabs or buttons: the kill switches in full screen. */
	public var bare:Bool = false;

	/** The board's art, which the pages and the description box are in. */
	var frame:Sprite;

	/** The description box, made on the first use and moved to the kill switch pointed at. */
	var tip:Null<Sprite>;

	var tipTitle:TextField;

	var tipText:TextField;

	public function new(art:Art, frame:Sprite) {
		this.art = art;
		this.frame = frame;
	}

	/** Starts a page, on new layers. */
	public function begin(firstColumn:Float):Sprite {
		nameColumn = firstColumn;
		body = new Sprite();
		body.mouseEnabled = false;
		texts = art.labels();
		return body;
	}

	/** Ends the page: its labels go over the rest. */
	public function end():Void
		body.addChild(texts);

	/** A small button: gold when chosen. Its label is its only child. */
	public function button(parent:Sprite, text:String, x:Float, y:Float, width:Float, chosen:Bool, pressed:Void->Void):Sprite {
		var button = new Sprite();
		button.x = x;
		button.y = y;
		button.graphics.beginFill(chosen ? 0x6B3A12 : 0x000000, chosen ? 0.9 : 0.35);
		button.graphics.lineStyle(1, GOLD, chosen ? 1 : 0.4);
		button.graphics.drawRoundRect(0, 0, width, 18, 6, 6);
		button.graphics.endFill();
		var label = art.text(true, 9, chosen ? GOLD : WHITE, width, TextFormatAlign.CENTER);
		label.text = text;
		fitOneLine(label, width, 9);
		label.y = 1;
		button.addChild(label);
		clickable(button, function(_) pressed());
		parent.addChild(button);
		return button;
	}

	/** Makes `part` a button of its own: its clicks do not reach the board. `pressed` is told whether Ctrl is held. */
	public static function clickable(part:Sprite, pressed:Bool->Void):Void {
		part.buttonMode = true;
		part.mouseChildren = false;
		part.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
			event.stopPropagation();
			pressed(event.ctrlKey);
		});
	}

	/** A `TILE` square to click, centred on a point, edged in gold when `lit`. */
	public function tile(x:Float, y:Float, lit:Bool, pressed:Bool->Void):Sprite {
		var square = new Sprite();
		square.graphics.lineStyle(lit ? 2 : 1, GOLD, lit ? 1 : 0.3);
		square.graphics.beginFill(lit ? 0x6B3A12 : 0x000000, lit ? 0.7 : 0.3);
		square.graphics.drawRoundRect(-TILE / 2, -TILE / 2, TILE, TILE, 8, 8);
		square.graphics.endFill();
		square.x = x;
		square.y = y;
		clickable(square, pressed);
		body.addChild(square);
		return square;
	}

	/** The game's page arrows, left and right, centred on `leftX` and `rightX` at `y`: `step` takes -1 or 1. */
	public function arrows(leftX:Float, rightX:Float, y:Float, step:Int->Void):Void {
		var clip = art.pager();
		if (clip == null)
			return;
		for (k in 0...2) {
			var found = clip.getChildByName(k == 0 ? "page_left" : "page_right");
			if (!Std.isOfType(found, MovieClip))
				continue;
			var side:MovieClip = cast found;
			clip.removeChild(side);
			side.scaleX = side.scaleY = 1;
			var natural = side.getBounds(side);
			var scale = ARROW_SIZE / Math.max(1, natural.height);
			side.scaleX = k == 0 ? scale : -scale;
			side.scaleY = scale;
			body.addChild(side);
			var placed = side.getBounds(body);
			side.x += (k == 0 ? leftX : rightX) - (placed.x + placed.width / 2);
			side.y += y - (placed.y + placed.height / 2);
			arrow(side, function(_) step(k == 0 ? -1 : 1));
		}
	}

	/** One of the game's page arrows: its up and over looks shown by hand. */
	function arrow(clip:MovieClip, pressed:Bool->Void):Void {
		var up = clip.getChildByName("up");
		var over = clip.getChildByName("over");
		var off = clip.getChildByName("disabled");
		if (off != null)
			off.visible = false;
		function look(hover:Bool):Void {
			if (up != null)
				up.visible = !hover;
			if (over != null)
				over.visible = hover;
		}
		look(false);
		clickable(clip, pressed);
		clip.addEventListener(MouseEvent.ROLL_OVER, function(_) look(true));
		clip.addEventListener(MouseEvent.ROLL_OUT, function(_) look(false));
	}

	/** A dark band behind every other row. */
	public function stripe(y:Float, height:Float):Void {
		var band = new Sprite();
		band.graphics.beginFill(0x000000, 0.12);
		band.graphics.drawRect(left(), y, right() - left(), height);
		band.graphics.endFill();
		body.addChild(band);
	}

	public function rowName(name:String, y:Float, height:Float, index:Int):Void {
		if (index % 2 == 0)
			stripe(y, height);
		label(name, 12, GOLD, left() + 8, nameColumn - 8, y, height);
	}

	/**
	 * A row's name to choose: a click picks that row (see `Picks.clicked`). The rows left out are faded.
	 * `picture`: the map whose picture goes before the name, -1 for none.
	 */
	public function rowChoice(name:String, y:Float, height:Float, index:Int, picked:Array<Int>, picture:Int, pick:Array<Int>->Void):Void {
		if (index % 2 == 0)
			stripe(y, height);
		var chosen = picked.indexOf(index) >= 0;
		var shown = Picks.shows(picked, index);
		var indent = 8.0;
		var choice = new Sprite();
		choice.x = left();
		choice.y = y;
		choice.graphics.beginFill(0x000000, 0);
		choice.graphics.drawRect(0, 0, nameColumn - 4, height);
		choice.graphics.endFill();
		if (picture >= 0) {
			var size = Math.min(height - 4, 30);
			mapPicture(picture, 4, (height - size) / 2, size, chosen, shown, choice);
			indent = size + 10;
		}
		clickable(choice, function(ctrl:Bool) pick(Picks.clicked(picked, index, ctrl)));
		body.addChild(choice);
		var title = label(name, 12, shown ? (chosen ? WHITE : GOLD) : DIM, left() + indent, nameColumn - indent - 4, y, height);
		if (!shown)
			title.alpha = 0.6;
	}

	/** A map's picture, edged in gold, brighter when `chosen` and faded when not `shown`. */
	public function mapPicture(map:Int, x:Float, y:Float, size:Float, chosen:Bool, shown:Bool, into:Sprite):Void {
		var picture = new Sprite();
		picture.x = x;
		picture.y = y;
		picture.alpha = shown ? 1 : 0.4;
		if (art.mapPicture(map, size, picture)) {
			picture.graphics.lineStyle(chosen ? 2 : 1, GOLD, chosen ? 1 : 0.5);
			picture.graphics.drawRect(-0.5, -0.5, size + 1, size + 1);
		}
		into.addChild(picture);
	}

	public function rowLabel(name:String, y:Float, height:Float):Void
		label(name, 11, GOLD, left() + 8, nameColumn - 8, y, height);

	/** A one-line title in a row's height, its font smaller when the room is short. */
	function label(text:String, size:Int, color:Int, x:Float, width:Float, y:Float, height:Float):TextField {
		var made = art.text(true, size, color, width, TextFormatAlign.LEFT);
		made.text = text;
		fitOneLine(made, width, size);
		made.x = x;
		centre(made, y, height);
		texts.addChild(made);
		return made;
	}

	public function value(text:String, x:Float, y:Float, height:Float, color:Int):Void {
		var label = art.text(false, 14, color, columnWidth(), TextFormatAlign.CENTER);
		label.text = text;
		label.x = x - columnWidth() / 2;
		centre(label, y, height);
		texts.addChild(label);
	}

	public function line(y:Float):Float {
		var rule = new Sprite();
		rule.graphics.lineStyle(1.5, GOLD, 0.6);
		rule.graphics.moveTo(left(), y);
		rule.graphics.lineTo(right(), y);
		body.addChild(rule);
		return y + 2;
	}

	/** The page's explanation, under its table. */
	public function notes(y:Float, lines:Array<String>):Void {
		for (text in lines) {
			var note = art.text(false, 11, GOLD, right() - left(), TextFormatAlign.LEFT);
			note.text = text;
			note.x = left() + 8;
			note.y = y;
			texts.addChild(note);
			y += 18;
		}
	}

	/** The page's total at its top left: its title, "72/72", and "(100%)" under it. */
	public function summary(top:Float, title:String, done:Int, all:Int):Void {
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

	/** The description box by a kill switch's cell, inside the board. */
	public function showTip(kill:KillSwitch, cell:Sprite, cellHeight:Float):Void {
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
		frame.addChild(tip);
	}

	public function hideTip():Void {
		if (tip != null && tip.parent != null)
			tip.parent.removeChild(tip);
	}

	/** A smaller font for a text too wide for one line, the whole text on it. */
	public static function fitOneLine(label:TextField, width:Float, size:Int):Void {
		if (label.textWidth <= width - 4)
			return;
		var format = label.getTextFormat();
		format.size = Std.int(Math.max(7, Math.floor(size * (width - 4) / label.textWidth)));
		label.setTextFormat(format);
	}

	public static function centre(label:TextField, y:Float, height:Float):Void
		label.y = y + (height - label.textHeight) / 2 - 2;

	public inline function left():Float
		return CX - boardWidth / 2 + MARGIN;

	public inline function right():Float
		return CX + boardWidth / 2 - MARGIN;

	public function columnWidth():Float
		return (right() - left() - nameColumn) / Data.HERO_IDS.length;

	public function columnX(h:Int):Float
		return left() + nameColumn + columnWidth() * h + columnWidth() / 2;
}
