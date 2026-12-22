package mods.hall_of_heroes;

import brain.stateMachine.State;
import brain.stateMachine.StateMachine;
import brain.uI.UIButton;
import dBGlobals.DBGlobal;
import facade.DBFacade;
import mods.api.Context;
import mods.api.Mod;
import mods.api.settings.Flag;
import mods.api.settings.KeyAction;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.ui.Keyboard;
import stateMachine.mainStateMachine.RunState;
import town.HomeState;

/**
 * Hall of Heroes: a round button (a trophy with the purple ascension star) opens a board of every
 * hero's trophies (Ultimate Rampage and campaign bosses), level, ascension and experience, and this
 * week's kill switches of each Ultimate Rampage map. It sits under
 * Ultimate Records' button when that mod runs, else under the options button. Everything is read from
 * what the game holds once the account is in: nothing is sent.
 */
class Main extends Mod {
	static inline final BUTTON_X = 1861.0;

	/** The column of round buttons under the options one: the first slot, and the one under it. */
	static inline final FIRST_SLOT_Y = 236.0;

	static inline final SECOND_SLOT_Y = 322.0;

	/** Ultimate Records' id: when it runs, its button has the first slot. */
	static inline final ULTIMATE_RECORDS = "ultimate_records";

	/** Where the button belongs: in town or in a dungeon, or nowhere. */
	static inline final NOWHERE = 0;

	static inline final TOWN = 1;

	static inline final DUNGEON = 2;

	static inline final BUTTON_SCALE = 1.19;

	static inline final LAYER = 50;

	var ctx:Context;

	var facade:Null<DBFacade>;

	var art:Null<Art>;

	var board:Null<Board>;

	var button:Null<UIButton>;

	var buttonClip:Null<MovieClip>;

	var place:Int = NOWHERE;

	/** Where the button went last, to log only a change. */
	var inSecondSlot:Bool = false;

	/** The key that opens or closes the board. */
	var boardKey:KeyAction;

	/** Off: no button in dungeons, only in town. */
	var dungeonButton:Flag;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		dungeonButton = ctx.settings.flag("dungeon_button", "Dungeon button", "Show the board's button in dungeons too.", true);
		dungeonButton.onChange(function(_) {
			ctx.log("dungeon button " + (dungeonButton.value ? "on" : "off"));
			if (place == DUNGEON)
				placeButton(DUNGEON);
		});
		// I opens or closes the board wherever its button shows; the player can rebind it under CONTROLS.
		boardKey = ctx.keys.action("board", "Heroes board", "Opens or closes the Hall of Heroes board.", Keyboard.I);
		boardKey.onPress(function() {
			if (board != null)
				closeBoard();
			else if (buttonClip != null)
				openBoard();
		});
		// This event also fires for every monster's AI state: two class checks, nothing else.
		ctx.core.onStateEnter(function(_, state:State) {
			if (Std.isOfType(state, HomeState))
				placeButton(TOWN);
			else if (Std.isOfType(state, RunState))
				placeButton(DUNGEON);
		});
		ctx.core.onStateExit(function(_, state:State) {
			if (Std.isOfType(state, HomeState) || Std.isOfType(state, RunState)) {
				closeBoard(true);
				placeButton(NOWHERE);
			}
		});
	}

	override public function ready(ctx:Context):Void {
		loadTab();
		facade = ctx.core.facade;
		new Art(facade, ctx.resources, function(loaded:Art) {
			art = loaded;
			placeButton(place);
		});
	}

	override public function dispose():Void {
		closeBoard();
		placeButton(NOWHERE);
		if (art != null)
			art.destroy();
	}

	function placeButton(where:Int):Void {
		place = where;
		if (buttonClip != null) {
			if (button != null)
				button.destroy();
			facade.sceneGraphManager.removeChild(buttonClip);
			button = null;
			buttonClip = null;
		}
		if (where == NOWHERE || (where == DUNGEON && !dungeonButton.value) || art == null || !art.ready || facade == null)
			return;
		// Under Ultimate Records' button when that mod runs, in town and in dungeons.
		var second = ctx.isActive(ULTIMATE_RECORDS);
		if (second != inSecondSlot) {
			inSecondSlot = second;
			ctx.log("button in the " + (second ? "second slot, under Ultimate Records'" : "first slot"));
		}
		var y = second ? SECOND_SLOT_Y : FIRST_SLOT_Y;
		var clip = art.roundButton();
		var up:MovieClip = cast clip.getChildByName("up");
		if (up != null) {
			// The gear is drawn last, over the frame and its gold ring: the icon takes its place. The blue
			// level star on the left, the purple ascension star on the right, the golden trophy in front.
			if (up.numChildren > 2)
				up.getChildAt(up.numChildren - 1).visible = false;
			var level = new Sprite();
			level.x = -11;
			level.y = 1;
			art.levelStar("", 22, level);
			up.addChild(level);
			var ascension = new Sprite();
			ascension.x = 11;
			ascension.y = 1;
			art.star("", 20, ascension);
			up.addChild(ascension);
			var cup = new Sprite();
			cup.y = -2;
			art.trophy(30, cup, true);
			up.addChild(cup);
		}
		clip.x = BUTTON_X;
		clip.y = y;
		clip.scaleX = clip.scaleY = BUTTON_SCALE;
		facade.sceneGraphManager.addChild(clip, LAYER);
		buttonClip = clip;
		button = new UIButton(facade, clip);
		button.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
		button.releaseCallback = openBoard;
	}

	function openBoard():Void {
		var account = ctx.state.account;
		if (board != null || art == null || facade == null || account == null)
			return;
		board = new Board(ctx, art, new Data(facade, account), lastTab, rememberTab, lastView, rememberView, boardKey.label, function() board = null);
	}

	/**
	 * The board's tab last shown and the kill switches' view last chosen, kept in the mod's data folder so
	 * the board opens the same way next time. Written only when one changes.
	 */
	var lastTab:Int = 0;

	var lastView:Int = 0;

	function boardFile():String
		return ctx.data + "/board.json";

	function loadTab():Void {
		try {
			if (sys.FileSystem.exists(boardFile())) {
				var saved:Dynamic = haxe.Json.parse(sys.io.File.getContent(boardFile()));
				var tab = Std.parseInt(Std.string(saved.tab));
				var view = Std.parseInt(Std.string(saved.view));
				if (tab != null)
					lastTab = tab;
				if (view != null)
					lastView = view;
			}
		} catch (e:Dynamic) {
			ctx.log("board.json unreadable, opening the first tab: " + e);
		}
	}

	function rememberTab(tab:Int):Void {
		if (tab == lastTab)
			return;
		lastTab = tab;
		save();
	}

	function rememberView(view:Int):Void {
		if (view == lastView)
			return;
		lastView = view;
		save();
	}

	function save():Void {
		try {
			sys.io.File.saveContent(boardFile(), haxe.Json.stringify({tab: lastTab, view: lastView}));
		} catch (e:Dynamic) {
			ctx.log("could not save the board's tab and view: " + e);
		}
	}

	/** `leaving`: the town or the dungeon is ending, and the board takes the game's layers under it along. */
	function closeBoard(leaving:Bool = false):Void {
		if (board == null)
			return;
		var closing = board;
		closing.close(leaving);
		if (closing.freed.length > 0)
			ctx.log("board closed on leaving; gave the game back its menu layers: " + closing.freed.join(", "));
	}
}
