#!/bin/sh
# Ghostship (Super Mario 64) with the GLES2 renderer, the App Installer's app: its first start makes the game's assets
# from the player's ROM (common.sh). Saves, settings and assets in HOME/.config/ghostship (overrides: its env); logs:
# HOME/logs/ghostship.log and ghostship-import.log.
PORT=ghostship ELF=Ghostship TITLE="Super Mario 64" O2RS=sm64.o2r CONFIG=ghostship.cfg.json KEEP=
TAKES="the N64 USA or Japan version"
. ./common.sh

# Torch makes sm64.o2r from the ROM $1, of version $2, before the game opens: with the game's window and textures out
# of the way it has the memory for itself, and if it runs out the system stops Torch, not the launcher
extract() {
    _work=$data/extract
    _said=$HOME/logs/$PORT-import.log
    rm -rf "$_work"
    mkdir -p "$_work/out"
    {
        say T "$TITLE"
        say U "Getting your game ready"
        say S "Taking the game out of your ROM"
        unzip -q -o "$app/assets/ymls.zip" config.yml "assets/ymls/$2/*" -d "$_work" 2>> "$_said"
        { TORCH_PROGRESS=1 sh -c 'echo 900 > /proc/self/oom_score_adj; exec "$@"' sh \
            "$app/torch" o2r "$1" -s "$_work" -d "$_work/out" -u @TAG@ 2>&1; echo $? > "$_work/exit"; } |
            while IFS= read -r _l; do case $_l in "P "*) echo "$_l" ;; *) echo "$_l" >> "$_said" ;; esac; done
        _rc=$(cat "$_work/exit")
        echo "$(date '+%F %T') torch: exit $_rc" >> "$_said"
        if [ "$_rc" = 0 ] && [ -s "$_work/out/sm64.o2r" ]; then
            sync
            mv "$_work/out/sm64.o2r" "$data/"
            sync
            say D "Your game is ready!"
        else
            case $_rc in
                137) say E "The memory ran out. Restart the console and open this again." ;;
                *) say E "The game could not be taken out of the ROM. The log is HOME/logs/%s." "$PORT-import.log" ;;
            esac
            say W "Press any button to go back"
        fi
    } | "$app/setup" "$app/fonts/PixelifySans.ttf" > /dev/null
    rm -rf "$_work"
    ready
}
start
