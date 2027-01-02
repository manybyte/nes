# NES API

Start with [getting started](getting-started.md) to select a cartridge profile and build a game.

Each guide explains the relevant C header, how to use the API during a game frame and the hardware requirements that affect it. Most modules also supply a matching ca65 include under `nes/`.

## Game runtime

- [Frame loop and interrupts](frame.md) — NMI, frame publication and callbacks.
- [Game clocks](clock.md) — frame-based timers, pause, resume and region selection.
- [Controller input](input.md) — button states, Four Score and Zapper.
- [Random numbers](random.md) — seeding and sampling.

## Graphics

- [NMI jobs](nmi-jobs.md) — optional bounded hardware work after ready-frame reservations.

- [PPU, VRAM and palettes](graphics.md) — display setup, direct transfers and buffered updates.
- [Drawing sprites](sprites.md) — OAM, sprite lists and metasprites.
- [Clipped metasprites](oam-clipping.md) — partially visible actors and masked viewports.
- [Pattern tables and CHR banking](chr-banking.md) — graphics selection by mapper.
- [Raster effects](raster.md) — scanline IRQs and sprite-zero scroll splits.
- [Timed HBlank programs](hblank.md) — declarative sequences of raster effects.

## Cartridge services

- [Program and data banking](banking.md) — temporary mappings, far calls and board capabilities.
- [Audio](audio.md) — pulse, triangle, noise and DMC controls.
- [Cartridge storage](storage.md) — work RAM and Mapper 30 flash.

[Project overview](../README.md)
