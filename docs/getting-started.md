# Getting started

## Build and install

Build with [retro65](https://github.com/manybyte/retro65), GNU Make and Python 3. The Makefile finds a built retro65 checkout next to NES, or you can add its tools to PATH and set RETRO65 to its root.

```c
#include <nes/nmi.h>
#include <nes/oam.h>

int main(void)
{
    oam_clear();
    for (;;) nmi_wait();
}
```

Save this as `game.c` and build from the checkout.

```sh
make -j8
cc65 -Oirs -t nes -I include -o build/game.s game.c
ca65 -t nes -I asminc -o build/game.o build/game.s
make rom PROFILE=nrom OBJECTS=build/game.o NES_LIB="$RETRO65/lib/nes.lib" ROM=build/game.nes
```

From a game project using Pak, install the cartridge profile you need.

```sh
pak install github:manybyte/nes@0.5 --profile m30
pak path --kind include
pak path --kind lib
```

Link the selected NES library before retro65's `nes.lib` with the matching linker config and `--remove-dead`. Assembly games export `_main` and use `.forceimport __STARTUP__`. Each C header has a corresponding assembly include where applicable.

When linking directly, run the provided finalizer. It is required for MMC1 512 KiB images to mirror the fixed code and interrupt vectors into both PRG halves.

```sh
ld65 --remove-dead -C cfg/nes-mmc1-512k.cfg -o game.linked game.o \
    lib/nes-mmc1.lib "$RETRO65/lib/nes.lib"
python3 tools/finalize.py game.linked game.nes
```

## Choose a cartridge

| Profile | PRG | Default graphics memory |
| --- | --- | --- |
| `nrom-128`, `nrom` | Fixed 16 or 32 KiB | 8 KiB ROM |
| `unrom`, `unrom-nc`, `unrom-256k` | 16 KiB banks | 8 KiB RAM |
| `cnrom` | Fixed 32 KiB | 32 KiB ROM |
| `mmc1`, `mmc1-512k` | 16 KiB banks | 8 KiB RAM |
| `mmc2` | 8 KiB switchable bank | 128 KiB ROM |
| `mmc3`, `mmc3-512k` | 8 KiB code and data banks | 8 KiB RAM |
| `mmc4` | 16 KiB banks | 128 KiB ROM |
| `mmc5`, `mmc5-512k`, `mmc5-1m` | 8 KiB code and data banks | 128 KiB ROM |
| `axrom` | 32 KiB banks | 8 KiB RAM |
| `m30`, `a53` | 16 KiB banks | 32 KiB RAM |

The linker config sets the ROM geometry and initial mirroring. Choose a mirroring mode supported by your board. For example, specify `NES_MIRRORING=3` for Mapper 30 four-screen mode. Runtime mirroring uses the board's supported `BANK_MIRROR_*` constants from `nes/bank.h`.

For pattern-table selection, see [CHR bank management](chr-banking.md). Use `nes/board.h` and `nes_board.flags` to inspect the linked board capabilities, such as `BOARD_IRQ`, `BOARD_CHR_SWITCH` and `BOARD_DATA_WINDOW`. The `nes/mapper_*.h` headers expose each board’s additional hardware controls. Keep raw mapping writes coordinated with the runtime’s bank shadows.

To build every board library and publishable package, run `make pak`. To build the cartridge regression fixtures, run `make check NES_LIB="$RETRO65/lib/nes.lib"`.

[API index](api.md)
