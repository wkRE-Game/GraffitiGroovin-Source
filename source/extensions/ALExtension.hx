package extensions;

#if (!lime_doc_gen || lime_openal)
import lime.media.openal.ALEffect;
import lime.media.openal.ALFilter;
#end

/**
 * OpenAL EFX deletion helpers missing from standard Lime AL bindings.
 */
class ALExtension
{
	#if (!lime_doc_gen || lime_openal)
	public static function deleteEffect(effect:ALEffect):Void
	{
		if (effect == null)
			return;
		#if (lime_cffi && lime_openal && !macro)
		NativeCFFIExt.lime_al_delete_effect(effect);
		#end
	}

	public static function deleteFilter(filter:ALFilter):Void
	{
		if (filter == null)
			return;
		#if (lime_cffi && lime_openal && !macro)
		NativeCFFIExt.lime_al_delete_filter(filter);
		#end
	}
	#else
	public static function deleteEffect(effect:Dynamic):Void {}
	public static function deleteFilter(filter:Dynamic):Void {}
	#end
}
