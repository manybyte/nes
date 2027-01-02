#!/bin/sh
# Run from the library root, using a trace-enabled ares FC web core.
set -eu
ca65=$1
cc65=$2
ld65=$3
neslib=$4
core=$5
out=build/hblank
mkdir -p "$out"
if "$ca65" -I asminc -o "$out/invalid.o" tests/hblank_invalid.s > "$out/invalid.log" 2>&1; then
    echo "Invalid HBlank sequence unexpectedly assembled" >&2
    exit 1
fi
grep -q "raster events need three scanlines" "$out/invalid.log"
check() {
    profile=$1
    region=$2
    mapper=${profile%%-*}
    flags="-D NES_REGION=$region"
    ldflags=
    case $mapper in
        unrom|mmc1|mmc3|axrom|m30|a53) flags="$flags -D RASTER_TEST_RAM";;
    esac
    case $mapper in
        mmc3) flags="$flags -D RASTER_TEST_MMC3";;
        mmc5) flags="$flags -D RASTER_TEST_MMC5"; ldflags="-D NES_RASTER_MMC5_OFFSET=1";;
        m30) flags="$flags -D RASTER_TEST_M30";;
    esac
    case $region in
        0) machine=NTSC-U;;
        1) machine=PAL;;
        2) machine=Dendy;;
    esac
    prefix=$out/$profile-$region
    "$cc65" -Oirs -t nes -I include $flags -o "$prefix-c.s" tests/hblank_fixture.c
    "$ca65" -t nes -o "$prefix-c.o" "$prefix-c.s"
    "$ca65" -g -I asminc $flags -o "$prefix.o" tests/hblank_fixture.s
    "$ld65" --remove-dead $ldflags -C "cfg/nes-$profile.cfg" -Ln "$prefix.lbl" -m "$prefix.map" -o "$prefix.linked" "$prefix-c.o" "$prefix.o" "lib/nes-$mapper.lib" "$neslib"
    python3 tools/finalize.py "$prefix.linked" "$prefix.nes"
    node tests/check_hblank.mjs "$core" "$prefix.nes" "$prefix.lbl" "$machine" "$mapper"
}
for mapper in nrom cnrom unrom mmc1 mmc2 mmc3 mmc4 mmc5 axrom m30 a53; do
    for region in 0 1 2; do check "$mapper" "$region"; done
done
for profile in nrom-128 unrom-256k unrom-nc mmc1-512k mmc3-512k mmc5-512k mmc5-1m; do check "$profile" 0; done
