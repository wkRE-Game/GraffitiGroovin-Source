package;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxGridOverlay;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import mobile.TouchUtil;

using StringTools;

/**
 * Custom Graffiti Groovin' line-based dialogue box (`DialogueBoxGraffiti`).
 * Renders full-screen Alphabet narration cards over a black backdrop, animated
 * scrolling grid, left/right character portraits with `sizeChar * 0.65` scaling,
 * bottom black bar, animated speech bubble with tilted stair-stepped speaker name
 * tags, typed `Alphabet` dialogue on a tilted text camera (`±6°`), silhouette
 * `'black'` mode, and scripted audio/camera events.
 */
class DialogueBoxGraffiti extends FlxSpriteGroup
{
	public var onComplete:Void->Void = null;
	public var finishThing:Void->Void = null;
	public var nextDialogueThing:Void->Void = null;

	public var blackBg:FlxSprite;
	public var blackBar:FlxSprite;
	public var gridBg:FlxSprite;
	public var skarlet:FlxSprite;
	public var boyfriend:FlxSprite;
	public var speechBubble:FlxSprite;
	public var skarletText:Alphabet;
	public var boyfriendText:Alphabet;
	public var narrationTexts:Array<Alphabet> = [];

	public var dialogue:Alphabet;
	public var lines:Array<String> = [];
	public var curLine:Int = -1;
	public var canType:Bool = false;
	public var characters:Array<String> = ['Skarlet', 'Bf'];
	public var skarletStartY:Float = 0;
	public var hasMusic:Bool = false;
	public var bg:FlxSprite;
	public var endBG:Bool = false;

	public var sizeChar:Map<String, Float> = [
		'Mora' => 1.4,
		'Skarlet' => 1.15,
		'Bf' => 1.1
	];

	public var lastWasBoyfriend:Bool = false;
	public var isBlack:Bool = true;
	public var textStored:String = '';
	public var animStored:String = '';
	public var startedBox:Bool = false;
	public var cancellableTimer:FlxTimer;
	public var canSkip:Bool = true;
	var touchDelay:Float = 0.12;

	// Dedicated transparent overlay camera for tilting typed dialogue text ±6°
	// without tilting portraits, speech bubble, or black bar on `camDialogue`.
	var textCam:FlxCamera;

	/**
	 * @param dialogueList Raw lines from `dialogue.txt` or `dialogue-end.txt`.
	 * @param musicName Optional music track name (in `'skarlet'` library); `null` or `""` for no music.
	 * @param bgName Optional end-dialogue background image (e.g. `'hud/bgmora'` in `'skarlet'` library).
	 * @param chars Optional `[leftCharacter, rightCharacter]` override (e.g. `['Mora', 'Skarlet']`).
	 */
	public function new(dialogueList:Array<String>, ?musicName:String = 'subway', ?bgName:String = null, ?chars:Array<String> = null)
	{
		super();

		lines = [];
		if (dialogueList != null)
		{
			for (raw in dialogueList)
			{
				lines.push(raw.replace('\r', ''));
			}
		}

		if (chars != null && chars.length >= 2)
		{
			characters = [normalizeCharKey(chars[0]), normalizeCharKey(chars[1])];
		}
		else
		{
			characters = detectCharacters();
		}

		hasMusic = (musicName != null && musicName.length > 0);
		if (hasMusic)
		{
			FlxG.sound.playMusic(Paths.music(musicName, 'skarlet'), 0.5);
		}

		endBG = (bgName != null && bgName.length > 0);
		if (endBG)
		{
			bg = new FlxSprite().loadGraphic(Paths.image(bgName, 'skarlet'));
			bg.alpha = 0;
			bg.screenCenter();
			bg.antialiasing = ClientPrefs.globalAntialiasing;
			add(bg);
		}

		// Scrolling 100x100 checkerboard grid backdrop (1400x1100, wrapped in update())
		gridBg = FlxGridOverlay.create(100, 100, 1400, 1100, true);
		gridBg.alpha = 0;
		add(gridBg);
		gridBg.setPosition(-100, -100);
		gridBg.velocity.set(25, 25);

		// Left portrait (characters[0]: Skarlet or Mora)
		var leftScale:Float = getCharScale(characters[0]) * 0.65;
		skarlet = new FlxSprite(60, FlxG.height - 90);
		skarlet.frames = Paths.getSparrowAtlas('dialogue/' + characters[0].toLowerCase() + '_portraits');
		skarlet.scale.set(leftScale, leftScale);
		skarlet.updateHitbox();
		skarlet.y = getCharY(characters[0]);
		skarlet.antialiasing = ClientPrefs.globalAntialiasing;
		skarletStartY = skarlet.y;
		skarlet.y += FlxG.height;
		add(skarlet);

		if (skarlet.frames != null)
		{
			for (frame in skarlet.frames.frames)
			{
				var animName:String = frame.name.split('0000')[0];
				skarlet.animation.addByPrefix(animName, animName, 24, false);
			}
		}
		skarlet.animation.play('glad', true);
		skarlet.animation.finishCallback = function(name:String)
		{
			if (name == 'normal')
			{
				if (dialogue != null && dialogue.finishedText)
				{
					skarlet.animation.play(name + 'Idle', true);
				}
				else if (!name.endsWith('Idle'))
				{
					skarlet.animation.play(name, true);
				}
			}
		};

		// Right portrait (characters[1]: Bf or Skarlet)
		var rightScale:Float = getCharScale(characters[1]) * 0.65;
		boyfriend = new FlxSprite(FlxG.width - 40, FlxG.height - 60);
		boyfriend.frames = Paths.getSparrowAtlas('dialogue/' + characters[1].toLowerCase() + '_portraits');
		boyfriend.scale.set(rightScale, rightScale);
		boyfriend.updateHitbox();
		boyfriend.flipX = (characters[1] != 'Bf');
		boyfriend.x -= boyfriend.width;
		boyfriend.y = getCharY(characters[1]);
		boyfriend.antialiasing = ClientPrefs.globalAntialiasing;
		add(boyfriend);

		if (boyfriend.frames != null)
		{
			for (frame in boyfriend.frames.frames)
			{
				var animName:String = frame.name.split('0000')[0];
				boyfriend.animation.addByPrefix(animName, animName, 24, false);
			}
		}
		boyfriend.animation.play('glad', true);

		// Bottom black bar (starts off-screen below at FlxG.height, tweens up 150px)
		blackBar = new FlxSpriteExtra(0, FlxG.height).makeGraphic(FlxG.width, 150, FlxColor.BLACK);
		add(blackBar);

		// Animated speech bubble
		speechBubble = new FlxSprite(300, 240);
		speechBubble.frames = Paths.getSparrowAtlas('speech_bubble');
		speechBubble.animation.addByPrefix('idle', 'speech bubble0', 24, true);
		speechBubble.animation.addByPrefix('intro', 'speech bubble intro', 24, false);
		speechBubble.animation.play('idle', true);
		speechBubble.scale.set(0.7, 0.7);
		speechBubble.updateHitbox();
		speechBubble.antialiasing = ClientPrefs.globalAntialiasing;
		speechBubble.visible = false;
		add(speechBubble);

		speechBubble.animation.finishCallback = function(name:String)
		{
			if (name == 'intro')
			{
				speechBubble.animation.play('idle', true);
				canType = true;
				createText();
				boyfriendText.visible = false;
				skarletText.visible = false;
				if (speechBubble.flipX)
					boyfriendText.visible = true;
				else
					skarletText.visible = true;
			}
		};

		// Tilted speaker name tags on top of the speech bubble
		var bfLabel:String = (characters[1] == 'Bf') ? 'Boyfriend' : characters[1];
		boyfriendText = new Alphabet(0, 232, bfLabel, false, false, 0.05, 0.6);
		boyfriendText.angle = 18;
		boyfriendText.color = FlxColor.BLACK;
		boyfriendText.visible = false;
		add(boyfriendText);

		skarletText = new Alphabet(0, 226, characters[0], false, false, 0.05, 0.6);
		skarletText.angle = -18;
		skarletText.color = FlxColor.BLACK;
		skarletText.visible = false;
		add(skarletText);

		// Stair-step letter Y offsets to follow the tilted name-tag banner
		for (i in 0...skarletText.lettersArray.length)
		{
			skarletText.lettersArray[i].y -= i * 4;
		}
		for (i in 0...boyfriendText.lettersArray.length)
		{
			boyfriendText.lettersArray[i].y -= (boyfriendText.lettersArray.length - i) * 4;
		}
		skarletText.x = 568;
		boyfriendText.x = 556;

		// Full-screen black backdrop for narration title cards (starts opaque on top)
		blackBg = new FlxSpriteExtra(0, 0).makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		add(blackBg);

		// Transparent camera dedicated to the tilted typed dialogue Alphabet
		textCam = new FlxCamera();
		textCam.bgColor.alpha = 0;
		FlxG.cameras.add(textCam, false);

		nextLine();
		if (PlayState.instance != null)
			PlayState.instance.moveCamera(true);
	}

	function detectCharacters():Array<String>
	{
		var song:String = (PlayState.SONG != null && PlayState.SONG.song != null) ? Paths.formatToSongPath(PlayState.SONG.song) : '';
		if (song == 'beat-it' || song == 'rushdown' || song == 'freakpunk')
			return ['Mora', 'Skarlet'];

		var dadKey:String = (PlayState.SONG != null && PlayState.SONG.player2 != null) ? normalizeCharKey(PlayState.SONG.player2) : 'Skarlet';
		var bfKey:String = (PlayState.SONG != null && PlayState.SONG.player1 != null) ? normalizeCharKey(PlayState.SONG.player1) : 'Bf';
		return [dadKey, bfKey];
	}

	function normalizeCharKey(name:String):String
	{
		var low:String = name.toLowerCase();
		if (low.contains('mora'))
			return 'Mora';
		if (low.contains('skarlet'))
			return 'Skarlet';
		return 'Bf';
	}

	function getCharScale(charKey:String):Float
	{
		return sizeChar.exists(charKey) ? sizeChar.get(charKey) : 1.0;
	}

	function getCharY(charName:String):Float
	{
		return switch (charName.toLowerCase())
		{
			case '???', 'mora': 104.0;
			case 'bf', 'boyfriend': 215.0;
			case 'skarlet': -38.0;
			default: 0.0;
		};
	}

	function checkEvent(text:String, speaker:String):Void
	{
		var low:String = text.toLowerCase();
		if (low.indexOf('aww') != -1)
		{
			if (PlayState.instance != null && PlayState.instance.camHUD != null)
				PlayState.instance.camHUD.fade(FlxColor.BLACK, 1, true);
		}
		else if (low.indexOf('wait..!') != -1)
		{
			FlxG.sound.play(Paths.sound('teleport', 'preload'), 0.5);
			if (PlayState.instance != null)
			{
				if (PlayState.instance.camOther != null)
				{
					PlayState.instance.camOther.shake(0.02, 0.15);
					if (ClientPrefs.flashing)
						PlayState.instance.camOther.flash(FlxColor.WHITE, 0.5);
				}
				if (PlayState.instance.camHUD != null)
					PlayState.instance.camHUD.fade(FlxColor.BLACK, 0.1);
			}
		}
		else if (low.indexOf('*ring*') != -1)
		{
			FlxG.sound.play(Paths.sound('ring', 'skarlet'), 0.5);
		}
		else if (low.startsWith('...!') && speaker == 'dad')
		{
			FlxG.sound.play(Paths.sound('ring-out', 'skarlet'), 0.5);
		}
	}

	function createText():Void
	{
		killText();

		var size:Float = Math.max(0.55, 0.85 - textStored.length * 0.015);
		dialogue = new Alphabet(0, 355, textStored, false, true, 0.05, size);
		dialogue.x = boyfriend.visible ? 150 : 425;
		dialogue.origin.set(0, 0);

		if (textCam != null)
		{
			dialogue.cameras = [textCam];
			textCam.angle = boyfriend.visible ? 6 : -6;
		}

		if (PlayState.instance != null)
			PlayState.instance.add(dialogue);

		playerAnim(boyfriend.visible ? 'bf' : 'dad');
	}

	function playerAnim(speaker:String):Void
	{
		if (speaker == 'bf')
		{
			if (boyfriend != null && animStored != null && animStored.length > 0)
				boyfriend.animation.play(animStored, true);
		}
		else if (speaker == 'dad')
		{
			if (skarlet != null && animStored != null && animStored.length > 0)
				skarlet.animation.play(animStored, true);
		}
	}

	function killBlackBg():Bool
	{
		if (!isBlack)
			return false;

		curLine--;
		isBlack = false;
		canSkip = false;

		var finish = function()
		{
			if (blackBg != null)
			{
				blackBg.kill();
				blackBg.destroy();
				remove(blackBg, true);
				blackBg = null;
			}
			startDialogueShit();
			nextLine();
		};

		if (curLine > -1)
		{
			FlxTween.tween(blackBg, {alpha: 0}, 1.0, {
				startDelay: 0.5,
				onComplete: function(_) finish()
			});
		}
		else
		{
			finish();
		}

		return true;
	}

	function killNarrationTexts():Void
	{
		for (t in narrationTexts)
		{
			if (t != null)
			{
				FlxTween.cancelTweensOf(t);
				t.kill();
				remove(t, true);
				t.destroy();
			}
		}
		narrationTexts = [];
	}

	function killText():Void
	{
		if (dialogue != null)
		{
			dialogue.killTheTimer();
			dialogue.kill();
			if (PlayState.instance != null)
				PlayState.instance.remove(dialogue, true);
			remove(dialogue, true);
			dialogue.destroy();
			dialogue = null;
		}
	}

	function startDialogueShit():Void
	{
		FlxTween.tween(blackBar, {y: FlxG.height - 150}, 0.45, {ease: FlxEase.quadOut});
		FlxTween.tween(skarlet, {y: skarlet.y - FlxG.height}, 0.7, {
			ease: FlxEase.sineOut,
			onComplete: function(_)
			{
				speechBubble.visible = true;
				speechBubble.animation.play('intro', true);
			}
		});
		if (endBG && bg != null)
			FlxTween.tween(bg, {alpha: 1}, 0.3);
		FlxTween.tween(gridBg, {alpha: 0.4}, 0.3);
		startedBox = true;
		FlxG.sound.play(Paths.sound('dialogueEnter'));
	}

	function nextLine():Void
	{
		do
		{
			curLine++;
			if (curLine >= lines.length)
			{
				endDialogue();
				return;
			}
		}
		while (lines[curLine].length < 1);

		killNarrationTexts();
		killText();

		skarlet.visible = false;
		boyfriend.visible = false;
		speechBubble.flipX = false;
		speechBubble.updateHitbox();
		canSkip = true;

		if (cancellableTimer != null)
		{
			cancellableTimer.active = false;
			cancellableTimer.destroy();
			cancellableTimer = null;
		}

		var raw:String = lines[curLine].trim();
		var lowRaw:String = raw.toLowerCase();

		if (lowRaw.startsWith('dad:'))
		{
			if (killBlackBg())
				return;

			skarlet.visible = true;
			if (PlayState.instance != null)
				PlayState.instance.moveCamera(true);

			var rest:String = raw.substr(4).trim();
			var parts:Array<String> = rest.split(':');
			animStored = (parts.length > 1) ? parts[1] : 'glad';
			textStored = parts[0];

			skarlet.animation.play(animStored, true);
			if (animStored == 'black')
			{
				skarlet.color = FlxColor.BLACK;
				animStored = 'glad';
				skarletText.alpha = 0;
			}
			else if (skarlet.color == FlxColor.BLACK)
			{
				skarlet.color = FlxColor.WHITE;
				skarletText.alpha = 1;
			}

			checkEvent(textStored, 'dad');

			if (lastWasBoyfriend)
			{
				speechBubble.animation.play('intro', true);
				lastWasBoyfriend = false;
				canType = false;
				boyfriendText.visible = false;
				skarletText.visible = false;
			}
			else if (canType)
			{
				lastWasBoyfriend = false;
				createText();
			}
		}
		else if (lowRaw.startsWith('bf:'))
		{
			if (killBlackBg())
				return;

			boyfriend.visible = true;

			var rest:String = raw.substr(3).trim();
			var parts:Array<String> = rest.split(':');
			animStored = (parts.length > 1) ? parts[1] : 'glad';
			textStored = parts[0];

			boyfriend.animation.play(animStored, true);
			if (animStored == 'black')
			{
				boyfriend.color = FlxColor.BLACK;
				animStored = 'neutral';
			}
			else if (boyfriend.color == FlxColor.BLACK)
			{
				boyfriend.color = FlxColor.WHITE;
			}

			checkEvent(textStored, 'bf');
			if (PlayState.instance != null)
				PlayState.instance.moveCamera(false);
			boyfriend.animation.finish();

			if (!lastWasBoyfriend)
			{
				speechBubble.animation.play('intro', true);
				lastWasBoyfriend = false;
				canType = false;
				boyfriendText.visible = false;
				skarletText.visible = false;
			}
			else if (canType)
			{
				lastWasBoyfriend = true;
				createText();
			}

			speechBubble.offset.x += 275;
			speechBubble.flipX = true;
			lastWasBoyfriend = true;
		}
		else
		{
			// Full-screen Alphabet narration card over blackBg
			isBlack = true;
			var subLines:Array<String> = raw.split('\\n');
			for (sub in subLines)
			{
				var t:Alphabet = new Alphabet(0, 0, sub, false, false, 0.05, 0.65);
				t.screenCenter();
				add(t);
				if (subLines.length > 1)
				{
					t.y += (narrationTexts.length - subLines.length * 0.5) * 65 - 39;
				}
				t.alpha = 0;
				FlxTween.tween(t, {alpha: 1}, 0.75);
				FlxTween.tween(t, {alpha: 0}, 0.75, {startDelay: 5.75});
				narrationTexts.push(t);
			}
			cancellableTimer = new FlxTimer().start(6.5, function(_) nextLine());
		}
	}

	public function endDialogue():Void
	{
		if (hasMusic && FlxG.sound.music != null)
		{
			FlxG.sound.music.fadeOut(0.5, 0);
		}

		canSkip = false;
		killText();
		if (textCam != null)
			textCam.angle = 0;

		var extraY:Float = (characters[0] == 'Skarlet' || characters[1] == 'Skarlet') ? 50 : 0;

		FlxTween.tween(blackBar, {y: FlxG.height}, 0.45, {ease: FlxEase.quadOut});
		FlxTween.tween(boyfriend, {y: boyfriend.y + FlxG.height + extraY}, 0.7, {ease: FlxEase.sineOut});
		FlxTween.tween(skarlet, {y: skarlet.y + FlxG.height + extraY}, 0.7, {ease: FlxEase.sineOut});
		FlxTween.tween(gridBg, {alpha: 0}, 0.3);
		if (endBG && bg != null)
			FlxTween.tween(bg, {alpha: 0}, 0.3);

		boyfriendText.visible = false;
		skarletText.visible = false;

		if (speechBubble != null && speechBubble.alive)
		{
			speechBubble.animation.play('intro', true);
			if (speechBubble.animation.curAnim != null)
				speechBubble.animation.curAnim.reverse();
			speechBubble.animation.finishCallback = null;
			speechBubble.animation.callback = function(name:String, frameNumber:Int, frameIndex:Int)
			{
				if (name == 'intro')
				{
					speechBubble.kill();
					remove(speechBubble, true);
				}
			};
		}

		new FlxTimer().start(1.0, function(_)
		{
			if (textCam != null)
			{
				FlxG.cameras.remove(textCam, true);
				textCam = null;
			}
			if (onComplete != null)
				onComplete();
			if (finishThing != null)
				finishThing();
			if (speechBubble != null)
				speechBubble.destroy();
			kill();
		});

		FlxG.sound.play(Paths.sound('dialogueClose'));
	}

	override function update(elapsed:Float):Void
	{
		var lerpVal:Float = CoolUtil.boundTo(elapsed * 3.6, 0, 1);
		if (PlayState.instance != null && PlayState.instance.camFollowPos != null && PlayState.instance.camFollow != null)
		{
			PlayState.instance.camFollowPos.setPosition(
				FlxMath.lerp(PlayState.instance.camFollowPos.x, PlayState.instance.camFollow.x, lerpVal),
				FlxMath.lerp(PlayState.instance.camFollowPos.y, PlayState.instance.camFollow.y, lerpVal)
			);
		}

		if (touchDelay > 0)
			touchDelay -= elapsed;

		if (canSkip && (Controls.instance.ACCEPT || (touchDelay <= 0 && TouchUtil.pointerJustPressed)))
		{
			FlxTween.cancelTweensOf(skarlet);
			FlxTween.cancelTweensOf(boyfriend);
			FlxTween.cancelTweensOf(speechBubble);
			FlxTween.cancelTweensOf(blackBar);

			if (startedBox)
			{
				blackBar.y = FlxG.height - 150;
				skarlet.y = skarletStartY;
				speechBubble.visible = true;
				speechBubble.animation.play('idle');
				canType = true;
				boyfriendText.visible = false;
				skarletText.visible = false;
				if (speechBubble.flipX)
					boyfriendText.visible = true;
				else
					skarletText.visible = true;
			}

			nextLine();
			FlxG.sound.play(Paths.sound('dialogueNext'));
		}

		super.update(elapsed);

		if (dialogue != null && dialogue.origin != null)
		{
			dialogue.origin.set(0, 0);
		}

		if (gridBg != null)
		{
			while (gridBg.x >= 0)
				gridBg.x -= 100;
			while (gridBg.y >= 0)
				gridBg.y -= 100;
		}
	}

	override public function destroy():Void
	{
		killText();
		if (cancellableTimer != null)
		{
			cancellableTimer.cancel();
			cancellableTimer.destroy();
			cancellableTimer = null;
		}
		if (textCam != null)
		{
			FlxG.cameras.remove(textCam, true);
			textCam = null;
		}
		super.destroy();
	}
}
