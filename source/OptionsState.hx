package;

import g2x.G2State;
import g2x.G2Text;
import g2x.G2UIButton;
import g2x.G2Bar;
import g2x.G2;

class OptionsState extends G2State {
    var titleText:G2Text;
    var volumeBar:G2Bar;
    var volumeText:G2Text;
    var volumeAmountText:G2Text;
    var volumeDownButton:G2UIButton;
    var volumeUpButton:G2UIButton;
    var clearDataButton:G2UIButton;
    var backButton:G2UIButton;

    public static var discordRPC:Bool = true;

    override public function create():Void {
        #if DISCORD_ALLOWED
        DiscordClient.changePresence("CURRENTLY CHANGING THE OPTIONS", null);
        #end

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

        clearDataButton = new G2UIButton(0, 200 * s, 120 * s, 30 * s, "Clear Data", clickClearData);
        clearDataButton.bottom = true;
        clearDataButton.screenCenter(X);
        clearDataButton.x -= 70 * s;
        add(clearDataButton);

        backButton = new G2UIButton(0, 200 * s, 120 * s, 30 * s, "Back", clickBack);
        backButton.bottom = true;
        backButton.screenCenter(X);
        backButton.x += 70 * s;
        add(backButton);

        updateVolume();
        super.create();
    }

    function clickClearData() {
        G2.save.data = {};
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