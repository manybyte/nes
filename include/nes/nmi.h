#ifndef NES_NMI_H
#define NES_NMI_H
#include <nes/sys.h>

void __fastcall__ nmi_wait(void);
void __fastcall__ nmi_delay(uint8 frames);
uint8 __fastcall__ nmi_frames(void);
void __fastcall__ nmi_set_hook(void (*hook)(void));

#endif
