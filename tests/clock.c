#include <nes/clock.h>
#include <nes/nmi.h>

volatile uint8 result;
extern volatile uint8 test_frames;
#pragma zpsym ("test_frames")
uint8 __fastcall__ test_fps(void);
#define CHECK(n, cond) do { if (!(cond)) return n; } while (0)

static uint8 run(void)
{
    game_clock beat, second, every, longest;
    uint8 start, frame;
#if NES_REGION == SYS_ALL
    uint8 region = sys_region();
#else
    uint8 region = NES_REGION;
#endif

    CHECK(1, clock_fps() == test_fps());
    CHECK(2, clock_fps() == (region == SYS_NTSC ? 60 : 50));
    nmi_wait();
    test_frames = start = 250;
    CHECK(15, nmi_frame_count == start && nmi_frames() == start);
    clock_start(&longest, 255);
    clock_start(&every, 0);     /* zero selects one frame */
    clock_start(&beat, 20);
    clock_start(&second, clock_fps());
    test_frames += 19;
    CHECK(3, !clock_poll(&beat));
    test_frames += 42;
    CHECK(4, clock_poll(&beat) == 3 && !clock_poll(&beat));
    CHECK(5, clock_poll(&second) == 1);
    test_frames += 24;
    CHECK(6, clock_pause(&beat) == 1);
    test_frames += 7;
    CHECK(7, !clock_poll(&beat) && !clock_pause(&beat));
    clock_resume(&beat);
    test_frames += 14;
    clock_resume(&beat);
    CHECK(8, !clock_poll(&beat));
    nmi_wait();
    CHECK(9, clock_poll(&beat) == 1);
    test_frames += 5;
    CHECK(10, !clock_pause(&beat));
    clock_reset(&beat);
    test_frames += 19;
    CHECK(11, !clock_poll(&beat));
    frame = nmi_frame_count;
    while (nmi_frame_count == frame) {}   /* one lag NMI without nmi_wait */
    CHECK(12, clock_poll(&beat) == 1);

    test_frames = start - 1;
    CHECK(13, clock_poll(&every) == 255 && clock_poll(&longest) == 1);
    clock_start(&beat, 20);
    test_frames += 20;
    CHECK(14, clock_poll(&beat) == 1 && clock_poll(&every) == 20);
    return 0x50;
}

int main(void)
{
    result = run();
    for (;;) {}
}
