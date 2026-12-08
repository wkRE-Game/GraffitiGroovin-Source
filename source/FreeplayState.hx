package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.sound.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import mobile.SwipeUtil;
import mobile.TouchUtil;
import noisehx.Perlin;
import openfl.filters.BitmapFilter;

using StringTools;

/**
 * Overhauled Graffiti Groovin' Freeplay menu (exact 1:1 match to GraffitiGroovin.exe).
 *
 * Features a rotating vinyl-record song wheel on the left (pivot via `origin.x`,
 * `angle = (i - floatSelected) * 45`), `OoooYouLikeMen` backdrop, Perlin-wobbling
 * `CharacterSprite` render showcase, animated rank badge, composer support links (`Q`),
 * Erect tab toggle (`ALT`, when unlocked), audio preview (`SPACE`), gameplay changers
 * (`CTRL`), score reset (`RESET`), and Freakpunk Mora tutorial popup check.
 */
class FreeplayState extends MusicBeatState
{
	public static var oldChar:String = '';
	public static var curSelected:Int = 0;
	public static var curSelectedErect:Int = 0;
	public static var onErectTab:Bool = false;
	public static var vocals:FlxSound = null;

	public static function destroyFreeplayVocals():Void
	{
		if (vocals != null)
		{
			vocals.stop();
			vocals.destroy();
		}
		vocals = null;
	}

	var songs:Array<SongMetadata> = [];
	var erectSongs:Array<SongMetadata> = [];

	var floatSelected:Float = 0;
	var rank:FlxSprite;
	var scoreBG:FlxSprite;
	var scoreText:FlxText;
	var composerText:FlxText;

	var lerpScore:Int = -1;
	var lerpRating:Float = 0;
	var intendedScore:Int = 0;
	var intendedRating:Float = 0;

	var grpSongs:FlxTypedGroup<FlxText>;
	var grpSelectors:FlxTypedGroup<FlxSprite>;
	var grpSongsErect:FlxTypedGroup<FlxText>;
	var grpSelectorsErect:FlxTypedGroup<FlxSprite>;

	var curPlaying:Bool = false;
	var characters:FlxTypedGroup<CharacterSprite>;
	var erectToggle:FlxSprite;

	var _support:Map<String, String> = [
		'Kalpy'      => 'https://twitter.com/Kalpy19',
		'YingYang'   => 'https://twitter.com/YingWasHere',
		'Mike Geno'  => 'https://twitter.com/electro_mike',
		'Karan'      => 'https://twitter.com/karanxd_',
		'SugarMoon'  => 'https://twitter.com/sugarcoatedOwO',
		'nasadotexe' => 'https://twitter.com/nasadotexe'
	];

	var leagueOfLegends:Array<String> = ['D', 'C', 'B', 'A', 'S'];

	// Exact [xOffset, yOffset, perlinOffset, heightRatio] extracted from binary .rdata
	var _anims:Map<String, Array<Float>> = [
		'skarlet'       => [180.0, 0.0, 0.0, 0.77],
		'matt'          => [200.0, 0.0, 1000.0, 0.77],
		'darnell'       => [200.0, 0.0, 2000.0, 0.77],
		'spooky'        => [230.0, 0.0, 3000.0, 0.77],
		'pico'          => [50.0, 100.0, 2500.0, 0.55],
		'mora'          => [130.0, -30.0, 4000.0, 0.88],
		'nikku'         => [130.0, 50.0, 3500.0, 1.1],
		'nene'          => [100.0, 10.0, 2500.0, 0.75],
		'whitty'        => [130.0, -20.0, 1500.0, 0.84],
		'hex'           => [60.0, 0.0, 0.0, 0.9],
		'henchmen'      => [155.0, 30.0, 500.0, 0.62],
		'question'      => [50.0, 60.0, 5000.0, 0.55],
		'skarlet_erect' => [180.0, 0.0, 0.0, 0.77]
	];

	var finishedMainWeek:Bool = false;
	var instPlaying:Int = -1;
	var holdTime:Float = 0;
	var waitingToEnd:Bool = false;
	var changing:Bool = false;

	var perlin:Perlin = new Perlin();
	var pSpeed:Float = 0.1;
	var pVal:Float = 0;
	var changingChar:Bool = false;
	var _trackingTap:Bool = false;
	var _tapStartPos:FlxPoint = new FlxPoint();
	var _tapLastPos:FlxPoint = new FlxPoint();

	override function create():Void
	{
		Paths.clearStoredMemory();
		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);

		#if desktop
		DiscordClient.changePresence("In the Menus", null);
		#end

		CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();

		for (i in 0...WeekData.weeksList.length)
		{
			var weekName:String = WeekData.weeksList[i];
			var leWeek:WeekData = WeekData.weeksLoaded.get(weekName);
			if (leWeek == null)
				continue;

			WeekData.setDirectoryFromWeek(leWeek);

			if (weekName == 'erect')
			{
				for (song in leWeek.songs)
				{
					var songName:String = Std.string(song[0]);
					var charName:String = (song.length > 1 && song[1] != null) ? Std.string(song[1]) : 'skarlet';
					var composer:String = (song.length > 2 && Std.isOfType(song[2], String)) ? cast song[2] : '';
					trace('ADDED ERECT SONG: ' + songName);
					addErectSong(songName, i, charName, composer);
				}
			}
			else
			{
				for (song in leWeek.songs)
				{
					var songName:String = Std.string(song[0]);
					var charName:String = (song.length > 1 && song[1] != null) ? Std.string(song[1]) : 'skarlet';
					var composer:String = (song.length > 2 && Std.isOfType(song[2], String)) ? cast song[2] : '';
					addSong(songName, i, charName, composer);
				}
			}
		}
		WeekData.loadTheFirstEnabledMod();

		if (erectSongs.length == 0)
			onErectTab = false;

		if (curSelected >= songs.length)
			curSelected = 0;
		if (curSelectedErect >= erectSongs.length)
			curSelectedErect = 0;

		// Layer 1: Background stretched to FlxG.width + 100 and centered
		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('freeplay/bg'));
		bg.setGraphicSize(FlxG.width + 100);
		bg.updateHitbox();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		add(bg);
		bg.screenCenter();

		// Layer 2: Scrolling polka-dot circle overlay
		add(new OoooYouLikeMen());

		// Layer 3: Prebuilt character showcase pool
		characters = new FlxTypedGroup<CharacterSprite>();
		add(characters);

		for (cName => vals in _anims)
		{
			var imgName:String = cName;
			if (imgName == 'skarlet')
				imgName += '_small';
			else if (imgName.startsWith('question'))
				imgName += '_mark';
			else if (imgName == 'spooky')
				imgName = 'spooks';

			var graphic = Paths.image('renders/' + imgName);
			if (graphic == null)
				graphic = Paths.image('renders/question_mark');

			var spr:CharacterSprite = new CharacterSprite(0, 0);
			spr.loadGraphic(graphic);
			spr.setGraphicSize(0, Std.int(vals[3] * 1080));
			spr.updateHitbox();
			spr.x = FlxG.width - spr.width - 80 + vals[0];
			spr.y += vals[1];
			spr.antialiasing = ClientPrefs.globalAntialiasing;
			spr.initialX = spr.x;
			spr.initialY = spr.y;
			spr.perlinOffset = vals[2];
			spr.name = cName;
			characters.add(spr);
		}

		var initialSong:SongMetadata = getCurrentSong();
		if (initialSong != null)
			oldChar = initialSong.songCharacter;

		characters.forEach(function(spr:CharacterSprite)
		{
			if (spr.name != oldChar)
				spr.x = FlxG.width + spr.initialX;
		});

		// Layers 4-7: Selector frames and song label groups (Normal & Erect)
		grpSelectors = new FlxTypedGroup<FlxSprite>();
		grpSelectors.visible = !onErectTab;
		add(grpSelectors);

		grpSongs = new FlxTypedGroup<FlxText>();
		grpSongs.visible = !onErectTab;
		add(grpSongs);

		grpSelectorsErect = new FlxTypedGroup<FlxSprite>();
		grpSelectorsErect.visible = onErectTab;
		add(grpSelectorsErect);

		grpSongsErect = new FlxTypedGroup<FlxText>();
		grpSongsErect.visible = onErectTab;
		add(grpSongsErect);

		// Rank badge (created before vinyl/bars, added right after bars)
		rank = new FlxSprite(1000, 800);
		rank.frames = Paths.getSparrowAtlas('songratings/rankings', 'shared');
		rank.antialiasing = ClientPrefs.globalAntialiasing;
		for (r in leagueOfLegends)
		{
			rank.animation.addByPrefix(r, r, 24, false);
		}
		FlxTween.tween(rank, {y: rank.y - 400}, 1.5, {ease: FlxEase.expoOut});

		// Layer 8: Spinning vinyl record on the left edge
		var record:FlxSprite = new FlxSprite();
		record.frames = Paths.getSparrowAtlas('freeplay/record');
		record.animation.addByPrefix('vinyl', 'vinyl', 24, true);
		record.animation.play('vinyl', true);
		record.setGraphicSize(Std.int(record.width * 0.7));
		record.updateHitbox();
		add(record);
		record.screenCenter(Y);
		record.y += record.height * 0.045;
		record.x = record.width * -0.43;
		record.antialiasing = ClientPrefs.globalAntialiasing;

		// Layer 9: Tilted frame bars overlay
		var bars:FlxSprite = new FlxSprite().loadGraphic(Paths.image('freeplay/bars'));
		bars.scale.set(0.66, 0.66);
		bars.updateHitbox();
		bars.antialiasing = ClientPrefs.globalAntialiasing;
		add(bars);
		bars.angle = -2;
		bars.screenCenter();

		// Layer 10: Rank badge (erectToggle is inserted directly behind it below)
		add(rank);

		// Layers 11-13: Score panel, composer text, and personal best text
		scoreText = new FlxText(FlxG.width * 0.7, 5, 0, "", 32);
		scoreText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, RIGHT);

		scoreBG = new FlxSprite(scoreText.x - 6, 0).makeGraphic(1, 96, 0xFF000000);
		scoreBG.alpha = 0.6;
		add(scoreBG);

		composerText = new FlxText(scoreText.x, scoreText.y + 36, 0, "", 24);
		composerText.alignment = CENTER;
		composerText.font = scoreText.font;
		add(composerText);

		add(scoreText);

		// Populate rotating wheel song texts (pivot at x = -42)
		var lists:Array<Array<SongMetadata>> = [songs, erectSongs];
		for (t in 0...lists.length)
		{
			var list:Array<SongMetadata> = lists[t];
			for (i in 0...list.length)
			{
				var title:String = (t == 0) ? list[i].songName : list[i].songName.replace(' (Erect)', '');
				var songText:FlxText = new FlxText(410, (FlxG.height * 0.5) - 40 + 20, 0, title, 80);
				songText.setFormat(Paths.font("collegeb.ttf"), 80, FlxColor.WHITE, RIGHT);
				songText.scrollFactor.set(0, 0);
				songText.updateHitbox();

				var scaleX:Float = Math.min(400 / Math.max(1, songText.width), 1.0);
				songText.scale.set(scaleX, 1);
				songText.x += (1 - scaleX) * 560;
				songText.origin.x = -songText.x - 42;
				songText.antialiasing = ClientPrefs.globalAntialiasing;

				if (t == 0)
					grpSongs.add(songText);
				else
					grpSongsErect.add(songText);
			}
		}

		// Populate rotating wheel selector frames (pivot at x = 10)
		var textGroups:Array<FlxTypedGroup<FlxText>> = [grpSongs, grpSongsErect];
		for (t in 0...textGroups.length)
		{
			for (i in 0...textGroups[t].members.length)
			{
				var selector:FlxSprite = new FlxSprite(410, 0);
				selector.frames = Paths.getSparrowAtlas('freeplay/frames');
				selector.animation.addByPrefix('unselected', 'frame unselected', 24, true);
				selector.animation.addByPrefix('selected', 'frame white', 24, true);
				selector.animation.play('unselected', true);
				selector.antialiasing = ClientPrefs.globalAntialiasing;
				selector.scale.set(0.85, 0.85);
				selector.updateHitbox();
				selector.screenCenter(Y);
				selector.y += 30;
				selector.origin.x = 10 - selector.x;

				if (t == 0)
					grpSelectors.add(selector);
				else
					grpSelectorsErect.add(selector);
			}
		}

		if (finishedMainWeek)
		{
			rank.x -= 225;
			rank.scale.set(rank.scale.x - 0.08, rank.scale.y - 0.08);
			rank.updateHitbox();
		}

		// Erect toggle button inserted directly behind rank
		erectToggle = new FlxSprite(935, 485);
		erectToggle.antialiasing = ClientPrefs.globalAntialiasing;
		erectToggle.scale.set(0.75, 0.75);
		erectToggle.updateHitbox();
		erectToggle.frames = Paths.getSparrowAtlas('mainmenu/erect_toggle_button');
		erectToggle.animation.addByPrefix('idle-erect', 'idle-erect', 24, false);
		erectToggle.animation.addByPrefix('idle-normal', 'idle-normal', 24, false);
		erectToggle.animation.addByPrefix('to-erect', 'to-erect', 24, false);
		erectToggle.animation.addByPrefix('to-normal', 'to-normal', 24, false);
		erectToggle.animation.play(onErectTab ? 'idle-erect' : 'idle-normal');
		erectToggle.animation.finishCallback = function(name:String)
		{
			if (name == 'to-erect')
				erectToggle.animation.play('idle-erect');
			else if (name == 'to-normal')
				erectToggle.animation.play('idle-normal');
		};
		insert(members.indexOf(rank), erectToggle);
		erectToggle.visible = finishedMainWeek;

		changeSelection();
		changingChar = false;

		// Bottom help bar text (positioned over the bottom edge of freeplay/bars; textBG intentionally not added)
		var textBG:FlxSprite = new FlxSprite(0, FlxG.height - 26).makeGraphic(FlxG.width, 26, 0xFF000000);
		textBG.alpha = 0.6;

		var leText:String = "Press SPACE to listen to the Song / Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy.";
		var text:FlxText = new FlxText(textBG.x, textBG.y + 4, FlxG.width, leText, 16);
		text.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, RIGHT);
		text.scrollFactor.set();
		add(text);

		floatSelected = onErectTab ? curSelectedErect : curSelected;
		updatePositions();

		if (ClientPrefs.shaders)
		{
			var halo:BitmapFilter = Moon.filter('halo');
			if (halo != null)
				FlxG.camera.filters = [halo];
		}

		#if !mobile
		FlxG.mouse.visible = true;
		#end

		addMobileNav(null, true, false, false);
		if (mobileNav != null)
		{
			var pillY:Float = FlxG.height - 82;
			mobileNav.addCustomPill('preview', 'PREVIEW', FlxG.width - 436, pillY, 132, 44, 0xFF00E5FF);
			mobileNav.addCustomPill('modifiers', 'MODIFIERS', FlxG.width - 294, pillY, 136, 44, 0xFFFFD54F);
			mobileNav.addCustomPill('reset', 'RESET', FlxG.width - 148, pillY, 128, 44, 0xFFFF5252);
		}

		super.create();
		Paths.clearUnusedMemory();
		updateScore(99999);
	}

	override function closeSubState():Void
	{
		changeSelection(0, false);
		persistentUpdate = true;
		super.closeSubState();
		if (mobileNav != null)
			controls.activeMenuNav = mobileNav;
		#if !mobile
		FlxG.mouse.visible = true;
		#end
	}

	public function addSong(songName:String, weekNum:Int, songCharacter:String, composer:String = ''):Void
	{
		songs.push(new SongMetadata(songName, weekNum, songCharacter, composer));
	}

	public function addErectSong(songName:String, weekNum:Int, songCharacter:String, composer:String = ''):Void
	{
		erectSongs.push(new SongMetadata(songName, weekNum, songCharacter, composer));
	}

	function getCurrentSong():SongMetadata
	{
		var list:Array<SongMetadata> = onErectTab ? erectSongs : songs;
		var sel:Int = onErectTab ? curSelectedErect : curSelected;
		if (list.length == 0)
			return null;
		return list[Std.int(FlxMath.bound(sel, 0, list.length - 1))];
	}

	function getHardDifficultyIndex():Int
	{
		if (CoolUtil.difficulties == null || CoolUtil.difficulties.length == 0)
			CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
		var hardIdx:Int = CoolUtil.difficulties.indexOf('Hard');
		return (hardIdx >= 0) ? hardIdx : 0;
	}

	function positionHighscore():Void
	{
		scoreText.x = FlxG.width - scoreText.width - 6;
		scoreBG.scale.x = FlxG.width - scoreText.x + 6;
		scoreBG.x = FlxG.width - (scoreBG.scale.x / 2);
		composerText.x = Std.int(scoreBG.x + (scoreBG.width / 2));
		composerText.x -= composerText.width / 2;
	}

	function updatePositions(?elapsed:Float = 0):Void
	{
		var target:Int = onErectTab ? curSelectedErect : curSelected;
		if (elapsed > 0)
		{
			if (floatSelected < target)
			{
				floatSelected += 10.0 * elapsed;
				if (floatSelected > target)
					floatSelected = target;
			}
			else if (floatSelected > target)
			{
				floatSelected -= 10.0 * elapsed;
				if (floatSelected < target)
					floatSelected = target;
			}
		}

		var activeTexts:FlxTypedGroup<FlxText> = onErectTab ? grpSongsErect : grpSongs;
		var activeSelectors:FlxTypedGroup<FlxSprite> = onErectTab ? grpSelectorsErect : grpSelectors;

		for (i in 0...activeTexts.members.length)
		{
			var text:FlxText = activeTexts.members[i];
			var selector:FlxSprite = activeSelectors.members[i];
			var ang:Float = (i - floatSelected) * 45.0;
			var vis:Bool = (ang > -110.0 && ang < 200.0);

			text.angle = ang;
			text.visible = vis;
			if (selector != null)
			{
				selector.angle = ang;
				selector.visible = vis;
			}
		}
	}

	function updateScore(elapsed:Float):Void
	{
		var oldScore:Int = lerpScore;

		lerpRating = FlxMath.lerp(lerpRating, intendedRating, CoolUtil.boundTo(elapsed * 12, 0, 1));
		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, CoolUtil.boundTo(elapsed * 24, 0, 1)));

		if (Math.abs(lerpRating - intendedRating) <= 0.01)
			lerpRating = intendedRating;
		if (Math.abs(lerpScore - intendedScore) <= 10)
			lerpScore = intendedScore;

		var ratingSplit:Array<String> = Std.string(Highscore.floorDecimal(lerpRating * 100, 2)).split('.');
		if (ratingSplit.length < 2)
			ratingSplit.push('');
		while (ratingSplit[1].length < 2)
			ratingSplit[1] += '0';

		if (lerpScore == -1)
			lerpScore = 0;

		scoreText.text = 'PERSONAL BEST: ' + lerpScore + ' (' + ratingSplit.join('.') + '%)';

		if (lerpScore != oldScore)
			positionHighscore();
	}

	function cancelCharactersTweens():Void
	{
		if (characters == null)
			return;
		characters.forEach(function(spr:CharacterSprite)
		{
			FlxTween.cancelTweensOf(spr);
		});
	}

	function updateCharacters():Void
	{
		var cur:SongMetadata = getCurrentSong();
		if (cur == null)
			return;

		var curChar:String = cur.songCharacter;
		var time:Float = 0.25;

		characters.forEachAlive(function(spr:CharacterSprite)
		{
			if (spr.name == curChar)
			{
				spr.visible = true;
				spr.y = spr.initialY;
				if (spr.name != oldChar)
				{
					changingChar = true;
					FlxTween.cancelTweensOf(spr);
					FlxTween.tween(spr, {x: spr.initialX}, time, {
						startDelay: time,
						ease: FlxEase.quadOut,
						onComplete: function(_)
						{
							pVal = 0;
							changingChar = false;
						}
					});
				}
			}
			else if (spr.name == oldChar)
			{
				FlxTween.cancelTweensOf(spr);
				FlxTween.tween(spr, {x: FlxG.width + spr.initialX}, time, {
					ease: FlxEase.quadIn,
					onComplete: function(_)
					{
						spr.visible = false;
					}
				});
			}
		});
	}

	function updateShake(spr:CharacterSprite):Void
	{
		var mult:Float = Math.min(pVal / pSpeed, 1.0);
		spr.x = spr.initialX + perlin.noise2d(pVal, spr.perlinOffset) * 20.0 * mult;
		spr.y = spr.initialY + perlin.noise2d(pVal, spr.perlinOffset + 100.0) * 20.0 * mult;
	}

	function openComposerSupport(composer:String):Void
	{
		if (composer == null || composer.length == 0)
			return;

		var urls:Array<String> = [];
		if (composer.indexOf('Ft.') != -1)
		{
			for (part in composer.split('Ft.'))
			{
				var url:String = _support.get(part.trim());
				if (url != null)
					urls.push(url);
			}
		}
		else
		{
			var url:String = _support.get(composer.trim());
			if (url != null)
				urls.push(url);
		}

		for (url in urls)
		{
			if (url != null && url.length > 0)
				CoolUtil.browserLoad(url);
		}
	}

	function launchSelectedSong(isCharting:Bool):Void
	{
		FlxG.sound.music.volume = 0;
		destroyFreeplayVocals();
		#if !mobile
		if (!isCharting && !ClientPrefs.mobileControls)
			FlxG.mouse.visible = false;
		#end
		#if desktop
		if (isCharting)
			LoadingState.loadAndSwitchState(new editors.ChartingState());
		else
		#end
			LoadingState.loadAndSwitchState(new PlayState());
	}

	override function update(elapsed:Float):Void
	{
		if (waitingToEnd)
			return;

		if (changing)
		{
			updatePositions(0);
			super.update(elapsed);
			return;
		}

		if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.7)
		{
			FlxG.sound.music.volume += 0.5 * FlxG.elapsed;
		}

		updateScore(elapsed);
		pVal += elapsed * pSpeed;

		var upP:Bool = controls.UI_UP_P;
		var downP:Bool = controls.UI_DOWN_P;
		var accepted:Bool = controls.ACCEPT;
		var space:Bool = FlxG.keys.justPressed.SPACE;
		var ctrl:Bool = FlxG.keys.justPressed.CONTROL;
		var support:Bool = FlxG.keys.justPressed.Q;
		var erectKey:Bool = FlxG.keys.justPressed.ALT;
		var resetP:Bool = controls.RESET;

		if (mobileNav != null)
		{
			if (mobileNav.pillJustPressed('preview'))
				space = true;
			if (mobileNav.pillJustPressed('modifiers'))
				ctrl = true;
			if (mobileNav.pillJustPressed('reset'))
				resetP = true;
		}

		if (SwipeUtil.swipeUp #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel < 0 #end)
			downP = true;
		if (SwipeUtil.swipeDown #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel > 0 #end)
			upP = true;

		if (TouchUtil.pointerJustPressed && (mobileNav == null || !mobileNav.overlapsAnyControl()))
		{
			if (finishedMainWeek && erectSongs.length > 0 && erectToggle != null && erectToggle.visible
				&& TouchUtil.overlapsVisualSprite(erectToggle, null, true))
			{
				erectKey = true;
				_trackingTap = false;
			}
			else if (composerText != null && TouchUtil.pressAction(composerText))
			{
				support = true;
				_trackingTap = false;
			}
			else
			{
				_trackingTap = true;
				TouchUtil.getPointerScreenPos(null, _tapStartPos);
				_tapLastPos.copyFrom(_tapStartPos);
			}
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
			if (_tapLastPos.x < 720)
			{
				if (_tapLastPos.y >= 260 && _tapLastPos.y <= 460)
					accepted = true;
				else if (_tapLastPos.y < 260)
					upP = true;
				else
					downP = true;
			}
		}

		var shiftMult:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;

		var activeList:Array<SongMetadata> = onErectTab ? erectSongs : songs;
		if (activeList.length > 1)
		{
			if (upP)
			{
				changeSelection(-shiftMult);
				holdTime = 0;
			}
			if (downP)
			{
				changeSelection(shiftMult);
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

		// Erect tab switch (ALT when main week completed and erect songs exist)
		if (erectKey && finishedMainWeek && erectSongs.length > 0)
		{
			erectToggle.animation.play(onErectTab ? 'to-erect' : 'to-normal');
			changing = true;
			FlxTween.tween(this, {floatSelected: -4}, 0.25, {
				ease: FlxEase.quadIn,
				onComplete: function(_)
				{
					onErectTab = !onErectTab;
					grpSelectors.visible = !onErectTab;
					grpSongs.visible = !onErectTab;
					grpSelectorsErect.visible = onErectTab;
					grpSongsErect.visible = onErectTab;
					FlxG.sound.play(Paths.sound('cancelMenu'));

					var nextTarget:Int = onErectTab ? curSelectedErect : curSelected;
					FlxTween.tween(this, {floatSelected: nextTarget}, 0.25, {
						ease: FlxEase.quadOut,
						onComplete: function(_)
						{
							updatePositions(0);
							changeSelection();
							changing = false;
						}
					});
				}
			});
			super.update(elapsed);
			return;
		}

		var curSelIdx:Int = onErectTab ? curSelectedErect : curSelected;
		if (floatSelected != curSelIdx)
		{
			updatePositions(elapsed);
		}

		if (controls.BACK)
		{
			cancelCharactersTweens();
			persistentUpdate = false;
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(new MainMenuState());
		}
		else if (support)
		{
			var cur:SongMetadata = getCurrentSong();
			if (cur != null)
				openComposerSupport(cur.composer);
		}
		else if (ctrl)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}
		else if (space)
		{
			var cur:SongMetadata = getCurrentSong();
			if (cur != null && instPlaying != curSelIdx)
			{
				destroyFreeplayVocals();
				if (FlxG.sound.music != null)
					FlxG.sound.music.volume = 0;
				Paths.currentModDirectory = cur.folder;

				var diffIdx:Int = getHardDifficultyIndex();
				var songLower:String = Paths.formatToSongPath(cur.songName);
				var poop:String = Highscore.formatSong(songLower, diffIdx);
				if (!Song.doesChartExist(poop, songLower))
					poop = songLower;

				PlayState.SONG = Song.loadFromJson(poop, songLower);
				if (PlayState.SONG.needsVoices)
				{
					var vSnd = Paths.voices(PlayState.SONG.song, 'dad');
					if (vSnd == null)
						vSnd = Paths.voicesNoChar(PlayState.SONG.song);
					vocals = (vSnd != null) ? new FlxSound().loadEmbedded(vSnd) : new FlxSound();
				}
				else
				{
					vocals = new FlxSound();
				}

				FlxG.sound.list.add(vocals);
				FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 0.7);
				vocals.play();
				vocals.persist = true;
				vocals.looped = true;
				vocals.volume = 0.7;
				instPlaying = curSelIdx;
			}
		}
		else if (accepted)
		{
			cancelCharactersTweens();
			var cur:SongMetadata = getCurrentSong();
			if (cur != null)
			{
				var diffIdx:Int = getHardDifficultyIndex();
				var songLowercase:String = Paths.formatToSongPath(cur.songName);
				var poop:String = Highscore.formatSong(songLowercase, diffIdx);
				if (!Song.doesChartExist(poop, songLowercase))
					poop = songLowercase;

				if (!Song.doesChartExist(poop, songLowercase))
				{
					showMessage('Chart ' + Song.getChartPath(poop, songLowercase) + ' doesnt exist', 1);
					return;
				}

				persistentUpdate = false;
				trace(poop);

				PlayState.SONG = Song.loadFromJson(poop, songLowercase);
				PlayState.isStoryMode = false;
				PlayState.storyDifficulty = diffIdx;
				PlayState.storyWeek = cur.week;

				trace('CURRENT WEEK: ' + WeekData.getWeekFileName());

				if (FlxG.keys.pressed.SHIFT)
				{
					launchSelectedSong(true);
				}
				else if (Paths.formatToSongPath(PlayState.SONG.song) == 'freakpunk' && FlxG.save.data.showedMoraPopup != true)
				{
					openSubState(new MoraPopupSubstate(function()
					{
						launchSelectedSong(false);
					}));
				}
				else
				{
					launchSelectedSong(false);
				}
			}
		}
		else if (resetP)
		{
			var cur:SongMetadata = getCurrentSong();
			if (cur != null)
			{
				persistentUpdate = false;
				openSubState(new ResetScoreSubState(cur.songName, getHardDifficultyIndex(), cur.songCharacter));
				FlxG.sound.play(Paths.sound('scrollMenu'));
			}
		}

		super.update(elapsed);

		if (!changingChar)
		{
			var cur:SongMetadata = getCurrentSong();
			if (cur != null)
			{
				var curChar:String = cur.songCharacter;
				characters.forEachAlive(function(spr:CharacterSprite)
				{
					if (spr.name == curChar)
						updateShake(spr);
				});
			}
		}
	}

	function changeSelection(change:Int = 0, playSound:Bool = true):Void
	{
		if (playSound)
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		var list:Array<SongMetadata> = onErectTab ? erectSongs : songs;
		if (list.length == 0)
			return;

		if (onErectTab)
		{
			curSelectedErect += change;
			if (curSelectedErect < 0)
				curSelectedErect = list.length - 1;
			if (curSelectedErect >= list.length)
				curSelectedErect = 0;
		}
		else
		{
			curSelected += change;
			if (curSelected < 0)
				curSelected = list.length - 1;
			if (curSelected >= list.length)
				curSelected = 0;
		}

		var sel:Int = onErectTab ? curSelectedErect : curSelected;
		var cur:SongMetadata = list[sel];
		var diffIdx:Int = getHardDifficultyIndex();

		intendedScore = Highscore.getScore(cur.songName, diffIdx);
		intendedRating = Highscore.getRating(cur.songName, diffIdx);

		var ratingPct:Float = Highscore.floorDecimal(Math.min(intendedRating * 100.0, 100.0), 2);
		var rankIdx:Int = Math.floor(ratingPct / 25.0);
		if (rankIdx < 0)
			rankIdx = 0;
		if (rankIdx >= leagueOfLegends.length)
			rankIdx = leagueOfLegends.length - 1;

		rank.visible = (ratingPct != 0.0);
		rank.animation.play(leagueOfLegends[rankIdx], true);

		var activeSongs:FlxTypedGroup<FlxText> = onErectTab ? grpSongsErect : grpSongs;
		var activeSelectors:FlxTypedGroup<FlxSprite> = onErectTab ? grpSelectorsErect : grpSelectors;

		for (i in 0...activeSongs.members.length)
		{
			var item:FlxText = activeSongs.members[i];
			var selector:FlxSprite = activeSelectors.members[i];
			if (i == sel)
			{
				item.color = FlxColor.BLACK;
				if (selector != null)
					selector.animation.play('selected');
			}
			else
			{
				item.color = FlxColor.WHITE;
				if (selector != null)
					selector.animation.play('unselected');
			}
		}

		Paths.currentModDirectory = cur.folder;
		PlayState.storyWeek = cur.week;

		if (playSound)
		{
			updateCharacters();
			oldChar = cur.songCharacter;
		}

		composerText.text = cur.composer + '\nPress Q to support composer';
		positionHighscore();
	}
}

/**
 * Song entry metadata for FreeplayState (replaces stock `color` with `composer`).
 */
class SongMetadata
{
	public var songName:String = '';
	public var week:Int = 0;
	public var songCharacter:String = '';
	public var composer:String = '';
	public var folder:String = '';

	public function new(song:String, week:Int, songCharacter:String, composer:String = '')
	{
		this.songName = song;
		this.week = week;
		this.songCharacter = songCharacter;
		this.composer = composer;
		this.folder = Paths.currentModDirectory;
		if (this.folder == null)
			this.folder = '';
	}
}
