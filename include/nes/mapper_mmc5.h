#ifndef NES_MAPPER_MMC5_H
#define NES_MAPPER_MMC5_H
#include <nes/sys.h>

/* Raw register access. PRG, CHR and nametable writes outside the bank API
   invalidate its shadows. Use raster.h for the frame IRQ scheduler. */
#define MMC5_PULSE1_CTRL     (*(volatile uint8 *)0x5000)
#define MMC5_PULSE1_LO       (*(volatile uint8 *)0x5002)
#define MMC5_PULSE1_HI       (*(volatile uint8 *)0x5003)
#define MMC5_PULSE2_CTRL     (*(volatile uint8 *)0x5004)
#define MMC5_PULSE2_LO       (*(volatile uint8 *)0x5006)
#define MMC5_PULSE2_HI       (*(volatile uint8 *)0x5007)
#define MMC5_PCM_CONTROL     (*(volatile uint8 *)0x5010)
#define MMC5_PCM_DATA        (*(volatile uint8 *)0x5011)
#define MMC5_AUDIO_STATUS    (*(volatile uint8 *)0x5015)
#define MMC5_PRG_MODE        (*(volatile uint8 *)0x5100)
#define MMC5_CHR_MODE        (*(volatile uint8 *)0x5101)
#define MMC5_RAM_PROTECT1    (*(volatile uint8 *)0x5102)
#define MMC5_RAM_PROTECT2    (*(volatile uint8 *)0x5103)
#define MMC5_EXRAM_MODE      (*(volatile uint8 *)0x5104)
#define MMC5_NAMETABLES      (*(volatile uint8 *)0x5105)
#define MMC5_FILL_TILE       (*(volatile uint8 *)0x5106)
#define MMC5_FILL_COLOR      (*(volatile uint8 *)0x5107)
#define MMC5_WRAM_BANK       (*(volatile uint8 *)0x5113)
#define MMC5_PRG_8000        (*(volatile uint8 *)0x5114)
#define MMC5_PRG_A000        (*(volatile uint8 *)0x5115)
#define MMC5_PRG_C000        (*(volatile uint8 *)0x5116)
#define MMC5_PRG_E000        (*(volatile uint8 *)0x5117)
#define MMC5_CHR_SPRITE      ((volatile uint8 *)0x5120)
#define MMC5_CHR_BACKGROUND  ((volatile uint8 *)0x5128)
#define MMC5_CHR_UPPER       (*(volatile uint8 *)0x5130)
#define MMC5_SPLIT_CONTROL   (*(volatile uint8 *)0x5200)
#define MMC5_SPLIT_SCROLL    (*(volatile uint8 *)0x5201)
#define MMC5_SPLIT_BANK      (*(volatile uint8 *)0x5202)
#define MMC5_IRQ_SCANLINE    (*(volatile uint8 *)0x5203)
#define MMC5_IRQ_STATUS      (*(volatile uint8 *)0x5204)
#define MMC5_MULTIPLICAND    (*(volatile uint8 *)0x5205)
#define MMC5_MULTIPLIER      (*(volatile uint8 *)0x5206)
#define MMC5_EXRAM           ((volatile uint8 *)0x5c00)

/* Acknowledge the scanline IRQ. Reading PCM_CONTROL acknowledges the PCM IRQ. */
void __fastcall__ mmc5_irq_ack(void);
bool __fastcall__ mmc5_irq_at(uint8 scanline);
bool __fastcall__ mmc5_irq_next(uint8 lines);
bool __fastcall__ mmc5_irq_off(void);
bool __fastcall__ mmc5_wram_enable(uint8 bank);
bool __fastcall__ mmc5_wram_disable(void);

#endif
