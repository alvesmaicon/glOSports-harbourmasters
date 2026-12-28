#!/bin/sh
# Ship of Harkinian (Ocarina of Time) with the GLES2 renderer, the App Installer's app: its first start makes
# the game's assets from the player's ROM (common.sh). Saves, settings and assets in HOME/.config/soh (overrides:
# its env); logs: HOME/logs/soh.log and soh-import.log.
PORT=soh ELF=soh.elf TITLE="Ocarina of Time" O2RS="oot.o2r oot-mq.o2r" CONFIG=shipofharkinian.json
KEEP="shipofharkinian.json imgui.ini Save SoHTimeSplitData.json"
TAKES="N64 1.0 to 1.2 or PAL, GameCube or Master Quest"
. ./common.sh

# oot.o2r or oot-mq.o2r by Torch, with its description of the ROM's version, out of assets-yml.zip: all of them would be
# 20,000 files on the card
take_out() {
    export TORCH_PROGRESS=1
    mkdir "$work/yml" && cp "$app/assets/config.yml" "$work/yml/" &&
        unzip -q -o "$app/assets-yml.zip" "$2/*" -d "$work/yml" &&
        spare "$app/torch" --src "$work/yml" --dest "$work/out" --version @TAG@ "$1"
}
start
