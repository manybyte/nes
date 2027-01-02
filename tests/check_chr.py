"""Build and exercise checked native CHR windows on shipped layouts."""
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
CA, CC, LD, NESLIB, WASM = sys.argv[1:6]
OUT = ROOT / 'build/chr-map'
OUT.mkdir(parents=True, exist_ok=True)


def run(*args):
    subprocess.run([str(arg) for arg in args], cwd=ROOT, check=True)


# profile, mapper, physical ROM in 8 KiB units, selectable 8 KiB banks
profiles = [
    ('nrom', 0, 1, 1), ('nrom-128', 0, 1, 1), ('cnrom', 3, 4, 4),
    ('unrom', 2, 0, 1), ('unrom-nc', 2, 0, 1), ('unrom-256k', 2, 0, 1),
    ('axrom', 7, 0, 1), ('a53', 28, 0, 4),
    ('m30', 30, 0, 4), ('m30', 30, 0, 3),
    ('mmc1', 1, 4, 4), ('mmc1', 1, 16, 16), ('mmc1', 1, 0, 1), ('mmc1-512k', 1, 0, 1),
    ('mmc2', 9, 16, 16), ('mmc4', 10, 16, 16),
    ('mmc3', 4, 4, 4), ('mmc3-512k', 4, 0, 1), ('mmc3-512k', 4, 32, 32),
    ('mmc5', 5, 16, 16), ('mmc5-512k', 5, 64, 64), ('mmc5-1m', 5, 128, 128),
]
for profile, mapper, rom_count, banks in profiles:
    stem = OUT / f'{profile}-{rom_count}-{banks}'
    defines = ['-D', f'TEST_MAPPER={mapper}', '-D', f'CHR_ROM={rom_count}',
               '-D', f'BANKS_8K={banks}']
    flags = ['-D', f'NES_CHR_BANKS={rom_count}']
    if profile == 'mmc1-512k':
        defines += ['-D', 'BIG_MMC1=1']
    if mapper == 30:
        flags += ['-D', f'NES_MIRRORING={3 if banks == 3 else 2}']
    asm = stem.with_suffix('.s')
    obj = stem.with_suffix('.o')
    run(CC, '-Oirs', '-t', 'nes', '-I', ROOT / 'include', *defines,
        '-o', asm, ROOT / 'tests/chr-map.c')
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc', '-o', obj, asm)
    expressions = OUT / f'{profile}-{rom_count}-{banks}-expr.o'
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc', *defines,
        '-o', expressions, ROOT / 'tests/chr-expressions.s')
    objects = [obj, expressions]
    if rom_count:
        markers = OUT / f'{profile}-{rom_count}-markers.o'
        run(CA, '-g', '-t', 'nes', *defines, '-o', markers, ROOT / 'tests/chr-markers.s')
        objects.append(markers)
    run(LD, '--remove-dead', *flags, '-C', ROOT / 'cfg' / f'nes-{profile}.cfg',
        '-Ln', stem.with_suffix('.lbl'), '-m', stem.with_suffix('.map'),
        '-o', stem.with_suffix('.linked'), *objects,
        ROOT / 'lib' / f'nes-{profile.split("-")[0]}.lib', NESLIB)
    run(sys.executable, ROOT / 'tools/finalize.py', stem.with_suffix('.linked'),
        stem.with_suffix('.nes'))
    run('node', ROOT / 'tests/test_chr_studio.cjs', WASM,
        stem.with_suffix('.nes'), stem.with_suffix('.lbl'),
        'mmc5' if mapper == 5 else 'result')
