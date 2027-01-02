# Cartridge storage

Include `nes/wram.h` in C or `nes/wram.inc` in assembly. Work RAM availability depends on the cartridge profile and configured hardware.

## Work RAM

Use `wram_kind()` to identify `WRAM_NONE`, `WRAM_VOLATILE` or `WRAM_BATTERY`, and `wram_banks()` to get the available 8 KiB banks.

```c
#include <nes/wram.h>

static uint8 save[32];

if (wram_kind() == WRAM_BATTERY && wram_banks()) {
    if (wram_read(0, 0, save, sizeof(save))) {
        /* Validate and load the saved record. */
    }
}
```

| Function | Use |
| --- | --- |
| `wram_read(bank, offset, dst, len)` | Copy a range into main RAM. |
| `wram_write(bank, offset, src, len)` | Copy a range from main RAM or mapped PRG ROM. |
| `wram_enable(bank)` | Enable direct access to a bank at $6000–$7FFF. |
| `wram_disable()` | Release access or restore write protection, where supported. |

For copies, keep the buffer in $0200–$07FF (or mapped PRG ROM for a write source), require a nonempty range entirely within a single bank, and test the returned boolean. Rejected operations leave mapping and data intact. Successful copies disable WRAM on boards with protection. MMC4 work RAM stays mapped, and MMC5 reads remain possible when writes are locked.

Configure battery backing at link time with `__NES_BATTERY__=1` using compatible hardware. The game owns save format, initialization and validation.

## Mapper 30 flash

Include `nes/mapper_m30.h` or `nes/mapper_m30.inc` for board-specific storage.

- `m30_flash_id()` checks for a known writable device.
- `m30_flash_erase(bank, addr)` erases the sector containing the specified CPU address.
- `m30_flash_write(bank, addr, src, len)` programs erased bytes from RAM or fixed ROM.

Reserve dedicated PRG storage before using erase or program. Valid banks are 0–30 and CPU addresses $8000–$BFFF. Writes must fit within one 4 KiB sector. Check each result before advancing the save operation. Test the writable chip and persistence on your cartridge hardware before relying on it for saves.

[API index](api.md)
