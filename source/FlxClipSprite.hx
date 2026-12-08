package;

import flixel.FlxSprite;
import flixel.math.FlxRect;
import flixel.system.FlxAssets.FlxGraphicAsset;

/**
 * FlxSprite subclass that refreshes the active frame immediately when clipRect changes
 * without rounding the clip rectangle, fixing clipped hold-note and sprite desyncs.
 */
class FlxClipSprite extends FlxSprite
{
	public function new(?X:Float = 0, ?Y:Float = 0, ?SimpleGraphic:FlxGraphicAsset)
	{
		super(X, Y, SimpleGraphic);
	}

	override function set_clipRect(rect:FlxRect):FlxRect
	{
		clipRect = rect;

		if (frames != null && animation != null && animation.frameIndex >= 0 && animation.frameIndex < frames.frames.length)
		{
			frame = frames.frames[animation.frameIndex];
		}

		return rect;
	}
}
