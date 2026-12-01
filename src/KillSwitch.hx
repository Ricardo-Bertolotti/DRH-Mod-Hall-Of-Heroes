package mods.hall_of_heroes;

/** One of this week's kill switches of an Ultimate Rampage map. A class: the mod compiler takes no named typedefs. */
class KillSwitch {
	public var name:String;

	public var description:String;

	/** The floor it starts on; 0 if the game does not say. */
	public var floor:Int;

	/** Its icon: a class of the game's swf at this path. */
	public var iconFile:String;

	public var iconName:String;

	public function new(name:String, description:String, floor:Int, iconFile:String, iconName:String) {
		this.name = name;
		this.description = description;
		this.floor = floor;
		this.iconFile = iconFile;
		this.iconName = iconName;
	}
}
