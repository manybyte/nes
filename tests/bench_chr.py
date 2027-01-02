"""Measure native, checked assembly and C ABI CHR calls with linked costs."""
import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
CA, LD, NESLIB, WASM = sys.argv[1:5]
OUT = ROOT / 'build/chr-bench'
OUT.mkdir(parents=True, exist_ok=True)


def run(*args, check=True):
    result = subprocess.run([str(arg) for arg in args], cwd=ROOT,
                            capture_output=True, text=True)
    if check and result.returncode:
        raise RuntimeError(result.stderr)
    return result


def segments(path):
    text = path.read_text().split('Segment list:')[1].split('Removed pieces:')[0]
    return {name: int(size, 16) for name, size in
            re.findall(r'^(\w+) +\w+ +\w+ +([A-F0-9]{6})', text, re.M)}


def usage(path):
    layout = segments(path)
    excluded = ('HEADER', 'HEADER_REGION', 'ZEROPAGE', 'VBUF', 'OAM',
                'BSS', 'CHARS', 'REGION', 'WRAM0')
    return dict(rom=sum(size for name, size in layout.items() if name not in excluded),
                zp=layout.get('ZEROPAGE', 0), bss=layout.get('BSS', 0))


def build(profile, name, flags, setup='', operation='', include=True, check=True):
    stem = OUT / name
    source = stem.with_suffix('.s')
    header = '.include "nes/chr.inc"' if include else '.include "nes/sys.inc"'
    source.write_text(f'''{header}
.include "nes/ppu.inc"
.forceimport __STARTUP__
.importzp c_sp
.import pusha
.export _main, _result, Begin, End
.bss
_result: .res 1
.code
_main:
    lda #0
    sta PPU_CTRL
{setup}
    jmp Begin
Begin:
{operation}
End:
    lda #$50
    sta _result
:
    jmp :-
''')
    obj = stem.with_suffix('.o')
    result = run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc', '-o', obj, source, check=check)
    if result.returncode:
        return stem, result
    result = run(LD, '--remove-dead', *flags, '-C', ROOT / 'cfg' / f'nes-{profile}.cfg',
                 '-Ln', stem.with_suffix('.lbl'), '-m', stem.with_suffix('.map'),
                 '-o', stem.with_suffix('.linked'), obj,
                 ROOT / 'lib' / f'nes-{profile.split("-")[0]}.lib', NESLIB, check=check)
    if result.returncode:
        return stem, result
    run(sys.executable, ROOT / 'tools/finalize.py', stem.with_suffix('.linked'),
        stem.with_suffix('.nes'))
    return stem, result


def measured(stem, mode='bench', checked=False):
    result = run('node', ROOT / 'tests/test_chr_studio.cjs', WASM,
                 stem.with_suffix('.nes'), stem.with_suffix('.lbl'), mode,
                 *(['checked'] if checked else []))
    return dict(json.loads(result.stdout), **usage(stem.with_suffix('.map')))


def set_bank(entry, bank, slot=None, c=False):
    prefix = f'.import {entry}\n' if c else ''
    if c and slot is not None:
        prefix += f'    lda #{slot}\n    jsr pusha\n'
    code = prefix + f'    lda #<{bank}\n    ldx #>{bank}\n'
    if not c and slot is not None:
        code += f'    ldy #{slot}\n'
    return code + f'    jsr {entry}'


def native_mmc3(pages):
    return '.import mmc3__set_chr\n' + '\n'.join(
        f'    lda #{value}\n    ldx #{reg}\n    jsr mmc3__set_chr' for reg, value in pages)


def native_mmc5(mode, reg, bank):
    # Explicit modes already have an unknown whole-bank marker. A partial
    # write in mode zero also publishes that marker and the selected mode.
    code = f'''.import mmc5__chr, mmc5__mode
    lda #>{bank}
    sta $5130
    lda #<{bank}
    sta ${reg:04x}'''
    if mode == 0:
        code += '''
    lda #0
    sta mmc5__mode
    lda #$ff
    sta mmc5__chr'''
    return code


cases = []
# mapper, operation, flags, setup, native, checked assembly entry, bank, slot
for profile, flags in [('nrom', []), ('m30', ['-D', 'NES_MIRRORING=3']),
                       ('a53', []), ('mmc1', []), ('mmc3', []),
                       ('mmc2', []), ('mmc5', [])]:
    bank = 0 if profile in ('nrom', 'mmc1', 'mmc3') else 1
    cases.append((profile, 'whole8', flags, '', f'    lda #{bank}\n    jsr _bank_chr',
                  '8k', bank, None))
for profile in ('m30', 'a53'):
    native = f'.import _{profile}_chr_split\n    lda #1\n    jsr _{profile}_chr_split'
    cases.append((profile, 'frame8', [], '', native, 'frame_8k', 1, None))

cases.append(('mmc1', 'low4', [], '', '.import _mmc1_chr0\n    lda #1\n    jsr _mmc1_chr0',
              '4k', 1, 0))
for mapper in ('mmc2', 'mmc4'):
    native = f'.import {mapper}__chr\n    lda #3\n    sta $b000\n    sta $c000\n    lda #$ff\n    sta {mapper}__chr'
    cases.append((mapper, 'pair4', [], '', native, '4k', 3, 0))
    native = f'.import {mapper}__chr\n    lda #3\n    sta $b000\n    lda #$ff\n    sta {mapper}__chr'
    cases.append((mapper, 'latch4', [], '', native, '4k_latch', 3, 0))
for name, entry, bank, slot, regs in [
    ('single1', '1k', 5, 4, [(2, 5)]),
    ('native2', '2k', 2, 0, [(0, 4)]),
    ('paired2', '2k', 2, 2, [(2, 4), (3, 5)]),
    ('paired4', '4k', 1, 0, [(0, 4), (1, 6)]),
    ('group4', '4k', 1, 1, [(2, 4), (3, 5), (4, 6), (5, 7)]),
]:
    cases.append(('mmc3', name, [], '', native_mmc3(regs), entry, bank, slot))

flags = ['-D', 'NES_CHR_BANKS=128']
for size, mode, bank in [(1, 3, 900), (2, 2, 450), (4, 1, 200), (8, 0, 100)]:
    for role in ('sprite', 'bg'):
        entry = f'{role}_{size}k'
        slot = 0 if size == 8 else 1 if role == 'sprite' or size < 4 else 0
        reg = 0x5120 + (8 if role == 'bg' else 0) + (slot + 1) * size - 1
        if role == 'bg' and size == 8:
            reg = 0x512b
        setup = f'''.importzp ppu__ctrl_shadow
.import _mmc5_chr_mode
    lda #PPU_CTRL_SPR_8X16
    sta ppu__ctrl_shadow
    lda #{mode}
    jsr _mmc5_chr_mode'''
        cases.append(('mmc5', entry, flags, setup, native_mmc5(mode, reg, bank),
                      entry, bank, None if size == 8 else slot))

for profile, name, flags, setup, native, entry, bank, slot in cases:
    measurements = {}
    for kind, operation in [
        ('native', native),
        ('asm', set_bank('chr__' + ('frame_8k' if entry == 'frame_8k' else 'map_' + entry), bank, slot)),
        ('c', set_bank('_chr_' + ('frame_8k' if entry == 'frame_8k' else 'map_' + entry), bank, slot, True)),
    ]:
        stem, _ = build(profile, f'{profile}-{name}-{kind}', flags, setup, operation)
        measurements[kind] = measured(stem, checked=kind != 'native')
        if kind == 'c' and slot is not None:
            measurements['c_boundary_cycles'] = measured(stem, 'bench-boundary', checked=True)['cycles']
    if name == 'frame8':
        constant = f'    chr_frame {bank}'
    elif entry == '4k_latch':
        constant = f'    chr_latch {slot}, {bank}'
    else:
        size = int(entry[-2])
        role = ', CHR_ROLE_BACKGROUND' if entry.startswith('bg_') else ', CHR_ROLE_SPRITE' if entry.startswith('sprite_') else ''
        constant = f'    chr_map {size}, {(slot or 0) * size * 1024}, {bank}{role}'
    stem, _ = build(profile, f'{profile}-{name}-constant', flags, setup, constant)
    measurements['constant'] = measured(stem, checked=name not in ('whole8', 'frame8'))
    if name == 'whole8':
        assert measurements['constant'] == measurements['native']
        if profile in ('m30', 'a53'):
            assert not {'IRQ_FRAME_SAVE', 'IRQ_FRAME_RESTORE', 'NMI_MAP'} & segments(stem.with_suffix('.map')).keys()
            assert f'.{profile}__frame_commit' not in stem.with_suffix('.lbl').read_text()
    # Same mapping follows a prior checked operation.
    same_setup = setup + '\n' + set_bank('chr__' + ('frame_8k' if entry == 'frame_8k' else 'map_' + entry), bank, slot)
    stem, _ = build(profile, f'{profile}-{name}-same', flags, same_setup,
                    set_bank('chr__' + ('frame_8k' if entry == 'frame_8k' else 'map_' + entry), bank, slot))
    measurements['same_cycles'] = measured(stem, checked=True)['cycles']
    print(profile, name, json.dumps(measurements), flush=True)

# Same-size shared and independent sprite role use in the same scene;
# count both linked entries and time the Sprite operation separately.
for size, mode, bank in [(1, 3, 900), (2, 2, 450), (4, 1, 200)]:
    setup = f'''.importzp ppu__ctrl_shadow
.import _mmc5_chr_mode
    lda #PPU_CTRL_SPR_8X16
    sta ppu__ctrl_shadow
    lda #{mode}
    jsr _mmc5_chr_mode''' + '\n' + set_bank(f'chr__map_{size}k', bank, 0)
    stem, _ = build('mmc5', f'mmc5-mixed-{size}k', flags, setup,
                    set_bank(f'chr__map_sprite_{size}k', bank, 1))
    print('mmc5', f'mixed_{size}k', json.dumps(measured(stem, checked=True)), flush=True)

# MMC5 mode changes are explicit scene setup, measured independently.
mode_ops = {
    'native': '.import mmc5__chr, mmc5__mode\n    lda #3\n    sta $5101\n    sta mmc5__mode\n    lda #$ff\n    sta mmc5__chr',
    'checked': '    lda #3\n    jsr _mmc5_chr_mode',
    'constant': '    chr_mode CHR_MODE_1K',
}
mode_measurements = {}
for name, operation in mode_ops.items():
    stem, _ = build('mmc5', f'mmc5-mode-{name}', [], operation=operation)
    mode_measurements[name] = measured(stem, checked=name != 'native')
print('mmc5 mode', json.dumps(mode_measurements), flush=True)

# No linked difference merely including the optional interface.
for cfg in sorted((ROOT / 'cfg').glob('nes-*.cfg')):
    profile = cfg.stem[4:]
    a, _ = build(profile, f'{profile}-unused', [], include=True)
    b, _ = build(profile, f'{profile}-absent', [], include=False)
    assert segments(a.with_suffix('.map')) == segments(b.with_suffix('.map')), profile
    labels = a.with_suffix('.lbl').read_text()
    assert '._chr_map_' not in labels and '.chr__map_' not in labels, profile
print('unused include: all 18 layouts identical')

# Constant requests reject invalid alignment, unsupported native windows,
# role, and bank capacities before execution.
for profile, op, flags, error in [
    ('mmc3', 'chr_map 1+1, 0, 7', [], 'CHR bank'),
    ('mmc3', 'chr_map 1, $1000+1, 0', [], 'alignment'),
    ('mmc3', 'chr_map 1+2, 0, 0', [], 'CHR window'),
    ('mmc5', 'chr_map 1, 0, 0, 1+2', [], 'invalid CHR role'),
    ('m30', 'chr_frame 6/2', ['-D', 'NES_MIRRORING=3'], 'CHR frame bank'),
    ('mmc2', 'chr_latch 1+3, 0', [], 'invalid CHR latch slot'),
    ('mmc5', 'chr_mode 2+2', [], 'invalid MMC5 CHR mode'),
    ('m30', 'chr_map 8, 0, 3', ['-D', 'NES_MIRRORING=3'], 'CHR bank'),
    ('mmc3', 'chr_map 2, $0400, 0', [], 'alignment'),
    ('nrom', 'chr_map 1, $0000, 0', [], 'no 1/2 KiB'),
    ('m30', 'chr_map 8, 0, 0, CHR_ROLE_BACKGROUND', [], 'independent CHR'),
    ('mmc5', 'chr_map 1, $1000, 0, CHR_ROLE_BACKGROUND', [], 'repeat every 4 KiB'),
    ('mmc5', 'chr_map 1, 0, 1024', ['-D', 'NES_CHR_BANKS=128'], 'CHR bank'),
    ('mmc5', '', ['-D', 'NES_CHR_BANKS=0'], 'requires 8 KiB'),
    ('mmc1-512k', 'chr_map 8, 0, 0', ['-D', 'NES_CHR_BANKS=1'], 'CHR-RAM board wiring'),
    ('m30', 'chr_map 8, 0, 0', ['-D', 'NES_CHR_BANKS=1'], 'requires CHR RAM'),
]:
    _, result = build(profile, f'bad-{profile}-{len(op)}', flags, operation='    ' + op, check=False)
    assert result.returncode and error in result.stderr, result.stderr
print('invalid constant geometry, role, bank and unsupported CHR RAM rejected')
