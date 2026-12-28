package;

import g2x.G2State;
import g2x.G2Text;
import g2x.G2UIButton;
import g2x.G2Bar;
import g2x.G2;
import g2x.G2Input;
import wii.Input;

class OptionsState extends G2State {
    var titleText:G2Text;
    var volumeBar:G2Bar;
    var volumeText:G2Text;
    var volumeAmountText:G2Text;
    var volumeDownButton:G2UIButton;
    var volumeUpButton:G2UIButton;
    var modeButton:G2UIButton;
    var clearDataButton:G2UIButton;
    var backButton:G2UIButton;
    var hintText:G2Text;
    var buttons:Array<G2UIButton> = [];
    var selected:Int = 0;

    public static var discordRPC:Bool = true;
    /** false = Normal (vertical remote, pointer), true = Gaming (sideways remote). */
    public static var wiimoteHorizontal:Bool = false;

    public static function loadSettings():Void {
        wiimoteHorizontal = (G2.save.data.wiimoteHorizontal == true);
        Input.setHorizontalMode(wiimoteHorizontal);
    }

    public static function setWiimoteHorizontal(v:Bool):Void {
        wiimoteHorizontal = v;
        G2.save.data.wiimoteHorizontal = v;
        G2.save.flush();
        Input.setHorizontalMode(v);
    }

    override public function create():Void {
        #if DISCORD_ALLOWED
        DiscordClient.changePresence("CURRENTLY CHANGING THE OPTIONS", null);
        #end

        loadSettings();

        final s = 1.5;

        titleText = new G2Text(0, 20 * s, "Options");
        titleText.scale.x = s; titleText.scale.y = s;
        titleText.alignment = CENTER;
        titleText.screenCenter(X);
        add(titleText);

        volumeText = new G2Text(0, titleText.y + 30 * s, "Volume");
        volumeText.scale.x = s; volumeText.scale.y = s;
        volumeText.alignment = CENTER;
        volumeText.screenCenter(X);
        add(volumeText);

        volumeDownButton = new G2UIButton(0, volumeText.y + 30 * s, 40 * s, 30 * s, "-", clickVolumeDown);
        volumeDownButton.screenCenter(X);
        volumeDownButton.x -= 100 * s;
        volumeDownButton.bottom = true;
        add(volumeDownButton);

        volumeUpButton = new G2UIButton(0, volumeText.y + 30 * s, 40 * s, 30 * s, "+", clickVolumeUp);
        volumeUpButton.screenCenter(X);
        volumeUpButton.x += 100 * s;
        volumeUpButton.bottom = true;
        add(volumeUpButton);

        volumeBar = new G2Bar(volumeDownButton.x + 50 * s, volumeDownButton.y, (320 - 140) * s, 30 * s);
        volumeBar.bottom = true;
        add(volumeBar);

        volumeAmountText = new G2Text(0, 0, "100%");
        volumeAmountText.scale.x = s; volumeAmountText.scale.y = s;
        volumeAmountText.alignment = CENTER;
        volumeAmountText.screenCenter(X);
        volumeAmountText.bottom = true;
        volumeAmountText.y = volumeBar.y + 5 * s;
        add(volumeAmountText);

        modeButton = new G2UIButton(0, volumeBar.y + 70 * s, 150 * s, 30 * s, "", clickWiimoteMode);
        modeButton.bottom = true;
        modeButton.screenCenter(X);
        add(modeButton);

        clearDataButton = new G2UIButton(0, 205 * s, 120 * s, 30 * s, "Clear Data", clickClearData);
        clearDataButton.bottom = true;
        clearDataButton.screenCenter(X);
        clearDataButton.x -= 70 * s;
        add(clearDataButton);

        backButton = new G2UIButton(0, 205 * s, 120 * s, 30 * s, "Back", clickBack);
        backButton.bottom = true;
        backButton.screenCenter(X);
        backButton.x += 70 * s;
        add(backButton);

        hintText = new G2Text(0, 244 * s, "Left/Right: Select    2/A: Confirm    1/B: Back");
        hintText.alignment = CENTER;
        hintText.screenCenter(X);
        hintText.color = 0xFF808080;
        add(hintText);

        buttons = [volumeDownButton, volumeUpButton, modeButton, clearDataButton, backButton];
        selected = 2;
        updateFocus();
        updateModeLabel();
        updateVolume();
        super.create();
    }

    function updateModeLabel():Void {
        modeButton.label.text = wiimoteHorizontal ? "Wiimote: Sideways" : "Wiimote: Normal";
        modeButton.label.updateDimensions();
    }

    function updateFocus():Void {
        for (i in 0...buttons.length) buttons[i].focused = (i == selected);
    }

    override public function update(delta:Int):Void {
        var n = buttons.length;
        if (n > 0) {
            if (G2Input.keyPressed(G2Key.LEFT)) {
                selected = (selected + n - 1) % n;
                updateFocus();
            }
            if (G2Input.keyPressed(G2Key.RIGHT)) {
                selected = (selected + 1) % n;
                updateFocus();
            }
            if (G2Input.touched) {
                for (i in 0...n) {
                    var b = buttons[i];
                    if (G2Input.touchX >= b.x && G2Input.touchX <= b.x + b.width &&
                        G2Input.touchY >= b.y && G2Input.touchY <= b.y + b.height) {
                        if (selected != i) { selected = i; updateFocus(); }
                        break;
                    }
                }
            }
        }
        if (G2Input.keyPressed(G2Key.B) || G2Input.keyPressed(G2Key.SELECT)) {
            clickBack();
            return;
        }
        super.update(delta);
    }

    function clickWiimoteMode() {
        setWiimoteHorizontal(!wiimoteHorizontal);
        updateModeLabel();
    }

    function clickClearData() {
        G2.save.data = {};
        G2.save.data.wiimoteHorizontal = wiimoteHorizontal;
        G2.save.flush();
        updateVolume();
    }

    function clickBack() {
        G2.save.flush();
        G2.switchState(new MenuState());
    }

    function clickVolumeDown() {
        updateVolume();
    }

    function clickVolumeUp() {
        updateVolume();
    }

    function updateVolume() {
        var volume:Int = 100;
        volumeBar.value = volume;
        volumeAmountText.text = volume + "%";
    }
}
