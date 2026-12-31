#ifndef NES_BANK_H
#define NES_BANK_H
#include <nes/sys.h>

#define BANK_MIRROR_V    0
#define BANK_MIRROR_H    1
#define BANK_MIRROR_LOW  2
#define BANK_MIRROR_HIGH 3
#define BANK_MIRROR_FOUR 4
#define BANK_STACK_DEPTH 8

void __fastcall__ bank_prg(uint8 bank);
uint8 __fastcall__ bank_prg_get(void);
void __fastcall__ bank_data(uint8 bank);
uint8 __fastcall__ bank_data_get(void);
/* Mainline only. Push/pop operate on the data window (PRG alias
   except on MMC3 and MMC5). Full, empty or out-of-range operations are ignored.
   Guard a push and its matching pop together with bank_can_push(bank).
   Caller must still be outside the affected PRG window. */
bool __fastcall__ bank_can_push(uint8 bank);
void __fastcall__ bank_push(uint8 bank);
void __fastcall__ bank_pop(void);
void __fastcall__ bank_chr(uint8 bank);
uint8 __fastcall__ bank_chr_get(void);
void __fastcall__ bank_mirror(uint8 mode);
uint8 __fastcall__ bank_mirror_get(void);
void __fastcall__ bank_call(uint8 bank, void (*fn)(void));

/* A function placed in a PRG<n> segment is declared once between
   #pragma wrapped-call (push, bank_far, bank) and #pragma wrapped-call (pop);
   every call to it by name then maps its bank and maps the caller's bank back. */
void bank_far(void);

/* Legacy raw latch on UNROM, MMC1, AxROM and mapper 30 only.
   Use bank_prg_get() for portable code. */
extern uint8 bank_shadow;
#pragma zpsym ("bank_shadow")

/* Same calling restrictions as bank_prg, including AxROM's RAM/stub rule. */
#define BANK_PRG_FIXED(n) bank_prg((n))

#endif
