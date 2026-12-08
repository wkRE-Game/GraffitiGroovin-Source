package mobile;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
#if !FLX_NO_TOUCH
import flixel.input.touch.FlxTouch;
#else
import flixel.input.mouse.FlxMouse;
#end
import flixel.math.FlxPoint;

/**
 * Unified multi-touch & desktop mouse input utility for Graffiti Groovin'.
 * Supports FlxG.touches on touchscreens/Android and FlxG.mouse on desktop simultaneously.
 */
class TouchUtil
{
	public static var pressed(get, never):Bool;
	public static var justPressed(get, never):Bool;
	public static var justReleased(get, never):Bool;

	public static var pointerPressed(get, never):Bool;
	public static var pointerJustPressed(get, never):Bool;
	public static var pointerJustReleased(get, never):Bool;

	#if !FLX_NO_TOUCH
	public static var touch(get, never):FlxTouch;
	#else
	public static var touch(get, never):FlxMouse;
	#end

	static var _tmpPoint:FlxPoint = FlxPoint.get();

	/**
	 * True on the frame Android hardware Back button is pressed.
	 */
	public static inline function backJustPressed():Bool
	{
		#if android
		return FlxG.android != null && FlxG.android.justPressed.BACK;
		#else
		return false;
		#end
	}

	/**
	 * Checks whether any active touch (or desktop mouse cursor) overlaps an object.
	 */
	public static function overlaps(object:FlxBasic, ?camera:FlxCamera):Bool
	{
		if (object == null || !object.exists)
			return false;

		var cam:FlxCamera = camera != null ? camera : object.camera;

		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t != null && t.overlaps(object, cam))
					return true;
			}
		}
		#end

		#if !mobile
		if (FlxG.mouse != null && FlxG.mouse.overlaps(object, cam))
			return true;
		#end

		return false;
	}

	/**
	 * Precise point check that also supports FlxSpriteGroup bounding boxes (e.g. Alphabet rows with spaces).
	 */
	static function pointOverlapsObject(object:FlxObject, worldPt:FlxPoint, cam:FlxCamera):Bool
	{
		if (object == null || worldPt == null)
			return false;

		if (object.overlapsPoint(worldPt, true, cam))
			return true;

		if (Std.isOfType(object, FlxSpriteGroup) && object.width > 0 && object.height > 0)
		{
			var scrX:Float = worldPt.x - (cam != null ? cam.scroll.x : 0);
			var scrY:Float = worldPt.y - (cam != null ? cam.scroll.y : 0);
			var objX:Float = object.x - (cam != null ? cam.scroll.x * object.scrollFactor.x : 0);
			var objY:Float = object.y - (cam != null ? cam.scroll.y * object.scrollFactor.y : 0);
			if (scrX >= objX && scrX <= objX + object.width && scrY >= objY && scrY <= objY + object.height)
				return true;
		}

		return false;
	}

	/**
	 * Checks if any active touch (or desktop mouse cursor) overlaps an object using precise world-point tests.
	 */
	public static function overlapsComplex(object:FlxObject, ?camera:FlxCamera):Bool
	{
		if (object == null || !object.exists)
			return false;

		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			if (camera == null)
			{
				for (cam in object.cameras)
				{
					if (cam == null)
						continue;
					for (t in FlxG.touches.list)
					{
						if (t != null && pointOverlapsObject(object, t.getWorldPosition(cam, _tmpPoint), cam))
							return true;
					}
				}
			}
			else
			{
				for (t in FlxG.touches.list)
				{
					if (t != null && pointOverlapsObject(object, t.getWorldPosition(camera, _tmpPoint), camera))
						return true;
				}
			}
		}
		#end

		#if !mobile
		if (FlxG.mouse != null)
		{
			if (camera == null)
			{
				for (cam in object.cameras)
				{
					if (cam == null)
						continue;
					if (pointOverlapsObject(object, FlxG.mouse.getWorldPosition(cam, _tmpPoint), cam))
						return true;
				}
			}
			else
			{
				if (pointOverlapsObject(object, FlxG.mouse.getWorldPosition(camera, _tmpPoint), camera))
					return true;
			}
		}
		#end

		return false;
	}

	/**
	 * Returns true on the exact frame an object is tapped (touch justPressed) or clicked (mouse justPressed on desktop).
	 */
	public static function pressAction(object:FlxObject, ?camera:FlxCamera):Bool
	{
		if (object == null || !object.visible || !object.exists)
			return false;

		var targetCam:FlxCamera = camera != null ? camera : object.camera;

		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t == null || !t.justPressed)
					continue;
				if (targetCam != null && pointOverlapsObject(object, t.getWorldPosition(targetCam, _tmpPoint), targetCam))
					return true;
				if (t.overlaps(object, targetCam))
					return true;
			}
		}
		#end

		#if !mobile
		if (FlxG.mouse != null && FlxG.mouse.justPressed)
		{
			if (targetCam != null && pointOverlapsObject(object, FlxG.mouse.getWorldPosition(targetCam, _tmpPoint), targetCam))
				return true;
			if (FlxG.mouse.overlaps(object, targetCam))
				return true;
		}
		#end

		return false;
	}

	/**
	 * Returns true while an object is held down by a touch or desktop mouse button.
	 */
	public static function isHeldOn(object:FlxObject, ?camera:FlxCamera):Bool
	{
		if (object == null || !object.visible || !object.exists)
			return false;

		var targetCam:FlxCamera = camera != null ? camera : object.camera;

		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t == null || !t.pressed)
					continue;
				if (targetCam != null && pointOverlapsObject(object, t.getWorldPosition(targetCam, _tmpPoint), targetCam))
					return true;
				if (t.overlaps(object, targetCam))
					return true;
			}
		}
		#end

		#if !mobile
		if (FlxG.mouse != null && FlxG.mouse.pressed)
		{
			if (targetCam != null && pointOverlapsObject(object, FlxG.mouse.getWorldPosition(targetCam, _tmpPoint), targetCam))
				return true;
			if (FlxG.mouse.overlaps(object, targetCam))
				return true;
		}
		#end

		return false;
	}

	/**
	 * Returns the screen position of the highest-priority active touch, falling back to desktop mouse.
	 */
	public static function getPointerScreenPos(?camera:FlxCamera, ?result:FlxPoint):FlxPoint
	{
		#if !FLX_NO_TOUCH
		var activeTouch:FlxTouch = getPriorityTouch();
		if (activeTouch != null)
			return activeTouch.getScreenPosition(camera, result);
		#end

		#if !mobile
		if (FlxG.mouse != null)
			return FlxG.mouse.getScreenPosition(camera, result);
		#end

		return result != null ? result : FlxPoint.get();
	}

	/**
	 * Convenience alias matching PARevamped-Source naming.
	 */
	public static inline function getScreenPosition(?camera:FlxCamera, ?result:FlxPoint):FlxPoint
	{
		return getPointerScreenPos(camera, result);
	}

	/**
	 * Returns the world position of the highest-priority active touch, falling back to desktop mouse.
	 */
	public static function getPointerWorldPos(?camera:FlxCamera, ?result:FlxPoint):FlxPoint
	{
		#if !FLX_NO_TOUCH
		var activeTouch:FlxTouch = getPriorityTouch();
		if (activeTouch != null)
			return activeTouch.getWorldPosition(camera, result);
		#end

		#if !mobile
		if (FlxG.mouse != null)
			return FlxG.mouse.getWorldPosition(camera, result);
		#end

		return result != null ? result : FlxPoint.get();
	}

	/**
	 * Inverse-transforms a camera screen-space point into a sprite's local unscaled frame coordinates (0..frameWidth, 0..frameHeight),
	 * accurately accounting for spr.x, spr.y, spr.origin, spr.scale, spr.offset, and spr.scrollFactor
	 * (even when scale/updateHitbox was called before assigning .frames, as in MainMenuState).
	 */
	public static function toLocalFramePoint(spr:FlxSprite, screenPos:FlxPoint, ?camera:FlxCamera):FlxPoint
	{
		if (spr == null || screenPos == null)
			return FlxPoint.get(-9999, -9999);

		var cam:FlxCamera = camera != null ? camera : spr.camera;
		var scrollX:Float = (cam != null) ? cam.scroll.x * spr.scrollFactor.x : 0;
		var scrollY:Float = (cam != null) ? cam.scroll.y * spr.scrollFactor.y : 0;

		var ox:Float = spr.origin.x;
		var oy:Float = spr.origin.y;
		var sx:Float = spr.scale.x != 0 ? spr.scale.x : 1;
		var sy:Float = spr.scale.y != 0 ? spr.scale.y : 1;

		var baseX:Float = spr.x - spr.offset.x - scrollX;
		var baseY:Float = spr.y - spr.offset.y - scrollY;

		var lx:Float = (screenPos.x - baseX - ox) / sx + ox;
		var ly:Float = (screenPos.y - baseY - oy) / sy + oy;
		return FlxPoint.get(lx, ly);
	}

	/**
	 * Tests whether an active pointer overlaps a sprite's actual rendered visual bounds (0..frameWidth, 0..frameHeight).
	 */
	public static function overlapsVisualSprite(spr:FlxSprite, ?camera:FlxCamera, ?justPressedOnly:Bool = false):Bool
	{
		if (spr == null || !spr.exists || !spr.visible || spr.frameWidth <= 0 || spr.frameHeight <= 0)
			return false;

		var cam:FlxCamera = camera != null ? camera : spr.camera;

		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t == null)
					continue;
				if (justPressedOnly && !t.justPressed)
					continue;
				var sp:FlxPoint = t.getScreenPosition(cam, _tmpPoint);
				var lp:FlxPoint = toLocalFramePoint(spr, sp, cam);
				var hit:Bool = (lp.x >= 0 && lp.x <= spr.frameWidth && lp.y >= 0 && lp.y <= spr.frameHeight);
				lp.put();
				if (hit)
					return true;
			}
		}
		#end

		#if !mobile
		if (FlxG.mouse != null)
		{
			if (!justPressedOnly || FlxG.mouse.justPressed)
			{
				var sp:FlxPoint = FlxG.mouse.getScreenPosition(cam, _tmpPoint);
				var lp:FlxPoint = toLocalFramePoint(spr, sp, cam);
				var hit:Bool = (lp.x >= 0 && lp.x <= spr.frameWidth && lp.y >= 0 && lp.y <= spr.frameHeight);
				lp.put();
				if (hit)
					return true;
			}
		}
		#end

		return false;
	}

	#if !FLX_NO_TOUCH
	static function getPriorityTouch():FlxTouch
	{
		if (FlxG.touches == null || FlxG.touches.list == null)
			return null;

		var fallback:FlxTouch = null;
		for (t in FlxG.touches.list)
		{
			if (t == null)
				continue;
			if (t.justPressed)
				return t;
			if (t.pressed && fallback == null)
				fallback = t;
		}
		if (fallback != null)
			return fallback;
		for (t in FlxG.touches.list)
		{
			if (t != null)
				return t;
		}
		return null;
	}
	#end

	@:noCompletion
	private static function get_pressed():Bool
	{
		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t != null && t.pressed)
					return true;
			}
		}
		#end
		return false;
	}

	@:noCompletion
	private static function get_justPressed():Bool
	{
		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t != null && t.justPressed)
					return true;
			}
		}
		#end
		return false;
	}

	@:noCompletion
	private static function get_justReleased():Bool
	{
		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t != null && t.justReleased)
					return true;
			}
		}
		#end
		return false;
	}

	@:noCompletion
	private static function get_pointerPressed():Bool
	{
		if (pressed)
			return true;
		#if !mobile
		return FlxG.mouse != null && FlxG.mouse.pressed;
		#else
		return false;
		#end
	}

	@:noCompletion
	private static function get_pointerJustPressed():Bool
	{
		if (justPressed)
			return true;
		#if !mobile
		return FlxG.mouse != null && FlxG.mouse.justPressed;
		#else
		return false;
		#end
	}

	@:noCompletion
	private static function get_pointerJustReleased():Bool
	{
		if (justReleased)
			return true;
		#if !mobile
		return FlxG.mouse != null && FlxG.mouse.justReleased;
		#else
		return false;
		#end
	}

	@:noCompletion
	#if !FLX_NO_TOUCH
	private static function get_touch():FlxTouch
	{
		return getPriorityTouch();
	}
	#else
	private static inline function get_touch():FlxMouse
	{
		return FlxG.mouse;
	}
	#end
}
