package;

import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Pre-styled centered Akira FlxText with saveY baseline used by TitleState's intro sequence.
 */
class IntroText extends FlxText
{
	public var saveY:Float = 0;

	public function new(x:Float, y:Float, text:String, size:Int = 32)
	{
		super(x, y, 0);
		this.text = text;
		this.saveY = y;
		antialiasing = ClientPrefs.globalAntialiasing;
		setFormat(Paths.font('akira.ttf'), size, FlxColor.WHITE, CENTER);
	}
}
