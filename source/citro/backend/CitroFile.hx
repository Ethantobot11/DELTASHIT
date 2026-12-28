package citro.backend;

/**
 * Resolves asset paths. On a 3DSX build there is no embedded RomFS, so
 * romfs:/ paths are redirected to the extracted asset folder on the SD card
 * (sdmc:/3ds/DELTASHIT/assets/...).
 */
@:cppInclude("3ds.h")
class CitroFile {
	public static inline var SD_ROOT:String = "sdmc:/3ds/DELTASHIT/";

	public static function resolve(path:String):String {
		if (path == null) return path;
		#if haxe3ds
		if (haxe3ds.Env.is3DSX && path.startsWith("romfs:/")) {
			return SD_ROOT + path.substr(7);
		}
		#end
		return path;
	}
}
