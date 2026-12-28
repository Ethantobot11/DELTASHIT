package;

import g2x.G2;
import g2x.G2Sound;
import g2x.G2UIButton;
import g2x.G2Text;
import g2x.G2State;
import g2x.G2Input;

class MenuState extends G2State
{
    public static var shittaleversion:String = 'DELTARUNE';

    var playButton:G2UIButton;
    var creditButton:G2UIButton;
    var titleText:G2Text;
    var optionsButton:G2UIButton;
    var music:G2Sound;
    var buttons:Array<G2UIButton> = [];
    var hintText:G2Text;
    var selected:Int = 0;

    override public function create()
    {
        #if DISCORD_ALLOWED
        DiscordClient.changePresence("WHOA SINCE WHEN THERE A MENU AND DISCORD RPC HERE ?", null);
        #end

        OptionsState.loadSettings();

        music = G2.sound.load(AssetPaths.AUDIO_STORY__ogg);
        music.looped = true;
        music.play();

        final s = 1.5;
        var titleText1 = new G2Text(0, 30 * s, "DELTARUNE : CHAPTER 7");
        titleText1.scale.x = s; titleText1.scale.y = s;
        titleText1.alignment = CENTER;
        titleText1.screenCenter(X);
        titleText1.bottom = false;
        add(titleText1);

        titleText = new G2Text(0, 80 * s, "HaxeFlixel\nTutorial\nGame");
        titleText.scale.x = s; titleText.scale.y = s;
        titleText.alignment = CENTER;
        titleText.screenCenter(X);
        titleText.bottom = false;
        add(titleText);

        playButton = new G2UIButton(0, 180 * s, 100 * s, 30 * s, "Play", clickPlay);
        playButton.bottom = true;
        playButton.screenCenter(X);
        playButton.x -= 110 * s;
        add(playButton);

        optionsButton = new G2UIButton(0, 180 * s, 100 * s, 30 * s, "Options", clickOptions);
        optionsButton.bottom = true;
        optionsButton.screenCenter(X);
        add(optionsButton);

        creditButton = new G2UIButton(0, 180 * s, 100 * s, 30 * s, "Credit", creditSwitch);
        creditButton.bottom = true;
        creditButton.screenCenter(X);
        creditButton.x += 110 * s;
        add(creditButton);

        buttons = [playButton, optionsButton, creditButton];
        selected = 0;
        updateFocus();

        hintText = new G2Text(0, 228 * s, "");
        hintText.alignment = CENTER;
        hintText.screenCenter(X);
        hintText.color = 0xFF808080;
        hintText.bottom = false;
        add(hintText);
        updateHint();

        super.create();
    }

    function updateHint()
    {
        if (OptionsState.wiimoteHorizontal)
            hintText.text = "D-Pad: Select   2: Confirm   1: Back   -: Quit";
        else
            hintText.text = "D-Pad/Point: Select   2/A: Confirm   -: Quit";
        hintText.screenCenter(X);
    }

    function updateFocus()
    {
        for (i in 0...buttons.length) buttons[i].focused = (i == selected);
    }

    override public function update(delta:Int)
    {
        // "-" quits back to the Homebrew Channel / Wii Menu (launched from
        // HBC there is no HOME exit path to the system menu).
        if (G2Input.keyPressed(G2Key.SELECT)) {
            G2.exitGame();
            return;
        }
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
            // Pointer hover moves the selection to the hovered button, so A/2
            // confirms the hovered one instead of the previously selected one.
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
        super.update(delta);
    }

    function clickPlay()
    {
        music.stop();
        G2.switchState(new PlayState());
    }

    function creditSwitch()
    {
        G2.switchState(new CreditState());
    }

    function clickOptions()
    {
        G2.switchState(new OptionsState());
    }
}
