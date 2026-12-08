package;

import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.AberrationShader;
import shaders.DamageShader;
import shaders.PerspectiveShader;
import shaders.SugarShader;

/**
 * Static shader and ShaderFilter factory used across PlayState, TitleState, and menus.
 * Shaders auto-register themselves with MusicBeatState.addUpdateShader inside their constructors.
 */
class Moon
{
	public static function shader(name:String):SugarShader
	{
		return new SugarShader(Paths.shader(name));
	}

	public static function filter(name:String):ShaderFilter
	{
		try
		{
			return new ShaderFilter(shader(name));
		}
		catch (e:Dynamic)
		{
			trace('[Moon] ShaderFilter failed for "' + name + '": ' + e);
			return null;
		}
	}

	public static function perspText(?xdistance:Float = 0.2, ?yangle:Float = -0.6):PerspectiveShader
	{
		return new PerspectiveShader(xdistance, yangle);
	}

	public static function damageShader():Array<BitmapFilter>
	{
		try
		{
			return [new ShaderFilter(new DamageShader()), new ShaderFilter(new AberrationShader())];
		}
		catch (e:Dynamic)
		{
			trace('[Moon] damageShader failed: ' + e);
			return [];
		}
	}
}
