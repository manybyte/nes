#ifndef NES_CLOCK_H
#define NES_CLOCK_H
#include <nes/sys.h>

/* Nominal frames per second. Only a multi-region game needs detection. */
#if NES_REGION == SYS_ALL
#define clock_fps() ((uint8)(sys_region() == SYS_NTSC ? 60 : 50))
#elif NES_REGION == SYS_NTSC
#define clock_fps() ((uint8)60)
#else
#define clock_fps() ((uint8)50)
#endif

/* Caller-owned mainline clock. Initialize with clock_start before use.
   A zero remaining count marks a pause, with the saved count in last. */
typedef struct {
    uint8 period;
    uint8 remaining;
    uint8 last;
} game_clock;

/* Start or restart. Period is 1..255 NMIs, with zero treated as one.
   Reset keeps the period, discards partial progress and starts running. */
void __fastcall__ clock_start(game_clock *timer, uint8 period);
void __fastcall__ clock_reset(game_clock *timer);

/* Poll or pause at least once every 255 NMIs while running, including
   lag frames. Both return whole ticks since the previous sample, zero
   while paused. Resume retains the partial tick and skips paused NMIs. */
uint8 __fastcall__ clock_poll(game_clock *timer);
uint8 __fastcall__ clock_pause(game_clock *timer);
void __fastcall__ clock_resume(game_clock *timer);

#endif
