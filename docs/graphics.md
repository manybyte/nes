# PPU, VRAM and palettes

Use direct PPU transfers to load a scene while rendering is disabled. During gameplay, prepare display changes in the main loop and publish them with `nmi_wait()`.

## Load the display

Include `nes/ppu.h`, `nes/vram.h` and `nes/pal.h` to set up tiles, the initial nametable and palettes.

```c
ppu_off();
vram_inc(false);
vram_addr(0x2000);
vram_fill(0, 1024);
pal_all(scene_palette);
ppu_scroll(0, 0);
ppu_on();
```

`ppu_off()` and `ppu_on()` wait for NMI to publish the rendering state. The latter enables background, sprites and both left-edge masks. For custom display modes, set the control and mask shadows with `ppu_set_ctrl(ctrl)` and `ppu_set_mask(mask)`, then publish with `nmi_wait()`. The corresponding getters read the prepared values.

Use `PPU_CTRL_BG_1000` and `PPU_CTRL_SPR_1000` to choose the upper pattern table. `ppu_scroll(x, y)` selects a position in the logical 512×480 pixel nametable space. The cartridge's mirroring determines which nametables are physically independent.

## Direct VRAM transfers

Use with rendering off and exclusive PPU access. Set the address and increment before starting a transfer.

| Function | Use |
| --- | --- |
| `vram_addr(addr)` | Set the next PPU address. |
| `vram_inc(by32)` | Select address increment of 1 or 32. |
| `vram_put(value)` | Write one byte. |
| `vram_write(src, len)` | Copy bytes from CPU memory. |
| `vram_fill(value, len)` | Repeat a byte. |
| `vram_read(dst, len)` | Read buffered pattern or nametable data; primes the PPU buffer once. |
| `vram_read_raw(dst, len)` | Perform immediate reads, including palette reads on supporting PPUs. Mask palette values to six bits. |
| `vram_unrle(data)`, `vram_unrle_checked(data, size, limit)` | Load a tagged run-length compressed stream. The checked version validates the entire stream before writing. |

For RLE, the first byte specifies the tag. Each occurrence of the tag followed by a count repeats the last literal that many additional times. A count of zero terminates the stream.

## Palettes

The palette functions prepare edits for the next available ready frame.

- `pal_all(pal)` sets all 32 palette entries.
- `pal_bg(pal)` and `pal_spr(pal)` set the 16 background or sprite entries.
- `pal_col(index, color)` edits a single color.
- `pal_clear()` sets the palettes to black.
- `pal_bright(level)` changes display brightness from 0 (darkest) through 4 (normal) to 8 (brightest).

## Update a running display

Use `nes/vbuf.h` for small nametable, attribute and writable CHR updates while rendering is active. Queue them in the main loop before publishing the frame.

```c
if (vbuf_try_put(PPU_NT_ADDR(0, 5, 2), tile)) {
    /* Update was accepted into the queue. */
}
nmi_wait();
```

| Function | Use |
| --- | --- |
| `vbuf_try_put(addr, value)` | Update one byte. |
| `vbuf_try_write(addr, src, len)` | Copy consecutive bytes. |
| `vbuf_try_fill(addr, value, len)` | Fill consecutive bytes. |
| `vbuf_try_write_v`, `vbuf_try_fill_v` | Write or fill with an address increment of 32. |
| `vbuf_free()` | Remaining queue space, including any run headers. |

Checked calls return false on an invalid length or insufficient space and leave the queue unchanged. The existing void calls `vbuf_put`, `vbuf_write`, `vbuf_fill` and their vertical forms are also available. Each run needs five header bytes plus the payload.

### Stream larger graphics updates

A `vbuf_stream` queues a large source over several game frames.

```c
vbuf_stream job = {0x2000, screen_data, 960, 0};

/* Within the game loop. */
if (job.remaining) {
    vbuf_stream_step(&job, 64);
}
nmi_wait();
```

The four fields are the next PPU address, next source pointer, bytes remaining and vertical flag. Each step advances the job by the number of bytes copied into the queue and returns that number. The source must stay mapped while stepping. Let the final queued run flush before treating the update as visible.

### Share the display with other libraries

Some display libraries reserve a ready frame for their own transfers. Their assembly hook calls `nmi_defer_uploads` from `NMI_RESERVE`. This skips generic VRAM and palette publication for that frame. The queued bytes stay intact and palette changes coalesce until the next unreserved ready frame. Use one reservation owner and check queue capacity before appending.

[API index](api.md)
