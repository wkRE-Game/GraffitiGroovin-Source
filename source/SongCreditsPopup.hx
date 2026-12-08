package;

import flixel.FlxSprite;
import flixel.addons.effects.FlxSkewedSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

using StringTools;

/**
 * Song title & composer popup banner with skewed black parallelogram, bold Alphabet text,
 * and keyframed spinning vinyl disc.
 * Matches GraffitiGroovin.exe 1:1.
 */
class SongCreditsPopup extends FlxSpriteGroup
{
	public var disc:FlxSprite;
	public var discSize:Dynamic = {x: 206, y: 205};
	public var startTransform:Array<Array<Float>> = [
		[80, 174, 0],
		[80, 174, 0],
		[290, 44, 0],
		[190, 212, 10],
		[190, 212, 10],
		[206, 205, -3],
		[206, 205, -3],
		[206, 205, -1],
		[206, 205, -1],
		[206, 205, 0]
	];
	public var startPositions:Array<Float> = [-489, -337, -185, 6, 6, -6, -6, -2, -2, 0];
	public var endPositions:Array<Float> = [0, 0, 13, 13, 16, 16, 18, 18, 16, 16, 8, 8, -27, -27, -190, -190, -479, -479, -560];
	public var started:Bool = false;

	public function new()
	{
		super(-640, 200);

		var bg:FlxSkewedSprite = new FlxSkewedSprite(-100, 0);
		bg.makeGraphic(612, 125, FlxColor.BLACK);
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		bg.offset.x -= -20;
		bg.skew.x = -20;
		bg.alpha = 0.5;
		add(bg);

		var songFormatted:String = PlayState.SONG.song.toLowerCase().replace(' ', '-');
		var titleText:String = PlayState.SONG.song.toUpperCase();
		var titleScale:Float = 0.75;

		switch (songFormatted)
		{
			case 'candy-sauce':
				titleScale = 0.6;
			case 'carrotbyte':
				titleScale = 0.65;
			case 'fuss', 'fuss-(erect)':
				titleText = 'FUSS';
			case 'philly-nice':
				titleScale = 0.65;
			case 'streetstyle', 'streetstyle-(erect)':
				titleScale = 0.65;
				titleText = 'STREETSTYLE';
		}

		var songText:Alphabet = new Alphabet(0, 14, '', true, false, 0, titleScale);
		add(songText);
		songText.changeText(titleText);
		songText.x = -450;
		songText.x -= songText.width * 0.5;

		var composer:String = '';
		var curWeek:WeekData = WeekData.getCurrentWeek();
		if (curWeek != null && curWeek.songs != null)
		{
			for (song in curWeek.songs)
			{
				if (Std.string(song[0]).toLowerCase().replace(' ', '-') == songFormatted)
				{
					composer = song[2] != null ? Std.string(song[2]) : '';
					trace('Got composer: ' + composer);
					break;
				}
			}
		}

		if (composer != '')
		{
			var composerScale:Float = (composer == 'Kalpy Ft. SugarMoon' || composer == 'Kalpy Ft. nasadotexe') ? 0.35 : 0.55;
			var compText:Alphabet = new Alphabet(0, 74, '', true, false, 0, composerScale);
			add(compText);
			compText.changeText(composer);
			compText.x = -450;
			compText.x -= compText.width * 0.5;
		}

		var discAtlas:FlxAtlasFrames = Paths.fileExists('images/songcredits/disc.png', IMAGE)
			? Paths.getSparrowAtlas('songcredits/disc')
			: Paths.getSparrowAtlas('songcredits/disc', 'shared');

		disc = new FlxSprite(350, -30);
		disc.frames = discAtlas;
		disc.antialiasing = ClientPrefs.globalAntialiasing;
		disc.animation.addByPrefix('start', 'disc loop', 24, false);
		disc.animation.addByPrefix('loop', 'disc loop', 24, true);
		disc.animation.addByPrefix('end', 'disk spin', 24, false);
		disc.scale.set(1.17, 1.17);
		disc.updateHitbox();
		add(disc);
	}

	public function start():Void
	{
		disc.animation.play('start');
		visible = true;
		started = true;
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (started && disc != null && disc.animation.curAnim != null)
		{
			if (disc.animation.curAnim.finished)
			{
				switch (disc.animation.curAnim.name)
				{
					case 'end':
						visible = false;
						PlayState.instance.remove(this);
						destroy();
						return;
					case 'start':
						disc.animation.play('loop', true);
						disc.angle = 0;
						disc.scale.set(1.17, 1.17);
						new FlxTimer().start(3.0, function(tmr:FlxTimer)
						{
							disc.animation.play('end', true);
							disc.scale.set(1.0, 1.0);
							disc.updateHitbox();
						});
				}
			}

			var animName:String = disc.animation.curAnim.name;
			var posArray:Array<Float> = (animName == 'end') ? endPositions : ((animName == 'start') ? startPositions : null);

			x = 0;
			if (posArray != null)
			{
				x = posArray[Std.int(FlxMath.bound(disc.animation.curAnim.curFrame, 0, posArray.length - 1))];
			}

			if (animName == 'start')
			{
				var t:Array<Float> = startTransform[Std.int(FlxMath.bound(disc.animation.curAnim.curFrame, 0, startTransform.length - 1))];
				disc.scale.set((t[0] / discSize.x) * 1.17, (t[1] / discSize.y) * 1.17);
				disc.angle = t[2];
			}
		}
	}
}
