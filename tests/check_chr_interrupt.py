"""Force PRG-only IRQ and ready/lag NMI inside a CHR owner's transaction."""
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
CA, LD, NESLIB, WASM = sys.argv[1:5]
OUT = ROOT / 'build/chr-interrupt'
OUT.mkdir(parents=True, exist_ok=True)
INJECT = '''.import ProbeChrInterrupt
.macro probe point
    php
    pha
    txa
    pha
    tya
    pha
    lda #point
    jsr ProbeChrInterrupt
    pla
    tay
    pla
    tax
    pla
    plp
.endmacro
'''


def run(*args):
    subprocess.run([str(arg) for arg in args], cwd=ROOT, check=True)


def instrument(mapper, name, text, anchor=None, replacement=None):
    if anchor is not None:
        assert text.count(anchor) == 1
        text = text.replace(anchor, replacement)
    asm = OUT / name
    asm.write_text(INJECT + text)
    obj = asm.with_suffix('.o')
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc',
        '-I', ROOT / 'src' / mapper, '-o', obj, asm)
    return obj


for mapper, ident, count in [('mmc3', 4, 4), ('mmc5', 5, 128)]:
    source = ROOT / 'src' / mapper
    if ident == 4:
        objects = [instrument(mapper, 'mmc3-bank.s', (source / 'bank.s').read_text(),
                              '    sta REG_SELECT\n    pla\n    sta REG_DATA',
                              '    sta REG_SELECT\n    probe 1\n    pla\n    sta REG_DATA'),
                   instrument(mapper, 'mmc3-group.s', (source / 'chr_map_4k.s').read_text(),
                              'next:\n    jsr mmc3__set_chr\n',
                              'next:\n    jsr mmc3__set_chr\n    probe 2\n')]
    else:
        text = (source / 'chr_window.inc').read_text() + '''
chr_mmc5_window _chr_map_1k, chr__map_1k, 1, 3, CHR_ROLE_SHARED
'''
        objects = [instrument(mapper, 'mmc5-window.s', text,
                              '    stx MMC5_CHR_UPPER\n',
                              '    stx MMC5_CHR_UPPER\n    probe 1\n')]
    stem = OUT / mapper
    main = stem.with_suffix('.o')
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc', '-D', f'TEST_MAPPER={ident}',
        '-o', main, ROOT / 'tests/chr-interleave.s')
    markers = OUT / f'{mapper}-markers.o'
    run(CA, '-g', '-t', 'nes', '-D', f'TEST_MAPPER={ident}', '-D', f'CHR_ROM={count}',
        '-o', markers, ROOT / 'tests/chr-markers.s')
    run(LD, '--remove-dead', '-D', f'NES_CHR_BANKS={count}', '-C',
        ROOT / 'cfg' / f'nes-{mapper}.cfg', '-Ln', stem.with_suffix('.lbl'),
        '-o', stem.with_suffix('.linked'), main, markers, *objects,
        ROOT / 'lib' / f'nes-{mapper}.lib', NESLIB)
    run(sys.executable, ROOT / 'tools/finalize.py', stem.with_suffix('.linked'),
        stem.with_suffix('.nes'))
    run('node', ROOT / 'tests/test_chr_studio.cjs', WASM,
        stem.with_suffix('.nes'), stem.with_suffix('.lbl'), 'result')

# Frame-owner mappings are published even during a lag NMI. Inject
# real NMI before/after IRQ_SAVE and in IRQ_RESTORE before its
# shadow write. Also force a second NMI inside the repair itself.
for mapper, ident in [('m30', 30), ('a53', 28)]:
    source = ROOT / 'src' / mapper
    restore = (source / 'bank_restore.s').read_text()
    saved = 'save_bank' if ident == 30 else 'save'
    for frame in (0, 1):
        stem = OUT / f'{mapper}-frame-{frame}'
        text = restore.replace(f'    {saved}\n\n.segment "IRQ_RESTORE"',
                               f'    {saved}\n    probe 2\n\n.segment "IRQ_RESTORE"')
        anchor = '    sta m30__chr\n    txa' if ident == 30 else '    sta a53__chr\n    lda a53__mirror'
        assert text.count(anchor) == 1
        text = text.replace(anchor, '    probe 3\n' + anchor)
        objects = [instrument(mapper, f'{stem.name}-restore.s', text)]
        if frame:
            split = (source / f'{mapper}_chr_split.s').read_text()
            split = split.replace('.segment "IRQ_FRAME_SAVE"\n',
                                  '.segment "IRQ_FRAME_SAVE"\n    probe 1\n')
            objects.append(instrument(mapper, f'{stem.name}-split.s', split,
                                      'repair:\n', 'repair:\n    probe 4\n'))
        main = stem.with_suffix('.o')
        run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc',
            '-D', f'FRAME_OWNER={frame}', '-o', main, ROOT / 'tests/chr-frame-interleave.s')
        run(LD, '--remove-dead', '-C', ROOT / 'cfg' / f'nes-{mapper}.cfg',
            '-Ln', stem.with_suffix('.lbl'), '-o', stem.with_suffix('.linked'),
            main, *objects, ROOT / 'lib' / f'nes-{mapper}.lib', NESLIB)
        run(sys.executable, ROOT / 'tools/finalize.py', stem.with_suffix('.linked'),
            stem.with_suffix('.nes'))
        run('node', ROOT / 'tests/test_chr_studio.cjs', WASM,
            stem.with_suffix('.nes'), stem.with_suffix('.lbl'), 'result')
