"""Genera los efectos de sonido y la música de ECLOSIÓN en assets/audio/ (WAV mono 16 bits).

Todo es sintetizado por código (sin muestras externas), así que no hay problemas de licencia.
Para reemplazar un sonido por uno propio, basta con poner otro .wav (u .ogg) con el mismo nombre
y ajustar la extensión en scripts/ui/sfx.gd.

Uso:  python tools/gen_audio.py
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
TAU = 2 * math.pi
rnd = random.Random(7)


def note(n):
    """Frecuencia de una nota MIDI."""
    return 440.0 * 2 ** ((n - 69) / 12)


def buf(sec):
    return [0.0] * int(sec * SR)


def add(dst, src, at=0.0, gain=1.0, wrap=False):
    i0 = int(at * SR)
    L = len(dst)
    for i, v in enumerate(src):
        j = i0 + i
        if j >= L:
            if not wrap:
                break
            j %= L
        dst[j] += v * gain


def env(n, a, d, s=0.0, r=0.0, curve=3.0):
    """Envolvente ataque/decaimiento exponencial de n muestras (a, d, r en segundos)."""
    out = []
    A, D = max(1, int(a * SR)), max(1, int(d * SR))
    for i in range(n):
        if i < A:
            out.append(i / A)
        else:
            t = (i - A) / D
            out.append(s + (1 - s) * math.exp(-curve * t))
    if r > 0:
        R = int(r * SR)
        for i in range(max(0, n - R), n):
            out[i] *= (n - i) / R
    return out


def tone(f, sec, kind="sine", a=0.005, d=0.3, s=0.0, r=0.05, vib=0.0, glide=0.0, curve=3.0):
    n = int(sec * SR)
    e = env(n, a, d, s, r, curve)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        fr = f * (1 + glide * t / sec) * (1 + vib * math.sin(TAU * 5.5 * t))
        ph += TAU * fr / SR
        if kind == "sine":
            v = math.sin(ph)
        elif kind == "tri":
            v = 2 / math.pi * math.asin(math.sin(ph))
        elif kind == "saw":
            v = ((ph / TAU) % 1.0) * 2 - 1
        elif kind == "bell":
            v = math.sin(ph) + 0.4 * math.sin(ph * 2.76) * math.exp(-4 * t) + 0.25 * math.sin(ph * 5.4) * math.exp(-8 * t)
        else:
            v = math.sin(ph)
        out.append(v * e[i])
    return out


def noise(sec, a=0.002, d=0.2, s=0.0, r=0.02, lp=0.5, hp=0.0, curve=3.0):
    """Ruido filtrado: lp/hp son coeficientes de filtro de un polo (0..1)."""
    n = int(sec * SR)
    e = env(n, a, d, s, r, curve)
    out = []
    y = 0.0
    prev = 0.0
    for i in range(n):
        x = rnd.uniform(-1, 1)
        y += lp * (x - y)
        v = y - hp * prev
        prev = y
        out.append(v * e[i])
    return out


def sweep_noise(sec, lp0, lp1, a=0.01, d=0.3, curve=3.0):
    n = int(sec * SR)
    e = env(n, a, d, 0.0, 0.03, curve)
    out = []
    y = 0.0
    for i in range(n):
        k = lp0 + (lp1 - lp0) * i / n
        y += k * (rnd.uniform(-1, 1) - y)
        out.append(y * e[i])
    return out


def pluck(f, sec, damp=0.996, bright=0.5):
    """Cuerda pulsada (Karplus-Strong): arpa / laúd."""
    n = int(sec * SR)
    p = max(2, int(SR / f))
    line = [rnd.uniform(-1, 1) for _ in range(p)]
    # suaviza el ruido inicial: menos brillante = más cálido
    for _ in range(int((1 - bright) * 4)):
        line = [(line[i] + line[i - 1]) / 2 for i in range(p)]
    out = []
    for i in range(n):
        j = i % p
        v = line[j]
        line[j] = damp * 0.5 * (v + line[j - 1])
        out.append(v)
    e = env(n, 0.002, sec, 0, 0.05, 1.0)
    return [o * x for o, x in zip(out, e)]


def lowpass(x, k):
    y = 0.0
    out = []
    for v in x:
        y += k * (v - y)
        out.append(y)
    return out


def reverb(x, mix=0.3, wrap=False, taps=((0.031, 0.5), (0.047, 0.42), (0.067, 0.36), (0.089, 0.3), (0.113, 0.25), (0.149, 0.2))):
    """Reverberación sencilla con ecos realimentados (comb filters en paralelo)."""
    L = len(x)
    out = list(x)
    for dt, g in taps:
        d = int(dt * SR)
        fb = 0.72
        c = [0.0] * L
        for i in range(L):
            j = i - d
            prev = c[j] if (j >= 0 or wrap) else 0.0
            c[i] = x[i] + prev * fb
        for i in range(L):
            out[i] += c[i] * g * mix * 0.35
    return out


def normalize(x, peak=0.85):
    m = max(1e-9, max(abs(v) for v in x))
    return [v * peak / m for v in x]


def fade(x, a=0.0, r=0.0):
    n = len(x)
    A, R = int(a * SR), int(r * SR)
    for i in range(min(A, n)):
        x[i] *= i / A
    for i in range(min(R, n)):
        x[n - 1 - i] *= i / R
    return x


def save(name, x, peak=0.85):
    os.makedirs(OUT, exist_ok=True)
    x = normalize(x, peak)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in x))
    print("  ", name, "%.2fs" % (len(x) / SR))


# ---------------------------------------------------------------- efectos
def sfx():
    # clic de interfaz: toque de madera
    x = buf(0.12)
    add(x, tone(1400, 0.08, "sine", 0.001, 0.03))
    add(x, noise(0.05, 0.001, 0.015, lp=0.6), gain=0.4)
    save("clic", x, 0.5)

    # carta: deslizar (robar, pasar por encima)
    x = sweep_noise(0.28, 0.08, 0.5, 0.05, 0.12, 2.0)
    save("carta", fade(x, 0, 0.05), 0.45)

    # poner huevo / carta en la mesa: golpe sordo
    x = buf(0.45)
    add(x, tone(95, 0.4, "sine", 0.002, 0.12, glide=-0.35))
    add(x, noise(0.12, 0.001, 0.04, lp=0.25), gain=0.6)
    add(x, tone(320, 0.2, "tri", 0.001, 0.05), gain=0.2)
    save("poner", reverb(x, 0.25), 0.8)

    # grieta: crujido
    x = buf(0.5)
    for i in range(7):
        t = i * 0.045 + rnd.uniform(0, 0.02)
        add(x, noise(0.05, 0.0005, 0.012, lp=0.9, hp=0.6), at=t, gain=1.0 - i * 0.1)
    add(x, tone(180, 0.3, "sine", 0.001, 0.1), gain=0.3)
    save("grieta", reverb(x, 0.3), 0.7)

    # eclosión: estallido + campanas ascendentes
    x = buf(2.2)
    add(x, noise(0.5, 0.001, 0.12, lp=0.5), gain=0.9)
    add(x, tone(70, 0.8, "sine", 0.002, 0.35, glide=-0.4), gain=1.0)
    for i, n in enumerate([69, 72, 76, 81, 84]):
        add(x, tone(note(n), 1.5, "bell", 0.003, 0.8), at=0.08 + i * 0.07, gain=0.32)
    add(x, sweep_noise(1.0, 0.05, 0.6, 0.3, 0.5, 2.0), at=0.0, gain=0.25)
    save("eclosion", fade(reverb(x, 0.6), 0, 0.3), 0.85)

    # eclosión alfa: más grave y épica
    x = buf(3.0)
    add(x, noise(0.6, 0.001, 0.2, lp=0.4), gain=1.0)
    add(x, tone(55, 1.6, "saw", 0.005, 0.8), gain=0.35)
    add(x, lowpass(tone(55, 1.6, "saw", 0.005, 0.8), 0.05), gain=0.8)
    for i, n in enumerate([57, 64, 69, 72, 76, 81, 88]):
        add(x, tone(note(n), 2.0, "bell", 0.003, 1.2), at=0.1 + i * 0.06, gain=0.3)
    save("eclosion_alfa", fade(reverb(x, 0.7), 0, 0.5), 0.9)

    # ataque: zumbido de embestida
    x = sweep_noise(0.32, 0.02, 0.45, 0.15, 0.1, 1.5)
    x = [v * 1.0 for v in x]
    add(x, tone(220, 0.3, "saw", 0.1, 0.1, glide=0.8), gain=0.08)
    save("ataque", fade(x, 0, 0.04), 0.55)

    # golpe: impacto
    x = buf(0.6)
    add(x, tone(120, 0.45, "sine", 0.001, 0.12, glide=-0.5), gain=1.0)
    add(x, noise(0.18, 0.0005, 0.05, lp=0.7), gain=0.9)
    add(x, noise(0.3, 0.001, 0.1, lp=0.12), gain=0.6)
    save("golpe", reverb(x, 0.25), 0.9)

    # daño al jugador: golpe grave + cristal
    x = buf(0.9)
    add(x, tone(60, 0.7, "sine", 0.001, 0.25, glide=-0.4), gain=1.0)
    add(x, noise(0.25, 0.0005, 0.08, lp=0.5), gain=0.8)
    add(x, tone(note(88), 0.5, "bell", 0.001, 0.2), gain=0.12)
    save("dano", reverb(x, 0.35), 0.9)

    # destrucción: ruptura que se apaga
    x = buf(1.0)
    add(x, noise(0.6, 0.001, 0.25, lp=0.35), gain=0.8)
    add(x, tone(200, 0.7, "saw", 0.002, 0.3, glide=-0.8), gain=0.25)
    add(x, tone(90, 0.6, "sine", 0.001, 0.2, glide=-0.5), gain=0.8)
    save("muerte", fade(reverb(x, 0.4), 0, 0.2), 0.85)

    # hechizo: brillo mágico ascendente
    x = buf(1.6)
    for i, n in enumerate([72, 76, 79, 84, 88, 91]):
        add(x, tone(note(n), 0.9, "sine", 0.01, 0.35), at=i * 0.05, gain=0.35)
    add(x, sweep_noise(0.9, 0.05, 0.8, 0.4, 0.3, 2.0), gain=0.25)
    save("hechizo", fade(reverb(x, 0.6), 0, 0.3), 0.75)

    # trampa: acorde disonante oscuro
    x = buf(1.6)
    for n in [45, 51, 58]:
        add(x, tone(note(n), 1.3, "saw", 0.002, 0.7), gain=0.25)
    x = lowpass(x, 0.12)
    add(x, noise(0.15, 0.001, 0.05, lp=0.6), gain=0.6)
    add(x, tone(note(82), 0.8, "bell", 0.001, 0.4), gain=0.2)
    save("trampa", fade(reverb(x, 0.5), 0, 0.3), 0.8)

    # runa puesta: sello grave
    x = buf(0.9)
    add(x, tone(note(50), 0.8, "bell", 0.002, 0.45), gain=0.6)
    add(x, noise(0.08, 0.001, 0.03, lp=0.3), gain=0.4)
    save("runa", reverb(x, 0.5), 0.6)

    # maná / turno: gong suave
    x = buf(2.0)
    add(x, tone(note(45), 1.9, "bell", 0.004, 1.3), gain=0.8)
    add(x, tone(note(57), 1.6, "bell", 0.004, 1.0), gain=0.35)
    save("turno", fade(reverb(x, 0.5), 0, 0.4), 0.7)

    # victoria
    x = buf(3.2)
    for i, (n, d) in enumerate([(67, 0.18), (72, 0.18), (76, 0.18), (79, 0.5), (76, 0.18), (79, 1.6)]):
        at = sum(dd for _, dd in [(67, 0.18), (72, 0.18), (76, 0.18), (79, 0.5), (76, 0.18), (79, 1.6)][:i])
        add(x, tone(note(n), d + 0.6, "tri", 0.01, d + 0.3), at=at, gain=0.4)
        add(x, tone(note(n - 12), d + 0.6, "sine", 0.01, d + 0.3), at=at, gain=0.25)
    for n in [55, 60, 64, 67]:
        add(x, tone(note(n), 1.8, "bell", 0.01, 1.2), at=1.22, gain=0.2)
    save("victoria", fade(reverb(x, 0.5), 0, 0.5), 0.85)

    # derrota
    x = buf(3.0)
    for i, n in enumerate([64, 62, 60, 57]):
        add(x, tone(note(n), 1.2, "tri", 0.02, 0.8), at=i * 0.45, gain=0.35)
        add(x, tone(note(n - 12), 1.2, "sine", 0.02, 0.8), at=i * 0.45, gain=0.25)
    save("derrota", fade(reverb(x, 0.6), 0, 0.6), 0.8)

    # huevo del gacha abriéndose (pantalla de huevos)
    x = buf(1.4)
    for i in range(4):
        add(x, noise(0.05, 0.0005, 0.015, lp=0.9, hp=0.6), at=i * 0.11, gain=0.8)
    for i, n in enumerate([76, 79, 83, 88]):
        add(x, tone(note(n), 0.8, "bell", 0.002, 0.4), at=0.45 + i * 0.06, gain=0.3)
    save("gacha", fade(reverb(x, 0.5), 0, 0.3), 0.8)


# ---------------------------------------------------------------- música
def pad(freqs, sec, gain=1.0):
    """Acorde suave con detune lento (sonido de cuerdas/coro)."""
    n = int(sec * SR)
    out = [0.0] * n
    for f in freqs:
        for det in (-0.004, 0.004):
            ph = rnd.uniform(0, TAU)
            ff = f * (1 + det)
            for i in range(n):
                ph += TAU * ff / SR
                out[i] += (math.sin(ph) + 0.25 * math.sin(2 * ph)) * 0.5
    a = int(sec * 0.35 * SR)
    for i in range(n):
        e = min(1.0, i / a, (n - i) / a)
        out[i] *= e * e * gain / len(freqs)
    return out


def music(name, bpm, prog, bass_oct, arp_pattern, drums, mood_gain=1.0, bars_per_chord=1, reps=2):
    beat = 60.0 / bpm
    bar = beat * 4
    seg = bar * bars_per_chord
    total = seg * len(prog) * reps
    x = buf(total)
    t = 0.0
    for r in range(reps):
        for ch in prog:
            # pad (se superpone un poco con el siguiente acorde: wrap para que el bucle sea perfecto)
            p = pad([note(n) for n in ch], seg * 1.25, 0.55 * mood_gain)
            add(x, p, at=t - seg * 0.12 if t > 0 else total - seg * 0.12, wrap=True)
            if t == 0:
                pass
            # bajo
            root = ch[0] - 12 * bass_oct
            for b in range(bars_per_chord):
                add(x, lowpass(tone(note(root), bar * 0.95, "saw", 0.02, bar * 0.6, s=0.3, r=0.2), 0.06), at=t + b * bar, gain=0.5, wrap=True)
            # arpegio de arpa
            steps = int(seg / (beat / 2))
            for s in range(steps):
                pi = arp_pattern[s % len(arp_pattern)]
                if pi is None:
                    continue
                n = ch[pi % len(ch)] + 12 * (pi // len(ch))
                add(x, pluck(note(n + 12), beat * 2.5, 0.997, 0.4), at=t + s * beat / 2, gain=0.22, wrap=True)
            # percusión
            for s in range(int(seg / beat)):
                k = drums[s % len(drums)]
                if k == "K":
                    add(x, tone(55, 0.5, "sine", 0.002, 0.15, glide=-0.5), at=t + s * beat, gain=0.55, wrap=True)
                elif k == "k":
                    add(x, tone(70, 0.35, "sine", 0.002, 0.1, glide=-0.4), at=t + s * beat, gain=0.3, wrap=True)
                elif k == "S":
                    add(x, lowpass(noise(0.2, 0.001, 0.06), 0.4), at=t + s * beat, gain=0.18, wrap=True)
            t += seg
    x = reverb(x, 0.55, wrap=True)
    save(name, x, 0.6)


def main():
    print("Efectos:")
    sfx()
    print("Música (tarda un poco):")
    # menú: misterioso y tranquilo (La menor eólico)
    music("musica_menu", 72,
          [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]],
          1, [0, 1, 2, 3, 2, 1, None, 1], ["K", None, "k", None], 0.9, bars_per_chord=2, reps=1)
    # duelo: más tenso (Re menor con pulso de tambores)
    music("musica_duelo", 96,
          [[50, 53, 57], [46, 50, 53], [48, 52, 55], [45, 49, 52]],
          1, [0, 2, 1, 3, 0, 2, 4, 2], ["K", "S", "k", "S"], 1.0, bars_per_chord=2, reps=1)


if __name__ == "__main__":
    main()
