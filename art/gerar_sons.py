"""Gera os efeitos sonoros e as músicas de fundo (nada é baixado). Uso: python art/gerar_sons.py"""
import pathlib
import wave
import numpy as np

FORA = pathlib.Path(__file__).resolve().parent.parent / "sons"
SR = 22050
rng = np.random.default_rng(3)


def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=.005, k=6.): x = np.arange(n) / n; return np.minimum(1, x * n / SR / a) * np.exp(-k * x)
def rui(n): return rng.uniform(-1, 1, n)
def grave(s, f):
    """Passa-baixa simples."""
    a = 1 - np.exp(-2 * np.pi * f / SR); o = np.empty_like(s); y = 0.
    for i, v in enumerate(s): y += a * (v - y); o[i] = y
    return o
def agudo(s, f): return s - grave(s, f)
def tom(d, f0, f1=None, k=6.):
    x = t(d); f = np.linspace(f0, f1 or f0, len(x)); return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(x), k=k)
def salva(nome, s, vol=.8):
    s = s / max(1e-6, np.abs(s).max()) * vol
    with wave.open(str(FORA / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((s * 32767).astype("<i2").tobytes())
def soma(*p):
    o = np.zeros(max(len(x) for x in p))
    for x in p: o[:len(x)] += x
    return o


def sopro(d, f): n = int(SR * d); x = np.linspace(0, 1, n); return agudo(grave(rui(n), f), f * .25) * np.sin(np.pi * x) ** 2
salva("balanco", sopro(.2, 2400), .35)
salva("balanco_pesado", sopro(.34, 1100), .5)
salva("acerto", soma(tom(.16, 170, 60), grave(rui(int(SR * .1)), 2600) * env(int(SR * .1), .001, 7)), .7)
salva("acerto_pesado", soma(tom(.34, 120, 38, 5), grave(rui(int(SR * .2)), 1800) * env(int(SR * .2), .001, 6)), .9)
salva("critico", soma(tom(.3, 140, 45), tom(.3, 1300, 900, 9) * .4), .85)
salva("armadura", soma(tom(.28, 1850, k=8), tom(.28, 2760, k=10) * .6, tom(.2, 610, k=9) * .5), .5)
salva("ferido", soma(tom(.26, 220, 70), grave(rui(int(SR * .2)), 900) * env(int(SR * .2), .001, 5)), .85)
salva("esquiva", sopro(.22, 1500), .35)
salva("perfeita", soma(tom(.4, 990, k=5), np.r_[np.zeros(1500), tom(.34, 1485, k=5)] * .8), .45)
salva("aviso", soma(tom(.3, 330, 392, 3), tom(.3, 660, 784, 4) * .3), .35)
salva("quebra", soma(grave(rui(int(SR * .5)), 1500) * env(int(SR * .5), .001, 5), tom(.4, 90, 40), tom(.2, 2100, k=9) * .3), .9)
salva("postura", soma(tom(.7, 75, 40, 4), tom(.6, 1180, k=5) * .4, tom(.6, 1770, k=6) * .3), .9)
salva("onda", soma(tom(.5, 110, 40, 4), grave(rui(int(SR * .5)), 700) * env(int(SR * .5), .01, 4)), .8)
salva("magia", soma(tom(.45, 440, 880, 4), tom(.45, 660, 1320, 5) * .5), .45)
salva("cura", np.r_[tom(.14, 523, k=3), tom(.14, 659, k=3), tom(.3, 784, k=4)], .4)
salva("rugido", grave(np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(95, 55, int(SR * .9)) * (1 + .15 * grave(rui(int(SR * .9)), 30) * 8)) / SR)) * .6 + rui(int(SR * .9)) * .5, 700) * np.sin(np.pi * np.linspace(0, 1, int(SR * .9))) ** .7, .9)
salva("morte", soma(tom(1.4, 160, 35, 3), grave(rui(int(SR * 1.2)), 500) * env(int(SR * 1.2), .02, 3)), .9)
salva("vitoria", soma(*[np.r_[np.zeros(int(SR * .16 * i)), tom(1.1, f, k=3)] for i, f in enumerate([294, 370, 440, 587])]), .55)
salva("essencia", soma(*[np.r_[np.zeros(int(SR * .1 * i)), tom(.9, f, k=4)] for i, f in enumerate([440, 554, 659, 880, 1109])]), .5)
salva("pedra", tom(.12, 1560, 2100, 6), .3)
salva("passo", grave(rui(int(SR * .07)), 500) * env(int(SR * .07), .002, 6), .25)
salva("clique", tom(.05, 900, 700, 5), .25)
salva("sino", soma(tom(2.2, 262, k=4), tom(2.2, 628, k=5) * .6, tom(1.6, 1105, k=7) * .3), .6)


def musica(nome, dur, notas, base, pulso, vol):
    """Laço: bordão grave, melodia esparsa e, na luta, tambores."""
    x = t(dur); o = np.zeros(len(x))
    for f, v in base:
        f = round(f * dur) / dur            # ciclo inteiro: o laço não estala
        o += v * np.sin(2 * np.pi * f * x) * (1 + .3 * np.sin(2 * np.pi * x * 2 / dur))
    def poe(s, em, v):
        i = (int(em * SR) + np.arange(len(s))) % len(o); np.add.at(o, i, s * v)
    for em, f, d in notas: poe(tom(d, f, k=3.5) + .3 * tom(d, f * 2, k=5), em, .5)
    if pulso:
        n = round(dur / pulso)
        for k in range(n):
            poe(tom(.3, 105, 45, 6), k * dur / n, .9 if k % 4 in (0, 3) else .4)
            if k % 2: poe(agudo(rui(int(SR * .05)), 3000) * env(int(SR * .05), .001, 6), k * dur / n, .15)
    salva(nome, o, vol)


musica("musica_cidade", 16, [(i * 1.0, f, 1.6) for i, f in enumerate([294, 0, 349, 440, 392, 0, 349, 0, 330, 0, 294, 262, 294, 0, 0, 0]) if f], [(73.4, .3), (110, .2)], 0, .3)
musica("musica_labirinto", 16, [(1, 220, 3), (5, 208, 3), (9.5, 165, 4), (13, 175, 3)], [(55, .5), (58.3, .25), (82.4, .15)], 0, .32)
musica("musica_luta", 12, [(i * .75, f, .7) for i, f in enumerate([147, 147, 175, 147, 196, 175, 147, 139, 147, 147, 175, 220, 208, 175, 147, 139])], [(36.7, .4), (73.4, .35)], .375, .42)
print(len(list(FORA.glob("*.wav"))), "sons")
