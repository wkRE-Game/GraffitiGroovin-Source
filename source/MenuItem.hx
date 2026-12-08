package;

import flixel.FlxSprite;

/**
 * Lightweight menu sprite carrying an explicit z-index (`z`) for depth sorting
 * (`MainMenuState.byZ`) and its registered animation names (`anims`).
 */
class MenuItem extends FlxSprite
{
	public var z:Int = 0;
	public var anims:Array<String> = [];

	/** Legacy compatibility fields for stock WeekEditorState. */
	public var targetY:Float = 0;
	public var week:FlxSprite;
	public var flashingInt:Int = 0;

	public function new(?X:Float = 0, ?Y:Float = 0, ?zOrWeek:Dynamic = 0)
	{
		super(X, Y);

		if (Std.isOfType(zOrWeek, Int))
		{
			this.z = cast zOrWeek;
		}
		else if (Std.isOfType(zOrWeek, String))
		{
			var weekName:String = cast zOrWeek;
			var graphic = Paths.image('storymenu/' + weekName);
			if (graphic != null)
				loadGraphic(graphic);
		}

		week = this;
		antialiasing = ClientPrefs.globalAntialiasing;
	}
}
