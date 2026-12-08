package;

import flixel.FlxObject;
import flixel.util.FlxAxes;

/**
 * Static extension helpers for FlxObject/FlxSprite positioning.
 */
class FlxSpriteExt
{
	public static function centerTo<T:FlxObject>(sprite:T, to:FlxObject, ?axes:FlxAxes = XY):T
	{
		if (sprite == null || to == null)
			return sprite;

		if (axes == null)
			axes = XY;
		if (axes != Y)
			sprite.x = (to.width * 0.5) - (sprite.width * 0.5);
		if (axes != X)
			sprite.y = (to.height * 0.5) - (sprite.height * 0.5);

		return sprite;
	}
}
