package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxRect;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import lime.app.Application;
import mobile.TouchUtil;
import noisehx.Perlin;
import openfl.Assets;
import openfl.display.BlendMode;
import openfl.filters.BitmapFilter;

using StringTools;

/**
 * Overhauled Graffiti Groovin' Title Screen with multi-camera pipeline
 * (`camBG`, `camHUD`, `camText`), beat-synced `renderIntro` showcase (beats 1..32 @ 134 BPM),
 * `IntroText` sequence, parallax skyline + `bgvid20` additive loop, split cinematic bars,
 * and Perlin camera wobble.
 */
class TitleState extends MusicBeatState
{
	public static var muteKeys:Array<FlxKey> = [FlxKey.ZERO];
	public static var volumeDownKeys:Array<FlxKey> = [FlxKey.NUMPADMINUS, FlxKey.MINUS];
	public static var volumeUpKeys:Array<FlxKey> = [FlxKey.NUMPADPLUS, FlxKey.PLUS];

	public static var initialized:Bool = false;
	public static var closedState:Bool = false;

	var ngSpr:FlxSprite;
	var curWacky:Array<String> = [];
	var credGroup:FlxGroup;

	var camBG:FlxCamera;
	var camHUD:FlxCamera;
	var camText:FlxCamera;

	var text_a:IntroText;
	var text_b:IntroText;
	var text_grp:FlxTypedGroup<IntroText>;

	var videoSprite:FlxSprite;
	var renders:FlxSprite;
	var render_anims:Array<String> = [];
	var canSkip:Bool = false;

	// [x, y, scale, side] (side 1 enters from right +400 / exits left -200 - width; side 0 enters from left -300 / exits right width + 200)
	var charOffsets:Map<String, Array<Float>> = [
		'skarlet'  => [90, -4, 1.2, 0],
		'mora'     => [200, -116, 1.1, 1],
		'nikku'    => [424, 149, 1.4, 1],
		'nene'     => [199, 167, 2.1, 0],
		'whitty'   => [787, 45, 1.5, 1],
		'hex'      => [174, 101, 1.5, 0],
		'henchmen' => [460, 80, 1.4, 1]
	];

	var myShaders:Array<String> = ['distortion', 'handheld', 'blur', 'sirens', 'bloom'];
	var shaderArray:Array<BitmapFilter> = [];

	var logoBl:FlxSprite;
	var titleText:FlxSprite;
	var borderTop:FlxSprite;
	var borderBottom:FlxSprite;

	var perlin:Perlin = new Perlin();
	var pSpeed:Float = 0.5;
	var pVal:Float = 0;
	var pRange:Float = 0;
	var pRangeAngle:Float = 0;

	var transitioning:Bool = false;
	var curAnim:Int = 0;
	var sickBeats:Int = 0;
	var skippedIntro:Bool = false;
	var increaseVolume:Bool = false;

	override public function create():Void
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		Main.loadSaveData();
		PlayerSettings.init();
		ClientPrefs.loadPrefs();
		if (Controls.instance == null)
		{
			Controls.instance = new Controls();
		}

		FlxG.game.focusLostFramerate = 60;
		FlxG.sound.muteKeys = muteKeys;
		FlxG.sound.volumeDownKeys = volumeDownKeys;
		FlxG.sound.volumeUpKeys = volumeUpKeys;
		FlxG.keys.preventDefaultKeys = [TAB];

		#if desktop
		if (!DiscordClient.isInitialized)
		{
			DiscordClient.initialize();
			Application.current.onExit.add(function(exitCode)
			{
				DiscordClient.shutdown();
			});
		}
		#end

		// Multi-camera pipeline created cleanly BEFORE super.create() (Flixel 5 compatibility)
		camBG = new FlxCamera();
		camHUD = new FlxCamera();
		camHUD.bgColor.alpha = 0;
		camText = new FlxCamera();
		camText.bgColor.alpha = 0;

		FlxG.cameras.reset(camBG);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camText, false);
		CustomFadeTransition.nextCamera = camHUD;

		curWacky = FlxG.random.getObject(getIntroTextShit());

		super.create();

		Highscore.load();

		if (FlxG.save.data != null)
		{
			if (FlxG.save.data.weekCompleted != null)
			{
				StoryMenuState.weekCompleted = FlxG.save.data.weekCompleted;
			}
			if (!initialized && FlxG.save.data.fullscreen != null)
			{
				FlxG.fullscreen = FlxG.save.data.fullscreen;
			}
		}

		#if !mobile
		FlxG.mouse.visible = false;
		#end
		camBG.visible = false;

		new FlxTimer().start(0.3, function(tmr:FlxTimer)
		{
			startIntro();
		});

		CustomFadeTransition.nextCamera = camHUD;
	}

	function addShader(name:String, ?customFilters:Array<BitmapFilter>):Void
	{
		if (!ClientPrefs.shaders)
			return;

		if (customFilters != null)
		{
			if (customFilters.length > 0 && customFilters[0] != null)
			{
				shaderArray.push(customFilters[0]);
			}
		}
		else if ((ClientPrefs.bloom && name == 'bloom') || name != 'bloom')
		{
			var filter:BitmapFilter = Moon.filter(name);
			if (filter != null)
			{
				shaderArray.push(filter);
			}
		}

		if (camHUD != null)
		{
			camHUD.filters = shaderArray;
		}
	}

	function startIntro():Void
	{
		if (!initialized)
		{
			new FlxTimer().start(1.0, function(tmr:FlxTimer)
			{
				for (i in myShaders)
				{
					if (i == 'sirens' && !ClientPrefs.flashing)
					{
						trace('nope');
					}
					else
					{
						addShader(i);
					}
				}

				if (camText != null)
				{
					camText.fade(FlxColor.BLACK, 1.0, true);
				}

				if (FlxG.sound.music == null)
				{
					FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
					FlxG.sound.music.fadeIn(4, 0, 0.7);
				}
			});
		}

		Conductor.changeBPM(134);
		persistentUpdate = true;

		// Parallax skyline layers (rendered on camBG, the default camera)
		var sky:FlxSprite = new FlxSprite().loadGraphic(Paths.image('titlemenu/skyy'));
		sky.setGraphicSize(Std.int(sky.width + 100));
		sky.updateHitbox();
		sky.screenCenter();
		sky.antialiasing = ClientPrefs.globalAntialiasing;
		sky.scrollFactor.set(0.1, 0.1);
		sky.y -= 100;
		add(sky);

		var buildings_far:FlxSprite = new FlxSprite().loadGraphic(Paths.image('titlemenu/buildings_far'));
		buildings_far.setGraphicSize(Std.int(buildings_far.width + 100));
		buildings_far.updateHitbox();
		buildings_far.screenCenter();
		buildings_far.antialiasing = ClientPrefs.globalAntialiasing;
		buildings_far.scrollFactor.set(0.3, 0.3);
		add(buildings_far);

		var buildings:FlxSprite = new FlxSprite().loadGraphic(Paths.image('titlemenu/buildings'));
		buildings.setGraphicSize(Std.int(buildings.width + 100));
		buildings.updateHitbox();
		buildings.screenCenter();
		buildings.antialiasing = ClientPrefs.globalAntialiasing;
		buildings.scrollFactor.set(0.8, 0.8);
		buildings.y += 100;
		add(buildings);

		var sunoverlay:FlxSprite = new FlxSprite().loadGraphic(Paths.image('titlemenu/sunoverlay'));
		sunoverlay.setGraphicSize(Std.int(sunoverlay.width + 100));
		sunoverlay.updateHitbox();
		sunoverlay.screenCenter();
		sunoverlay.antialiasing = ClientPrefs.globalAntialiasing;
		sunoverlay.scrollFactor.set(0.1, 0.1);
		sunoverlay.scale.set(0.8, 0.8);
		sunoverlay.blend = BlendMode.ADD;
		sunoverlay.y -= 145;
		add(sunoverlay);

		// Split slanted framing bars (top half slides in from left, bottom half from right)
		borderTop = new FlxSprite();
		borderBottom = new FlxSprite();
		var bars:Array<FlxSprite> = [borderTop, borderBottom];
		for (i in 0...bars.length)
		{
			var bar:FlxSprite = bars[i];
			bar.loadGraphic(Paths.image('titlemenu/bars'));
			bar.setGraphicSize(FlxG.width, FlxG.height);
			bar.updateHitbox();
			bar.screenCenter();
			bar.antialiasing = ClientPrefs.globalAntialiasing;
			bar.scrollFactor.set(0, 0);
			bar.cameras = [camHUD];
			bar.clipRect = new FlxRect(0, i * (bar.frameHeight * 0.5), bar.frameWidth, bar.frameHeight * 0.5);
			add(bar);
		}
		borderTop.x -= FlxG.width;
		borderBottom.x += FlxG.width;

		// Animated Graffiti Groovin' logo (starts scaled to 0, pops in on skipIntro)
		logoBl = new FlxSprite();
		logoBl.frames = Paths.getSparrowAtlas('logo');
		logoBl.antialiasing = ClientPrefs.globalAntialiasing;
		logoBl.animation.addByPrefix('bump', 'gg 1 logo animated', 24, false);
		logoBl.animation.play('bump');
		logoBl.updateHitbox();
		logoBl.scale.set(0, 0);
		logoBl.scrollFactor.set(0, 0);
		logoBl.screenCenter();
		logoBl.y -= 40;
		logoBl.cameras = [camHUD];
		add(logoBl);

		// Press Enter to Begin
		titleText = new FlxSprite(290, 576);
		titleText.frames = Paths.getSparrowAtlas('titleEnter');
		titleText.animation.addByPrefix('idle', 'Press Enter to Begin', 24);
		titleText.animation.addByPrefix('press', 'ENTER PRESSED', 24);
		titleText.antialiasing = ClientPrefs.globalAntialiasing;
		titleText.animation.play('idle');
		titleText.scale.set(0.7, 0.7);
		titleText.updateHitbox();
		titleText.alpha = 0.0001;
		titleText.y -= 40;
		titleText.scrollFactor.set(0, 0);
		titleText.screenCenter(X);
		titleText.cameras = [camHUD];
		add(titleText);

		// Intro cover group
		credGroup = new FlxGroup();
		add(credGroup);

		var blackScreen:FlxSpriteExtra = new FlxSpriteExtra().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		credGroup.add(blackScreen);

		// Character intro render showcase (frames in renderIntro.xml have no trailing 0000)
		renders = new FlxSprite();
		renders.frames = Paths.getSparrowAtlas('titlemenu/renderIntro', 'preload');
		render_anims = [];
		if (renders.frames != null && renders.frames.frames != null)
		{
			for (frame in renders.frames.frames)
			{
				if (frame != null && frame.name != null)
				{
					var animName:String = frame.name.split('0000')[0];
					renders.animation.addByPrefix(animName, animName, 24, false);
					render_anims.push(animName);
				}
			}
		}
		renders.antialiasing = ClientPrefs.globalAntialiasing;
		renders.visible = false;
		renders.cameras = [camHUD];
		add(renders);

		// IntroText lines on camText
		text_grp = new FlxTypedGroup<IntroText>();
		text_grp.cameras = [camText];
		add(text_grp);

		text_a = new IntroText(0, 319, '', 32);
		text_a.screenCenter(X);
		text_a.cameras = [camText];
		text_grp.add(text_a);

		text_b = new IntroText(0, text_a.y + 50, '', 40);
		text_b.screenCenter(X);
		text_b.cameras = [camText];
		text_grp.add(text_b);

		// Additive Sparrow background loop on camText (`titlemenu/bgvid20` @ 20 FPS)
		videoSprite = new FlxSprite();
		videoSprite.frames = Paths.getSparrowAtlas('titlemenu/bgvid20', 'preload');
		videoSprite.animation.addByPrefix('loop', 'bgvid', 20, true);
		videoSprite.animation.play('loop');
		videoSprite.setGraphicSize(Std.int(videoSprite.width * 2));
		videoSprite.screenCenter();
		videoSprite.antialiasing = ClientPrefs.globalAntialiasing;
		videoSprite.cameras = [camText];
		videoSprite.alpha = 0.00001;
		videoSprite.blend = BlendMode.ADD;
		add(videoSprite);

		// Intro letterbox bars on camText (80px top and bottom)
		var topLetterbox:FlxSprite = new FlxSprite(0, 0).makeGraphic(FlxG.width, 80, FlxColor.BLACK);
		topLetterbox.cameras = [camText];
		add(topLetterbox);

		var bottomLetterbox:FlxSprite = new FlxSprite(0, FlxG.height - 80).makeGraphic(FlxG.width, 80, FlxColor.BLACK);
		bottomLetterbox.cameras = [camText];
		add(bottomLetterbox);

		// Newgrounds logo
		ngSpr = new FlxSprite(0, FlxG.height * 0.52).loadGraphic(Paths.image('newgrounds_logo'));
		add(ngSpr);
		ngSpr.visible = false;
		ngSpr.setGraphicSize(Std.int(ngSpr.width * 0.8));
		ngSpr.updateHitbox();
		ngSpr.screenCenter(X);
		ngSpr.antialiasing = ClientPrefs.globalAntialiasing;
		ngSpr.cameras = [camHUD];

		if (initialized)
		{
			skipIntro();
		}
		else
		{
			initialized = true;
		}

		Paths.clearUnusedMemory();
	}

	function getIntroTextShit():Array<Array<String>>
	{
		var fullText:String = Assets.getText(Paths.txt('introText'));
		var firstArray:Array<String> = fullText.split('\n');
		var swagGoodArray:Array<Array<String>> = [];

		for (i in firstArray)
		{
			swagGoodArray.push(i.split('--'));
		}
		return swagGoodArray;
	}

	function updateShake():Void
	{
		if (perlin == null || FlxG.camera == null)
			return;

		FlxG.camera.scroll.x = perlin.noise2d(pVal, 0) * pRange;
		FlxG.camera.scroll.y = perlin.noise2d(pVal, 100) * pRange;
		FlxG.camera.angle = perlin.noise2d(pVal, 200) * pRangeAngle;
	}

	override function update(elapsed:Float):Void
	{
		if (FlxG.sound.music != null)
		{
			Conductor.songPosition = FlxG.sound.music.time;
		}

		var pressedEnter:Bool = FlxG.keys.justPressed.ENTER || controls.ACCEPT;

		if (TouchUtil.pointerJustPressed)
			pressedEnter = true;

		pVal += elapsed * pSpeed;
		updateShake();

		var gamepad:FlxGamepad = FlxG.gamepads.lastActive;
		if (gamepad != null)
		{
			if (gamepad.justPressed.START)
				pressedEnter = true;
		}

		if (initialized && !transitioning && skippedIntro)
		{
			if (pressedEnter)
			{
				if (titleText != null)
					titleText.animation.play('press');

				if (ClientPrefs.flashing && camHUD != null)
					camHUD.flash(FlxColor.WHITE, 1);

				FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
				transitioning = true;

				new FlxTimer().start(1.0, function(tmr:FlxTimer)
				{
					closedState = true;
					MusicBeatState.switchState(new MainMenuState());
				});
			}
		}

		if (initialized && pressedEnter && !skippedIntro && canSkip)
		{
			skipIntro();
		}

		super.update(elapsed);
	}

	function textIntro(text:String = '', line:Int = 0, ?clear:Bool = false):Void
	{
		if (text_grp == null || text_a == null || text_b == null)
			return;

		if (clear)
		{
			for (i in 0...text_grp.length)
			{
				FlxTween.tween(renders, {alpha: 1}, 0.5);
				var item:IntroText = text_grp.members[i];
				if (item != null)
				{
					FlxTween.tween(item, {y: item.saveY + FlxG.height}, 0.5 + (i * 0.2), {ease: FlxEase.expoIn});
				}
			}
		}
		else
		{
			var item:IntroText = (line == 0) ? text_a : text_b;
			FlxTween.tween(renders, {alpha: 0.05}, 1.0);
			item.scale.set(1, 1);
			item.text = text != null ? text : '';
			item.screenCenter(X);
			item.y = item.saveY + FlxG.height;
			FlxTween.tween(item, {y: item.saveY}, 0.5, {ease: FlxEase.expoOut});
			FlxTween.tween(item.scale, {x: item.scale.x + 0.5, y: item.scale.y + 0.5}, 1.0, {ease: FlxEase.expoOut});
		}
	}

	function characterIntro(char:String):Void
	{
		if (renders == null)
			return;

		FlxTween.cancelTweensOf(renders);
		renders.animation.play(char, true);

		var off:Array<Float> = charOffsets.get(char);
		if (off != null && off.length >= 4)
		{
			renders.setPosition(off[0] + (off[3] == 1 ? 400 : -300), off[1]);
			renders.scale.set(off[2], off[2]);

			FlxTween.tween(renders, {x: off[0]}, 0.8, {
				ease: FlxEase.expoOut,
				onComplete: function(twn:FlxTween)
				{
					FlxTween.tween(renders, {x: off[3] == 1 ? (-200 - FlxG.width) : (FlxG.width + 200)}, 1.0, {
						ease: FlxEase.expoInOut
					});
				}
			});
		}
	}

	override function beatHit():Void
	{
		super.beatHit();

		if (logoBl != null)
		{
			logoBl.animation.play('bump', true);
		}

		if (borderTop != null && borderBottom != null && curBeat % 2 == 0)
		{
			borderTop.y -= 10;
			borderBottom.y += 10;
			FlxTween.tween(borderTop, {y: 0}, 0.2, {ease: FlxEase.cubeIn});
			FlxTween.tween(borderBottom, {y: 0}, 0.2, {ease: FlxEase.cubeIn});
		}

		if (!closedState)
		{
			sickBeats++;
			switch (sickBeats)
			{
				case 1:
					canSkip = true;
					if (videoSprite != null)
						videoSprite.alpha = 0.4;
					if (renders != null)
						renders.visible = true;
					characterIntro('henchmen');
				case 4:
					characterIntro('skarlet');
				case 8:
					if (ngSpr != null)
					{
						ngSpr.visible = true;
						ngSpr.y += 300;
						ngSpr.alpha = 0;
						ngSpr.scale.set(0.4, 0.4);
						ngSpr.screenCenter(X);
						FlxTween.tween(ngSpr, {y: ngSpr.y - 450, alpha: 1}, 1.5, {ease: FlxEase.expoOut});
						FlxTween.tween(ngSpr.scale, {x: 0.8, y: 0.8}, 1.5, {ease: FlxEase.expoOut});
					}
				case 12:
					textIntro(curWacky.length > 0 ? curWacky[0] : '', 0);
					if (ngSpr != null)
					{
						FlxTween.tween(ngSpr, {y: ngSpr.y + 450, alpha: 1}, 1.0, {ease: FlxEase.expoInOut});
					}
				case 14:
					textIntro(curWacky.length > 1 ? curWacky[1] : '', 1);
				case 16:
					characterIntro('nikku');
					textIntro('', 0, true);
				case 20:
					characterIntro('mora');
				case 24:
					characterIntro('hex');
				case 28:
					characterIntro('whitty');
				case 30:
					textIntro('GRAFFITI', 0);
				case 31:
					textIntro("GROOVIN'", 1);
				case 32:
					skipIntro();
			}
		}
	}

	function skipIntro():Void
	{
		if (!skippedIntro)
		{
			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.time = 14339;
			}

			if (camHUD != null)
			{
				camHUD.filters = [];
			}

			if (camText != null)
			{
				FlxG.cameras.remove(camText, true);
				camText = null;
			}

			if (renders != null)
			{
				FlxTween.cancelTweensOf(renders);
				remove(renders);
			}

			if (text_grp != null)
			{
				FlxTween.cancelTweensOf(text_grp);
				remove(text_grp);
			}

			if (videoSprite != null)
			{
				videoSprite.destroy();
				remove(videoSprite);
			}

			if (credGroup != null)
				remove(credGroup);
			if (ngSpr != null)
				remove(ngSpr);

			if (camBG != null)
			{
				camBG.visible = true;
				camBG.zoom = 1.5;
			}

			if (ClientPrefs.flashing && camHUD != null)
			{
				camHUD.flash(FlxColor.WHITE, 1.0);
			}

			new FlxTimer().start(0.1, function(tmr:FlxTimer)
			{
				FlxTween.tween(camBG, {zoom: 1}, 0.2);
				FlxTween.tween(logoBl.scale, {x: 0.4, y: 0.4}, 0.2, {
					ease: FlxEase.backInOut,
					onUpdate: function(twn:FlxTween)
					{
						logoBl.updateHitbox();
						logoBl.screenCenter();
					},
					onComplete: function(twn:FlxTween)
					{
						titleText.alpha = 1.0;
					}
				});

				new FlxTimer().start(0.3, function(tmr2:FlxTimer)
				{
					FlxTween.tween(borderTop, {x: 0}, 0.2, {ease: FlxEase.cubeIn});
					FlxTween.tween(borderBottom, {x: 0}, 0.2, {ease: FlxEase.cubeIn});
					FlxTween.tween(this, {pRange: 25}, 0.5);
					FlxTween.tween(this, {pRangeAngle: 1.5}, 1.5);
				});
			});

			skippedIntro = true;
		}
	}
}
