"""Create original tape mechanism and playback tones using only the standard library."""
import math, wave, random, array
from pathlib import Path
rate = 32000
root = Path(__file__).resolve().parents[1] / "art" / "audio"
rng = random.Random(317)
def write(name, duration, func):
    buf = array.array("h")
    for i in range(int(rate*duration)):
        t = i/rate
        fade = min(1, t*80, (duration-t)*9)
        buf.append(round(math.tanh(func(t)*fade)*23000))
    with wave.open(str(root / (name+".wav")), "wb") as stream:
        stream.setparams((1,2,rate,0,"NONE",""))
        stream.writeframes(buf.tobytes())
def sine(t):
    return math.sin(math.tau*t)
def spool(t):
    whirr = sine(240*t+550*math.log(1+8*t))*.14
    snap = rng.uniform(-1,1)*(.13+.48*math.exp(-34*(t%.31)))
    return (whirr+snap+.55*sine(38*t+8*math.log(1+t)))*math.exp(-1.7*t)
def drone(t):
    return .25*sine(44*t)+.12*sine(44.25*t)+.15*sine(66*t+0.2*sine(.25*t))+.08*sine(130.75*t)+.013*rng.uniform(-1,1)+.10*sine(879*t)*max(0,sine(.125*t))**12
def pulse(t):
    return sum(.64*sine(53*(t-d)+.26*sine(9*(t-d)))*math.exp(-19*(t-d)) for d in [0,.21] if t>d)
write("spool",1.4,spool)
write("transmission",8,drone)
write("pulse",.65,pulse)

