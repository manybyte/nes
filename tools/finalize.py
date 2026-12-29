"""Validate a raw libnes link and emit a complete NES 2.0 cartridge."""
import argparse
from pathlib import Path
from tempfile import NamedTemporaryFile

HEADER = 16
BANK = 16384


def finalize(image):
    if (len(image) < HEADER or image[:4] != b"NES\x1a"
            or image[7] & 12 != 8 or image[6] & 4):
        raise ValueError("expected a trainer-free NES 2.0 image")
    mapper = (image[6] >> 4) | (image[7] & 240) | ((image[8] & 15) << 8)
    prg = image[4] | ((image[9] & 15) << 8)
    chr_rom = image[5] | ((image[9] >> 4) << 8)
    if not prg or len(image) != HEADER + BANK * prg + 8192 * chr_rom:
        raise ValueError("image size disagrees with header")
    if mapper == 1 and prg == 32:
        target = HEADER + 15 * BANK
        source = HEADER + 31 * BANK
        fixed = image[source:source + BANK]
        if image[target:target + BANK] not in (b"\xff" * BANK, fixed):
            raise ValueError("bank 15 contains unexpected data")
        reset = int.from_bytes(fixed[-4:-2], "little")
        if not 0xc000 <= reset < 0xfffa or fixed[reset - 0xc000] != 0x78:
            raise ValueError("invalid MMC1 reset vector or missing SEI")
        image[target:target + BANK] = fixed
    return image


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("linked", type=Path)
    parser.add_argument("rom", type=Path)
    args = parser.parse_args()
    try:
        image = finalize(bytearray(args.linked.read_bytes()))
    except ValueError as error:
        parser.error(str(error))
    args.rom.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=args.rom.parent, delete=False) as output:
        output.write(image)
    Path(output.name).replace(args.rom)


if __name__ == "__main__":
    main()
