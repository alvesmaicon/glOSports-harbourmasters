#!/bin/sh
# Ghostship (Super Mario 64) with the GLES2 renderer, the App Installer's app: its first start makes the game's assets
# from the player's ROM (common.sh). Saves, settings and assets in HOME/.config/ghostship (overrides: its env); logs:
# HOME/logs/ghostship.log and ghostship-import.log.
PORT=ghostship ELF=Ghostship TITLE="Super Mario 64" O2RS=sm64.o2r CONFIG=ghostship.cfg.json KEEP=
TAKES="the N64 USA or Japan version"
. ./common.sh

# sm64.o2r by Torch, with its description of the ROM's version
take_out() {
    export TORCH_PROGRESS=1
    unzip -q -o "$app/assets/ymls.zip" config.yml "assets/ymls/$2/*" -d "$work" &&
        spare "$app/torch" o2r "$1" -s "$work" -d "$work/out" -u @TAG@
}
start
