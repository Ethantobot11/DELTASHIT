package;

import g2x.G2Game;
import g2x.G2;

import CrashHandler;

class Main {
    public static function main():Void {
        // Wii: single 640x480 screen (TV). No GamePad, no 3DS services.
        CrashHandler.init();

        #if DISCORD_ALLOWED
        DiscordClient.prepare();
        #end

        G2.init("DELTASHIT", 640, 480);
        G2Game.start(new MenuState());
    }
}
