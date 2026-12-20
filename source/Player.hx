package;

import citro.object.CitroAnimate;
import citro.object.CitroTilemap;
import citro.CitroG;
import haxe3ds.services.HID;

class Player extends CitroAnimate {
    static inline var SPEED:Float = 1.5;
    public var up:Bool;
    public var down:Bool;
    public var left:Bool;
    public var right:Bool;
    public var active:Bool = true;
    private var facing:String = "down";
    var walls:CitroTilemap;
    
    public function new(x:Float = 0, y:Float = 0) {
        super();
        this.x = x;
        this.y = y;
        
        var anims = new Map<String, Array<Int>>();
        anims.set("d_idle", [1]);
        anims.set("lr_idle", [5]);
        anims.set("u_idle", [9]);
        anims.set("d_walk", [0, 1, 2, 3]);
        anims.set("lr_walk", [4, 5, 6, 7]);
        anims.set("u_walk", [8, 9, 10, 11]);
        
        trace("[Player] Loading graphic: " + AssetPaths.player__png);
        loadFromT3XWithAnims(AssetPaths.player__png, 19, 38, anims);
        this.width = 19;
        this.height = 38;
        framerate = 2;
        looped = true;
        
        if (atlasSprite == null) {
            trace("[Player] ERROR: atlasSprite is NULL! Graphic failed to load.");
        } else {
            trace("[Player] Successfully loaded. Total frames: " + atlasSprite.totalFrames);
        }
    }
    
    public function setWalls(wallMap:CitroTilemap) {
        walls = wallMap;
    }

    function updateMovement() {
        up = HID.keyHeld(HIDKey.UP);
        down = HID.keyHeld(HIDKey.DOWN);
        left = HID.keyHeld(HIDKey.LEFT);
        right = HID.keyHeld(HIDKey.RIGHT);

        var moving = false;
        var animName = "";
        var newX = x;
        var newY = y;

        if (up || down || left || right) {
            moving = true;
            var newAngle:Float = 0;
            if (up) {
                newAngle = -90;
                //if (left) newAngle -= 45; else if (right) newAngle += 45;
                facing = "up";
                newY -= SPEED;
            } else if (down) {
                newAngle = 90;
                //if (left) newAngle += 45; else if (right) newAngle -= 45;
                facing = "down";
                newY += SPEED;
            } else if (left) {
                newAngle = 180;
                facing = "left";
                if (atlasSprite != null) atlasSprite.flipX = false;
                newX -= SPEED;
            } else if (right) {
                newAngle = 0;
                facing = "right";
                if (atlasSprite != null) atlasSprite.flipX = true;
                newX += SPEED;
            }

            if (walls != null) {
                if (!walls.checkTileCollision(newX, y, width * scale.x, height * scale.y)) {
                    x = newX;
                }
                if (!walls.checkTileCollision(x, newY, width * scale.x, height * scale.y)) {
                    y = newY;
                }
            } else {
                x = newX;
                y = newY;
            }
            
            acceleration.x = 0;
            acceleration.y = 0;
            if (facing == "down") animName = "d_walk";
            else if (facing == "up") animName = "u_walk";
            else animName = "lr_walk";
        } else {
            acceleration.x = 0;
            acceleration.y = 0;
            if (facing == "down") animName = "d_idle";
            else if (facing == "up") animName = "u_idle";
            else animName = "lr_idle";
        }
        
        if (curAnim != animName) {
            play(animName);
        }
    }

    override public function update():Bool {
        if (!active || !exists) return false;
        updateMovement();
        return super.update();
    }
}
