package;

import g2x.G2;
import g2x.G2Sound;
import g2x.G2UIButton;
import g2x.G2Text;
import g2x.G2State;

class MenuState extends G2State
{
    public static var shittaleversion:String = 'DELTARUNE';
    
    var playButton:G2UIButton;
    var creditButton:G2UIButton;
    var titleText:G2Text;
    var optionsButton:G2UIButton;
    var music:G2Sound;

    override public function create()
    {
        #if DISCORD_ALLOWED
        DiscordClient.changePresence("WHOA SINCE WHEN THERE A MENU AND DISCORD RPC HERE ?", null);
        #end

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

        super.create();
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
