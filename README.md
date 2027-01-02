# NES

A cartridge runtime for NES games written in cc65 C or ca65 assembly with retro65. It provides startup, frame synchronization, PPU and sprite operations, mapper banking, controllers, timing, audio and cartridge storage.

Choose a library profile for your mapper. The common API works across the supported boards, with specialized graphics and storage features available where the hardware permits them.

## Install

```sh
pak install github:manybyte/nes@0.5 --profile m30
```

See [getting started](docs/getting-started.md) for cartridge profiles, building a ROM and linking with retro65.

## Documentation

The [API index](docs/api.md) is the entry point for using NES from C or assembly.

For higher-level game systems, including sprite and background animation, see [NES Game](https://github.com/manybyte/nes-game).
