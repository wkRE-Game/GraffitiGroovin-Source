package extensions;

#if (lime_cffi && !macro)
import lime.system.CFFI;
import lime.system.CFFIPointer;
#end

/**
 * Exposes OpenAL EFX cleanup symbols present in Lime's native DLL
 * (lime_al_delete_effect / lime_al_delete_filter) that are omitted from lime.media.openal.AL.
 */
@:allow(extensions.ALExtension)
class NativeCFFIExt
{
	#if (lime_cffi && lime_openal && !macro)
		#if (cpp && !cppia)
		private static var lime_al_delete_effect = new cpp.Callable<cpp.Object->cpp.Void>(cpp.Prime._loadPrime("lime", "lime_al_delete_effect", "ov", false));
		private static var lime_al_delete_filter = new cpp.Callable<cpp.Object->cpp.Void>(cpp.Prime._loadPrime("lime", "lime_al_delete_filter", "ov", false));
		#elseif (neko || cppia)
		private static var lime_al_delete_effect = CFFI.load("lime", "lime_al_delete_effect", 1);
		private static var lime_al_delete_filter = CFFI.load("lime", "lime_al_delete_filter", 1);
		#elseif hl
		@:hlNative("lime", "hl_al_delete_effect")
		private static function lime_al_delete_effect(effect:CFFIPointer):Void {}
		@:hlNative("lime", "hl_al_delete_filter")
		private static function lime_al_delete_filter(filter:CFFIPointer):Void {}
		#end
	#end
}
