package;

import g2x.G2State;
import g2x.G2Text;
import g2x.G2UIButton;
import g2x.G2;
import g2x.G2Input;

class CreditState extends G2State {
    var backButton:G2UIButton;

    override public function create() {
        #if DISCORD_ALLOWED
        DiscordClient.changePresence("a very awesome guy : Ethantobot", null);
        #end

        final s = 1.5;
        var text2 = new G2Text(0, 60 * s, "Ethantobot");
        text2.scale.x = s; text2.scale.y = s;
        text2.alignment = CENTER;
        text2.screenCenter(X);
        add(text2);
        
        backButton = new G2UIButton(0, 200 * s, 100 * s, 30 * s, "back", backB);
        backButton.bottom = true;
        backButton.screenCenter(X);
        backButton.focused = true;
        add(backButton);

        super.create();
    }

    override public function update(delta:Int) {
        if (G2Input.keyPressed(G2Key.B) || G2Input.keyPressed(G2Key.SELECT)) {
            backB();
            return;
        }
        super.update(delta);
    }

    function backB() {
        G2.switchState(new MenuState());
    }
}
