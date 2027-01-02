# Controller input

Include `nes/pad.h` in C or `nes/pad.inc` in assembly. Controller ports are numbered 0 and 1. Poll each port once per update, then use the stored button state throughout your game logic.

```c
#include <nes/pad.h>

pad_poll(0);

if (pad_held(0) & PAD_RIGHT) {
    /* Move right while held. */
}
if (pad_pressed(0) & PAD_A) {
    /* Jump once when A is pressed. */
}
```

| Function | Use |
| --- | --- |
| `pad_poll(port)` | Sample the controller and update its button history. Returns the current button mask. |
| `pad_held(port)` | Buttons currently held. |
| `pad_pressed(port)` | Buttons newly pressed since the previous poll. |
| `pad_released(port)` | Buttons released since the previous poll. |
| `pad_poll_bounded(port, max_reads)` | Require two consecutive matching samples within the specified number of reads. |

Test against the `PAD_A`, `PAD_B`, `PAD_START`, `PAD_SELECT` and directional button masks. If `pad_poll_bounded` returns false, skip processing that input sample; the preceding state and edge flags remain intact.

## Other controllers

- `pad_four_score(players)` reads four controller bytes into a caller-owned array in player order. It returns false and preserves the array when the adapter signatures do not match.
- `pad_zapper(port)` returns active-high `PAD_ZAPPER_LIGHT` and `PAD_ZAPPER_TRIGGER` flags. Sample light at the appropriate point in the displayed frame.

These calls have their own snapshots and leave normal controller history intact.

[API index](api.md)
