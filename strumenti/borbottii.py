# Borbottii: voci "hmm / hrr / heh" per i dialoghi, generate da zero (nessun campione registrato).
#
# Come funziona: una voce è una serie di armoniche (la corda vocale) filtrata da formanti (la bocca e il naso).
# Ogni verso è una sequenza di suoni ("h" soffiata, vocale nasale, "m" a bocca chiusa) con una sua melodia.
# Ogni personaggio ha la sua altezza, la sua "taglia" di gola, quanto è rauco e quanto soffia.
#
# Uso:   python3 strumenti/borbottii.py [cartella_uscita]
# Serve: Python 3 con numpy e scipy; ffmpeg per salvare in OGG (senza ffmpeg salva WAV).
import sys, shutil, subprocess, pathlib
import numpy as np
from scipy.signal import stft, istft, fftconvolve
from scipy.io import wavfile

SR = 44100
FR = 200            # parametri di controllo: 200 al secondo (5 ms)

# Bersagli dei suoni, per una gola adulta media. F = formanti (Hz), B = larghezze di banda,
# nas = quanto passa dal naso, lab = quanto sono chiuse le labbra (attutisce gli acuti).
FON = {
    'm': dict(F=[270, 1050, 2150, 3100], B=[60, 260, 360, 460], nas=1.0, lab=1.0, g=0.55),
    'ə': dict(F=[500, 1450, 2450, 3400], B=[70, 90, 130, 220], nas=0.45, lab=0.0, g=1.0),
    'ʌ': dict(F=[620, 1180, 2400, 3400], B=[80, 90, 130, 220], nas=0.45, lab=0.0, g=1.0),
    'a': dict(F=[730, 1150, 2450, 3400], B=[90, 100, 140, 220], nas=0.35, lab=0.0, g=1.1),
    'e': dict(F=[520, 1750, 2500, 3400], B=[70, 90, 140, 220], nas=0.4, lab=0.0, g=0.95),
    'u': dict(F=[380, 900, 2300, 3300], B=[60, 90, 140, 220], nas=0.45, lab=0.35, g=0.8),
    'o': dict(F=[480, 820, 2450, 3400], B=[70, 90, 140, 220], nas=0.45, lab=0.25, g=0.9),
}

# I personaggi. f0 = altezza (Hz); gola = scala delle formanti (<1 più grande e scura, >1 più piccola e chiara);
# raspa = voce rauca; soffio = voce soffiata; naso = quanto è nasale in più.
VOCI = {
    'grave':     dict(f0=98,  gola=0.90, raspa=0.15, soffio=0.10, naso=0.10, desc='Voce bassa e calma'),
    'media':     dict(f0=150, gola=1.00, raspa=0.05, soffio=0.10, naso=0.20, desc='Voce media, nasale, la più "villager"'),
    'acuta':     dict(f0=190, gola=1.12, raspa=0.00, soffio=0.18, naso=0.10, desc='Voce alta e chiara'),
    'roca':      dict(f0=112, gola=0.96, raspa=0.45, soffio=0.30, naso=0.05, desc='Voce vecchia, rauca e soffiata'),
    'guardia':   dict(f0=88,  gola=0.88, raspa=0.25, soffio=0.05, naso=0.00, desc='Voce bassa e dura, per le guardie'),
}

# Un verso è una lista di sillabe e pause. Sillaba: durata (s), percorso dei suoni (suono, frazione di durata),
# melodia (punti tempo 0..1 -> moltiplicatore dell'altezza), raspa in più, volume.
def S(dur, path, mel, raspa=0.0, vol=1.0):
    return dict(dur=dur, path=path, mel=mel, raspa=raspa, vol=vol)
def P(dur):
    return dict(pausa=dur)

VERSI = {
    'hmm':        ('Neutro: "hmm"',              [S(0.46, [('h', .14), ('ə', .26), ('m', .60)], [(0, 1.0), (.35, 1.10), (1, .86)])]),
    'hm-domanda': ('Domanda: "hm?"',             [S(0.36, [('h', .12), ('m', .88)], [(0, .95), (.45, .97), (1, 1.38)])]),
    'hm-hm-si':   ('Sì, d\'accordo: "hm-hm!"',   [S(0.17, [('h', .2), ('ə', .3), ('m', .5)], [(0, 1.0), (1, 1.14)]), P(0.06),
                                                   S(0.24, [('h', .15), ('ə', .25), ('m', .6)], [(0, 1.26), (1, .94)])]),
    'mm-mm-no':   ('No: "mm-mm"',                [S(0.20, [('ʌ', .3), ('m', .7)], [(0, 1.12), (1, 1.06)]), P(0.07),
                                                   S(0.27, [('ʌ', .25), ('m', .75)], [(0, .98), (1, .80)])]),
    'hrrm':       ('Scocciato: "hrrm"',          [S(0.52, [('h', .12), ('ʌ', .33), ('m', .55)], [(0, .92), (.3, .96), (1, .74)], raspa=0.7)]),
    'ah':         ('Sorpresa: "ah!"',            [S(0.30, [('h', .16), ('a', .84)], [(0, 1.20), (.35, 1.52), (1, 1.28)], vol=1.1)]),
    'heh-heh':    ('Risatina: "heh-heh-heh"',    [S(0.10, [('h', .3), ('e', .7)], [(0, 1.32), (1, 1.28)]), P(0.05),
                                                   S(0.10, [('h', .3), ('e', .7)], [(0, 1.27), (1, 1.22)]), P(0.05),
                                                   S(0.12, [('h', .3), ('e', .7)], [(0, 1.21), (1, 1.12)])]),
    'hmmm-pensa': ('Pensieroso: "hmmmm..."',     [S(0.95, [('m', 1.0)], [(0, 1.0), (.25, 1.06), (.55, .97), (.8, 1.02), (1, .92)])]),
    'eh-confuso': ('Confuso: "eh?"',             [S(0.28, [('h', .12), ('e', .88)], [(0, 1.0), (.4, 1.04), (1, 1.32)])]),
}

# Sillabe per il parlato borbottato (frasi lunghe).
SILL = [
    ([('h', .15), ('ə', .30), ('m', .55)], 0.0), ([('h', .2), ('ʌ', .8)], 0.0), ([('ə', .35), ('m', .65)], 0.0),
    ([('h', .15), ('a', .85)], 0.0), ([('h', .15), ('ʌ', .35), ('m', .5)], 0.5), ([('m', 1.0)], 0.0),
    ([('h', .2), ('e', .8)], 0.0), ([('h', .15), ('o', .45), ('m', .4)], 0.0), ([('u', .4), ('m', .6)], 0.0),
]

def frase(rng, n, domanda=False):
    """Una frase di n sillabe: l'altezza scende piano (o sale alla fine se è una domanda)."""
    out = []
    for i in range(n):
        path, ra = SILL[rng.integers(len(SILL))]
        x = i / max(n - 1, 1)
        base = 1.12 - 0.22 * x + rng.normal(0, 0.05)
        if domanda and i == n - 1:
            mel = [(0, base), (1, base * 1.35)]
        else:
            mel = [(0, base * rng.uniform(.98, 1.08)), (1, base * rng.uniform(.86, .98))]
        out.append(S(rng.uniform(0.11, 0.2) if i < n - 1 else rng.uniform(0.2, 0.3), path, mel, raspa=ra))
        if i < n - 1:
            out.append(P(rng.uniform(0.0, 0.05)))
    return out


def risonatore(f, F, B):
    return F * F / np.sqrt((F * F - f * f) ** 2 + (B * f) ** 2)

def antirisonanza(f, F, B):
    return np.sqrt((F * F - f * f) ** 2 + (B * f) ** 2) / (F * F)

def inviluppo(f, F, B, nas, lab):
    """Ampiezza della voce alla frequenza f (array) per i parametri dati (array per frame)."""
    h = np.ones(np.broadcast_shapes(f.shape, (len(nas), 1)))
    for i in range(4):
        h *= risonatore(f, F[i][:, None], B[i][:, None])
    naso = risonatore(f, 250.0, 90.0) * antirisonanza(f, 950.0, 220.0)
    h *= (1 - nas[:, None]) + nas[:, None] * naso
    h *= (1 + (f / 900.0) ** 2) ** (-0.9 * lab[:, None])
    return h

def liscia(x, ms):
    n = max(int(ms / 1000 * FR), 1) | 1
    w = np.hanning(n + 2)[1:-1]; w /= w.sum()
    pad = np.pad(x, (n, n), mode='edge')
    return np.convolve(pad, w, mode='same')[n:-n]

def genera(verso, voce, seme=0):
    rng = np.random.default_rng(seme)
    v = VOCI[voce]
    # 1. Parametri di controllo frame per frame.
    rows = []  # per frame: F(4), B(4), nas, lab, g, voiced, asp, mel, raspa, vol, attivo
    for s in verso:
        if 'pausa' in s:
            n = int(s['pausa'] * FR)
            rows += [None] * n
            continue
        n = max(int(s['dur'] * FR), 4)
        cuts = np.cumsum([0] + [fr for _, fr in s['path']])
        cuts = cuts / cuts[-1]
        mt, mv = zip(*s['mel'])
        for j in range(n):
            x = (j + 0.5) / n
            tj = (j + 0.5) / FR
            forma = min(1.0, tj / 0.025) * (1.0 if x < 0.65 else 0.2 + 0.8 * np.cos((x - 0.65) / 0.35 * np.pi / 2) ** 2)
            k = min(np.searchsorted(cuts, x, side='right') - 1, len(s['path']) - 1)
            ph = s['path'][k][0]
            if ph == 'h':   # la "h" prende la bocca del suono che segue
                nxt = next((p for p, _ in s['path'][k + 1:] if p != 'h'), 'ə')
                t = FON[nxt]; voiced, asp = 0.0, 1.0
            else:
                t = FON[ph]; voiced, asp = 1.0, 0.0
            rows.append(dict(F=t['F'], B=t['B'], nas=min(t['nas'] + v['naso'], 1), lab=t['lab'], g=t['g'],
                             voiced=voiced, asp=asp, mel=np.interp(x, mt, mv), raspa=s['raspa'], vol=s['vol'] * forma,
                             att=1.0))
    rows += [None] * int(0.25 * FR)
    N = len(rows)
    vuoto = dict(F=FON['m']['F'], B=FON['m']['B'], nas=1.0, lab=1.0, g=0.5, voiced=0.0, asp=0.0, mel=None,
                 raspa=0.0, vol=0.0, att=0.0)
    # durante le pause l'altezza resta quella dell'ultima sillaba
    last = 1.0
    for i, r in enumerate(rows):
        if r is None:
            rows[i] = dict(vuoto, mel=last)
        else:
            last = r['mel']
    col = lambda key: np.array([r[key] for r in rows], dtype=float)
    F = [liscia(np.array([r['F'][i] for r in rows], float) * v['gola'], 35) for i in range(4)]
    B = [liscia(np.array([r['B'][i] for r in rows], float) * v['gola'], 35) for i in range(4)]
    nas, lab, g = liscia(col('nas'), 40), liscia(col('lab'), 40), liscia(col('g'), 40)
    att = col('att')
    voiced = liscia(col('voiced') * att, 30)
    asp = liscia(col('asp') * att, 25)
    vol = liscia(col('vol') * att, 20)
    raspa = np.clip(liscia(col('raspa'), 60) + v['raspa'] * voiced, 0, 0.95)
    # melodia + piccole irregolarità naturali (jitter) + leggero tremolo
    t = np.arange(N) / FR
    jit = liscia(rng.normal(0, 1, N), 40) * 0.035
    f0 = v['f0'] * liscia(col('mel'), 45) * (1 + jit + 0.006 * np.sin(2 * np.pi * 5.2 * t))
    # 2. Dai frame ai campioni.
    L = int(N / FR * SR)
    ts = np.arange(L) / SR
    tf = np.arange(N) / FR
    up = lambda a: np.interp(ts, tf, a)
    f0s = up(f0)
    phase = 2 * np.pi * np.cumsum(f0s) / SR
    K = int(7500 / f0.min())
    k = np.arange(1, K + 1)
    tilt = 1.15 + 0.6 * v['soffio']                         # pendenza delle armoniche (più soffio = più dolce)
    amp_fr = inviluppo(f0[:, None] * k[None, :], F, B, nas, lab) * k[None, :] ** (-tilt)
    amp_fr *= (f0[:, None] * k[None, :] < 0.45 * SR)
    voce_s = np.zeros(L)
    for i in range(K):
        voce_s += np.interp(ts, tf, amp_fr[:, i]) * np.sin(k[i] * phase + rng.uniform(0, 2 * np.pi))
    shimmer = 1 + liscia(rng.normal(0, 1, N), 30) * 0.08
    voce_s *= up(voiced * g * vol * shimmer)
    # raspa: la corda vocale "sbatte" a scatti irregolari (vocal fry)
    if raspa.max() > 0.01:
        per = 1 / rng.uniform(28, 42)
        imp = np.zeros(L); tt = 0.0
        while tt < L / SR:
            i0 = int(tt * SR)
            n = min(int(0.025 * SR), L - i0)
            u = np.arange(n) / (0.004 * SR)
            imp[i0:i0 + n] += u * np.exp(1 - u)
            tt += per * rng.uniform(0.75, 1.25)
        imp /= max(imp.max(), 1e-9)
        r = up(raspa)
        voce_s *= (1 - r) + r * (0.25 + 1.5 * imp)
    # 3. Soffio: rumore filtrato dalla stessa bocca (la "h" e il fiato nella voce).
    rumore = rng.normal(0, 1, L)
    nper = 1024
    fq, tq, Z = stft(rumore, SR, nperseg=nper, noverlap=nper - 256)
    tq_fr = np.clip(np.round(tq * FR).astype(int), 0, N - 1)
    sel = lambda a: a[tq_fr]
    env = inviluppo(fq[None, :] + 1.0, [sel(x) for x in F], [sel(x) for x in B], sel(nas), sel(lab))
    hf = (fq[None, :] / 2000.0) ** 0.5 / (1 + (fq[None, :] / 6000.0) ** 2)
    quanto = sel(asp) * 0.9 + sel(voiced) * (0.04 + 0.25 * v['soffio']) * sel(g)
    Z *= env.T * hf.T
    _, rif = istft(Z, SR, nperseg=nper, noverlap=nper - 256)        # soffio pieno, per misurarne il livello
    _, soffio = istft(Z * (quanto * sel(vol))[None, :], SR, nperseg=nper, noverlap=nper - 256)
    soffio = soffio[:L] if len(soffio) >= L else np.pad(soffio, (0, L - len(soffio)))
    soffio /= max(np.sqrt(np.mean(rif ** 2)), 1e-9)
    corpo = up(voiced) > 0.5
    voce_s /= max(np.sqrt(np.mean(voce_s[corpo] ** 2)) if corpo.any() else 1.0, 1e-9)
    y = voce_s + 0.5 * soffio
    # 4. Una stanza piccolissima, per non sembrare "dentro la testa".
    rv = rng.normal(0, 1, int(0.18 * SR)) * np.exp(-np.arange(int(0.18 * SR)) / (0.035 * SR))
    y = y + 0.05 * fftconvolve(y, rv)[:L] / np.sqrt(np.sum(rv ** 2))
    # taglia il silenzio in fondo, sfuma, porta al volume giusto
    a = np.abs(y); soglia = a.max() * 0.003
    fine = min(np.nonzero(a > soglia)[0][-1] + int(0.05 * SR), L)
    y = y[:fine]
    y[:64] *= np.linspace(0, 1, 64); y[-512:] *= np.linspace(1, 0, 512)
    y *= 0.18 / np.sqrt(np.mean(y[np.abs(y) > soglia] ** 2))
    y = np.tanh(y * 1.2) / np.tanh(1.2) if np.abs(y).max() > 0.9 else y
    return y * min(1.0, 0.89 / np.abs(y).max())


def salva(y, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    wav = path.with_suffix('.wav')
    wavfile.write(wav, SR, (y * 32767).astype(np.int16))
    if shutil.which('ffmpeg'):
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(wav), '-c:a', 'libvorbis', '-q:a', '5',
                        str(path.with_suffix('.ogg'))], check=True)
        wav.unlink()


FRASI = [(4, False), (6, False), (5, True)]   # sillabe, domanda?


def tutti():
    """Tutti i versi di tutte le voci: (voce, nome, campioni). Sempre uguali da una volta all'altra."""
    for iv, voce in enumerate(VOCI):
        for nome, (_, verso) in VERSI.items():
            yield voce, nome, genera(verso, voce, seme=iv * 100 + len(nome))
        rng = np.random.default_rng(1000 + iv)
        for j, (n, dom) in enumerate(FRASI, 1):
            yield voce, f'frase-{j}', genera(frase(rng, n, dom), voce, seme=iv * 100 + 50 + j)


if __name__ == '__main__':
    out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else 'suoni/voci/prove')
    for voce, nome, y in tutti():
        salva(y, out / voce / nome)
    print('fatto:', out)
