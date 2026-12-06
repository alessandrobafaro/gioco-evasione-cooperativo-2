#!/usr/bin/env python3
"""Suoni sintetizzati da zero per il gioco: i rumori di fondo che nella raccolta di suoni/ non ci sono
(ronzii elettrici, ventole, lavatrici, frigoriferi, la campanella, il brusio della tv, le ruote dei carrelli,
l'acqua del lavandino e della doccia, il ronzio della serratura elettrica, il generatore, il fischietto, la musica
senza parole della radiolina).

Sono nostri (nessuna licenza da rispettare) e sono dichiarati come «generati» in gioco/suoni/CREDITI.md.

Uso, dalla radice del progetto:
    python3 strumenti/suoni_sintesi.py            # scrive gioco/suoni/sintesi/*.ogg
    python3 strumenti/suoni_sintesi.py --elenco   # stampa solo che cosa farebbe
    python3 strumenti/suoni_sintesi.py radio_musica   # solo quelli nominati

Serve numpy e ffmpeg (con libvorbis). Niente scipy: i filtri si fanno nello spettro (FFT), che li rende anche
circolari, così i suoni «a ciclo» si ripetono senza cuciture (tutte le modulazioni hanno un numero intero di
periodi nella durata del ciclo). Il caso parte sempre dallo stesso seme: rilanciato, lo script rifà gli stessi file.
"""
import os
import subprocess
import sys

import numpy as np

SR = 44100
QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, "..", "gioco", "suoni", "sintesi")
caso = np.random.default_rng(20261205)


# ------------------------------------------------------------------------------------------------ strumenti

def tempo(secondi):
    return np.arange(int(SR * secondi)) / SR


def rumore(secondi):
    return caso.standard_normal(int(SR * secondi))


def banda(x, basso, alto, pendenza=0.0):
    """Filtro passa-banda nello spettro (circolare: il ciclo resta senza cuciture). pendenza in dB/ottava sopra
    `basso` (negativa = rumore più scuro)."""
    n = len(x)
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.zeros_like(f)
    dentro = (f >= basso) & (f <= alto)
    g[dentro] = 1.0
    # bordi morbidi di un terzo d'ottava
    for lim, verso in ((basso, -1), (alto, 1)):
        zona = (f > lim * 2 ** (-1 / 3)) & (f < lim * 2 ** (1 / 3))
        d = np.log2(np.maximum(f[zona], 1e-3) / lim) * 3 * verso
        g[zona] = np.maximum(g[zona], np.clip(1 - (d + 1) / 2, 0, 1))
    if pendenza:
        con = f > 0
        g[con] *= (np.maximum(f[con], basso) / basso) ** (pendenza / 6.02)
    return np.fft.irfft(s * g, n)


def normalizza(x, picco_db=-3.0):
    m = np.max(np.abs(x))
    return x if m == 0 else x / m * 10 ** (picco_db / 20)


def sfuma(x, dentro=0.005, fuori=0.05):
    x = x.copy()
    a, b = int(SR * dentro), int(SR * fuori)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def scrivi(nome, x, elenco):
    percorso = os.path.join(USCITA, nome + ".ogg")
    print("%-22s %5.2f s" % (nome, len(x) / SR))
    if elenco:
        return
    os.makedirs(USCITA, exist_ok=True)
    dati = np.clip(x, -1, 1).astype(np.float32).tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", percorso], input=dati, check=True)


def periodico(freq, secondi):
    """La frequenza più vicina che fa un numero intero di periodi nella durata (per i cicli)."""
    return max(1, round(freq * secondi)) / secondi


# ------------------------------------------------------------------------------------------------ i suoni

def ronzio_elettrico():
    """Quadro elettrico, contatori: il ronzio a 100 Hz (doppio della rete) con armoniche e un filo di fruscio."""
    d = 4.0
    t = tempo(d)
    x = sum(a * np.sin(2 * np.pi * 100 * k * t + k) for k, a in ((1, 1.0), (2, 0.5), (3, 0.35), (4, 0.12), (6, 0.08)))
    x += 0.04 * banda(rumore(d), 2000, 8000)
    x *= 1 + 0.08 * np.sin(2 * np.pi * periodico(0.5, d) * t)
    return normalizza(x, -6)


def ventola():
    """Ventilatore o estrattore da soffitto: aria (rumore scuro) con il battito delle pale."""
    d = 4.0
    t = tempo(d)
    aria = banda(rumore(d), 80, 3000, pendenza=-4)
    pale = 1 + 0.25 * np.sin(2 * np.pi * periodico(9.0, d) * t)
    motore = 0.15 * np.sin(2 * np.pi * periodico(50, d) * t)
    return normalizza(aria * pale + motore, -6)


def lavatrice():
    """Lavatrice industriale: motore basso, il cestello che gira e l'acqua che sciaborda a ogni giro."""
    d = 6.0
    t = tempo(d)
    giro = periodico(0.75, d)
    motore = 0.5 * np.sin(2 * np.pi * periodico(70, d) * t) + 0.2 * np.sin(2 * np.pi * periodico(140, d) * t)
    acqua = banda(rumore(d), 150, 2500, pendenza=-3) * (0.6 + 0.4 * np.sin(2 * np.pi * giro * t) ** 2)
    rombo = banda(rumore(d), 30, 160) * 1.5
    return normalizza(motore * (1 + 0.1 * np.sin(2 * np.pi * giro * t)) + acqua + rombo, -6)


def asciugatrice():
    """Asciugatrice: ronzio, aria calda e i panni che ricadono nel cestello a ogni giro (tonfi morbidi)."""
    d = 6.0
    t = tempo(d)
    x = 0.4 * np.sin(2 * np.pi * periodico(55, d) * t) + 0.8 * banda(rumore(d), 100, 2000, pendenza=-5)
    giro = 1.0
    n = int(d / giro)
    for i in range(n):
        inizio = int(SR * (i * giro + 0.3 + caso.uniform(-0.05, 0.05)))
        lung = int(SR * 0.18)
        env = np.exp(-np.linspace(0, 6, lung))
        tonfo = banda(caso.standard_normal(lung), 40, 400) * env * caso.uniform(1.5, 2.5)
        fine = min(len(x), inizio + lung)
        x[inizio:fine] += tonfo[:fine - inizio]
    return normalizza(x, -6)


def frigo():
    """Frigorifero, cella frigorifera, distributori: il compressore basso e un fischio leggero."""
    d = 4.0
    t = tempo(d)
    x = np.sin(2 * np.pi * periodico(50, d) * t) + 0.4 * np.sin(2 * np.pi * periodico(100, d) * t + 1)
    x += 0.05 * np.sin(2 * np.pi * periodico(1800, d) * t)
    x += 0.3 * banda(rumore(d), 40, 400)
    x *= 1 + 0.05 * np.sin(2 * np.pi * periodico(3, d) * t)
    return normalizza(x, -6)


def caldaia():
    """Bruciatore della caldaia: un rombo basso e soffiato."""
    d = 4.0
    t = tempo(d)
    x = banda(rumore(d), 40, 600, pendenza=-6) * (1 + 0.15 * np.sin(2 * np.pi * periodico(6, d) * t))
    x += 0.2 * np.sin(2 * np.pi * periodico(48, d) * t)
    return normalizza(x, -6)


def generatore():
    """Gruppo elettrogeno a gasolio: gli scoppi a ~25 Hz con armoniche e rumore meccanico."""
    d = 4.0
    t = tempo(d)
    f0 = periodico(25, d)
    x = sum((0.9 ** k) * np.sin(2 * np.pi * f0 * k * t + 0.7 * k) for k in range(1, 12))
    x *= 1 + 0.2 * np.sin(2 * np.pi * periodico(12.5, d) * t)
    x += 0.5 * banda(rumore(d), 200, 4000, pendenza=-3)
    return normalizza(x, -5)


def campanella():
    """La campanella elettrica dei cambi d'orario: un martelletto (22 colpi al secondo) su una campana."""
    d = 2.6
    t = tempo(d)
    parziali = ((1.0, 1.0), (2.76, 0.6), (5.4, 0.35), (8.93, 0.2))
    tono = sum(a * np.sin(2 * np.pi * 1180 * r * t) for r, a in parziali)
    colpi = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 22 * t))
    colpi = np.convolve(colpi, np.ones(80) / 80, mode="same")
    inviluppo = np.clip(t / 0.02, 0, 1) * np.clip((2.2 - t) / 0.4, 0, 1)
    x = tono * (0.55 + 0.45 * colpi) * inviluppo
    coda = np.exp(-np.maximum(t - 2.2, 0) * 6) * (t > 2.2)
    x += tono * coda * 0.6
    return sfuma(normalizza(x, -3), 0.002, 0.1)


def tv_brusio():
    """Il brusio di una tv lontana: voci senza parole (rumore in banda vocale a sillabe) e un po' di musica sotto."""
    d = 8.0
    t = tempo(d)
    voce = banda(rumore(d), 250, 3200, pendenza=-3)
    # sillabe: impulsi morbidi a ritmo irregolare, con pause; tutto circolare
    inv = np.zeros_like(t)
    pos = 0.0
    while pos < d - 0.2:
        lung = caso.uniform(0.08, 0.22)
        centro = pos + lung / 2
        dd = np.minimum(np.abs(t - centro), d - np.abs(t - centro))
        inv += np.exp(-(dd / (lung / 2.5)) ** 2) * caso.uniform(0.5, 1.0)
        pos += lung + (caso.uniform(0.3, 0.8) if caso.random() < 0.12 else caso.uniform(0.02, 0.08))
    formante = banda(voce * inv, 300, 2500)
    musica = 0.15 * sum(np.sin(2 * np.pi * periodico(f, d) * t) for f in (220, 277, 330))
    musica *= 0.5 + 0.5 * np.sin(2 * np.pi * periodico(0.5, d) * t)
    return normalizza(formante + musica, -6)


def carrello_ruote():
    """Le ruote di un carrello spinto sul pavimento: rotolio basso con il ticchettio di una ruota storta."""
    d = 3.0
    t = tempo(d)
    x = banda(rumore(d), 60, 1500, pendenza=-4)
    giro = periodico(3.0, d)
    x *= 1 + 0.3 * np.sin(2 * np.pi * giro * t)
    for i in range(int(d * giro)):
        k = int(SR * (i / giro))
        lung = int(SR * 0.02)
        x[k:k + lung] += banda(caso.standard_normal(lung), 800, 5000)[:len(x[k:k + lung])] * 2.5 * np.exp(-np.linspace(0, 5, lung))[:len(x[k:k + lung])]
    return normalizza(x, -6)


def rubinetto():
    """Acqua che scorre in un lavandino."""
    d = 3.0
    t = tempo(d)
    x = banda(rumore(d), 500, 9000, pendenza=-2)
    x *= 1 + 0.2 * banda(rumore(d), 2, 12) / max(1e-9, np.std(banda(rumore(d), 2, 12)))
    return normalizza(x, -6)


def doccia():
    """La doccia: getto largo e scrosci sul pavimento."""
    d = 4.0
    x = banda(rumore(d), 200, 10000, pendenza=-3)
    mod = banda(rumore(d), 3, 30)
    x *= 1 + 0.35 * mod / max(1e-9, np.std(mod))
    return normalizza(x, -6)


def ronzio_serratura():
    """Il ronzio della serratura elettrica che si sblocca (onda quadra smussata a 100 Hz) e lo scatto finale."""
    d = 0.6
    t = tempo(d)
    x = np.tanh(4 * np.sin(2 * np.pi * 100 * t)) * 0.6
    x = banda(x, 90, 4000)
    scatto_k = int(SR * 0.52)
    lung = len(x) - scatto_k
    x[scatto_k:] += banda(caso.standard_normal(lung), 1000, 7000) * np.exp(-np.linspace(0, 8, lung)) * 1.5
    return sfuma(normalizza(x, -3), 0.003, 0.01)


def stacco_corrente():
    """La corrente che salta: uno schiocco, poi il ronzio che cala e si spegne."""
    d = 1.8
    t = tempo(d)
    f = 100 * np.exp(-t * 1.2)
    fase = 2 * np.pi * np.cumsum(f) / SR
    x = (np.sin(fase) + 0.4 * np.sin(2 * fase)) * np.exp(-t * 2.0)
    lung = int(SR * 0.05)
    x[:lung] += banda(caso.standard_normal(lung), 300, 6000) * np.exp(-np.linspace(0, 6, lung)) * 3
    return sfuma(normalizza(x, -3), 0.001, 0.2)


def fischietto():
    """Il fischietto di un agente: un tono acuto con il trillo della pallina."""
    d = 0.7
    t = tempo(d)
    f = 2900 + 180 * np.sin(2 * np.pi * 28 * t)
    fase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(fase) + 0.15 * banda(rumore(d), 2000, 6000)
    x *= np.clip(t / 0.03, 0, 1) * np.clip((d - t) / 0.08, 0, 1)
    return normalizza(x, -4)


def _metti(x, inizio, nota):
    """Somma `nota` a `x` da `inizio` (in campioni), girando in fondo al ciclo: niente cuciture."""
    n = len(x)
    i = np.arange(len(nota)) + inizio
    np.add.at(x, i % n, nota)


def radio_musica():
    """La radiolina della sala comune (src/gioco/distrazioni.gd): musica leggera senza parole, un motivetto fischiato
    da un flauto sopra organetto, basso e spazzole, sentito da un altoparlante piccolo (banda stretta, un po' saturo)
    con un filo di fruscio. Otto battute a 120 al minuto (16 s) che girano senza cuciture. Ha un caso tutto suo: si
    rifà uguale anche da solo (python3 strumenti/suoni_sintesi.py radio_musica)."""
    rng = np.random.default_rng(1966)
    d = 16.0
    x = np.zeros(int(SR * d))
    battito = 0.5
    do = 261.63
    semitono = lambda n: do * 2 ** (n / 12)
    accordi = [(0, 4, 7), (-3, 0, 4), (-7, -3, 0), (-5, -1, 2)] * 2      # do, la-, fa, sol (due volte)

    def tono(f, durata, armoniche, attacco, calo, vibrato=0.0):
        t = tempo(durata)
        fase = 2 * np.pi * f * t + (vibrato * np.sin(2 * np.pi * 5.2 * t) if vibrato else 0)
        s = sum(a * np.sin(k * fase) for k, a in armoniche)
        inv = np.clip(t / attacco, 0, 1) * np.exp(-t * calo)
        return s * inv * np.clip((durata - t) / 0.03, 0, 1)

    for b, acc in enumerate(accordi):
        t0 = b * 4 * battito
        radice = acc[0] if acc[0] >= -5 else acc[0] + 12
        for k in (0, 2):                                    # il basso sull'uno e sul tre
            # un'ottava sopra il basso vero: l'altoparlante piccolo sotto i 280 Hz non suona (resta l'armonica)
            nota = semitono(radice - 12 + (7 if k == 2 else 0))
            _metti(x, int(SR * (t0 + k * battito)), 0.45 * tono(nota, 0.9, ((1, 1.0), (2, 0.6), (3, 0.3)), 0.008, 3.5))
        for k in (1, 3):                                    # l'organetto in levare
            for n in acc:
                _metti(x, int(SR * (t0 + k * battito)), 0.12 * tono(semitono(n), 0.42, ((1, 1.0), (3, 0.3), (5, 0.12)), 0.012, 5.0))
        for k in range(4):                                  # le spazzole
            lung = int(SR * 0.12)
            colpo = banda(rng.standard_normal(lung), 3500, 9000) * np.exp(-np.linspace(0, 7, lung))
            _metti(x, int(SR * (t0 + k * battito)), (0.05 if k % 2 else 0.08) * colpo)
    # il motivetto: note della scala pentatonica, quelle dell'accordo sui tempi forti, a passi piccoli
    scala = [0, 2, 4, 7, 9, 12, 14, 16]
    pos = 0.0
    i = 2
    while pos < d - 0.01:
        b = int(pos // (4 * battito))
        forte = abs((pos / battito) % 2) < 1e-6
        if forte:
            vicine = [k for k, s in enumerate(scala) if (s % 12) in [(n % 12) for n in accordi[b % len(accordi)]]]
            i = min(vicine, key=lambda k: abs(k - i))
        else:
            i = int(np.clip(i + rng.choice([-1, 1, 1, -2, 2]), 0, len(scala) - 1))
        durata = battito * (2 if rng.random() < 0.3 else 1)
        if rng.random() > 0.12:                             # ogni tanto una pausa
            f = semitono(scala[i] + 12)
            _metti(x, int(SR * pos), 0.22 * tono(f, durata * 0.95, ((1, 1.0), (2, 0.08)), 0.04, 1.2, vibrato=0.004))
        pos += durata
    # l'altoparlante piccolo e il fruscio
    x = banda(x, 280, 3600)
    x = np.tanh(2.2 * x / max(1e-9, np.max(np.abs(x)))) * 0.8
    x += 0.025 * banda(caso_radio(rng, len(x)), 2000, 7000)
    return normalizza(x, -6)


def caso_radio(rng, n):
    return rng.standard_normal(n)


SUONI = [ronzio_elettrico, ventola, lavatrice, asciugatrice, frigo, caldaia, generatore, campanella, tv_brusio,
         carrello_ruote, rubinetto, doccia, ronzio_serratura, stacco_corrente, fischietto, radio_musica]


def main():
    elenco = "--elenco" in sys.argv
    solo = [a for a in sys.argv[1:] if not a.startswith("--")]
    for f in SUONI:
        if solo and f.__name__ not in solo:
            continue
        scrivi(f.__name__, f(), elenco)


if __name__ == "__main__":
    main()
