package;

import flixel.math.FlxPoint;

/**
 * Custom pause menu button sprite supporting z-ordering and per-state idle position offsets.
 */
class PauseItem extends FlxSpriteExtra
{
	public var z:Int = 0;
	public var idleOffset:FlxPoint;
	public var isIdle:Bool = false;

	public function new(x:Float = 0, y:Float = 0)
	{
		super(x, y);
		idleOffset = new FlxPoint(0, 0);
		antialiasing = ClientPrefs.globalAntialiasing;
		moves = false;
	}

	public function playAnim(anim:String, ?force:Bool = false):Void
	{
		animation.play(anim, force);
		isIdle = (anim == 'idle');
	}

	override public function draw():Void
	{
		var oldX:Float = x;
		var oldY:Float = y;
		if (isIdle && idleOffset != null)
		{
			x = oldX + idleOffset.x;
			y = oldY + idleOffset.y;
		}
		super.draw();
		x = oldX;
		y = oldY;
	}
}
