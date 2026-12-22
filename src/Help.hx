package mods.hall_of_heroes;

import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextFormatAlign;

/**
 * The board's HOW IT WORKS page: a list of topics on the left, the chosen one's lines on the right. Made
 * when it opens and let go when it closes.
 */
class Help {
	static inline final LIST_WIDTH = 190.0;

	static inline final LIST_ROW = 40.0;

	static inline final ICON = 24.0;

	/** Over the board: it also keeps clicks from what is under it. */
	public var panel:Sprite;

	var ui:Ui;

	var topics:Array<Array<String>>;

	var rows:Array<Sprite> = [];

	/** The lines of the topic shown, made again for each. */
	var shown:Sprite;

	var width:Float;

	/** `shortcut`: the key bound to the board, as the menu names it, "" for none. `first`: the topic open first. */
	public function new(ui:Ui, width:Float, height:Float, shortcut:String, first:Int) {
		this.ui = ui;
		this.width = width;
		topics = lines(shortcut);
		panel = new Sprite();
		panel.graphics.lineStyle(2, Ui.GOLD, 0.8);
		panel.graphics.beginFill(0x2A1A0C, 0.98);
		panel.graphics.drawRoundRect(0, 0, width, height, 16, 16);
		panel.graphics.endFill();
		// Its clicks are its own: two of them must not make the board under it full screen.
		panel.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) event.stopPropagation());
		var names = ui.art.labels();
		var title = ui.art.text(true, 20, Ui.GOLD, width, TextFormatAlign.CENTER);
		title.text = "HOW IT WORKS";
		title.y = 12;
		names.addChild(title);
		for (i in 0...topics.length) {
			var row = new Sprite();
			row.x = 20;
			row.y = 54 + i * (LIST_ROW + 8);
			Ui.clickable(row, function(_) show(i));
			panel.addChild(row);
			rows.push(row);
			var name = ui.art.text(true, 14, Ui.WHITE, LIST_WIDTH, TextFormatAlign.CENTER);
			name.text = topics[i][0];
			name.x = row.x;
			name.y = row.y + (LIST_ROW - name.textHeight) / 2 - 2;
			names.addChild(name);
		}
		panel.addChild(names);
		shown = new Sprite();
		shown.mouseEnabled = shown.mouseChildren = false;
		panel.addChild(shown);
		show(first);
	}

	function show(topic:Int):Void {
		for (i in 0...rows.length) {
			var lit = i == topic;
			var g = rows[i].graphics;
			g.clear();
			g.lineStyle(lit ? 2 : 1, Ui.GOLD, lit ? 1 : 0.4);
			g.beginFill(lit ? 0x6B3A12 : 0x000000, lit ? 0.9 : 0.3);
			g.drawRoundRect(0, 0, LIST_WIDTH, LIST_ROW, 10, 10);
			g.endFill();
		}
		shown.removeChildren();
		var texts = ui.art.labels();
		var x = LIST_WIDTH + 48;
		var head = ui.art.text(true, 18, Ui.GOLD, width - x - 20, TextFormatAlign.LEFT);
		head.text = topics[topic][0];
		head.x = x;
		head.y = 56;
		texts.addChild(head);
		var y = 94.0;
		for (n in 1...topics[topic].length) {
			var line = topics[topic][n];
			var indent = 0.0;
			// "2|text": that picture before the text (see `picture`).
			if (line.charAt(1) == "|") {
				var icon = new Sprite();
				icon.x = x + ICON / 2;
				icon.y = y + 9;
				picture(line.charAt(0), icon);
				shown.addChild(icon);
				line = line.substr(2);
				indent = ICON + 10;
			}
			var text = ui.art.text(false, 14, Ui.WHITE, width - x - indent - 20, TextFormatAlign.LEFT);
			text.multiline = true;
			text.wordWrap = true;
			text.text = line;
			text.height = text.textHeight + 6;
			text.x = x + indent;
			text.y = y;
			texts.addChild(text);
			y += text.height + 12;
		}
		shown.addChild(texts);
	}

	/** 0 the trophy, 1 the level star, 2 the ascension star. */
	function picture(which:String, into:Sprite):Void {
		if (which == "0")
			ui.art.trophy(ICON, into, true);
		else if (which == "1")
			ui.art.levelStar("", ICON, into);
		else
			ui.art.star("", ICON, into);
	}

	/** Each topic's name, then its lines. */
	static function lines(shortcut:String):Array<Array<String>> {
		return [
			[
				"THE BOARD",
				"SEE EVERY HERO'S TROPHIES, LEVEL AND EXPERIENCE, AND THE ULTIMATE RAMPAGE KILL SWITCHES.",
				"THE NUMBERS AT THE TOP LEFT ARE HOW MANY YOU HAVE, OUT OF ALL OF THEM.",
				"A HERO YOU DO NOT HAVE YET SHOWS ITS PRICE IN THE SHOP.",
				"THE BOARD OPENS ON THE TAB YOU LOOKED AT LAST."
			],
			[
				"UR TROPHIES",
				"0|EACH HERO CAN WIN ONE TROPHY ON EACH ULTIMATE RAMPAGE MAP. IT IS GREY UNTIL YOU GET IT.",
				"1|THE BLUE STAR IS THE HERO'S LEVEL.",
				"2|THE PURPLE STAR IS THE HERO'S ASCENSION.",
				"YOU KEEP YOUR TROPHIES AFTER ASCENDING."
			],
			[
				"BOSS TROPHIES",
				"0|EACH HERO CAN WIN ONE TROPHY FROM EACH CAMPAIGN BOSS. IT IS GREY UNTIL YOU GET IT.",
				"THE BOTTOM ROW COUNTS EACH HERO'S BOSS TROPHIES.",
				"YOU KEEP YOUR TROPHIES AFTER ASCENDING."
			],
			[
				"KILL SWITCHES",
				"BY MAP AND BY FLOOR SHOW THIS WEEK'S KILL SWITCHES AND THE FLOOR EACH ONE STARTS ON.",
				"ALL IS A GUIDE TO EVERY KILL SWITCH IN THE GAME.",
				"POINT AT A KILL SWITCH TO READ WHAT IT DOES.",
				"THEY CHANGE EVERY WEEK."
			],
			[
				"EXPERIENCE",
				"SEE EACH HERO'S EXPERIENCE AND HOW MUCH IS MISSING FOR THE NEXT LEVEL.",
				"THE LEVEL CAP STARTS AT 100. EACH ASCENSION RAISES IT BY 5, UP TO 150.",
				"A HERO CAN ASCEND AT THE LEVEL CAP, ONCE ITS XP BAR IS FULL. XP PAST THAT IS LOST.",
				"MAXED HEROES COUNTS THE ONES AT ASCENSION 10 OR MORE, LEVEL 150 AND WITH THE XP BAR FULL."
			],
			[
				"CHOOSING",
				"CLICK A HERO, A MAP OR A BOSS TO SHOW ONLY THAT ONE.",
				"HOLD CTRL AND CLICK TO SHOW MORE THAN ONE.",
				"CLICK THE CHOSEN ONE AGAIN TO SHOW THEM ALL.",
				"THE ARROWS GO THROUGH THE HEROES ONE BY ONE.",
				"THE COUNTS FOLLOW WHAT YOU CHOOSE."
			],
			[
				"SHORTCUTS",
				shortcut == "" ? "THE BOARD HAS NO KEY YET. SET ONE UNDER CONTROLS IN THE GAME'S SETTINGS." : "PRESS " + shortcut
					+ " TO OPEN OR CLOSE THE BOARD. YOU CAN CHANGE THE KEY UNDER CONTROLS IN THE GAME'S SETTINGS.",
				"THE KEY DOES NOT WORK WHILE YOU TYPE IN THE CHAT.",
				"DOUBLE CLICK AN EMPTY PART OF THE BOARD FOR FULL SCREEN, AND AGAIN FOR NORMAL SIZE.",
				"KILL SWITCHES IN FULL SCREEN SHOWS ONLY THE TABLE, READY FOR A SCREENSHOT. DOUBLE CLICK OR PRESS ESC TO LEAVE IT.",
				"PRESS ESC TO LEAVE THIS PAGE OR FULL SCREEN, AND TO CLOSE THE BOARD."
			]
		];
	}
}
