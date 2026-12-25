package mods.hall_of_heroes;

import facade.DBFacade;
import facade.GameMasterLocale;
import gameMasterDictionary.GMDungeonModifier;
import gameMasterDictionary.GMHero;
import gameMasterDictionary.GMInfiniteDungeon;
import gameMasterDictionary.GMMapNode;
import gameMasterDictionary.GMOffer;
import mods.api.Dictionaries;
import mods.api.account.Account;

/** The heroes, the Ultimate Rampage maps and the bosses, read from the game once the account is in. */
class Data {
	public static final HERO_IDS:Array<Int> = [101, 102, 103, 104, 105, 106, 107, 108];

	public static final HERO_CONSTANTS:Array<String> = [
		"BERSERKER", "RANGER", "SORCERER", "BATTLE_CHEF", "VAMPIRE_HUNTER", "GHOST_SAMURAI", "PYROMANCER", "DRAGON_KNIGHT"
	];

	public static final HERO_NAMES:Array<String> = [
		"BERSERKER", "RANGER", "SORCERER", "BATTLE CHEF", "VAMPIRE HUNTER", "GHOST SAMURAI", "PYROMANCER", "DRAGON KNIGHT"
	];

	/** The Ultimate Rampage maps, in A to Z order of the names the game shows. */
	public static final UR_MAPS:Array<String> = [
		"INFINITE_ARENA", "INFINITE_CATACOMBS", "INFINITE_VILLAGE", "INFINITE_ICE_CAVES", "INFINITE_DINO", "INFINITE_TEMPLE", "INFINITE_TRIBAL",
		"INFINITE_PRISON", "INFINITE_AZTECH"
	];

	public static final UR_NAMES:Array<String> = ["ARENA", "BARROWS", "BATTLEHEIM", "CAVERNS", "DINO PARK", "FROSTGAARD", "JUNGLE", "PRISON", "RUINS"];

	/** Whose picture stands for each of them: its campaign boss's, and the Ruins' own. */
	public static final UR_PICTURES:Array<String> = [
		"ARENA_BOSS_2", "CATACOMBS_BOSS", "NORDIC_VILLAGE_BOSS", "ICE_CAVES_BOSS", "DINO_BOSS", "TEMPLE_BOSS", "TRIBAL_BOSS", "PRISON_BOSS",
		"INFINITE_AZTECH"
	];

	/** The campaign's boss maps, in the game's order, and their names as the game shows them. */
	public var bosses(default, null):Array<GMMapNode> = [];

	public var bossNames(default, null):Array<String> = [];

	public var urMaps(default, null):Array<Null<GMMapNode>> = [];

	public var heroes(default, null):Array<HeroRow> = [];

	/** This week's kill switches of each Ultimate Rampage map, in `urMaps`' order. */
	public var killSwitches(default, null):Array<Array<KillSwitch>> = [];

	public function new(game:DBFacade, account:Account) {
		var byConstant:Map<String, GMMapNode> = new Map();
		for (item in game.gameMaster.mapNodeById.toArray()) {
			var map:GMMapNode = cast item;
			if (map == null)
				continue;
			byConstant.set(map.Constant, map);
			if (map.NodeType == GMMapNode.BOSS_NODE_TYPE)
				bosses.push(map);
		}
		bosses.sort((a, b) -> a.Id < b.Id ? -1 : a.Id > b.Id ? 1 : 0);
		for (boss in bosses) {
			var name = facade.GameMasterLocale.getGameMasterSubString("DUNGEON_NAME", boss.Constant);
			name = name == null || name == "" ? boss.Constant : name.toUpperCase();
			// The game names a map's second boss as its first (Knight Fortress, Dark Barrows, Icewater Caverns).
			bossNames.push(bossNames.indexOf(name) >= 0 ? name + " 2" : name);
		}
		for (constant in UR_MAPS)
			urMaps.push(byConstant.get(constant));
		for (map in urMaps)
			killSwitches.push(map == null ? [] : weekly(game, map));

		for (i in 0...HERO_IDS.length)
			heroes.push(row(game, account, i));
	}

	function row(game:DBFacade, account:Account, index:Int):HeroRow {
		var id = HERO_IDS[index];
		var hero = new HeroRow(id, HERO_NAMES[index], HERO_CONSTANTS[index]);
		hero.urTrophies = [for (_ in urMaps) false];
		hero.bossTrophies = [for (_ in bosses) false];
		var owned = null;
		for (h in account.inventory.heroes)
			if ((h.classId : Int) == id)
				owned = h;
		var info = owned == null ? null : game.dbAccountInfo.inventoryInfo.getAvatarInfoForAvatarInstanceId(owned.id);
		if (info == null) {
			hero.cost = cost(game, id);
			return hero;
		}
		hero.owned = true;
		hero.skinId = owned.skinId;
		hero.level = owned.level;
		hero.ascension = info.mAscensionLevel;
		hero.xp = info.experience;
		// The game's own reading of its XP table. At the level cap a hero ascends once that level's bar is full
		// too (AvatarInfo.canAscend); only XP past it is lost.
		var gmHero = info.gmHero;
		var index = gmHero.getLevelIndex(hero.xp, hero.ascension);
		hero.nextXp = gmHero.getExpFromIndex(index);
		hero.capped = (hero.level : UInt) >= GMHero.maxLevelForAscension(info.mAscensionLevel) && hero.xp >= hero.nextXp;
		// The trophy mask is the hero's for good; the map completion one starts over at each ascension.
		hero.urTrophies = [for (map in urMaps) map != null && info.hasTrophy(map.BitIndex)];
		hero.bossTrophies = [for (map in bosses) info.hasTrophy(map.BitIndex)];
		return hero;
	}

	/**
	 * A map's kill switches this week, as its battle pop-up shows them. The server sends them with the
	 * account and again when the week rolls over: they are only read here, never asked for.
	 */
	static function weekly(game:DBFacade, map:GMMapNode):Array<KillSwitch> {
		var out:Array<KillSwitch> = [];
		var detail:Null<generatedCode.InfiniteMapNodeDetail> = null;
		try {
			detail = game.getInfiniteDungeonDetailForNodeId(map.Id);
		} catch (e:Dynamic) {
			// Not connected to the game's servers yet: nothing to show, the tab says so.
			detail = null;
		}
		if (detail == null || detail.modifiers == null)
			return out;
		var dungeon:GMInfiniteDungeon = cast Dictionaries.get(game.gameMaster.infiniteDungeonsByConstant, map.InfiniteDungeon);
		for (i in 0...detail.modifiers.length) {
			var modifier:GMDungeonModifier = cast Dictionaries.get(game.gameMaster.dungeonModifierById, detail.modifiers[i]);
			if (modifier == null)
				continue;
			out.push(killSwitch(modifier, dungeon != null && i < dungeon.DModFloorStart.length ? (dungeon.DModFloorStart[i] : Int) : 0));
		}
		return out;
	}

	/** Every kill switch the game has, in its order, whatever the week: for the tab's guide. */
	public static function allKillSwitches(game:DBFacade):Array<KillSwitch> {
		var modifiers:Array<GMDungeonModifier> = [];
		for (item in game.gameMaster.dungeonModifierById.toArray()) {
			var modifier:GMDungeonModifier = cast item;
			if (modifier != null)
				modifiers.push(modifier);
		}
		modifiers.sort((a, b) -> a.Id < b.Id ? -1 : a.Id > b.Id ? 1 : 0);
		return [for (modifier in modifiers) killSwitch(modifier, 0)];
	}

	/** A kill switch's name and description as the game's battle pop-up shows them. */
	static function killSwitch(modifier:GMDungeonModifier, floor:Int):KillSwitch {
		var name = GameMasterLocale.getGameMasterSubString("DUNGEON_MODIFIER_NAME", modifier.Constant);
		var description = GameMasterLocale.getGameMasterSubString("DUNGEON_MODIFIER_DESCRIPTION", modifier.Constant);
		return new KillSwitch(name == null || name == "" ? modifier.Constant : name.toUpperCase(),
			description == null || description == "" ? (modifier.Description == null ? "" : modifier.Description) : description, floor,
			modifier.IconFilepath, modifier.IconName);
	}

	/** The shop's price of a hero, from its offer. */
	static function cost(game:DBFacade, heroId:Int):String {
		for (offer in game.gameMaster.Offers) {
			var o:GMOffer = offer;
			if (o.Details != null && o.Details.length > 0 && (o.Details[0].HeroId : Int) == heroId)
				return o.mPrice + " " + (o.CurrencyType == null || o.CurrencyType == "PREMIUM" ? "GEMS" : o.CurrencyType.toUpperCase());
		}
		return "";
	}
}
