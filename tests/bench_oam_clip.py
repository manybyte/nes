"""Profile actual libnes assembly and C entry points on sim65's 2A03.

Run after make, with the retro65 root and optional upstream cc65 executable.
Prints a CSV of call cycles, linked CODE bytes (caller+kernel+ABI helpers),
hardware stack depth and exact OAM check, excluding harness/setup.
"""
import csv
from pathlib import Path
import re
import subprocess
import sys

ROOT=Path(__file__).resolve().parents[1]
RT=Path(sys.argv[1]).resolve()
UP=Path(sys.argv[2]).resolve() if len(sys.argv)>2 else None
WORK=ROOT/'build/oam-clip-bench'
WORK.mkdir(parents=True,exist_ok=True)

def run(*args):
    return subprocess.check_output([str(x) for x in args],cwd=ROOT)

def assemble(source,output,defines=()):
    run(RT/'bin/ca65','-g','-t','sim6502','--bin-include-dir',WORK,'-I',ROOT/'asminc',
        *(arg for item in defines for arg in ('-D',item)),'-o',output,source)

def sample(label,records,x,y,mode,compiler=None,flags=(),cursor=0,full=0):
    parts=WORK/'parts.bin'
    parts.write_bytes(bytes((b&255 for r in records for b in r))+bytes([128]))
    expected=bytearray([255]*256)
    end=cursor
    for dx,dy,tile,attr in records:
        if full: break
        sx,sy=x+dx,y+dy-1
        if mode==4:
            sx&=255
            sy&=255
        elif not (0<=sx<256 and 0<=sy<239):
            continue
        expected[end:end+4]=bytes([sy,tile,attr,sx])
        end=(end+4)&255
        full=int(end==0)
    (WORK/'expected.bin').write_bytes(expected)
    start_full=int(label=='already-full')
    definitions=(f'MODE={mode}',f'ORIGIN_X={x&65535}',f'ORIGIN_Y={y&65535}',
        f'START_CURSOR={cursor}',f'START_FULL={start_full}',f'END_CURSOR={end}',f'END_FULL={full}')
    assemble(ROOT/'tests/oam_clip_bench.s',WORK/'harness.o',definitions)
    objects=[WORK/'harness.o']
    if mode>=2:
        run(compiler,'-t','nes','-g','-I',ROOT/'include',*flags,
            '-D',f'MODE={mode}','-D',f'ORIGIN_X={x}','-D',f'ORIGIN_Y={y}',
            '-o',WORK/'caller.s',ROOT/'tests/oam_clip_bench.c')
        assemble(WORK/'caller.s',WORK/'caller.o')
        objects.append(WORK/'caller.o')
    sim,labels,prof,mapfile=(WORK/f'bench.{ext}' for ext in ('sim','lbl','prof','map'))
    run(RT/'bin/ld65','-C',ROOT/'tests/oam_clip_sim.cfg','-Ln',labels,'-m',mapfile,
        '-o',sim,*objects,ROOT/'lib/nes-nrom.lib',RT/'lib/sim6502.lib')
    prof.unlink(missing_ok=True)
    stack=run(RT/'bin/sim65','--cpu','2A03','--profile',prof,sim)
    assert len(stack)==1,(label,stack)
    symbols={n:int(a,16) for a,n in re.findall(r'^al (\w+) \.(\w+)$',labels.read_text(),re.M)}
    begin,end,harness_end=(symbols[n] for n in ('bench_begin','bench_end','harness_end'))
    cycles=sum(int(c) for a,c in re.findall(r'^addr 0x([\da-fA-F]+) (\d+)',prof.read_text(),re.M)
        if begin<=int(a,16)<end or harness_end<=int(a,16)<0xffc0)
    size=int(re.search(r'^CODE\s+\w+\s+\w+\s+(\w+)',mapfile.read_text(),re.M)[1],16)
    size-=harness_end-0x8000
    return cycles,size,stack[0]

def main():
    writer=csv.writer(sys.stdout,lineterminator="\n")
    writer.writerow(('workload','parts','entry','compiler','cycles','code_bytes','hw_stack','result'))
    cases=[]
    for count in (1,2,4,8,16):
        records=[(8*i,0,2,0) for i in range(count)]
        for label,x,y in [('inside',96,100),('left',-8,100),('right',248,100),
                          ('bottom',96,235),('hidden',-200,100),('hidden-y',96,-200)]:
            # Bottom uses vertical offsets to exercise actual rejected records.
            batch=records if label!='bottom' else [(0,8*i,2,0) for i in range(count)]
            cases.append((label,batch,x,y,0,0))
    cases.extend([
        ('corner',[(0,0,2,0),(8,8,2,0)],-8,-7,0,0),
        ('page-wrap',[(-127,0,2,0)]*70+[(0,0,2,0)],0,1,0,0),
        ('capacity',[(0,0,2,0)]*66,96,100,4,0),
        ('already-full',[(0,0,2,0)]*4,96,100,0,1),
    ])
    for label,records,x,y,cursor,full in cases:
        for mode,entry in enumerate(('asm-physical','asm-bounds','C-physical','C-bounds','C-legacy')):
            if mode==4 and label!='inside': continue
            compilers=[(None,'ca65',())] if mode<2 else [(RT/'bin/cc65','retro65 -Oirs',('-Oirs',))]
            if mode>=2 and UP:
                compilers.append((UP,'cc65 unopt',()))
                compilers.append((RT/'bin/cc65','retro65 unopt',()))
            for compiler,name,flags in compilers:
                result=sample(label,records,x,y,mode,compiler,flags,cursor,full)
                writer.writerow((label,len(records),entry,name,*result,'PASS'))

if __name__=='__main__':
    main()
