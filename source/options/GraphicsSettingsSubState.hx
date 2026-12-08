package options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;

using StringTools;

/**
 * Graphics settings menu exposing Graffiti Groovin' options:
 * Low Quality, Anti-Aliasing, Shaders, Bloom, Snow, Cutscenes, GPU Caching, and Framerate.
 */
class GraphicsSettingsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Graphics';
		rpcTitle = 'Graphics Settings Menu';

		var option:Option = new Option('Low Quality',
			'If checked, disables some background details,\ndecreases loading times and improves performance.',
			'lowQuality',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Anti-Aliasing',
			'If unchecked, disables anti-aliasing, increases performance\nat the cost of sharper visuals.',
			'globalAntialiasing',
			'bool',
			true);
		option.showBoyfriend = true;
		option.onChange = onChangeAntiAliasing;
		addOption(option);

		var option:Option = new Option('Shaders',
			'If unchecked, disables shaders.\nIt\'s used for some visual effects, and also CPU intensive for weaker PCs.',
			'shaders',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Bloom',
			'If unchecked, disables the bloom post-processing shader.',
			'bloom',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Snow',
			'If unchecked, disables the seasonal Christmas snow effect.',
			'snow',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Cutscenes',
			'If unchecked, skips video and dialogue cutscenes.',
			'cutscenes',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('GPU Caching',
			'If checked, allows the GPU to be used for caching textures, decreasing RAM usage.\nDon\'t turn this on if you have a shitty Graphics Card.',
			'cacheOnGPU',
			'bool',
			false);
		addOption(option);

		#if !html5
		var option:Option = new Option('Framerate',
			"Pretty self explanatory, isn't it?",
			'framerate',
			'int',
			60);
		addOption(option);

		option.minValue = 60;
		option.maxValue = 240;
		option.displayFormat = '%v FPS';
		option.onChange = onChangeFramerate;
		#end

		super();
	}

	function onChangeAntiAliasing():Void
	{
		for (sprite in members)
		{
			var spr:FlxSprite = Std.isOfType(sprite, FlxSprite) ? cast sprite : null;
			if (spr != null && !Std.isOfType(spr, FlxText))
			{
				spr.antialiasing = ClientPrefs.globalAntialiasing;
			}
		}
	}

	function onChangeFramerate():Void
	{
		if (ClientPrefs.framerate > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = ClientPrefs.framerate;
			FlxG.drawFramerate = ClientPrefs.framerate;
		}
		else
		{
			FlxG.drawFramerate = ClientPrefs.framerate;
			FlxG.updateFramerate = ClientPrefs.framerate;
		}
	}
}
