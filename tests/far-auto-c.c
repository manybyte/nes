#include <nes/bank.h>

volatile uint8 result;
static uint8 observed;

#ifdef FLAT
#define OUTER_BANK 0
#define INNER_BANK 0
#pragma code-name(push, "PRG0")
#else
#define OUTER_BANK 2
#define INNER_BANK 4
#pragma code-name(push, "PRG4")
#endif
#ifdef AXROM
/* The complete PRG window switches on AxROM. These leaf routines
   use the replicated bank getter and avoid unmapped C stack helpers. */
#pragma wrapped-call(push, bank_far, bank)
static uint16 inner(void);
#pragma wrapped-call(pop)
static uint16 inner(void)
{
    return bank_prg_get() == INNER_BANK ? 0x3579 : 0;
}
#else
#pragma wrapped-call(push, bank_far, bank)
static uint16 __fastcall__ inner(uint8 prior, uint16 value);
#pragma wrapped-call(pop)
static uint16 __fastcall__ inner(uint8 prior, uint16 value)
{
    if (prior != OUTER_BANK || bank_prg_get() != INNER_BANK)
        return 0;
    return value + 0x1234;
}
#endif
#pragma code-name(pop)

#ifdef FLAT
#pragma code-name(push, "PRG0")
#else
#pragma code-name(push, "PRG2")
#endif
#ifdef AXROM
#pragma wrapped-call(push, bank_far, bank)
static uint16 outer(void);
#pragma wrapped-call(pop)
static uint16 outer(void)
{
    if (bank_prg_get() != OUTER_BANK || inner() != 0x3579 ||
        bank_prg_get() != OUTER_BANK)
        return 0;
    return 0x3579;
}
#else
#pragma wrapped-call(push, bank_far, bank)
static uint16 __fastcall__ outer(uint16 value);
#pragma wrapped-call(pop)
static uint16 __fastcall__ outer(uint16 value)
{
    uint16 received;
    if (bank_prg_get() != OUTER_BANK)
        return 0;
    received = inner(bank_prg_get(), value);
    if (bank_prg_get() != OUTER_BANK)
        return 0;
    return received;
}
#endif

static void plain(void)
{
    observed = bank_prg_get();
}
#pragma code-name(pop)

void main(void)
{
#ifdef AXROM
    if (outer() != 0x3579 || bank_prg_get() != 0)
#else
    if (outer(0x2345) != 0x3579 || bank_prg_get() != 0)
#endif
        result = 1;
    else {
        observed = 0xff;
        bank_call(OUTER_BANK, plain);
        result = observed == OUTER_BANK && bank_prg_get() == 0 ? 0x50 : 2;
    }
    while (1) {}
}
