package;

import flixel.FlxSprite;
import flixel.system.FlxAssets.FlxGraphicAsset;

/**
 * FreeplayState character showcase sprite storing base coordinates, Perlin wobble offset, z-order, and name.
 */
class CharacterSprite extends FlxSprite
{
	public var initialX:Float = 0;
	public var initialY:Float = 0;
	public var perlinOffset:Float = 0;
	public var z:Float = 0;
	public var name:String;

	public function new(?X:Float = 0, ?Y:Float = 0, ?SimpleGraphic:FlxGraphicAsset)
	{
		super(X, Y, SimpleGraphic);
		initialX = X;
		initialY = Y;
		antialiasing = ClientPrefs.globalAntialiasing;
	}
}
