.import NES_MIRRORING
.assert NES_MIRRORING <= 1, lderror, "MMC1 initial mirroring must be horizontal (0) or vertical (1)"
MMC1_DEFAULT = $1F - NES_MIRRORING
