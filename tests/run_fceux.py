#!/usr/bin/env python3
"""Execute libnes regression ROMs using headless FCEUX."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import uuid

PASS = 0x50


def result_address(labels):
    match = re.search(r"^al ([0-9a-fA-F]+) \._result$", labels.read_text(), re.MULTILINE)
    if not match:
        raise ValueError(f"missing _result in {labels}")
    return int(match.group(1), 16)


def run_rom(rom, address, executable, frames, timeout):
    with tempfile.TemporaryDirectory(prefix="libnes-fceux-") as directory:
        work = Path(directory)
        isolated_rom = work / rom.name
        shutil.copyfile(rom, isolated_rom)
        result = work / "result.txt"
        script = work / "test.lua"
        four_score = rom.stem == "devices"
        save_reset = "true" if rom.stem.startswith("save-reset-") else "false"
        script.write_text(f'''emu.speedmode("maximum")
local expect_reset = {save_reset}
local did_reset = false
for frame = 1, {frames} do
    emu.frameadvance()
    local value = memory.readbyte({address})
    if expect_reset and value == 0x41 then
        if not did_reset then
            did_reset = true
            emu.softreset()
        end
    elseif value ~= 0 then
        if expect_reset and not did_reset and value == 0x50 then
            value = 0x46
        end
        local file = assert(io.open({json.dumps(str(result))}, "w"))
        file:write(tostring(value))
        file:close()
        os.exit(0)
    end
end
os.exit(1)
''')
        command = [executable, "--no-config", "1", "--newppu", "0", "--sound", "0", "--loadstate", "99",
                   "--fourscore", "1" if four_score else "0", "--savestate", "99"]
        if four_score:
            # Movie playback supplies deterministic inputs even without a focused window.
            movie = work / "input.fm2"
            checksum = hashlib.md5(isolated_rom.read_bytes()[16:]).digest()
            encoded = base64.b64encode(checksum).decode("ascii")
            movie.write_text(f"version 3\nemuVersion 20700\nromFilename {rom.name}\n"
                             f"romChecksum base64:{encoded}\nguid {uuid.uuid4()}\n"
                             "palFlag 0\nfourscore 1\nport0 1\nport1 1\nport2 0\n" +
                             "|0|.......A|......B.|.....S..|....T...||\n" * (frames + 1))
            command.extend(["--playmov", str(movie)])
        command.extend(["--loadlua", str(script), str(isolated_rom)])
        env = dict(os.environ, SDL_VIDEODRIVER="dummy", QT_QPA_PLATFORM="offscreen")
        try:
            completed = subprocess.run(command, cwd=work, env=env, capture_output=True,
                                       text=True, errors="replace", timeout=timeout)
        except subprocess.TimeoutExpired:
            return False, f"no result within {timeout} seconds"
        if result.exists():
            value = int(result.read_text())
            return value == PASS, f"result ${value:02X}"
        output = (completed.stdout + completed.stderr).splitlines()
        return False, f"no result within {frames} frames (exit {completed.returncode})\n" + "\n".join(output[-8:])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", nargs="?", type=Path, default=Path("build/check"))
    parser.add_argument("--fceux", default="fceux")
    parser.add_argument("--frames", type=int, default=300)
    parser.add_argument("--timeout", type=int, default=15)
    args = parser.parse_args()
    executable = shutil.which(args.fceux)
    if executable is None:
        parser.error("FCEUX is required for runtime tests")
    if args.frames <= 0 or args.timeout <= 0:
        parser.error("frames and timeout must be positive")
    fixtures = sorted(path for path in args.directory.glob("*.nes") if path.with_suffix(".lbl").is_file())
    if not fixtures:
        parser.error("no regression ROMs found; run make check first")
    failures = 0
    for rom in fixtures:
        try:
            passed, detail = run_rom(rom, result_address(rom.with_suffix(".lbl")), executable,
                                     args.frames, args.timeout)
        except (OSError, ValueError) as error:
            passed, detail = False, str(error)
        failures += not passed
        print(f"{'PASS' if passed else 'FAIL'} {rom.name} ({detail})")
    print(f"{len(fixtures) - failures} passed, {failures} failed")
    return int(failures != 0)


if __name__ == "__main__":
    raise SystemExit(main())
