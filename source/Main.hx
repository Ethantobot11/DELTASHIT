package;

import g2x.G2Game;
import g2x.G2;


import CrashHandler;

class Main {
    public static function main():Void {
        #if haxe3ds
        GFX.init();
        RomFS.init();
        Sys.println("1. Services initialized.");

        try {
            if (!sys.FileSystem.exists("sdmc:/DELTASHIT/Logs")) {
                sys.FileSystem.createDirectory("sdmc:/DELTASHIT/Logs");
                Sys.println("2. Created directory: sdmc:/DELTASHIT/Logs");
            } else {
                Sys.println("2. Log directory already exists.");
            }
        } catch(e:Dynamic) {
            Sys.println("2. Warning/Error creating dir: " + e);
        }
        Sys.println("3. Boot test successful!");
        #end

        CrashHandler.init();
        
        #if DISCORD_ALLOWED
        DiscordClient.prepare();
        #end
        // Native Wii U resolution (TV 1280x720, GamePad 854x480) so touch
        // coordinates map 1:1 to the logical screen and both screens share
        // the same 16:9 space without 3DS-era letterboxing.
        G2.init("DELTASHIT", 1280, 720);
        G2Game.start(new MenuState());
    }
}