package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionableState;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import mobile.SwipeUtil;
import mobile.TouchUtil;

/**
 * Story mode week selector opened directly as a substate over MainMenuState.
 * Switches between Week 1 (Skarlet) and Week 2 (Mora) using `story_mode_menu`.
 */
class StoryMenuSubState extends MusicBeatSubstate
{
	var week:FlxSprite;
	var transition:FlxSprite;
	var transitioning:Bool = false;
	var selectedWeek:Int = 0;
	var touchCooldown:Float = 0.15;
	var _trackingTap:Bool = false;
	var _tapStartPos:FlxPoint = new FlxPoint();
	var _tapLastPos:FlxPoint = new FlxPoint();

	public function new()
	{
		super();
	}

	override function create():Void
	{
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		var bg:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bg.scale.set(FlxG.width, FlxG.height);
		bg.updateHitbox();
		add(bg);
		bg.alpha = 0;
		FlxTween.tween(bg, {alpha: 0.6}, 0.5);

		week = new FlxSprite(-1, -1);
		week.frames = Paths.getSparrowAtlas('story_mode_menu');
		week.antialiasing = ClientPrefs.globalAntialiasing;
		week.animation.addByPrefix('week1', 'switchtoskarlet', 24, false);
		week.animation.addByPrefix('week2', 'switchtomora', 24, false);
		week.animation.play('week1');
		week.animation.finish();
		add(week);
		week.scrollFactor.set();

		transition = new FlxSprite(0, -FlxG.height).makeGraphic(1, 1, FlxColor.BLACK);
		transition.scale.set(FlxG.width, FlxG.height);
		transition.updateHitbox();
		transition.scrollFactor.set();
		add(transition);

		#if !mobile
		FlxG.mouse.visible = true;
		#end
		addMobileNav(cameras[0], true, true, false);

		super.create();
	}

	function loadWeek(weekName:String):Void
	{
		trace('Load week: ' + weekName);

		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
		WeekData.setDirectoryFromWeek(WeekData.weeksLoaded.get(weekName));
		PlayState.storyWeek = WeekData.weeksList.indexOf(weekName);

		var songArray:Array<String> = [];
		var leWeek:Array<Dynamic> = WeekData.weeksLoaded.get(WeekData.weeksList[PlayState.storyWeek]).songs;
		for (i in 0...leWeek.length)
		{
			songArray.push(leWeek[i][0]);
		}

		PlayState.storyPlaylist = songArray;
		CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
		PlayState.storyDifficulty = Std.int(Math.max(0, CoolUtil.defaultDifficulties.indexOf('Hard')));

		var diffic:String = CoolUtil.getDifficultyFilePath(PlayState.storyDifficulty);
		if (diffic == null)
			diffic = '';

		PlayState.SONG = Song.loadFromJson(PlayState.storyPlaylist[0].toLowerCase() + diffic, PlayState.storyPlaylist[0].toLowerCase());
		PlayState.campaignScore = 0;
		PlayState.campaignMisses = 0;

		#if !mobile
		if (!ClientPrefs.mobileControls)
			FlxG.mouse.visible = false;
		#end

		LoadingState.loadAndSwitchState(new PlayState(), true);
		FreeplayState.destroyFreeplayVocals();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (touchCooldown > 0)
			touchCooldown -= elapsed;

		var cam = (cameras != null && cameras.length > 0) ? cameras[0] : null;
		var tapConfirmed:Bool = false;
		var tapX:Float = 0;

		if (!transitioning && touchCooldown <= 0)
		{
			if (TouchUtil.pointerJustPressed && (mobileNav == null || !mobileNav.overlapsAnyControl()))
			{
				_trackingTap = true;
				TouchUtil.getPointerScreenPos(cam, _tapStartPos);
				_tapLastPos.copyFrom(_tapStartPos);
			}
			if (_trackingTap && TouchUtil.pointerPressed)
			{
				TouchUtil.getPointerScreenPos(cam, _tapLastPos);
				if (Math.abs(_tapLastPos.x - _tapStartPos.x) > 24 || Math.abs(_tapLastPos.y - _tapStartPos.y) > 24)
					_trackingTap = false;
			}
			if (_trackingTap && TouchUtil.pointerJustReleased)
			{
				_trackingTap = false;
				tapConfirmed = true;
				tapX = _tapLastPos.x;
			}
		}
		else
		{
			_trackingTap = false;
		}

		var prevWeek:Int = selectedWeek;
		var goLeft:Bool = controls.UI_LEFT_P || (!transitioning && SwipeUtil.swipeRight);
		var goRight:Bool = controls.UI_RIGHT_P || (!transitioning && SwipeUtil.swipeLeft);
		var acceptTap:Bool = false;

		if (tapConfirmed)
		{
			if (tapX < FlxG.width * 0.30)
				goLeft = true;
			else if (tapX > FlxG.width * 0.70)
				goRight = true;
			else
				acceptTap = true;
		}

		if (goLeft)
		{
			selectedWeek = Std.int(FlxMath.bound(selectedWeek - 1, 0, 1));
		}
		else if (goRight)
		{
			selectedWeek = Std.int(FlxMath.bound(selectedWeek + 1, 0, 1));
		}

		if (prevWeek != selectedWeek)
		{
			week.animation.play('week' + (selectedWeek + 1));
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
		}

		if (!transitioning)
		{
			if (controls.ACCEPT || acceptTap)
			{
				if (mobileNav != null)
					mobileNav.visible = false;
				if (ClientPrefs.flashing)
				{
					week.colorTransform.redOffset = 200;
					week.colorTransform.greenOffset = 200;
					week.colorTransform.blueOffset = 200;
				}

				transitioning = true;
				FlxG.sound.play(Paths.sound('confirmMenu'));
				FlxTween.tween(FlxG.sound.music, {volume: 0}, 0.75, {startDelay: 1});
				FlxTween.tween(transition, {y: 0}, 0.75, {
					startDelay: 1,
					ease: FlxEase.quadOut,
					onComplete: function(_)
					{
						loadWeek(selectedWeek == 0 ? 'main' : 'main2');
					}
				});

				FlxTransitionableState.skipNextTransIn = true;
				FlxTransitionableState.skipNextTransOut = true;
			}
			else if (controls.BACK)
			{
				close();
				FlxG.state.persistentUpdate = true;
				FlxG.sound.play(Paths.sound('cancelMenu'));
			}
		}

		if (ClientPrefs.flashing)
		{
			week.colorTransform.blueOffset = Math.max(0, week.colorTransform.blueOffset - elapsed * 800);
			week.colorTransform.greenOffset = Math.max(0, week.colorTransform.greenOffset - elapsed * 800);
			week.colorTransform.redOffset = Math.max(0, week.colorTransform.redOffset - elapsed * 800);
		}
	}
}
