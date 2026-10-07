#ifndef NES_IRQ_H
#define NES_IRQ_H
#include <nes/sys.h>

void __fastcall__ irq_on(void);
void __fastcall__ irq_off(void);
void __fastcall__ irq_set_hook(void (*hook)(void));

#endif
