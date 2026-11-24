"""
Gera as vozes da história de abertura (scripts/historia.gd) com a voz
portuguesa do Windows (Microsoft Helia, pt-PT; já vem com o Windows, não
precisa de internet). Cada fala fica em assets/voz/historia_NN.wav.

  Narrador -> voz natural, calma
  Deus     -> voz grave e limpa; o eco (leve) é posto no jogo
  Noé      -> voz simples, um pouco mais grave

Os textos são lidos de SCENES em scripts/historia.gd (não se repetem aqui).
Para trocar por vozes gravadas: grava historia_NN.wav (ou .ogg/.mp3) com
o mesmo número e põe em assets/voz/ – o jogo usa-as automaticamente.

Uso:  python tools/gerar_vozes.py
"""
import os
import re
import subprocess
import tempfile
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "assets", "voz")

# who -> (rate SSML, pitch SSML, fator de reamostragem: <1 = mais grave e mais lento)
# Limpo: o tom desce no próprio motor de voz (o Helia não desce abaixo de ~-50Hz);
# só a voz de Deus é ligeiramente abrandada para ficar mais grossa.
VOICES = {
    "Narrador": ("+0%", "+0Hz", 1.0),
    "Deus": ("+4%", "-50Hz", 0.88),
    "Noé": ("+0%", "-50Hz", 1.0),
}


def scenes():
    src = open(os.path.join(ROOT, "scripts", "historia.gd"), encoding="utf-8").read()
    block = src[src.index("const SCENES := ["):src.index("const AUTO_WAIT")]
    return re.findall(r'\{"who": "([^"]+)", "text": "([^"]+)"', block)


def tts(text, rate, pitch, path):
    ssml = ('<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="pt-PT">'
            f'<prosody rate="{rate}" pitch="{pitch}">{text}</prosody></speak>')
    with tempfile.NamedTemporaryFile("w", suffix=".xml", delete=False, encoding="utf-8") as f:
        f.write(ssml)
        tmp = f.name
    try:
        subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
                        os.path.join(HERE, "tts_windows.ps1"), tmp, path], check=True, capture_output=True)
    finally:
        os.remove(tmp)


def process(path, factor):
    w = wave.open(path)
    sr = w.getframerate()
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768.0
    w.close()
    # tira silêncio no início/fim
    nz = np.nonzero(np.abs(x) > 0.01)[0]
    if nz.size:
        x = x[max(0, nz[0] - int(0.05 * sr)):nz[-1] + int(0.15 * sr)]
    # mais grave: toca mais devagar (desce o tom e as formantes)
    if factor != 1.0:
        n = int(len(x) / factor)
        x = np.interp(np.arange(n) * factor, np.arange(len(x)), x).astype(np.float32)
    # normaliza (sem filtros: a voz fica limpa)
    x = x / max(1e-6, np.abs(x).max()) * 0.89
    x = np.concatenate([np.zeros(int(0.12 * sr)), x, np.zeros(int(0.2 * sr))])
    w = wave.open(path, "wb")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(sr)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    w.close()
    return len(x) / sr


def main():
    os.makedirs(OUT, exist_ok=True)
    for i, (who, text) in enumerate(scenes()):
        rate, pitch, factor = VOICES.get(who, VOICES["Narrador"])
        path = os.path.join(OUT, f"historia_{i:02d}.wav")
        tts(text, rate, pitch, path)
        d = process(path, factor)
        print(f"{i:02d} {who:9s} {d:4.1f}s  {text[:50]}")


if __name__ == "__main__":
    main()
