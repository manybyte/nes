#ifndef NES_SYS_H
#define NES_SYS_H
#include <nes/types.h>

#define SYS_NTSC  0
#define SYS_PAL   1
#define SYS_DENDY 2
#define SYS_ALL   3

/* the game's region: #define NES_REGION SYS_NTSC, SYS_PAL, SYS_DENDY or SYS_ALL before the first library include, or -D NES_REGION=0..3 on the command line; a build tool's region setting comes in as NES_PROJECT_REGION; NTSC when nothing picks one */
#ifdef NES_PROJECT_REGION
#ifndef NES_REGION
#define NES_REGION NES_PROJECT_REGION
#elif NES_REGION != NES_PROJECT_REGION
#error "NES_REGION disagrees with the project's region setting (NES_PROJECT_REGION)"
#endif
#endif
#ifndef NES_REGION
#define NES_REGION (SYS_NTSC)
#endif

#if NES_REGION == SYS_ALL
extern const uint8 sys__region_all;
#define SYS__REGION_FILE sys__region_all
#elif NES_REGION == SYS_DENDY
extern const uint8 sys__region_dendy;
#define SYS__REGION_FILE sys__region_dendy
#elif NES_REGION == SYS_PAL
extern const uint8 sys__region_pal;
#define SYS__REGION_FILE sys__region_pal
#elif NES_REGION == SYS_NTSC
extern const uint8 sys__region_ntsc;
#define SYS__REGION_FILE sys__region_ntsc
#else
#error "NES_REGION must be SYS_NTSC, SYS_PAL, SYS_DENDY or SYS_ALL"
#endif
#ifndef NES_LIBRARY
#pragma rodata-name (push, "REGION")
static const void *const sys__region_pull[] = { &SYS__REGION_FILE, sys__region_pull };
#pragma rodata-name (pop)
#endif

uint8 __fastcall__ sys_region(void);

#endif
