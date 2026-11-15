#ifndef NES_MAPPER_A53_H
#define NES_MAPPER_A53_H
#include <nes/types.h>

/* CHR bank the NMI sets at the top of each frame, for status-bar splits. */
void __fastcall__ a53_chr_split(uint8 bank);

#endif
