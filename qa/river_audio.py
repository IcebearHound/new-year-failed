"""Synthesize the three signal chimes and an original music-box coda."""
from math import tau, sin, exp
from array import array
from pathlib import Path
import wave

RATE = 32000
audio = Path(__file__).resolve().parents[1] / "art" / "audio"

def render(name, duration, score):
    buf = [0.] * int(duration * RATE)
    for start, midi, gain in score:
        hz = 440 * 2 ** ((midi - 69) / 12)
        offset = int(start * RATE)
        for i in range(min(len(buf) - offset, RATE * 4)):
            t = i / RATE
            phase = tau * hz * t
            bell = sin(phase) + .4 * sin(phase * 1.002)
            bell += .28 * sin(phase * 2.012) * exp(-t * 3)
            bell += .13 * sin(phase * 4.09) * exp(-t * 8)
            buf[offset+i] += gain * bell * (1 - exp(-t * 290)) * exp(-t * 1.76)
    with wave.open(str(audio / (name + ".wav")), "wb") as f:
        f.setparams((1,2,RATE,len(buf),"NONE","NONE"))
        norm = 23400 / max(map(abs, buf))
        f.writeframes(array('h', (int(v*norm*min(1,(len(buf)-i)/4800)) for i,v in enumerate(buf))).tobytes())

render("buoy", 1.63, [(0,74,1),(.146,62,.17)])
theme = [74,81,78,76,0,69,74,76,78,0,83,81,0,78,76,0,74,69,0,66,0,69,71,0,62]
notes = []
for i,n in enumerate(theme):
    if n:
        notes.extend([(i*.54,n,.61), (i*.54+.31,n,.106)])
for i,n in enumerate([50,47,43,45,47,43,50]):
    notes.extend([(i*2.16,n,.46),(i*2.16+.56,n+7,.21)])
render("last_ferry", 17, notes)
