package;

import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Pre-styled centered Akira FlxText retaining its baseline Y coordinate.
 */
class DaText extends FlxText
{
	public var saveY:Float = 0;

	public function new(x:Float, y:Float, text:String)
	{
		super(x, y, 0);
		this.text = text;
		this.size = 16;
		this.saveY = y;
		setFormat(Paths.font('akira.ttf'), 28, FlxColor.WHITE, CENTER);
	}
}
