Ship of Harkinian (Ocarina of Time), 2 Ship 2 Harkinian (Majora's Mask) and Ghostship (Super Mario 64) for goodluckOS, as apps for its App Installer or to install by hand. The zips are the ports only, with nothing of the games in them: each one plays your own ROM.

**New in 0.2.0:** Super Mario 64, with HarbourMasters' Ghostship. It runs at the cartridge's 30 FPS on the GA36-MB with ARM's Mali driver, and between 20 and 30 with Mesa, the driver that goodluckOS comes with. It takes your own USA or Japan ROM, which the console turns into the game's data by itself the first time. It has been tested on one GA36-MB with a USA ROM; the Japan one should work and has not been tried. The two Zelda ports are the same games as in 0.1.1; what is new is their first start, which now takes the game out of your ROM on the same screen as Super Mario 64, before the game opens.

**You need** a console with goodluckOS and your ROM: for Ship of Harkinian a version it takes (N64 1.0 to 1.2 or PAL, GameCube or Master Quest), for 2 Ship 2 Harkinian the N64 USA version (1.0) or the GameCube USA one, for Ghostship the N64 USA or Japan version (not the European one).

1. Copy `ShipOfHarkinian-*.zip`, `2Ship2Harkinian-*.zip` or `Ghostship-*.zip` to the `apps` folder of the console's HOME (over USB, where the console shows up as a drive, or with the card in a card reader) and install them in the App Installer, in the launcher's row with the restart and power off buttons. They show up in the launcher. Without the App Installer, see below.
2. Copy your ROM to HOME, as a `.z64`, `.n64` or `.v64` file or a zip of one.
3. Open the game. The first time, it finds your ROM and makes its assets from it, showing how far it has got (about half a minute for Super Mario 64, a few minutes for the Zeldas); then the game starts, and from then on it starts straight away.

**Without the App Installer** (it is not in every goodluckOS image yet): unzip each zip into the `apps` folder of HOME, so that there is `HOME/apps/ShipOfHarkinian`, `HOME/apps/2Ship2Harkinian` or `HOME/apps/Ghostship`, add the game to `HOME/apps.puppy` as below and restart the console, since the launcher reads that file when it starts; it shows up among the games. Steps 2 and 3 are the same.

```ini
[ENTRY]
CATEGORY=Games
NAME=Ship of Harkinian
COMMAND=cd /home/player/apps/ShipOfHarkinian && sh soh.sh
ICON=/home/player/apps/ShipOfHarkinian/icon.png

[ENTRY]
CATEGORY=Games
NAME=2 Ship 2 Harkinian
COMMAND=cd /home/player/apps/2Ship2Harkinian && sh 2ship.sh
ICON=/home/player/apps/2Ship2Harkinian/icon.png

[ENTRY]
CATEGORY=Games
NAME=Super Mario 64
COMMAND=cd /home/player/apps/Ghostship && sh ghostship.sh
ICON=/home/player/apps/Ghostship/icon.png
```

SELECT opens the port's menu, with all of its settings: the D-pad moves, A picks, B goes back and SELECT closes it; the game takes no buttons while it is open. SELECT+START still closes the game. Aiming in first person is inverted, as on the N64: Settings > Controls > Invert Aiming Y Axis in Ship of Harkinian, Enhancements > Camera > Invert Y Axis in 2 Ship 2 Harkinian. In Super Mario 64 the right stick is the C buttons (the camera), L2 is Z and R2 is R.

Saves, settings and the assets made from your ROM stay in `HOME/.config/soh`, `HOME/.config/2ship` and `HOME/.config/ghostship`, apart from the apps: a newer zip updates a port the same way, and uninstalling one keeps them. A port installed by hand before (`HOME/ports/soh`, `HOME/ports/2ship`) hands its assets, settings and saves to the app on its first start, without the ROM.

They are HarbourMasters' ports with this repository's patches: [Ship of Harkinian](https://github.com/HarbourMasters/Shipwright) 9.3.0, [2 Ship 2 Harkinian](https://github.com/HarbourMasters/2ship2harkinian) 5.0.1, which is CC0, and [Ghostship](https://github.com/HarbourMasters/Ghostship) 3.0.0, which is MIT. Ghostship's OpenGL ES 2 renderer, 32-bit fixes and audio patch are Eeman1113's, from [FakeR36S-SM64](https://github.com/Eeman1113/FakeR36S-SM64) (MIT). Ship of Harkinian has no license file: its code is theirs, and this build is offered as a port of their work, to be taken down if they ask. Get the official Ship of Harkinian from their repository.

How it works, how to build it, and the credits: [README](https://github.com/alvesmaicon/glOSports-harbourmasters#readme).
