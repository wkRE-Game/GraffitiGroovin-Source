package;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.util.FlxColor;
import openfl.display.BlendMode;

/**
 * Animated pulsing concentric `bgcircle` background used in CreditsState and options.OptionsState.
 * Matches GraffitiGroovin.exe 1:1 (5 ADD-blended centered circles pulsing from scale 2.5 -> 0.9).
 */
class OoooYouLikeMen extends FlxSpriteGroup
{
	var timer:Float = 0;

	public function new()
	{
		super();

		for (i in 0...5)
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('bgcircle'));
			spr.scale.set(2.25, 2.25);
			spr.updateHitbox();
			spr.screenCenter();
			spr.scrollFactor.set();
			spr.alpha = 0;
			spr.blend = BlendMode.ADD;
			spr.antialiasing = ClientPrefs.globalAntialiasing;
			spr.moves = false;
			add(spr);
		}
		scrollFactor.set();
	}

	override public function update(elapsed:Float):Void
	{
		timer += elapsed * 0.2;
		if (timer > 1)
			timer = 0;

		for (i in 0...members.length)
		{
			var prog:Float = (i + 1) * 0.2 + timer;
			if (prog > 1)
				prog -= 1;

			var s:Float = 2.5 - prog * 1.6;
			members[i].scale.set(s, s);
			members[i].alpha = (1 - prog) * 0.25;
			members[i].color = color;
		}
		super.update(elapsed);
	}

	override function set_color(Value:FlxColor):FlxColor
	{
		return color = Value;
	}
}
