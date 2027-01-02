#ifndef NES_NMI_H
#define NES_NMI_H
#include <nes/sys.h>

void __fastcall__ nmi_wait(void);
void __fastcall__ nmi_delay(uint8 frames);
/* VBlank count, including lag frames. Wraps at 256; read directly from ZP. */
extern const volatile uint8 nmi_frame_count;
#pragma zpsym ("nmi_frame_count")
uint8 __fastcall__ nmi_frames(void);
void __fastcall__ nmi_set_hook(void (*hook)(void));

#endif
