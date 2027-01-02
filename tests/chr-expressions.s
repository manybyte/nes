.include "nes/chr.inc"
.code
.if TEST_MAPPER = 30 || TEST_MAPPER = 28
.export _chr_expr_map, _chr_expr_frame
_chr_expr_map:
    chr_map 4+4, 0+0, 1+1
    rts
_chr_expr_frame:
    chr_frame 256/128
    rts
.elseif TEST_MAPPER = 4
.export _chr_expr_map, _chr_expr_pair
_chr_expr_map:
    chr_map 1, $1000+0, 2+1
    rts
_chr_expr_pair:
    chr_map 1+1, $1000+0, 2/2
    rts
.elseif TEST_MAPPER = 5
.export _chr_expr_map, _chr_expr_pair
_chr_expr_map:
    chr_mode 2+1
    chr_map 1, 0+0, 2+1, CHR_ROLE_SHARED+0
    rts
_chr_expr_pair:
    chr_mode 1+1
    chr_map 1+1, $1000+0, 256/128, CHR_ROLE_SHARED+0
    rts
.elseif TEST_MAPPER = 9 || TEST_MAPPER = 10
.export _chr_expr_latch
_chr_expr_latch:
    chr_latch 1+1, 2+1
    rts
.endif
