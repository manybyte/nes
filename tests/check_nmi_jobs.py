"""Link every cartridge profile and exercise the real ready/lag NMI path."""
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CA, CC, LD, NESLIB, WASM = sys.argv[1:6]


def run(*args, **kwargs):
    return subprocess.run([str(arg) for arg in args], cwd=ROOT, check=True, **kwargs)


with tempfile.TemporaryDirectory(prefix='nes-nmi-jobs-') as temp:
    out = Path(temp)
    run(CC, '-Oirs', '-t', 'nes', '-I', ROOT / 'include', '-o', out / 'c.s', ROOT / 'tests/nmi-jobs.c')
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc', '-o', out / 'c.o', out / 'c.s')
    run(CA, '-g', '-t', 'nes', '-I', ROOT / 'asminc', '-o', out / 'jobs.o', ROOT / 'tests/nmi-jobs.s')
    for cfg in sorted((ROOT / 'cfg').glob('nes-*.cfg')):
        profile = cfg.stem.removeprefix('nes-')
        archive = ROOT / 'lib' / f'nes-{profile.split("-")[0]}.lib'
        stem = out / profile
        run(LD, '--remove-dead', '-C', cfg, '-Ln', stem.with_suffix('.lbl'),
            '-o', stem.with_suffix('.linked'), out / 'c.o', out / 'jobs.o', archive, NESLIB)
        run(sys.executable, ROOT / 'tools/finalize.py', stem.with_suffix('.linked'), stem.with_suffix('.nes'))
        run('node', ROOT / 'tests/test_chr_studio.cjs', WASM, stem.with_suffix('.nes'), stem.with_suffix('.lbl'), 'result')

    # A switched handler is rejected at link time, even though its CPU
    # address is valid. A claimed over-budget handler is rejected at assembly.
    bad = out / 'bad.s'
    bad.write_text(''' .include "nes/nmi_jobs.inc"
.forceimport __STARTUP__
.export _main
.segment "CODE"
_main: jmp _nmi_job_pending
.segment "PRG2"
Bad: rts
nmi_jobs_begin
    nmi_job Bad, 6
nmi_jobs_end
''')
    run(CA, '-I', ROOT / 'asminc', '-o', out / 'bad.o', bad)
    rejected = subprocess.run([LD, '--remove-dead', '-C', str(ROOT / 'cfg/nes-m30.cfg'),
                               '-o', str(out / 'bad.nes'), str(out / 'bad.o'),
                               str(ROOT / 'lib/nes-m30.lib'), NESLIB], cwd=ROOT, capture_output=True, text=True)
    assert rejected.returncode and 'handler must be in NMI-visible fixed PRG' in rejected.stderr, rejected.stderr
    bad.write_text(bad.read_text().replace('Bad, 6', 'Bad, 257'))
    rejected = subprocess.run([CA, '-I', str(ROOT / 'asminc'), '-o', str(out / 'bad.o'), str(bad)],
                              cwd=ROOT, capture_output=True, text=True)
    assert rejected.returncode and 'invalid declared cycle bound' in rejected.stderr, rejected.stderr
    print('NMI job registration rejects switched handlers and over-budget declarations')
