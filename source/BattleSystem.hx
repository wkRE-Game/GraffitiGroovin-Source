package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

using StringTools;

/**
 * Interactive QTE / rhythm battle mechanic used in Freakpunk (Skarlet vs. Mora).
 * Reconstructed 1:1 from GraffitiGroovin.exe (`BattleSystem`).
 */
class BattleSystem extends FlxSprite
{
	public var state:BattleState = NOT_IN_BATTLE;
	public var finishCallback:(Bool, Bool)->Void = null;
	public var onCuePhase:(state:BattleState, isDodge:Bool)->Void = null;
	public var animOffsets:Map<String, Array<Float>> = new Map<String, Array<Float>>();

	public var opponentLives:Int = 5;

	public var skarletPunch:BGSprite;
	public var slash:BGSprite;
	public var knockoutBG:BGSprite;
	public var healthBar:FlxSprite;
	public var healthIcon:FlxSprite;
	public var diffText:FlxText;

	public var stepTime:Float = 0;
	public var nextStateTime:Float = 0;
	public var _lastSongPos:Float = 0;
	public var _lastBeatHit:Int = -999999;

	public var hitWindow:Float = 0.3;
	public var lastPressed:Float = 9999;
	public var slashStart:Float = 0.65;
	public var attackerIsDad:Bool = false;
	public var spamPardon:Int = 3;

	public function new(?finishCallback:(Bool, Bool)->Void, ?stepTime:Float)
	{
		super(360, 100);
		scrollFactor.set();

		this.finishCallback = finishCallback;
		this.stepTime = (stepTime == null || Math.isNaN(stepTime)) ? (Conductor.crochet / 1000) : stepTime;

		// Main timing-ring HUD sprite (exact indices & offsets from binary)
		frames = Paths.getSparrowAtlas('battleSystem/battleHud', 'fightuwu');
		animation.addByPrefix('intro', 'intro', 24, false);
		animation.addByPrefix('one', 'one', 24, false);
		animation.addByPrefix('two', 'two', 24, false);
		animation.addByIndices('confirm', 'confirm', [0, 1, 2, 3, 4, 5], '', 24, false);
		animation.addByIndices('good', 'confirm', [6, 7, 8, 9, 10, 11, 12, 13, 14], '', 24, false);
		animation.addByPrefix('miss', 'miss', 24, false);

		addOffset('intro', 0, 0);
		addOffset('one', 25, 30);
		addOffset('two', -34, -29);
		addOffset('confirm', -72, -73);
		addOffset('good', -72, -72);
		addOffset('miss', -20, -130);

		antialiasing = ClientPrefs.globalAntialiasing;
		active = true;
		visible = false;

		var game:PlayState = PlayState.instance;

		// Skarlet ultimate punch FX overlay (used during brutalizeOpponent)
		skarletPunch = new BGSprite('battleSystem/SKARLET_PUNCH', 'fightuwu', 0, 0, 0, 0, ['skarlet ult']);
		skarletPunch.scale.set(1.35, 1.35);
		skarletPunch.y -= 50;
		skarletPunch.updateHitbox();
		skarletPunch.screenCenter();
		skarletPunch.alpha = 0.00001;
		game.add(skarletPunch);

		var scaleMult:Float = 1.0 / game.defaultCamZoom;

		// Fullscreen KO background loop placed behind GF in camGame
		knockoutBG = new BGSprite('battleSystem/KO SCREEN', 'fightuwu', 0, 0, 0, 0, ['screen loop'], true);
		knockoutBG.scale.set(scaleMult * 0.9, scaleMult * 0.9);
		knockoutBG.updateHitbox();
		knockoutBG.screenCenter();
		knockoutBG.alpha = 0.00001;
		game.addBehindGF(knockoutBG);

		// Slash FX overlay placed behind GF in camGame
		slash = new BGSprite('battleSystem/SLASH', 'fightuwu', 0, 0, 0, 0, ['SLASH']);
		slash.scale.set(scaleMult * 0.64, scaleMult * 0.64);
		slash.updateHitbox();
		slash.screenCenter();
		slash.x += 80;
		slash.y -= 50;
		slash.alpha = 0.00001;
		if (slash.animation.curAnim != null)
			slash.animation.curAnim.paused = true;
		slash.animation.finishCallback = function(_)
		{
			slash.visible = false;
		};
		game.addBehindGF(slash);

		// Mora boss health bar (bottom-left in upscroll, top-left in downscroll)
		var barY:Float = ClientPrefs.effectiveDownScroll() ? 50 : 550;
		healthBar = new FlxSprite(50, barY);
		healthBar.frames = Paths.getSparrowAtlas('battleSystem/MORA BAR', 'fightuwu');
		healthBar.antialiasing = ClientPrefs.globalAntialiasing;
		healthBar.animation.addByPrefix('anim', 'hp bar', 0, false);
		healthBar.animation.play('anim', true, false, 5 - opponentLives);
		if (healthBar.animation.curAnim != null)
			healthBar.animation.curAnim.pause();
		healthBar.setGraphicSize(Std.int(healthBar.width / 1.1));
		healthBar.updateHitbox();
		healthBar.scrollFactor.set();
		healthBar.cameras = [game.camHUD];
		game.add(healthBar);

		// Mora boss health icon
		healthIcon = new FlxSprite(healthBar.x + 250, barY + 15);
		healthIcon.frames = Paths.getSparrowAtlas('hud/icon/icon-mora', 'skarlet');
		healthIcon.antialiasing = ClientPrefs.globalAntialiasing;
		healthIcon.animation.addByPrefix('anim', 'icon neutral', 24, false);
		healthIcon.animation.play('anim', true);
		healthIcon.setGraphicSize(Std.int(healthIcon.width / 1.3));
		healthIcon.updateHitbox();
		healthIcon.scrollFactor.set();
		healthIcon.cameras = [game.camHUD];
		game.add(healthIcon);

		// Centered timing feedback text (e.g. "75ms LATE" / "52ms EARLY")
		diffText = new FlxText(0, 0, 0, '75ms LATE!');
		diffText.setFormat(null, 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		diffText.borderSize = 2;
		diffText.scrollFactor.set();
		game.add(diffText);
		diffText.cameras = [game.camHUD];
		diffText.screenCenter();
		diffText.alpha = 0;
	}

	public function addOffset(name:String, x:Float = 0, y:Float = 0):Void
	{
		animOffsets.set(name, [x, y]);
	}

	public function playAnim(animName:String, force:Bool = false):Void
	{
		animation.play(animName, force);
		if (animOffsets.exists(animName))
		{
			var daOffset:Array<Float> = animOffsets.get(animName);
			offset.set(daOffset[0], daOffset[1]);
		}
	}

	public function start():Void
	{
		FlxG.sound.play(Paths.sound('clickText'), 0.75);
		playAnim('intro', true);
		visible = true;
		state = INTRO;
		PlayState.instance.passedCheckpoint = false;
		spamPardon = 3;
		lastPressed = 9999;
		_lastSongPos = Conductor.songPosition;
		if (onCuePhase != null)
			onCuePhase(INTRO, attackerIsDad);
		trace('start: ' + state);
	}

	public function nextState():Void
	{
		var game:PlayState = PlayState.instance;

		switch (state)
		{
			case INTRO:
				FlxG.sound.play(Paths.sound('dialogue'), 1.0);
				playAnim('one', true);
				state = ONE;
				if (onCuePhase != null)
					onCuePhase(ONE, attackerIsDad);
				trace('intro: ' + state);

			case ONE:
				FlxG.sound.play(Paths.sound('dialogue'), 1.0);
				playAnim('two', true);
				state = TWO;
				if (onCuePhase != null)
					onCuePhase(TWO, attackerIsDad);
				trace('one: ' + state);

			case TWO:
				FlxG.sound.play(Paths.sound('dialogue'), 1.0);
				playAnim('confirm', true);
				state = CONFIRM;
				var attacker:Character = attackerIsDad ? game.dad : game.boyfriend;
				if (attacker != null && attacker.hasAnimation('pre-attack'))
					attacker.playSpecialAnim('pre-attack', true);
				if (attackerIsDad && game.boyfriend != null && game.boyfriend.hasAnimation('pre-dodge'))
					game.boyfriend.playSpecialAnim('pre-dodge', true);
				if (onCuePhase != null)
					onCuePhase(CONFIRM, attackerIsDad);

			default:
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		var game:PlayState = PlayState.instance;
		if (game == null)
			return;

		var curBeat:Int = @:privateAccess game.curBeat;
		if (_lastBeatHit != curBeat)
		{
			_lastBeatHit = curBeat;
			if (healthIcon != null)
				healthIcon.animation.play('anim', true);
		}

		if (state == NOT_IN_BATTLE)
		{
			_lastSongPos = Conductor.songPosition;
			return;
		}

		nextStateTime -= (Conductor.songPosition - _lastSongPos) / 1000.0;
		while (nextStateTime <= 0)
		{
			nextStateTime += stepTime;
			nextState();
		}

		var pressed:Bool = !game.cpuControlled && Controls.instance != null && Controls.instance.DODGE;

		switch (state)
		{
			case TWO:
				if (pressed)
				{
					if (nextStateTime < stepTime)
					{
						lastPressed = 0;
						trace('pressed space on time');
					}
					else
					{
						spamPardon--;
						trace('pressed too early or spammed');
					}
				}

			case CONFIRM:
				if (pressed)
				{
					lastPressed = 0;
					trace('pressed space on time');
				}
				lastPressed += elapsed;

				if (animation.curAnim != null && animation.curAnim.finished)
				{
					var attacker:Character = attackerIsDad ? game.dad : game.boyfriend;
					if (attacker != null)
						attacker.playSpecialAnim('attack', true);

					if ((lastPressed < hitWindow && spamPardon > 0) || game.cpuControlled)
					{
						state = GOOD;
						if (onCuePhase != null)
							onCuePhase(GOOD, attackerIsDad);
						trace('confirm: ' + state + ', lastPressed: ' + lastPressed);

						if (!game.cpuControlled)
						{
							var diff:Float = lastPressed - 0.125;
							var isLate:Bool = diff < 0;
							diff = Math.abs(diff);
							if (diff >= 0.04)
							{
								FlxTween.cancelTweensOf(diffText);
								diffText.text = Math.round(diff * 1000) + 'ms ' + (isLate ? 'LATE' : 'EARLY');
								diffText.screenCenter();
								diffText.alpha = 1;
								FlxTween.tween(diffText, {alpha: 0}, 0.5, {startDelay: 1.5});
							}
						}

						game.passedCheckpoint = true;
						playAnim('good', true);
						FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);

						if (attackerIsDad)
						{
							game.boyfriend.playSpecialAnim('dodge', true);
						}
						else
						{
							game.dad.playSpecialAnim('hurt', true);
							opponentLives--;
							if (healthBar != null && healthBar.animation.curAnim != null)
							{
								var frameIdx:Int = 5 - opponentLives;
								if (frameIdx < 0) frameIdx = 0;
								if (frameIdx > 5) frameIdx = 5;
								healthBar.animation.curAnim.curFrame = frameIdx;
							}
						}
					}
					else
					{
						state = MISS;
						if (onCuePhase != null)
							onCuePhase(MISS, attackerIsDad);
						trace('confirm: ' + state);
						playAnim('miss', true);
						FlxG.sound.play(Paths.sound('missnote' + FlxG.random.int(1, 3)), 0.6);

						if (attackerIsDad)
						{
							game.boyfriend.playSpecialAnim('hurt', true);
							if (game.skarletBar != null)
								game.skarletBar.shitHit();
						}
						else
						{
							if (game.dad.animOffsets.exists('dodge'))
							{
								game.dad.playSpecialAnim('dodge', true);
							}
							else
							{
								game.dad.specialAnim = false;
								game.dad.dance();
							}
						}
					}
				}

			case GOOD | MISS:
				if (animation.curAnim != null && animation.curAnim.finished)
				{
					if (finishCallback != null)
						finishCallback(state == GOOD, attackerIsDad);
					visible = false;
					state = NOT_IN_BATTLE;
					if (onCuePhase != null)
						onCuePhase(NOT_IN_BATTLE, attackerIsDad);
					trace('ending battle');
				}

			default:
		}

		_lastSongPos = Conductor.songPosition;
	}

	/**
	 * Choreographs the final Freakpunk knockout sequence (1:1 with GraffitiGroovin.exe).
	 * Coordinates with `assets/stages/fightuwu.lua`'s `brutalizeOpponent(0..3)` hook.
	 */
	public function brutalizeOpponent():Void
	{
		var game:PlayState = PlayState.instance;
		if (game == null)
			return;

		var dur:Float = Math.max(0.01, (FlxG.camera.zoom - game.defaultCamZoom) * 2.0);
		FlxTween.tween(FlxG.camera, {zoom: game.defaultCamZoom}, dur, {ease: FlxEase.linear});

		game.camZooming = false;
		game.dad.stunned = true;
		game.dad.skipDance = true;
		game.dad.holdAnim = true;
		game.isCameraOnForcedPos = false;
		visible = false;
		state = NOT_IN_BATTLE;
		if (onCuePhase != null)
			onCuePhase(NOT_IN_BATTLE, attackerIsDad);
		game.callOnLuas('brutalizeOpponent', [0]);

		var jumpscareDone:Bool = false;
		game.dad.animFinishCallback = function(name:String)
		{
			if (name == 'angry')
			{
				game.cameraSpeed = 1.5;
				game.dad.playSpecialAnim('jumpscare', true);
				game.callOnLuas('brutalizeOpponent', [1]);
			}
			else if (name == 'jumpscare' && !jumpscareDone)
			{
				jumpscareDone = true;
				game.dad.visible = false;
				game.boyfriend.stunned = true;
				game.boyfriend.holdAnim = true;
				game.boyfriend.skipDance = true;
				game.boyfriend.playSpecialAnim('daigo', true);
				game.callOnLuas('brutalizeOpponent', [2]);
			}
		};

		var killedDone:Bool = false;
		game.boyfriend.animFinishCallback = function(name:String)
		{
			if (name == 'killedmora' && !killedDone)
			{
				killedDone = true;
				game.modchartTimers.set('battlesystem skarlet hey', new FlxTimer().start(1.0, function(_)
				{
					game.boyfriend.playAnim('hey', true);
				}));
				game.dad.playSpecialAnim('ko', true);
				game.dad.visible = true;
			}
		};

		var punchDone:Bool = false;
		game.modchartTimers.set('battleSystem knockout punch', new FlxTimer().start(4.75, function(_)
		{
			if (!punchDone)
			{
				punchDone = true;
				skarletPunch.alpha = 1;
				skarletPunch.dance(true);
			}
		}));

		game.modchartTimers.set('battleSystem knockout kill', new FlxTimer().start(6.0, function(_)
		{
			game.boyfriend.playSpecialAnim('killedmora', true);
			skarletPunch.visible = false;
			slash.visible = true;
			slash.dance(true);
			slash.alpha = 1;
			knockoutBG.dance(true);
			knockoutBG.alpha = 1;
			game.modchartTweens.set('battleSystem knockout alpha tween', FlxTween.tween(knockoutBG, {alpha: 0}, 0.5, {
				startDelay: slashStart + 1.5,
				ease: FlxEase.linear
			}));
			game.callOnLuas('brutalizeOpponent', [3]);
		}));

		game.dad.playSpecialAnim('angry', true);
	}
}
