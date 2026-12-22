package mods.hall_of_heroes;

import brain.assetRepository.AssetLoadingComponent;
import brain.assetRepository.SwfAsset;
import brain.uI.UIObject;
import brain.utils.ColorMatrix;
import facade.DBFacade;
import gameMasterDictionary.GMMapNode;
import gameMasterDictionary.GMSkin;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.PixelSnapping;
import openfl.geom.Matrix;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * The game's own art: from its town swf the popup, its tab and round buttons, its fonts, the hero
 * icons, the hero tooltip's blue level star and the friend slot's purple ascension star; from its map
 * swf the world map's golden trophy and the bosses' icons. Layout after Ultimate Records'.
 */
class Art {
	static inline final TOWN_SWF = "Resources/Art2D/UI/db_UI_town.swf";

	static inline final MAP_SWF = "Resources/Art2D/UI/db_UI_map.swf";

	static inline final WORLD_MAP = "Map_2_1";

	static inline final ITEMS_SWF = "Resources/Art2D/Icons/Items/db_icons_items.swf";

	static inline final CHEST = "db_items_chests_legendary";

	static inline final GEMS = "db_items_gems_small";

	/** The chest's own size in its symbol, around the symbol's origin. */
	static inline final CHEST_BOX = 104.0;

	static inline final CUP_PIXELS = 64;

	/** The Ruins have no campaign boss: their picture is the pyramid on the world map. */
	static inline final RUINS = "INFINITE_AZTECH";

	/** The pyramid of the Ruins on the world map's own picture: its centre and the side of the square around it. */
	static inline final PYRAMID_X = 9546.0;

	static inline final PYRAMID_Y = 820.0;

	static inline final PYRAMID_SIDE = 165.0;

	/** A picture, twice the largest size it shows at. */
	static inline final PICTURE_PIXELS = 84;

	static inline final OUTLINE = 0x330000;

	/** The world map's trophy, drawn once; null until the map's swf is in, or if it has none. */
	var cup:Null<BitmapData>;

	public var ready(default, null):Bool = false;

	var facade:DBFacade;

	var loader:AssetLoadingComponent;

	/** Loads the hero and kill switch icons, only while a board shows them. */
	var iconLoader:Null<AssetLoadingComponent>;

	/** The bosses' and the Ruins' pictures by constant, drawn once from the world map; the maps show their boss's. */
	var pictures:Map<String, BitmapData> = new Map();

	var town:Null<SwfAsset>;

	var titleFont:String = "_sans";

	var bodyFont:String = "_sans";

	var embedded:Bool = false;

	/** `loaded` gets this art once its swf is in: maybe at once, before this constructor returns. */
	public function new(facade:DBFacade, loaded:Art->Void) {
		this.facade = facade;
		loader = new AssetLoadingComponent(facade);
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(TOWN_SWF), function(asset:SwfAsset) {
			town = asset;
			var sample = create("popup");
			var title = sample == null ? null : field(sample, "title_label");
			var body = sample == null ? null : field(sample, "message_label");
			if (title != null && body != null) {
				titleFont = title.defaultTextFormat.font;
				bodyFont = body.defaultTextFormat.font;
				embedded = title.embedFonts;
			}
			townIn = true;
			finish(loaded);
		});
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(MAP_SWF), function(map:SwfAsset) {
			makeCup(map);
			mapIn = true;
			finish(loaded);
		});
	}

	var townIn:Bool = false;

	var mapIn:Bool = false;

	/** Ready once both swfs are in, the trophy drawn. */
	function finish(loaded:Art->Void):Void {
		if (ready || !townIn || !mapIn)
			return;
		ready = true;
		loaded(this);
	}

	public function popup():MovieClip
		return create("popup");

	public function roundButton():MovieClip
		return create("options_panel_button");

	public function tab():MovieClip
		return create("UI_prompt_button_extended");

	/** The game's page arrows. */
	public function pager():Null<MovieClip>
		return create("pagination_fm");

	/** Turns the green prompt button red, for closing. */
	public static function red():ColorMatrixFilter {
		var matrix = new ColorMatrix();
		matrix.adjustHue(-115);
		matrix.adjustSaturation(1.5);
		return matrix.filter;
	}

	/** The picture of a campaign boss or of the Ruins, by constant, from its corner; false if it has none. */
	public function nodePicture(name:String, size:Float, into:Sprite):Bool {
		var picture = pictures.get(name);
		if (picture == null)
			return false;
		var image = new Bitmap(picture, PixelSnapping.AUTO, true);
		image.width = image.height = size;
		into.addChild(image);
		return true;
	}

	/** Lets go of the icons, once the board that showed them closes. */
	public function releaseIcons():Void {
		if (iconLoader != null)
			iconLoader.destroy();
		iconLoader = null;
	}

	/**
	 * The world map's golden trophy, greyed unless `earned`, centred on `into`. Drawn once from a map
	 * node into an image that every trophy then shares, as the board shows close to a hundred.
	 */
	public function trophy(size:Float, into:Sprite, earned:Bool):Void {
		if (cup == null)
			return;
		var image = new Bitmap(cup, PixelSnapping.AUTO, true);
		image.width = image.height = size;
		image.x = image.y = -size / 2;
		into.addChild(image);
		if (!earned)
			grey(into);
	}

	/** The blue level star, with `label` in it as the game's hero tooltip shows it, centred on `into`. */
	public function levelStar(label:String, size:Float, into:Sprite):Void {
		var tooltip = create("avatar_tooltip");
		var star = tooltip == null ? null : tooltip.getChildByName("star");
		var number = tooltip == null ? null : field(tooltip, "level_star_label");
		if (star == null || number == null)
			return;
		var both = new Sprite();
		both.addChild(star);
		both.addChild(number);
		number.text = label;
		place(both, size, into);
	}

	/** The golden trophy of a map node of the world map: its `defeated` clip's last part. */
	function makeCup(map:SwfAsset):Void {
		var type:Dynamic = map.getClass(WORLD_MAP);
		var world:Null<MovieClip> = type == null ? null : cast ASCompat.createInstance(type, []);
		if (world != null)
			makePictures(world);
		var art = world == null ? null : defeatedTrophy(world, 0);
		if (art == null)
			return;
		var bounds = art.getBounds(art);
		var scale = CUP_PIXELS / Math.max(bounds.width, bounds.height);
		cup = new BitmapData(CUP_PIXELS, CUP_PIXELS, true, 0);
		var matrix = new Matrix();
		matrix.translate(-(bounds.x + bounds.width / 2), -(bounds.y + bounds.height / 2));
		matrix.scale(scale, scale);
		matrix.translate(CUP_PIXELS / 2, CUP_PIXELS / 2);
		cup.draw(art, matrix, null, null, null, true);
	}

	/** Each campaign boss's icon and the Ruins' pyramid, from the world map, whose nodes have the bosses' constants. */
	function makePictures(world:MovieClip):Void {
		var ground:Null<DisplayObjectContainer> = cast world.getChildByName("worldmap");
		if (ground == null)
			return;
		for (item in facade.gameMaster.mapNodeById.toArray()) {
			var boss:GMMapNode = cast item;
			if (boss == null || boss.NodeType != GMMapNode.BOSS_NODE_TYPE)
				continue;
			var node = named(ground, boss.Constant, 0);
			var unlocked:Null<DisplayObjectContainer> = node == null ? null : cast node.getChildByName("unlocked");
			if (unlocked == null || unlocked.numChildren == 0)
				continue;
			var icon = unlocked.getChildAt(0);
			var box = icon.getBounds(icon);
			pictures.set(boss.Constant, picture(icon, box.x + box.width / 2, box.y + box.height / 2, Math.max(box.width, box.height)));
		}
		pictures.set(RUINS, round(picture(ground.getChildAt(0), PYRAMID_X, PYRAMID_Y, PYRAMID_SIDE)));
	}

	/** The clip called `name` in `box`: the world map keeps its nodes by region. */
	static function named(box:DisplayObjectContainer, name:String, depth:Int):Null<DisplayObjectContainer> {
		var found = box.getChildByName(name);
		if (found != null)
			return cast found;
		if (depth < 2)
			for (i in 0...box.numChildren)
				if (Std.isOfType(box.getChildAt(i), DisplayObjectContainer)) {
					var inside = named(cast box.getChildAt(i), name, depth + 1);
					if (inside != null)
						return inside;
				}
		return null;
	}

	/** A `side` square of `art` around a point, as an image: drawn four times larger, then halved twice, to stay sharp. */
	static function picture(art:DisplayObject, x:Float, y:Float, side:Float):BitmapData {
		var pixels = PICTURE_PIXELS * 4;
		var image = new BitmapData(pixels, pixels, true, 0);
		var scale = pixels / side;
		image.draw(art, new Matrix(scale, 0, 0, scale, pixels / 2 - x * scale, pixels / 2 - y * scale), null, null, null, true);
		while (pixels > PICTURE_PIXELS) {
			pixels = pixels >> 1;
			var half = new BitmapData(pixels, pixels, true, 0);
			half.draw(image, new Matrix(0.5, 0, 0, 0.5), null, null, null, true);
			image.dispose();
			image = half;
		}
		return image;
	}

	/** Cut to a disc with a dark edge, as the bosses' icons have. */
	static function round(image:BitmapData):BitmapData {
		var disc = new Sprite();
		disc.graphics.lineStyle(4, 0x2A1406);
		disc.graphics.beginBitmapFill(image, null, false, true);
		disc.graphics.drawCircle(image.width / 2, image.height / 2, image.width / 2 - 3);
		disc.graphics.endFill();
		var out = new BitmapData(image.width, image.height, true, 0);
		out.draw(disc, null, null, null, null, true);
		image.dispose();
		return out;
	}

	static function defeatedTrophy(node:DisplayObject, depth:Int):Null<DisplayObject> {
		if (!Std.isOfType(node, DisplayObjectContainer) || depth > 6)
			return null;
		var box:DisplayObjectContainer = cast node;
		if (node.name == "defeated" && box.numChildren > 0)
			return box.getChildAt(box.numChildren - 1);
		for (i in 0...box.numChildren) {
			var found = defeatedTrophy(box.getChildAt(i), depth + 1);
			if (found != null)
				return found;
		}
		return null;
	}

	/** The purple ascension star, with `label` in it as the game shows it by a friend, centred on `into`. */
	public function star(label:String, size:Float, into:Sprite):Void {
		var star = slotPart("friend_ascension");
		if (star == null)
			return;
		var number = field(cast star, "level");
		if (number != null)
			number.text = label;
		place(star, size, into);
	}

	function slotPart(name:String):Null<DisplayObject> {
		var slot = create("friend_slot");
		var part = slot == null ? null : slot.getChildByName(name);
		if (part == null)
			return null;
		slot.removeChild(part);
		part.visible = true;
		return part;
	}

	static function place(art:DisplayObject, size:Float, into:Sprite):Void {
		art.scaleX = art.scaleY = 1;
		var bounds = art.getBounds(art);
		var scale = size / Math.max(bounds.width, bounds.height);
		art.scaleX = art.scaleY = scale;
		art.x = -(bounds.x + bounds.width / 2) * scale;
		art.y = -(bounds.y + bounds.height / 2) * scale;
		into.addChild(art);
	}

	/** A hero's round icon: its skin's, else its default skin's. */
	public function hero(constant:String, skinId:Int, size:Float, into:Sprite):Void {
		var gm = facade.gameMaster;
		var skin:GMSkin = skinId > 0 ? gm.getSkinByType(skinId) : null;
		if (skin == null) {
			var gmHero = gm.getHeroByConstant(constant);
			if (gmHero != null)
				skin = gm.getSkinByConstant(gmHero.DefaultSkin);
		}
		if (skin != null)
			icon(skin.UISwfFilepath, skin.IconName, size, into);
	}

	/**
	 * An icon of the game's art, `name` in the swf at `file`, fitted to `size` and held still.
	 */
	public function icon(file:String, name:String, size:Float, into:Sprite):Void {
		if (file == null || file == "" || name == null || name == "")
			return;
		load(file, name, function(clip:MovieClip) {
			UIObject.scaleToFit(clip, size);
			into.addChild(clip);
		});
	}

	/** What an Ultimate Rampage run gives, centred on `into`: 0 the legendary chest, 1 the gems, 2 the trophy. */
	public function goal(which:Int, size:Float, into:Sprite):Void {
		if (which == 2)
			trophy(size - 2, into, true);
		else if (which == 1)
			load(ITEMS_SWF, GEMS, function(clip:MovieClip) place(clip, size, into));
		else
			// Its symbol holds more art beside the chest: scaled on the chest's own box and clipped to it.
			load(ITEMS_SWF, CHEST, function(clip:MovieClip) {
				clip.scaleX = clip.scaleY = size / CHEST_BOX;
				var box = new Sprite();
				box.graphics.beginFill(0);
				box.graphics.drawRect(-size / 2, -size / 2, size, size);
				box.graphics.endFill();
				into.addChild(clip);
				into.addChild(box);
				clip.mask = box;
				into.cacheAsBitmap = true;
			});
	}

	/** Gives `made` a still clip of the game's art, `name` in the swf at `file`, while the board is open. */
	function load(file:String, name:String, made:MovieClip->Void):Void {
		if (iconLoader == null)
			iconLoader = new AssetLoadingComponent(facade);
		iconLoader.getSwfAsset(DBFacade.buildFullDownloadPath(file), function(asset:SwfAsset) {
			var type:Dynamic = asset.getClass(name);
			if (type == null)
				return;
			var clip:MovieClip = cast ASCompat.createInstance(type, []);
			still(clip);
			made(clip);
		});
	}

	/** A layer for labels with the game's popup outline: one filter for all of them. */
	public function labels():Sprite {
		var layer = new Sprite();
		layer.mouseEnabled = false;
		layer.mouseChildren = false;
		layer.filters = [new GlowFilter(OUTLINE, 1, 4, 4, 4)];
		return layer;
	}

	public function text(title:Bool, size:Int, color:Int, width:Float, align:TextFormatAlign):TextField {
		var label = new TextField();
		label.selectable = false;
		label.mouseEnabled = false;
		label.embedFonts = embedded;
		label.width = width;
		label.height = size * 1.7;
		var format = new TextFormat(title ? titleFont : bodyFont, size, color);
		format.align = align;
		label.defaultTextFormat = format;
		return label;
	}

	public static function field(clip:DisplayObjectContainer, name:String):Null<TextField> {
		var child = clip.getChildByName(name);
		return Std.isOfType(child, TextField) ? cast child : null;
	}

	public static function grey(target:DisplayObject):Void {
		target.filters = [
			new ColorMatrixFilter([0.3, 0.59, 0.11, 0, 0, 0.3, 0.59, 0.11, 0, 0, 0.3, 0.59, 0.11, 0, 0, 0, 0, 0, 1, 0])
		];
		target.alpha = 0.45;
	}

	function create(name:String):Null<MovieClip> {
		var type:Dynamic = town == null ? null : town.getClass(name);
		return type == null ? null : cast ASCompat.createInstance(type, []);
	}

	/** Stops a clip's animation, which would cost every frame the board is open. */
	static function still(target:DisplayObject):Void {
		if (Std.isOfType(target, MovieClip)) {
			var clip:MovieClip = cast target;
			clip.gotoAndStop(1);
		}
		if (Std.isOfType(target, DisplayObjectContainer)) {
			var box:DisplayObjectContainer = cast target;
			for (i in 0...box.numChildren)
				still(box.getChildAt(i));
		}
	}

	public function destroy():Void {
		releaseIcons();
		if (cup != null)
			cup.dispose();
		cup = null;
		for (picture in pictures)
			picture.dispose();
		pictures = new Map();
		loader.destroy();
	}
}
