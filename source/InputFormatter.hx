package;

import flixel.FlxG;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;

using StringTools;

class InputFormatter
{
	public static function getKeyName(key:FlxKey):String
	{
		switch (key)
		{
			case BACKSPACE:
				return "BckSpc";
			case CONTROL:
				return "Ctrl";
			case ALT:
				return "Alt";
			case CAPSLOCK:
				return "Caps";
			case PAGEUP:
				return "PgUp";
			case PAGEDOWN:
				return "PgDown";
			case ZERO:
				return "0";
			case ONE:
				return "1";
			case TWO:
				return "2";
			case THREE:
				return "3";
			case FOUR:
				return "4";
			case FIVE:
				return "5";
			case SIX:
				return "6";
			case SEVEN:
				return "7";
			case EIGHT:
				return "8";
			case NINE:
				return "9";
			case NUMPADZERO:
				return "#0";
			case NUMPADONE:
				return "#1";
			case NUMPADTWO:
				return "#2";
			case NUMPADTHREE:
				return "#3";
			case NUMPADFOUR:
				return "#4";
			case NUMPADFIVE:
				return "#5";
			case NUMPADSIX:
				return "#6";
			case NUMPADSEVEN:
				return "#7";
			case NUMPADEIGHT:
				return "#8";
			case NUMPADNINE:
				return "#9";
			case NUMPADMULTIPLY:
				return "#*";
			case NUMPADPLUS:
				return "#+";
			case NUMPADMINUS:
				return "#-";
			case NUMPADPERIOD:
				return "#.";
			case SEMICOLON:
				return ";";
			case COMMA:
				return ",";
			case PERIOD:
				return ".";
			case SLASH:
				return "/";
			case GRAVEACCENT:
				return "`";
			case LBRACKET:
				return "[";
			case BACKSLASH:
				return "\\";
			case RBRACKET:
				return "]";
			case QUOTE:
				return "'";
			case PRINTSCREEN:
				return "PrtScrn";
			case NONE:
				return '---';
			default:
				var label:String = '' + key;
				if (label.toLowerCase() == 'null')
					return '---';
				return '' + label.charAt(0).toUpperCase() + label.substr(1).toLowerCase();
		}
	}

	public static function getGamepadName(key:FlxGamepadInputID):String
	{
		var gamepad:FlxGamepad = FlxG.gamepads.firstActive;
		var model:FlxGamepadModel = gamepad != null ? gamepad.detectedModel : UNKNOWN;

		switch (key)
		{
			// Analogs
			case LEFT_STICK_DIGITAL_LEFT: return "Left";
			case LEFT_STICK_DIGITAL_RIGHT: return "Right";
			case LEFT_STICK_DIGITAL_UP: return "Up";
			case LEFT_STICK_DIGITAL_DOWN: return "Down";
			case LEFT_STICK_CLICK:
				return switch (model)
				{
					case PS4: "L3";
					case XINPUT: "LS";
					default: "Analog Click";
				};

			case RIGHT_STICK_DIGITAL_LEFT: return "C. Left";
			case RIGHT_STICK_DIGITAL_RIGHT: return "C. Right";
			case RIGHT_STICK_DIGITAL_UP: return "C. Up";
			case RIGHT_STICK_DIGITAL_DOWN: return "C. Down";
			case RIGHT_STICK_CLICK:
				return switch (model)
				{
					case PS4: "R3";
					case XINPUT: "RS";
					default: "C. Click";
				};

			// Directional
			case DPAD_LEFT: return "D. Left";
			case DPAD_RIGHT: return "D. Right";
			case DPAD_UP: return "D. Up";
			case DPAD_DOWN: return "D. Down";

			// Top buttons
			case LEFT_SHOULDER:
				return switch (model)
				{
					case PS4: "L1";
					case XINPUT: "LB";
					default: "L";
				};
			case RIGHT_SHOULDER:
				return switch (model)
				{
					case PS4: "R1";
					case XINPUT: "RB";
					default: "R";
				};
			case LEFT_TRIGGER | LEFT_TRIGGER_BUTTON:
				return switch (model)
				{
					case PS4: "L2";
					case XINPUT: "LT";
					default: "ZL";
				};
			case RIGHT_TRIGGER | RIGHT_TRIGGER_BUTTON:
				return switch (model)
				{
					case PS4: "R2";
					case XINPUT: "RT";
					default: "ZR";
				};

			// Face buttons
			case A:
				return switch (model)
				{
					case PS4: "X";
					case XINPUT: "A";
					default: "Action Down";
				};
			case B:
				return switch (model)
				{
					case PS4: "O";
					case XINPUT: "B";
					default: "Action Right";
				};
			case X:
				return switch (model)
				{
					case PS4: "[";
					case XINPUT: "X";
					default: "Action Left";
				};
			case Y:
				return switch (model)
				{
					case PS4: "]";
					case XINPUT: "Y";
					default: "Action Up";
				};

			case BACK:
				return switch (model)
				{
					case PS4: "Share";
					case XINPUT: "Back";
					default: "Select";
				};
			case START:
				return switch (model)
				{
					case PS4: "Options";
					default: "Start";
				};
			case GUIDE:
				return switch (model)
				{
					case PS4: "PS";
					case XINPUT: "Xbox";
					default: "Home";
				};

			case NONE:
				return '---';

			default:
				var label:String = '' + key;
				if (label.toLowerCase() == 'null')
					return '---';
				var arr:Array<String> = label.split('_');
				for (i in 0...arr.length)
					arr[i] = CoolUtil.capitalize(arr[i]);
				return arr.join(' ');
		}
	}
}
