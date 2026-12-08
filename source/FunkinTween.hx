package;

import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.math.FlxPoint;
import flixel.tweens.FlxTween;
import flixel.tweens.misc.AngleTween;
import flixel.tweens.misc.ColorTween;
import flixel.tweens.misc.NumTween;
import flixel.tweens.misc.VarTween;
import flixel.tweens.motion.CircularMotion;
import flixel.tweens.motion.CubicMotion;
import flixel.tweens.motion.LinearMotion;
import flixel.tweens.motion.LinearPath;
import flixel.tweens.motion.QuadMotion;
import flixel.tweens.motion.QuadPath;
import flixel.util.FlxColor;

/**
 * Tagged FlxTween wrapper that cancels any previous tween sharing the same tag
 * and cleans up tweenMap automatically upon completion.
 */
class FunkinTween
{
	public static var tweenMap:Map<String, FlxTween> = new Map<String, FlxTween>();

	public static function stop(tag:String):Void
	{
		if (tag != null && tweenMap.exists(tag))
		{
			var existing = tweenMap.get(tag);
			tweenMap.remove(tag);
			if (existing != null)
			{
				existing.cancel();
				existing.destroy();
			}
		}
	}

	public static function fixOptions(tag:String, ?options:TweenOptions):TweenOptions
	{
		if (options == null)
			options = {};

		var origOnComplete = options.onComplete;
		options.onComplete = function(twn:FlxTween):Void
		{
			if (tag != null && tweenMap.get(tag) == twn)
				tweenMap.remove(tag);
			if (origOnComplete != null)
				origOnComplete(twn);
		};
		return options;
	}

	public static function tween(tag:String, Object:Dynamic, Values:Dynamic, Duration:Float = 1, ?Options:TweenOptions):VarTween
	{
		stop(tag);
		var twn = FlxTween.tween(Object, Values, Duration, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function num(tag:String, FromValue:Float, ToValue:Float, Duration:Float = 1, ?Options:TweenOptions, ?TweenFunction:Float->Void):NumTween
	{
		stop(tag);
		var twn = FlxTween.num(FromValue, ToValue, Duration, fixOptions(tag, Options), TweenFunction);
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function angle(tag:String, ?Sprite:FlxSprite, FromAngle:Float, ToAngle:Float, Duration:Float = 1, ?Options:TweenOptions):AngleTween
	{
		stop(tag);
		var twn = FlxTween.angle(Sprite, FromAngle, ToAngle, Duration, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function color(tag:String, ?Sprite:FlxSprite, Duration:Float = 1, FromColor:FlxColor, ToColor:FlxColor, ?Options:TweenOptions):ColorTween
	{
		stop(tag);
		var twn = FlxTween.color(Sprite, Duration, FromColor, ToColor, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function linearMotion(tag:String, Object:FlxObject, FromX:Float, FromY:Float, ToX:Float, ToY:Float, DurationOrSpeed:Float = 1,
			UseDuration:Bool = true, ?Options:TweenOptions):LinearMotion
	{
		stop(tag);
		var twn = FlxTween.linearMotion(Object, FromX, FromY, ToX, ToY, DurationOrSpeed, UseDuration, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function quadMotion(tag:String, Object:FlxObject, FromX:Float, FromY:Float, ControlX:Float, ControlY:Float, ToX:Float, ToY:Float,
			DurationOrSpeed:Float = 1, UseDuration:Bool = true, ?Options:TweenOptions):QuadMotion
	{
		stop(tag);
		var twn = FlxTween.quadMotion(Object, FromX, FromY, ControlX, ControlY, ToX, ToY, DurationOrSpeed, UseDuration, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function cubicMotion(tag:String, Object:FlxObject, FromX:Float, FromY:Float, aX:Float, aY:Float, bX:Float, bY:Float, ToX:Float, ToY:Float,
			Duration:Float = 1, ?Options:TweenOptions):CubicMotion
	{
		stop(tag);
		var twn = FlxTween.cubicMotion(Object, FromX, FromY, aX, aY, bX, bY, ToX, ToY, Duration, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function circularMotion(tag:String, Object:FlxObject, CenterX:Float, CenterY:Float, Radius:Float, Angle:Float, Clockwise:Bool,
			DurationOrSpeed:Float = 1, UseDuration:Bool = true, ?Options:TweenOptions):CircularMotion
	{
		stop(tag);
		var twn = FlxTween.circularMotion(Object, CenterX, CenterY, Radius, Angle, Clockwise, DurationOrSpeed, UseDuration, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function linearPath(tag:String, Object:FlxObject, Points:Array<FlxPoint>, DurationOrSpeed:Float = 1, UseDuration:Bool = true,
			?Options:TweenOptions):LinearPath
	{
		stop(tag);
		var twn = FlxTween.linearPath(Object, Points, DurationOrSpeed, UseDuration, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function quadPath(tag:String, Object:FlxObject, Points:Array<FlxPoint>, DurationOrSpeed:Float = 1, UseDuration:Bool = true,
			?Options:TweenOptions):QuadPath
	{
		stop(tag);
		var twn = FlxTween.quadPath(Object, Points, DurationOrSpeed, UseDuration, fixOptions(tag, Options));
		if (tag != null)
			tweenMap.set(tag, twn);
		return twn;
	}

	public static function cancelTweensOf(Object:Dynamic, ?FieldPaths:Array<String>):Void
	{
		FlxTween.cancelTweensOf(Object, FieldPaths);
	}

	public static function completeTweensOf(Object:Dynamic, ?FieldPaths:Array<String>):Void
	{
		FlxTween.completeTweensOf(Object, FieldPaths);
	}
}
