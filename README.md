# Ship of Harkinian, 2 Ship 2 Harkinian and Ghostship for goodluckOS

HarbourMasters' PC ports [Ship of Harkinian](https://github.com/HarbourMasters/Shipwright) 9.3.0 (Ocarina of Time), [2 Ship 2 Harkinian](https://github.com/HarbourMasters/2ship2harkinian) 5.0.1 (Majora's Mask) and [Ghostship](https://github.com/HarbourMasters/Ghostship) 3.0.0 (Super Mario 64), natively on the GA36-MB (Allwinner A33, 32-bit ARM, Mali-400, 512 MB of RAM) under [goodluckOS](https://github.com/CodeZombie/goodluckOS). Their renderer needs OpenGL ES 3, which the Mali-400 lacks, so this port brings one written for OpenGL ES 2, a fix for 32-bit builds (the sky, the logo and the text went missing) and audio fixes. At 480p, Ship of Harkinian runs at 20 FPS and Ghostship at 30 with ARM's Mali driver, the cartridges' frame rates, or between 20 and 30 with Mesa.

**Nothing of the games is in this repository.** You supply your own ROM, in a version the port supports: for Ship of Harkinian N64 1.0 to 1.2 or PAL, or GameCube, Master Quest included; for 2 Ship 2 Harkinian the N64 USA version; for Ghostship the N64 USA or Japan version (not the European one).

Status: work in progress. The Zelda ports have been played on a GA36-MB (A33) and an R36H (RK3326), Ghostship so far on one GA36-MB, from a USA ROM, with ARM's Mali driver and with Mesa.

## Installing

Each port is an app for goodluckOS's App Installer, in the launcher's row with the restart and power off buttons; on an image without it, see below.

1. **The port.** Download `ShipOfHarkinian-*.zip`, `2Ship2Harkinian-*.zip` or `Ghostship-*.zip` from [Releases](https://github.com/alvesmaicon/glOSports-harbourmasters/releases), copy it to the `apps` folder of the console's HOME and install it in the App Installer. It shows up in the launcher.
2. **Your ROM.** Copy it to HOME, as a `.z64`, `.n64` or `.v64` file or a zip of one. Ship of Harkinian takes N64 1.0 to 1.2 or PAL, GameCube or Master Quest; 2 Ship 2 Harkinian the N64 USA version (1.0) or the GameCube USA one; Ghostship the N64 USA or Japan version. The app knows the version by the CRC in the ROM's header (`app/<port>/roms.txt`); the extraction checks the whole file.
3. **On the console,** open the game. The first time, the launcher finds your ROM in HOME and makes the game's assets from it, on a screen that shows how far it has got; then the game starts. Super Mario 64 takes about half a minute, the Zeldas a few minutes. Without a ROM it takes, a screen says what to copy.

**Without the App Installer** (it is not in every goodluckOS image yet): unzip each zip into the `apps` folder of HOME, so that there is `HOME/apps/ShipOfHarkinian`, `HOME/apps/2Ship2Harkinian` or `HOME/apps/Ghostship`, add the game to `HOME/apps.puppy` and restart the console, since the launcher reads that file when it starts. The launcher script needs its own folder as the working directory:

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

SELECT opens the port's menu (the D-pad moves, A picks, B goes back), where every setting is; the apps start with it on, since the game has no other way to reach it on the console. Aiming in first person starts inverted, as on the N64: Settings > Controls in Ship of Harkinian (a patch puts the option there; upstream has it only in the bindings window), Enhancements > Camera in 2 Ship 2 Harkinian.

In Super Mario 64 the right stick is the C buttons (the camera), L2 is Z and R2 is R.

Saves, settings and the assets made from the ROM stay in `HOME/.config/soh`, `HOME/.config/2ship` and `HOME/.config/ghostship`, outside the apps: updates and uninstalls keep them. A port installed by hand before, in `HOME/ports/soh` or `HOME/ports/2ship`, hands its assets, settings and saves to the app on the first start, without the ROM.

## Building

On a PC with Docker (Intel or Apple Silicon; on a Mac, Colima or Docker Desktop). `oot` is the default game, `mm` and `sm64` the others:

```sh
GL_JOBS=3 ./build.sh oot game     # the armhf binary, out/soh/soh.elf (~40 min on an M1)
./build.sh oot assets             # soh.o2r, and oot.o2r from a ROM in out/roms/oot
./build.sh oot libs               # the libraries goodluckOS lacks, into out/soh/libs
./build.sh oot pack               # out/soh.tar, for HOME/ports
```

`./build.sh oot app` makes the App Installer's zip, `out/ShipOfHarkinian-<version>.zip` (`mm`: `2Ship2Harkinian`, `sm64`: `Ghostship`), from those. GitHub Actions (`.github/workflows/apps.yml`) builds the three on every push to `main`; a tag like `v0.1.0` publishes them as that release, with `RELEASE.md` as its notes.

`./build.sh oot shot` runs the binary under qemu-arm on Xvfb and takes screenshots (in its own image, `tools/shot.Dockerfile`); `./build.sh oot native` builds it for the PC, to tell 32-bit bugs from renderer ones.

`HM_WORK=<absolute path>` keeps the sources and build trees in that folder instead of the Docker volume, for a full Docker disk.

## Layout

| | |
|---|---|
| `build.sh`, `Dockerfile` | the build, in the `glosports-harbourmasters` image; sources and build trees in the `harbourmasters-work` volume |
| `patches/lus`, `patches/lus-ghostship` | libultraship: the OpenGL ES 2 renderer, 32-bit heap pointers; Ghostship's is newer and has its own versions of them |
| `patches/soh`, `patches/2ship`, `patches/ghostship` | the ports: Torch's command line, the mixer's NEON on 32-bit ARM, audio, SoH on to the game after extracting and its aiming axes in Settings > Controls; Ghostship's build without the mods' compiler |
| `patches/torch`, `patches/torch-program`, `patches/zapd` | Torch (Ship of Harkinian, Ghostship) and ZAPD (2 Ship 2 Harkinian), which take the assets out of the ROM as programs of their own: less memory, the progress for the launcher's screen, ROMs in any byte order (Ship of Harkinian's Torch has these two in `patches/soh`) |
| `app/` | `common.sh` (finds the ROM, makes the assets from it the first time, starts the game), and per port its launcher, `app.puppy`, `roms.txt`, first settings (480p, bilinear, the cartridge's look, the menu on SELECT) and own icon (`tools/icons.py`) |
| `native/setup.c` | the first start's screen: the extraction, or what to copy when there is no ROM to take (SDL2, Pixelify Sans, from glOSports-stardew) |
| `cmake/2ship-deps.cmake` | tinyxml2 and spdlog for 2 Ship 2 Harkinian and Ghostship, built static |
| `tools/` | `perf.sh` (CPU per thread and GPU on the console), `cover.py` (launcher covers from your own art) |

## Credits and licenses

Ship of Harkinian, 2 Ship 2 Harkinian and Ghostship are by [HarbourMasters](https://github.com/HarbourMasters): 2 Ship 2 Harkinian is CC0, Ghostship is MIT, and Ship of Harkinian's repository has no license file: its code is theirs, and this repository's Ship of Harkinian app is offered as a port of their work, to be taken down if they ask. The three run on their [libultraship](https://github.com/Kenix3/libultraship) (Kenix3 and contributors, MIT) and build their assets with Torch (Lywx, MIT), ZAPDTR (the Zelda Reverse Engineering Team, MIT) and OTRExporter (HarbourMasters, MIT); [libzip](https://libzip.org/) is BSD-3-Clause. The games are Nintendo's, from your own ROM.

Ghostship's OpenGL ES 2 renderer, its 32-bit fixes and its audio patch come from [FakeR36S-SM64](https://github.com/Eeman1113/FakeR36S-SM64), by Eeman1113 (MIT).

The apps' screen uses [Pixelify Sans](https://github.com/eifetx/Pixelify-Sans) (SIL Open Font License); each zip's `licenses` folder has the licenses of what it carries.

This repository's own code is MIT ([LICENSE](LICENSE)); its patches change the projects above and follow their terms.
