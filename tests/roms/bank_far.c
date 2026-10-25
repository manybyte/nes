#include <nes/bank.h>
#include "test.h"

#define BANK_A 0
#ifdef HARNESS_NROM
#define BANK_B 0
#elif defined(HARNESS_MMC3)
#define BANK_B 2
#else
#define BANK_B 1
#endif
#ifdef HARNESS_MMC3
#define HOME   4
#elif defined(HARNESS_AXROM)
#define HOME   0
#else
#define HOME   2
#endif
#define MARK_A 0xA0
#define MARK_B 0xB0
#define START  0x12FC

#pragma wrapped-call (push, bank_far, bank)
#ifdef HARNESS_AXROM
void level_1(void);
void level_2(void);
void level_3(void);
void level_4(void);
#else
uint16 level_1(uint16 value);
uint16 level_2(uint16 value);
uint16 level_3(uint16 value);
uint16 level_4(uint16 value);
#endif
void mark_call(void);
#pragma wrapped-call (pop)

static uint8 wrong;
static uint8 called;

#pragma code-name (push, "PRG0")
#pragma rodata-name (push, "PRG0")
const uint8 mark_a[] = { MARK_A };

#ifdef HARNESS_AXROM
/* A banked C function cannot call the cc65 runtime on AxROM: the helpers live
   in PRG0 and only the stub is mapped in every bank, and cc65 stacks any
   parameter at function entry. These take no parameter and chain the value
   through a global instead, read the public shadow instead of calling
   bank_prg_get, and so compile to no runtime call; the wrapped calls that
   carry them between banks are unchanged. */
static uint16 carry;

void level_1(void)
{
    carry += 1;
    level_2();
    if (bank_shadow != BANK_A || mark_a[0] != MARK_A) {
        wrong = 1;
    }
    carry += 1;
}

void level_3(void)
{
    carry += 1;
    level_4();
    if (bank_shadow != BANK_A || mark_a[0] != MARK_A) {
        wrong = 3;
    }
    carry += 1;
}
#else
uint16 level_1(uint16 value)
{
    uint16 result = level_2(value + 1);
    if (bank_prg_get() != BANK_A || mark_a[0] != MARK_A) {
        wrong = 1;
    }
    return result + 1;
}

uint16 level_3(uint16 value)
{
    uint16 result = level_4(value + 1);
    if (bank_prg_get() != BANK_A || mark_a[0] != MARK_A) {
        wrong = 3;
    }
    return result + 1;
}
#endif
#pragma rodata-name (pop)
#pragma code-name (pop)

#ifdef HARNESS_NROM
#pragma code-name (push, "PRG0")
#pragma rodata-name (push, "PRG0")
#elif defined(HARNESS_MMC3)
#pragma code-name (push, "PRG2")
#pragma rodata-name (push, "PRG2")
#else
#pragma code-name (push, "PRG1")
#pragma rodata-name (push, "PRG1")
#endif
const uint8 mark_b[] = { MARK_B };

#ifdef HARNESS_AXROM
void level_2(void)
{
    carry += 1;
    level_3();
    if (bank_shadow != BANK_B || mark_b[0] != MARK_B) {
        wrong = 2;
    }
    carry += 1;
}

void level_4(void)
{
    carry += 1;
    if (bank_shadow != BANK_B || mark_b[0] != MARK_B) {
        wrong = 4;
    }
}
#else
uint16 level_2(uint16 value)
{
    uint16 result = level_3(value + 1);
    if (bank_prg_get() != BANK_B || mark_b[0] != MARK_B) {
        wrong = 2;
    }
    return result + 1;
}

uint16 level_4(uint16 value)
{
    if (bank_prg_get() != BANK_B || mark_b[0] != MARK_B) {
        wrong = 4;
    }
    return value + 1;
}
#endif

void mark_call(void)
{
    called = mark_b[0];
}
#pragma rodata-name (pop)
#pragma code-name (pop)

static uint8 check(void)
{
    uint8 home;
    uint8 peek;
    bank_prg(HOME);
    home = bank_prg_get();
    peek = *(uint8 *)0x8000;
#ifdef HARNESS_AXROM
    carry = START;
    level_1();
    if (carry != START + 7) {
        return 1;
    }
#else
    if (level_1(START) != START + 7) {
        return 1;
    }
#endif
    if (wrong != 0) {
        return 1 + wrong;
    }
    if (bank_prg_get() != home || *(uint8 *)0x8000 != peek) {
        return 6;
    }
    bank_call(BANK_B, mark_call);
    if (called != MARK_B) {
        return 7;
    }
    if (bank_prg_get() != home || *(uint8 *)0x8000 != peek) {
        return 8;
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
