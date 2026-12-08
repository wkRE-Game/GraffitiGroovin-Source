package options;

import Alphabet.AlphaCharacter;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import mobile.SwipeUtil;
import mobile.TouchUtil;

using StringTools;

class ControlsSubState extends MusicBeatSubstate
{
	public static var defaultKey:String = 'Reset to Default Keys';

	var curSelected:Int = 0;
	var curAlt:Bool = false;

	// Show on gamepad - Display name - Save file key - Rebind display name
	var options:Array<Dynamic> = [
		[true, 'NOTES'],
		[true, 'Left', 'note_left', 'Note Left'],
		[true, 'Down', 'note_down', 'Note Down'],
		[true, 'Up', 'note_up', 'Note Up'],
		[true, 'Right', 'note_right', 'Note Right'],
		[true, 'Dodge', 'dodge', 'Freakpunk Dodge'],
		[true],
		[true, 'UI'],
		[true, 'Left', 'ui_left', 'UI Left'],
		[true, 'Down', 'ui_down', 'UI Down'],
		[true, 'Up', 'ui_up', 'UI Up'],
		[true, 'Right', 'ui_right', 'UI Right'],
		[true],
		[true, 'Reset', 'reset', 'Reset'],
		[true, 'Accept', 'accept', 'Accept'],
		[true, 'Back', 'back', 'Back'],
		[true, 'Pause', 'pause', 'Pause'],
		[false],
		[false, 'VOLUME'],
		[false, 'Mute', 'volume_mute', 'Volume Mute'],
		[false, 'Up', 'volume_up', 'Volume Up'],
		[false, 'Down', 'volume_down', 'Volume Down'],
		[false],
		[false, 'DEBUG'],
		[false, 'Key 1', 'debug_1', 'Debug Key #1'],
		[false, 'Key 2', 'debug_2', 'Debug Key #2']
	];

	var curOptions:Array<Int>;
	var curOptionsValid:Array<Int>;

	var grpDisplay:FlxTypedGroup<Alphabet>;
	var grpBlacks:FlxTypedGroup<AttachedSprite>;
	var grpOptions:FlxTypedGroup<Alphabet>;
	var grpBinds:FlxTypedGroup<Alphabet>;
	var selectSpr:AttachedSprite;

	var gamepadColor:Int = 0xFFfd7194;
	var keyboardColor:Int = 0xFF7192fd;
	var onKeyboardMode:Bool = true;

	var controllerSpr:FlxSprite;
	var lastID:Int = 0;

	var binding:Bool = false;
	var holdingEsc:Float = 0;
	var bindingBlack:FlxSprite;
	var bindingText:Alphabet;
	var bindingText2:Alphabet;
	var bindingText3:Alphabet;

	var timeForMoving:Float = 0.1;

	public function new()
	{
		super();

		options.push([true]);
		options.push([true]);
		options.push([true, defaultKey]);

		grpDisplay = new FlxTypedGroup<Alphabet>();
		add(grpDisplay);
		grpOptions = new FlxTypedGroup<Alphabet>();
		add(grpOptions);
		grpBlacks = new FlxTypedGroup<AttachedSprite>();
		add(grpBlacks);

		selectSpr = new AttachedSprite();
		selectSpr.makeGraphic(250, 78, FlxColor.BLACK);
		selectSpr.copyAlpha = false;
		selectSpr.alpha = 0.75;
		add(selectSpr);

		grpBinds = new FlxTypedGroup<Alphabet>();
		add(grpBinds);

		controllerSpr = new FlxSprite(50, 70).loadGraphic(Paths.image('controllertype'), true, 82, 60);
		controllerSpr.antialiasing = ClientPrefs.globalAntialiasing;
		controllerSpr.animation.add('keyboard', [0], 1, false);
		controllerSpr.animation.add('gamepad', [1], 1, false);
		add(controllerSpr);

		var text:FlxText = new FlxText(50, 50, 82, 'CTRL', 16);
		text.alignment = CENTER;
		add(text);

		createTexts();
		#if !mobile
		FlxG.mouse.visible = true;
		#end
		addMobileNav(null, true, false, false);
	}

	function createTexts():Void
	{
		curOptions = [];
		curOptionsValid = [];
		grpDisplay.forEachAlive(function(text:Alphabet) text.destroy());
		grpBlacks.forEachAlive(function(black:AttachedSprite) black.destroy());
		grpOptions.forEachAlive(function(text:Alphabet) text.destroy());
		grpBinds.forEachAlive(function(text:Alphabet) text.destroy());
		grpDisplay.clear();
		grpBlacks.clear();
		grpOptions.clear();
		grpBinds.clear();

		var myID:Int = 0;
		for (i in 0...options.length)
		{
			var option:Array<Dynamic> = options[i];
			if (option[0] || onKeyboardMode)
			{
				if (option.length > 1)
				{
					var isCentered:Bool = (option.length < 3);
					var isDefaultKey:Bool = (option[1] == defaultKey);
					var isDisplayKey:Bool = (isCentered && !isDefaultKey);

					var text:Alphabet = new Alphabet(0, 0, option[1], !isDisplayKey);
					text.isMenuItem = true;
					text.forceX = text.x = 200;
					text.yMult = 60;
					text.targetY = myID;

					if (isDisplayKey)
					{
						grpDisplay.add(text);
					}
					else
					{
						grpOptions.add(text);
						curOptions.push(i);
						curOptionsValid.push(myID);
					}

					text.ID = myID;
					lastID = myID;

					if (isCentered)
					{
						addCenteredText(text, option, myID);
					}
					else
					{
						addKeyText(text, option, myID);
					}

					text.snap();
					text.y += FlxG.height * 2;
				}
				myID++;
			}
		}

		updateText();
	}

	function addCenteredText(text:Alphabet, option:Array<Dynamic>, id:Int):Void
	{
		text.screenCenter(X);
		text.forceX = text.x;
		text.yAdd -= 55;
	}

	function addKeyText(text:Alphabet, option:Array<Dynamic>, id:Int):Void
	{
		for (n in 0...2)
		{
			var textX:Float = 350 + n * 300;
			var key:String = null;
			if (onKeyboardMode)
			{
				var savKey:Array<FlxKey> = ClientPrefs.keyBinds.get(option[2]);
				key = InputFormatter.getKeyName((savKey != null && n < savKey.length) ? savKey[n] : NONE);
			}
			else
			{
				var savKey:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get(option[2]);
				key = InputFormatter.getGamepadName((savKey != null && n < savKey.length) ? savKey[n] : NONE);
			}

			var attach:Alphabet = new Alphabet(0, 248, key, false);
			attach.isMenuItem = true;
			attach.forceX = attach.x = textX + 210;
			attach.yMult = 60;
			attach.yAdd = -45;
			attach.targetY = text.targetY;
			attach.ID = Math.floor(grpBinds.length / 2);
			attach.snap();
			attach.y += FlxG.height * 2;
			grpBinds.add(attach);

			playstationCheck(attach);
			setTextScaleX(attach, attach.width > 0 ? Math.min(1, 230 / attach.width) : 1);

			var black:AttachedSprite = new AttachedSprite();
			black.makeGraphic(250, 78, FlxColor.BLACK);
			black.alphaMult = 0.4;
			black.sprTracker = text;
			black.yAdd = -6;
			black.xAdd = textX;
			grpBlacks.add(black);
		}
	}

	function playstationCheck(alpha:Alphabet):Void
	{
		if (onKeyboardMode)
			return;

		var gamepad:FlxGamepad = FlxG.gamepads.lastActive;
		var model = gamepad != null ? gamepad.detectedModel : UNKNOWN;
		var letter:AlphaCharacter = alpha.lettersArray.length > 0 ? alpha.lettersArray[0] : null;
		if (model == PS4 && letter != null && (alpha.text == '[' || alpha.text == ']'))
		{
			letter.frames = Paths.getSparrowAtlas('alphabet_playstation');
			letter.animation.addByPrefix('anim', alpha.text + ' instance', 24);
			letter.animation.play('anim', true);
			letter.updateHitbox();
			letter.offset.x += 4;
			letter.offset.y -= 5;
		}
	}

	function setTextScaleX(text:Alphabet, scale:Float):Void
	{
		text.scale.x = scale;
		for (letter in text.lettersArray)
		{
			if (letter != null)
			{
				letter.x -= (letter.x - text.x) * (1 - scale);
			}
		}
	}

	function updateBind(num:Int, text:String):Void
	{
		var bind:Alphabet = grpBinds.members[num];
		if (bind == null)
			return;

		var attach:Alphabet = new Alphabet(0, 248, text, false);
		attach.isMenuItem = true;
		attach.yMult = 60;
		attach.targetY = bind.targetY;
		attach.ID = bind.ID;
		attach.forceX = attach.x = bind.x;
		attach.y = bind.y;
		attach.yAdd = -45;
		playstationCheck(attach);
		setTextScaleX(attach, attach.width > 0 ? Math.min(1, 230 / attach.width) : 1);

		bind.kill();
		grpBinds.remove(bind, true);
		grpBinds.insert(num, attach);
		bind.destroy();
	}

	override function update(elapsed:Float):Void
	{
		if (timeForMoving > 0)
		{
			timeForMoving = Math.max(0, timeForMoving - elapsed);
			super.update(elapsed);
			return;
		}

		if (!binding)
		{
			if (FlxG.keys.justPressed.ESCAPE || FlxG.gamepads.anyJustPressed(B) || controls.BACK)
			{
				ClientPrefs.reloadVolumeKeys();
				close();
				return;
			}

			if (FlxG.keys.justPressed.CONTROL || FlxG.gamepads.anyJustPressed(LEFT_SHOULDER) || FlxG.gamepads.anyJustPressed(RIGHT_SHOULDER)
				|| (controllerSpr != null && (mobileNav == null || !mobileNav.overlapsAnyControl()) && TouchUtil.pressAction(controllerSpr)))
			{
				swapMode();
			}

			if (FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.RIGHT
				|| FlxG.gamepads.anyJustPressed(DPAD_LEFT) || FlxG.gamepads.anyJustPressed(DPAD_RIGHT)
				|| FlxG.gamepads.anyJustPressed(LEFT_STICK_DIGITAL_LEFT) || FlxG.gamepads.anyJustPressed(LEFT_STICK_DIGITAL_RIGHT)
				|| SwipeUtil.swipeLeft || SwipeUtil.swipeRight)
			{
				updateAlt(true);
			}

			if (FlxG.keys.justPressed.UP || FlxG.gamepads.anyJustPressed(DPAD_UP) || FlxG.gamepads.anyJustPressed(LEFT_STICK_DIGITAL_UP)
				|| SwipeUtil.swipeDown #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel > 0 #end)
			{
				updateText(-1);
			}
			else if (FlxG.keys.justPressed.DOWN || FlxG.gamepads.anyJustPressed(DPAD_DOWN) || FlxG.gamepads.anyJustPressed(LEFT_STICK_DIGITAL_DOWN)
				|| SwipeUtil.swipeUp #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel < 0 #end)
			{
				updateText(1);
			}

			if (FlxG.keys.justPressed.ENTER || FlxG.gamepads.anyJustPressed(START) || FlxG.gamepads.anyJustPressed(A))
			{
				if (options[curOptions[curSelected]][1] != defaultKey)
				{
					bindingBlack = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
					bindingBlack.scale.set(FlxG.width, FlxG.height);
					bindingBlack.updateHitbox();
					bindingBlack.alpha = 0;
					FlxTween.tween(bindingBlack, {alpha: 0.6}, 0.35, {ease: FlxEase.linear});
					add(bindingBlack);

					bindingText = new Alphabet(0, 160, "Rebinding " + options[curOptions[curSelected]][3], false);
					bindingText.screenCenter(X);
					add(bindingText);

					bindingText2 = new Alphabet(0, 340, "Hold ESC to Cancel", true);
					bindingText2.screenCenter(X);
					add(bindingText2);

					bindingText3 = new Alphabet(0, 400, "Hold Backspace to Delete", true);
					bindingText3.screenCenter(X);
					add(bindingText3);

					binding = true;
					holdingEsc = 0;
					ClientPrefs.toggleVolumeKeys(false);
					FlxG.sound.play(Paths.sound('scrollMenu'));
				}
				else
				{
					// Reset to Default
					ClientPrefs.resetKeys(!onKeyboardMode);
					ClientPrefs.reloadVolumeKeys();
					var lastSel:Int = curSelected;
					createTexts();
					curSelected = lastSel;
					updateText();
					FlxG.sound.play(Paths.sound('cancelMenu'));
				}
			}
		}
		else
		{
			if ((mobileNav != null && mobileNav.backJustPressed) || TouchUtil.backJustPressed())
			{
				FlxG.sound.play(Paths.sound('cancelMenu'));
				closeBinding();
				super.update(elapsed);
				return;
			}

			var altNum:Int = curAlt ? 1 : 0;
			var curOption:Array<Dynamic> = options[curOptions[curSelected]];
			if (FlxG.keys.pressed.ESCAPE || FlxG.gamepads.anyPressed(B))
			{
				holdingEsc += elapsed;
				if (holdingEsc > 0.5)
				{
					FlxG.sound.play(Paths.sound('cancelMenu'));
					closeBinding();
				}
			}
			else if (FlxG.keys.pressed.BACKSPACE || FlxG.gamepads.anyPressed(BACK))
			{
				holdingEsc += elapsed;
				if (holdingEsc > 0.5)
				{
					if (onKeyboardMode)
					{
						var keysArray:Array<FlxKey> = ClientPrefs.keyBinds.get(curOption[2]);
						while (keysArray.length <= altNum)
							keysArray.push(NONE);
						keysArray[altNum] = NONE;
					}
					else
					{
						var keysArray:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get(curOption[2]);
						while (keysArray.length <= altNum)
							keysArray.push(NONE);
						keysArray[altNum] = NONE;
					}
					ClientPrefs.clearInvalidKeys(curOption[2]);

					var optionIdx:Int = Math.floor(curSelected * 2);
					if (onKeyboardMode)
					{
						var savKey:Array<FlxKey> = ClientPrefs.keyBinds.get(curOption[2]);
						updateBind(optionIdx, InputFormatter.getKeyName(savKey != null && savKey.length > 0 ? savKey[0] : NONE));
						updateBind(optionIdx + 1, InputFormatter.getKeyName(savKey != null && savKey.length > 1 ? savKey[1] : NONE));
					}
					else
					{
						var savKey:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get(curOption[2]);
						updateBind(optionIdx, InputFormatter.getGamepadName(savKey != null && savKey.length > 0 ? savKey[0] : NONE));
						updateBind(optionIdx + 1, InputFormatter.getGamepadName(savKey != null && savKey.length > 1 ? savKey[1] : NONE));
					}
					FlxG.sound.play(Paths.sound('cancelMenu'));
					closeBinding();
				}
			}
			else
			{
				holdingEsc = 0;
				var changed:Bool = false;
				var curKeys:Array<FlxKey> = ClientPrefs.keyBinds.get(curOption[2]);
				var curButtons:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get(curOption[2]);

				if (onKeyboardMode)
				{
					if (FlxG.keys.justPressed.ANY || FlxG.keys.justReleased.ANY)
					{
						var keyPressed:Int = FlxG.keys.firstJustPressed();
						var keyReleased:Int = FlxG.keys.firstJustReleased();
						if (keyPressed > -1 && keyPressed != FlxKey.ESCAPE && keyPressed != FlxKey.BACKSPACE)
						{
							while (curKeys.length < 2)
								curKeys.push(NONE);
							curKeys[altNum] = keyPressed;
							changed = true;
						}
						else if (keyReleased > -1 && (keyReleased == FlxKey.ESCAPE || keyReleased == FlxKey.BACKSPACE))
						{
							while (curKeys.length < 2)
								curKeys.push(NONE);
							curKeys[altNum] = keyReleased;
							changed = true;
						}
					}
				}
				else if (FlxG.gamepads.anyJustPressed(ANY) || FlxG.gamepads.anyJustPressed(LEFT_TRIGGER) || FlxG.gamepads.anyJustPressed(RIGHT_TRIGGER)
					|| FlxG.gamepads.anyJustReleased(ANY))
				{
					var keyPressed:FlxGamepadInputID = NONE;
					var keyReleased:FlxGamepadInputID = NONE;
					if (FlxG.gamepads.anyJustPressed(LEFT_TRIGGER))
						keyPressed = LEFT_TRIGGER;
					else if (FlxG.gamepads.anyJustPressed(RIGHT_TRIGGER))
						keyPressed = RIGHT_TRIGGER;
					else
					{
						for (i in 0...FlxG.gamepads.numActiveGamepads)
						{
							var gamepad:FlxGamepad = FlxG.gamepads.getByID(i);
							if (gamepad != null)
							{
								keyPressed = gamepad.firstJustPressedID();
								keyReleased = gamepad.firstJustReleasedID();
								if (keyPressed != NONE || keyReleased != NONE)
									break;
							}
						}
					}

					if (keyPressed != NONE && keyPressed != FlxGamepadInputID.BACK && keyPressed != FlxGamepadInputID.B)
					{
						while (curButtons.length < 2)
							curButtons.push(NONE);
						curButtons[altNum] = keyPressed;
						changed = true;
					}
					else if (keyReleased != NONE && (keyReleased == FlxGamepadInputID.BACK || keyReleased == FlxGamepadInputID.B))
					{
						while (curButtons.length < 2)
							curButtons.push(NONE);
						curButtons[altNum] = keyReleased;
						changed = true;
					}
				}

				if (changed)
				{
					if (onKeyboardMode)
					{
						if (curKeys.length > 1 && curKeys[altNum] == curKeys[1 - altNum])
							curKeys[1 - altNum] = NONE;
					}
					else
					{
						if (curButtons.length > 1 && curButtons[altNum] == curButtons[1 - altNum])
							curButtons[1 - altNum] = NONE;
					}

					var option:String = options[curOptions[curSelected]][2];
					ClientPrefs.clearInvalidKeys(option);

					for (n in 0...2)
					{
						var key:String = null;
						if (onKeyboardMode)
						{
							var savKey:Array<FlxKey> = ClientPrefs.keyBinds.get(option);
							key = InputFormatter.getKeyName((savKey != null && n < savKey.length) ? savKey[n] : NONE);
						}
						else
						{
							var savKey:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get(option);
							key = InputFormatter.getGamepadName((savKey != null && n < savKey.length) ? savKey[n] : NONE);
						}
						updateBind(Math.floor(curSelected * 2) + n, key);
					}
					FlxG.sound.play(Paths.sound('confirmMenu'));
					closeBinding();
				}
			}
		}

		super.update(elapsed);
	}

	function closeBinding():Void
	{
		binding = false;
		if (bindingBlack != null)
		{
			remove(bindingBlack, true);
			bindingBlack.destroy();
			bindingBlack = null;
		}
		if (bindingText != null)
		{
			remove(bindingText, true);
			bindingText.destroy();
			bindingText = null;
		}
		if (bindingText2 != null)
		{
			remove(bindingText2, true);
			bindingText2.destroy();
			bindingText2 = null;
		}
		if (bindingText3 != null)
		{
			remove(bindingText3, true);
			bindingText3.destroy();
			bindingText3 = null;
		}
		ClientPrefs.reloadVolumeKeys();
	}

	function updateText(?move:Int = 0):Void
	{
		if (move != 0)
		{
			curSelected += move;
			if (curSelected < 0)
				curSelected = curOptions.length - 1;
			else if (curSelected >= curOptions.length)
				curSelected = 0;
		}

		var num:Int = curOptionsValid[curSelected];
		var addNum:Int = 0;
		if (num < 3)
			addNum = 3 - num;
		else if (num > lastID - 4)
			addNum = (lastID - 4) - num;

		grpDisplay.forEachAlive(function(item:Alphabet)
		{
			item.targetY = item.ID - num - addNum;
		});

		grpOptions.forEachAlive(function(item:Alphabet)
		{
			item.targetY = item.ID - num - addNum;
			item.alpha = (item.ID - num == 0) ? 1 : 0.6;
		});

		grpBinds.forEachAlive(function(item:Alphabet)
		{
			var parent:Alphabet = grpOptions.members[item.ID];
			item.targetY = parent.targetY;
			item.alpha = parent.alpha;
		});

		updateAlt();
		FlxG.sound.play(Paths.sound('scrollMenu'));
	}

	function swapMode():Void
	{
		onKeyboardMode = !onKeyboardMode;

		curSelected = 0;
		curAlt = false;
		controllerSpr.animation.play(onKeyboardMode ? 'keyboard' : 'gamepad');
		createTexts();
	}

	function updateAlt(?doSwap:Bool = false):Void
	{
		if (doSwap)
		{
			curAlt = !curAlt;
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}
		selectSpr.sprTracker = grpBlacks.members[Math.floor(curSelected * 2) + (curAlt ? 1 : 0)];
		selectSpr.visible = (selectSpr.sprTracker != null);
	}
}
