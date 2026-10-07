#ifndef NES_RAND_H
#define NES_RAND_H
#include <nes/sys.h>

uint8 __fastcall__ rand_u8(void);
uint16 __fastcall__ rand_u16(void);
void __fastcall__ rand_seed(uint16 seed);

#endif
