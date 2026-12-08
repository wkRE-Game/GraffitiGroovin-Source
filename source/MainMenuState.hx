package;

#if desktop
import Discord.DiscordClient;
import editors.MasterEditorMenu;
#end
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionableState;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxSort;
import flixel.util.FlxTimer;
import lime.app.Application;
import mobile.TouchUtil;
import noisehx.Perlin;
import openfl.display.BlendMode;
import openfl.filters.BitmapFilter;

using StringTools;

/**
 * Overhauled Graffiti Groovin' Main Menu featuring animated graffiti buttons
 * (`story`, `freeplay`, `credits`, `options`), side `gallery` & conditional `plushie` widgets,
 * randomized Skarlet / Mora CharacterSprite with Perlin drift, `OoooYouLikeMen` background circles,
 * `halo` (+ seasonal `snow`) camera shader, and `StoryMenuSubState`.
 */
class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '0.5.2h';
	public static var curSelected:Int = 0;
	public static var instance:MainMenuState;

	public static function byZ(Order:Int, Obj1:MenuItem, Obj2:MenuItem):Int
	{
		return FlxSort.byValues(Order, Obj1.z, Obj2.z);
	}

	var selectArtOffset:Int = 0;
	var menuItem:MenuItem;
	var gallery:MenuItem;
	var plushie:MenuItem;

	var camGame:FlxCamera;
	var camOther:FlxCamera;

	var optionShit:Array<String> = ['story', 'freeplay', 'credits', 'options', 'gallery', 'plush'];

	var flash:FlxSprite;
	var camFollow:FlxPoint;
	var camFollowPos:FlxObject;
	var skarlet:CharacterSprite;
	var plushAlert:SkarletPlush;
	var black:FlxSprite;

	var shaderArray:Array<BitmapFilter> = [];
	var plushExists:Bool = false;
	var selectedSomethin:Bool = false;
	var lastActionToPlush:Bool = false;

	var perlin:Perlin = new Perlin();
	var pSpeed:Float = 0.1;
	var pVal:Float = 0;
	var _pointerPos:FlxPoint = new FlxPoint();

	override function create():Void
	{
		Paths.clearStoredMemory();
		instance = this;
		WeekData.loadTheFirstEnabledMod();

		#if desktop
		DiscordClient.changePresence("In the Menus", null);
		#end

		camGame = new FlxCamera();
		camOther = new FlxCamera();
		camOther.bgColor.alpha = 0;

		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camOther, false);
		CustomFadeTransition.nextCamera = camOther;

		transIn = FlxTransitionableState.defaultTransIn;
		transOut = FlxTransitionableState.defaultTransOut;

		persistentUpdate = persistentDraw = true;

		if (FlxG.sound.music == null || !FlxG.sound.music.playing)
		{
			FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
		}

		// Layer 1: Background (`mmbg`, 2100x1250 scaled by 0.72)
		var bg:FlxSprite = new FlxSprite(-80).loadGraphic(Paths.image('mmbg'));
		bg.scrollFactor.set(0.03, 0.03);
		bg.setGraphicSize(Std.int(bg.width * 0.72));
		bg.updateHitbox();
		bg.screenCenter();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		add(bg);

		// Layer 2: Scrolling tiled circle background
		add(new OoooYouLikeMen());

		// Layer 3: Side framing bars (`mainmenu/bars`, 2150x1409 scaled by 0.6)
		var bars:FlxSprite = new FlxSprite().loadGraphic(Paths.image('mainmenu/bars', 'preload'));
		bars.scrollFactor.set(0, 0.012);
		bars.setGraphicSize(Std.int(bars.width * 0.6));
		bars.updateHitbox();
		bars.screenCenter();
		bars.active = false;
		bars.antialiasing = ClientPrefs.globalAntialiasing;
		add(bars);

		// Layer 4: Randomized Skarlet / Mora character showcase with Perlin wobble
		var char:String = FlxG.random.float(0, 100) < 50 ? 'mora' : 'skarlet_small';
		skarlet = new CharacterSprite();
		skarlet.loadGraphic(Paths.image('renders/' + char));
		skarlet.scrollFactor.set(0.07, 0.07);
		skarlet.setGraphicSize(Std.int(skarlet.width * (char == 'mora' ? 0.554 : 0.6)));
		skarlet.updateHitbox();
		skarlet.x = FlxG.width - skarlet.width + 80 - (char == 'mora' ? 130 : 0);
		skarlet.y = FlxG.height - skarlet.height + (char == 'mora' ? 250 : 210);
		skarlet.antialiasing = ClientPrefs.globalAntialiasing;
		skarlet.initialX = skarlet.x;
		skarlet.initialY = skarlet.y;
		add(skarlet);

		camFollow = new FlxPoint(0, 0);
		camFollowPos = new FlxObject(0, 0, 1, 1);

		// Layer 5: Main 4-option animated graffiti board
		menuItem = new MenuItem(70, 39);
		menuItem.scrollFactor.set(0, 0);
		menuItem.scale.set(0.9, 0.9);
		menuItem.updateHitbox();
		menuItem.frames = Paths.getSparrowAtlas('mainmenu/menu_options', 'preload');
		if (menuItem.frames != null && menuItem.frames.frames != null)
		{
			for (frame in menuItem.frames.frames)
			{
				if (frame != null && frame.name != null)
				{
					var animName:String = frame.name.split('0000')[0];
					menuItem.animation.addByPrefix(animName, animName, 24, false);
					menuItem.anims.push(animName);
				}
			}
		}
		menuItem.moves = false;
		add(menuItem);

		// Layer 6: Art Gallery button
		gallery = new MenuItem(772, 528);
		gallery.scrollFactor.set(0, 0);
		gallery.scale.set(0.85, 0.85);
		gallery.updateHitbox();
		gallery.frames = Paths.getSparrowAtlas('mainmenu/gallery', 'preload');
		gallery.animation.addByPrefix('base', 'gallery0', 24, false);
		gallery.animation.addByPrefix('gallery', 'gallery press0', 24, false);
		gallery.animation.addByPrefix('gallery2', 'gallery press20', 24, false);
		add(gallery);

		// Layer 7: Conditional Skarlet plushie promo button
		plushExists = (Main.plush != null && Main.plush.getTimeLeft() > 0);
		if (plushExists)
		{
			plushie = new MenuItem(793, -6);
			plushie.scrollFactor.set(0, 0);
			plushie.scale.set(0.8, 0.8);
			plushie.updateHitbox();
			plushie.frames = Paths.getSparrowAtlas('mainmenu/plushie', 'preload');
			plushie.animation.addByPrefix('base', 'plushie0', 24, false);
			plushie.animation.addByPrefix('plush', 'plushie press0', 24, false);
			plushie.animation.addByPrefix('plush-loop', 'plushie press loop0', 24, true);
			plushie.animation.finishCallback = function(name:String)
			{
				if (name == 'plush')
				{
					plushie.animation.play('plush-loop', true);
				}
			};
			add(plushie);
		}
		else
		{
			optionShit.remove('plush');
		}

		FlxG.camera.follow(camFollowPos, null, 1);

		// Version labels
		var versionShit:FlxText = new FlxText(12, FlxG.height - 44, 0, "Psych Engine v" + psychEngineVersion, 12);
		versionShit.scrollFactor.set();
		versionShit.setFormat("VCR OSD Mono", 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(versionShit);

		var modVer:FlxText = new FlxText(12, FlxG.height - 24, 0, "Graffiti Groovin' v" + Application.current.meta.get('version'), 12);
		modVer.scrollFactor.set();
		modVer.setFormat("VCR OSD Mono", 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(modVer);

		changeItem(0, false);

		// Plushie dim backdrop & alert
		black = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		black.screenCenter();
		black.scrollFactor.set();
		black.alpha = 0;
		add(black);

		if (plushExists)
		{
			plushAlert = new SkarletPlush(0, 0);
			plushAlert.scrollFactor.set();
			plushAlert.onExit = function()
			{
				FlxTween.tween(black, {alpha: 0}, 0.3);
				selectedSomethin = false;
			};
			add(plushAlert);
		}

		if (FlxG.save.data != null && FlxG.save.data.plushie == true && plushExists)
		{
			menuAlert();
			FlxG.save.data.plushie = false;
		}

		// Pink additive selection flash
		flash = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFFFF95D3);
		flash.scrollFactor.set();
		flash.blend = BlendMode.ADD;
		flash.alpha = 0;
		add(flash);

		// Main menu shaders (`halo`, plus seasonal `snow` in December)
		if (ClientPrefs.shaders)
		{
			var shaders:Array<String> = ['halo'];
			if (ClientPrefs.snow && Main.isChristmasTime())
			{
				shaders.push('snow');
			}
			shaderArray = [];
			for (s in shaders)
			{
				var f:BitmapFilter = Moon.filter(s);
				if (f != null)
					shaderArray.push(f);
			}
			FlxG.camera.filters = shaderArray;
		}

		#if !mobile
		FlxG.mouse.visible = true;
		#end

		addMobileNav(camOther, true, false, false);

		super.create();
		Paths.clearUnusedMemory();
	}

	override function closeSubState():Void
	{
		super.closeSubState();
		if (mobileNav != null)
			controls.activeMenuNav = mobileNav;
		#if !mobile
		FlxG.mouse.visible = true;
		#end
	}

	/**
	 * Opens the Skarlet plushie promotional overlay.
	 */
	public function menuAlert():Void
	{
		FlxTween.tween(black, {alpha: 0.7}, 0.3);
		selectedSomethin = true;
		if (plushAlert != null)
		{
			plushAlert.playIntro();
		}
	}

	function updateShake(spr:CharacterSprite):Void
	{
		if (spr == null || spr.alpha == 0)
			return;

		var xNoise:Float = perlin.noise2d(pVal, spr.perlinOffset);
		var yNoise:Float = perlin.noise2d(pVal, spr.perlinOffset + 100);
		spr.x = spr.initialX + xNoise * 20.0;
		spr.y = spr.initialY + yNoise * 20.0;
	}

	override function beatHit():Void
	{
		if (plushAlert != null)
		{
			plushAlert.beatHit(curBeat);
		}
		super.beatHit();
	}

	override function update(elapsed:Float):Void
	{
		if (flash != null)
		{
			flash.alpha = FlxMath.lerp(flash.alpha, 0, CoolUtil.boundTo(elapsed * 5, 0, 1));
		}

		FlxG.camera.zoom = FlxMath.lerp(FlxG.camera.zoom, 1, CoolUtil.boundTo(elapsed * 8, 0, 1));

		if (FlxG.sound.music != null)
		{
			Conductor.songPosition = FlxG.sound.music.time;
			if (FlxG.sound.music.volume < 0.8)
			{
				FlxG.sound.music.volume += 0.5 * elapsed;
			}
		}

		var lerpVal:Float = CoolUtil.boundTo(elapsed * 7.5, 0, 1);
		camFollowPos.setPosition(
			FlxMath.lerp(camFollowPos.x, camFollow.x, lerpVal),
			FlxMath.lerp(camFollowPos.y, camFollow.y, lerpVal)
		);

		if (!selectedSomethin)
		{
			var allowLR:Bool = true;
			var curChoice:String = optionShit[curSelected];

			if (curChoice == 'credits')
			{
				if (controls.UI_RIGHT_P)
				{
					changeItem(1);
				}
				allowLR = false;
			}
			else if (curChoice == 'options')
			{
				if (controls.UI_LEFT_P)
				{
					changeItem(-1);
				}
			}
			else if (curChoice == 'plush')
			{
				allowLR = false;
				if (controls.UI_LEFT_P)
				{
					changeItem(1);
				}
			}

			if (controls.UI_UP_P)
			{
				changeItem(-1);
				selectArtOffset = 0;
			}

			if (controls.UI_DOWN_P)
			{
				changeItem(1);
				selectArtOffset = 3;
			}

			if (allowLR)
			{
				if (controls.UI_RIGHT_P && curSelected != 4)
				{
					selectArtOffset = curSelected;
					changeItem(4 - curSelected);
				}

				if (controls.UI_LEFT_P && curSelected == 4)
				{
					changeItem(selectArtOffset - 4);
					selectArtOffset = 0;
				}
			}

			var pointerConfirm:Bool = false;
			if (TouchUtil.pointerJustPressed && (mobileNav == null || !mobileNav.overlapsAnyControl()))
			{
				var screenPos:FlxPoint = TouchUtil.getPointerScreenPos(camGame, _pointerPos);
				if (screenPos != null)
				{
					var hitChoice:String = null;
					if (menuItem != null)
					{
						var localPt:FlxPoint = TouchUtil.toLocalFramePoint(menuItem, screenPos, camGame);
						if (localPt != null)
						{
							var lx:Float = localPt.x;
							var ly:Float = localPt.y;
							localPt.put();
							if (lx >= 0 && lx <= 628 && ly >= 0 && ly <= 649)
							{
								var split1:Float = 180 + (lx / 610.0) * 65;
								var split2:Float = 445 - (lx / 610.0) * 40;
								if (ly < split1)
									hitChoice = 'story';
								else if (ly < split2)
									hitChoice = 'freeplay';
								else if (lx < 410)
									hitChoice = 'credits';
								else
									hitChoice = 'options';
							}
						}
					}

					if (hitChoice == null && gallery != null && TouchUtil.overlapsVisualSprite(gallery, camGame, true))
					{
						hitChoice = 'gallery';
					}
					if (hitChoice == null && plushExists && plushie != null && TouchUtil.overlapsVisualSprite(plushie, camGame, true))
					{
						hitChoice = 'plush';
					}

					if (hitChoice != null)
					{
						var targetIdx:Int = optionShit.indexOf(hitChoice);
						if (targetIdx != -1)
						{
							if (targetIdx != curSelected)
							{
								changeItem(targetIdx - curSelected);
								selectArtOffset = (targetIdx < 4) ? targetIdx : 0;
							}
							else
							{
								pointerConfirm = true;
							}
						}
					}
				}
			}

			if (controls.BACK)
			{
				selectedSomethin = true;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new TitleState());
			}
			else if (controls.ACCEPT || pointerConfirm)
			{
				selectedSomethin = true;
				FlxG.sound.play(Paths.sound('confirmMenu'));

				var daChoice:String = optionShit[curSelected];
				FlxG.camera.zoom += 0.15;
				if (ClientPrefs.flashing && flash != null)
				{
					flash.alpha = 0.2;
				}

				new FlxTimer().start(1.0, function(tmr:FlxTimer)
				{
					switch (daChoice)
					{
						case 'story':
							openSubState(new StoryMenuSubState());
							selectedSomethin = false;
							persistentUpdate = false;
						case 'freeplay':
							MusicBeatState.switchState(new FreeplayState());
						case 'gallery':
							MusicBeatState.switchState(new ArtGalleryState());
						case 'credits':
							MusicBeatState.switchState(new CreditsState());
						case 'options':
							LoadingState.loadAndSwitchState(new options.OptionsState());
						case 'plush':
							menuAlert();
					}
				});
			}
			#if desktop
			else if (FlxG.keys.anyJustPressed(ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'))))
			{
				selectedSomethin = true;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		super.update(elapsed);

		pVal += elapsed * pSpeed;
		updateShake(skarlet);
	}

	function changeItem(huh:Int = 0, playSound:Bool = true):Void
	{
		if (playSound)
		{
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		curSelected += huh;

		if (curSelected >= optionShit.length)
			curSelected = 0;
		if (curSelected < 0)
			curSelected = optionShit.length - 1;

		var choice:String = optionShit[curSelected];

		if (choice == 'gallery')
		{
			menuItem.animation.play('base');
			if (plushie != null)
				plushie.animation.play('base');
			gallery.animation.play(choice);
		}
		else if (choice == 'plush')
		{
			gallery.animation.play('base');
			menuItem.animation.play('base');
			if (plushie != null)
				plushie.animation.play(choice);
		}
		else
		{
			if (plushie != null)
				plushie.animation.play('base');
			gallery.animation.play('base');
			menuItem.animation.play(choice);
		}

		switch (choice)
		{
			case 'story':
				camFollow.set(420, 203);
			case 'freeplay':
				camFollow.set(381, 353);
			case 'credits':
				camFollow.set(404, 532);
			case 'options':
				camFollow.set(430, 540);
			case 'gallery':
				camFollow.set(500, 540);
			case 'plush':
				camFollow.set(480, 203);
		}
	}
}
