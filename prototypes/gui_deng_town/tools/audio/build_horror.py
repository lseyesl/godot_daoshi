"""Rebuild deterministic mono cues from documented CC0 clips and original synthesis.
Run from the project root with numpy, scipy and ffmpeg installed."""
import subprocess
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

OUT = Path('addons/audio_horror/sounds')
OUT.mkdir(parents=True, exist_ok=True)
R = 24000
rng = np.random.default_rng(4137)
sin = np.sin
tau = 2 * np.pi
manifest = []


def norm(x):
    return x / max(abs(x).max(), 1e-8)


def air(t, lo, hi):
    sos = signal.butter(3, [lo, hi], fs=R, btype='bandpass', output='sos')
    return norm(signal.sosfilt(sos, rng.standard_normal(len(t))))


def sample(name, speed):
    args = ['ffmpeg', '-v', 'error', '-i', 'assets/foley/'+name+'.ogg',
            '-ar', str(R), '-ac', '1', '-f', 'f32le', '-']
    x = np.frombuffer(subprocess.check_output(args), '<f4')
    return norm(np.interp(np.arange(0, len(x), speed), np.arange(len(x)), x))


def save(key, length, hits, kind='', notes=()):
    t = np.arange(int(R * length)) / R
    y = np.zeros_like(t)
    for start, name, speed, gain in hits:
        x = sample(name, speed)
        a = int(R*start)
        b = min(len(y), a+len(x))
        y[a:b] += x[:b-a]*gain
    if kind in ('air', 'voice'):
        y += air(t, 390, 3100)*(.2+.8*sin(5*t)**4)*sin(np.pi*t/length)**2
        if kind == 'voice':
            y += .26*air(t, 4100, 6200)*np.exp(-((t-1.32)/.13)**2)
    if kind in ('rumble', 'storm'):
        y += air(t, 43, 163)*np.exp(-t*.46)
        if kind == 'storm':
            y += air(t, 100, 990)*np.exp(-3*t)
            y += .55*air(t, 48, 230)*np.exp(-abs(t-1.5)*1.6)
    for a, f, duration in notes:
        x = np.clip(t-a, 0, duration)
        env = np.maximum(0, sin(np.pi*x/duration))**1.45
        pitch = f*(1+.009*sin(tau*5.2*x)+.036*sin(np.pi*x/duration))
        if kind == 'animal':
            pitch *= 1.27-.55*x/duration
        phase = tau*np.cumsum(pitch)/R
        if kind in ('wood', 'metal'):
            env = np.minimum(x*490, 1)*np.exp(-6*x/duration)*(x<duration)
            tone = sin(phase)+.43*sin(phase*1.535)+.24*sin(phase*2.82)
        else:
            brightness = dict(reed=.91, chant=.47, animal=.71, wind=.18).get(kind,.35)
            tone = sum(brightness**(i-1)*sin(phase*i) for i in range(1,9))
        y += tone*env
    y = signal.sosfilt(signal.butter(2, 38, fs=R, btype='highpass', output='sos'), y)
    y *= np.clip(t/.009,0,1)*np.clip((length-t)/.11,0,1)
    assert np.isfinite(y).all() and np.max(abs(y))>.01
    wavfile.write(OUT/(key+'.wav'), R, (norm(y)*25000).astype('<i2'))
    manifest.append('| '+key+' | '+(', '.join(sorted(set(h[1] for h in hits))) or '—')+' | '+(kind or '—')+' |')


save('snap',.62,[(0,'wood-step-2',1.53,1),(.07,'paper-effigy',2.3,.36)])
save('bare',.78,[(0,'ferry-worker',1.25,.57),(.04,'earth-step-3',.84,1)])
save('drag',1.7,[(0,'earth-step-4',.54,.7),(.13,'gear',.56,1),(.85,'stone-step-3',.73,.58)])
save('scratch',2.1,[(a,'creak',p,1) for a,p in [(0,1.46),(.56,1.67),(1.21,1.32)]])
save('latch',1.26,[(0,'hang',1.22,1),(.49,'creak',1.52,.43)])
save('above',2.65,[(a,'wood-step-'+str(i+1),.76+i*.03,1) for i,a in enumerate([0,.58,1.14,2.01])])
save('under',2,[(0,'gear',.58,1),(.57,'paper-effigy',.53,.73)])
save('wall',2.35,[(0,'creak',.56,.7),(.25,'wood-push',.5,.55),(1.13,'gear',.58,.95)])
save('slam',1.45,[(0,'creak',1.67,.48),(.46,'wood-land',.61,1),(.55,'hang',1.17,.26)])
save('breath',2.45,[(.12,'gear',.56,.12)],'air')
save('whisper',2.25,[(.38,'letter',.85,.14)],'voice',[(.18,164,.47),(.71,142,.58)])
save('sob',3.9,[(0,'spirit-in',.78,.26)],'chant',[(.22,394,1.45),(1.79,309,.46),(2.24,277,1.45)])
save('drone',4.5,[(0,'spirit-out',.5,.3)],'rumble',[(0,68,4.4),(.14,70,4.)])
save('thunder',5.6,[(0,'stone-land',.42,.39)],'storm')
save('tiles',1.9,[(a,'stone-step-2',p,1) for a,p in [(0,1.45),(.31,1.83),(.77,.97)]])
save('rain_tile',3,[(i*.12,'ferry-worker',rng.uniform(1.8,3.5),rng.uniform(.18,.37)) for i in range(21)],'air')
save('rat',1.34,[(i*.095,'earth-step-1',2.96,.7) for i in range(8)])
save('cloth',2.2,[(0,'gear',.73,1),(.59,'paper-effigy',.87,.64)])
save('wind',4,[(0,'leaves',.9,.18)],'wind',[(0,516,3.8)])
save('well',3.2,[(i*.31,'river-light',.69,.56**i) for i in range(7)])
save('wick',1.3,[(0,'letter',2.1,1),(.7,'letter',2.9,.48)])
save('owl',2.9,[],'wind',[(.12,337,.64),(.98,289,1.2)])
save('dog',1.9,[(.05,'gear',1.4,.16)],'animal',[(.05,224,.25),(.52,200,.3)])
save('cat',2.1,[],'animal',[(.16,491,1.23)])
save('block',3.1,[(0,'wood-step-2',1.52,.3)],'wood',[(.06,601,.45),(1.21,580,.42),(2.41,606,.49)])
save('coin',1.5,[(0,'hang',1.49,.65)],'metal',[(.1,2240,.49),(.19,1770,.72)])
save('ash',2.55,[(0,'letter',.68,.86),(.55,'paper-artisan',1.3,.41)],'air')
save('gong',4.6,[],'metal',[(.05,189,4.42),(.06,194,4.12)])
for key, kind, pitches in [('reed','reed',[392,440,330]),('chant','chant',[129,144,129]),
                           ('opera','chant',[588,660,494]),('rhyme','wind',[392,330,294]),
                           ('wedding','reed',[523,659,784,659,587])]:
    gap=3.6/len(pitches)
    save(key,4.4,[],kind,[(i*gap,p,gap*1.12) for i,p in enumerate(pitches)])
(OUT/'sources.md').write_text("""# 声音来源

第二列为原工程 assets/foley 下的 CC0 文件基名（.ogg），作者、原始链接和加工记录见[原始许可表](../../../assets/foley/README.md)。第三列是原创合成类型。破折号表示未使用该类来源。所有声部均为重新剪辑或合成，未引入外部曲目、人声或语音模型。动物、哭腔和民俗乐器为风格化音色示意。使用 tools/audio/build_horror.py 从工程根目录重建。

| 键 | CC0 采样 | 合成 |
|---|---|---|
"""+'\n'.join(manifest)+'\n')
