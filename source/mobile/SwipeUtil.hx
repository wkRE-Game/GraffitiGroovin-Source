package mobile;

import flixel.FlxG;

/**
 * Swipe gesture detection utility supporting both touch swipes and desktop drag-swipes
 * via HaxeFlixel's FlxG.swipes list (minimum travel threshold > 25px).
 */
class SwipeUtil
{
	static inline var MIN_DISTANCE:Float = 25.0;

	public static var swipeUp(get, never):Bool;
	public static var swipeDown(get, never):Bool;
	public static var swipeLeft(get, never):Bool;
	public static var swipeRight(get, never):Bool;
	public static var swipeAny(get, never):Bool;

	/**
	 * Optional desktop drag hook retained for API compatibility; Flixel 5.9 populates FlxG.swipes
	 * automatically for both FlxTouch and FlxMouseButton.
	 */
	public static function updateDesktopDrag():Void
	{
	}

	@:noCompletion
	static function get_swipeUp():Bool
	{
		#if (!FLX_NO_TOUCH || !FLX_NO_MOUSE)
		if (FlxG.swipes != null)
		{
			for (swipe in FlxG.swipes)
			{
				if (swipe == null || swipe.distance <= MIN_DISTANCE)
					continue;
				var dx:Float = swipe.endPosition.x - swipe.startPosition.x;
				var dy:Float = swipe.endPosition.y - swipe.startPosition.y;
				if (dy < 0 && Math.abs(dy) >= Math.abs(dx))
					return true;
			}
		}
		#end
		return false;
	}

	@:noCompletion
	static function get_swipeDown():Bool
	{
		#if (!FLX_NO_TOUCH || !FLX_NO_MOUSE)
		if (FlxG.swipes != null)
		{
			for (swipe in FlxG.swipes)
			{
				if (swipe == null || swipe.distance <= MIN_DISTANCE)
					continue;
				var dx:Float = swipe.endPosition.x - swipe.startPosition.x;
				var dy:Float = swipe.endPosition.y - swipe.startPosition.y;
				if (dy > 0 && Math.abs(dy) >= Math.abs(dx))
					return true;
			}
		}
		#end
		return false;
	}

	@:noCompletion
	static function get_swipeLeft():Bool
	{
		#if (!FLX_NO_TOUCH || !FLX_NO_MOUSE)
		if (FlxG.swipes != null)
		{
			for (swipe in FlxG.swipes)
			{
				if (swipe == null || swipe.distance <= MIN_DISTANCE)
					continue;
				var dx:Float = swipe.endPosition.x - swipe.startPosition.x;
				var dy:Float = swipe.endPosition.y - swipe.startPosition.y;
				if (dx < 0 && Math.abs(dx) > Math.abs(dy))
					return true;
			}
		}
		#end
		return false;
	}

	@:noCompletion
	static function get_swipeRight():Bool
	{
		#if (!FLX_NO_TOUCH || !FLX_NO_MOUSE)
		if (FlxG.swipes != null)
		{
			for (swipe in FlxG.swipes)
			{
				if (swipe == null || swipe.distance <= MIN_DISTANCE)
					continue;
				var dx:Float = swipe.endPosition.x - swipe.startPosition.x;
				var dy:Float = swipe.endPosition.y - swipe.startPosition.y;
				if (dx > 0 && Math.abs(dx) > Math.abs(dy))
					return true;
			}
		}
		#end
		return false;
	}

	@:noCompletion
	inline static function get_swipeAny():Bool
	{
		return swipeUp || swipeDown || swipeLeft || swipeRight;
	}
}
