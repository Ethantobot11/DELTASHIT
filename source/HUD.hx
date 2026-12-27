package;

import g2x.G2Group;
import g2x.G2Sprite;
import g2x.G2Text;
import g2x.G2;

class HUD extends G2Group {
    var background:G2Sprite;
    var healthCounter:G2Text;
    var moneyCounter:G2Text;
    var healthIcon:G2Sprite;
    var moneyIcon:G2Sprite;

    public function new() {
        super();
        final s = 1.5;
        background = new G2Sprite(0, 0);
        background.makeGraphic(G2.WIDTH, 20 * s, 0xFF000000);
        
        healthCounter = new G2Text(16 * s, 4 * s, "20 / 20");
        healthCounter.scale.x = s; healthCounter.scale.y = s;
        healthCounter.setBorderStyle(0xFF808080, 1, SHADOW);
        
        moneyCounter = new G2Text(0, 2 * s, "0");
        moneyCounter.scale.x = s; moneyCounter.scale.y = s;
        moneyCounter.setBorderStyle(0xFF808080, 1, SHADOW);
        moneyCounter.alignment = RIGHT;
        
        healthIcon = new G2Sprite(4 * s, healthCounter.y);
        healthIcon.loadGraphic("romfs:/assets/images/health.png");
        healthIcon.scale.x = s; healthIcon.scale.y = s;
        
        moneyIcon = new G2Sprite(G2.WIDTH - 12 * s, moneyCounter.y);
        moneyIcon.loadGraphic("romfs:/assets/images/coin.png");
        moneyIcon.scale.x = s; moneyIcon.scale.y = s;
        moneyCounter.x = moneyIcon.x - moneyCounter.width - 4 * s;
        
        add(background);
        add(healthIcon);
        add(moneyIcon);
        add(healthCounter);
        add(moneyCounter);
    }

    public function updateHUD(health:Int, money:Int) {
        final s = 1.5;
        healthCounter.text = health + " / 20";
        moneyCounter.text = Std.string(money);
        moneyCounter.x = moneyIcon.x - moneyCounter.width - 4 * s;
    }
}
