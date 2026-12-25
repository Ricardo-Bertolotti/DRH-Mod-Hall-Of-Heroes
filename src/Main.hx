package mods.hall_of_heroes;

import brain.stateMachine.State;
import brain.stateMachine.StateMachine;
import facade.DBFacade;
import haxe.Json;
import mods.api.Context;
import mods.api.MenuButton;
import mods.api.Mod;
import mods.api.settings.KeyAction;
import openfl.display.Sprite;
import openfl.ui.Keyboard;
import stateMachine.mainStateMachine.RunState;
import stateMachine.mainStateMachine.TownState;
import sys.FileSystem;
import sys.io.File;
import town.HomeState;

/**
 * Hall of Heroes: a round button (a trophy with the purple ascension star) opens a board of every
 * hero's trophies (Ultimate Rampage and campaign bosses), level, ascension and experience, and this
 * week's kill switches of each Ultimate Rampage map. The button is the api's: the player keeps it in
 * town, in dungeons, in both or in neither. Everything is read from what the game holds once the account
 * is in: nothing is sent.
 */
class Main extends Mod {
	/** The board's own file, for the api, and its size at most in bytes: it holds two small numbers. */
	static inline final FILE = "board";

	static inline final FILE_SIZE = 500;

	var ctx:Context;

	var facade:Null<DBFacade>;

	var art:Null<Art>;

	var board:Null<Board>;

	var button:MenuButton;

	/** On the town's home screen or in a dungeon: where the board opens. */
	var here:Bool = false;

	/** The key that opens or closes the board. */
	var boardKey:KeyAction;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		// Without a picture it does not show: that comes with the game's art.
		button = ctx.menuButton(null, [MenuButton.TOWN, MenuButton.DUNGEONS]);
		button.onPress(openBoard);
		// I opens or closes the board, with the button hidden too; the player can rebind it under CONTROLS.
		boardKey = ctx.keys.action("board", "Heroes board", "Opens or closes the Hall of Heroes board.", Keyboard.I);
		boardKey.onPress(function() {
			if (board != null)
				closeBoard();
			else if (here)
				openBoard();
		});
		// These events also fire for every monster's AI state: a few class checks, nothing else.
		ctx.core.onStateEnter(function(_, state:State) {
			if (Std.isOfType(state, HomeState) || Std.isOfType(state, RunState)) {
				// Going from home straight into a run (party, matchmaking) does not exit the home screen.
				closeBoard(true);
				here = true;
			}
		});
		ctx.core.onStateExit(function(_, state:State) {
			// Leaving the town from its home screen exits the town alone, up to DRH 21.
			if (Std.isOfType(state, HomeState) || Std.isOfType(state, TownState) || Std.isOfType(state, RunState)) {
				here = false;
				closeBoard(true);
			}
		});
	}

	override public function ready(ctx:Context):Void {
		loadTab();
		facade = ctx.core.facade;
		new Art(facade, function(loaded:Art) {
			art = loaded;
			button.icon = icon;
		});
	}

	override public function dispose():Void {
		closeBoard();
		if (art != null)
			art.destroy();
	}

	/** The blue level star on the left, the purple ascension star on the right, the golden trophy in front. */
	function icon(into:Sprite):Void {
		var level = new Sprite();
		level.x = -11;
		level.y = 1;
		art.levelStar("", 22, level);
		into.addChild(level);
		var ascension = new Sprite();
		ascension.x = 11;
		ascension.y = 1;
		art.star("", 20, ascension);
		into.addChild(ascension);
		var cup = new Sprite();
		cup.y = -2;
		art.trophy(30, cup, true);
		into.addChild(cup);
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

	/** Reads the file as if anyone could have written it: too big is not read, and only a tab and a view the board has count. */
	function loadTab():Void {
		try {
			var path = ctx.data + "/" + FILE + ".json";
			if (!FileSystem.exists(path))
				return;
			if (FileSystem.stat(path).size > FILE_SIZE)
				throw "too big";
			var saved:Dynamic = Json.parse(File.getContent(path));
			lastTab = choice(saved.tab, 3);
			lastView = choice(saved.view, 2);
		} catch (e:Dynamic) {
			ctx.log(FILE + ".json is not the board's, opening the first tab: " + e);
		}
	}

	/** A saved number from 0 to `last`, else 0. */
	static function choice(value:Dynamic, last:Int):Int {
		if (!Std.isOfType(value, Float))
			return 0;
		var n:Float = value;
		return n >= 0 && n <= last ? Std.int(n) : 0;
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
		ctx.save(FILE, {tab: lastTab, view: lastView});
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
