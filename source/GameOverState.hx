package;

import g2x.G2State;
import g2x.G2Text;
import g2x.G2Sprite;
import g2x.G2UIButton;
import g2x.G2;
import g2x.G2Input;

class GameOverState extends G2State {
    var titleText:G2Text;
    var messageText:G2Text;
    var scoreIcon:G2Sprite;
    var scoreText:G2Text;
    var highscoreText:G2Text;
    var mainMenuButton:G2UIButton;

    public function new(win:Bool, score:Int) {
        super();
        #if DISCORD_ALLOWED
        DiscordClient.changePresence("XD BRO LOST : GameOverState ;-;", null);
        #end

        final s = 1.5;
        titleText = new G2Text(0, 20 * s, if (win) "You Win!" else "Game Over!");
        titleText.scale.x = s; titleText.scale.y = s;
        titleText.alignment = CENTER;
        titleText.screenCenter(X);
        add(titleText);

        messageText = new G2Text(0, 100 * s, "Final Score:");
        messageText.scale.x = s; messageText.scale.y = s;
        messageText.alignment = CENTER;
        messageText.screenCenter(X);
        add(messageText);

        scoreIcon = new G2Sprite(0, 0);
        scoreIcon.loadGraphic("romfs:/assets/images/coin.png");
        scoreIcon.scale.x = s; scoreIcon.scale.y = s;
        scoreIcon.x = (G2.WIDTH / 2) - 12 * s;
        scoreIcon.y = 130 * s;
        scoreIcon.bottom = true;
        add(scoreIcon);

        scoreText = new G2Text(0, 0, Std.string(score));
        scoreText.scale.x = s; scoreText.scale.y = s;
        scoreText.x = (G2.WIDTH / 2) + 12 * s;
        scoreText.y = 132 * s;
        scoreText.bottom = true;
        add(scoreText);

        var highscore = checkHighscore(score);
        highscoreText = new G2Text(0, 160 * s, "Highscore: " + highscore);
        highscoreText.scale.x = s; highscoreText.scale.y = s;
        highscoreText.alignment = CENTER;
        highscoreText.bottom = true;
        highscoreText.screenCenter(X);
        add(highscoreText);

        mainMenuButton = new G2UIButton(0, 200 * s, 100 * s, 30 * s, "Main Menu", switchToMainMenu);
        mainMenuButton.bottom = true;
        mainMenuButton.screenCenter(X);
        mainMenuButton.focused = true;
        add(mainMenuButton);
    }

    override public function update(delta:Int) {
        if (G2Input.keyPressed(G2Key.B) || G2Input.keyPressed(G2Key.SELECT)) {
            switchToMainMenu();
            return;
        }
        super.update(delta);
    }

    function checkHighscore(score:Int):Int {
        var highscore:Int = score;
        if (G2.save.data.highscore != null && G2.save.data.highscore > highscore) {
            highscore = G2.save.data.highscore;
        } else {
            G2.save.data.highscore = highscore;
            G2.save.flush();
        }
        return highscore;
    }

    function switchToMainMenu():Void {
        G2.switchState(new MenuState());
    }
}
