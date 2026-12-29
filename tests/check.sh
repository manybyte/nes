#!/bin/sh
# Run at the project root via make check.
set -eu
out=build/check
mkdir -p "$out"
for cfg in cfg/libnes-*.cfg; do
    profile=${cfg#cfg/libnes-}
    profile=${profile%.cfg}
    name=$out/$profile
    archive=lib/libnes-${profile%%-*}.lib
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
        nrom-128) ccflags="-D NROM128";;
        mmc1) ccflags="-D MMC1_HORIZONTAL"; ldflags="-D NES_MIRRORING=0";;
        m30) ccflags="-D M30";;
    esac
    cc65 -Oirs -t nes -I include $ccflags -o "$name.s" "$source"
    ca65 -t nes -o "$name.o" "$name.s"
    ld65 --remove-dead $ldflags -C "$cfg" -Ln "$name.lbl" -o "$name.linked" "$name.o" $extra "$archive" "$1"
    python3 tools/finalize.py "$name.linked" "$name.nes"
done

if ld65 --remove-dead -D NES_PRG_BANKS=1 -C cfg/libnes-nrom.cfg -o "$out/bad.nes" \
        "$out/nrom.o" lib/libnes-nrom.lib "$1" 2>"$out/error"; then
    echo "Invalid NROM layout accepted" >&2
    exit 1
fi
grep -q 'NES_PRG_BANKS disagrees' "$out/error"
if ld65 --remove-dead -D NES_CHR_BANKS=8 -C cfg/libnes-cnrom.cfg -o "$out/bad.nes" \
        "$out/cnrom.o" "$out/markers.o" lib/libnes-cnrom.lib "$1" 2>"$out/error"; then
    echo "Invalid CNROM layout accepted" >&2
    exit 1
fi
grep -q 'CNROM requires four CHR banks' "$out/error"
python3 - <<'PY'
from pathlib import Path
from subprocess import run
cnrom = Path("build/check/cnrom.nes").read_bytes()
assert len(cnrom) == 16 + 32768 + 32768
assert cnrom[4:9] == bytes([2, 4, 0x31, 8, 0x20])
assert cnrom[16 + 32768::8192] == bytes(range(0x40, 0x44))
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
