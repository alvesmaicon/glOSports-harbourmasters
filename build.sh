#!/usr/bin/env bash
# Ocarina of Time (Ship of Harkinian), Majora's Mask (2 Ship 2 Harkinian) and Super Mario 64 (Ghostship) for goodluckOS,
# without the games.
#   ./build.sh [oot|mm|sm64] assets    the port's o2r, and the game's from the rom in out/roms/<game>
#   ./build.sh [oot|mm|sm64] game      the armhf binary, with the GLES2 renderer (patches/lus)
#   ./build.sh [oot|mm|sm64] libs      the libraries it needs that goodluckOS lacks, into libs/
#   ./build.sh [oot|mm|sm64] pack      launcher and assets/ into the folder, and <port>.tar for HOME/ports
#   ./build.sh [oot|mm|sm64] app       the App Installer's zip, out/<App>-<version>.zip, from out/<port> (game, assets and
#                                      libs first): no game in it; the player's ROM is extracted on the console.
#                                      APP_VERSION: default git describe
#   ./build.sh [oot|mm|sm64] native    the same game for this machine (64-bit), in out/native/<port>
#   ./build.sh [oot|mm|sm64] shot [s]  the binary under qemu-arm on Xvfb (llvmpipe, GLES2), screenshots in out/shots/<port>
#   ./build.sh [oot|mm|sm64]           assets, game, libs and pack
# oot is the default; its port is soh, mm's is 2ship, sm64's is ghostship. Output in out/<port>.
# Runs in the glosports-harbourmasters image (Dockerfile; shot in tools/shot.Dockerfile's), sources and build trees in
# the harbourmasters-work volume, or in the folder HM_WORK names (an absolute path, for a full Docker disk).
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
IMAGE=glosports-harbourmasters

if [ ! -f /.dockerenv ]; then
    docker image inspect $IMAGE >/dev/null 2>&1 || docker build -t $IMAGE "$HERE"
    case " $* " in *" shot "*)
        docker image inspect $IMAGE-shot >/dev/null 2>&1 || docker build -t $IMAGE-shot -f "$HERE/tools/shot.Dockerfile" "$HERE/tools"
        IMAGE=$IMAGE-shot ;;
    esac
    exec docker run --rm -i -v "$HERE:/repo" -v "${HM_WORK:-harbourmasters-work}:/work" -e GL_JOBS -e ZELDA_ELF -e SHOTS -e ZELDA_GLES2 \
        -e LUS_TEXLOG -e APP_VERSION $IMAGE /repo/build.sh "$@"
fi

GAME=oot
case "${1:-}" in oot | mm | sm64) GAME=$1; shift ;; esac
# a folder of the Mac's as /work belongs to another user in the container
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0='*'

W=/work/zelda
LUS=("$HERE"/patches/lus/*.patch)
case $GAME in
    oot) PORT=soh URL=https://github.com/HarbourMasters/Shipwright.git TAG=9.3.0 REV=ecd889c2
        SRC=$W/src/Shipwright BLD=$W/build TARGET=soh ELF=soh/soh.elf DEPS= ;;
    mm) PORT=2ship URL=https://github.com/HarbourMasters/2ship2harkinian.git TAG=5.0.1 REV=8a24047f
        SRC=$W/src/2ship2harkinian BLD=$W/build-mm TARGET=2ship ELF=mm/2s2h.elf
        DEPS=-DCMAKE_PROJECT_2s2h_INCLUDE=$HERE/cmake/2ship-deps.cmake ;;
    # its libultraship is newer: the first two patches have their own version. No mods' compiler (TinyCC) nor mods' server
    # CMP0126: without it the first configure of a tree names the settings gControlNav, the next ones gSettings.ControlNav
    sm64) PORT=ghostship URL=https://github.com/HarbourMasters/Ghostship.git TAG=3.0.0 REV=deb091c2
        SRC=$W/src/Ghostship BLD=$W/build-sm64 TARGET=Ghostship ELF=Ghostship
        LUS=("$HERE"/patches/lus-ghostship/*.patch "$HERE"/patches/lus/0003-*.patch)
        DEPS="-DCMAKE_PROJECT_Ghostship_INCLUDE=$HERE/cmake/2ship-deps.cmake -DENABLE_SCRIPTING=OFF -DUSE_SATELLA=OFF -DUSE_NETWORKING=OFF
            -DCMAKE_POLICY_DEFAULT_CMP0126=NEW" ;;
esac
EXTRACTOR=torch
[ $GAME != mm ] || EXTRACTOR=zapd
OUT=/repo/out/$PORT
ROMS=/repo/out/roms/$GAME
ARMFLAGS="-march=armv7-a -mtune=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard"
JOBS=${GL_JOBS:-$(nproc)}
COMMON=$W/build # toolchain file and libzip, shared by both games
PREFIX=$COMMON/armhf-prefix
LIBZIP=1.12.1
LIBZIP_SHA=3b66fe92cbc768d8d4d16e1427bfb7399e15d9c2795c2fc482e7b30a6332a422

source_tree() {
    mkdir -p "$W/src" "$BLD" "$OUT"
    [ -d "$SRC" ] || git clone -q --depth 1 --branch $TAG "$URL" "$SRC"
    [ "$(git -C "$SRC" rev-parse --short=8 HEAD)" = $REV ] || { echo "$PORT is not at $REV" >&2; exit 1; }
    git -C "$SRC" submodule update --init --depth 1 -q
    apply_patches "$SRC" "$HERE"/patches/$PORT/*.patch
    apply_patches "$SRC/libultraship" "${LUS[@]}"
    case $GAME in
        oot) apply_patches "$SRC/torch" "$HERE"/patches/torch/*.patch ;;
        mm) apply_patches "$SRC/ZAPDTR" "$HERE"/patches/zapd/*.patch ;;
        sm64) apply_patches "$SRC/Torch" "$HERE"/patches/torch/*.patch "$HERE"/patches/torch-program/*.patch ;;
    esac
}

# Patches $2... onto the tree $1, from a clean one, unless they are the ones it already has
apply_patches() {
    local tree=$1 p sum stamp; shift
    stamp=$(git -C "$tree" rev-parse --absolute-git-dir)/goodluck-patches
    sum=$(cat "$@" | sha256sum)
    [ "$(cat "$stamp" 2>/dev/null)" != "$sum" ] || return 0
    rm -f "$stamp"
    git -C "$tree" checkout -q -- .
    git -C "$tree" clean -q -fd
    for p in "$@"; do git -C "$tree" apply "$p" || { echo "${p##*/} does not apply" >&2; exit 1; }; done
    echo "$sum" > "$stamp"
}

toolchain() {
    cat > "$COMMON/armhf.cmake" <<'EOF'
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR arm)
set(CMAKE_C_COMPILER arm-linux-gnueabihf-gcc)
set(CMAKE_CXX_COMPILER arm-linux-gnueabihf-g++)
set(CMAKE_LIBRARY_ARCHITECTURE arm-linux-gnueabihf)
set(ENV{PKG_CONFIG_LIBDIR} /usr/lib/arm-linux-gnueabihf/pkgconfig:/usr/share/pkgconfig)
EOF
}

configure_native() {
    cmake -S "$SRC" -B "$BLD/native" -G Ninja -DCMAKE_BUILD_TYPE=Release -DUSE_OPENGLES=ON -DUSE_GLES2=ON $DEPS
}

assets() {
    case $GAME in
        oot)
            cmake -S "$SRC" -B "$BLD/tools" -G Ninja -DCMAKE_BUILD_TYPE=Release -DSOH_TOOLS_ONLY=ON -DSOH_ROM_PATH="$ROMS"
            cmake --build "$BLD/tools" -j "$JOBS" --target GenerateSohOtr
            cp "$BLD/tools/soh/soh.o2r" "$OUT/"
            if ls "$ROMS"/*.z64 >/dev/null 2>&1; then
                cmake --build "$BLD/tools" -j "$JOBS" --target ExtractAssets
                cp "$BLD/tools/soh/"oot*.o2r "$OUT/"
            else
                echo "no rom in $ROMS: only soh.o2r" >&2
            fi
            ;;
        mm)
            # ZAPD from the native tree; the extractor runs in mm/ like the ExtractAssets target, with the rom given
            local rom mode=--norom
            rom=$(ls "$ROMS"/*.z64 2>/dev/null | head -1) || true
            [ -n "$rom" ] && mode="--non-interactive --xml-root ../mm/assets/xml" || echo "no rom in $ROMS: only 2ship.o2r" >&2
            configure_native
            cmake --build "$BLD/native" -j "$JOBS" --target ZAPD
            # 2Ship keeps its own copy of libultraship's shaders (SoH copies them at build time): use the patched ones
            cp -r "$SRC/libultraship/src/fast/shaders/." "$SRC/mm/assets/custom/shaders/"
            (cd "$SRC/mm" && rm -f mm.o2r 2ship.o2r &&
                python3 ../OTRExporter/extract_assets.py -z "$BLD/native/ZAPD/ZAPD.out" $mode --custom-otr-file 2ship.o2r \
                    --custom-assets-path "$SRC/mm/assets/custom" --port-ver $TAG ${rom:+"$rom"})
            cp "$SRC/mm/2ship.o2r" "$OUT/"
            [ -z "$rom" ] || cp "$SRC/mm/mm.o2r" "$OUT/"
            ;;
        sm64)
            # Torch by itself: it packs port/ (with the patched shaders) and extracts the ROM, as it does on the console
            local rom
            rom=$(ls "$ROMS"/*.z64 2>/dev/null | head -1) || true
            torch "$BLD/torch-native"
            cp -r "$SRC/libultraship/src/fast/shaders/." "$SRC/port/shaders/"
            rm -f "$OUT"/*.o2r
            (cd "$SRC" && "$BLD/torch-native/torch" pack port "$OUT/ghostship.o2r" o2r -u $TAG)
            if [ -n "$rom" ]; then "$BLD/torch-native/torch" o2r "$rom" -s "$SRC" -d "$OUT" -u $TAG
            else echo "no rom in $ROMS: only ghostship.o2r" >&2; fi
            ;;
    esac
    ls -l "$OUT"/*.o2r
}

# Torch as a program of its own, for Super Mario 64 only, built in $1 with the options that follow
torch() {
    local dir=$1 other d deps=(); shift
    # with the libraries that the other build trees have downloaded
    for other in "$BLD/armhf" "$BLD/torch-native"; do
        [ "$other" != "$dir" ] && [ -f "$other/build.ninja" ] || continue
        for d in "$other"/_deps/*-src; do deps+=("-DFETCHCONTENT_SOURCE_DIR_$(basename "${d%-src}" | tr a-z A-Z)=$d"); done
    done
    cmake -S "$SRC/Torch" -B "$dir" -G Ninja -DCMAKE_BUILD_TYPE=Release -DUSE_STANDALONE=ON -DBUILD_MK64=OFF -DBUILD_SF64=OFF \
        -DBUILD_PM64=OFF -DBUILD_FZERO=OFF -DBUILD_BK64=OFF -DBUILD_MARIO_ARTIST=OFF -DBUILD_NAUDIO=ON -DBUILD_OOT=OFF \
        ${deps[@]+"${deps[@]}"} "$@"
    cmake --build "$dir" -j "$JOBS" --target torch
}

# libultraship wants a system libzip; the console has none, and Debian's pulls in GnuTLS. Static, zlib only.
build_libzip() {
    local t=$W/src/libzip-$LIBZIP.tar.gz
    [ -f "$PREFIX/lib/libzip.a" ] && return
    echo "$LIBZIP_SHA  $t" | sha256sum -c --status 2>/dev/null ||
        curl -fsSL -o "$t" https://github.com/nih-at/libzip/releases/download/v$LIBZIP/libzip-$LIBZIP.tar.gz
    echo "$LIBZIP_SHA  $t" | sha256sum -c --quiet
    rm -rf "$COMMON/libzip-src"; mkdir -p "$COMMON/libzip-src"
    tar -xzf "$t" -C "$COMMON/libzip-src" --strip-components=1
    cmake -S "$COMMON/libzip-src" -B "$COMMON/libzip" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$COMMON/armhf.cmake" \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="$ARMFLAGS" -DCMAKE_INSTALL_PREFIX="$PREFIX" \
        -DBUILD_SHARED_LIBS=OFF -DENABLE_COMMONCRYPTO=OFF -DENABLE_GNUTLS=OFF -DENABLE_MBEDTLS=OFF \
        -DENABLE_OPENSSL=OFF -DENABLE_WINDOWS_CRYPTO=OFF -DENABLE_BZIP2=OFF -DENABLE_LZMA=OFF -DENABLE_ZSTD=OFF \
        -DBUILD_TOOLS=OFF -DBUILD_REGRESS=OFF -DBUILD_OSSFUZZ=OFF -DBUILD_EXAMPLES=OFF -DBUILD_DOC=OFF
    cmake --build "$COMMON/libzip" -j "$JOBS" --target install
}

game() {
    mkdir -p "$COMMON"
    toolchain
    build_libzip
    cmake -S "$SRC" -B "$BLD/armhf" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$COMMON/armhf.cmake" -DCMAKE_PREFIX_PATH="$PREFIX" \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="$ARMFLAGS -isystem $PREFIX/include" \
        -DCMAKE_CXX_FLAGS="$ARMFLAGS -isystem $PREFIX/include" -DUSE_OPENGLES=ON -DUSE_GLES2=${ZELDA_GLES2:-ON} $DEPS
    cmake --build "$BLD/armhf" -j "$JOBS" --target $TARGET -- -k 0
    cp "$BLD/armhf/$ELF" "$OUT/"
    arm-linux-gnueabihf-strip "$OUT/$(basename $ELF)"
    # the program that takes the game out of the ROM on the console, before it opens
    case $GAME in
        oot) cmake --build "$BLD/armhf" -j "$JOBS" --target soh-torch
            cp "$BLD/armhf/soh-torch" "$OUT/torch" ;;
        mm) cmake --build "$BLD/armhf" -j "$JOBS" --target ZAPD
            cp "$BLD/armhf/ZAPD/ZAPD.out" "$OUT/zapd" ;;
        sm64) torch "$BLD/torch-armhf" -DCMAKE_TOOLCHAIN_FILE="$COMMON/armhf.cmake" -DCMAKE_C_FLAGS="$ARMFLAGS" -DCMAKE_CXX_FLAGS="$ARMFLAGS"
            cp "$BLD/torch-armhf/torch" "$OUT/" ;;
    esac
    arm-linux-gnueabihf-strip "$OUT/$EXTRACTOR"
}

# Both ports refuse to start without an assets/ folder beside the binary, even with their o2r ready; the full
# one (the extractor's xml) only matters for extracting on the console. SoH also reads its config.yml.
port_assets() {
    mkdir -p "$1/assets"
    [ $GAME != oot ] || cp "$SRC/soh/assets/yml/config.yml" "$1/assets/"
}

# The same game for the build machine (64-bit, its own GL), to tell 32-bit bugs from renderer ones
native() {
    local dir=/repo/out/native/$PORT
    configure_native
    cmake --build "$BLD/native" -j "$JOBS" --target $TARGET -- -k 0
    mkdir -p "$dir"
    cp "$BLD/native/$ELF" "$dir/"
    port_assets "$dir"
}

# What every goodluckOS has, the upstream image too (glibc, the C++ runtime, SDL2, Mesa, ALSA and the libraries the
# launcher draws with), as the Luanti app counts on
SYSTEM_LIBS=" ld-linux-armhf.so.3 libc.so.6 libm.so.6 libdl.so.2 libpthread.so.0 librt.so.1 libstdc++.so.6 libgcc_s.so.1
    libSDL2-2.0.so.0 libz.so.1 libpng16.so.16 libasound.so.2 libdrm.so.2 libEGL.so.1 libGLESv2.so.2 libfreetype.so.6 "

# Copy each NEEDED library (and its own NEEDED, recursively) that goodluckOS doesn't ship
libs() {
    local queue=("$OUT/$(basename $ELF)" "$OUT/$EXTRACTOR") seen=" " f lib path
    rm -rf "$OUT/libs"; mkdir -p "$OUT/libs"
    while [ ${#queue[@]} -gt 0 ]; do
        f=${queue[0]}; queue=("${queue[@]:1}")
        for lib in $(arm-linux-gnueabihf-readelf -d "$f" | sed -n 's/.*Shared library: \[\(.*\)\]/\1/p'); do
            case "$seen" in *" $lib "*) continue ;; esac
            seen="$seen$lib "
            case "$(echo $SYSTEM_LIBS | sed 's/^/ /; s/$/ /')" in *" $lib "*) continue ;; esac
            path=$(find /usr/lib/arm-linux-gnueabihf /lib/arm-linux-gnueabihf -name "$lib" 2>/dev/null | head -1)
            [ -n "$path" ] || { echo "missing on both sides: $lib" >&2; continue; }
            cp -L "$path" "$OUT/libs/"
            queue+=("$path")
        done
    done
    ls -l "$OUT/libs"
}

# The port folder as one tar for HOME/ports
pack() {
    cp "$HERE/app/$PORT/$PORT.sh" "$OUT/"
    cp "$HERE/app/$PORT/defaults.json" "$OUT/defaults.json"
    port_assets "$OUT"
    # The launcher icon from tools/cover.py, which runs on the host (the games' own art, so it isn't in git)
    [ ! -f /repo/out/covers/$PORT.png ] || cp /repo/out/covers/$PORT.png "$OUT/icon.png"
    tar -cf /repo/out/$PORT.tar -C "$(dirname "$OUT")" $PORT
    ls -l /repo/out/$PORT.tar
}

# The binary under qemu-arm on Xvfb, GLES2 on Mesa's llvmpipe: a screenshot every 30 s for $1 seconds
# (ZELDA_ELF picks another binary, a 64-bit one runs without qemu; SHOTS another folder)
shot() {
    local secs=${1:-300} run=/tmp/$PORT-run shots=${SHOTS:-/repo/out/shots/$PORT} elf=${ZELDA_ELF:-$OUT/$(basename $ELF)} t xvfb game
    rm -rf "$run" "$shots"; mkdir -p "$run" "$shots"
    cp "$OUT"/*.o2r "$elf" "$run/"
    port_assets "$run"
    Xvfb :9 -screen 0 1280x960x24 -nolisten tcp & xvfb=$!
    sleep 1
    local qemu=qemu-arm
    [ "$(od -An -tx1 -j4 -N1 "$elf" | tr -d ' ')" = 02 ] && qemu=""
    (cd "$run" && SHIP_HOME=$run DISPLAY=:9 SDL_AUDIODRIVER=dummy QEMU_LD_PREFIX=/ \
        exec $qemu "$run/$(basename "$elf")" > "$shots/$PORT.log" 2>&1) & game=$!
    for ((t = 30; t <= secs; t += 30)); do
        sleep 30
        kill -0 $game 2>/dev/null || { echo "$PORT exited before ${t}s"; break; }
        DISPLAY=:9 import -window root "$shots/t$t.png"
    done
    kill -9 $game 2>/dev/null || true
    kill $xvfb
    ls "$shots"
}

# The App Installer's folder: the game, the port's own o2r, libs, what its extractor reads from assets/ (2ship's xml,
# soh's Torch yml as one zip, unpacked for the ROM's version only), the setup screen, app/common.sh and app/<port>/
build_app() {
    local folder a v bad zip f
    case $GAME in oot) folder=ShipOfHarkinian ;; mm) folder=2Ship2Harkinian ;; sm64) folder=Ghostship ;; esac
    a=/repo/out/app/$folder
    [ -f "$OUT/$(basename $ELF)" ] && [ -f "$OUT/$EXTRACTOR" ] && [ -d "$OUT/libs" ] || { echo "no out/$PORT: ./build.sh $GAME game, assets and libs first"; exit 1; }
    rm -rf "$a"
    mkdir -p "$a/assets" "$a/licenses"
    cp "$OUT/$(basename $ELF)" "$OUT/$EXTRACTOR" "$OUT/$PORT.o2r" "$a/"
    cp -r "$OUT/libs" "$a/"
    cp -r "$HERE/app/fonts" "$HERE/app/common.sh" "$HERE/app/$PORT/." "$a/"
    sed -i "s/@TAG@/$TAG/" "$a/$PORT.sh"
    case $GAME in
        mm) cp -r "$SRC/mm/assets/extractor/." "$a/assets/"
            cp -r "$SRC/mm/assets/xml" "$a/assets/"
            cp "$SRC/ZAPDTR/LICENSE" "$a/licenses/LICENSE.zapd.txt" ;;
        oot) cp "$SRC/soh/assets/yml/config.yml" "$a/assets/"
            cp "$SRC/torch/LICENSE" "$a/licenses/LICENSE.torch.txt"
            (cd "$SRC/soh/assets/yml" && rm -f "$a/assets-yml.zip" && zip -q -r -9 "$a/assets-yml.zip" . -x config.yml) ;;
        sm64) cp "$SRC/Torch/LICENSE" "$a/licenses/LICENSE.torch.txt"
            (cd "$SRC" && zip -q -r -9 "$a/assets/ymls.zip" config.yml assets/ymls) ;;
    esac
    arm-linux-gnueabihf-gcc $ARMFLAGS -O2 -Wall -D_REENTRANT -I/usr/include/SDL2 "$HERE/native/setup.c" -o "$a/setup" \
        -lSDL2 -lSDL2_ttf
    arm-linux-gnueabihf-strip "$a/setup"

    cp "$HERE/LICENSE" "$a/licenses/LICENSE.port.txt"
    cp "$HERE"/licenses/*.txt "$a/licenses/"
    cp "$SRC/libultraship/LICENSE" "$a/licenses/LICENSE.libultraship.txt"
    [ ! -f "$SRC/LICENSE" ] || cp "$SRC/LICENSE" "$a/licenses/LICENSE.$PORT.txt"
    [ ! -f "$SRC/LICENSE.md" ] || cp "$SRC/LICENSE.md" "$a/licenses/LICENSE.$PORT.txt"
    cp "$COMMON/libzip-src/LICENSE" "$a/licenses/LICENSE.libzip.txt"
    for f in "$a"/libs/*; do
        [ -e "$f" ] || continue # (Ghostship needs none)
        f=$(dpkg -S "$(basename "$f")" 2>/dev/null | grep ':armhf:' | head -n 1 | cut -d: -f1)
        [ -z "$f" ] || cp "/usr/share/doc/$f:armhf/copyright" "$a/licenses/$f.copyright.txt" 2>/dev/null ||
            cp "/usr/share/doc/$f/copyright" "$a/licenses/$f.copyright.txt"
    done

    v=${APP_VERSION:-$(git -c safe.directory='*' -C /repo describe --tags --always --dirty)}
    sed -i "s/@VERSION@/$v/" "$a/app.puppy"

    # what the card (FAT) can't hold: links, names it refuses, names that differ only in case
    bad=$(cd "${a%/*}" && { find "$folder" -type l; find "$folder" -name '*[\\:*?"<>|]*'; find "$folder" | tr A-Z a-z | sort | uniq -d; })
    [ -z "$bad" ] || { echo "not for a FAT card:"; echo "$bad"; exit 1; }
    zip=/repo/out/$folder-$v.zip
    rm -f "$zip"
    (cd "${a%/*}" && python3 -c 'import os, sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for root, dirs, files in os.walk(sys.argv[2]):
        dirs.sort()
        for f in sorted(files): z.write(os.path.join(root, f))' "$zip" "$folder")
    echo "== out/${zip##*/}: $(find "$a" -type f | wc -l) files, $(du -sm "$a" | cut -f1) MB unpacked," \
        "$(($(stat -c %s "$zip") / 1048576)) MB zipped"
}

source_tree
case "${1:-all}" in
    assets) assets ;;
    game) game ;;
    libs) libs ;;
    pack) pack ;;
    native) native ;;
    shot) shot "${2:-}" ;;
    app) build_app ;;
    all) assets; game; libs; pack ;;
    *) echo "usage: $0 [oot|mm|sm64] [assets|game|libs|pack|app|native|shot [seconds]]" >&2; exit 1 ;;
esac
