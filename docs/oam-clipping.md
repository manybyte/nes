# Drawing clipped metasprites

An actor can be partly offscreen while still visible. Use the signed metasprite renderer to draw its visible sprite records without wrapping the hidden ones to the opposite side of the screen.

## Draw an actor

```c
#include <nes/oam.h>

static const uint8 frame[] = {
    0, 0, 20, 0,
    8, 0, 21, 0,
    0x80
};

void draw_actor(int16 screen_x, int16 screen_y)
{
    oam_meta_spr_clipped(screen_x, screen_y, frame);
}
```

Each frame record contains signed X and Y offsets, a tile ID and sprite attributes. A byte of $80 in the X offset position ends the list. Pass physical screen coordinates, so the renderer converts Y to the hardware OAM convention automatically.

Sprite origins at X=0–255 and physical Y=1–239 can be drawn. Records with origins above or to the left of that range are skipped. A tile at the right or bottom edge is clipped by the PPU. This works with both 8×8 and 8×16 sprites.

Prepare OAM as usual with `oam_clear()` or `oam_set(offset)`, draw your actors and call `oam_hide_rest()` before publishing the frame. Invisible records use no sprite slots, and drawing stops when OAM fills.

## Draw inside a masked playfield

Use `oam_meta_spr_clipped_bounds(x, y, frame, &limits)` with an `oam_clip_bounds` record for a viewport with a physical display mask.

For a visible rectangle with exclusive right and bottom edges and sprite height h, supply these inclusive origin limits.

| Field | Value |
| --- | --- |
| `min_x` | max(0, left − 7) |
| `max_x` | right − 1 |
| `min_oam_y` | max(0, top − h) |
| `max_oam_y` | min(238, bottom − 2) |

An inverted interval hides every record. For example, use `min_x=1` when the PPU hides the left eight pixels. The routine skips whole sprites outside the limits. The physical display mask clips the overlapping portions.

## In assembly

Include `nes/oam.inc`. Store the frame pointer in `oam_clip_data` and the signed physical screen coordinates in `oam_clip_x` and `oam_clip_y`. Call `oam_meta_clip_asm`, or fill `oam_clip_limits` and call `oam_meta_clip_bounds_asm` for a masked playfield.

These workspaces are mainline scratch storage. Standalone runtimes can instantiate the same renderer with `nes/oam_clip_core.inc`.

[API index](api.md)
