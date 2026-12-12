package;

import citro.CitroG;
import citro.backend.CitroColor;
import citro.backend.CitroSound;
import citro.backend.CitroTween.CitroEase;
import citro.backend.CitroTween;
import citro.object.CitroBar;
import citro.object.CitroGroup;
import citro.object.CitroSprite;
import citro.object.CitroText;
import citro.state.CitroSubState;
import haxe3ds.services.HID;
import Enemy.EnemyType;

enum Outcome { NONE; ESCAPE; VICTORY; SPARED; DEFEAT; }
enum Choice { FIGHT; ACT; ITEM; SPARE; FLEE; }

class CombatHUD extends CitroSubState
{
    public var enemy:Enemy;
    public var playerHealth(default, null):Int;
    public var outcome(default, null):Outcome;
    public var finished(default, null):Bool = false;

    var playerSprite:CitroSprite;
    var enemySprite:CitroSprite;
    var enemyHealthBar:CitroBar;
    var spareBarGame:CitroBar;
    var tpBar:CitroBar;
    var tpText:CitroText;
    var playerHealthCounter:CitroText;
    var damages:Array<CitroText>;
    var spare:Array<CitroText>;
    var results:CitroText;
    var screenFlash:CitroSprite;

    var battleBox:CitroSprite;
    var innerBox:CitroSprite;
    var soul:CitroSprite;
    var ghostSoul:CitroSprite;
    var bullets:CitroGroup;

    var cursor:CitroSprite;
    var choices:Map<Choice, CitroText>;
    var selected:Choice;
    var combatText:CitroText;

    var spareBar:Int;
    var tp:Int = 0;
    var enemyHealth:Int;
    var enemyMaxHealth:Int;
    var battleState:Int = 0;
    var turnTimer:Float = 0;
    var bulletTimer:Float = 0;
    var wait:Bool = true;

    static inline var BOX_X:Float = 140;
    static inline var BOX_Y:Float = 64;
    static inline var BOX_W:Float = 120;
    static inline var BOX_H:Float = 120;

    var vs_susie:CitroSound;
    var fledSound:CitroSound;
    var hurtSound:CitroSound;
    var loseSound:CitroSound;
    var missSound:CitroSound;
    var selectSound:CitroSound;
    var winSound:CitroSound;
    var battle:CitroSound;

    public function new()
    {
        super(0xFF000000);
        wait = true;
        screenFlash = new CitroSprite(0, 0);
        screenFlash.makeGraphic(400, 240, 0xFFFFFFFF);
        screenFlash.alpha = 0;
        screenFlash.bottom = false;

        playerSprite = new CitroSprite(48, 60);
        playerSprite.loadGraphic(AssetPaths.player__t3x);
        playerSprite.setSourceRect(0, 0, 19, 38);
        playerSprite.setFrame(5);
        playerSprite.bottom = false;
        add(playerSprite);

        enemySprite = new CitroSprite(268, 50);
        enemySprite.loadGraphic(AssetPaths.enemy__t3x);
        enemySprite.setSourceRect(0, 0, 21, 40);
        enemySprite.setFrame(4);
        enemySprite.bottom = false;
        add(enemySprite);

        playerHealthCounter = new CitroText(playerSprite.x, playerSprite.y + playerSprite.height + 100, "20 / 20");
        playerHealthCounter.alignment = CENTER;
        playerHealthCounter.bottom = false;
        add(playerHealthCounter);

        enemyHealthBar = new CitroBar(0, 0, 210, -60);
        enemyHealthBar.min = 0; enemyHealthBar.max = 100; enemyHealthBar.value = 100;
        enemyHealthBar.bottom = false;
        add(enemyHealthBar);

        spareBarGame = new CitroBar(0, 0, 210, -80);
        spareBarGame.min = 0; spareBarGame.max = 100; spareBarGame.value = 0;
        spareBarGame.bottom = false;
        add(spareBarGame);

        tpBar = new CitroBar(0, 0, 110, -120);
        tpBar.min = 0; tpBar.max = 100; tpBar.value = 0;
        tpBar.bottom = false;
        add(tpBar);

        tpText = new CitroText(tpBar.x, tpBar.y - 14, "TP: 0");
        tpText.alignment = CENTER;
        tpText.bottom = false;
        add(tpText);

        battleBox = new CitroSprite(BOX_X, BOX_Y);
        battleBox.makeGraphic(BOX_W, BOX_H, 0xFFFFFFFF);
        battleBox.bottom = false;
        battleBox.visible = false;
        add(battleBox);

        innerBox = new CitroSprite(BOX_X + 4, BOX_Y + 4);
        innerBox.makeGraphic(BOX_W - 8, BOX_H - 8, 0xFF000000);
        innerBox.bottom = false;
        innerBox.visible = false;
        add(innerBox);

        soul = new CitroSprite(0, 0);
        soul.loadGraphic("romfs:/assets/images/pointer.t3x");
        soul.scale.x = 0.6; soul.scale.y = 0.6;
        soul.bottom = false;
        soul.visible = false;
        add(soul);

        ghostSoul = new CitroSprite(0, 0);
        ghostSoul.loadGraphic("romfs:/assets/images/pointer.t3x");
        ghostSoul.scale.x = 0.6; ghostSoul.scale.y = 0.6;
        ghostSoul.color = 0x80FFFFFF;
        ghostSoul.bottom = false;
        ghostSoul.visible = false;
        add(ghostSoul);

        bullets = new CitroGroup();
        bullets.bottom = false;
        add(bullets);

        damages = [new CitroText(0, 0, ""), new CitroText(0, 0, "")];
        for (d in damages) {
            d.color = 0xFFFFFFFF;
            d.setBorderStyle(0xFFFF0000, 1, SHADOW);
            d.alignment = CENTER;
            d.visible = false;
            d.bottom = false;
            add(d);
        }

        spare = [new CitroText(0, 0, ""), new CitroText(0, 0, "")];
        for (b in spare) {
            b.color = 0xFFFFFF00;
            b.setBorderStyle(0xFF000000, 1, SHADOW);
            b.alignment = CENTER;
            b.visible = false;
            b.bottom = false;
            add(b);
        }

        results = new CitroText(200 - 108, 12, "");
        results.alignment = CENTER;
        results.color = 0xFFFFFF00;
        results.setBorderStyle(0xFF808080, 1, SHADOW);
        results.visible = false;
        results.bottom = false;
        add(results);

        cursor = new CitroSprite(0, 0);
        cursor.loadGraphic("romfs:/assets/images/pointer.t3x");
        cursor.bottom = true;
        cursor.visible = false;
        add(cursor);

        choices = new Map();
        var buttonX:Float = 170;
        var buttonY:Float = 20;
        choices[FIGHT] = new CitroText(buttonX, buttonY, "FIGHT");
        choices[ACT]   = new CitroText(buttonX, buttonY + 30, "ACT");
        choices[ITEM]  = new CitroText(buttonX, buttonY + 60, "ITEM");
        choices[SPARE] = new CitroText(buttonX, buttonY + 90, "SPARE");
        choices[FLEE]  = new CitroText(buttonX, buttonY + 120, "FLEE");
        for (c in choices) { c.bottom = true; c.visible = false; add(c); }

        combatText = new CitroText(10, 165, "");
        combatText.bottom = true;
        combatText.visible = false;
        add(combatText);
        add(screenFlash);

        vs_susie = CitroG.sound.load(AssetPaths.vs_susie__cwav); vs_susie.looped = true;
        fledSound = CitroG.sound.load(AssetPaths.fled__cwav);
        hurtSound = CitroG.sound.load(AssetPaths.hurt__cwav);
        loseSound = CitroG.sound.load(AssetPaths.LOSE__cwav);
        missSound = CitroG.sound.load(AssetPaths.miss__cwav);
        selectSound = CitroG.sound.load(AssetPaths.select__cwav);
        winSound = CitroG.sound.load(AssetPaths.win__cwav);
        battle = CitroG.sound.load(AssetPaths.battle__cwav); battle.looped = true;
    }

    function setBoxReveal(s:Float)
    {
        var cx = BOX_X + BOX_W / 2;
        var cy = BOX_Y + BOX_H / 2;
        battleBox.scale.x = s; battleBox.scale.y = s;
        innerBox.scale.x = s;  innerBox.scale.y = s;
        battleBox.x = cx - (BOX_W / 2) * s;
        battleBox.y = cy - (BOX_H / 2) * s;
        innerBox.x = cx - ((BOX_W - 8) / 2) * s;
        innerBox.y = cy - ((BOX_H - 8) / 2) * s;
    }

    function fadeMembers(v:Float)
    {
        for (m in members) {
            if (m != screenFlash) m.alpha = v;
        }
    }

    public function initCombat(playerHealth:Int, enemy:Enemy)
    {
        this.playerHealth = playerHealth;
        this.enemy = enemy;
        this.outcome = NONE;
        this.battleState = 0;
        this.finished = false;
        this.spareBar = 0;
        this.tp = 0;
        updatePlayerHealth();
        updateTP();

        enemyMaxHealth = enemyHealth = (enemy.type == EnemyType.BOSS) ? 20 : 10;
        enemyHealthBar.value = 100;
        spareBarGame.value = 0;
        
        if (enemy.type == EnemyType.BOSS) {
            enemySprite.loadGraphic(AssetPaths.boss__t3x);
            enemySprite.setSourceRect(0, 0, 25, 46);
            enemySprite.setFrame(1);
        } else {
            enemySprite.loadGraphic(AssetPaths.enemy__t3x);
            enemySprite.setSourceRect(0, 0, 21, 40);
            enemySprite.setFrame(4);
        }

        enemyHealthBar.x = enemySprite.x - 5;
        enemyHealthBar.y = enemySprite.y + enemySprite.height + 6;
        spareBarGame.x = enemySprite.x - 5;
        spareBarGame.y = enemyHealthBar.y + 16;
        tpBar.x = enemySprite.x - 5;
        tpBar.y = spareBarGame.y + 16;
        tpText.x = tpBar.x;
        tpText.y = tpBar.y - 14;

        wait = true;
        results.text = "";
        combatText.text = "What will you do?";

        selected = FIGHT;
        moveCursorToChoice();

        for (m in members) { m.alpha = 0; m.visible = true; }
        results.visible = false;
        soul.visible = false;
        ghostSoul.visible = false;
        battleBox.visible = false;
        innerBox.visible = false;
        setBoxReveal(0);
        cursor.visible = true;
        for (c in choices) c.visible = true;
        for (d in damages) d.visible = false;
        for (s in spare) s.visible = false;
        screenFlash.alpha = 0;

        CitroTween.tweenNumber(0, 1, 0.66, {
            ease: CitroEase.CIRC_OUT,
            onComplete: finishFadeIn,
            onUpdate: fadeMembers
        });

        if (enemy.type == EnemyType.REGULAR) battle.play(true);
        else vs_susie.play(true);
    }

    function updateTP()
    {
        tpBar.value = tp;
        tpText.text = "TP: " + tp;
    }

    function finishFadeIn() { wait = false; selectSound.play(); }

    function updatePlayerHealth() { playerHealthCounter.text = playerHealth + " / 20"; }

    override public function update(delta:Int):Void
    {
        if (!wait) {
            var elapsed = delta / 1000.0;
            if (battleState == 0) updatePlayerTurnInput();
            else updateEnemyTurn(elapsed);
        }
        super.update(delta);
    }

    function updatePlayerTurnInput()
    {
        var up = HID.keyPressed(HIDKey.UP);
        var down = HID.keyPressed(HIDKey.DOWN);
        var fire = HID.keyPressed(HIDKey.A | HIDKey.B | HIDKey.START);

        if (fire) { selectSound.play(); makeChoice(); }
        else if (up || down) {
            selected = switch (selected) {
                case FIGHT: if (up) FLEE else ACT;
                case ACT:   if (up) FIGHT else ITEM;
                case ITEM:  if (up) ACT else SPARE;
                case SPARE: if (up) ITEM else FLEE;
                case FLEE:  if (up) SPARE else FIGHT;
            };
            selectSound.play();
            moveCursorToChoice();
        }
    }

    function moveCursorToChoice()
    {
        cursor.x = choices[selected].x - 22;
        cursor.y = choices[selected].y + 2;
    }

    function makeChoice()
    {
        cursor.visible = false;
        switch (selected) {
            case FIGHT:
                var totalDmg = 0;
                for (i in 0...5) {
                    if (Math.random() < 0.85) {
                        totalDmg++;
                        var dmgText = new CitroText(enemySprite.x + 2 + (i * 8), enemySprite.y + 4 - (i * 10), "5");
                        dmgText.color = 0xFFFFFFFF;
                        dmgText.setBorderStyle(0xFFFF0000, 1, SHADOW);
                        dmgText.alignment = CENTER;
                        dmgText.bottom = false;
                        dmgText.alpha = 1;
                        add(dmgText);
                        CitroTween.tweenObject(dmgText, {y: dmgText.y - 20, alpha: 0}, 0.8, {
                            ease: CitroEase.CIRC_OUT,
                            onComplete: function() { remove(dmgText, true); }
                        });
                    }
                }
                if (totalDmg > 0) {
                    hurtSound.play();
                    enemyHealth -= totalDmg;
                    if (enemyHealth < 0) enemyHealth = 0;
                    enemyHealthBar.value = (enemyHealth / enemyMaxHealth) * 100;
                    CitroTween.tweenObject(enemySprite, {x: enemySprite.x + 4}, 0.1, {
                        onComplete: function() { CitroTween.tweenObject(enemySprite, {x: enemySprite.x - 4}, 0.1); }
                    });
                } else {
                    missSound.play();
                }
                if (enemyHealth > 0) {
                    wait = true;
                    CitroTween.timer(1.0, function() { startEnemyTurn(); });
                } else {
                    endCombat(VICTORY);
                }

            case ACT:
                spareBar += 25;
                if (spareBar > 100) spareBar = 100;
                spareBarGame.value = spareBar;
                spare[1].x = enemySprite.x + 2; spare[1].y = enemySprite.y + 4;
                spare[1].text = "ACTED!";
                spare[1].alpha = 0; spare[1].visible = true;
                CitroTween.tweenNumber(0, 1, 0.2, {ease: CitroEase.CIRC_INOUT, onComplete: doneSpareIn,
                    onUpdate: function(v) { spare[1].alpha = v; }});
                combatText.text = "You acted nicely. The enemy seems pleased.";

            case ITEM:
                playerHealth = Std.int(Math.min(playerHealth + 10, 20));
                updatePlayerHealth();
                combatText.text = "You used an item. HP restored!";
                startEnemyTurn();

            case SPARE:
                if (spareBar >= 100) endCombat(SPARED);
                else { combatText.text = "The enemy is not ready to be spared."; startEnemyTurn(); }

            case FLEE:
                if (Math.random() < 0.50) endCombat(ESCAPE);
                else { combatText.text = "Couldn't escape!"; startEnemyTurn(); }
        }
    }

    function startEnemyTurn()
    {
        if (outcome != NONE) return;
        battleState = 1; turnTimer = 0; bulletTimer = 0; wait = true;

        for (c in choices) c.visible = false;
        cursor.visible = false;
        combatText.text = "...";

        battleBox.visible = true;
        innerBox.visible = true;
        setBoxReveal(0);
        CitroTween.tweenNumber(0, 1, 0.35, {
            ease: CitroEase.CIRC_OUT,
            onUpdate: setBoxReveal,
            onComplete: function() {
                var px = playerSprite.x + playerSprite.width / 2 - 5;
                var py = playerSprite.y + playerSprite.height / 2 - 5;
                soul.x = px; soul.y = py; soul.alpha = 1; soul.visible = true;
                ghostSoul.x = px; ghostSoul.y = py; ghostSoul.visible = true;
                CitroTween.tweenObject(soul, {x: BOX_X + BOX_W / 2 - 5, y: BOX_Y + BOX_H / 2 - 5}, 0.4, {
                    ease: CitroEase.CUBE_OUT,
                    onComplete: function() { wait = false; }
                });
            }
        });
    }

    function updateEnemyTurn(elapsed:Float)
    {
        turnTimer += elapsed; bulletTimer += elapsed;
        var speed = 140.0 * elapsed;
        if (HID.keyHeld(HIDKey.UP)) soul.y -= speed;
        if (HID.keyHeld(HIDKey.DOWN)) soul.y += speed;
        if (HID.keyHeld(HIDKey.LEFT)) soul.x -= speed;
        if (HID.keyHeld(HIDKey.RIGHT)) soul.x += speed;
        var soulW = 16 * 0.6;
        var soulH = 16 * 0.6;
        var minX = BOX_X + 4, maxX = BOX_X + BOX_W - 4 - soulW;
        var minY = BOX_Y + 4, maxY = BOX_Y + BOX_H - 4 - soulH;
        if (soul.x < minX) soul.x = minX; if (soul.x > maxX) soul.x = maxX;
        if (soul.y < minY) soul.y = minY; if (soul.y > maxY) soul.y = maxY;
        ghostSoul.x += (soul.x - ghostSoul.x) * 0.15;
        ghostSoul.y += (soul.y - ghostSoul.y) * 0.15;

        if (bulletTimer > 0.3) {
            bulletTimer = 0;
            spawnBullet();
            if (Math.random() < 0.3) {
                spawnBullet();
            }
        }

        for (b in bullets.members) {
            if (b.exists) {
                b.y += 90 * elapsed;
                b.x += Math.sin(b.y * 0.08 + turnTimer) * 50 * elapsed;
                var dx = ghostSoul.x - b.x;
                var dy = ghostSoul.y - b.y;
                var dist = Math.sqrt(dx * dx + dy * dy);
                if (dist < 18 && dist > 6 && tp < 100) {
                    tp += 2;
                    if (tp > 100) tp = 100;
                    updateTP();
                    ghostSoul.alpha = 1;
                    CitroTween.tweenObject(ghostSoul, {alpha: 0.5}, 0.2, {ease: CitroEase.LINEAR});
                }

                if (CitroG.overlaps(soul, b)) { 
                    b.exists = false; 
                    playerHit(); 
                }
                if (b.y > BOX_Y + BOX_H) b.exists = false;
            }
        }
        
        if (turnTimer >= 4.5) endEnemyTurn();
    }

    function spawnBullet()
    {
        var b:CitroSprite = cast bullets.recycle(CitroSprite);
        b.makeGraphic(8, 8, 0xFFFFFFFF);
        b.x = BOX_X + 4 + Math.random() * (BOX_W - 12);
        b.y = BOX_Y + 4;
        b.bottom = false;
        b.exists = true; b.visible = true;
    }

    function playerHit()
    {
        hurtSound.play();
        playerHealth--; updatePlayerHealth();
        soul.alpha = 0.4;
        CitroTween.tweenObject(soul, {alpha: 1}, 0.2, {ease: CitroEase.LINEAR});
        if (playerHealth <= 0) endCombat(DEFEAT);
    }

    function endEnemyTurn()
    {
        battleState = 0; wait = true;
        for (b in bullets.members) b.exists = false;

        var px = playerSprite.x + playerSprite.width / 2 - 5;
        var py = playerSprite.y + playerSprite.height / 2 - 5;
        CitroTween.tweenObject(soul, {x: px, y: py}, 0.4, {
            ease: CitroEase.CUBE_IN,
            onComplete: function() {
                soul.visible = false;
                ghostSoul.visible = false;
                CitroTween.tweenNumber(1, 0, 0.25, {
                    ease: CitroEase.CIRC_IN,
                    onUpdate: setBoxReveal,
                    onComplete: function() {
                        battleBox.visible = false;
                        innerBox.visible = false;
                        for (c in choices) c.visible = true;
                        cursor.visible = true;
                        moveCursorToChoice();
                        combatText.text = "What will you do?";
                        wait = false;
                    }
                });
            }
        });
    }

    function doneSpareIn()
    {
        CitroTween.tweenNumber(1, 0, 0.66, {ease: CitroEase.CIRC_INOUT, startDelay: 1,
            onComplete: doneSpareOut, onUpdate: function(v) { spare[1].alpha = v; }});
    }
    function doneSpareOut()
    {
        spare[1].visible = false; spare[1].text = "";
        if (playerHealth <= 0) endCombat(DEFEAT);
        else if (enemyHealth <= 0) endCombat(VICTORY);
        else startEnemyTurn();
    }

    function endCombat(result:Outcome)
    {
        outcome = result;
        if (enemy.type == EnemyType.REGULAR) battle.stop(); else vs_susie.stop();
        soul.visible = false; cursor.visible = false;
        ghostSoul.visible = false;

        switch (outcome) {
            case DEFEAT: loseSound.play(); results.text = "DEFEAT!";
            case VICTORY: winSound.play(); results.text = "VICTORY!";
            case SPARED: fledSound.play(); results.text = "SPARED!";
            case ESCAPE: fledSound.play(); results.text = "ESCAPED!";
            default:
        }
        results.visible = true; results.alpha = 0;
        CitroTween.tweenObject(results, {alpha: 1}, 0.66, {ease: CitroEase.CIRC_INOUT, onComplete: doneResultsIn});
    }

    function doneResultsIn()
    {
        CitroTween.tweenNumber(1, 0, 0.66, {ease: CitroEase.CIRC_OUT, startDelay: 1,
            onComplete: finishFadeOut, onUpdate: fadeMembers});
    }

    function finishFadeOut() { finished = true; }
}