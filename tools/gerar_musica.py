"""
Música de fundo: piano gospel (composições originais, sem direitos de autor).

  music_menu.wav    balada de adoração ao piano com cordas (menu e história)
  music_level1.wav  gospel animado com swing e palmas (Construção e Floresta)
  music_level2.wav  louvor calmo com arpejos (Dentro da Arca)

Tudo é sintetizado aqui (piano, órgão de igreja, palmas) com numpy, com
reverberação de sala, e cada faixa dá a volta sem cortes (loop).

Uso:  python tools/gerar_musica.py
"""
import os
import wave

import numpy as np

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
rng = np.random.default_rng(7)

NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUAL = {
    "": [0, 4, 7], "add9": [0, 4, 7, 14], "maj7": [0, 4, 7, 11], "maj9": [0, 4, 7, 11, 14],
    "7": [0, 4, 7, 10], "9": [0, 4, 10, 14], "13": [0, 4, 10, 14, 21], "7b9": [0, 4, 10, 13],
    "7sus": [0, 5, 7, 10], "m": [0, 3, 7], "m7": [0, 3, 7, 10], "m9": [0, 3, 10, 14],
    "m6": [0, 3, 7, 9], "dim7": [0, 3, 6, 9],
}


def pc(name):
    v = NOTE[name[0]]
    for ch in name[1:]:
        v += 1 if ch == "#" else -1
    return v % 12


def chord(name):
    """'Bbmaj9/D' -> (raiz, intervalos, baixo)"""
    main, _, bass = name.partition("/")
    n = 2 if len(main) > 1 and main[1] in "#b" else 1
    root = pc(main[:n])
    ivs = QUAL[main[n:]]
    return root, ivs, (pc(bass) if bass else root)


def voicing(name, lo=55, hi=72):
    root, ivs, _ = chord(name)
    tones = [i for i in ivs if i % 12 != 0] if len(ivs) >= 4 else ivs
    notes = []
    for i in tones:
        p = (root + i) % 12
        m = lo + ((p - lo) % 12)
        while m > hi:
            m -= 12
        notes.append(m)
    return sorted(set(notes))


def bass_note(name, lo=36):
    _, _, b = chord(name)
    return lo + ((b - lo) % 12)


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


# ---------------------------------------------------------------- sons
def piano(m, dur, vel):
    f = mtof(m)
    rel = 0.35
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float32) / SR
    out = np.zeros(n, np.float32)
    B = 0.00015
    bright = 1.6 - vel * 0.8
    for k in range(1, 10):
        fk = f * k * np.sqrt(1 + B * k * k)
        if fk > SR * 0.45:
            break
        a = k ** -bright
        d1 = 1.5 + 0.8 * k + f / 350.0
        d2 = 0.28 + 0.1 * k + f / 1400.0
        env = 0.55 * np.exp(-d1 * t) + 0.45 * np.exp(-d2 * t)
        ph = rng.random() * 6.28
        out += a * env * 0.5 * (np.sin(2 * np.pi * fk * t + ph) + np.sin(2 * np.pi * fk * 1.0008 * t + ph + 0.4))
    out *= 1.0 - np.exp(-t / 0.0025)
    off = t > dur
    out[off] *= np.exp(-(t[off] - dur) / 0.09)
    ham = rng.standard_normal(n).astype(np.float32) * np.exp(-t / 0.004) * 0.05
    out += np.convolve(ham, np.ones(4) / 4, "same")
    return out * vel * (1.0 - (m - 60) * 0.006)


def organ(m, dur, vel):
    f = mtof(m)
    n = int((dur + 0.2) * SR)
    t = np.arange(n, dtype=np.float32) / SR
    lfo = 1.0 + 0.12 * np.sin(2 * np.pi * 5.6 * t)
    out = np.zeros(n, np.float32)
    for k, a in [(1, 1.0), (2, 0.55), (3, 0.3), (4, 0.22), (6, 0.08)]:
        out += a * np.sin(2 * np.pi * f * k * t + 0.002 * np.sin(2 * np.pi * 5.6 * t) * k)
    env = np.minimum(1.0, t / 0.08)
    off = t > dur
    env[off] *= np.exp(-(t[off] - dur) / 0.12)
    return out * env * lfo * vel


def pad(m, dur, vel):
    """tapete de cordas suave: 3 vozes desafinadas, entrada e saída lentas"""
    f = mtof(m)
    rel = 1.6
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float32) / SR
    out = np.zeros(n, np.float32)
    for det in (-0.004, 0.0, 0.0045):
        for k in range(1, 7):
            fk = f * k * (1 + det)
            if fk > 4500:
                break
            out += (1.0 / k ** 1.4) * np.sin(2 * np.pi * fk * t + rng.random() * 6.28)
    env = np.minimum(1.0, t / 1.1) ** 2
    off = t > dur
    env[off] *= np.exp(-(t[off] - dur) / 0.6)
    return out * env * vel * (1.0 + 0.04 * np.sin(2 * np.pi * 0.25 * t))


def clap(vel):
    n = int(0.25 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    x = np.zeros(n, np.float32)
    for d in (0.0, 0.011, 0.022):
        s = int(d * SR)
        x[s:] += rng.standard_normal(n - s).astype(np.float32) * np.exp(-(t[: n - s]) / (0.012 if d < 0.02 else 0.07))
    x = x - np.convolve(x, np.ones(6) / 6, "same")        # tira os graves
    x = np.convolve(x, np.ones(2) / 2, "same")
    return x * vel * 0.5


def shaker(vel):
    n = int(0.08 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    x = rng.standard_normal(n).astype(np.float32)
    x = x - np.convolve(x, np.ones(3) / 3, "same")
    return x * np.minimum(1.0, t / 0.01) * np.exp(-t / 0.025) * vel * 0.25


# ---------------------------------------------------------------- mistura
class Mix:
    def __init__(self, seconds):
        self.loop = int(seconds * SR)
        self.buf = np.zeros(self.loop + int(4 * SR), np.float32)
        self.dry = np.zeros_like(self.buf)       # palmas: menos reverberação

    def add(self, sig, at, dry=False):
        s = max(0, int(at * SR + rng.normal(0, 0.006) * SR))
        e = min(len(self.buf), s + len(sig))
        (self.dry if dry else self.buf)[s:e] += sig[: e - s]

    def render(self, path, wet=0.28):
        ir_n = int(2.4 * SR)
        t = np.arange(ir_n) / SR
        ir = rng.standard_normal(ir_n) * np.exp(-t * 2.9)
        ir = np.convolve(ir, np.ones(5) / 5, "same")
        for d, g in [(0.013, 0.5), (0.023, 0.4), (0.037, 0.3), (0.051, 0.22)]:
            ir[int(d * SR)] += g * 8
        ir /= np.sqrt((ir ** 2).sum())
        x = self.buf
        size = 1 << int(np.ceil(np.log2(len(x) + ir_n)))
        verb = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[: len(x)]
        y = x * (1 - wet) + verb * wet * 3.0 + self.dry
        # loop sem cortes: a cauda do fim volta ao início
        out = y[: self.loop].copy()
        tail = y[self.loop:]
        out[: len(tail)] += tail
        out = np.tanh(out / (np.abs(out).max() + 1e-9) * 1.25) * 0.88
        w = wave.open(path, "wb")
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((out * 32767).astype(np.int16).tobytes())
        w.close()
        print(os.path.basename(path), "%.1fs" % (self.loop / SR))


def melody(mix, notes, unit, vel=0.8, oct_=0):
    """notes: [(midi ou None, duração em unidades)]"""
    at = 0.0
    for m, d in notes:
        if m is not None:
            dur = d * unit
            v = vel * (0.9 + 0.2 * rng.random())
            # enfeite gospel: nota de passagem meio-tom abaixo nas notas longas
            if d * unit > 0.9 and rng.random() < 0.45:
                mix.add(piano(m - 1 + oct_, 0.07, v * 0.6), at - 0.075)
            mix.add(piano(m + oct_, dur * 1.1, v), at)
            mix.add(piano(m + oct_ - 12, dur * 1.1, v * 0.35), at)   # oitava em baixo (mais cheio)
        at += d * unit
    return at


def N(s):
    """'C5' -> midi"""
    n = 2 if len(s) > 2 else 1
    return 12 * (int(s[n:]) + 1) + pc(s[:n])


def M(seq):
    out = []
    for tok in seq.split():
        name, d = tok.split(":")
        out.append((None if name == "-" else N(name), float(d)))
    return out


# ================================================================ peças
def menu():
    # balada de adoração, Ré maior, 68 bpm. Unidade = colcheia; compasso = 8.
    # Começa só com o piano, entra o tapete de cordas e cresce na 2.ª parte.
    bpm = 68.0
    u = 60.0 / bpm / 2.0
    A = ["D", "A/C#", "Bm7", "Gadd9", "D/F#", "Gmaj7", "A7sus", "A"]
    B = ["Gadd9", "A", "Bm7", "D/F#", "Gmaj7", "A", ("Bm7", "A/C#"), "D"]
    prog = A + B
    mix = Mix(len(prog) * 8 * u)
    pat = [0, 7, 12, 14, 16, 14, 12, 7]
    for b, c in enumerate(prog):
        t0 = b * 8 * u
        halves = c if isinstance(c, tuple) else (c, c)
        grow = 1.0 if b >= 8 else 0.75
        for h, name in enumerate(halves):
            th = t0 + h * 4 * u
            root, ivs, _ = chord(name)
            bn = bass_note(name, 38)
            if h == 0 or isinstance(c, tuple):
                mix.add(piano(bn, (4 if isinstance(c, tuple) else 8) * u, 0.42 * grow), th)
            third = 3 if 3 in ivs else (5 if 5 in ivs else 4)
            base = 50 + ((root - 50) % 12)
            for k in range(4):
                iv = pat[(h * 4 + k) % 8]
                if iv == 16:
                    iv = 12 + third
                mix.add(piano(base + 12 + iv if iv < 12 else base + iv, 1.8 * u, 0.2 * grow), th + k * u)
            if b >= 2:
                pv = 0.022 if b < 8 else 0.034
                for m in voicing(name, 57, 69):
                    mix.add(pad(m, 4 * u, pv), th)
                if b >= 8:
                    mix.add(pad(bn + 12, 4 * u, 0.02), th)
                    mix.add(organ(bn, 4 * u, 0.05), th)
    mel = M("-:64 "
            "D5:3 E5:1 D5:2 B4:2  C#5:3 D5:1 E5:4  F#5:3 E5:1 D5:2 B4:2  A4:4 D5:4 "
            "D5:3 E5:1 F#5:2 G5:2  E5:6 C#5:2  D5:4 E5:4  D5:8")
    melody(mix, mel, u, 0.62, 12)
    mix.render(os.path.join(OUT, "music_menu.wav"), wet=0.36)


def level1():
    # gospel animado com swing, Sol maior. Unidade = 1/3 de tempo; compasso = 12.
    bpm = 104.0
    u = 60.0 / bpm / 3.0
    A = ["G", "C9", "G", "E7", "Am7", "D7", ("G", "E7"), ("Am7", "D7")]
    B = ["C", "C#dim7", "G/D", "E7", "Am7", "D7", ("Bm7", "E7"), ("Am7", "D7")]
    A2 = ["G", "C9", "G", "E7", "Am7", "D7", ("G", "C"), ("G", "D7")]
    prog = A + B + A2
    mix = Mix(len(prog) * 12 * u)
    for b, c in enumerate(prog):
        t0 = b * 12 * u
        halves = c if isinstance(c, tuple) else (c, c)
        for h, name in enumerate(halves):
            th = t0 + h * 6 * u
            bn = bass_note(name)
            # baixo: raiz e quinta, com aproximação em swing
            mix.add(piano(bn, 2.6 * u, 0.6), th)
            mix.add(piano(bn + 7 if bn + 7 < 52 else bn - 5, 2.2 * u, 0.45), th + 3 * u)
            mix.add(piano(bn + 12, 0.8 * u, 0.25), th + 5 * u)
            vo = voicing(name, 57, 74)
            # acordes nos tempos 2 e 4 com o "crush" gospel (3.ª menor -> maior)
            hit = th + 3 * u if h == 0 else th + 3 * u
            root, ivs, _ = chord(name)
            if 4 in ivs:
                m3 = 57 + ((root + 3 - 57) % 12)
                mix.add(piano(m3, 0.05, 0.3), hit - 0.04)
            for m in vo:
                mix.add(piano(m, 1.6 * u, 0.34), hit)
                mix.add(piano(m, 0.9 * u, 0.2), th + 5 * u)   # antecipação em swing
            mix.add(clap(0.75), hit, dry=True)
        for k in range(4):
            mix.add(shaker(0.7 if k % 2 else 0.45), t0 + k * 3 * u, dry=True)
            mix.add(shaker(0.35), t0 + k * 3 * u + 2 * u, dry=True)
        for m in voicing(halves[0], 55, 67):
            mix.add(organ(m, 12 * u, 0.03), t0)
    a = ("B4:3 D5:2 E5:1 D5:3 B4:3  C5:3 E5:2 G5:1 E5:6  D5:3 B4:2 A4:1 G4:6  G#4:3 B4:2 D5:1 E5:6 "
         "C5:3 E5:2 C5:1 A4:3 G4:3  F#4:3 A4:2 C5:1 D5:6  B4:3 G4:3 G#4:3 B4:3  A4:6 C5:3 F#4:3 ")
    b = ("E5:3 G5:3 E5:2 D5:1 C5:3  E5:6 Bb4:3 C#5:3  D5:9 B4:3  B4:3 G#4:3 B4:2 D5:1 E5:3 "
         "C5:3 A4:3 E5:6  D5:3 C5:3 A4:3 F#4:3  D5:3 B4:3 G#4:3 B4:3  A4:6 F#4:6 ")
    a2 = ("B4:3 D5:2 E5:1 D5:3 B4:3  C5:3 E5:2 G5:1 E5:6  D5:3 B4:2 A4:1 G4:6  G#4:3 B4:2 D5:1 E5:6 "
          "C5:3 E5:2 C5:1 A4:3 G4:3  F#4:3 A4:2 C5:1 D5:6  B4:3 D5:3 E5:3 C5:3  G4:9 -:3")
    melody(mix, M(a + b + a2), u, 0.8, 0)
    mix.render(os.path.join(OUT, "music_level1.wav"), wet=0.2)


def level2():
    # louvor calmo, Ré maior, colcheias. Unidade = colcheia; compasso = 8.
    bpm = 80.0
    u = 60.0 / bpm / 2.0
    prog = ["D", "A/C#", "Bm7", "Gmaj7", "Em7", ("A7sus", "A7"), ("D/F#", "G"), "A7sus"] * 2
    mix = Mix(len(prog) * 8 * u)
    pat = [0, 7, 12, 14, 16, 14, 12, 7]       # arpejo: raiz-5-8-9-10-9-8-5
    for b, c in enumerate(prog):
        t0 = b * 8 * u
        halves = c if isinstance(c, tuple) else (c, c)
        for h, name in enumerate(halves):
            th = t0 + h * 4 * u
            bn = bass_note(name, 38)
            mix.add(piano(bn, 4 * u, 0.5), th)
            if h == 0 and not isinstance(c, tuple):
                mix.add(piano(bn + 12, 4 * u, 0.22), th + 4 * u)
            root, ivs, _ = chord(name)
            third = 3 if 3 in ivs else (5 if 5 in ivs else 4)
            base = 50 + ((root - 50) % 12)
            for k in range(4):
                iv = pat[(h * 4 + k) % 8]
                if iv == 16:
                    iv = 12 + third
                mix.add(piano(base + iv, 1.5 * u, 0.26), th + k * u)
            for m in voicing(name, 57, 71):
                mix.add(organ(m, 4 * u, 0.04), th)
        if b >= 8 and b < 15:
            mix.add(clap(0.35), t0 + 2 * u, dry=True)
            mix.add(clap(0.35), t0 + 6 * u, dry=True)
    mel = M("F#5:3 E5:1 D5:2 A4:2  E5:4 C#5:2 A4:2  D5:3 C#5:1 B4:4  B4:2 D5:2 F#5:4 "
            "G5:3 F#5:1 E5:2 D5:2  D5:4 C#5:4  A4:2 D5:2 B4:2 D5:2  E5:8 "
            "A5:3 F#5:1 E5:2 D5:2  E5:3 D5:1 C#5:4  D5:2 F#5:2 A5:4  F#5:4 D5:4 "
            "E5:3 F#5:1 G5:4  E5:2 C#5:2 A4:4  A4:2 F#5:2 G5:2 F#5:2  E5:4 D5:4")
    melody(mix, mel, u, 0.72, 0)
    mix.render(os.path.join(OUT, "music_level2.wav"), wet=0.3)


if __name__ == "__main__":
    menu()
    level1()
    level2()
