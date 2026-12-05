package mods.hall_of_heroes;

/** One hero's column on the board. A class: the game's mod compiler does not take named typedefs. */
class HeroRow {
	public var id:Int;

	public var name:String;

	public var constant:String;

	public var skinId:Int = 0;

	public var owned:Bool = false;

	public var level:Int = 0;

	public var ascension:Int = 0;

	public var xp:Int = 0;

	/** XP the current level started at, and the next level's; -1 at the table's end. */
	public var levelXp:Int = 0;

	public var nextXp:Int = -1;

	/** At the most this ascension allows: more XP is lost, as ascending starts again at level 1. */
	public var capped:Bool = false;

	public var urTrophies:Array<Bool> = [];

	public var bossTrophies:Array<Bool> = [];

	/** What the shop asks to unlock a hero the account has not got, such as "500 GEMS". */
	public var cost:String = "";

	public function new(id:Int, name:String, constant:String) {
		this.id = id;
		this.name = name;
		this.constant = constant;
	}
}
