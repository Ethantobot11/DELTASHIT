package;

import g2x.G2Sprite;
import g2x.G2Tween;
import g2x.G2Tween.G2Ease;

class Coin extends G2Sprite {
    public function new(x:Float, y:Float) {
        super(x, y);
        loadGraphic("romfs:/assets/images/coin.png");
        setSourceRect(0, 0, 16, 16);
    }

    public function kill() {
        exists = false;
        G2Tween.tweenObject(this, {alpha: 0, y: y - 16}, 0.33, {
            ease: G2Ease.CIRC_OUT, 
            onComplete: finishKill
        });
    }

    function finishKill() {
        exists = false;
    }
}