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

extern uint8 bank_shadow;
#pragma zpsym ("bank_shadow")

/* Maps a constant bank by a store to its own operand byte, so the written value matches the ROM byte under it.
   No table and no misuse check: use it only from code in the fixed bank. */
#define BANK_PRG_FIXED(n) __asm__("lda #%b\n\tsta *-1\n\tsta %v", (n), bank_shadow)

#endif
