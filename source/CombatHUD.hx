package;

import g2x.G2;
import g2x.G2Color;
import g2x.G2Sound;
import g2x.G2Tween.G2Ease;
import g2x.G2Tween;
import g2x.G2Bar;
import g2x.G2Group;
import g2x.G2Sprite;
import g2x.G2Text;
import g2x.G2SubState;
import g2x.G2Input;
import Enemy.EnemyType;

enum Outcome { NONE; ESCAPE; VICTORY; SPARED; DEFEAT; }
enum Choice { FIGHT; ACT; ITEM; SPARE; FLEE; }

class CombatHUD extends G2SubState
{
    public var enemy:Enemy;
    public var playerHealth(default, null):Int;
    public var outcome(default, null):Outcome;
    public var finished(default, null):Bool = false;

    var playerSprite:G2Sprite;
    var enemySprite:G2Sprite;
    var enemyHealthBar:G2Bar;
    var spareBarGame:G2Bar;
    var tpBar:G2Bar;
    var tpText:G2Text;
    var playerHealthCounter:G2Text;
    var damages:Array<G2Text>;
    var spare:Array<G2Text>;
    var results:G2Text;
    var screenFlash:G2Sprite;

    var battleBox:G2Sprite;
    var innerBox:G2Sprite;
    var soul:G2Sprite;
    var ghostSoul:G2Sprite;
    var bullets:G2Group;

    var cursor:G2Sprite;
    var choices:Map<Choice, G2Text>;
    var selected:Choice;
    var combatText:G2Text;
    var hintText:G2Text;

    var spareBar:Int;
    var tp:Int = 0;
    var enemyHealth:Int;
    var enemyMaxHealth:Int;
    var battleState:Int = 0;
    var turnTimer:Float = 0;
    var bulletTimer:Float = 0;
    var wait:Bool = true;
    var grazeCounts:Array<{b:G2Sprite, c:Int}>;

    static inline var S:Float = 1.5;
    static inline var BOX_X:Float = 140 * S;
    static inline var BOX_Y:Float = 64 * S;
    static inline var BOX_W:Float = 120 * S;
    static inline var BOX_H:Float = 120 * S;

    var vs_susie:G2Sound;
    var fledSound:G2Sound;
    var hurtSound:G2Sound;
    var loseSound:G2Sound;
    var missSound:G2Sound;
    var selectSound:G2Sound;
    var winSound:G2Sound;
    var battle:G2Sound;

    public function new()
    {
        super(0xFF000000);
        wait = true;
        screenFlash = new G2Sprite(0, 0);
        screenFlash.makeGraphic(G2.WIDTH, G2.HEIGHT, 0xFFFFFFFF);
        screenFlash.alpha = 0;
        screenFlash.bottom = false;

        playerSprite = new G2Sprite(48 * S, 60 * S);
        playerSprite.loadGraphic(AssetPaths.player__png);
        playerSprite.setSourceRect(0, 0, 19, 38);
        playerSprite.setFrame(5);
        playerSprite.scale.x = S; playerSprite.scale.y = S;
        playerSprite.bottom = false;
        add(playerSprite);

        enemySprite = new G2Sprite(268 * S, 50 * S);
        enemySprite.loadGraphic(AssetPaths.enemy__png);
        enemySprite.setSourceRect(0, 0, 21, 40);
        enemySprite.setFrame(4);
        enemySprite.scale.x = S; enemySprite.scale.y = S;
        enemySprite.bottom = false;
        add(enemySprite);

        playerHealthCounter = new G2Text(playerSprite.x, playerSprite.y + (playerSprite.height * S) + 100 * S, "20 / 20");
        playerHealthCounter.scale.x = S; playerHealthCounter.scale.y = S;
        playerHealthCounter.alignment = CENTER;
        playerHealthCounter.bottom = false;
        add(playerHealthCounter);

        enemyHealthBar = new G2Bar(0, 0, 210 * S, -60 * S);
        enemyHealthBar.min = 0; enemyHealthBar.max = 100; enemyHealthBar.value = 100;
        enemyHealthBar.bottom = false;
        add(enemyHealthBar);

        spareBarGame = new G2Bar(0, 0, 210 * S, -80 * S);
        spareBarGame.min = 0; spareBarGame.max = 100; spareBarGame.value = 0;
        spareBarGame.bottom = false;
        add(spareBarGame);

        tpBar = new G2Bar(0, 0, 110 * S, -120 * S);
        tpBar.min = 0; tpBar.max = 100; tpBar.value = 0;
        tpBar.bottom = false;
        add(tpBar);

        tpText = new G2Text(tpBar.x, tpBar.y - 14 * S, "TP: 0");
        tpText.scale.x = S; tpText.scale.y = S;
        tpText.alignment = CENTER;
        tpText.bottom = false;
        add(tpText);

        battleBox = new G2Sprite(BOX_X, BOX_Y);
        battleBox.makeGraphic(BOX_W, BOX_H, 0xFFFFFFFF);
        battleBox.bottom = false;
        battleBox.visible = false;
        add(battleBox);

        innerBox = new G2Sprite(BOX_X + 4 * S, BOX_Y + 4 * S);
        innerBox.makeGraphic(BOX_W - 8 * S, BOX_H - 8 * S, 0xFF000000);
        innerBox.bottom = false;
        innerBox.visible = false;
        add(innerBox);

        soul = new G2Sprite(0, 0);
        soul.loadGraphic("romfs:/assets/images/pointer.png");
        soul.scale.x = 0.6 * S; soul.scale.y = 0.6 * S;
        soul.bottom = false;
        soul.visible = false;
        add(soul);

        ghostSoul = new G2Sprite(0, 0);
        ghostSoul.loadGraphic("romfs:/assets/images/pointer.png");
        ghostSoul.scale.x = 0.6 * S; ghostSoul.scale.y = 0.6 * S;
        ghostSoul.color = 0x80FFFFFF;
        ghostSoul.bottom = false;
        ghostSoul.visible = false;
        add(ghostSoul);

        bullets = new G2Group();
        bullets.bottom = false;
        add(bullets);

        damages = [new G2Text(0, 0, ""), new G2Text(0, 0, "")];
        for (d in damages) {
            d.color = 0xFFFFFFFF;
            d.setBorderStyle(0xFFFF0000, 1, SHADOW);
            d.scale.x = S; d.scale.y = S;
            d.alignment = CENTER;
            d.visible = false;
            d.bottom = false;
            add(d);
        }

        spare = [new G2Text(0, 0, ""), new G2Text(0, 0, "")];
        for (b in spare) {
            b.color = 0xFFFFFF00;
            b.setBorderStyle(0xFF000000, 1, SHADOW);
            b.scale.x = S; b.scale.y = S;
            b.alignment = CENTER;
            b.visible = false;
            b.bottom = false;
            add(b);
        }

        results = new G2Text((200 - 108) * S, 12 * S, "");
        results.scale.x = S; results.scale.y = S;
        results.alignment = CENTER;
        results.color = 0xFFFFFF00;
        results.setBorderStyle(0xFF808080, 1, SHADOW);
        results.visible = false;
        results.bottom = false;
        add(results);

        cursor = new G2Sprite(0, 0);
        cursor.loadGraphic("romfs:/assets/images/pointer.png");
        cursor.scale.x = S; cursor.scale.y = S;
        cursor.bottom = true;
        cursor.visible = false;
        add(cursor);

        choices = new Map();
        var buttonX:Float = 170 * S;
        var buttonY:Float = 20 * S;
        choices[FIGHT] = new G2Text(buttonX, buttonY, "FIGHT");
        choices[ACT]   = new G2Text(buttonX, buttonY + 30 * S, "ACT");
        choices[ITEM]  = new G2Text(buttonX, buttonY + 60 * S, "ITEM");
        choices[SPARE] = new G2Text(buttonX, buttonY + 90 * S, "SPARE");
        choices[FLEE]  = new G2Text(buttonX, buttonY + 120 * S, "FLEE");
        for (c in choices) { c.scale.x = S; c.scale.y = S; c.bottom = true; c.visible = false; add(c); }

        combatText = new G2Text(10 * S, 165 * S, "");
        combatText.scale.x = S; combatText.scale.y = S;
        combatText.bottom = true;
        combatText.visible = false;
        add(combatText);

        hintText = new G2Text(10 * S, 230 * S, "");
        hintText.scale.x = 1.0; hintText.scale.y = 1.0;
        hintText.color = 0xFF808080;
        hintText.bottom = true;
        hintText.visible = false;
        add(hintText);
        add(screenFlash);

        vs_susie = G2.sound.load(AssetPaths.vs_susie__ogg); vs_susie.looped = true;
        fledSound = G2.sound.load(AssetPaths.fled__wav);
        hurtSound = G2.sound.load(AssetPaths.hurt__wav);
        loseSound = G2.sound.load(AssetPaths.LOSE__ogg);
        missSound = G2.sound.load(AssetPaths.miss__wav);
        selectSound = G2.sound.load(AssetPaths.select__wav);
        winSound = G2.sound.load(AssetPaths.win__wav);
        battle = G2.sound.load(AssetPaths.battle__ogg); battle.looped = true;
    }

    function setBoxReveal(s:Float)
    {
        var cx = BOX_X + BOX_W / 2;
        var cy = BOX_Y + BOX_H / 2;
        battleBox.scale.x = s; battleBox.scale.y = s;
        innerBox.scale.x = s;  innerBox.scale.y = s;
        battleBox.x = cx - (BOX_W / 2) * s;
        battleBox.y = cy - (BOX_H / 2) * s;
        innerBox.x = cx - ((BOX_W - 8 * S) / 2) * s;
        innerBox.y = cy - ((BOX_H - 8 * S) / 2) * s;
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
        this.grazeCounts = [];
        updatePlayerHealth();
        updateTP();

        enemyMaxHealth = enemyHealth = (enemy.type == EnemyType.BOSS) ? 20 : 10;
        enemyHealthBar.value = 100;
        spareBarGame.value = 0;
        
        if (enemy.type == EnemyType.BOSS) {
            enemySprite.loadGraphic(AssetPaths.boss__png);
            enemySprite.setSourceRect(0, 0, 25, 46);
            enemySprite.setFrame(1);
        } else {
            enemySprite.loadGraphic(AssetPaths.enemy__png);
            enemySprite.setSourceRect(0, 0, 21, 40);
            enemySprite.setFrame(4);
        }

        enemyHealthBar.x = enemySprite.x - 5 * S;
        enemyHealthBar.y = enemySprite.y + (enemySprite.height * S) + 6 * S;
        spareBarGame.x = enemySprite.x - 5 * S;
        spareBarGame.y = enemyHealthBar.y + 16 * S;
        tpBar.x = enemySprite.x - 5 * S;
        tpBar.y = spareBarGame.y + 16 * S;
        tpText.x = tpBar.x;
        tpText.y = tpBar.y - 14 * S;

        wait = true;
        results.text = "";
        combatText.text = "What will you do?";
        hintText.text = "D-Pad: Select    2/A: Confirm    1/B: Back";
        hintText.visible = true;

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

        G2Tween.tweenNumber(0, 1, 0.66, {
            ease: G2Ease.CIRC_OUT,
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
        var up = G2Input.keyPressed(G2Key.UP);
        var down = G2Input.keyPressed(G2Key.DOWN);
        var fire = G2Input.keyPressed(G2Key.A | G2Key.START);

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
        cursor.x = choices[selected].x - 22 * S;
        cursor.y = choices[selected].y + 2 * S;
    }

    function makeChoice()
    {
        cursor.visible = false;
        for (c in choices) c.visible = false;
        switch (selected) {
            case FIGHT:
                var totalDmg = 0;
                for (i in 0...5) {
                    if (Math.random() < 0.85) {
                        totalDmg++;
                        var dmgText = new G2Text(enemySprite.x + 2 * S + (i * 8 * S), enemySprite.y + 4 * S - (i * 10 * S), "5");
                        dmgText.scale.x = S; dmgText.scale.y = S;
                        dmgText.color = 0xFFFFFFFF;
                        dmgText.setBorderStyle(0xFFFF0000, 1, SHADOW);
                        dmgText.alignment = CENTER;
                        dmgText.bottom = false;
                        dmgText.alpha = 1;
                        add(dmgText);
                        G2Tween.tweenObject(dmgText, {y: dmgText.y - 20 * S, alpha: 0}, 0.8, {
                            ease: G2Ease.CIRC_OUT,
                            onComplete: function() { remove(dmgText, true); }
                        });
                    }
                }
                if (totalDmg > 0) {
                    hurtSound.play();
                    enemyHealth -= totalDmg;
                    if (enemyHealth < 0) enemyHealth = 0;
                    enemyHealthBar.value = (enemyHealth / enemyMaxHealth) * 100;
                    G2Tween.tweenObject(enemySprite, {x: enemySprite.x + 4 * S}, 0.1, {
                        onComplete: function() { G2Tween.tweenObject(enemySprite, {x: enemySprite.x - 4 * S}, 0.1); }
                    });
                } else {
                    missSound.play();
                }
                if (enemyHealth > 0) {
                    wait = true;
                    G2Tween.timer(1.0, function() { startEnemyTurn(); });
                } else {
                    endCombat(VICTORY);
                }

            case ACT:
                spareBar += 25;
                if (spareBar > 100) spareBar = 100;
                spareBarGame.value = spareBar;
                spare[1].x = enemySprite.x + 2 * S; spare[1].y = enemySprite.y + 4 * S;
                spare[1].text = "ACTED!";
                spare[1].alpha = 0; spare[1].visible = true;
                G2Tween.tweenNumber(0, 1, 0.2, {ease: G2Ease.CIRC_INOUT, onComplete: doneSpareIn,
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
        // Hide the action text while the enemy attacks - it is restored
        // when the player turn comes back.
        combatText.text = "";
        combatText.visible = false;
        hintText.visible = false;

        battleBox.visible = true;
        innerBox.visible = true;
        setBoxReveal(0);
        G2Tween.tweenNumber(0, 1, 0.35, {
            ease: G2Ease.CIRC_OUT,
            onUpdate: setBoxReveal,
            onComplete: function() {
                final soulHalf = (16 * 0.6 * S) / 2;
                var px = playerSprite.x + (playerSprite.width * S) / 2 - soulHalf;
                var py = playerSprite.y + (playerSprite.height * S) / 2 - soulHalf;
                soul.x = px; soul.y = py; soul.alpha = 1; soul.visible = true;
                ghostSoul.x = px; ghostSoul.y = py; ghostSoul.visible = false;
                ghostSoul.color = 0xFFFFFFFF;
                grazeCounts = [];
                G2Tween.tweenObject(soul, {x: BOX_X + BOX_W / 2 - soulHalf, y: BOX_Y + BOX_H / 2 - soulHalf}, 0.4, {
                    ease: G2Ease.CUBE_OUT,
                    onComplete: function() { wait = false; }
                });
            }
        });
    }

    function updateEnemyTurn(elapsed:Float)
    {
        turnTimer += elapsed; bulletTimer += elapsed;
        var speed = 140.0 * S * elapsed;
        if (G2Input.keyHeld(G2Key.UP)) soul.y -= speed;
        if (G2Input.keyHeld(G2Key.DOWN)) soul.y += speed;
        if (G2Input.keyHeld(G2Key.LEFT)) soul.x -= speed;
        if (G2Input.keyHeld(G2Key.RIGHT)) soul.x += speed;
        var soulW = 16 * 0.6 * S;
        var soulH = 16 * 0.6 * S;
        var minX = BOX_X + 4 * S; var maxX = BOX_X + BOX_W - 4 * S - soulW;
        var minY = BOX_Y + 4 * S; var maxY = BOX_Y + BOX_H - 4 * S - soulH;
        if (soul.x < minX) soul.x = minX; if (soul.x > maxX) soul.x = maxX;
        if (soul.y < minY) soul.y = minY; if (soul.y > maxY) soul.y = maxY;
        ghostSoul.x = soul.x;
        ghostSoul.y = soul.y;

        if (bulletTimer > 0.3) {
            bulletTimer = 0;
            spawnBullet();
            if (Math.random() < 0.3) {
                spawnBullet();
            }
        }

        var grazingAny = false;
        for (b in bullets.members) {
            if (b.exists) {
                var spriteB:G2Sprite = cast b;
                b.y += 90 * S * elapsed;
                b.x += Math.sin(b.y * 0.08 / S + turnTimer) * 50 * S * elapsed;
                var dx = soul.x - b.x;
                var dy = soul.y - b.y;
                var dist = Math.sqrt(dx * dx + dy * dy);
                final grazeOuter = 20 * S;
                final grazeInner = 7 * S;
                if (dist < grazeOuter && dist > grazeInner) {
                    grazingAny = true;
                    // Count how many times we've grazed this specific bullet.
                    var grazeCount = 0;
                    if (grazeCounts != null) {
                        for (g in grazeCounts) {
                            if (g.b == spriteB) { grazeCount = g.c; break; }
                        }
                    }
                    // New bullet graze starts white and gives more TP; repeated
                    // graze on the same bullet gives less TP and turns redder.
                    final gain = Std.int(Math.max(0, 2 - grazeCount));
                    if (gain > 0 && tp < 100) {
                        tp += gain;
                        if (tp > 100) tp = 100;
                        updateTP();
                    }
                    if (grazeCounts != null) {
                        var found = false;
                        for (g in grazeCounts) { if (g.b == spriteB) { g.c = grazeCount + 1; found = true; break; } }
                        if (!found) grazeCounts.push({b: spriteB, c: 1});
                    }
                    // White on first graze, increasingly red as graze count rises.
                    final redness = Std.int(Math.min(255, grazeCount * 80));
                    final greenBlue = 255 - redness;
                    ghostSoul.color = (0xFF << 24) | (0xFF << 16) | (greenBlue << 8) | greenBlue;
                    ghostSoul.alpha = 1;
                }

                if (G2.overlaps(soul, b)) { 
                    b.exists = false; 
                    playerHit(); 
                }
                if (b.y > BOX_Y + BOX_H) b.exists = false;
            }
        }
        ghostSoul.visible = grazingAny;
        
        if (turnTimer >= 4.5) endEnemyTurn();
    }

    function spawnBullet()
    {
        var b:G2Sprite = cast bullets.recycle(G2Sprite);
        b.makeGraphic(8 * S, 8 * S, 0xFFFFFFFF);
        b.x = BOX_X + 4 * S + Math.random() * (BOX_W - 12 * S);
        b.y = BOX_Y + 4 * S;
        b.bottom = false;
        b.exists = true; b.visible = true;
    }

    function playerHit()
    {
        hurtSound.play();
        playerHealth--; updatePlayerHealth();
        soul.alpha = 0.4;
        G2Tween.tweenObject(soul, {alpha: 1}, 0.2, {ease: G2Ease.LINEAR});
        if (playerHealth <= 0) endCombat(DEFEAT);
    }

    function endEnemyTurn()
    {
        battleState = 0; wait = true;
        for (b in bullets.members) b.exists = false;

        final soulHalf = (16 * 0.6 * S) / 2;
        var px = playerSprite.x + (playerSprite.width * S) / 2 - soulHalf;
        var py = playerSprite.y + (playerSprite.height * S) / 2 - soulHalf;
        G2Tween.tweenObject(soul, {x: px, y: py}, 0.4, {
            ease: G2Ease.CUBE_IN,
            onComplete: function() {
                soul.visible = false;
                ghostSoul.visible = false;
                G2Tween.tweenNumber(1, 0, 0.25, {
                    ease: G2Ease.CIRC_IN,
                    onUpdate: setBoxReveal,
                    onComplete: function() {
                        battleBox.visible = false;
                        innerBox.visible = false;
                        for (c in choices) c.visible = true;
                        cursor.visible = true;
                        moveCursorToChoice();
                        combatText.text = "What will you do?";
                        combatText.visible = true;
                        hintText.text = "D-Pad: Select    2/A: Confirm    1/B: Back";
                        hintText.visible = true;
                        wait = false;
                    }
                });
            }
        });
    }

    function doneSpareIn()
    {
        G2Tween.tweenNumber(1, 0, 0.66, {ease: G2Ease.CIRC_INOUT, startDelay: 1,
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
        G2Tween.tweenObject(results, {alpha: 1}, 0.66, {ease: G2Ease.CIRC_INOUT, onComplete: doneResultsIn});
    }

    function doneResultsIn()
    {
        G2Tween.tweenNumber(1, 0, 0.66, {ease: G2Ease.CIRC_OUT, startDelay: 1,
            onComplete: finishFadeOut, onUpdate: fadeMembers});
    }

    function finishFadeOut() { finished = true; }
}