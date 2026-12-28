package;

import citro.CitroGame;
import citro.CitroG;
import citro.backend.CitroFile;
import haxe3ds.services.GFX;
import haxe3ds.services.RomFS;
import CrashHandler;
import haxe.io.Bytes;
import haxe.zip.Uncompress;
import sys.io.File;
import sys.FileSystem;

class Main {
    static function u16(b:Bytes, p:Int):Int {
        return b.get(p) | (b.get(p + 1) << 8);
    }

    static function u32(b:Bytes, p:Int):Int {
        return b.get(p) | (b.get(p + 1) << 8) | (b.get(p + 2) << 16) | (b.get(p + 3) << 24);
    }

    static function mkdirs(dir:String):Void {
        if (dir == null || dir.length == 0 || FileSystem.exists(dir)) return;
        final slash = dir.lastIndexOf('/');
        if (slash > 0) mkdirs(dir.substr(0, slash));
        FileSystem.createDirectory(dir);
    }

    /** Minimal ZIP reader for the 3DSX asset pack (stored/deflate entries). */
    static function extractZip(zipPath:String, dest:String):Bool {
        try {
            var data:Bytes = File.getBytes(zipPath);
            var pos:Int = 0;
            while (pos + 30 <= data.length && u32(data, pos) == 0x04034b50) {
                var method:Int = u16(data, pos + 8);
                var compSize:Int = u32(data, pos + 18);
                var nameLen:Int = u16(data, pos + 26);
                var extraLen:Int = u16(data, pos + 28);
                var name:String = data.getString(pos + 30, nameLen).replace('\\', '/');
                var dataStart:Int = pos + 30 + nameLen + extraLen;
                if (compSize < 0 || dataStart + compSize > data.length) return false;

                var raw:Bytes = data.sub(dataStart, compSize);
                var out:Bytes = method == 8 ? Uncompress.run(raw) : raw;
                if (name.indexOf('..') == -1) {
                    var target:String = dest + name;
                    if (name.endsWith('/')) {
                        mkdirs(target);
                    } else {
                        mkdirs(target.substr(0, target.lastIndexOf('/')));
                        File.saveBytes(target, out);
                    }
                }
                pos = dataStart + compSize;
            }
            return true;
        } catch (e:Dynamic) {
            trace('ZIP extract failed: ' + e);
            return false;
        }
    }

    public static function main():Void {
        #if haxe3ds
        GFX.init();
        RomFS.init();
        Sys.println("1. Services initialized.");

        try {
            if (!FileSystem.exists("sdmc:/DELTASHIT/Logs")) {
                FileSystem.createDirectory("sdmc:/DELTASHIT/Logs");
                Sys.println("2. Created directory: sdmc:/DELTASHIT/Logs");
            } else {
                Sys.println("2. Log directory already exists.");
            }
        } catch(e:Dynamic) {
            Sys.println("2. Warning/Error creating dir: " + e);
        }

        // A 3DSX has no RomFS: extract the asset pack from the SD card on first launch.
        if (haxe3ds.Env.is3DSX) {
            final marker = CitroFile.SD_ROOT + "assets/images/coin.t3x";
            if (!FileSystem.exists(marker)) {
                final candidates = [
                    "sdmc:/3ds/DELTASHIT-assets.zip",
                    "sdmc:/DELTASHIT-assets.zip",
                    "sdmc:/3ds/DELTASHIT.zip"
                ];
                for (zip in candidates) {
                    if (FileSystem.exists(zip)) {
                        mkdirs(CitroFile.SD_ROOT);
                        Sys.println("Extracting " + zip + " ...");
                        if (extractZip(zip, CitroFile.SD_ROOT)) break;
                    }
                }
            }
        }
        #end

        CrashHandler.init();

        #if DISCORD_ALLOWED
        DiscordClient.prepare();
        #end
        CitroGame.start(new MenuState());
    }
}
