package;

import Controls;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxPoint;
import flixel.sound.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxDestroyUtil;
import flixel.util.FlxSort;
import flixel.util.FlxStringUtil;
import mobile.SwipeUtil;
import mobile.TouchUtil;

using StringTools;

/**
 * Graffiti Groovin' Pause Menu with animated left-side graffiti wall,
 * staggered `PauseItem` graffiti buttons, z-sorting, and slide-in tweens.
 */
class PauseSubState extends MusicBeatSubstate
{
	public static var songName:String = '';

	public static function byZ(Order:Int, Obj1:PauseItem, Obj2:PauseItem):Int
	{
		return FlxSort.byValues(Order, Obj1.z, Obj2.z);
	}

	var grpMenuShit:FlxTypedGroup<PauseItem>;
	var visualMenuShit:FlxTypedGroup<PauseItem>;

	var menuItems:Array<String> = [];
	var menuItemsOG:Array<String> = ['Resume', 'Restart', 'Botplay', 'Exit'];
	var diffMap:Map<String, String> = new Map();
	var curSelected:Int = 0;

	var pauseMusic:FlxSound;
	var practiceText:FlxText;
	var skipTimeText:FlxText;
	var skipTimeTracker:Alphabet;
	var curTime:Float = Math.max(0, Conductor.songPosition);

	var wall:FlxSprite;
	var holdTime:Float = 0;
	var prevMouseVisible:Bool = false;
	var touchCooldown:Float = 0.15;
	var _trackingTap:Bool = false;
	var _tapStartPos:FlxPoint = new FlxPoint();
	var _tapLastPos:FlxPoint = new FlxPoint();

	public function new(x:Float = 0, y:Float = 0)
	{
		super();

		#if !mobile
		prevMouseVisible = FlxG.mouse.visible;
		FlxG.mouse.visible = true;
		#end

		menuItems = menuItemsOG;

		pauseMusic = new FlxSound();
		if (songName != null && songName.length > 0)
		{
			pauseMusic.loadEmbedded(Paths.music(songName), true, true);
		}
		else if (ClientPrefs.pauseMusic != 'None')
		{
			pauseMusic.loadEmbedded(Paths.music(Paths.formatToSongPath(ClientPrefs.pauseMusic)), true, true);
		}
		pauseMusic.volume = 0;
		pauseMusic.play(false, FlxG.random.int(0, Std.int(pauseMusic.length / 2)));
		FlxG.sound.list.add(pauseMusic);

		var bg:FlxSpriteExtra = new FlxSpriteExtra().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0.00001;
		bg.scrollFactor.set();
		bg.moves = false;
		add(bg);

		wall = new FlxSprite();
		wall.frames = Paths.getSparrowAtlas('pause/wall', 'shared');
		wall.animation.addByPrefix('idle', 'wall3', 24);
		wall.animation.play('idle');
		wall.setGraphicSize(0, FlxG.height + 90);
		wall.updateHitbox();
		wall.antialiasing = ClientPrefs.globalAntialiasing;
		wall.y -= 60;
		wall.x -= 130;
		wall.x += 17;
		wall.scale.set(wall.scale.x * 1.08, wall.scale.y * 1.08);
		wall.scrollFactor.set();
		wall.moves = false;
		add(wall);

		var levelInfo:FlxText = new FlxText(20, 15, 0, "", 32);
		levelInfo.text += PlayState.SONG.song;
		levelInfo.scrollFactor.set();
		levelInfo.setFormat(Paths.font("vcr.ttf"), 32);
		levelInfo.updateHitbox();
		add(levelInfo);

		var blueballedTxt:FlxText = new FlxText(20, 15 + 32, 0, "", 32);
		blueballedTxt.text = "Blueballed: " + PlayState.deathCounter;
		blueballedTxt.scrollFactor.set();
		blueballedTxt.setFormat(Paths.font('vcr.ttf'), 32);
		blueballedTxt.updateHitbox();
		add(blueballedTxt);

		practiceText = new FlxText(20, 15 + 101, 0, "PRACTICE MODE", 32);
		practiceText.scrollFactor.set();
		practiceText.setFormat(Paths.font('vcr.ttf'), 32);
		practiceText.x = FlxG.width - (practiceText.width + 20);
		practiceText.updateHitbox();
		practiceText.visible = PlayState.instance.practiceMode;
		add(practiceText);

		if (PlayState.chartingMode)
		{
			var chartingText:FlxText = new FlxText(20, 15 + 101, 0, "CHARTING MODE", 32);
			chartingText.scrollFactor.set();
			chartingText.setFormat(Paths.font('vcr.ttf'), 32);
			chartingText.x = FlxG.width - (chartingText.width + 20);
			chartingText.y = FlxG.height - (chartingText.height + 20);
			chartingText.updateHitbox();
			add(chartingText);
		}

		blueballedTxt.alpha = 0.00001;
		levelInfo.alpha = 0.00001;

		levelInfo.x = FlxG.width - (levelInfo.width + 20);
		blueballedTxt.x = FlxG.width - (blueballedTxt.width + 20);

		FlxTween.tween(bg, {alpha: 0.6}, 0.4, {ease: FlxEase.quartInOut});
		FlxTween.tween(levelInfo, {alpha: 1, y: 20}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});
		FlxTween.tween(blueballedTxt, {alpha: 1, y: blueballedTxt.y + 5}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.5});

		grpMenuShit = new FlxTypedGroup<PauseItem>();
		visualMenuShit = new FlxTypedGroup<PauseItem>();
		add(visualMenuShit);

		regenMenu();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		addMobileNav(cameras[0], true, false, false);
		startTweens();
	}

	function startTweens():Void
	{
		wall.x -= 600;
		FlxTween.tween(wall, {x: wall.x + 600}, 0.2, {ease: FlxEase.quadOut});

		for (item in grpMenuShit.members)
		{
			if (item == null) continue;
			item.x -= 600;
			FlxTween.tween(item, {x: item.x + 600}, 0.2, {ease: FlxEase.quadOut});
		}
	}

	function hitTestPauseItem(item:PauseItem, px:Float, py:Float):Bool
	{
		if (item == null || !item.visible)
			return false;
		var ox:Float = (item.isIdle && item.idleOffset != null) ? item.idleOffset.x : 0;
		var oy:Float = (item.isIdle && item.idleOffset != null) ? item.idleOffset.y : 0;
		var left:Float = item.x + ox;
		var top:Float = item.y + oy;
		return px >= left && px <= left + item.width && py >= top && py <= top + item.height;
	}

	override function update(elapsed:Float):Void
	{
		if (pauseMusic != null && pauseMusic.volume < 0.5)
			pauseMusic.volume += 0.01 * elapsed;

		super.update(elapsed);
		updateSkipTextStuff();

		if (touchCooldown > 0)
			touchCooldown -= elapsed;

		if (touchCooldown <= 0 && controls.BACK)
		{
			close();
			return;
		}

		var upP = controls.UI_UP_P;
		var downP = controls.UI_DOWN_P;
		var accepted = controls.ACCEPT;

		if (SwipeUtil.swipeUp #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel < 0 #end)
			downP = true;
		if (SwipeUtil.swipeDown #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel > 0 #end)
			upP = true;

		var cam = (cameras != null && cameras.length > 0) ? cameras[0] : null;
		if (touchCooldown <= 0)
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
				if (grpMenuShit != null && grpMenuShit.members.length > 0)
				{
					var hitIdx:Int = -1;
					// Test currently selected item first since it renders on top (z = 1)
					if (curSelected >= 0 && curSelected < grpMenuShit.members.length
						&& hitTestPauseItem(grpMenuShit.members[curSelected], _tapLastPos.x, _tapLastPos.y))
					{
						hitIdx = curSelected;
					}
					else
					{
						for (i in 0...grpMenuShit.members.length)
						{
							if (i == curSelected)
								continue;
							if (hitTestPauseItem(grpMenuShit.members[i], _tapLastPos.x, _tapLastPos.y))
							{
								hitIdx = i;
								break;
							}
						}
					}

					if (hitIdx != -1)
					{
						if (hitIdx != curSelected)
							changeSelection(hitIdx - curSelected);
						else
							accepted = true;
					}
				}
			}
		}
		else
		{
			_trackingTap = false;
		}

		if (upP)
		{
			changeSelection(-1);
		}
		if (downP)
		{
			changeSelection(1);
		}

		var daSelected:String = menuItems[curSelected];
		switch (daSelected)
		{
			case 'Skip Time':
				if (controls.UI_LEFT_P)
				{
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
					curTime -= 1000.0;
					holdTime = 0;
				}
				if (controls.UI_RIGHT_P)
				{
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
					curTime += 1000.0;
					holdTime = 0;
				}

				if (controls.UI_LEFT || controls.UI_RIGHT)
				{
					holdTime += elapsed;
					if (holdTime > 0.5)
					{
						curTime += 45000.0 * elapsed * (controls.UI_LEFT ? -1 : 1);
					}

					if (curTime >= FlxG.sound.music.length) curTime -= FlxG.sound.music.length;
					else if (curTime < 0) curTime += FlxG.sound.music.length;
					updateSkipTimeText();
				}
		}

		if (accepted)
		{
			switch (daSelected)
			{
				case 'Resume':
					close();
				case 'Change Difficulty':
					regenMenu();
				case 'Practice Mode':
					PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
					PlayState.changedDifficulty = true;
					practiceText.visible = PlayState.instance.practiceMode;
				case 'Restart':
					restartSong();
				case 'Leave Charting Mode':
					restartSong();
					PlayState.chartingMode = false;
				case 'Skip Time':
					if (curTime < Conductor.songPosition)
					{
						PlayState.startOnTime = curTime;
						restartSong(true);
					}
					else
					{
						if (curTime != Conductor.songPosition)
						{
							PlayState.instance.clearNotesBefore(curTime);
							PlayState.instance.setSongTime(curTime);
						}
						close();
					}
				case 'End Song':
					close();
					PlayState.instance.finishSong(true);
				case 'Botplay':
					PlayState.instance.cpuControlled = !PlayState.instance.cpuControlled;
					PlayState.changedDifficulty = true;
					PlayState.instance.botplayTxt.visible = PlayState.instance.cpuControlled;
					PlayState.instance.botplayTxt.alpha = 1;
					PlayState.instance.botplaySine = 0;
				case 'Exit':
					PlayState.deathCounter = 0;
					PlayState.seenCutscene = false;
					if (PlayState.isStoryMode)
					{
						MusicBeatState.switchState(new MainMenuState());
					}
					else
					{
						MusicBeatState.switchState(new FreeplayState());
					}
					PlayState.cancelMusicFadeTween();
					FlxG.sound.playMusic(Paths.music('freakyMenu'));
					PlayState.changedDifficulty = false;
					PlayState.chartingMode = false;
			}
		}
	}

	public static function restartSong(noTrans:Bool = false):Void
	{
		PlayState.instance.paused = true;
		FlxG.sound.music.volume = 0;
		if (PlayState.instance.vocals_bf != null)
			PlayState.instance.vocals_bf.volume = 0;
		if (PlayState.instance.vocals_dad != null)
			PlayState.instance.vocals_dad.volume = 0;

		if (noTrans)
		{
			FlxTransitionableState.skipNextTransOut = true;
			FlxG.resetState();
		}
		else
		{
			MusicBeatState.resetState();
		}
	}

	override function destroy():Void
	{
		#if !mobile
		FlxG.mouse.visible = prevMouseVisible;
		#end
		pauseMusic = FlxDestroyUtil.destroy(pauseMusic);
		super.destroy();
	}

	function changeSelection(change:Int = 0):Void
	{
		curSelected += change;

		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		if (curSelected < 0)
			curSelected = menuItems.length - 1;
		if (curSelected >= menuItems.length)
			curSelected = 0;

		var bullShit:Int = 0;
		for (item in grpMenuShit.members)
		{
			if (bullShit == curSelected)
			{
				item.playAnim('selected');
				item.z = 1;
			}
			else
			{
				item.playAnim('idle');
				item.z = 0;
			}
			bullShit++;
		}

		visualMenuShit.sort(byZ, FlxSort.ASCENDING);
	}

	function regenMenu():Void
	{
		for (i in 0...grpMenuShit.members.length)
		{
			var obj = grpMenuShit.members[0];
			obj.kill();
			grpMenuShit.remove(obj, true);
			visualMenuShit.remove(obj, true);
			obj.destroy();
		}

		for (i in 0...menuItems.length)
		{
			var item:PauseItem = new PauseItem(0, (i * 140) + 70);
			item.x = 0;
			var lowerName:String = menuItems[i].toLowerCase();
			item.frames = Paths.getSparrowAtlas('pause/' + lowerName, 'shared');
			item.animation.addByPrefix('idle', lowerName + '0', 24);
			item.animation.addByPrefix('selected', lowerName + ' white', 24);
			item.playAnim('idle');
			item.scale.set(0.666, 0.666);

			switch (lowerName)
			{
				case 'botplay':
					item.scale.set(0.58, 0.58);
					item.x += 75;
					item.y += 30;
					item.idleOffset.set(0, 20);
				case 'exit':
					item.scale.set(0.58, 0.58);
					item.x += 260;
					item.y -= 20;
					item.idleOffset.set(25, 10);
				case 'restart':
					item.scale.set(0.55, 0.55);
					item.x += 45;
					item.y += 5;
					item.idleOffset.set(30, 40);
				case 'resume':
					item.x += 100;
					item.y -= 100;
					item.idleOffset.set(30, 35);
			}

			item.updateHitbox();
			item.scrollFactor.set();
			grpMenuShit.add(item);
			visualMenuShit.add(item);
		}

		curSelected = 0;
		changeSelection();
	}

	function updateSkipTextStuff():Void
	{
		if (skipTimeText == null || skipTimeTracker == null)
			return;

		skipTimeText.x = skipTimeTracker.x + skipTimeTracker.width + 60;
		skipTimeText.y = skipTimeTracker.y;
		skipTimeText.visible = (skipTimeTracker.alpha >= 1);
	}

	function updateSkipTimeText():Void
	{
		if (skipTimeText == null)
			return;
		skipTimeText.text = FlxStringUtil.formatTime(Math.max(0, Math.floor(curTime / 1000)), false)
			+ ' / '
			+ FlxStringUtil.formatTime(Math.max(0, Math.floor(FlxG.sound.music.length / 1000)), false);
	}
}
