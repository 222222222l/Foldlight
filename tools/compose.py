"""Foldlight score, sound effects and landscape textures.
Run with Python 3.11+, numpy and imageio-ffmpeg. All sound is synthesized here.
The final loops and one-shots are checked in, so a player need not install Python.
"""
from pathlib import Path
from functools import lru_cache
import math
import subprocess
import sys
import wave
import numpy as np
import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[1] / "game" / "audio"
FOLEY = ROOT / "foley"
SCORE = ROOT / "score"
FOLEY.mkdir(exist_ok=True)
SCORE.mkdir(exist_ok=True)
SR = 36000
TAU = 2 * np.pi
rng = np.random.default_rng(3712)
def time(d):
    return np.arange(int(round(d * SR)),dtype=np.float32) / SR

def envelope(t, kick=.004, fall=.18, tail=.025):
    return (1 - np.exp(-t / kick)) * np.exp(-t / fall) * np.minimum(1,(t[-1]-t)/tail)

def sine(p):
    return np.sin(TAU * p)

def noise(t,lo,hi,slope=.0):
    f = np.fft.rfftfreq(len(t),1/SR)
    n = np.fft.rfft(rng.standard_normal(size=len(t)))
    band = (1 - np.exp(-(f/max(1,lo))**4)) * np.exp(-(f/hi)**4)
    n *= band * np.power(np.maximum(f,50),-slope)
    a = np.fft.irfft(n,n=len(t)).astype(np.float32)
    return a / max(1e-9,a.std())

def thud(d,freq,to=0,k=.002,fall=.041,hiss=0.0,low=400,high=4500):
    t = time(d)
    bend = freq-to if to>0 else 0
    p = (freq-bend)*t + .024*bend*(1-np.exp(-t/.024))
    return (sine(p) + hiss*noise(t,low,high)) * envelope(t,k,fall)

def rustle(d,lo,hi,k=.006,fall=.06,slope=.04):
    t = time(d)
    return noise(t,lo,hi,slope)*envelope(t,k,fall)

def add(buf,a,at,gain=1.0):
    p=round(at*SR)
    n=min(len(a),len(buf)-p)
    if n>0:
        buf[p:p+n]+=a[:n]*gain

def layer(*sounds):
    out=np.zeros(max(round(when*SR)+len(s) for when,amp,s in sounds),np.float32)
    for when,amp,s in sounds:
        add(out,s,when,amp)
    return out

def room(a,wet=.18):
    # Multi-tap early reflections and irregular late tail
    result=a.copy()
    for at,amt in [(.042,.56),(.066,.7),(.092,.56),(.128,-.38),(.174,.31),(.197,.28),(.233,.24),(.284,.19),(.363,.17),(.427,-.132),(.54,.087),(.76,.076),(.88,.059),(.974,.04)]:
        result += np.roll(a, round(at*SR),axis=0)*amt*wet
    return result

def level(a,db=-21,headroom=.79):
    a -= a.mean()
    a *= 10**(db/20) / max(.00001, np.sqrt(np.mean(a*a)))
    # Gentle saturation for transients, no hard clipping
    return headroom * np.tanh(a/headroom)

def wav(name,a):
    a=level(a,-19,.79)
    a[-min(1400,len(a)):] *= np.linspace(1,0,min(1400,len(a)))
    with wave.open(str(FOLEY/f"{name}.wav"),'wb') as f:
        f.setparams((1,2,SR,0,'NONE',''))
        f.writeframes((a*32767).astype('<i2').tobytes())

def ogg(name,a,db=-19.7):
    pcm=level(a,db)
    command=[imageio_ffmpeg.get_ffmpeg_exe(),'-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis','-q:a','4',str(SCORE/f"{name}.ogg")]
    subprocess.run(command,input=pcm.astype('<f4').tobytes(),check=True)
    print('%-10s %6.1fs %4.1f dB RMS   peak %.3f' % (name,len(pcm)/SR,20*math.log10(np.sqrt(np.mean(pcm*pcm))),abs(pcm).max()),flush=True)

def hz(midi):
    return 440 * (2 ** ((midi-69)/12))

@lru_cache(maxsize=192)
def note(inst,midi,beats=2):
    f=hz(midi)
    if inst in ('bow','reed','flute','cel'):
        d=beats+.58
        t=time(d)
        e=(1-np.exp(-t/(.21 if inst=='bow' else .072))) * np.exp(-t/(beats*2.6))
        e*=np.exp(-np.maximum(0,t-beats)/.17)*np.minimum(1,(t[-1]-t)/.085)
        p=t*f+.017*sine(4.62*t)+.023*sine(.94*t)
        if inst=='bow':
            q=np.zeros_like(t)
            for delta in [-3.4,1.1,4.2]:
                v=p*2**(delta/1200)+.021*sine(t*(3.95+.103*delta))
                q += sine(v)+.38*sine(v*2)+.21*sine(v*3)+.11*sine(v*4)+.075*sine(v*6)
            return (q*.36+.032*noise(t,300,1800)) * e
        if inst=='reed':
            return (sine(p)+.14*sine(2*p)+.27*sine(3*p)+.046*sine(5*p)+.018*noise(t,750,2800))*e
        if inst=='cel':
            return (sine(p)+.47*sine(2*p)+.34*sine(3*p)+.076*sine(5*p))*e
        return (sine(p)+.125*sine(2*p)+.049*sine(3*p)+.055*noise(t,850,2700))*e
    params={
        'felt':(4.1,.013,1.03,.00028,[1,.34,.235,.098,.058,.036,.029,.016]),
        'lute':(2.5,.006,.58,.00005,[1,.56,.17,.19,.086,.038,.059,.042,.02]),
        'bass':(2.5,.014,.69,.00003,[1,.57,.18,.06,.033,.067]),
        'bell':(3.2,.008,1.02,.0,[1,.48,.32,.11,.15]),
        'wood':(1.05,.002,.214,.0,[1,.37,.22,.11]),
        'harp':(3.2,.005,.805,.000078,[1,.45,.32,.14,.084,.1,.093,.037,.026]),
        'chime':(4.8,.018,1.35,.0,[1,.38,.26,.18,.098,.035])
    }
    d,k,dec,b,series=params[inst]
    t=time(d)
    out=np.zeros_like(t)
    partials={'bell':[1,2,3.97,5.42,7.88],'wood':[1,2.92,4.73,6.11],'chime':[1,2.012,3.023,4.103,5.63,7.73]}
    for i,amp in enumerate(series):
        multiple=partials.get(inst,[n*math.sqrt(1+b*n*n) for n in range(1,len(series)+1)])[i]
        p=multiple*f*t
        e=envelope(t,k,dec/(1+.57*i),.12)
        v=sine(p) if inst=='bass' else .62*sine(p)+.38*sine(p*1.001815)
        out+=amp*v*e
    if inst in ('lute','harp','felt','bass'):
        out += .075*rustle(d,280,2500,.002,.021)
    return out

def melody_fx(seq,inst='bell'):
    return room(layer(*[(p,v,note(inst,m)) for p,m,v in seq]),.31)


# Title, region, and event themes. A number is a scale degree counting from the tonic.
# Dotted values in the phrase list are beat positions within a four-beat measure.
TUNES={
 'cover':(84,62,'major','felt','flute',[0,4,5,3,1,0,3,4,5,2,3,0,1,3,4,0],
   [[(0,2),(1.5,4),(2,5),(3,7)],[(0,6),(2,4),(3.5,2)],[(0,5),(1.5,4),(2,2)],[(0,1),(1,2),(2,0)],[(0,1),(1,2),(2,5),(3,4)],[(0,2),(2.5,0)],[(0,3),(1,4),(2,5),(3,2)],[(0,1)]]),
 'day':(91,60,'major','lute','reed',[0,3,1,4,5,3,4,0,3,2,5,1,0,4,3,0],
   [[(.5,4),(1,2),(2,0),(3.5,1)],[(0,2),(1,3),(2.5,0)],[(0,1),(1.5,3),(2,5),(3,7)],[(0,6),(2,4)],[(0,2),(1.5,4),(2,5)],[(0,3),(1,2),(2,0),(3,3)],[(.5,4),(1,6),(2,8),(3.5,7)],[(0,7),(2,4)]]),
 'snow':(64,65,'major','bell','felt',[5,3,0,4,1,5,3,0,3,4,5,2,1,4,5,0],
   [[(0,5),(2.5,2)],[(0,3),(1,4),(2,5)],[(0,7),(2,4)],[(1,6),(2,4)],[(0,3),(1.5,5),(2,8)],[(0,7),(2,5),(3,4)],[(0,3),(2,2)],[(0,0)]]),
 'night':(60,57,'minor','felt','chime',[0,5,2,6,3,5,6,0,0,2,5,3,0,4,6,0],
   [[(0,7),(2.5,4)],[(0,5),(2,2)],[(0,4),(1,5),(2,4)],[],[(0,3),(1,2),(2.5,0)],[(0,2),(1.5,3),(2,5)],[(.5,6),(2,4),(3,3)],[(0,0)]]),
 'cave':(56,50,'dorian','harp','bell',[0,0,3,0,5,4,6,0,0,2,3,0,3,2,6,0],
   [[(0,7),(3,4)],[],[(0,5),(1.5,4),(2,3)],[(2,0)],[(0,5),(1.5,7),(2,5)],[(0,4),(2.5,1)],[(0,3),(2,1)],[(0,0)]]),
 'chase':(128,50,'minor','wood','cel',[0,0,5,6,0,3,6,4,0,0,2,3,5,3,6,0],
   [[(0,0),(.5,0),(1.5,4),(2,2),(3,4)],[(0,7),(1,4),(2,7),(3.5,6)],[(0,5),(1,2),(2,3),(3,5)],[(0,6),(1,3),(2.5,1)],[(0,0),(1.5,7),(2,4),(3,2)],[(0,3),(.5,3),(1.5,7),(2,8),(3,7)],[(0,6),(2,3),(2.5,1),(3.5,-1)],[(0,0),(2.5,4),(3,0)]]),
 'sand':(97,57,'phrygian','lute','flute',[0,1,0,6,3,1,4,0,0,3,2,1,5,1,6,0],
   [[(0,4),(.5,5),(1,4),(2.5,2),(3,0)],[(0,1),(1,3),(2.5,5)],[(0,4),(2,2),(3,0)],[(0,-1),(1.5,3)],[(0,3),(.5,4),(1,3),(2,7)],[(.5,5),(1.5,3),(2,1)],[(0,4),(2,1),(2.5,2),(3,1)],[(0,0)]]),
 'bloom':(77,65,'major','harp','flute',[0,2,3,5,1,3,4,0,5,4,3,0,3,4,1,0],
   [[(0,2),(.5,4),(1.5,5),(2,7)],[(1,6),(2,4),(3,2)],[(.5,3),(1,5),(2,3),(3,0)],[(0,2),(2,5)],[(0,1),(1,3),(2,5),(3,8)],[(0,7),(2,5)],[(0,4),(.5,6),(1,4),(2,1)],[(0,0)]]),
 'sail':(88,59,'dorian','reed','flute',[0,3,2,6,5,3,4,0,2,0,6,3,5,4,6,0],
   [[(0,2),(.67,4),(1.33,5),(2,7),(3.33,8)],[(0,9),(1.33,5),(2,3)],[(.67,4),(1.33,2),(2,7),(3.33,5)],[(0,4),(2,1)],[(0,5),(.67,7),(1.33,9),(2,10),(3.33,9)],[(0,7),(2,5),(2.67,4),(3.33,3)],[(0,6),(1.33,4),(2,2),(3.33,1)],[(0,0),(3.33,-3)]]),
}
SCALES={'major':[0,2,4,5,7,9,11],'minor':[0,2,3,5,7,8,10],'dorian':[0,2,3,5,7,9,10],'phrygian':[0,1,3,5,7,8,10]}
def music(name):
    tempo,tonic,scale,timbre,answer,prog,motif=TUNES[name]
    beat=60/tempo
    beats=128
    a=np.zeros((round(beat*beats*SR),2),dtype=np.float32)
    def play(src,at,vol,pan=0):
        p=round((at*beat+rng.uniform(-.012,.012))*SR)%len(a)
        n=min(len(src),len(a)-p)
        stereo=src[:,None] * np.array([np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)],np.float32)*vol*rng.uniform(.92,1.06)
        a[p:p+n]+=stereo[:n]
        a[:len(src)-n]+=stereo[n:]
    def sound(inst,at,degree,amp=.5,pan=0,dur=1.5):
        pitch=tonic+SCALES[scale][degree%7]+12*(degree//7)
        play(note(inst,pitch,round(dur*beat,2) if inst in ('bow','flute','reed','cel') else 2),at,amp,pan)
    dark=name in ('night','cave')
    fast=name=='chase'
    wood=thud(.36,170,74,.002,.077,.093)
    shoe=rustle(.16,1200,5100,.006,.031)
    frame=thud(.51,190,89,.0018,.075,.29,250,3300)
    rattle=rustle(.26,1600,7600,.012,.049,.28)
    for bar in range(32):
        pos=4*bar
        key=prog[bar%len(prog)]
        part=bar//8
        # soft bass, lower string or breath chords in two voices
        base=key-14 if key>2 and tonic>55 else key-7
        sound('bass',pos,base,.5 if dark else .64,0)
        if not dark and (bar%2==0 or part in (1,2)):
            sound('bass',pos+2.03,base+4,.34,0)
        if dark or part in [1,2] or (bar%4==3 and not fast):
            sound('bow',pos,base,.165 if dark else .128,-.24,3.7)
            sound('bow',pos+.042,base+4,.099,.28,3.58)
            if (part==2 or fast) and bar%4!=3:sound('bow',pos+.132,base+9,.101,.09,3.5)
        # Alternating arpeggio patterns with deliberate spaces
        chord=key-7 if key>=4 else key
        form=[(0,0),(.55,4),(1,7),(1.54,9),(2.03,4),(2.55,7),(3,2),(3.54,4)]
        if dark:form=[(0,0),(.54,4),(1.56,9),(3.05,7)] if bar%2==0 else [(1,2),(2.55,4)]
        if name=='snow':form=[(0,0),(.52,4),(1,7),(2.5,9),(3,4)]
        if name=='sand':form=[(0,0),(.5,7),(1.52,4),(2,7),(2.5,2),(3.48,4)]
        if name=='sail':form=[(0,0),(.667,4),(1.333,7),(2,9),(2.666,4),(3.333,7)]
        if name=='cover' and part==0:form=[(0,0),(.57,4),(1,7),(2,2),(3.08,4)]
        if part==3 and bar%4>=2:form=form[::2]
        for i,(offset,v) in enumerate(form):
            if not fast and bar%4 in [1,3] and i==4:continue
            inst='felt' if name=='snow' else ('lute' if name in ('day','chase','sand') else 'harp')
            sound(inst,pos+offset,chord+v-7 if tonic>=60 else chord+v,.22+(.061 if i%3==0 else 0),(-.34 if i%2 else .26))
        # Recapitulation moves between registers and lead instruments
        line=motif[bar%8]
        if part in [1,3] and bar%8 not in (6,7):
            line=[(0,key+2),(1.5,key+4),(2,key+7),(3,key+4)] if bar%2==0 else [(0,key+4),(2,key+2)]
            if bar%4 in (1,2):line=line[:-1]
        if part==3 and bar%8 in (4,5):line=[]
        for i,(off,deg) in enumerate(line):
            rest=(line[i+1][0]-off) if i+1<len(line) else (4-off)
            inst=answer if part==1 or (part==2 and bar%4 in (2,3)) else timbre
            vol=(.59 if inst not in ('flute','cel','reed') else .368) if not dark else .45
            if inst=='chime':deg+=7
            if inst in ('flute','reed') and deg<2:deg+=7
            if inst=='bell' and tonic<60:deg+=7
            if part==1 and deg>10 and tonic>60:deg-=7
            sound(inst,pos+off,deg,vol*(.87 if i%3 else 1),.098,max(.34,min(rest*.84,2.12)))
            if part==2 and i==0:sound('felt',pos+off+.032,deg-7,.263,-.08)
        if part==2 and bar%2==1 and not fast:
            sound('chime',pos+3.5,key+9,.145,-.47)
        if name=='sail' and part<3:
            for z in [0,2.0]:play(frame,pos+z,.143)
            for z in [.66,1.33,2.66,3.33]:play(rattle,pos+z,.049,-.22)
        if fast or name=='sand':
            for z in [0,1.5,2,3.5]:
                play(wood,pos+z,.53 if fast else .25)
                if fast:sound('cel',pos+z,base,.29,-.15,.32)
            for z in [1,3.04]:play(frame,pos+z,.32 if fast else .15,.18)
            for z in [.5,1.5,2.5,3.5]:play(rattle,pos+z,.108 if fast else .061,-.3)
        elif name in ('day','cover','bloom') and part in (1,2):
            for z in [0,2.04]:play(wood,pos+z,.136)
            for z in [1.54,3.54]:play(shoe,pos+z,.038,-.28)
    return room(a,.28 if dark else .214)


def scores():
    global rng
    for index,name in enumerate(TUNES):
        if len(sys.argv)>2 and name not in sys.argv[2:]:continue
        rng=np.random.default_rng(781+index)
        note.cache_clear()
        ogg(name,music(name),-20.5 if name in ('cave','night') else -19.7)

if __name__=='__main__' and sys.argv[1:2]==['music']:
    scores()


def chirp(d,start,end,vol=1,ripple=0,kind='bird'):
    t=time(d)
    f=start+(end-start)*t/d+ripple*sine(t*(23 if kind=='bird' else 6.2))
    phase=np.cumsum(f.astype(np.float64))/SR
    v=sine(phase)
    if kind=='howl':
        v+=.57*sine(phase*2)+.27*sine(phase*3)+.081*sine(phase*5)
    elif kind=='growl':
        v=.76*v+.79*sine(phase*2.01)+.49*sine(phase*2.98)+.225*sine(phase*5.01)
        v*=1+.47*sine(31.8*t)
        v+=noise(t,140,980)*.26
    else:v+=.17*sine(phase*2)
    return (v*(np.maximum(0,np.sin(t*np.pi/d))**.8)*vol).astype(np.float32)

def landscape(name,d=19.0):
    def side():
        t=time(d)
        if name=='breeze':
            mix=noise(t,112,970,.74)*(.56+.22*sine(t*(3/d))+.108*sine(t*(7/d)))
            mix+=noise(t,560,4400,.795)*(.15+.062*sine(t*(5/d)))
            for _ in range(22):
                add(mix,rustle(1.32,1600,4700,.22,.23),rng.uniform(.3,d-1.32),rng.uniform(.037,.21))
            return mix
        if name=='rainbed':
            mix=noise(t,121,5500,.31)*.334+noise(t,520,2050,.77)*.14
            for _ in range(round(d*96)):
                at=rng.uniform(0,d-.068)
                f=rng.uniform(780,5200)
                add(mix,thud(.065,f,f*1.28,.001,rng.uniform(.004,.009),.98),at,rng.uniform(.061,.512))
                if rng.random()<.06:
                    add(mix,thud(.084,f*.35,f*.72,.001,.012,.45),at,.38)
            return mix
        if name=='brook':
            mix=noise(t,259,4300,.39)*.46+noise(t,160,1180,.51)*.36
            for _ in range(round(d*51)):
                at=rng.uniform(0,d-.14)
                f=rng.uniform(300,1630)
                add(mix,thud(.14,f,f*rng.uniform(1.11,2.05),.008,.021,.2),at,rng.uniform(.3,1.026))
            return mix*(.95+.084*sine(t*(9/d)))
        if name=='surf':
            # The swells share a clock, with small independent left and right lags.
            phase=t*(4/d)+rng.uniform(-.031,.031)
            sea=np.maximum(0,.5+.43*sine(phase)+.085*sine(3*phase+.11))**1.6
            mix=noise(t,50,405,.33)*(.16+.6*sea)
            mix+=noise(t,273,1940,.65)*(.15+.85*sea)
            mix+=noise(t,1305,6200,.28)*(.04+.29*np.maximum(.0,sea-.35))
            for _ in range(62):
                at=rng.uniform(.03,d-.7)
                add(mix,rustle(.67,389,2870,.18,.21),at,rng.uniform(.028,.23))
            return mix
        if name=='flames':
            mix=noise(t,147,1050,.54)*.134+noise(t,54,390,.22)*.169
            for _ in range(round(d*9.7)):
                at=rng.uniform(0,d-.134)
                f=rng.uniform(157,1500)
                add(mix,thud(.123,f,f*.41,.00039,.008,1.92),at,rng.uniform(.22,1.052))
            return mix*(.78+.151*sine(t*(13/d)))
    return np.column_stack([side(),side()])

def beds():
    global rng
    for index,name in enumerate(['breeze','rainbed','brook','flames','surf']):
        if len(sys.argv)>2 and name not in sys.argv[2:]:continue
        rng=np.random.default_rng(366+index)
        ogg(name,landscape(name),-24.7 if name=='breeze' else -23.6)

def field_sounds():
    global rng
    note.cache_clear()
    rng=np.random.default_rng(316)
    grain=rustle(.171,1180,4600,.004,.031,.52)
    scrape=rustle(.31,700,5300,.023,.045,.37)
    shoe=thud(.217,152,69,.003,.031,.14,83,470)
    plank=layer((0,1,thud(.33,315,118,.0014,.049,.19)),(.008,.55,thud(.22,516,321,.003,.042,.088)))
    snap=thud(.12,970,339,.0009,.014,1.17,700,4700)
    clang=layer(*[(0,v,thud(.71,f,k=.00089,fall=.092)) for v,f in [(1,984),(.45,2015),(.42,2822),(.26,4821)]])
    chip=layer((0,.4,grain),(.02,.54,snap),(.049,.128,thud(.23,1700,1042,.0006,.021,.16)),(.097,.4,grain))
    wav('step',layer((0,.91,shoe),(.012,.27,grain),(.059,.146,scrape)))
    wav('woodstep',layer((0,.69,shoe),(.016,.55,plank),(.04,.09,grain)))
    wav('tap',layer((0,.89,thud(.14,588,416,.00068,.017,.098)),(.009,.284,thud(.12,914,1220,.001,.025))))
    wav('page',layer((0,.77,scrape),(.072,.54,rustle(.27,540,3910,.031,.053,.51)),(.145,.53,shoe)))
    wav('harvest',layer((0,.62,scrape),(.088,.29,snap),(.135,.47,grain),(.19,.324,note('wood',75))))
    wav('pickup',layer((0,.44,grain),(.011,.68,thud(.162,323,911,.0028,.049)),(.073,.37,note('wood',79))))
    wav('equip',layer((0,.56,grain),(.027,.65,plank),(.089,.235,clang),(.108,.52,snap)))
    wav('deny',layer((0,.58,thud(.2,304,201,.008,.073)),(.105,.69,thud(.29,256,156,.005,.073))))
    wav('chop',layer((0,.42,scrape),(.045,1.41,plank),(.06,.58,snap),(.139,.55,chip)))
    wav('mine',layer((0,.42,plank),(.004,.349,clang),(.016,.44,chip),(.088,.29,chip),(.169,.163,grain)))
    wav('dig',layer((0,.83,shoe),(.057,.32,scrape),(.118,.31,grain),(.119,.237,plank)))
    wav('build',layer((0,1.21,plank),(.07,.37,chip),(.168,.57,thud(.219,431,176,hiss=.42)),(.217,.47,plank),(.333,.69,note('wood',69)),(.422,.58,note('wood',76))))
    wav('craft',layer((0,.57,chip),(.034,.841,plank),(.175,.484,clang),(.232,.45,note('bell',74)),(.313,.39,note('bell',81))))
    wav('break',layer((0,1.25,plank),(.031,.91,snap),(.075,.56,chip),(.087,.421,snap),(.158,.337,chip),(.184,.569,shoe),(.27,.078,grain)))
    wav('coin',layer((0,.45,clang),(.021,.47,thud(.43,1518,1690,.001,.09)),(.102,.58,note('bell',88)),(.143,.46,note('bell',93))))
    for key in ('cook','crackle','ignite','eat','rain','stream','splash'):
        length={'cook':.65,'crackle':.72,'ignite':.81,'eat':.48,'rain':1.36,'stream':1.12,'splash':.61}[key]
        water=key in ('stream','splash','rain','cook')
        out=rustle(length,290,4800,.066 if key!='eat' else .007,length*.36,.45)*.28
        for _ in range(32):
            when=rng.random()*length*.9
            f=rng.uniform(320,2600)
            add(out,thud(.077,f,f*(1.65 if water else .42),.001,.014 if water else .009,.55 if water else 2.2),when,.46*(1-when/length))
        if key=='splash':add(out,thud(.31,180,315,.012,.084,.49),.003,.785)
        if key=='eat':add(out,chip,.2,.58)
        if key=='ignite':add(out,plank,.001,.467)
        wav(key,out)
    wav('dash',rustle(.371,99,1890,.078,.066,.84))
    wav('swing',layer((0,1,rustle(.29,210,2110,.043,.053,.47)),(.038,.4,chirp(.16,628,162))))
    wav('arrow',layer((0,.76,snap),(.012,.52,chirp(.117,381,179)),(.022,.35,rustle(.313,1000,4100,.02,.063))))
    wav('hurt_mob',layer((0,.65,shoe),(.016,.59,snap),(.022,.68,thud(.239,220,89,.0016,.068,.22))))
    wav('pain',layer((0,.58,grain),(.01,1.12,thud(.38,166,51,.002,.129,.145)),(.054,.41,chirp(.225,251,153,.98,8,'howl'))))
    wav('impact',layer((0,1.4,thud(.6,231,56,.003,.129,.269)),(.08,.51,chip),(.067,.38,rustle(.568,71,420,.019,.16))))
    wav('bird',layer((0,1,chirp(.144,2160,3150,1,111)),(.157,.77,chirp(.096,2770,2550)),(.294,.65,chirp(.211,2900,1830,1,172)),(.78,.34,chirp(.108,1750,2430))))
    wav('owl',layer((0,.87,chirp(.366,412,352,1,9)),(.56,.62,chirp(.187,410,394)),(.87,.91,chirp(.48,413,308,1,11))))
    wav('cluck',layer((0,.72,chirp(.13,445,319,.8,23,'howl')),(.154,.67,chirp(.108,428,317,1,15,'howl')),(.286,.78,chirp(.247,574,311,1,33,'howl'))))
    wav('sheep',layer((0,.54,chirp(.642,314,227,1,26,'howl')),(.007,.12,chirp(.547,881,671,.84,73,'howl'))))
    wav('dog',layer((0,.65,chirp(.143,328,149,.77,19,'growl')),(.22,.68,chirp(.169,302,145,.9,35,'growl'))))
    wav('growl',chirp(.65,86,67,1,7,'growl'))
    wav('roar',room(layer((0,.78,chirp(.85,107,65,1,9,'growl')),(.064,.36,chirp(.62,146,81,1,9,'growl'))),.28))
    wav('howl',room(layer((0,1,chirp(1.84,498,316,1,4,'howl')),(.748,.37,chirp(1.604,363,221,1,6,'howl'))),.36))
    wav('whisper',layer((0,1,rustle(1.75,560,2930,.26,.32,.78)),(.196,.47,chirp(1.22,195,73))))
    wav('wind',layer((0,1,rustle(1.92,178,810,.31,.39,.6)),(.135,.497,chirp(1.45,313,237,1,1))))
    wav('thunder',layer((0,.34,rustle(.38,250,3900,.0016,.071)),(.025,1,rustle(1.5,36,312,.022,.3,.78)),(.27,.74,rustle(2.053,34,162,.041,.429,.89)),(.766,.56,rustle(1.68,49,193,.131,.33,.55))))
    wav('heal',melody_fx([(0,74,1),(.098,78,.67),(.228,81,.59)]))
    wav('magic',melody_fx([(0,76,1),(.046,83,.66),(.097,90,.45),(.132,95,.25)],'harp'))
    wav('achieve',melody_fx([(0,69,.44),(.12,74,.62),(.235,78,.53),(.397,81,.51),(.53,86,.32)]))
    wav('dusk',melody_fx([(0,62,1),(.48,69,.77),(.887,65,.72)],'lute'))
    wav('night',melody_fx([(0,53,.71),(.53,60,.68),(1.12,58,.65)],'chime'))
    wav('dawn',melody_fx([(0,62,.7),(.195,66,.71),(.37,69,.61),(.624,76,.65),(.981,74,.55)]))
    wav('death',melody_fx([(0,62,.81),(.28,60,.65),(.60,57,.71),(1.09,50,.76),(1.32,53,.55),(1.5,57,.5)],'felt'))
    wav('ending',melody_fx([(0,50,.75),(.088,57,.54),(.33,62,.48),(.62,66,.73),(.93,69,.65),(1.26,71,.62),(1.635,74,.57),(1.97,73,.65),(2.31,69,.68),(2.713,66,.6),(3.05,62,.46),(3.66,50,.6),(3.72,57,.46),(3.85,62,.48),(4.13,66,.61),(4.49,74,.5)],'harp'))
    print('One-shots:',len(list(FOLEY.glob('*.wav'))))

if __name__=='__main__':
    if len(sys.argv)<2:scores()
    if len(sys.argv)<2 or sys.argv[1]=='beds':beds()
    if len(sys.argv)<2 or sys.argv[1]=='fx':field_sounds()
