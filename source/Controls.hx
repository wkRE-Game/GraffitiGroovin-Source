package;

import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadButton;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;

using StringTools;

enum abstract Action(String) to String from String
{
	var UI_UP = "ui_up";
	var UI_LEFT = "ui_left";
	var UI_RIGHT = "ui_right";
	var UI_DOWN = "ui_down";
	var UI_UP_P = "ui_up-press";
	var UI_LEFT_P = "ui_left-press";
	var UI_RIGHT_P = "ui_right-press";
	var UI_DOWN_P = "ui_down-press";
	var UI_UP_R = "ui_up-release";
	var UI_LEFT_R = "ui_left-release";
	var UI_RIGHT_R = "ui_right-release";
	var UI_DOWN_R = "ui_down-release";
	var NOTE_UP = "note_up";
	var NOTE_LEFT = "note_left";
	var NOTE_RIGHT = "note_right";
	var NOTE_DOWN = "note_down";
	var NOTE_UP_P = "note_up-press";
	var NOTE_LEFT_P = "note_left-press";
	var NOTE_RIGHT_P = "note_right-press";
	var NOTE_DOWN_P = "note_down-press";
	var NOTE_UP_R = "note_up-release";
	var NOTE_LEFT_R = "note_left-release";
	var NOTE_RIGHT_R = "note_right-release";
	var NOTE_DOWN_R = "note_down-release";
	var DODGE = "dodge";
	var ACCEPT = "accept";
	var BACK = "back";
	var PAUSE = "pause";
	var RESET = "reset";
}

enum Control
{
	UI_UP;
	UI_LEFT;
	UI_RIGHT;
	UI_DOWN;
	NOTE_UP;
	NOTE_LEFT;
	NOTE_RIGHT;
	NOTE_DOWN;
	DODGE;
	RESET;
	ACCEPT;
	BACK;
	PAUSE;
}

enum KeyboardScheme
{
	Solo;
	Duo(first:Bool);
	None;
	Custom;
}

class Controls
{
	public static var instance:Controls;

	// Pressed (just pressed)
	public var UI_UP_P(get, never):Bool;
	public var UI_DOWN_P(get, never):Bool;
	public var UI_LEFT_P(get, never):Bool;
	public var UI_RIGHT_P(get, never):Bool;
	public var NOTE_UP_P(get, never):Bool;
	public var NOTE_DOWN_P(get, never):Bool;
	public var NOTE_LEFT_P(get, never):Bool;
	public var NOTE_RIGHT_P(get, never):Bool;
	public var DODGE(get, never):Bool;

	private function get_UI_UP_P() return justPressed('ui_up');
	private function get_UI_DOWN_P() return justPressed('ui_down');
	private function get_UI_LEFT_P() return justPressed('ui_left');
	private function get_UI_RIGHT_P() return justPressed('ui_right');
	private function get_NOTE_UP_P() return justPressed('note_up');
	private function get_NOTE_DOWN_P() return justPressed('note_down');
	private function get_NOTE_LEFT_P() return justPressed('note_left');
	private function get_NOTE_RIGHT_P() return justPressed('note_right');
	private function get_DODGE() return justPressed('dodge');

	// Held (pressed)
	public var UI_UP(get, never):Bool;
	public var UI_DOWN(get, never):Bool;
	public var UI_LEFT(get, never):Bool;
	public var UI_RIGHT(get, never):Bool;
	public var NOTE_UP(get, never):Bool;
	public var NOTE_DOWN(get, never):Bool;
	public var NOTE_LEFT(get, never):Bool;
	public var NOTE_RIGHT(get, never):Bool;

	private function get_UI_UP() return pressed('ui_up');
	private function get_UI_DOWN() return pressed('ui_down');
	private function get_UI_LEFT() return pressed('ui_left');
	private function get_UI_RIGHT() return pressed('ui_right');
	private function get_NOTE_UP() return pressed('note_up');
	private function get_NOTE_DOWN() return pressed('note_down');
	private function get_NOTE_LEFT() return pressed('note_left');
	private function get_NOTE_RIGHT() return pressed('note_right');

	// Released (just released)
	public var UI_UP_R(get, never):Bool;
	public var UI_DOWN_R(get, never):Bool;
	public var UI_LEFT_R(get, never):Bool;
	public var UI_RIGHT_R(get, never):Bool;
	public var NOTE_UP_R(get, never):Bool;
	public var NOTE_DOWN_R(get, never):Bool;
	public var NOTE_LEFT_R(get, never):Bool;
	public var NOTE_RIGHT_R(get, never):Bool;

	private function get_UI_UP_R() return justReleased('ui_up');
	private function get_UI_DOWN_R() return justReleased('ui_down');
	private function get_UI_LEFT_R() return justReleased('ui_left');
	private function get_UI_RIGHT_R() return justReleased('ui_right');
	private function get_NOTE_UP_R() return justReleased('note_up');
	private function get_NOTE_DOWN_R() return justReleased('note_down');
	private function get_NOTE_LEFT_R() return justReleased('note_left');
	private function get_NOTE_RIGHT_R() return justReleased('note_right');

	// Other actions
	public var ACCEPT(get, never):Bool;
	public var ACCEPT_HOLD(get, never):Bool;
	public var BACK(get, never):Bool;
	public var PAUSE(get, never):Bool;
	public var RESET(get, never):Bool;

	private function get_ACCEPT() return justPressed('accept');
	private function get_ACCEPT_HOLD() return pressed('accept');
	private function get_BACK() return justPressed('back');
	private function get_PAUSE() return justPressed('pause');
	private function get_RESET() return justPressed('reset');

	public var keyboardBinds:Map<String, Array<FlxKey>>;
	public var gamepadBinds:Map<String, Array<FlxGamepadInputID>>;
	public var controllerMode:Bool = false;

	public var activeGameplayTouch:mobile.MobileHitbox = null;
	public var activeMenuNav:mobile.MobileMenuNav = null;
	public var mobileC(get, never):Bool;
	private inline function get_mobileC():Bool return ClientPrefs.mobileControls;

	public function new(?name:String = '', ?scheme:KeyboardScheme = null)
	{
		keyboardBinds = ClientPrefs.keyBinds;
		gamepadBinds = ClientPrefs.gamepadBinds;
		instance = this;
	}

	private function _checkKeyboard(keys:Array<FlxKey>, state:flixel.input.FlxInput.FlxInputState):Bool
	{
		if (keys != null)
		{
			for (k in keys)
			{
				if (k != FlxKey.NONE && FlxG.keys.checkStatus(k, state))
				{
					controllerMode = false;
					return true;
				}
			}
		}
		return false;
	}

	private function _checkTouchGameplay(key:String, mode:Int):Bool
	{
		if (activeGameplayTouch == null || !activeGameplayTouch.exists || !activeGameplayTouch.visible || !activeGameplayTouch.active)
			return false;

		return switch (key)
		{
			case 'note_left':
				mode == 0 ? activeGameplayTouch.isLaneJustPressed(0) : (mode == 1 ? activeGameplayTouch.isLanePressed(0) : activeGameplayTouch.isLaneJustReleased(0));
			case 'note_down':
				mode == 0 ? activeGameplayTouch.isLaneJustPressed(1) : (mode == 1 ? activeGameplayTouch.isLanePressed(1) : activeGameplayTouch.isLaneJustReleased(1));
			case 'note_up':
				mode == 0 ? activeGameplayTouch.isLaneJustPressed(2) : (mode == 1 ? activeGameplayTouch.isLanePressed(2) : activeGameplayTouch.isLaneJustReleased(2));
			case 'note_right':
				mode == 0 ? activeGameplayTouch.isLaneJustPressed(3) : (mode == 1 ? activeGameplayTouch.isLanePressed(3) : activeGameplayTouch.isLaneJustReleased(3));
			case 'dodge':
				mode == 0 ? activeGameplayTouch.dodgeJustPressed : (mode == 1 ? activeGameplayTouch.dodgePressed : activeGameplayTouch.dodgeJustReleased);
			default:
				false;
		};
	}

	public function justPressed(key:String):Bool
	{
		var k:Array<FlxKey> = keyboardBinds != null ? keyboardBinds[key] : null;
		if (_checkKeyboard(k, JUST_PRESSED))
			return true;

		var g:Array<FlxGamepadInputID> = gamepadBinds != null ? gamepadBinds[key] : null;
		if (_myGamepadJustPressed(g))
			return true;

		if (_checkTouchGameplay(key, 0))
			return true;

		switch (key)
		{
			case 'back':
				if (mobile.TouchUtil.backJustPressed() || (activeMenuNav != null && activeMenuNav.exists && activeMenuNav.backJustPressed))
					return true;
			case 'accept':
				if (activeMenuNav != null && activeMenuNav.exists && activeMenuNav.confirmJustPressed)
					return true;
			case 'reset':
				if (activeMenuNav != null && activeMenuNav.exists && activeMenuNav.resetJustPressed)
					return true;
			default:
		}

		return false;
	}

	public function pressed(key:String):Bool
	{
		var k:Array<FlxKey> = keyboardBinds != null ? keyboardBinds[key] : null;
		if (_checkKeyboard(k, PRESSED))
			return true;

		var g:Array<FlxGamepadInputID> = gamepadBinds != null ? gamepadBinds[key] : null;
		if (_myGamepadPressed(g))
			return true;

		return _checkTouchGameplay(key, 1);
	}

	public function justReleased(key:String):Bool
	{
		var k:Array<FlxKey> = keyboardBinds != null ? keyboardBinds[key] : null;
		if (_checkKeyboard(k, JUST_RELEASED))
			return true;

		var g:Array<FlxGamepadInputID> = gamepadBinds != null ? gamepadBinds[key] : null;
		if (_myGamepadJustReleased(g))
			return true;

		return _checkTouchGameplay(key, 2);
	}

	private function _myGamepadJustPressed(keys:Array<FlxGamepadInputID>):Bool
	{
		if (keys != null)
		{
			for (key in keys)
			{
				if (key != FlxGamepadInputID.NONE && FlxG.gamepads.anyJustPressed(key) == true)
				{
					controllerMode = true;
					return true;
				}
			}
		}
		return false;
	}

	private function _myGamepadPressed(keys:Array<FlxGamepadInputID>):Bool
	{
		if (keys != null)
		{
			for (key in keys)
			{
				if (key != FlxGamepadInputID.NONE && FlxG.gamepads.anyPressed(key) == true)
				{
					controllerMode = true;
					return true;
				}
			}
		}
		return false;
	}

	private function _myGamepadJustReleased(keys:Array<FlxGamepadInputID>):Bool
	{
		if (keys != null)
		{
			for (key in keys)
			{
				if (key != FlxGamepadInputID.NONE && FlxG.gamepads.anyJustReleased(key) == true)
				{
					controllerMode = true;
					return true;
				}
			}
		}
		return false;
	}

	// Compatibility stubs for legacy PlayerSettings callers
	public function setKeyboardScheme(?scheme:KeyboardScheme, reset:Bool = true):Void
	{
		keyboardBinds = ClientPrefs.keyBinds;
		gamepadBinds = ClientPrefs.gamepadBinds;
	}

	public function addDefaultGamepad(id:Int):Void {}

	public function checkByName(name:Action):Bool
	{
		var s:String = cast name;
		if (s.endsWith('-press'))
			return justPressed(s.substr(0, s.length - 6));
		if (s.endsWith('-release'))
			return justReleased(s.substr(0, s.length - 8));
		if (s == 'accept' || s == 'back' || s == 'pause' || s == 'reset' || s == 'dodge')
			return justPressed(s);
		return pressed(s);
	}
}
