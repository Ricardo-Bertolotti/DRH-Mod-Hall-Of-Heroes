package mods.hall_of_heroes;

import brain.assetRepository.AssetLoadingComponent;
import brain.assetRepository.SwfAsset;
import brain.uI.UIObject;
import facade.DBFacade;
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
 * swf the world map's golden trophy. Layout after Ultimate Records'.
 */
class Art {
	static inline final TOWN_SWF = "Resources/Art2D/UI/db_UI_town.swf";

	static inline final MAP_SWF = "Resources/Art2D/UI/db_UI_map.swf";

	static inline final WORLD_MAP = "Map_2_1";

	static inline final CUP_PIXELS = 64;

	static inline final OUTLINE = 0x330000;

	/** The world map's trophy, drawn once; null until the map's swf is in, or if it has none. */
	var cup:Null<BitmapData>;

	public var ready(default, null):Bool = false;

	var facade:DBFacade;

	var loader:AssetLoadingComponent;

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
	 * An icon of the game's art, `name` in the swf at `file`, fitted to `size`. The loader keeps each swf
	 * once, so a board opened again reuses what it loaded.
	 */
	public function icon(file:String, name:String, size:Float, into:Sprite):Void {
		if (file == null || file == "" || name == null || name == "")
			return;
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(file), function(asset:SwfAsset) {
			var type:Dynamic = asset.getClass(name);
			if (type == null)
				return;
			var clip:MovieClip = cast ASCompat.createInstance(type, []);
			UIObject.scaleToFit(clip, size);
			into.addChild(clip);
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

	public function destroy():Void
		loader.destroy();
}
