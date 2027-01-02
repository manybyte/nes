# Audio

Include `nes/apu.h` in C or `nes/apu.inc` in assembly to control the NES audio channels directly. Initialize the APU once, and then call the relevant channel functions when gameplay requests a sound.

```c
#include <nes/apu.h>

apu_init();

/* Start a pulse note. */
apu_pulse_hold(APU_CH_PULSE1, apu_note_period(24),
               APU_PULSE_CTRL_DUTY_50 | 8);

/* Stop it after the desired duration. */
apu_stop(APU_CH_PULSE1);
```

`apu_note_period(note)` converts a chromatic note index (0 = A0, 95 = G-sharp 8) to a pulse period for the game's region. Triangle uses the same period at an octave lower.

## Channel controls

| Function | Use |
| --- | --- |
| `apu_pulse_hold(channel, period, duty_vol)` | Sustain a pulse with the selected duty and volume. |
| `apu_pulse_fade(channel, period, duty_decay, len)` | Play a pulse using its envelope and length. |
| `apu_pulse_pitch(channel, period)` | Change pitch during playback. |
| `apu_pulse_volume(channel, duty_vol)` | Change duty and volume. |
| `apu_pulse_sweep(channel, sweep)` | Configure the channel's hardware pitch sweep. |
| `apu_tri_hold(period)`, `apu_tri_timed(period, len)` | Start a sustained or timed triangle tone. |
| `apu_noise_hold(period, vol)`, `apu_noise_fade(period, decay, len)` | Start sustained or enveloped noise. |
| `apu_stop(channel)` | Silence an individual channel. |
| `apu_mute()` | Silence all channels. |

The header provides the APU register and control-field constants for direct hardware use. Coordinate channel ownership if your game uses a music player alongside these calls.

## DMC samples

Use `apu_dmc_play(sample, length, ctrl)` to start a sample and `apu_dmc_level(value)` to change the DAC output. Stop it via `apu_stop(APU_CH_DMC)`.

Place each sample in the fixed `DPCM` segment at a 64-byte aligned address, with a length of 16n+1 bytes. AxROM's supplied linker layout lacks that fixed segment. Use the `APU_DMC_RATE_*` constants for the playback rate and the DMC control flags for looping or IRQs.

Keep DMC idle when a raster program requires precise PPU timing.

[API index](api.md)
