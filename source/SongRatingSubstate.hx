package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxGridOverlay;
import flixel.addons.effects.FlxSkewedSprite;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.sound.FlxSound;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import mobile.TouchUtil;

using StringTools;

/**
 * End-of-song results & ranking substate showing animated score, accuracy bar,
 * misses, letter rank (D/C/B/A/S), and Skarlet/BF victory reaction.
 */
class SongRatingSubstate extends MusicBeatSubstate
{
	public static var goodMin:Float = 0.75;
	public static var ratingBadSound:String = 'songratings/boowomp';
	public static var ratingGoodSound:String = 'songratings/good';
	public static var ratingBadAnim:String = 'bad';
	public static var ratingGoodAnim:String = 'good';

	public var results:FlxSprite;
	public var character:FlxSprite;
	public var scoreTxt:Alphabet;
	public var accuracyTxt:Alphabet;
	public var missesTxt:Alphabet;
	public var emptyBar:FlxSprite;
	public var bar:FlxSkewedSprite;
	public var rank:FlxSprite;

	public var intendedRating:Float = 1;
	public var intendedScore:Int = 12340;
	public var intendedMisses:Int = 10;

	public var timePassed:Float = 0;
	public var doingRating:Bool = false;
	public var nextTick:Float = 0;
	public var flashTimer:Float = 0;
	public var allowFlashing:Bool = false;
	public var colorTween:FlxTween;
	public var scrollSnd:FlxSound;

	public var onFinish:Void->Void = null;

	public var characterSpriteName:String = 'skarlet_victory';
	public var characterOffsets:FlxPoint = FlxPoint.get(80, 560);
	public var grid:FlxSprite;

	public var started:Bool = false;
	public var finalTimer:FlxTimer;
	public var canFinish:Bool = false;
	public var endSound:FlxSound;
	var touchDelay:Float = 0.25;

	public var finalization:SongRatingSubstate->Void;

	public function new(rating:Float = 1, score:Int = 12340, misses:Int = 10, ?onFinish:Void->Void)
	{
		finalization = function(self:SongRatingSubstate)
		{
			if (self.intendedRating >= goodMin)
			{
				self.character.animation.play(ratingGoodAnim, true);
				self.endSound = FlxG.sound.play(Paths.sound(ratingGoodSound), 0.25);
			}
			else
			{
				self.character.animation.play(ratingBadAnim, true);
				self.endSound = FlxG.sound.play(Paths.sound(ratingBadSound), 0.25);
			}
			self.canFinish = true;

			var targetRank:String = switch (Math.floor((self.intendedRating * 100) / 25))
			{
				case 1: 'C';
				case 2: 'B';
				case 3: 'A';
				case 4: 'S';
				default: '';
			};
			if (targetRank != '' && (self.rank.animation.curAnim == null || self.rank.animation.curAnim.name != targetRank))
			{
				self.rank.animation.play(targetRank);
			}
		};

		super();

		intendedRating = rating;
		intendedScore = score;
		intendedMisses = misses;
		this.onFinish = onFinish;

		if (PlayState.SONG != null
			&& PlayState.SONG.player1 != null
			&& PlayState.SONG.player1.toLowerCase().replace(' ', '-').startsWith('bf'))
		{
			characterSpriteName = 'bf_victory';
			characterOffsets.set(50, 550);
		}

		Paths.image('songratings/results');
		Paths.image('songratings/rankings');
		Paths.image('songratings/' + characterSpriteName);
		Paths.image('songratings/bar');

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		new FlxTimer().start(0.1, function(_)
		{
			startThing();
		});
	}

	public function startThing():Void
	{
		grid = new FlxSprite(0, 0, FlxGridOverlay.createGrid(1, 1, 17, 10, true, 0xAAFFFFFF, 0x66FFFFFF));
		grid.scale.set(80, 80);
		grid.updateHitbox();
		grid.velocity.set(40, 40);
		grid.alpha = 0;
		grid.scrollFactor.set(0, 0);
		add(grid);
		FlxTween.tween(grid, {alpha: 1}, 1, {ease: FlxEase.quadOut});

		addText(150, 130, 'ACCURACY:', 0.75);
		accuracyTxt = addText(736, 130, '0%', 0.75);
		accuracyTxt.x -= accuracyTxt.width;

		addText(150, 185, 'SCORE:', 0.75);
		scoreTxt = addText(736, 185, '0', 0.75);
		if (intendedRating <= 0)
		{
			scoreTxt.changeText(Std.string(intendedScore));
			for (l in scoreTxt.lettersArray)
				if (l != null)
					l.color = FlxColor.BLACK;
		}
		scoreTxt.x -= scoreTxt.width;

		addText(150, 240, 'MISSES:', 0.75);
		missesTxt = addText(736, 240, '0', 0.75);
		if (intendedRating <= 0)
		{
			missesTxt.changeText(Std.string(intendedMisses));
			for (l in missesTxt.lettersArray)
				if (l != null)
					l.color = FlxColor.BLACK;
		}
		missesTxt.x -= missesTxt.width;

		addText(150, 320, 'D', 0.7);
		addText(290, 320, 'C', 0.7);
		addText(430, 320, 'B', 0.7);
		addText(570, 320, 'A', 0.7);
		addText(710, 320, 'S', 0.7);

		emptyBar = new FlxSprite(100, 405, Paths.image('songratings/bar'));
		emptyBar.color = 0xFF1F1F1F;
		emptyBar.antialiasing = ClientPrefs.globalAntialiasing;
		emptyBar.scrollFactor.set(0, 0);
		add(emptyBar);

		bar = new FlxSkewedSprite(emptyBar.x + 48, emptyBar.y + 5);
		bar.makeGraphic(585, 20, FlxColor.WHITE);
		bar.skew.x = -35;
		bar.antialiasing = ClientPrefs.globalAntialiasing;
		bar.scrollFactor.set(0, 0);
		bar.clipRect = new FlxRect(0, 0, 0, bar.frameHeight);
		add(bar);
		bar.color = 0xFF505050;

		addText(230, 510, 'RANK', 1.2, true);

		rank = new FlxSprite(450, 390);
		rank.frames = Paths.getSparrowAtlas('songratings/rankings');
		rank.antialiasing = ClientPrefs.globalAntialiasing;
		rank.scrollFactor.set(0, 0);
		rank.offset.set(0, 0);
		rank.animation.addByPrefix('D', 'D', 24, false);
		rank.animation.addByPrefix('C', 'C', 24, false);
		rank.animation.addByPrefix('B', 'B', 24, false);
		rank.animation.addByPrefix('A', 'A', 24, false);
		rank.animation.addByPrefix('S', 'S', 24, false);
		rank.animation.play('D', true);
		add(rank);

		results = new FlxSprite(25, 20).loadGraphic(Paths.image('songratings/results'));
		results.antialiasing = ClientPrefs.globalAntialiasing;
		results.scrollFactor.set(0, 0);
		add(results);

		character = new FlxSprite(740, 180);
		character.frames = Paths.getSparrowAtlas('songratings/' + characterSpriteName);
		character.antialiasing = ClientPrefs.globalAntialiasing;
		character.scrollFactor.set(0, 0);
		character.animation.addByPrefix('intro', 'intro', 24, false);
		character.animation.addByPrefix('loop', 'loop', 24, true);
		character.animation.addByPrefix(ratingBadAnim, ratingBadAnim, 24, false);
		character.animation.addByPrefix(ratingGoodAnim, ratingGoodAnim, 24, false);
		character.animation.play('intro', true);
		character.offset.set(-characterOffsets.x, characterOffsets.y);
		characterOffsets.put();
		characterOffsets = null;
		character.animation.finishCallback = function(name:String)
		{
			if (name == 'intro')
			{
				character.animation.play('loop', true);
				doingRating = true;
			}
		};
		add(character);

		started = true;
	}

	public function addText(x:Float, y:Float, text:String, size:Float = 1, bold:Bool = false):Alphabet
	{
		var t:Alphabet = new Alphabet(0, 0, text, bold, false, 0, size);
		t.setPosition(x, y);
		t.scrollFactor.set(0, 0);
		add(t);

		if (!bold)
		{
			t.y -= 33;
			for (l in t.lettersArray)
			{
				if (l != null)
					l.color = FlxColor.BLACK;
			}
		}

		return t;
	}

	public function updateText(txt:Alphabet, newText:String):Void
	{
		if (txt != null)
		{
			txt.x += txt.width;
			txt.changeText(newText);
			txt.x -= txt.width;
			for (l in txt.lettersArray)
			{
				if (l != null)
					l.color = FlxColor.BLACK;
			}
		}
	}

	public function updateFlash():Void
	{
		if (results != null)
		{
			results.color = ((flashTimer * 10) % 2 < 1) ? 0xFFFFFF66 : 0xFFFFFFFF;
		}
	}

	public function cancelFinalTimer():Void
	{
		if (finalTimer != null)
		{
			finalTimer.destroy();
			finalTimer.cancel();
		}
		finalTimer = null;
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (!started)
			return;

		if (grid != null)
		{
			if (grid.x >= 0)
				grid.x -= 80;
			if (grid.y >= 0)
				grid.y -= 80;
		}

		if (touchDelay > 0)
			touchDelay -= elapsed;

		var finishedNow:Bool = false;
		var pressed:Bool = controls.BACK || controls.ACCEPT || (touchDelay <= 0 && TouchUtil.pointerJustPressed);
		if (pressed)
		{
			doingRating = true;
			timePassed = intendedRating * 2;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.25);
		}

		if (doingRating)
		{
			if (intendedRating > 0)
			{
				var totalTime:Float = intendedRating * 2;
				var prevPct:Float = Highscore.floorDecimal(Math.min((timePassed / totalTime) * intendedRating * 100, 100), 2);
				var prevTier:Int = Math.floor(prevPct / 25);

				timePassed += elapsed;
				nextTick -= elapsed;

				if (nextTick <= 0)
				{
					nextTick = 0.05;
					if (scrollSnd != null)
						scrollSnd.stop();
					scrollSnd = FlxG.sound.play(Paths.sound('scrollMenu'), 0.25);
				}

				if (timePassed >= totalTime)
				{
					timePassed = totalTime;
					doingRating = false;
					finishedNow = true;
					FlxG.sound.play(Paths.sound(intendedRating >= goodMin ? 'confirmMenu' : 'cancelMenu'), 0.25);
				}

				var curPct:Float = Highscore.floorDecimal(Math.min((timePassed / totalTime) * intendedRating * 100, 100), 2);
				var curTier:Int = Math.floor(curPct / 25);

				var targetColor:FlxColor = switch (curTier)
				{
					case 1: 0xFF888888;
					case 2: 0xFFB0B0B0;
					case 3: 0xFFFFFFFF;
					case 4: 0xFFFFFF66;
					default: 0xFFFFFFFF;
				};

				if (pressed)
					bar.color = targetColor;

				if (scrollSnd != null)
				{
					#if FLX_PITCH
					scrollSnd.pitch = (curPct / 100) + 1;
					#end
				}

				if (prevTier != curTier)
				{
					switch (curTier)
					{
						case 1:
							rank.animation.play('C', true);
						case 2:
							rank.animation.play('B', true);
						case 3:
							rank.animation.play('A', true);
						case 4:
							rank.animation.play('S', true);
					}

					if (colorTween != null)
						colorTween.cancel();
					colorTween = FlxTween.color(bar, 0.25, bar.color, targetColor, {ease: FlxEase.linear});
				}

				var pctSplit:Array<String> = Std.string(curPct).split('.');
				if (pctSplit.length < 2)
					pctSplit.push('');
				while (pctSplit[1].length < 2)
					pctSplit[1] += '0';

				var pctStr:String = (curPct == 100) ? (pctSplit[0] + '%') : (pctSplit.join('.') + '%');
				updateText(accuracyTxt, pctStr);
				updateText(scoreTxt, Std.string(Math.floor((timePassed / totalTime) * intendedScore)));
				updateText(missesTxt, Std.string(Math.floor((timePassed / totalTime) * intendedMisses)));

				bar.clipRect.width = Math.floor((timePassed / totalTime) * intendedRating * bar.frameWidth);
				bar.clipRect = bar.clipRect;
			}
			else
			{
				finishedNow = true;
				doingRating = false;
			}
		}

		if (allowFlashing)
		{
			flashTimer += elapsed;
			updateFlash();
		}

		if (finishedNow)
		{
			cancelFinalTimer();
			finalTimer = new FlxTimer().start(1, function(_)
			{
				finalization(this);
			});
			allowFlashing = true;
			updateFlash();
		}

		if (pressed)
		{
			cancelFinalTimer();
			if (canFinish)
			{
				if (endSound != null)
					FlxTween.tween(endSound, {volume: 0}, 0.5);
				close();
				if (onFinish != null)
					onFinish();
			}
			else
			{
				finalization(this);
				allowFlashing = true;
			}
		}
	}

	override function destroy():Void
	{
		cancelFinalTimer();
		if (colorTween != null)
			colorTween.cancel();
		super.destroy();
	}
}
