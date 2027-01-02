# Frame loop and interrupts

Startup prepares the mapper and RAM, enables NMI and enters main. During setup, turn rendering off to load graphics and the initial nametables. Set the PPU scroll, control and mask, prepare sprites and enable rendering.

Include `nes/nmi.h` or `nes/nmi.inc`. Each iteration prepares the next picture, then calls `nmi_wait()` to publish it.

```c
for (;;) {
    /* Read input, update game state and prepare the next picture. */
    oam_clear();
    /* Append sprites and queue any visible graphics changes. */
    oam_hide_rest();
    nmi_wait();
}
```

On a ready frame, NMI copies shadow OAM, services queued VRAM and palette updates, runs library and game hooks, then applies the PPU shadows. If game preparation runs late, the display keeps its previous frame. Mapper and audio NMI stages and the frame counter continue running.

## Frame synchronization

- `nmi_wait()` publishes a ready frame and waits for NMI to consume it.
- `nmi_delay(frames)` publishes and waits for the specified number of frames.
- `nmi_frame_count` and `nmi_frames()` read the same wrapping eight-bit counter, including lag frames.

For repeated timed actions, use [game clocks](clock.md).

## Interrupt callbacks

Include `nes/irq.h` or `nes/irq.inc`. Register C callbacks with `nmi_set_hook` and `irq_set_hook`, or the assembly segments `NMI_LIB`, `NMI_GAME`, `NMI_MAP`, `NMI_AUDIO`, `IRQ_LIB` and `IRQ_GAME`. Assembly hooks must fall through to the next stage and preserve any cc65 scratch storage they use. Keep hooks short and interrupt-safe. Use `irq_on()` and `irq_off()` to enable and disable maskable interrupts. Use [raster scheduling](raster.md) for scanline IRQs.

For one-shot custom hardware operations during a ready frame, see [NMI jobs](nmi-jobs.md).

[API index](api.md)
