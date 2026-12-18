"""Assemble listening copies from seven Godot Master recordings. No added sound."""
from pathlib import Path
import sys
import subprocess
import numpy as np
from scipy.io import wavfile

src,dst = map(Path, sys.argv[1:])
dst.mkdir(exist_ok=True,parents=True)
tracks={}
stats=[]
rate=44100
for name in ['before','street','turn','inn','bank','low','temple']:
    hz,a=wavfile.read(src/(name+'.wav'))
    assert hz==rate and a.dtype==np.int16 and a.shape[1]==2
    x=a.astype(float)/32768
    peak=20*np.log10(abs(x).max())
    assert -50<peak<0 and np.std(x[:,0]-x[:,1])>1e-6
    tracks[name]=x
    stats.append(f'{name} {len(a)/hz:.3f}s  peak {peak:.2f} dBFS  rms {10*np.log10(np.mean(x*x)):.2f} dBFS')
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(src/(name+'.wav')),str(dst/(name+'.flac'))],check=True)

gain=min(9.,-2.-20*np.log10(max(abs(x).max() for x in tracks.values())))
stats.append(f'Listening gain {gain:.2f} dB, 100 ms edge fades, 0.5 s between excerpts.')


def join(title,parts):
    result=[]
    for name,start,end in parts:
        if result:
            result.append(np.zeros((rate//2,2)))
        stats.append(f'{title} {sum(map(len,result))/rate:.2f}s {name} [{start},{end}]')
        clip=tracks[name][int(rate*start):int(rate*end)].copy()
        assert len(clip)==int(rate*end)-int(rate*start)
        fade=np.linspace(0.,1.,rate//10)[:,None]
        clip[:len(fade)]*=fade
        clip[-len(fade):]*=fade[::-1]
        result.append(clip)
    x=np.concatenate(result)*10**(gain/20)
    assert abs(x).max()<1
    output=src/(title+'.wav')
    wavfile.write(output,rate,(x*32767).astype('<i2'))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(output),'-b:a','256k',str(dst/(title+'.mp3'))],check=True)


join('compare',[(n,0,9.5) for n in ['before','street','turn']])
join('tour',[('street',0,9.5),('inn',9,18.5),('bank',4,13.5),('temple',4,13.5),('low',0,9.5)])
(dst/'levels.txt').write_text('\n'.join(stats)+'\n')
