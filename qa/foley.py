"""Original mono sound design for the ferry, 22.05 kHz, deterministic."""
from array import array
from pathlib import Path
from math import sin, cos, exp, tau
import wave, random
root=Path(__file__).resolve().parents[1]/'art/audio'
random.seed(317)
sr=22050
def track(name,d,fn,loop=False):
    buf=array('f')
    n=int(sr*d)
    bass=mid=last=0
    for i in range(n):
        t=i/sr
        r=random.uniform(-1,1)
        bass+=.018*(r-bass)
        mid+=.29*(r-mid)
        s=fn(t,bass,mid,r-last)
        last=r
        buf.append(s*min(1,t*12,(d-t)*4) if not loop else s)
    gain=27600/max(max(buf),-min(buf))
    with wave.open(str(root/(name+'.wav')),'wb') as w:
        w.setparams((1,2,sr,n,'NONE',''))
        w.writeframes(array('h',(int(v*gain) for v in buf)).tobytes())
def hz(t,f):return sin(tau*t*f)
def brass(t,f):
    vib=.022*sin(t*12)+.018*cos(t*1.8)
    return hz(t+vib*.002,f)+.31*hz(t+vib*.002,2*f)+.18*hz(t+vib*.003,3*f)
def tide(t,b,m,r):
    swell=sin(t*tau/6)
    return b*(.67+.27*swell)+.11*m+.018*r+.018*hz(t,54)+.011*hz(t,54.25)+.015*hz(t,108)
def bell(t,f):
    return sum(sin(t*tau*f*h)*exp(-t*(1.5+i*.68))/(i+1) for i,h in enumerate([1,2.011,2.723,4.32,7.131]))
def song(t,b,m,r):
    y=.085*hz(t,73.5)+.073*hz(t,73.375)+.09*hz(t,55)*cos(t*tau/16)+b*.27
    for i,f in enumerate([294,440,415,220,0,294,330,196,294,440,415,220,293.5,207.65,196,0]):
        if f:
            x=(t-i*1.5)%24
            if x<7:
                y+=.32*bell(x,f)*min(1,x*67)
                y+=.086*brass(x,f/2)*min(1,x*1.2)*exp(-x*.87)
    return y
track("rain",12,tide,True)
track("requiem",24,song,True)
track("horn",6,lambda t,b,m,r: (brass(t,82)+brass(t,121)*.56+b*1.2)*min(1,t*2)*exp(-max(0,t-2.4)*1.4))
track("phone",2.6,lambda t,b,m,r:bell(t%.115,907)*min(1,12*(t%.115))*(1 if t<1 or 1.5<t<2.27 else .025))
track("iron",2.7,lambda t,b,m,r:bell(t,404)+bell(t,405)*.69+m*exp(-t*12))
track("sink",3.8,lambda t,b,m,r: (b*4+.15*m+sin(127*t+19*sin(t*2.2))*.21+.18*hz(t,37))*exp(-t*.7))
track("turn",2.0,lambda t,b,m,r: (b*3+.09*m+sin(810*t-167*t*t)*.12+.23*hz(t,41))*exp(-((t-.98)*3)**2))
track("search",4,lambda t,b,m,r: b+m*.21+.07*r+.06*hz(t,1470)*cos(t*tau/4),True)
track("alarm",2.8,lambda t,b,m,r: bell(t%.4,586)*exp(-t*.45)+m*.23)
track("snap",1.75,lambda t,b,m,r: (b*9+.8*m+.12*r+sin(t*450/(1+5*t))*.8)*exp(-t*4)+.05*hz(t,1688))

