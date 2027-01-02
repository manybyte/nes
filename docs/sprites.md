# Drawing sprites

Include `nes/oam.h` in C or `nes/oam.inc` in assembly. Sprites are prepared in shadow OAM and copied to the PPU when the next ready frame is published.

## Prepare a sprite list

```c
#include <nes/oam.h>
#include <nes/nmi.h>

oam_clear();
oam_spr(64, 95, 16, 0);
oam_hide_rest();
nmi_wait();
```

The individual sprite call accepts X, hardware OAM Y (physical screen Y minus one), tile ID and attributes. Choose the attribute palette, or combine it with `OAM_FLIP_H`, `OAM_FLIP_V` and `OAM_BEHIND`.

| Function | Use |
| --- | --- |
| `oam_clear()` | Reset the append cursor to sprite zero. |
| `oam_set(offset)` | Start at a specific byte offset. Use 4 to preserve sprite zero. |
| `oam_spr(x, y, tile, attr)` | Append one hardware sprite. |
| `oam_meta_spr(x, y, data)` | Append the sprite records of a metasprite. |
| `oam_spr_fast(attr)` | Append using the preloaded `oam_spr_x/y/tile` variables. |
| `oam_hide_rest()` | Hide unused entries after drawing. |
| `oam_get()`, `oam_full()` | Inspect the cursor and whether all 64 slots are occupied. |
| `oam_size(tall)` | Choose 8×8 or 8×16 sprites. |

## Metasprites and visibility

A metasprite is a sequence of signed `dx, dy, tile, attr` byte records ending with $80 in the X-offset position. `oam_meta_spr` uses byte-coordinate wrapping. When actors can cross the screen edges, use the signed [clipped metasprite API](oam-clipping.md) so invisible parts stay hidden.

If another display library reserves sprites, respect its OAM slots and masking requirements before drawing actors.

[API index](api.md)
