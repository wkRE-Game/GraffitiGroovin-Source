package options;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.group.FlxGroup.FlxTypedGroup;

using StringTools;

class OptionsState extends MusicBeatState
{
	var options:Array<String> = ['Note Colors', 'Controls', 'Adjust Delay', 'Graphics', 'Visuals and UI', 'Gameplay', 'Mobile and Touch'];
	private var grpOptions:FlxTypedGroup<Alphabet>;
	private static var curSelected:Int = 0;

	var selectorLeft:Alphabet;
	var selectorRight:Alphabet;
	var ooooo:OoooYouLikeMen;
	var _touchCooldown:Float = 0.15;

	function openSelectedSubstate(label:String):Void
	{
		switch (label)
		{
			case 'Note Colors':
				openSubState(new options.NotesSubState());
			case 'Controls':
				openSubState(new options.ControlsSubState());
			case 'Graphics':
				openSubState(new options.GraphicsSettingsSubState());
			case 'Visuals and UI':
				openSubState(new options.VisualsUISubState());
			case 'Gameplay':
				openSubState(new options.GameplaySettingsSubState());
			case 'Mobile and Touch' | 'Mobile & Touch':
				openSubState(new options.MobileOptionsSubState());
			case 'Adjust Delay':
				LoadingState.loadAndSwitchState(new options.NoteOffsetState());
		}
	}

	override function create():Void
	{
		#if desktop
		DiscordClient.changePresence("Options Menu", null);
		#end

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('mmbg'));
		bg.setGraphicSize(Std.int(bg.width * 0.72));
		bg.updateHitbox();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		bg.color = 0xFF888888;
		bg.active = false;
		add(bg);
		bg.screenCenter();

		ooooo = new OoooYouLikeMen();
		add(ooooo);
		ooooo.active = false;

		var bars:FlxSprite = new FlxSprite().loadGraphic(Paths.image('mmbars'));
		bars.setGraphicSize(Std.int(bars.width * 0.68));
		bars.updateHitbox();
		bars.screenCenter();
		bars.active = false;
		bars.antialiasing = ClientPrefs.globalAntialiasing;
		add(bars);

		grpOptions = new FlxTypedGroup<Alphabet>();
		add(grpOptions);

		#if !mobile
		FlxG.mouse.visible = true;
		#end

		for (i in 0...options.length)
		{
			var optionText:Alphabet = new Alphabet(0, 0, options[i], true, false);
			optionText.screenCenter();
			optionText.y += (92 * (i - ((options.length - 1) / 2.0)));
			grpOptions.add(optionText);
		}

		selectorLeft = new Alphabet(0, 0, '>', true, false);
		add(selectorLeft);
		selectorRight = new Alphabet(0, 0, '<', true, false);
		add(selectorRight);

		addMobileNav(null, true, false, false);
		_touchCooldown = 0.15;

		changeSelection();
		ClientPrefs.saveSettings();

		super.create();
	}

	override function openSubState(SubState:FlxSubState):Void
	{
		if (!Std.isOfType(SubState, CustomFadeTransition))
		{
			selectorLeft.visible = selectorRight.visible = grpOptions.visible = false;
			if (mobileNav != null)
				mobileNav.visible = false;
		}
		super.openSubState(SubState);
	}

	override function closeSubState():Void
	{
		super.closeSubState();
		ClientPrefs.saveSettings();
		selectorLeft.visible = selectorRight.visible = grpOptions.visible = true;
		if (mobileNav != null)
			mobileNav.visible = true;
		_touchCooldown = 0.15;
		#if !mobile
		FlxG.mouse.visible = true;
		#end
	}

	override function tryUpdate(elapsed:Float):Void
	{
		if (ooooo != null)
		{
			ooooo.update(elapsed);
		}
		super.tryUpdate(elapsed);
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (_touchCooldown > 0)
			_touchCooldown -= elapsed;

		var upPressed:Bool = controls.UI_UP_P || mobile.SwipeUtil.swipeDown #if !mobile || (FlxG.mouse != null && FlxG.mouse.wheel > 0) #end;
		var downPressed:Bool = controls.UI_DOWN_P || mobile.SwipeUtil.swipeUp #if !mobile || (FlxG.mouse != null && FlxG.mouse.wheel < 0) #end;

		if (upPressed)
		{
			changeSelection(-1);
		}
		if (downPressed)
		{
			changeSelection(1);
		}

		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(new MainMenuState());
			return;
		}

		if (controls.ACCEPT)
		{
			openSelectedSubstate(options[curSelected]);
			return;
		}

		// Touch & mouse click selection: tap unselected -> select, tap selected -> open
		if (_touchCooldown <= 0 && (mobileNav == null || !mobileNav.overlapsAnyControl()))
		{
			for (i in 0...grpOptions.members.length)
			{
				var item:Alphabet = grpOptions.members[i];
				if (item != null && mobile.TouchUtil.pressAction(item))
				{
					if (i != curSelected)
						changeSelection(i - curSelected);
					else
						openSelectedSubstate(options[curSelected]);
					break;
				}
			}
		}
	}

	function changeSelection(change:Int = 0):Void
	{
		curSelected += change;
		if (curSelected < 0)
			curSelected = options.length - 1;
		if (curSelected >= options.length)
			curSelected = 0;

		var bullShit:Int = 0;

		for (item in grpOptions.members)
		{
			item.targetY = bullShit - curSelected;
			bullShit++;

			item.alpha = 0.6;
			if (item.targetY == 0)
			{
				item.alpha = 1;
				selectorLeft.x = item.x - 63;
				selectorLeft.y = item.y;
				selectorRight.x = item.x + item.width + 15;
				selectorRight.y = item.y;
			}
		}
		FlxG.sound.play(Paths.sound('scrollMenu'));
	}
}
