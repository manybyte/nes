#define NES_LIBRARY 1
#include <nes/oam.h>

extern const uint8 parts[];
#if MODE==3
static const oam_clip_bounds bounds={0,255,0,238};
#endif

void draw(void)
{
#if MODE==2
    oam_meta_spr_clipped(ORIGIN_X,ORIGIN_Y,parts);
#elif MODE==3
    oam_meta_spr_clipped_bounds(ORIGIN_X,ORIGIN_Y,parts,&bounds);
#else
    oam_meta_spr((uint8)ORIGIN_X,(uint8)(ORIGIN_Y-1),parts);
#endif
}
