package;

import flixel.FlxBasic;
import flixel.sound.FlxSound;
import flixel.tweens.FlxTween;
#if (lime_openal && desktop)
import extensions.ALExtension;
import lime.media.openal.AL;
import lime.media.openal.ALFilter;
import lime.media.openal.ALSource;
#end

/**
 * Manages an OpenAL low-pass direct filter on a FlxSound instance, with tweening support.
 * Uses extensions.ALExtension.deleteFilter to prevent OpenAL filter handle leaks.
 */
@:access(flixel.sound.FlxSound)
@:access(openfl.media.SoundChannel)
@:access(lime.media.AudioSource)
@:access(lime._internal.backend.native.NativeAudioSource)
class AudioEffects extends FlxBasic
{
	#if (lime_openal && desktop)
	public var audioFilter:ALFilter = null;
	public var handle:ALSource = null;
	#else
	public var audioFilter:Dynamic = null;
	public var handle:Dynamic = null;
	#end

	public var sound:FlxSound = null;
	public var filterType:Int = 0;
	public var lowpassGain:Float = 0;
	public var lowpassGainHF:Float = 0;
	public var _tween:FlxTween = null;
	public var name:String = '';

	public function new(?sound:FlxSound, ?name:String = '')
	{
		lowpassGain = 0;
		lowpassGainHF = 0;
		filterType = 0;
		super();
		if (sound != null)
		{
			setHandle(sound);
		}
		this.name = name != null ? name : '';
	}

	public function setHandle(?sound:FlxSound):Void
	{
		if (sound != null)
			this.sound = sound;

		handle = null;
		#if (lime_openal && desktop)
		if (this.sound != null && this.sound._channel != null && this.sound._channel.__audioSource != null)
		{
			var backend = this.sound._channel.__audioSource.__backend;
			if (backend != null)
			{
				handle = backend.handle;
				update(0);
			}
		}
		#end
	}

	public function setLowpassFull(?sound:FlxSound, gain:Float = 0, gainHF:Float = 0):Void
	{
		if (sound != null)
			setHandle(sound);

		lowpassGain = gain;
		lowpassGainHF = gainHF;
		#if (lime_openal && desktop)
		filterType = AL.FILTER_LOWPASS;
		#else
		filterType = 1;
		#end
		update(0);
	}

	public function setLowpassGain(gain:Float):Void
	{
		lowpassGain = gain;
		#if (lime_openal && desktop)
		filterType = AL.FILTER_LOWPASS;
		#else
		filterType = 1;
		#end
		update(0);
	}

	public function setLowpassGainHF(gainHF:Float):Void
	{
		lowpassGainHF = gainHF;
		#if (lime_openal && desktop)
		filterType = AL.FILTER_LOWPASS;
		#else
		filterType = 1;
		#end
		update(0);
	}

	public function tween(?gain:Float = 0, ?gainHF:Float = 0, ?duration:Float = 0, ?startDelay:Float = 0):Void
	{
		#if (lime_openal && desktop)
		filterType = AL.FILTER_LOWPASS;
		#else
		filterType = 1;
		#end
		if (_tween != null)
		{
			_tween.cancel();
			_tween = null;
		}
		_tween = FlxTween.tween(this, {lowpassGainHF: gainHF, lowpassGain: gain}, duration, {
			startDelay: startDelay,
			onComplete: function(_)
			{
				_tween = null;
			}
		});
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		#if (lime_openal && desktop)
		if (sound != null && sound._channel != null && sound._channel.__audioSource != null)
		{
			var backend = sound._channel.__audioSource.__backend;
			if (backend != null)
				handle = backend.handle;
		}

		if (handle != null && filterType == AL.FILTER_LOWPASS)
		{
			if (audioFilter != null)
			{
				ALExtension.deleteFilter(audioFilter);
				audioFilter = null;
			}

			audioFilter = AL.createFilter();
			if (audioFilter != null)
			{
				AL.filteri(audioFilter, AL.FILTER_TYPE, AL.FILTER_LOWPASS);
				AL.filterf(audioFilter, AL.LOWPASS_GAIN, lowpassGain);
				AL.filterf(audioFilter, AL.LOWPASS_GAINHF, lowpassGainHF);
				AL.sourcei(handle, AL.DIRECT_FILTER, audioFilter);
			}
		}
		#end
	}

	override public function destroy():Void
	{
		if (_tween != null)
		{
			_tween.cancel();
			_tween.destroy();
			_tween = null;
		}

		#if (lime_openal && desktop)
		if (handle != null)
		{
			AL.removeDirectFilter(handle);
			handle = null;
		}
		if (audioFilter != null)
		{
			ALExtension.deleteFilter(audioFilter);
			audioFilter = null;
		}
		#end

		sound = null;
		super.destroy();
	}
}
