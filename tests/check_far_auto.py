"""Build real mapper ROMs and exercise automatic and explicit far calls."""

import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
CA, CC, LD, NESLIB, WASM = sys.argv[1:6]
OUT = ROOT / 'build/far-auto'
OUT.mkdir(parents=True, exist_ok=True)


def run(*args, check=True):
    result = subprocess.run([str(arg) for arg in args], cwd=ROOT,
                            capture_output=True, text=True)
    if check and result.returncode:
        print(result.stdout, result.stderr, file=sys.stderr)
        result.check_returncode()
    return result


def assemble(source, output, *flags):
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc', *flags,
        '-o', output, source)


def link(profile, name, objects, config=None, verify=True):
    mapper = profile.split('-')[0]
    stem = OUT / name
    cfg = config or ROOT / 'cfg' / f'nes-{profile}.cfg'
    flags = ['-D', 'NES_CHR_BANKS=1'] if mapper == 'mmc5' else []
    result = run(LD, '--remove-dead', *flags, '-C', cfg,
                 '-Ln', stem.with_suffix('.lbl'), '-m', stem.with_suffix('.map'),
                 '-o', stem.with_suffix('.linked'), *objects,
                 ROOT / 'lib' / f'nes-{mapper}.lib', NESLIB, check=verify)
    if verify:
        run(sys.executable, ROOT / 'tools/finalize.py',
            stem.with_suffix('.linked'), stem.with_suffix('.nes'))
    return stem, result


def segments(stem):
    text = stem.with_suffix('.map').read_text()
    text = text.split('Segment list:')[1].split('Removed pieces:')[0]
    return {name: int(size, 16) for name, size in
            re.findall(r'^(\w+) +\w+ +\w+ +([A-F0-9]{6})', text, re.M)}


def usage(layout):
    excluded = ('HEADER', 'HEADER_REGION', 'ZEROPAGE', 'VBUF', 'OAM',
                'BSS', 'CHARS', 'REGION', 'WRAM0')
    rom = sum(size for segment, size in layout.items() if segment not in excluded)
    return {'rom': rom, 'zp': layout.get('ZEROPAGE', 0), 'bss': layout.get('BSS', 0)}


# Same target object in both modes. Probe plain JSR to known fixed code
# (bank 0 from bank 0 on AxROM) as well.
source = OUT / 'size.s'
source.write_text('''.if INCLUDE_BANK
.include "nes/bank.inc"
.else
.include "nes/sys.inc"
.endif
.forceimport __STARTUP__
.import SimpleTarget, FixedTarget
.export _main
.segment "CODE"
_main:
.if MODE=1
    farjsr BANK, SimpleTarget
.elseif MODE=2
    farjsr SimpleTarget
.elseif MODE=3
    farjsr FixedTarget
.elseif MODE=4
    jsr FixedTarget
.endif
    rts
''')

profiles = ['m30', 'mmc3', 'mmc3-512k', 'mmc5', 'mmc5-512k', 'mmc5-1m',
            'nrom', 'nrom-128', 'cnrom', 'unrom', 'unrom-nc', 'unrom-256k',
            'mmc1', 'mmc1-512k', 'mmc2', 'mmc4', 'a53', 'axrom']
high_inner = {'mmc1-512k': 20, 'mmc3-512k': 60, 'mmc5-512k': 60, 'mmc5-1m': 124}

for profile in profiles:
    flat = profile.startswith(('nrom', 'cnrom'))
    axrom = profile == 'axrom'
    independent = profile.startswith(('mmc3', 'mmc5'))
    defs = []
    if flat:
        defs += ['-D', 'FLAT=1']
    if independent:
        defs += ['-D', 'INDEPENDENT=1']
    if axrom:
        defs += ['-D', 'AXROM=1']
    asm_defs = defs.copy()
    if profile in high_inner:
        asm_defs += ['-D', f'INNER_BANK={high_inner[profile]}']

    main = OUT / f'{profile}-main.o'
    target = OUT / f'{profile}-target.o'
    assemble(ROOT / 'tests/far-auto.s', main, *asm_defs)
    assemble(ROOT / 'tests/far-auto-target.s', target, *defs)
    stem, _ = link(profile, profile, [main, target])
    mode = 'flat' if flat else 'axrom' if axrom else 'banked'
    result = run('node', ROOT / 'tests/test_far_auto_studio.cjs', WASM,
                 stem.with_suffix('.nes'), stem.with_suffix('.lbl'), mode)
    print(result.stdout.strip())
    if profile == 'mmc1-512k':
        assert 'cross' in json.loads(result.stdout), 'cross-half measurement missing'

    c_asm = OUT / f'{profile}-c.s'
    c_obj = c_asm.with_suffix('.o')
    run(CC, '-Oirs', '-t', 'nes', '-I', ROOT / 'include', *defs,
        '-o', c_asm, ROOT / 'tests/far-auto-c.c')
    assemble(c_asm, c_obj)
    c_stem, _ = link(profile, f'{profile}-c', [c_obj])
    result = run('node', ROOT / 'tests/test_far_auto_studio.cjs', WASM,
                 c_stem.with_suffix('.nes'), c_stem.with_suffix('.lbl'), 'c')
    print(result.stdout.strip())

    layouts = []
    for mode in range(6):
        obj = OUT / f'{profile}-size.o'
        assemble(source, obj,
                 '-D', f'MODE={mode if mode != 5 else 0}',
                 '-D', f'INCLUDE_BANK={int(mode != 5)}',
                 '-D', f'BANK={0 if flat else 2}')
        size, _ = link(profile, f'{profile}-size-{mode}', [obj, target])
        layouts.append(segments(size))
        # AxROM's startup always includes the replicated far-call stub.
        if mode in (0, 5) and not axrom:
            assert '._bank_far' not in size.with_suffix('.lbl').read_text(), size
    assert layouts[0] == layouts[5], (profile, layouts[0], layouts[5])
    assert layouts[1] == layouts[2], (profile, layouts[1], layouts[2])
    names = ['omitted', 'explicit', 'auto', 'auto-fixed', 'plain-fixed']
    print(profile, 'linked usage', json.dumps(dict(zip(names, map(usage, layouts[:5])))))

# Reject destinations in the data-only window, RAM and an out-of-range bank.
bad_source = '''.include "nes/bank.inc"
.forceimport __STARTUP__
.export _main
.segment "CODE"
_main:
    farjsr bad_target
    rts
.if BAD_RAM
.bss
bad_target: .res 1
.else
.segment "BAD_SEGMENT"
bad_target: rts
.endif
'''
source_cfg = (ROOT / 'cfg/nes-m30.cfg').read_text()
for profile, segment, expected in [
    ('mmc3', 'PRG1', 'independent PRG data window'),
    ('mmc5', 'PRG1', 'independent PRG data window'),
    ('m30', 'BSS', 'PRG ROM'),
    ('m30', 'PRG2', 'invalid target bank'),
]:
    ram = segment == 'BSS'
    probe = OUT / f'bad-{profile}-{segment}.s'
    probe.write_text(bad_source.replace('BAD_SEGMENT', segment))
    obj = probe.with_suffix('.o')
    assemble(probe, obj, '-D', f'BAD_RAM={int(ram)}')
    cfg = None
    if profile == 'm30' and not ram:
        cfg = OUT / 'bad-bank.cfg'
        cfg.write_text(re.sub(
            r'(PRG2:\s+start\s*=\s*\$8000[^\n]*bank\s*=\s*)2;',
            r'\g<1>999;', source_cfg))
        assert 'bank = 999' in cfg.read_text()
    _, result = link(profile, f'bad-{profile}-{segment}', [obj], cfg, verify=False)
    assert result.returncode, (profile, segment)
    assert expected in result.stderr or (ram and 'bank attribute' in result.stderr), result.stderr
    print('rejected', profile, segment, result.stderr.strip().splitlines()[-1])

# Even an in-range fixed-bank identity is invalid at the wrong run address.
bad_fixed = OUT / 'bad-fixed.cfg'
bad_fixed.write_text(re.sub(
    r'(FIXED:\s+start\s*=\s*\$C000[^\n]*bank\s*=\s*)31,',
    r'\g<1>1,', source_cfg))
assert bad_fixed.read_text() != source_cfg
_, result = link('m30', 'bad-fixed-bank',
                 [OUT / 'm30-main.o', OUT / 'm30-target.o'], bad_fixed, verify=False)
assert result.returncode and 'not linked to a fixed PRG bank' in result.stderr, result.stderr
print('rejected m30 fixed bank with mismatched identity')

bad_mapper = OUT / 'bad-mapper.cfg'
bad_mapper.write_text(re.sub(r'(NES_MAPPER:\s+type\s*=\s*weak,\s*value\s*=\s*)30;',
                            r'\g<1>99;', source_cfg))
assert bad_mapper.read_text() != source_cfg
_, result = link('m30', 'bad-mapper',
                 [OUT / 'm30-main.o', OUT / 'm30-target.o'], bad_mapper, verify=False)
assert result.returncode and 'unsupported mapper' in result.stderr, result.stderr
print('rejected unsupported mapper')
