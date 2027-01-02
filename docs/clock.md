# Game clocks

Include `nes/clock.h` to drive animation, cooldowns or timers with a caller-owned `game_clock` (or `nes/clock.inc` in assembly).

```c
static game_clock timer;
uint8 ticks;

/* Once, during setup. */
clock_start(&timer, 12);

/* Once per update. */
ticks = clock_poll(&timer);
```

The period is in NMI frames. `clock_poll` returns all elapsed whole ticks, including time spent in lag frames. Apply the returned count to every consumer sharing that timer and retain the partial tick inside the clock. Sample each running clock at least once every 255 NMIs.

`clock_pause` returns any final ticks due. `clock_resume` retains partial progress and skips the paused interval. `clock_reset` restarts the period. Clocks stop advancing when NMI is disabled.

Select `NES_REGION` consistently across the game. `clock_fps()` gives the nominal regional rate, and `sys_region()` identifies the system in a multi-region build.

## In assembly

Allocate each timer with `.res .sizeof(game_clock)`. To call `_clock_start`, push the timer pointer with `pushax` and load the period in A. Other clock calls accept the pointer in A/X and return ticks in A where applicable.

[API index](api.md)
