#!/bin/sh
# 2 Ship 2 Harkinian (Majora's Mask) with the GLES2 renderer, the App Installer's app: its first start makes
# the game's assets from the player's ROM (common.sh). Saves, settings and assets in HOME/.config/2ship (overrides:
# its env); logs: HOME/logs/2ship.log and 2ship-import.log.
PORT=2ship ELF=2s2h.elf TITLE="Majora's Mask" O2RS=mm.o2r CONFIG=2ship2harkinian.json
KEEP="2ship2harkinian.json imgui.ini saves presets randomizer"
TAKES="the N64 USA version (1.0) or the GameCube USA one"
. ./common.sh

# mm.o2r by ZAPD, as the game calls it, less 5,000 harmless warnings in the log: in a folder in memory with a link to
# assets/, for the empty folders that it makes
take_out() {
    _tmp=/tmp/$PORT-extract
    rm -rf "$_tmp"
    mkdir -p "$_tmp" && ln -s "$app/assets" "$_tmp/assets" && cd "$_tmp" || return 1
    export ZAPD_PROGRESS=1
    spare "$app/zapd" ed -i "assets/xml/$2" -b "$1" -fl assets/filelists -gsf 0 \
        -rconf "assets/Config_$2.xml" -se OTR --otrfile "$work/out/mm.o2r" --portVer @TAG@ -o placeholder -osf placeholder \
        -Wno-hardcoded-pointer
    _code=$?
    cd "$app" && rm -rf "$_tmp"
    return $_code
}
start
