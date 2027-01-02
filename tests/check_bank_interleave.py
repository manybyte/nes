"""Inject IRQs and real ready/lag NMIs into bank-switch instructions."""
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
CA, LD, NESLIB, WASM = sys.argv[1:5]
OUT = ROOT / 'build/bank-interleave'
OUT.mkdir(parents=True, exist_ok=True)

# The instrumented object replaces the library's object for these ROMs.
# The injected call preserves all registers and status; production code
# contains no test hook or branch.
INJECT = '''.import ProbeInterrupt
.macro probe point
    php
    pha
    txa
    pha
    tya
    pha
    lda #point
    jsr ProbeInterrupt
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


def instrument(mapper, name, edits):
    source = ROOT / 'src' / mapper / name
    text = source.read_text()
    for anchor, replacement in edits:
        assert text.count(anchor) == 1, (source, anchor)
        text = text.replace(anchor, replacement)
    asm = OUT / f'{mapper}-{name}'
    asm.write_text(INJECT + text)
    obj = asm.with_suffix('.o')
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc',
        '-I', source.parent, '-o', obj, asm)
    return obj


for profile in ('mmc1-512k', 'm30'):
    mapper = profile.split('-')[0]
    if mapper == 'mmc1':
        objects = [instrument(mapper, 'bank_restore.s', [
            ('    inc mmc1__half_pending\n    pla\n    sta bank__reg\n',
             '    inc mmc1__half_pending\n    probe 1\n    pla\n    sta bank__reg\n    probe 2\n'),
            ('    jsr mmc1__put_chr0\n    jsr mmc1__put_chr1\n    jsr mmc1__put_prg\n',
             '    jsr mmc1__put_chr0\n    probe 3\n    jsr mmc1__put_chr1\n    probe 4\n    jsr mmc1__put_prg\n'),
        ]), instrument(mapper, 'bank.s', [
            ('.macro serial preg\n    sta preg\n', '.macro serial preg\n    sta preg\n    probe 5\n'),
        ])]
        defines = ['-D', 'MMC1=1']
        flags = []
    else:
        objects = [instrument(mapper, 'bank_prg.s', [
            ('    jmp m30__apply\n', '    probe 1\n    jmp m30__apply\n'),
        ]), instrument(mapper, 'bank_restore.s', [
            ('    tax\n    sta bank__reg\n    sta bank__conflict,x\n.endmacro',
             '    tax\n    probe 2\n    sta bank__reg\n    probe 3\n    sta bank__conflict,x\n    probe 4\n.endmacro'),
        ])]
        defines = []
        flags = ['-D', 'NES_MIRRORING=2']
    stem = OUT / profile
    main = stem.with_suffix('.o')
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc', *defines,
        '-o', main, ROOT / 'tests/bank-interleave.s')
    run(LD, '--remove-dead', *flags, '-C', ROOT / 'cfg' / f'nes-{profile}.cfg',
        '-Ln', stem.with_suffix('.lbl'), '-o', stem.with_suffix('.linked'),
        main, *objects, ROOT / 'lib' / f'nes-{mapper}.lib', NESLIB)
    run(sys.executable, ROOT / 'tools/finalize.py',
        stem.with_suffix('.linked'), stem.with_suffix('.nes'))
    run('node', ROOT / 'tests/test_far_auto_studio.cjs', WASM,
        stem.with_suffix('.nes'), stem.with_suffix('.lbl'), 'interleave')
