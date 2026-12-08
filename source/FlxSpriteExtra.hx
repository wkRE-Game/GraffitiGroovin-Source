package;

import flixel.FlxSprite;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flixel.util.FlxColor;

/**
 * Convenience FlxSprite subclass with solid rectangle generation and flicker-free hide/show helpers.
 */
class FlxSpriteExtra extends FlxSprite
{
	public function new(?X:Float = 0, ?Y:Float = 0, ?SimpleGraphic:FlxGraphicAsset)
	{
		super(X, Y, SimpleGraphic);
	}

	override public function makeGraphic(Width:Int, Height:Int, Color:FlxColor = FlxColor.WHITE, Unique:Bool = false, ?Key:String):FlxSpriteExtra
	{
		super.makeGraphic(Width, Height, Color, Unique, Key);
		return this;
	}

	public function makeSolid(Width:Float, Height:Float, Color:FlxColor = FlxColor.WHITE, Unique:Bool = false, ?Key:String):FlxSpriteExtra
	{
		super.makeGraphic(1, 1, Color, Unique, Key);
		scale.set(Width, Height);
		updateHitbox();
		return this;
	}

	public function hide():FlxSpriteExtra
	{
		alpha = 0.0001;
		return this;
	}

	public function show():FlxSpriteExtra
	{
		alpha = 1.0;
		return this;
	}
}
