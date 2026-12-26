"""Gera as texturas do jogo (nada é baixado). Tons claros: a cor vem do material no Godot.
Uso: python art/gerar_texturas.py"""
import pathlib
import numpy as np
from PIL import Image, ImageFilter

FORA = pathlib.Path(__file__).resolve().parent.parent / "texturas"
N = 128
rng = np.random.default_rng(7)


def ruido(oitavas=(4, 8, 16, 32), pesos=(1, .6, .35, .2)):
    """Ruído suave que se repete sem emenda."""
    out = np.zeros((N, N))
    for o, p in zip(oitavas, pesos):
        g = rng.random((o, o))
        g = np.pad(g, ((0, 1), (0, 1)), mode="wrap")
        x = np.linspace(0, o, N, endpoint=False)
        i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
        a = g[np.ix_(i, i)]; b = g[np.ix_(i, i + 1)]; c = g[np.ix_(i + 1, i)]; d = g[np.ix_(i + 1, i + 1)]
        fx, fy = f[None, :], f[:, None]
        out += p * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
    return (out - out.min()) / (out.max() - out.min())


def salva(nome, v, tom=(1, 1, 1)):
    v = np.clip(v, 0, 1)
    img = np.stack([v * t for t in tom], -1)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype("uint8")).save(FORA / f"{nome}.png")


def blocos(linhas, colunas, junta=3, desloca=True):
    """Pedras assentadas: cada bloco com um tom, borda clara em cima e escura embaixo."""
    v = np.zeros((N, N)); h = N // linhas; w = N // colunas
    for l in range(linhas):
        for c in range(colunas):
            tom = .62 + rng.random() * .22
            x0 = c * w + (w // 2 if desloca and l % 2 else 0)
            ys = np.arange(l * h, (l + 1) * h)
            xs = np.arange(x0, x0 + w) % N
            b = np.full((h, w), tom)
            b[:junta] = b[-junta:] = .22; b[:, :junta] = b[:, -junta:] = .22
            b[junta:junta + 2, junta:-junta] += .16
            b[-junta - 2:-junta, junta:-junta] -= .14
            v[np.ix_(ys, xs)] = b
    return v


y, x = np.mgrid[0:N, 0:N]
r = ruido()
salva("parede", blocos(4, 2) * (.72 + .45 * r), (1, .97, .95))
salva("piso", blocos(2, 2, 2, False) * (.75 + .4 * ruido()) * .95, (1, .98, .96))
salva("rocha", .45 + .5 * ruido((3, 7, 15, 40), (1, .8, .6, .5)))
veio = np.sin((y + 9 * ruido((2, 4), (1, .5))) * 2 * np.pi / 16) * .5 + .5
salva("madeira", (.55 + .3 * veio + .15 * ruido((2, 64), (.4, 1))) * np.where(x % 32 < 2, .45, 1))
salva("metal", .62 + .22 * ruido((2, 4), (1, .6)) + .14 * ruido((64,), (1,)) * (x % 3 == 0))
salva("couro", .5 + .3 * ruido((8, 24, 48), (.5, 1, .8)) + .1 * ((x % 32 < 2) & (y % 8 < 5)))
salva("pele", .8 + .14 * ruido((4, 16, 48), (1, .5, .3)))
fio = ruido((6, 40), (.6, 1)); fio = (fio + np.roll(fio, 3, 0) + np.roll(fio, 6, 0) + np.roll(fio, 9, 0)) / 4
salva("pelo", .35 + .65 * (fio - fio.min()) / np.ptp(fio))
salva("osso", .74 + .24 * ruido((3, 9, 30), (1, .5, .5)) - .25 * (ruido((5, 20), (1, .7)) > .86))
trama = .5 + .25 * np.sin(x * 2 * np.pi / 8) * np.sin(y * 2 * np.pi / 8) + .25
salva("tecido", trama * (.72 + .3 * ruido()))
ex, ey = 16, 16
cx = (x + (y // ey % 2) * ex // 2) % ex - ex / 2; cy = y % ey
d = np.sqrt((cx / (ex / 2)) ** 2 + (cy / ey) ** 2)
salva("escama", np.where(d < 1, .9 - .5 * d ** 3, .3) * (.8 + .25 * ruido()))
g = ruido((4, 9, 18), (1, .7, .4))
salva("gosma", .4 + .4 * g + .35 * (g > .78))
a = ruido((5, 10), (1, .5)); salva("agua", .45 + .5 * (1 - np.abs(a - .5) * 2) ** 5)
cr = ruido((4, 8, 16), (1, .7, .5)); salva("cristal", .5 + .5 * (np.floor(cr * 7) / 7))
# mancha redonda para sombra e brilho (branca com transparência)
dd = np.sqrt((x - 63.5) ** 2 + (y - 63.5) ** 2) / 63.5
al = np.clip(1 - dd, 0, 1) ** 1.4
Image.fromarray(np.dstack([np.full((N, N, 3), 255, "uint8"), (al * 255).astype("uint8")])).save(FORA / "mancha.png")
print(len(list(FORA.glob("*.png"))), "texturas")
