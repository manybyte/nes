# Scanline interrupts and sprite-zero splits

These APIs support effects tied to the position of the PPU beam. Use [HBlank effect programs](hblank.md) for a timed sequence of scroll, mask or pattern changes.

## Schedule a scanline IRQ

Include `nes/raster.h` and `nes/irq.h`. On MMC3 and MMC5, schedule a callback at a particular scanline and let the library rearm the first event at each NMI.

```c
static volatile uint8 reached_line;

static void scanline_hook(void)
{
    reached_line = 1;
    raster_next(0);
}

/* Setup with a supported mapper and the display configured. */
irq_set_hook(scanline_hook);
if (raster_at(100)) {
    irq_on();
}
```

| Function | Use |
| --- | --- |
| `raster_at(line)` | Schedule the initial scanline for each frame. |
| `raster_next(lines)` | Schedule a relative delay from inside the IRQ; zero ends events for this frame. |
| `raster_off()` | Cancel current and future events. |

These calls return false for unsupported boards or invalid line values. MMC5 supports target lines 1–239; MMC3 also accepts zero and requires background patterns at $0000 and 8×8 sprites at $1000. Enable rendering and interrupts during use. The library acknowledges mapper IRQs before the game callback. Coordinate other IRQ sources and keep the callback short.

## Split at sprite zero

Include `nes/split.h` or `nes/split.inc`. Reserve sprite zero and position its opaque pixel over an opaque background pixel. Both rendering layers must be visible there.

From the main thread, call `split_scroll(x, y)` to wait for the overlap and change the scroll. To avoid waiting forever if the marker is missed, use `split_scroll_timeout(x, y, polls)`, which returns false without writing scroll if the shared status-read budget runs out.

[API index](api.md)
