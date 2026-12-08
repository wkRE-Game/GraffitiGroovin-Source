package;

import flixel.util.FlxTimer;

/**
 * Tagged FlxTimer subclass with static map-based deduplication and cancellation.
 */
class FunkinTimer extends FlxTimer
{
	public static var timerMap:Map<String, FunkinTimer> = new Map<String, FunkinTimer>();

	public var tag:String;

	public function new(?tag:String, ?manager:FlxTimerManager)
	{
		super(manager);
		this.tag = tag;
	}

	public static function timer(tag:String, time:Float = 1, ?onComplete:FlxTimer->Void, loops:Int = 1):FunkinTimer
	{
		if (tag != null)
			stop(tag);

		var tmr = new FunkinTimer(tag);
		if (tag != null)
			timerMap.set(tag, tmr);

		tmr.start(time, onComplete, loops);
		return tmr;
	}

	public static function stop(tag:String):Void
	{
		if (tag != null && timerMap.exists(tag))
		{
			var existing = timerMap.get(tag);
			timerMap.remove(tag);
			if (existing != null)
				existing.cancel();
		}
	}

	override public function cancel():Void
	{
		if (tag != null && timerMap.get(tag) == this)
			timerMap.remove(tag);
		super.cancel();
	}

	override function onLoopFinished():Void
	{
		if (finished && tag != null && timerMap.get(tag) == this)
			timerMap.remove(tag);
		super.onLoopFinished();
	}
}
