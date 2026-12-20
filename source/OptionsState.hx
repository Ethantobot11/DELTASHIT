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

        titleText = new G2Text(-600, 20, "Options");
        titleText.alignment = CENTER;
        titleText.screenCenter(X);
        add(titleText);

        volumeText = new G2Text(-600, titleText.y + 30, "Volume");
        volumeText.alignment = CENTER;
        volumeText.screenCenter(X);
        add(volumeText);

        volumeDownButton = new G2UIButton(-600, volumeText.y + 30, 40, 30, "-", clickVolumeDown);
        volumeDownButton.screenCenter(X);
        volumeDownButton.x -= 100;
        volumeDownButton.bottom = true;
        add(volumeDownButton);

        volumeUpButton = new G2UIButton(-200, volumeText.y + 30, 40, 30, "+", clickVolumeUp);
        volumeUpButton.screenCenter(X);
        volumeUpButton.x += 100;
        volumeUpButton.bottom = true;
        add(volumeUpButton);

        volumeBar = new G2Bar(volumeDownButton.x + 50, volumeDownButton.y, 320 - 140, 30);
        volumeBar.bottom = true;
        add(volumeBar);

        volumeAmountText = new G2Text(-600, 0, "100%");
        volumeAmountText.alignment = CENTER;
        volumeAmountText.screenCenter(X);
        volumeAmountText.bottom = true;
        volumeAmountText.y = volumeBar.y + 5;
        add(volumeAmountText);

        clearDataButton = new G2UIButton(0, 200, 120, 30, "Clear Data", clickClearData);
        clearDataButton.bottom = true;
        clearDataButton.screenCenter(X);
        clearDataButton.x -= 70;
        add(clearDataButton);

        backButton = new G2UIButton(0, 200, 120, 30, "Back", clickBack);
        backButton.bottom = true;
        backButton.screenCenter(X);
        backButton.x += 70;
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