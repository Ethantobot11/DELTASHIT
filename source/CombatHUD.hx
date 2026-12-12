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
import haxe3ds.services.HID;
import Enemy.EnemyType;

enum Outcome { NONE; ESCAPE; VICTORY; SPARED; DEFEAT; }
enum Choice { FIGHT; ACT; ITEM; SPARE; FLEE; }

class CombatHUD extends CitroGroup
{
    public var enemy:Enemy;
    public var playerHealth(default, null):Int;
    public var outcome(default, null):Outcome;

    var background:CitroSprite;
    var playerSprite:Player;
    var enemySprite:Enemy;
    var spareBar:Int;
    var enemyHealth:Int;
    var enemyMaxHealth:Int;
    var enemyHealthBar:CitroBar;
    var spareBarGame:CitroBar;
    var playerHealthCounter:CitroText;
    var damages:Array<CitroText>;
    var spare:Array<CitroText>;
    
    var soul:CitroSprite;
    var topSoul:CitroSprite; // For the tween animation from player to battle box
    var battleBox:CitroSprite;
    var bullets:CitroGroup;
    var combatText:CitroText;
    var battleState:Int = 0;
    var turnTimer:Float = 0;
    var bulletTimer:Float = 0;

    var selected:Choice;
    var choices:Map<Choice, CitroText>;
    var results:CitroText;
    var wait:Bool = true;

    var vs_susie:CitroSound;
    var fledSound:CitroSound;
    var hurtSound:CitroSound;
    var loseSound:CitroSound;
    var missSound:CitroSound;
    var selectSound:CitroSound;
    var winSound:CitroSound;
    var combatSound:CitroSound;
    var battle:CitroSound;
    var screenFlash:CitroSprite;

    public function new()
    {
        super();
        wait = true;
        exists = false;
        visible = false;
    
        screenFlash = new CitroSprite(0, 0);
        screenFlash.makeGraphic(400, 240, 0xFFFFFFFF);
        screenFlash.alpha = 0;
        screenFlash.bottom = false;
        add(screenFlash);
    
        background = new CitroSprite(0, 0);
        background.makeGraphic(400, 240, 0xFF000000);
        background.bottom = false;
        add(background);

        playerSprite = new Player(64, 46);
        playerSprite.active = false;
        playerSprite.bottom = false;
        add(playerSprite);

        enemySprite = new Enemy(246, 46, EnemyType.REGULAR);
        enemySprite.active = false;
        enemySprite.bottom = false;
        add(enemySprite);

        playerHealthCounter = new CitroText(playerSprite.x, playerSprite.y + playerSprite.height + 2, "20 / 20");
        playerHealthCounter.alignment = CENTER;
        playerHealthCounter.bottom = false;
        add(playerHealthCounter);

        spareBarGame = new CitroBar(0, 0, 150, 20);
        spareBarGame.min = 0;
        spareBarGame.max = 100;
        spareBarGame.value = 0;
        spareBarGame.bottom = false;
        add(spareBarGame);
        
        enemyHealthBar = new CitroBar(0, 0, 150, 20);
        enemyHealthBar.min = 0;
        enemyHealthBar.max = 100;
        enemyHealthBar.value = 100;
        enemyHealthBar.bottom = false;
        add(enemyHealthBar);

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

        results = new CitroText(background.x + 2, background.y + 9, "");
        results.width = 216;
        results.alignment = CENTER;
        results.color = 0xFFFFFF00;
        results.setBorderStyle(0xFF808080, 1, SHADOW);
        results.visible = false;
        results.bottom = false;
        add(results);
        
        battleBox = new CitroSprite(10, 10);
        battleBox.makeGraphic(144, 144, 0xFFFFFFFF);
        battleBox.bottom = true;
        add(battleBox);

        var innerBox = new CitroSprite(14, 14);
        innerBox.makeGraphic(136, 136, 0xFF000000);
        innerBox.bottom = true;
        add(innerBox);

        soul = new CitroSprite(80, 80);
        soul.loadGraphic("romfs:/assets/images/pointer.t3x");
        soul.bottom = true;
        soul.visible = false;
        add(soul);

        topSoul = new CitroSprite(0, 0);
        topSoul.loadGraphic("romfs:/assets/images/pointer.t3x");
        topSoul.bottom = false;
        topSoul.visible = false;
        add(topSoul);

        choices = new Map();
        var buttonX:Float = 170;
        var buttonY:Float = 20;
        
        choices[FIGHT] = new CitroText(buttonX, buttonY, "FIGHT");
        choices[ACT] = new CitroText(buttonX, buttonY + 30, "ACT");
        choices[ITEM] = new CitroText(buttonX, buttonY + 60, "ITEM");
        choices[SPARE] = new CitroText(buttonX, buttonY + 90, "SPARE");
        choices[FLEE] = new CitroText(buttonX, buttonY + 120, "FLEE");
        
        for (choice in choices) {
            choice.bottom = true;
            choice.visible = false;
            add(choice);
        }

        combatText = new CitroText(10, 160, "");
        combatText.width = 300;
        combatText.bottom = true;
        combatText.visible = false;
        add(combatText);

        bullets = new CitroGroup();
        bullets.bottom = true;
        add(bullets);

        vs_susie = CitroG.sound.load(AssetPaths.vs_susie__cwav);
        vs_susie.looped = true;
        fledSound = CitroG.sound.load(AssetPaths.fled__cwav);
        hurtSound = CitroG.sound.load(AssetPaths.hurt__cwav);
        loseSound = CitroG.sound.load(AssetPaths.LOSE__cwav);
        missSound = CitroG.sound.load(AssetPaths.miss__cwav);
        selectSound = CitroG.sound.load(AssetPaths.select__cwav);
        winSound = CitroG.sound.load(AssetPaths.win__cwav);
        combatSound = CitroG.sound.load(AssetPaths.combat__cwav);
        battle = CitroG.sound.load(AssetPaths.battle__cwav);
        battle.looped = true;
    }

    public function initCombat(playerHealth:Int, enemy:Enemy)
    {
        this.playerHealth = playerHealth;
        this.enemy = enemy;
        this.outcome = NONE;
        this.battleState = 0;
        updatePlayerHealth();
        enemyMaxHealth = enemyHealth = (enemy.type == EnemyType.BOSS) ? 20 : 10;
        enemyHealthBar.value = 100;
        spareBarGame.value = 0;
        enemySprite.changeType(enemy.type);
        enemyHealthBar.x = enemySprite.x - 35;
        enemyHealthBar.y = enemySprite.y + enemySprite.height + 5;
        
        spareBarGame.x = enemySprite.x - 15;
        spareBarGame.y = enemyHealthBar.y - 25;
        
        wait = true;
        results.text = "";
        results.visible = false;
        combatText.text = "What will you do?";
        combatText.visible = true;
        
        selected = FIGHT;
        moveSoulToChoice();
        
        visible = true;
        exists = true;
        this.alpha = 0;
        for (member in members) {
            member.alpha = 0;
            member.visible = true;
        }
        
        for (choice in choices) {
            choice.visible = true;
        }
        
        topSoul.visible = false;
        soul.visible = true;

        CitroTween.tweenNumber(0, 1, 0.66, {
            ease: CitroEase.CIRC_OUT, 
            onComplete: finishFadeIn,
            onUpdate: function(v:Float) {
                this.alpha = v;
                for (member in members) {
                    member.alpha = v;
                }
            }
        });

        if (enemy.type == EnemyType.REGULAR)
            battle.play(true);
        else if (enemy.type == EnemyType.BOSS)
            vs_susie.play(true);
    }

    function finishFadeIn()
    {
        wait = false;
        selectSound.play();
    }

    function updatePlayerHealth()
    {
        playerHealthCounter.text = playerHealth + " / 20";
    }

    override public function update():Bool 
    {
        var elapsed = CitroG.deltaTime / 1000.0;
        
        if (!wait) {
            if (battleState == 0) {
                updatePlayerTurnInput();
            } else if (battleState == 1) {
                updateEnemyTurn(elapsed);
            }
        }
        return super.update();
    }

    function updatePlayerTurnInput()
    {
        var up = HID.keyPressed(HIDKey.UP);
        var down = HID.keyPressed(HIDKey.DOWN);
        var fire = HID.keyPressed(HIDKey.A | HIDKey.B | HIDKey.START);

        if (fire) {
            selectSound.play();
            makeChoice();
        } else if (up || down) {
            selected = switch (selected) {
                case FIGHT: if (up) FLEE else ACT;
                case ACT: if (up) FIGHT else ITEM;
                case ITEM: if (up) ACT else SPARE;
                case SPARE: if (up) ITEM else FLEE;
                case FLEE: if (up) SPARE else FIGHT;
            };
            selectSound.play();
            moveSoulToChoice();
        }
    }

    function moveSoulToChoice()
    {
        soul.x = choices[selected].x - 20;
        soul.y = choices[selected].y + 4;
    }

    function makeChoice()
    {
        soul.visible = false;
        switch (selected) {
            case FIGHT:
                if (Math.random() < 0.85) {
                    damages[1].text = "5";
                    CitroTween.tweenObject(enemySprite, {x: enemySprite.x + 4}, 0.1, {
                        onComplete: function() { CitroTween.tweenObject(enemySprite, {x: enemySprite.x - 4}, 0.1); }
                    });
                    hurtSound.play();
                    enemyHealth--;
                    enemyHealthBar.value = (enemyHealth / enemyMaxHealth) * 100;
                } else {
                    damages[1].text = "MISS!";
                    missSound.play();
                }
                damages[1].x = enemySprite.x + 2;
                damages[1].y = enemySprite.y + 4;
                damages[1].alpha = 0;
                damages[1].visible = true;
                
                CitroTween.tweenNumber(damages[0].y, damages[0].y - 12, 1, {ease: CitroEase.CIRC_OUT, onUpdate: function(v) { damages[0].y = damages[1].y = v; }});
                CitroTween.tweenNumber(0, 1, 0.2, {ease: CitroEase.CIRC_INOUT, onComplete: doneDamageIn, onUpdate: function(v) { damages[0].alpha = damages[1].alpha = v; }});

            case ACT:
                spareBar++;
                spareBarGame.value += 15;
                spare[1].x = enemySprite.x + 2;
                spare[1].y = enemySprite.y + 4;
                spare[1].alpha = 0;
                spare[1].visible = true;
                
                CitroTween.tweenNumber(spare[0].y, spare[0].y - 12, 1, {ease: CitroEase.CIRC_OUT, onUpdate: function(v) { spare[0].y = spare[1].y = v; }});
                CitroTween.tweenNumber(0, 1, 0.2, {ease: CitroEase.CIRC_INOUT, onComplete: doneSpareIn, onUpdate: function(v) { spare[0].alpha = spare[1].alpha = v; }});

            case ITEM:
                playerHealth = Std.int(Math.min(playerHealth + 10, 20));
                updatePlayerHealth();
                combatText.text = "You used an item. HP restored!";
                startEnemyTurn();

            case SPARE:
                if (spareBar >= 100) {
                    endCombat(SPARED);
                } else {
                    combatText.text = "The enemy is not ready to be spared.";
                    startEnemyTurn();
                }

            case FLEE:
                if (Math.random() < 0.50) {
                    endCombat(ESCAPE);
                } else {
                    combatText.text = "Couldn't escape!";
                    startEnemyTurn();
                }
        }
        
        if (outcome == NONE && selected != ITEM && selected != SPARE && selected != FLEE) {
            wait = true;
        }
    }

    function startEnemyTurn()
    {
        if (outcome != NONE) return;
        
        battleState = 1;
        turnTimer = 0;
        bulletTimer = 0;
        wait = true;
        
        for (choice in choices) {
            choice.visible = false;
        }
        
        combatText.text = "Enemy is preparing...";
        combatText.visible = true;

        topSoul.x = playerSprite.x + (playerSprite.width / 2) - 8;
        topSoul.y = playerSprite.y + (playerSprite.height / 2) - 8;
        topSoul.visible = true;
        soul.visible = false;
        CitroTween.tweenObject(topSoul, {y: 260}, 0.3, {
            ease: CitroEase.CUBE_IN,
            onComplete: function() {
                topSoul.visible = false;
                soul.x = 14 + (136 / 2) - 8;
                soul.y = -20;
                soul.visible = true;
                CitroTween.tweenObject(soul, {y: 14 + (136 / 2) - 8}, 0.3, {
                    ease: CitroEase.CUBE_OUT,
                    onComplete: function() {
                        wait = false;
                    }
                });
            }
        });
    }

    function updateEnemyTurn(elapsed:Float)
    {
        turnTimer += elapsed;
        bulletTimer += elapsed;
        var speed = 120.0 * elapsed;
        if (HID.keyHeld(HIDKey.UP)) soul.y -= speed;
        if (HID.keyHeld(HIDKey.DOWN)) soul.y += speed;
        if (HID.keyHeld(HIDKey.LEFT)) soul.x -= speed;
        if (HID.keyHeld(HIDKey.RIGHT)) soul.x += speed;
        if (soul.x < 14) soul.x = 14;
        if (soul.x > 134) soul.x = 134;
        if (soul.y < 14) soul.y = 14;
        if (soul.y > 134) soul.y = 134;
        
        if (bulletTimer > 0.25) {
            bulletTimer = 0;
            spawnBullet();
        }
        
        for (bullet in bullets.members) {
            if (bullet.exists) {
                bullet.y += 100 * elapsed;
                bullet.x += Math.sin(bullet.y * 0.1) * 60 * elapsed;
                if (CitroG.overlaps(soul, bullet)) {
                    bullet.exists = false;
                    playerHit();
                }
                if (bullet.y > 160) {
                    bullet.exists = false;
                }
            }
        }
        
        if (turnTimer >= 3.5) {
            endEnemyTurn();
        }
    }

    function spawnBullet()
    {
        var bullet:CitroSprite = cast bullets.recycle(CitroSprite);
        bullet.makeGraphic(8, 8, 0xFFFFFFFF);
        bullet.x = 14 + Math.random() * 120;
        bullet.y = 14;
        bullet.exists = true;
        bullet.visible = true;
    }

    function playerHit()
    {
        hurtSound.play();
        playerHealth--;
        updatePlayerHealth();
        soul.alpha = 0.5;
        CitroTween.tweenObject(soul, {alpha: 1}, 0.2, {ease: CitroEase.LINEAR});
        
        if (playerHealth <= 0) {
            endCombat(DEFEAT);
        }
    }

    function endEnemyTurn()
    {
        battleState = 0;
        wait = true;
        
        for (bullet in bullets.members) {
            bullet.exists = false;
        }
        
        CitroTween.tweenObject(soul, {y: -20}, 0.3, {
            ease: CitroEase.CUBE_IN,
            onComplete: function() {
                soul.visible = false;
                topSoul.x = playerSprite.x + (playerSprite.width / 2) - 8;
                topSoul.y = 260;
                topSoul.visible = true;
                CitroTween.tweenObject(topSoul, {
                    y: playerSprite.y + (playerSprite.height / 2) - 8
                }, 0.3, {
                    ease: CitroEase.CUBE_OUT,
                    onComplete: function() {
                        topSoul.visible = false;
                        soul.visible = true;
                        moveSoulToChoice();
                        combatText.text = "What will you do?";
                        for (choice in choices) {
                            choice.visible = true;
                        }
                        wait = false;
                    }
                });
            }
        });
    }

    function doneDamageIn()
    {
        CitroTween.tweenNumber(1, 0, 0.66, {
            ease: CitroEase.CIRC_INOUT,
            startDelay: 1,
            onComplete: doneDamageOut,
            onUpdate: function(v) { damages[0].alpha = damages[1].alpha = v; }
        });
    }

    function doneDamageOut()
    {
        damages[0].visible = false;
        damages[1].visible = false;
        damages[0].text = "";
        damages[1].text = "";

        if (playerHealth <= 0) endCombat(DEFEAT);
        else if (enemyHealth <= 0) endCombat(VICTORY);
        else startEnemyTurn();
    }

    function doneSpareIn()
    {
        CitroTween.tweenNumber(1, 0, 0.66, {
            ease: CitroEase.CIRC_INOUT,
            startDelay: 1,
            onComplete: doneSpareOut,
            onUpdate: function(v) { spare[0].alpha = spare[1].alpha = v; }
        });
    }

    function doneSpareOut()
    {
        spare[0].visible = false;
        spare[1].visible = false;
        spare[0].text = "";
        spare[1].text = "";
        
        if (playerHealth <= 0) endCombat(DEFEAT);
        else if (enemyHealth <= 0) endCombat(VICTORY);
        else startEnemyTurn();
    }

    function endCombat(result:Outcome)
    {
        outcome = result;
        if (enemy.type == EnemyType.REGULAR) battle.stop();
        else if (enemy.type == EnemyType.BOSS) vs_susie.stop();
        soul.visible = false;
        topSoul.visible = false;
        
        switch (outcome) {
            case DEFEAT:
                loseSound.play();
                results.text = "DEFEAT!";
            case VICTORY:
                winSound.play();
                results.text = "VICTORY!";
            case SPARED:
                fledSound.play();
                results.text = "SPARED!";
            case ESCAPE:
                fledSound.play();
                results.text = "ESCAPED!";
            default:
        }
        
        results.visible = true;
        results.alpha = 0;
        CitroTween.tweenObject(results, {alpha: 1}, 0.66, {ease: CitroEase.CIRC_INOUT, onComplete: doneResultsIn});
    }

    function doneResultsIn()
    {
        CitroTween.tweenObject(this, {alpha: 0}, 0.66, {ease: CitroEase.CIRC_OUT, onComplete: finishFadeOut, startDelay: 1});
    }

    function finishFadeOut()
    {
        exists = false;
        visible = false;
    }
}