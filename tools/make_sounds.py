"""Tworzy sounds_v2.zip: wszystkie dźwięki są wyliczone tutaj, bez cudzych nagrań. Uruchom: python3 tools/make_sounds.py"""
import io, wave, zipfile
import numpy as np
SR = 44100
rng = np.random.default_rng(7)
T = lambda s: np.arange(int(SR * s)) / SR

def band(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR)
    f *= 1 / (1 + (lo / np.maximum(q, 1)) ** 4) / (1 + (q / hi) ** 4)
    return np.fft.irfft(f, len(x))

def noise(s, lo, hi):
    x = band(rng.standard_normal(int(SR * s)), lo, hi)
    return x / np.abs(x).max()

def ring(s, freqs, decay, amps=None):
    t = T(s); amps = amps or [1] * len(freqs)
    return sum(a * np.sin(2 * np.pi * f * t + k) * np.exp(-t * decay * (1 + .25 * k)) for k, (f, a) in enumerate(zip(freqs, amps)))

def put(buf, x, at, g=1.0, wrap=False):
    i = int(at * SR)
    if wrap: buf[(i + np.arange(len(x))) % len(buf)] += g * x
    else: n = min(len(x), len(buf) - i); buf[i:i + n] += g * x[:n]

def click(g=1.0, base=2600):
    x = ring(.05, [base, base * 1.53, base * 2.31], 120, [1, .6, .4]); x[:200] += noise(.05, 1500, 9000)[:200] * 1.2
    return g * x

def loop(s): return np.zeros(int(SR * s))

def crossfade(x, s=.12):
    n = int(SR * s); k = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * k ** .5 + x[-n:] * (1 - k) ** .5; return y

out = {}
b = loop(.6)
for k in range(9): put(b, click(.8 + .2 * rng.random(), 2500 + 200 * rng.random()), k * .6 / 9, 1, True)
out['ratchet'] = b
b = loop(.64)
for k in range(16): put(b, click(.9, 1500), k * .04, .8, True); put(b, noise(.03, 200, 2500) * np.exp(-T(.03) * 90), k * .04, .5, True)
out['torque'] = b
b = np.zeros(int(SR * .22)); put(b, click(1, 1900), 0); put(b, click(1.2, 1400), .055); out['click'] = b
b = np.zeros(int(SR * .5)); put(b, noise(.5, 300, 5000) * np.exp(-T(.5) * 14), 0); put(b, ring(.5, [410, 933, 1710], 16), .02, .8); out['strip'] = b
t = T(.55); sq = np.sin(2 * np.pi * (320 * t + 260 * t ** 2)) * np.exp(-((t - .16) / .09) ** 2) * .35
b = noise(.55, 150, 1200) * np.exp(-((t - .2) / .13) ** 2) * .6 + sq; put(b, ring(.2, [180, 420], 25), .33, .9); out['pump'] = b
b = noise(.9, 40, 400) * np.exp(-T(.9) * 9); put(b, ring(.9, [212, 547, 903, 1387, 2210], 7, [1, .8, .6, .4, .25]), 0, .5); put(b, ring(.4, [260, 700, 1200], 14), .16, .3); out['off'] = b
b = noise(.6, 30, 260) * np.exp(-T(.6) * 14) * 1.3; put(b, ring(.5, [150, 330, 610], 15), .01, .6); put(b, click(.7, 1700), .13); out['on'] = b
b = noise(.7, 2000, 9000) * np.exp(-T(.7) * 30) * .4; put(b, ring(.7, [2310, 3720, 5190, 7440], 9, [1, .7, .5, .3]), 0, .6); put(b, noise(.5, 60, 500) * np.exp(-T(.5) * 18), .02, .7); out['glass'] = b
x = noise(2.12, 250, 1800) * .5; t = T(2.12)
for k in range(15):
    at = k * .133 + .02 * rng.random(); f0 = 170 + 110 * rng.random(); u = T(.12); put(x, np.sin(2 * np.pi * (f0 * u + 700 * u ** 2)) * np.sin(np.pi * u / .12) ** 2, at, .55)
out['fuel'] = crossfade(x)
x = noise(1.0, 1200, 9000); x *= .55 + .45 * np.abs(np.sin(2 * np.pi * 27 * T(1.0))); out['tape'] = crossfade(x)
x = noise(1.12, 700, 4200) * (.35 + .65 * np.abs(np.sin(2 * np.pi * 3 * T(1.12)))) ; out['cut'] = crossfade(x)
out['hiss'] = crossfade(noise(1.12, 900, 6000) * .8 + noise(1.12, 60, 200) * .4)
# wydech bez tłumika: 8 nierównych wystrzałów na pętlę, głośne i chropowate; gra zmienia wysokość z obrotami
b = loop(.4)
for k in range(8):
    n = int(SR * .09); u = np.arange(n) / SR
    x = band(rng.standard_normal(n), 60, 3200); x = x / np.abs(x).max() * np.exp(-u * 60) + 1.3 * np.sin(2 * np.pi * (95 + 12 * (k % 3)) * u) * np.exp(-u * 34) + .5 * np.sin(2 * np.pi * 233 * u) * np.exp(-u * 50)
    put(b, x, k * .05 + (.004 if k % 2 else 0), .8 + .25 * rng.random(), True)
out['exhaust'] = b
t = T(1.0); out['hum'] = (np.sin(2 * np.pi * 92 * t) + .6 * np.sin(2 * np.pi * 184 * t) + .35 * np.sin(2 * np.pi * 277 * t)) * (.75 + .25 * np.sin(2 * np.pi * 6 * t))
x = noise(1.12, 200, 1500) * .5; out['glue'] = crossfade(x * (.7 + .3 * np.sin(2 * np.pi * 9 * T(1.12))))
x = noise(1.12, 500, 5000); out['rub'] = crossfade(x * (.15 + .85 * np.abs(np.sin(2 * np.pi * 2.5 * T(1.12))) ** 2) * .5)
b = np.zeros(int(SR * .7)); put(b, ring(.6, [880, 1760], 7, [1, .3]), 0, .7); put(b, ring(.5, [1318, 2636], 7, [1, .3]), .13, .7); out['done'] = b
with zipfile.ZipFile('sounds_v2.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for name, x in out.items():
        x = np.tanh(x / np.abs(x).max() * 1.4); x = x / np.abs(x).max() * .8
        if name not in ('ratchet', 'torque', 'fuel', 'tape', 'cut', 'hiss', 'exhaust', 'hum', 'glue', 'rub'): n = 400; x[-n:] *= np.linspace(1, 0, n)
        f = io.BytesIO(); w = wave.open(f, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
        z.writestr(zipfile.ZipInfo(name + '.wav', (2026, 1, 1, 0, 0, 0)), f.getvalue(), zipfile.ZIP_DEFLATED); print(name, round(len(x) / SR, 2), 's')
