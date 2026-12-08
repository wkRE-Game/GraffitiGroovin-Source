package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import haxe.io.Bytes;
import mobile.TouchUtil;
import openfl.utils.AssetType;
import openfl.utils.Assets as OpenFlAssets;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end
#if sys
import sys.FileSystem;
#end

/**
 * LibVLC-backed cutscene video sprite group using hxvlc 2.2.4, with hold-to-skip UI and fade support.
 */
class GraffitiVideo extends FlxSpriteGroup
{
	private var _timeToSkip:Float = 1.0;

	public var holdingTime:Float = 0.0;
	public var fadeTime:Float = 4.0;

	#if VIDEOS_ALLOWED
	public var videoSprite:FlxVideoSprite;
	#else
	public var videoSprite:FlxSprite;
	#end

	public var skipSprite:FlxSprite;
	public var cover:FlxSprite;
	public var canSkip(default, set):Bool = false;
	public var videoName:String = '';
	public var waiting:Bool = false;
	public var didPlay:Bool = false;
	public var alreadyDestroyed:Bool = false;

	public var finishCallback:Void->Void = null;
	public var onPlay:Void->Void = null;
	public var onSkip:Void->Void = null;

	public function new(videoName:String, ?finishCallback:Void->Void, ?canSkip:Bool = false, ?onSkip:Void->Void, ?loop:Bool = false)
	{
		super();

		this.videoName = videoName;
		this.finishCallback = finishCallback;
		this.onSkip = onSkip;

		scrollFactor.set(0, 0);
		if (FlxG.cameras != null && FlxG.cameras.list != null && FlxG.cameras.list.length > 0)
		{
			cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		}

		cover = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		cover.scrollFactor.set(0, 0);
		add(cover);

		#if VIDEOS_ALLOWED
		videoSprite = new FlxVideoSprite();
		videoSprite.antialiasing = ClientPrefs.globalAntialiasing;
		videoSprite.scrollFactor.set(0, 0);
		add(videoSprite);

		if (videoSprite.bitmap != null)
		{
			videoSprite.bitmap.onFormatSetup.add(function():Void
			{
				if (alreadyDestroyed || videoSprite == null || videoSprite.bitmap == null || videoSprite.bitmap.bitmapData == null)
					return;

				var bmpW:Int = videoSprite.bitmap.bitmapData.width;
				var bmpH:Int = videoSprite.bitmap.bitmapData.height;
				trace('Video Resolution: ${bmpW}x${bmpH}');

				var scale:Float = Math.min(FlxG.width / bmpW, FlxG.height / bmpH);
				videoSprite.setGraphicSize(Std.int(bmpW * scale), Std.int(bmpH * scale));
				videoSprite.updateHitbox();
				videoSprite.screenCenter();
			});

			videoSprite.bitmap.onPlaying.add(function():Void
			{
				if (alreadyDestroyed)
					return;
				didPlay = true;
				if (cover != null)
					cover.visible = false;
				if (onPlay != null)
					onPlay();
			});

			if (!loop)
			{
				videoSprite.bitmap.onEndReached.add(function():Void
				{
					if (alreadyDestroyed)
						return;
					if (this.finishCallback != null)
					{
						var cb = this.finishCallback;
						this.finishCallback = null;
						cb();
					}
					destroy();
				});
			}
		}

		var resolvedPath:String = videoName;
		var options:Array<String> = loop ? ['input-repeat=65545'] : null;
		var loadOk:Bool = false;

		#if sys
		if (resolvedPath != null && !FileSystem.exists(resolvedPath))
		{
			var candidate:String = Paths.video(videoName);
			if (FileSystem.exists(candidate))
				resolvedPath = candidate;
		}
		if (resolvedPath != null && FileSystem.exists(resolvedPath))
		{
			loadOk = videoSprite.load(resolvedPath, options);
		}
		#end

		// Android / APK OpenFL Assets fallback when videos live inside the APK bundle
		if (!loadOk && videoName != null)
		{
			var candidate:String = Paths.video(videoName);
			var assetCandidates:Array<String> = [
				videoName,
				'videos:' + videoName,
				candidate,
				'videos:' + candidate
			];
			for (assetId in assetCandidates)
			{
				if (assetId != null && (OpenFlAssets.exists(assetId, AssetType.BINARY) || OpenFlAssets.exists(assetId)))
				{
					var bytes:Bytes = OpenFlAssets.getBytes(assetId);
					if (bytes != null && bytes.length > 0)
					{
						resolvedPath = assetId;
						loadOk = videoSprite.load(bytes, options);
						if (loadOk)
							break;
					}
				}
			}
			if (!loadOk && resolvedPath != null)
			{
				loadOk = videoSprite.load(resolvedPath, options);
			}
		}
		trace('Starting video: $resolvedPath, code: $loadOk');

		if (loadOk)
		{
			new FlxTimer().start(0.001, function(_)
			{
				if (!alreadyDestroyed && !waiting && videoSprite != null)
					videoSprite.play();
			});
		}
		else if (!waiting)
		{
			new FlxTimer().start(0.001, function(_)
			{
				if (!alreadyDestroyed && !waiting && this.finishCallback != null)
				{
					var cb = this.finishCallback;
					this.finishCallback = null;
					cb();
					destroy();
				}
			});
		}
		#else
		trace('Videos are not allowed on this target: $videoName');
		new FlxTimer().start(0.001, function(_)
		{
			if (!alreadyDestroyed && !waiting && this.finishCallback != null)
			{
				var cb = this.finishCallback;
				this.finishCallback = null;
				cb();
				destroy();
			}
		});
		#end

		if (canSkip)
			this.canSkip = true;
	}

	/**
	 * Starts or resumes playback (used when `waiting = true` for precached mid-song cutscenes).
	 */
	public function play():Void
	{
		if (alreadyDestroyed)
			return;
		waiting = false;
		#if VIDEOS_ALLOWED
		if (videoSprite != null)
			videoSprite.play();
		#end
	}

	private function set_canSkip(newValue:Bool):Bool
	{
		canSkip = newValue;
		if (canSkip)
		{
			if (skipSprite == null)
			{
				skipSprite = new FlxSprite();
				skipSprite.loadGraphic(Paths.image('skipcutscene'));
				skipSprite.antialiasing = ClientPrefs.globalAntialiasing;
				skipSprite.scale.set(0.5, 0.5);
				skipSprite.updateHitbox();
				skipSprite.x = FlxG.width - skipSprite.width - 80.0;
				skipSprite.y = FlxG.height - skipSprite.height - 72.0;
				skipSprite.scrollFactor.set(0, 0);
				skipSprite.alpha = 0.0;
				add(skipSprite);
			}
			else
			{
				skipSprite.visible = true;
			}
		}
		else if (skipSprite != null)
		{
			remove(skipSprite, true);
			skipSprite.destroy();
			skipSprite = null;
		}
		return canSkip;
	}

	private function updateSkipAlpha():Void
	{
		if (skipSprite == null)
			return;

		var ratio:Float = _timeToSkip > 0 ? FlxMath.bound(holdingTime / _timeToSkip, 0.0, 1.0) : 0.0;
		if (ratio <= 0.0)
		{
			skipSprite.alpha = 0.0;
		}
		else if (ratio < 0.25)
		{
			skipSprite.alpha = FlxMath.remapToRange(ratio, 0.0, 0.25, 0.1, 0.4);
		}
		else if (ratio < 0.5)
		{
			skipSprite.alpha = FlxMath.remapToRange(ratio, 0.25, 0.5, 0.4, 0.9);
		}
		else
		{
			skipSprite.alpha = FlxMath.remapToRange(ratio, 0.5, 1.0, 0.9, 1.0);
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (alreadyDestroyed || waiting)
			return;

		if (canSkip)
		{
			var isHolding:Bool = FlxG.keys.anyPressed([ENTER, SPACE])
				|| (Controls.instance != null && Controls.instance.ACCEPT_HOLD)
				|| TouchUtil.pointerPressed;
			#if FLX_GAMEPAD
			if (!isHolding && FlxG.gamepads.lastActive != null)
				isHolding = FlxG.gamepads.lastActive.anyPressed([A, START]);
			#end

			if (isHolding)
			{
				holdingTime = Math.min(_timeToSkip, holdingTime + elapsed);
			}
			else if (holdingTime > 0)
			{
				holdingTime = Math.max(0.0, holdingTime - elapsed * 4.0);
			}

			updateSkipAlpha();

			if (holdingTime >= _timeToSkip)
			{
				trace('Skipped video');
				if (onSkip != null)
				{
					var skipCb = onSkip;
					onSkip = null;
					skipCb();
				}
				if (finishCallback != null)
				{
					var finCb = finishCallback;
					finishCallback = null;
					finCb();
				}
				destroy();
			}
		}
	}

	override public function destroy():Void
	{
		if (alreadyDestroyed)
			return;
		alreadyDestroyed = true;

		#if VIDEOS_ALLOWED
		if (videoSprite != null)
		{
			videoSprite.stop();
		}
		#end

		trace('Video destroyed');
		super.destroy();
	}
}
