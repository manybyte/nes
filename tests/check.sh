#!/bin/sh
# Run at the project root via make check.
set -eu
out=build/check
mkdir -p "$out"
cc65 -Oirs -t nes -I include -o "$out/primitives.s" tests/primitives.c
ca65 -t nes -o "$out/primitives.o" "$out/primitives.s"
cc65 -Oirs -t nes -I include -o "$out/devices.s" tests/devices.c
ca65 -t nes -o "$out/devices.o" "$out/devices.s"
cc65 -Oirs -t nes -I include -o "$out/save-reset.s" tests/save_reset.c
ca65 -t nes -o "$out/save-reset.o" "$out/save-reset.s"
ld65 --remove-dead -C cfg/nes-nrom.cfg -Ln "$out/devices.lbl" -o "$out/devices.nes" "$out/devices.o" lib/nes-nrom.lib "$1"
cc65 -Oirs -t nes -I include -o "$out/oam-clipped.s" tests/oam_clipped.c
ca65 -t nes -o "$out/oam-clipped.o" "$out/oam-clipped.s"
ca65 -t nes -I asminc -o "$out/oam-clip-source.o" tests/oam_clip_source.s
ld65 --remove-dead -C cfg/nes-nrom.cfg -Ln "$out/oam-clipped.lbl" -m "$out/oam-clipped.map" -o "$out/oam-clipped.nes" "$out/oam-clipped.o" "$out/oam-clip-source.o" lib/nes-nrom.lib "$1"
ca65 -t nes -I asminc -o "$out/clock-source.o" tests/clock_source.s
cc65 -Oirs -t nes -I include -o "$out/clock.s" tests/clock.c
ca65 -t nes -o "$out/clock.o" "$out/clock.s"
for cfg in cfg/nes-*.cfg; do
    profile=${cfg#cfg/nes-}
    profile=${profile%.cfg}
    name=$out/$profile
    archive=lib/nes-${profile%%-*}.lib
    source=tests/boundary.c
    extra=
    ccflags=
    ldflags=
    case $profile in
        cnrom)
            source=tests/cnrom.c
            extra=$out/markers.o
            ca65 -t nes -I asminc -o "$extra" tests/markers.s
            ;;
        mmc2)
            source=tests/mmc2.c
            extra=$out/mmc2-markers.o
            ca65 -t nes -I asminc -o "$extra" tests/mmc2-markers.s
            ;;
        mmc4)
            source=tests/mmc4.c
            extra=$out/mmc4-markers.o
            ca65 -t nes -I asminc -o "$extra" tests/mmc4-markers.s
            ;;
        mmc5|mmc5-512k|mmc5-1m)
            source=tests/mmc5.c
            extra=$out/mmc5-markers.o
            ca65 -t nes -I asminc -o "$extra" tests/mmc5-markers.s
            ;;
        nrom-128) ccflags="-D NROM128";;
        mmc1) ccflags="-D MMC1_HORIZONTAL"; ldflags="-D NES_MIRRORING=0";;
        m30) ccflags="-D M30";;
    esac
    cc65 -Oirs -t nes -I include $ccflags -o "$name.s" "$source"
    ca65 -t nes -o "$name.o" "$name.s"
    ld65 --remove-dead $ldflags -C "$cfg" -Ln "$name.lbl" -o "$name.linked" "$name.o" $extra "$archive" "$1"
    python3 tools/finalize.py "$name.linked" "$name.nes"
    if grep -Eq '\.(oam_clip_|oam_meta_clip|_oam_meta_spr_clipped)' "$name.lbl"; then
        echo "Unused clipped metasprite state linked into $profile" >&2
        exit 1
    fi
    if grep -q '\._clock_' "$name.lbl"; then
        echo "Unused clock linked into $profile" >&2
        exit 1
    fi
    name=$out/clock-$profile
    ld65 --remove-dead -C "$cfg" -Ln "$name.lbl" -o "$name.linked" "$out/clock.o" "$out/clock-source.o" "$archive" "$1"
    python3 tools/finalize.py "$name.linked" "$name.nes"
    name=$out/primitives-$profile
    ld65 --remove-dead -C "$cfg" -Ln "$name.lbl" -o "$name.linked" "$out/primitives.o" "$archive" "$1"
    python3 tools/finalize.py "$name.linked" "$name.nes"
    case $profile in
        mmc1|mmc3|mmc4|mmc5)
            name=$out/battery-$profile
            ld65 --remove-dead -D __NES_BATTERY__=1 -C "$cfg" -Ln "$name.lbl" -o "$name.nes" "$out/primitives.o" "$archive" "$1"
            name=$out/save-reset-$profile
            ld65 --remove-dead -D __NES_BATTERY__=1 -C "$cfg" -Ln "$name.lbl" -o "$name.nes" "$out/save-reset.o" "$archive" "$1"
            ;;
    esac
done

for region in 1 2 3; do
    name=$out/clock-region-$region
    cc65 -Oirs -t nes -I include -D NES_REGION=$region -o "$name.s" tests/clock.c
    ca65 -t nes -o "$name.o" "$name.s"
    ca65 -t nes -I asminc -D NES_REGION=$region -o "$name-source.o" tests/clock_source.s
    ld65 --remove-dead -C cfg/nes-nrom.cfg -Ln "$name.lbl" -o "$name.nes" "$name.o" "$name-source.o" lib/nes-nrom.lib "$1"
done

for shift_bits in 8 9; do
    name=$out/mmc1-wram-$shift_bits
    ld65 --remove-dead -D NES_WRAM_SHIFT=$shift_bits -C cfg/nes-mmc1.cfg \
        -Ln "$name.lbl" -o "$name.nes" "$out/primitives.o" lib/nes-mmc1.lib "$1"
done

for shift_bits in 0 8 9 10 11; do
    name=$out/mmc5-wram-$shift_bits
    ld65 --remove-dead -D NES_WRAM_SHIFT=$shift_bits -C cfg/nes-mmc5.cfg \
        -Ln "$name.lbl" -o "$name.nes" "$out/primitives.o" lib/nes-mmc5.lib "$1"
done

if ld65 --remove-dead -D NES_PRG_BANKS=1 -C cfg/nes-nrom.cfg -o "$out/bad.nes" \
        "$out/nrom.o" lib/nes-nrom.lib "$1" 2>"$out/error"; then
    echo "Invalid NROM layout accepted" >&2
    exit 1
fi
grep -q 'NES_PRG_BANKS disagrees' "$out/error"
if ld65 --remove-dead -D NES_CHR_BANKS=8 -C cfg/nes-cnrom.cfg -o "$out/bad.nes" \
        "$out/cnrom.o" "$out/markers.o" lib/nes-cnrom.lib "$1" 2>"$out/error"; then
    echo "Invalid CNROM layout accepted" >&2
    exit 1
fi
grep -q 'CNROM requires four CHR banks' "$out/error"
python3 - <<'PY'
from pathlib import Path
from subprocess import run
for mapper in ("mmc1", "mmc3", "mmc4", "mmc5"):
    ram = Path(f"build/check/primitives-{mapper}.nes").read_bytes()
    nvram = Path(f"build/check/battery-{mapper}.nes").read_bytes()
    assert not (ram[6] & 2) and ram[10] == 7
    assert nvram[6] & 2 and nvram[10] == 0x70
cnrom = Path("build/check/cnrom.nes").read_bytes()
assert len(cnrom) == 16 + 32768 + 32768
assert cnrom[4:9] == bytes([2, 4, 0x31, 8, 0x20])
assert cnrom[16 + 32768::8192] == bytes(range(0x40, 0x44))
mmc2 = Path("build/check/mmc2.nes").read_bytes()
assert len(mmc2) == 16 + 131072 + 131072
assert mmc2[4:9] == bytes([8, 16, 0x91, 8, 0])
assert mmc2[10] == 0 and mmc2[11] == 0
assert mmc2[16 + 131072::4096] == bytes(range(0x40, 0x60))
mmc4 = Path("build/check/mmc4.nes").read_bytes()
assert len(mmc4) == 16 + 262144 + 131072
assert mmc4[4:9] == bytes([16, 16, 0xA1, 8, 0])
assert mmc4[10] == 7 and mmc4[11] == 0
assert mmc4[16 + 262144::4096] == bytes(range(0x40, 0x60))
for profile, prg in (("mmc5", 16), ("mmc5-512k", 32), ("mmc5-1m", 64)):
    rom = Path(f"build/check/{profile}.nes").read_bytes()
    assert len(rom) == 16 + prg * 16384 + 16 * 8192
    assert rom[4:9] == bytes([prg, 16, 0x51, 8, 0])
    assert rom[16 + prg * 16384::8192] == bytes(range(0x40, 0x50))
    assert int.from_bytes(rom[16 + prg * 16384 - 4:16 + prg * 16384 - 2], "little") == 0xffc0
nrom = Path("build/check/nrom-128.nes").read_bytes()
assert len(nrom) == 16 + 16384 + 8192 and nrom[4:6] == bytes([1, 1])
assert int.from_bytes(nrom[16+16384-4:16+16384-2], "little") == 0xffc0
name = Path("build/check/mmc1-512k")
rom = name.with_suffix(".nes")
data = rom.read_bytes()
bank = lambda i: data[16 + i * 16384:16 + (i + 1) * 16384]
assert bank(15) == bank(31) and bank(31)[-4:-2] != b"\xff\xff"
bad = name.with_suffix(".bad")
bad.write_bytes(data[:-1])
failed = run(["python3", "tools/finalize.py", bad, rom], capture_output=True)
assert failed.returncode and b"size disagrees" in failed.stderr and rom.read_bytes() == data
print("Profile links and layout checks passed. Runtime fixtures are in build/check.")
PY
