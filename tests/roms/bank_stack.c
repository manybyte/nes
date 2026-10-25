#include <nes/bank.h>
#include "test.h"

#define MARK 0xC0

#ifdef HARNESS_NROM
#define START 0
static const uint8 pushes[BANK_STACK_DEPTH] = { 0, 0, 0, 0, 0, 0, 0, 0 };
#elif defined(HARNESS_AXROM)
#define START 0
static const uint8 pushes[BANK_STACK_DEPTH] = { 0, 0, 0, 0, 0, 0, 0, 0 };
#elif defined(HARNESS_MMC3)
#define START 5
static const uint8 pushes[BANK_STACK_DEPTH] = { 1, 3, 7, 9, 11, 13, 1, 3 };
#else
#define START 5
static const uint8 pushes[BANK_STACK_DEPTH] = { 1, 2, 3, 4, 6, 0, 1, 2 };
#endif

#pragma rodata-name (push, "PRG0")
const uint8 mark_0[] = { MARK + 0 };
#pragma rodata-name (pop)

#ifndef HARNESS_NROM
#pragma rodata-name (push, "PRG1")
const uint8 mark_1[] = { MARK + 1 };
#pragma rodata-name (pop)
#pragma rodata-name (push, "PRG2")
const uint8 mark_2[] = { MARK + 2 };
#pragma rodata-name (pop)
#pragma rodata-name (push, "PRG3")
const uint8 mark_3[] = { MARK + 3 };
#pragma rodata-name (pop)
#pragma rodata-name (push, "PRG4")
const uint8 mark_4[] = { MARK + 4 };
#pragma rodata-name (pop)
#pragma rodata-name (push, "PRG5")
const uint8 mark_5[] = { MARK + 5 };
#pragma rodata-name (pop)
#pragma rodata-name (push, "PRG6")
const uint8 mark_6[] = { MARK + 6 };
#pragma rodata-name (pop)
#ifdef HARNESS_MMC3
#pragma rodata-name (push, "PRG7")
const uint8 mark_7[] = { MARK + 7 };
#pragma rodata-name (pop)
#pragma rodata-name (push, "PRG9")
const uint8 mark_9[] = { MARK + 9 };
#pragma rodata-name (pop)
#pragma rodata-name (push, "PRG11")
const uint8 mark_11[] = { MARK + 11 };
#pragma rodata-name (pop)
#pragma rodata-name (push, "PRG13")
const uint8 mark_13[] = { MARK + 13 };
#pragma rodata-name (pop)
static const uint8 *const marks[] = { mark_0, mark_1, mark_2, mark_3, mark_4, mark_5, mark_6, mark_7, mark_0, mark_9, mark_0, mark_11, mark_0, mark_13 };
#else
static const uint8 *const marks[] = { mark_0, mark_1, mark_2, mark_3, mark_4, mark_5, mark_6 };
#endif
#else
static const uint8 *const marks[] = { mark_0 };
#endif

static uint8 mapped(uint8 bank)
{
    return bank_data_get() == bank && marks[bank][0] == MARK + bank;
}

static uint8 check(void)
{
    uint8 depth;
    bank_data(START);
    for (depth = 0; depth < BANK_STACK_DEPTH; ++depth) {
        bank_push(pushes[depth]);
        if (!mapped(pushes[depth])) {
            return 1 + depth;
        }
    }
    while (depth > 0) {
        bank_pop();
        --depth;
        if (!mapped(depth > 0 ? pushes[depth - 1] : START)) {
            return 0x10 + depth;
        }
    }
    return 0;
}

int main(void)
{
    uint8 code = check();
    if (code != 0) {
        test_fail(code);
    } else {
        test_pass();
    }
    return 0;
}
