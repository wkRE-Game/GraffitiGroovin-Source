package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import mobile.SwipeUtil;
import mobile.TouchUtil;
#if MODS_ALLOWED
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

/**
 * Graffiti Groovin' Credits screen (exact 1:1 match to GraffitiGroovin.exe).
 *
 * Uses darkened `mmbg` (`0xFF888888`, width * 0.72), color-tweening `OoooYouLikeMen`
 * overlay (`0.6s`), `mmbars` framing (width * 0.68), and the exact 41-row team roster.
 */
class CreditsState extends MusicBeatState
{
	var curSelected:Int = -1;

	private var grpOptions:FlxTypedGroup<Alphabet>;
	private var iconArray:Array<AttachedSprite> = [];
	private var creditsStuff:Array<Array<String>> = [];

	var bg:FlxSprite;
	var descText:FlxText;
	var intendedColor:Int;
	var colorTween:FlxTween;
	var descBox:AttachedSprite;

	var offsetThing:Float = -75;
	var ooooo:OoooYouLikeMen;

	override function create():Void
	{
		Paths.clearStoredMemory();
		#if desktop
		DiscordClient.changePresence("In the Menus", null);
		#end

		persistentUpdate = true;

		// Layer 1: Darkened mmbg (0xFF888888, scaled to width * 0.72)
		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('mmbg'));
		bg.setGraphicSize(Std.int(bg.width * 0.72));
		bg.updateHitbox();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		bg.color = 0xFF888888;
		bg.active = false;
		add(bg);
		bg.screenCenter();

		// Layer 2: Scrolling polka-dot background (receives the per-person color tween)
		ooooo = new OoooYouLikeMen();
		add(ooooo);

		// Layer 3: Main menu bars overlay (scaled to width * 0.68)
		var bars:FlxSprite = new FlxSprite().loadGraphic(Paths.image('mmbars'));
		bars.setGraphicSize(Std.int(bars.width * 0.68));
		bars.updateHitbox();
		bars.screenCenter();
		bars.active = false;
		bars.antialiasing = ClientPrefs.globalAntialiasing;
		add(bars);

		grpOptions = new FlxTypedGroup<Alphabet>();
		add(grpOptions);

		#if MODS_ALLOWED
		var path:String = 'modsList.txt';
		if (FileSystem.exists(path))
		{
			var leMods:Array<String> = CoolUtil.coolTextFile(path);
			for (i in 0...leMods.length)
			{
				if (leMods.length > 1 && leMods[0].length > 0)
				{
					var modSplit:Array<String> = leMods[i].split('|');
					if (!Paths.ignoreModFolders.contains(modSplit[0].toLowerCase()) && !modsAdded.contains(modSplit[0]))
					{
						if (modSplit[1] == '1')
							pushModCreditsToList(modSplit[0]);
						else
							modsAdded.push(modSplit[0]);
					}
				}
			}
		}

		var arrayOfFolders:Array<String> = Paths.getModDirectories();
		arrayOfFolders.push('');
		for (folder in arrayOfFolders)
		{
			pushModCreditsToList(folder);
		}
		#end

		var pisspoop:Array<Array<String>> = [ // Name - Icon name - Description - Link - BG Color
			["GRAFFITI GROOVIN' TEAM"],
			['Rechi',				'rechi2',			'Main Animator, Artist and Director',						'https://twitter.com/RechiTv',			'1CECAD'],
			['Kalpy',				'Kalpy',			'Main Composer',											'https://twitter.com/Kalpy19',			'FF0038'],
			['YingYang48',			'ying',				'Composer of Fuss',											'https://twitter.com/YingWasHere',		'55B0E8'],
			['Karan',				'Karan',			'Composer of Sinister',										'https://twitter.com/karanxd_',			'EDCC31'],
			['Ne_Eo',				'neo2',				'Programmer',												'https://twitter.com/Ne_Eo_Twitch',		'A01417'],
			['Shadow Mario',		'shadowmario',		'Programmer',												'https://ko-fi.com/shadowmario',		'444444'],
			['SugarMoon',			'sugar',			'Musician, Programmer',										'https://twitter.com/sugarcoatedOwO',	'EC1CD3'],
			['Serebeat',			'serebeat',			'Animator (Inbetweens)',									'https://twitter.com/SereBeat_',		'5CE35F'],
			['DJ',					'DJ',				'Animator (Extra Animations)',								'https://twitter.com/AlchoholicDj',		'2551C7'],
			['Salterino',			'salty2',			'Animator (Extra Animations)',								'https://twitter.com/Salterin0',		'DCD7FF'],
			['Dozen',				'dozen',			'Artist, Sprite Animator',									'https://twitter.com/RealDazzen',		'EC1C60'],
			['Farsyy',				'farsy',			'Main Charter',												'https://twitter.com/Farsyyyyy',		'554EAF'],
			['Novasaur',			'nova',				"Skarlet's Voice Actress",									'https://twitter.com/NNovasaur',		'AED3FF'],
			['flyplague',			'belle',			"Mora's Voice Actress",										'https://twitter.com/flyplague',		'FF7585'],
			[''],
			['CONTRIBUTORS'],
			['Julia',				'julia',			'Extra Charting',											'https://twitter.com/juliaaFNF',		'74DAF0'],
			['Grizzle',				'grizzle',			'Former Programmer',										'https://twitter.com/grizzledev',		'3C75F9'],
			['CheemsAndFriends',	'cheems',			'Creator of FlxAnimate\nShader assistant',					'https://twitter.com/CheemsnFriendos',	'A1A1A1'],
			[''],
			['Psych Engine Team'],
			['Shadow Mario',		'shadowmario',		'Main Programmer of Psych Engine',							'https://twitter.com/Shadow_Mario_',	'444444'],
			['Riveren',				'riveroaken',		'Main Artist/Animator of Psych Engine',						'https://twitter.com/RiverOaken',		'C30085'],
			[''],
			['Former Engine Members'],
			['bb-panzu',			'bb-panzu',			'Ex-Programmer of Psych Engine',							'https://twitter.com/bbsub3',			'389A58'],
			['shubs',				'missing_icon',		"Ex-Programmer of Psych Engine\nI don't support them",		'https://twitter.com/yoshubs',			'A1A1A1'],
			[''],
			['Engine Contributors'],
			['iFlicky',				'iflicky',			'Composer of Psync and Tea Time\nMade the Dialogue Sounds',	'https://twitter.com/flicky_i',			'AA32FE'],
			['SqirraRNG',			'gedehari',			"Chart Editor's Sound Waveform base",						'https://twitter.com/gedehari',			'FF9300'],
			['PolybiusProxy',		'polybiusproxy',	'.MP4 Video Loader Extension',								'https://twitter.com/polybiusproxy',	'FFEAA6'],
			['Keoiki',				'keoiki',			'Note Splash Animations',									'https://twitter.com/Keoiki_',			'FFFFFF'],
			['Smokey',				'smokey',			'Spritemap Texture Support',								'https://twitter.com/Smokey_5_',		'4D5DBD'],
			[''],
			["Funkin' Crew"],
			['ninjamuffin99',		'ninjamuffin99',	"Programmer of Friday Night Funkin'",						'https://twitter.com/ninja_muffin99',	'F73838'],
			['PhantomArcade',		'phantomarcade',	"Animator of Friday Night Funkin'",							'https://twitter.com/PhantomArcade3K',	'FFBB1B'],
			['evilsk8r',			'evilsk8r',			"Artist of Friday Night Funkin'",							'https://twitter.com/evilsk8r',			'53E52C'],
			['kawaisprite',			'kawaisprite',		"Composer of Friday Night Funkin'",							'https://twitter.com/kawaisprite',		'6475F3']
		];

		for (i in pisspoop)
		{
			creditsStuff.push(i);
		}

		for (i in 0...creditsStuff.length)
		{
			var isSelectable:Bool = !unselectableCheck(i);
			var optionText:Alphabet = new Alphabet(0, 70 * i, creditsStuff[i][0], !isSelectable, false);
			optionText.isMenuItem = true;
			optionText.screenCenter(X);
			optionText.yAdd -= 70;
			if (isSelectable)
			{
				optionText.x -= 70;
			}
			optionText.forceX = optionText.x;
			optionText.targetY = i;
			grpOptions.add(optionText);

			if (isSelectable)
			{
				if (creditsStuff[i][5] != null)
				{
					Paths.currentModDirectory = creditsStuff[i][5];
				}

				var icon:AttachedSprite = new AttachedSprite('credits/' + creditsStuff[i][1]);
				icon.xAdd = optionText.width + 10;
				icon.sprTracker = optionText;

				iconArray.push(icon);
				add(icon);
				Paths.currentModDirectory = '';

				if (curSelected == -1)
					curSelected = i;
			}
		}

		descBox = new AttachedSprite();
		descBox.makeGraphic(1, 1, FlxColor.BLACK);
		descBox.xAdd = -10;
		descBox.yAdd = -10;
		descBox.alphaMult = 0.6;
		descBox.alpha = 0.6;
		add(descBox);

		descText = new FlxText(50, FlxG.height + offsetThing - 25, 1180, "", 32);
		descText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER);
		descText.scrollFactor.set();
		descBox.sprTracker = descText;
		add(descText);

		ooooo.color = getCurrentBGColor();
		intendedColor = ooooo.color;
		changeSelection();
		#if !mobile
		FlxG.mouse.visible = true;
		#end
		addMobileNav(null, true, false, false);
		super.create();
		Paths.clearUnusedMemory();
	}

	var quitting:Bool = false;
	var holdTime:Float = 0;
	var _trackingTap:Bool = false;
	var _tapStartPos:FlxPoint = new FlxPoint();
	var _tapLastPos:FlxPoint = new FlxPoint();

	override function update(elapsed:Float):Void
	{
		if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.7)
		{
			FlxG.sound.music.volume += 0.5 * FlxG.elapsed;
		}

		if (!quitting)
		{
			var tapOpenUrl:Bool = false;
			if (creditsStuff.length > 1)
			{
				var shiftMult:Int = 1;
				if (FlxG.keys.pressed.SHIFT)
					shiftMult = 3;

				var upP:Bool = controls.UI_UP_P;
				var downP:Bool = controls.UI_DOWN_P;

				if (SwipeUtil.swipeUp #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel < 0 #end)
					downP = true;
				if (SwipeUtil.swipeDown #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel > 0 #end)
					upP = true;

				if (TouchUtil.pointerJustPressed && (mobileNav == null || !mobileNav.overlapsAnyControl()))
				{
					_trackingTap = true;
					TouchUtil.getPointerScreenPos(null, _tapStartPos);
					_tapLastPos.copyFrom(_tapStartPos);
				}
				if (_trackingTap && TouchUtil.pointerPressed)
				{
					TouchUtil.getPointerScreenPos(null, _tapLastPos);
					if (Math.abs(_tapLastPos.x - _tapStartPos.x) > 24 || Math.abs(_tapLastPos.y - _tapStartPos.y) > 24)
						_trackingTap = false;
				}
				if (_trackingTap && TouchUtil.pointerJustReleased)
				{
					_trackingTap = false;
					if (grpOptions != null && (descBox == null || _tapLastPos.y < descBox.y - 8))
					{
						for (i in 0...grpOptions.members.length)
						{
							if (unselectableCheck(i))
								continue;
							var item:Alphabet = grpOptions.members[i];
							if (item == null || item.y < -60 || item.y > FlxG.height - 90)
								continue;
							var w:Float = Math.max(item.width, 320) + 120;
							var h:Float = Math.max(item.height, 64);
							if (_tapLastPos.x >= item.x - 24 && _tapLastPos.x <= item.x + w
								&& _tapLastPos.y >= item.y - 10 && _tapLastPos.y <= item.y + h + 10)
							{
								if (i != curSelected)
									changeSelection(i - curSelected);
								else
									tapOpenUrl = true;
								break;
							}
						}
					}
				}

				if (upP)
				{
					changeSelection(-1 * shiftMult);
					holdTime = 0;
				}
				if (downP)
				{
					changeSelection(1 * shiftMult);
					holdTime = 0;
				}

				if (controls.UI_DOWN || controls.UI_UP)
				{
					var checkLastHold:Int = Math.floor((holdTime - 0.5) * 10);
					holdTime += elapsed;
					var checkNewHold:Int = Math.floor((holdTime - 0.5) * 10);

					if (holdTime > 0.5 && checkNewHold - checkLastHold > 0)
					{
						changeSelection((checkNewHold - checkLastHold) * (controls.UI_UP ? -shiftMult : shiftMult));
					}
				}
			}

			if (controls.ACCEPT || tapOpenUrl)
			{
				CoolUtil.browserLoad(creditsStuff[curSelected][3]);
			}
			if (controls.BACK)
			{
				if (colorTween != null)
				{
					colorTween.cancel();
				}
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new MainMenuState());
				quitting = true;
			}
		}

		for (item in grpOptions.members)
		{
			if (!item.isBold)
			{
				var lerpVal:Float = CoolUtil.boundTo(elapsed * 12, 0, 1);
				if (item.targetY == 0)
				{
					var lastX:Float = item.x;
					item.screenCenter(X);
					item.x = FlxMath.lerp(lastX, item.x - 70, lerpVal);
					item.forceX = item.x;
				}
				else
				{
					item.x = FlxMath.lerp(item.x, 200 + -40 * Math.abs(item.targetY), lerpVal);
					item.forceX = item.x;
				}
			}
		}
		super.update(elapsed);
	}

	var moveTween:FlxTween = null;

	function changeSelection(change:Int = 0):Void
	{
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		do
		{
			curSelected += change;
			if (curSelected < 0)
				curSelected = creditsStuff.length - 1;
			if (curSelected >= creditsStuff.length)
				curSelected = 0;
		}
		while (unselectableCheck(curSelected));

		var newColor:Int = getCurrentBGColor();
		if (newColor != intendedColor)
		{
			if (colorTween != null)
			{
				colorTween.cancel();
			}
			intendedColor = newColor;
			colorTween = FlxTween.color(ooooo, 0.6, ooooo.color, intendedColor, {
				onComplete: function(twn:FlxTween)
				{
					colorTween = null;
				}
			});
		}

		var bullShit:Int = 0;

		for (item in grpOptions.members)
		{
			item.targetY = bullShit - curSelected;
			bullShit++;

			if (!unselectableCheck(bullShit - 1))
			{
				item.alpha = 0.6;
				if (item.targetY == 0)
				{
					item.alpha = 1;
				}
			}
		}

		descText.text = creditsStuff[curSelected][2];
		descText.y = FlxG.height - descText.height + offsetThing - 60;

		if (moveTween != null)
			moveTween.cancel();
		moveTween = FlxTween.tween(descText, {y: descText.y + 75}, 0.25, {ease: FlxEase.sineOut});

		descBox.setGraphicSize(Std.int(descText.width + 20), Std.int(descText.height + 25));
		descBox.updateHitbox();
	}

	#if MODS_ALLOWED
	private var modsAdded:Array<String> = [];

	function pushModCreditsToList(folder:String):Void
	{
		if (modsAdded.contains(folder))
			return;

		var creditsFile:String = null;
		if (folder != null && folder.trim().length > 0)
			creditsFile = Paths.mods(folder + '/data/credits.txt');
		else
			creditsFile = Paths.mods('data/credits.txt');

		if (FileSystem.exists(creditsFile))
		{
			var firstarray:Array<String> = File.getContent(creditsFile).split('\n');
			for (i in firstarray)
			{
				var arr:Array<String> = i.replace('\\n', '\n').split("::");
				if (arr.length >= 5)
					arr.push(folder);
				creditsStuff.push(arr);
			}
			creditsStuff.push(['']);
		}
		modsAdded.push(folder);
	}
	#end

	function getCurrentBGColor():Int
	{
		var bgColor:String = creditsStuff[curSelected][4];
		if (!bgColor.startsWith('0x'))
		{
			bgColor = '0xFF' + bgColor;
		}
		return Std.parseInt(bgColor);
	}

	private function unselectableCheck(num:Int):Bool
	{
		return creditsStuff[num].length <= 1;
	}
}
