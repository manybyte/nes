#include <stddef.h>
#include <nes/nmi.h>
#include "test.h"

#define READY_FRAMES 10
#define LAG_FRAMES 3
#define DELAY_FRAMES 5

static uint8 hook_calls;

static void count_hook(void)
{
    ++hook_calls;
}

static uint8 frames_since(uint8 start)
{
    return nmi_frames() - start;
}

int main(void)
{
    uint8 start;
    uint8 calls;
    uint8 i;

    nmi_set_hook(count_hook);
    start = nmi_frames();
    for (i = 0; i < READY_FRAMES; ++i) {
        nmi_wait();
    }
    if (frames_since(start) != READY_FRAMES) {
        test_fail(1);
    }
    if (hook_calls != READY_FRAMES) {
        test_fail(2);
    }

    calls = hook_calls;
    start = nmi_frames();
    while (frames_since(start) < LAG_FRAMES) {
    }
    if (hook_calls != calls) {
        test_fail(3);
    }

    nmi_set_hook(NULL);
    nmi_wait();
    nmi_wait();
    if (hook_calls != calls) {
        test_fail(4);
    }

    start = nmi_frames();
    nmi_delay(DELAY_FRAMES);
    if (frames_since(start) != DELAY_FRAMES) {
        test_fail(5);
    }

    test_pass();
    return 0;
}
