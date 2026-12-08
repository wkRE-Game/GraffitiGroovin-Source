package;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;

using StringTools;

/**
 * 3-hit Skarlet boss health bar used during Freakpunk.
 * Matches GraffitiGroovin.exe 1:1 (bar coords/scale, animation list, icon placement,
 * beatHit retrigger, shitHit loss transition, and hurt threshold).
 */
class HealthBarBoss extends FlxSpriteGroup
{
	public var bar:FlxSprite;
	public var icon:Icon;
	public var hit:Float = 3;
	public var anims:Array<String> = ['3', '2', '1', '2-loss', '1-loss'];
	public var iconAnimation:String = 'idle';
	public var yxis:Float = 500;

	public function new(x:Float, y:Float, char:String, ?downScroll:Bool = false)
	{
		super(x, y);

		var useDownScroll:Bool = downScroll || ClientPrefs.effectiveDownScroll();
		yxis = useDownScroll ? 50 : 570;

		// Shift top-right 3-hit bar -140px left in downscroll so it clears the always-on Pause button
		var barX:Float = useDownScroll ? 860 : 1000;
		var iconX:Float = useDownScroll ? 760 : 900;

		bar = new FlxSprite(barX, yxis);
		bar.frames = Paths.getSparrowAtlas('hud/health/health-skarlet', 'skarlet');
		for (i in anims)
		{
			bar.animation.addByPrefix(i, i + '0', 24, false);
		}
		bar.setGraphicSize(Std.int(bar.width / 1.4));
		bar.antialiasing = ClientPrefs.globalAntialiasing;
		bar.updateHitbox();
		bar.animation.play('3');

		if (char.startsWith('skarlet'))
			char = 'skarlet';

		icon = new Icon(iconX, getCharY(char, bar.y), 'skarlet', ['icon neutral', 'icon losing', 'neutral to losing', 'losing to neutral']);
		add(bar);
		add(icon);
	}

	public function getCharY(char:String, barY:Float):Float
	{
		switch (char)
		{
			case 'skarlet':
				return barY - 100;
			case 'bf':
				return barY + 15;
			default:
				return barY + 15;
		}
	}

	public function beatHit(curBeat:Int = 0):Void
	{
		icon.animation.play(iconAnimation, true);
		if (bar.animation.curAnim != null)
			bar.animation.play(bar.animation.curAnim.name);
	}

	public function shitHit():Void
	{
		hit -= 1;
		if (hit >= 1)
		{
			var hitStr:String = '' + Std.int(hit);
			bar.animation.play(hitStr + '-loss');
			bar.animation.finishCallback = function(name:String)
			{
				bar.animation.play('' + Std.int(hit));
			};
		}
	}

	public function setIconSize(size:Int):Void
	{
		icon.setGraphicSize(Std.int(size));
		icon.updateHitbox();
	}

	override function update(elapsed:Float):Void
	{
		iconAnimation = (hit <= 1) ? 'hurt' : 'idle';
		super.update(elapsed);
	}
}
