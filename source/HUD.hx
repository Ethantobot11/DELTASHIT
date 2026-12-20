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
        background = new G2Sprite(0, 0);
        background.makeGraphic(400, 20, 0xFF000000);
        
        healthCounter = new G2Text(16, 4, "20 / 20");
        healthCounter.setBorderStyle(0xFF808080, 1, SHADOW);
        
        moneyCounter = new G2Text(-16, 2, "0");
        moneyCounter.setBorderStyle(0xFF808080, 1, SHADOW);
        moneyCounter.alignment = RIGHT;
        
        healthIcon = new G2Sprite(4, healthCounter.y);
        healthIcon.loadGraphic("romfs:/assets/images/health.png");
        
        moneyIcon = new G2Sprite(400 - 12, moneyCounter.y);
        moneyIcon.loadGraphic("romfs:/assets/images/coin.png");
        moneyCounter.x = moneyIcon.x - moneyCounter.width - 4;
        
        add(background);
        add(healthIcon);
        add(moneyIcon);
        add(healthCounter);
        add(moneyCounter);
    }

    public function updateHUD(health:Int, money:Int) {
        healthCounter.text = health + " / 20";
        moneyCounter.text = Std.string(money);
        moneyCounter.x = moneyIcon.x - moneyCounter.width - 4;
    }
}
