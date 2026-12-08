package;

import flixel.FlxG;
import flixel.util.FlxSave;
import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.graphics.FlxGraphic;
import Controls;

class ClientPrefs
{
	public static var downScroll:Bool = false;
	public static var middleScroll:Bool = false;
	public static var opponentStrums:Bool = true;
	public static var showFPS:Bool = true;
	public static var flashing:Bool = true;
	public static var globalAntialiasing:Bool = true;
	public static var noteSplashes:Bool = true;
	public static var lowQuality:Bool = false;
	public static var shaders:Bool = true;
	public static var bloom:Bool = true;
	public static var snow:Bool = true;
	public static var framerate:Int = 60;
	public static var cursing:Bool = true;
	public static var violence:Bool = true;
	public static var camZooms:Bool = true;
	public static var hideHud:Bool = false;
	public static var noteOffset:Int = 0;
	public static var arrowHSV:Array<Array<Int>> = [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]];
	public static var imagesPersist:Bool = false;
	public static var ghostTapping:Bool = true;
	public static var timeBarType:String = 'Time Left';
	public static var scoreZoom:Bool = true;
	public static var noReset:Bool = false;
	public static var cutscenes:Bool = true;
	public static var healthBarAlpha:Float = 1;
	public static var controllerMode:Bool = false;
	public static var hitsoundVolume:Float = 0;
	public static var pauseMusic:String = 'Tea Time';
	public static var cacheOnGPU:Bool = #if mobile true #else false #end;

	// Mobile & Touch Controls
	public static var mobileControls:Bool = #if mobile true #else false #end;
	public static var mobileControlLayout:String = 'Official'; // 'Official' | 'Hitbox'
	public static var hitboxDodgePos:String = 'Bottom';        // 'Bottom' | 'Top'
	public static var hitboxStyle:String = 'Gradient';         // 'Gradient' | 'No Gradient' | 'No Gradient (Old)' | 'Hidden'
	public static var controlsAlpha:Float = 0.6;               // 0.1 .. 1.0
	public static var dynamicColors:Bool = true;
	public static var dodgeButtonMode:String = 'Auto';         // 'Auto' | 'Always'
	public static var wideScreen:Bool = false;                 // #if mobile scale mode
	public static var screensaver:Bool = false;                // #if mobile allowScreenTimeout

	public static inline function isOfficialLayout():Bool
	{
		return mobileControls && mobileControlLayout == 'Official';
	}

	public static inline function effectiveDownScroll():Bool
	{
		return downScroll || isOfficialLayout();
	}

	public static var gameplaySettings:Map<String, Dynamic> = [
		'scrollspeed' => 1.0,
		'scrolltype' => 'multiplicative',
		'songspeed' => 1.0,
		'healthgain' => 1.0,
		'healthloss' => 1.0,
		'instakill' => false,
		'practice' => false,
		'botplay' => false,
		'opponentplay' => false
	];

	public static var comboOffset:Array<Int> = [0, 0, 0, 0];
	public static var ratingOffset:Int = 0;
	public static var sickWindow:Int = 45;
	public static var goodWindow:Int = 90;
	public static var badWindow:Int = 135;
	public static var safeFrames:Float = 10;

	public static var keyBinds:Map<String, Array<FlxKey>> = [
		'note_left' => [A, LEFT],
		'note_down' => [S, DOWN],
		'note_up' => [W, UP],
		'note_right' => [D, RIGHT],
		'dodge' => [SPACE, NONE],

		'ui_left' => [A, LEFT],
		'ui_down' => [S, DOWN],
		'ui_up' => [W, UP],
		'ui_right' => [D, RIGHT],

		'accept' => [SPACE, ENTER],
		'back' => [BACKSPACE, ESCAPE],
		'pause' => [ENTER, ESCAPE],
		'reset' => [R, NONE],

		'volume_mute' => [ZERO, NONE],
		'volume_up' => [NUMPADPLUS, PLUS],
		'volume_down' => [NUMPADMINUS, MINUS],

		'debug_1' => [SEVEN, NONE],
		'debug_2' => [EIGHT, NONE]
	];

	public static var gamepadBinds:Map<String, Array<FlxGamepadInputID>> = [
		'note_left' => [DPAD_LEFT, X],
		'note_down' => [DPAD_DOWN, A],
		'note_up' => [DPAD_UP, Y],
		'note_right' => [DPAD_RIGHT, B],
		'dodge' => [LEFT_SHOULDER, RIGHT_SHOULDER],

		'ui_left' => [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'ui_down' => [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'ui_up' => [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'ui_right' => [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],

		'accept' => [A, START],
		'back' => [B, BACK],
		'pause' => [START, NONE],
		'reset' => [BACK, NONE]
	];

	public static var defaultKeys:Map<String, Array<FlxKey>> = null;
	public static var defaultButtons:Map<String, Array<FlxGamepadInputID>> = null;

	public static var _varList:Array<String> = [
		'downScroll',
		'middleScroll',
		'opponentStrums',
		'showFPS',
		'flashing',
		'globalAntialiasing',
		'noteSplashes',
		'lowQuality',
		'shaders',
		'bloom',
		'snow',
		'framerate',
		'camZooms',
		'hideHud',
		'noteOffset',
		'arrowHSV',
		'ghostTapping',
		'timeBarType',
		'scoreZoom',
		'noReset',
		'cutscenes',
		'healthBarAlpha',
		'comboOffset',
		'ratingOffset',
		'sickWindow',
		'goodWindow',
		'badWindow',
		'safeFrames',
		'cacheOnGPU',
		'hitsoundVolume',
		'pauseMusic',
		'mobileControls',
		'mobileControlLayout',
		'hitboxDodgePos',
		'hitboxStyle',
		'controlsAlpha',
		'dynamicColors',
		'dodgeButtonMode',
		'wideScreen',
		'screensaver'
	];

	public static function loadDefaultKeys()
	{
		defaultKeys = keyBinds.copy();
		defaultButtons = gamepadBinds.copy();
	}

	public static function resetKeys(?controller:Null<Bool> = null)
	{
		if (controller != true)
		{
			for (key in keyBinds.keys())
			{
				if (defaultKeys != null && defaultKeys.exists(key))
					keyBinds.set(key, defaultKeys.get(key).copy());
			}
		}
		if (controller != false)
		{
			for (button in gamepadBinds.keys())
			{
				if (defaultButtons != null && defaultButtons.exists(button))
					gamepadBinds.set(button, defaultButtons.get(button).copy());
			}
		}
	}

	public static function clearInvalidKeys(key:String)
	{
		var keyBind:Array<FlxKey> = keyBinds.get(key);
		var gamepadBind:Array<FlxGamepadInputID> = gamepadBinds.get(key);
		while (keyBind != null && keyBind.contains(NONE))
			keyBind.remove(NONE);
		while (gamepadBind != null && gamepadBind.contains(NONE))
			gamepadBind.remove(NONE);
	}

	public static function saveSettings()
	{
		for (name in _varList)
		{
			Reflect.setField(FlxG.save.data, name, Reflect.field(ClientPrefs, name));
		}

		FlxG.save.data.imagesPersist = imagesPersist;
		FlxG.save.data.achievementsMap = Achievements.achievementsMap;
		FlxG.save.data.henchmenDeath = Achievements.henchmenDeath;
		FlxG.save.data.gameplaySettings = gameplaySettings;
		FlxG.save.data.controllerMode = controllerMode;

		FlxG.save.flush();

		// Placing controls in a separate save so they can be deleted without clearing scores
		var save:FlxSave = new FlxSave();
		save.bind('controls_v3', CoolUtil.getSavePath());
		save.data.keyboard = keyBinds;
		save.data.gamepad = gamepadBinds;
		save.flush();
		FlxG.log.add("Settings saved!");
	}

	public static function loadPrefs()
	{
		if (defaultKeys == null)
			loadDefaultKeys();

		for (name in _varList)
		{
			var savedVal:Dynamic = Reflect.field(FlxG.save.data, name);
			if (savedVal != null)
			{
				Reflect.setField(ClientPrefs, name, savedVal);
			}
		}

		if (Main.fpsVar != null)
		{
			Main.fpsVar.visible = showFPS;
		}

		#if mobile
		lime.system.System.allowScreenTimeout = !screensaver;
		FlxG.scaleMode = new mobile.MobileScaleMode();
		#end

		if (framerate > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = framerate;
			FlxG.drawFramerate = framerate;
		}
		else
		{
			FlxG.drawFramerate = framerate;
			FlxG.updateFramerate = framerate;
		}

		if (FlxG.save.data.controllerMode != null)
		{
			controllerMode = FlxG.save.data.controllerMode;
		}

		if (FlxG.save.data.gameplaySettings != null)
		{
			var savedMap:Map<String, Dynamic> = FlxG.save.data.gameplaySettings;
			for (name => value in savedMap)
			{
				gameplaySettings.set(name, value);
			}
		}

		// flixel automatically saves your volume!
		if (FlxG.save.data.volume != null)
		{
			FlxG.sound.volume = FlxG.save.data.volume;
		}
		if (FlxG.save.data.mute != null)
		{
			FlxG.sound.muted = FlxG.save.data.mute;
		}

		var save:FlxSave = new FlxSave();
		save.bind('controls_v3', CoolUtil.getSavePath());
		if (save != null)
		{
			if (save.data.keyboard != null)
			{
				var loadedControls:Map<String, Array<FlxKey>> = save.data.keyboard;
				for (control => keys in loadedControls)
				{
					if (keyBinds.exists(control))
						keyBinds.set(control, keys);
				}
			}
			if (save.data.gamepad != null)
			{
				var loadedControls:Map<String, Array<FlxGamepadInputID>> = save.data.gamepad;
				for (control => keys in loadedControls)
				{
					if (gamepadBinds.exists(control))
						gamepadBinds.set(control, keys);
				}
			}
			reloadVolumeKeys();
		}
	}

	inline public static function getGameplaySetting(name:String, defaultValue:Dynamic):Dynamic
	{
		return (gameplaySettings.exists(name) ? gameplaySettings.get(name) : defaultValue);
	}

	public static function reloadVolumeKeys()
	{
		TitleState.muteKeys = copyKey(keyBinds.get('volume_mute'));
		TitleState.volumeDownKeys = copyKey(keyBinds.get('volume_down'));
		TitleState.volumeUpKeys = copyKey(keyBinds.get('volume_up'));
		toggleVolumeKeys(true);
	}

	public static function toggleVolumeKeys(?turnOn:Bool = true)
	{
		FlxG.sound.muteKeys = turnOn ? TitleState.muteKeys : [];
		FlxG.sound.volumeDownKeys = turnOn ? TitleState.volumeDownKeys : [];
		FlxG.sound.volumeUpKeys = turnOn ? TitleState.volumeUpKeys : [];
	}

	// Compatibility alias for stock 0.5.2h callers
	public static function reloadControls()
	{
		reloadVolumeKeys();
	}

	public static function copyKey(arrayToCopy:Array<FlxKey>):Array<FlxKey>
	{
		if (arrayToCopy == null)
			return [];
		var copiedArray:Array<FlxKey> = arrayToCopy.copy();
		var i:Int = 0;
		var len:Int = copiedArray.length;

		while (i < len)
		{
			if (copiedArray[i] == NONE)
			{
				copiedArray.remove(NONE);
				--i;
			}
			i++;
			len = copiedArray.length;
		}
		return copiedArray;
	}
}
