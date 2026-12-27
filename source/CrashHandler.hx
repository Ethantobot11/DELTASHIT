package;


import haxe.CallStack;
import sys.io.File;
import sys.FileSystem;
import g2x.G2;
import g2x.G2State;

/**
   Psych-style logging: every line is timestamped, each run gets its own
   session file, and every crash gets its own dated file - all inside
   DELTASHIT/Logs. Native (PowerPC) crashes are logged by hxcpp into
   DELTASHIT/Logs/cpp_crash.log.
**/
class CrashHandler {
    private static var baseDir:String = "sd:/apps/DELTASHIT";
    private static var logsDir:String = "sd:/apps/DELTASHIT/Logs";

    private static var logPath:String = null;

    private static var originalTrace:Dynamic;

    static function pad(v:Int):String
        return v < 10 ? "0" + v : "" + v;

    /** [2026-12-20 21:42:14] - same shape as Psych Engine's log lines. */
    public static function stamp():String {
        final d = Date.now();
        return '[' + d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate())
            + ' ' + pad(d.getHours()) + ':' + pad(d.getMinutes()) + ':' + pad(d.getSeconds()) + ']';
    }

    /** 2026-12-20_21-42-14 - for file names. */
    public static function fileStamp():String {
        final d = Date.now();
        return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate())
            + '_' + pad(d.getHours()) + '-' + pad(d.getMinutes()) + '-' + pad(d.getSeconds());
    }

    public static function init() {
        // Only touch the filesystem when the Wii SD/USB FAT volume is mounted
        // (libogc's mkdir() crashes when the "sd:" device doesn't exist).
        if (wii.Storage.hasSd()) {
            try {
                if (!FileSystem.isDirectory(baseDir)) FileSystem.createDirectory(baseDir);
                if (!FileSystem.isDirectory(logsDir)) FileSystem.createDirectory(logsDir);
            } catch (e:Dynamic) {
                trace("CRITICAL: Failed to initialize CrashHandler files: " + e);
            }
            logPath = logsDir + '/session_' + fileStamp() + '.log';
            appendGeneralLog(stamp() + ' [INFO] G2 Engine Wii Haxe session started\n');
        }

        originalTrace = haxe.Log.trace;
        haxe.Log.trace = function(v:Dynamic, ?infos:haxe.PosInfos) {
            originalTrace(v, infos);

            var fileName = (infos != null && infos.fileName != null) ? infos.fileName : "Unknown";
            var lineNumber = (infos != null) ? infos.lineNumber : 0;
            appendGeneralLog(stamp() + ' [TRACE] [$fileName:$lineNumber] $v\n');
        };
    }

    public static function appendGeneralLog(text:String) {
        // Open/close per line: closing syncs the FAT entry, so the log
        // survives a freeze or a power-off. A long-lived handle loses
        // everything that is still cached.
        try {
            if (logPath == null) return;
            var file = File.append(logPath, false);
            file.writeString(text);
            file.flush();
            file.close();
        } catch (e:Dynamic) {
            originalTrace("Failed to write to general log: " + e);
        }
    }

    public static function logException(e:Dynamic, ?customMessage:String = "") {
        final stack = CallStack.toString(CallStack.exceptionStack());
        final crashPath = logsDir + '/crash_' + fileStamp() + '.log';

        final lines = [
            stamp() + ' [CRASH] ' + (customMessage == "" ? "Uncaught exception" : customMessage),
            stamp() + ' [CRASH] Exception: ' + e
        ];
        if (stack != null && stack != "")
            for (line in stack.split("\n"))
                lines.push(stamp() + ' [STACK] ' + line);

        final fullLog = lines.join("\n") + "\n";
        try {
            var file = File.write(crashPath, false);
            file.writeString(fullLog);
            file.flush();
            file.close();
        } catch (err:Dynamic) {
            originalTrace("Failed to write crash file: " + err);
        }

        appendGeneralLog(fullLog);
    }

    public static function protect(action:Void->Void, ?fallbackState:G2State) {
        try {
            action();
        } catch (e:Dynamic) {
            logException(e, "Runtime Crash Caught!");

            try {
                var menuState = fallbackState != null ? fallbackState : new MenuState();
                G2.switchState(menuState);
            } catch (switchErr:Dynamic) {
                appendGeneralLog(stamp() + ' [ERROR] Failed to switch back to menu state: ' + switchErr + "\n");
            }
        }
    }
}
