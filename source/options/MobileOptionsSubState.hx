package options;

import flixel.FlxG;

using StringTools;

/**
 * Mobile & Touch controls settings menu.
 * Accessible on BOTH mobile (Android) and desktop (Windows) for seamless testing.
 */
class MobileOptionsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Mobile and Touch';
		rpcTitle = 'Mobile & Touch Settings Menu';

		var option:Option = new Option('Touch Controls',
			'If checked, enables on-screen touch gameplay controls\nand touch menu navigation buttons.',
			'mobileControls',
			'bool',
			#if mobile true #else false #end);
		addOption(option);

		var option:Option = new Option('Control Layout',
			'Official: Bottom 4 arrows + center animated bunny Dodge button (forces downscroll).\nHitbox: 4 vertical lanes + Top/Bottom horizontal Dodge bar.',
			'mobileControlLayout',
			'string',
			'Official',
			['Official', 'Hitbox']);
		addOption(option);

		var option:Option = new Option('Hitbox Dodge Position',
			'Where to place the horizontal Dodge bar in Hitbox layout:\nBottom (lower quarter) or Top (upper quarter).',
			'hitboxDodgePos',
			'string',
			'Bottom',
			['Bottom', 'Top']);
		addOption(option);

		var option:Option = new Option('Hitbox Visual Style',
			'Choose how Hitbox lane & dodge touch overlays are rendered.',
			'hitboxStyle',
			'string',
			'Gradient',
			['Gradient', 'No Gradient', 'No Gradient (Old)', 'Hidden']);
		addOption(option);

		var option:Option = new Option('Controls Opacity',
			'Sets the opacity of on-screen Hitbox / Official controls.',
			'controlsAlpha',
			'percent',
			0.6);
		option.scrollSpeed = 1.6;
		option.minValue = 0.1;
		option.maxValue = 1.0;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);

		var option:Option = new Option('Dynamic Hitbox Colors',
			'If checked, Hitbox lane colors follow your custom Note Colors (HSV).',
			'dynamicColors',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Dodge Button Visibility',
			'Auto: Shows Dodge button only on songs with Dodge (Freakpunk).\nAlways: Shows Dodge button in every song (useful for testing).',
			'dodgeButtonMode',
			'string',
			'Auto',
			['Auto', 'Always']);
		addOption(option);

		#if mobile
		var option:Option = new Option('Wide Screen',
			'If checked, stretches the display to fill ultra-wide mobile screens.',
			'wideScreen',
			'bool',
			false);
		option.onChange = function()
		{
			FlxG.scaleMode = new mobile.MobileScaleMode();
		};
		addOption(option);

		var option:Option = new Option('Disable Screensaver',
			'If checked, prevents your mobile screen from sleeping while playing.',
			'screensaver',
			'bool',
			false);
		option.onChange = function()
		{
			lime.system.System.allowScreenTimeout = !ClientPrefs.screensaver;
		};
		addOption(option);
		#end

		super();
	}
}
