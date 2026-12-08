package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.util.FlxTimer;

using StringTools;

class Boyfriend extends Character
{
	public var startedDeath:Bool = false;

	public function new(x:Float, y:Float, ?char:String = 'bf')
	{
		super(x, y, char, true);
	}

	override function update(elapsed:Float)
	{
		if (!debugMode)
		{
			var curAnimName:String = null;
			var curAnimFinished:Bool = false;

			if (animateAtlas != null)
			{
				curAnimName = atlasPlayingAnim;
				curAnimFinished = animateAtlas.anim.finished;
			}
			else if (animation.curAnim != null)
			{
				curAnimName = animation.curAnim.name;
				curAnimFinished = animation.curAnim.finished;
			}

			if (curAnimName != null)
			{
				if (curAnimName.startsWith('sing'))
				{
					holdTimer += elapsed;
				}
				else
					holdTimer = 0;

				if (curAnimName.endsWith('miss') && curAnimFinished && !debugMode)
				{
					playAnim('idle', true, false, 10);
				}

				if (curAnimName == 'firstDeath' && curAnimFinished && startedDeath)
				{
					playAnim('deathLoop');
				}
			}
		}

		super.update(elapsed);
	}
}
