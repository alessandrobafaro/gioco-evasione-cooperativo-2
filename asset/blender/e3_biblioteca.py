# E3 · Biblioteca: scaffale dei libri, tavolo di lettura e banco del prestito.
# Dalla pianta: quattro file di scaffali bifacciali 0,40 × 3,20 m (qui un modulo da 1,60 m: due moduli fanno una
# fila), tavoli 2,20 × 0,90 m, banco del prestito 1,80 × 0,70 m.
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; origine a terra al centro dell'ingombro):
#   E3_Scaffale        bifacciale, lungo X; libri da tutte e due le parti (-Y e +Y). Nessuna parte mobile:
#                      un libro scavato, se serve, è un oggetto a parte da infilare in un vuoto della fila.
#   E3_Tavolo          tavolo di lettura, lungo X
#   E3_BancoPrestito   il bibliotecario siede dal lato -Y; l'alzata con lo schedario e il cartello sta a +Y.
#                      La cassettiera (a sinistra) e lo schedario sono vuoti, fatti di pannelli.
#     E3_Cassetto_1…3  figli del banco: i cassetti della cassettiera, dall'alto in basso (schede del prestito e
#                      penne; libri da riparare; registri vecchi); scatole aperte in alto, origine al centro del
#                      frontale; si aprono scorrendo verso -Y da 0 a 0,35 m
#     E3_Cassettino_1…6  figli del banco: i cassettini dello schedario (1–3 la fila alta da sinistra, 4–6 la bassa),
#                      pieni di schede; origine al centro del frontale; scorrono verso -Y da 0 a 0,30 m
import math
import random
import comune as C

NOME = 'E3-biblioteca'
COPERTINE = ['stoffa_rossa', 'stoffa_blu', 'stoffa_verde', 'cartella_gialla', 'carta', 'legno_scuro',
             'plastica_arancio', 'cartella_azzurra', 'similpelle', 'stoffa_grigia', 'cartella_rossa']


def libri(nome, x0, x1, y, z, verso, p, seme, hmax=0.30, prof=0.17, pieno=0.9):
    """Riempie un ripiano da x0 a x1 con libri in piedi (qualcuno inclinato, qualche pila coricata).
    y = filo delle coste; verso = -1 se le coste guardano verso -Y, +1 verso +Y."""
    rnd = random.Random(seme)
    x = x0 + 0.01
    k = 0
    while x < x1 - 0.03:
        k += 1
        col = COPERTINE[rnd.randrange(len(COPERTINE))]
        yc = y - verso * prof / 2
        if rnd.random() > pieno and x < x1 - 0.25:
            # un vuoto, poi un libro inclinato appoggiato al successivo
            x += 0.05
            h = rnd.uniform(0.6, 0.85) * hmax
            s = rnd.uniform(0.025, 0.04)
            a = math.radians(rnd.uniform(12, 20))      # appoggiato al libro che segue
            p.append(C.box(f'{nome}_{k}', (s, prof, h), (x + h / 2 * abs(math.sin(a)), yc, z + h / 2 * math.cos(a) + s / 2 * abs(math.sin(a))), col, smussa=0, rot=(0, a, 0)))
            x += h * abs(math.sin(a)) + s + 0.01
            continue
        if rnd.random() > 0.93 and x < x1 - 0.3:
            # pila di libri coricati
            n = rnd.randint(2, 4)
            zz = z
            for j in range(n):
                t = rnd.uniform(0.03, 0.05)
                l = rnd.uniform(0.17, 0.24)
                p.append(C.box(f'{nome}_{k}_{j}', (l, prof * rnd.uniform(0.85, 1), t), (x + 0.13, yc, zz + t / 2), COPERTINE[rnd.randrange(len(COPERTINE))], smussa=0, rot=(0, 0, rnd.uniform(-0.08, 0.08))))
                zz += t
            x += 0.27
            continue
        s = rnd.uniform(0.022, 0.05)
        h = rnd.uniform(0.62, 0.95) * hmax
        pr = prof * rnd.uniform(0.8, 1.0)
        p.append(C.box(f'{nome}_{k}', (s, pr, h), (x + s / 2, y - verso * pr / 2, z + h / 2), col, smussa=0))
        x += s + 0.002


# ---------------------------------------------------------------- scaffale bifacciale
SL, SP, SH = 1.60, 0.42, 1.90


def _scaffale():
    p = []
    t = 0.025
    # fianchi pieni, schienale centrale, zoccolo e cielo
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * SL / 2 - (t if s > 0 else 0), -SP / 2, 0), (s * SL / 2 + (0 if s > 0 else t), SP / 2, SH), 'legno_chiaro', smussa=0.008))
    p.append(C.box_da('schienale', (-SL / 2 + t, -0.008, 0.08), (SL / 2 - t, 0.008, SH - t), 'compensato', smussa=0.003))
    p.append(C.box_da('cielo', (-SL / 2 - 0.015, -SP / 2 - 0.015, SH - t), (SL / 2 + 0.015, SP / 2 + 0.015, SH + 0.01), 'legno_scuro', smussa=0.008))
    p.append(C.box_da('zoccolo', (-SL / 2 + t, -SP / 2 + 0.03, 0), (SL / 2 - t, SP / 2 - 0.03, 0.08), 'legno_scuro', smussa=0.006))
    # montante a metà: due campate per parte
    p.append(C.box_da('montante', (-0.012, -SP / 2, 0.08), (0.012, SP / 2, SH - t), 'legno_chiaro', smussa=0.004))
    livelli = [0.08 + i * (SH - t - 0.08) / 5 for i in range(5)]
    for i, z in enumerate(livelli):
        p.append(C.box_da(f'ripiano{i}', (-SL / 2 + t, -SP / 2, z), (SL / 2 - t, SP / 2, z + 0.022), 'legno_chiaro', smussa=0.004))
        for verso, ya in ((-1, -SP / 2 + 0.01), (1, SP / 2 - 0.01)):
            for c, (xa, xb) in enumerate(((-SL / 2 + t, -0.012), (0.012, SL / 2 - t))):
                libri(f'libro{i}{verso}{c}', xa, xb, ya, z + 0.022, verso, p, seme=i * 31 + c * 7 + (verso + 1) * 101, hmax=min(0.3, (SH - t - 0.08) / 5 - 0.06))
    # cartellini con la lettera sul cielo, da tutte e due le parti
    for verso in (-1, 1):
        for c, (xm, lettera) in enumerate(((-SL / 4, 'A-L'), (SL / 4, 'M-Z'))):
            y = verso * (SP / 2 + 0.017)
            p.append(C.box(f'cartellino{verso}{c}', (0.2, 0.008, 0.07), (xm, y, SH - 0.007), 'targhetta', smussa=0.004, seg=1))
            p.append(C.testo(f'lettera{verso}{c}', lettera, 0.045, 0.004, (xm, y + verso * 0.006, SH - 0.008), (math.pi / 2, 0, 0 if verso < 0 else math.pi), 'inchiostro', grassetto=0.0015))
    return C.unisci('E3_Scaffale', p)


# ---------------------------------------------------------------- tavolo di lettura
def _tavolo():
    p = []
    L, W, H = 2.20, 0.90, 0.75
    p.append(C.box_da('piano', (-L / 2, -W / 2, H - 0.04), (L / 2, W / 2, H), 'legno_chiaro', smussa=0.012, seg=3))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box(f'gamba{sx}{sy}', (0.07, 0.07, H - 0.04), (sx * (L / 2 - 0.08), sy * (W / 2 - 0.08), (H - 0.04) / 2), 'legno_scuro', smussa=0.012, seg=2))
            p.append(C.box(f'puntale{sx}{sy}', (0.074, 0.074, 0.02), (sx * (L / 2 - 0.08), sy * (W / 2 - 0.08), 0.01), 'gomma_nera', smussa=0.006))
    for sy in (-1, 1):
        p.append(C.box(f'fascia{sy}', (L - 0.22, 0.025, 0.09), (0, sy * (W / 2 - 0.08), H - 0.085), 'legno_scuro', smussa=0.006))
    for sx in (-1, 1):
        p.append(C.box(f'fascia_testa{sx}', (0.025, W - 0.22, 0.09), (sx * (L / 2 - 0.08), 0, H - 0.085), 'legno_scuro', smussa=0.006))
    # un libro aperto e due chiusi
    xa, ya = -0.45, -0.15
    for s in (-1, 1):
        p.append(C.box(f'aperto_pagine{s}', (0.15, 0.22, 0.018), (xa + s * 0.077, ya, H + 0.012), 'carta', smussa=0.004, seg=1, rot=(0, s * math.radians(-4), 0.1)))
    p.append(C.box('aperto_copertina', (0.33, 0.235, 0.006), (xa, ya, H + 0.003), 'stoffa_rossa', smussa=0.002, seg=1, rot=(0, 0, 0.1)))
    p.append(C.box('chiuso1', (0.17, 0.24, 0.035), (0.5, 0.2, H + 0.0175), 'stoffa_blu', smussa=0.004, seg=1, rot=(0, 0, -0.3)))
    p.append(C.box('chiuso2', (0.15, 0.21, 0.03), (0.52, 0.19, H + 0.05), 'cartella_gialla', smussa=0.004, seg=1, rot=(0, 0, -0.1)))
    return C.unisci('E3_Tavolo', p)


# ---------------------------------------------------------------- banco del prestito
def _banco():
    p = []
    L, W, H = 1.80, 0.70, 0.76
    p.append(C.box_da('piano', (-L / 2, -W / 2, H - 0.035), (L / 2, W / 2, H), 'legno_chiaro', smussa=0.012, seg=3))
    # mobile chiuso sul retro e sui fianchi, cassettiera a sinistra
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * L / 2 - (0.035 if s > 0 else 0), -W / 2 + 0.02, 0), (s * L / 2 + (0 if s > 0 else 0.035), W / 2, H - 0.035), 'legno_scuro', smussa=0.008))
    p.append(C.box_da('fondo', (-L / 2 + 0.035, W / 2 - 0.03, 0.06), (L / 2 - 0.035, W / 2, H - 0.035), 'legno_scuro', smussa=0.006))
    # cassettiera vuota, a pannelli: il fianco a sinistra è quello del banco, il fondo fa da schiena
    xc0, xc1, yc0, yc1 = -L / 2 + 0.035, -L / 2 + 0.45, -W / 2 + 0.04, W / 2 - 0.03
    p.append(C.box_da('cassettiera_fianco', (xc1 - 0.02, yc0, 0), (xc1, yc1, H - 0.035), 'legno_scuro', smussa=0.008))
    p.append(C.box_da('cassettiera_zoccolo', (xc0, yc0, 0), (xc1 - 0.02, yc1, 0.04), 'legno_scuro', smussa=0.004, seg=1))
    p.append(C.box_da('cassettiera_cielo', (xc0, yc0, H - 0.055), (xc1 - 0.02, yc1, H - 0.035), 'legno_scuro', smussa=0.004, seg=1))
    p.append(C.box_da('cassettiera_schiena', (xc0, yc1 - 0.02, 0.04), (xc1 - 0.02, yc1, H - 0.055), 'legno_scuro', smussa=0))
    for k in range(1, 3):
        z = 0.05 + k * 0.215 - 0.0075
        p.append(C.box_da(f'traverso{k}', (xc0, yc0, z - 0.0075), (xc1 - 0.02, yc0 + 0.02, z + 0.0075), 'legno_scuro', smussa=0.002, seg=1))
    cassetti = []
    for k in range(3):
        z0 = 0.05 + k * 0.215
        q = [C.box_da(f'cassetto{k}', (-L / 2 + 0.05, -W / 2 + 0.025, z0), (-L / 2 + 0.435, -W / 2 + 0.045, z0 + 0.2), 'legno_chiaro', smussa=0.008)]
        q.append(C.cil(f'pomolo{k}', 0.018, 0.03, (-L / 2 + 0.243, -W / 2 + 0.015, z0 + 0.13), 'ottone', asse='Y', smussa=0.006, seg=10))
        q += _scatola(f'scatola{k}', (-L / 2 + 0.065, -W / 2 + 0.045, z0 + 0.02), (-L / 2 + 0.42, W / 2 - 0.06, z0 + 0.17), 'legno_chiaro')
        _dentro_cassetto(k, -L / 2 + 0.243, z0 + 0.03, q)
        cas = C.unisci(f'E3_Cassetto_{3 - k}', q, (-L / 2 + 0.243, -W / 2 + 0.025, z0 + 0.1))
        cassetti.append(cas)
    # alzata sul retro: schedario a cassettini con le maniglie d'ottone, fila di libri, cartello
    za = H
    p.append(C.box_da('alzata', (-L / 2, W / 2 - 0.2, za), (L / 2, W / 2, za + 0.03), 'legno_scuro', smussa=0.008))
    xs0, xs1 = -L / 2 + 0.04, -L / 2 + 0.52
    ys0, ys1 = W / 2 - 0.42, W / 2 - 0.02
    # lo schedario è un casellario di pannelli: base, cielo, fianchi, schiena, ripiano e due divisori
    wc = (xs1 - xs0 - 0.04) / 3
    p.append(C.box_da('schedario_base', (xs0, ys0, za), (xs1, ys1, za + 0.025), 'legno_scuro', smussa=0.006, seg=1))
    p.append(C.box_da('schedario_cielo', (xs0, ys0, za + 0.32), (xs1, ys1, za + 0.34), 'legno_scuro', smussa=0.01))
    p.append(C.box_da('schedario_fianco_sx', (xs0, ys0, za + 0.025), (xs0 + 0.02, ys1, za + 0.32), 'legno_scuro', smussa=0.006, seg=1))
    p.append(C.box_da('schedario_fianco_dx', (xs0 + 0.02 + 3 * wc - 0.012, ys0, za + 0.025), (xs1, ys1, za + 0.32), 'legno_scuro', smussa=0.006, seg=1))
    p.append(C.box_da('schedario_schiena', (xs0 + 0.02, ys1 - 0.02, za + 0.025), (xs1 - 0.03, ys1, za + 0.32), 'legno_scuro', smussa=0))
    p.append(C.box_da('schedario_ripiano', (xs0 + 0.02, ys0, za + 0.165), (xs1 - 0.03, ys1 - 0.02, za + 0.18), 'legno_scuro', smussa=0))
    for i in (1, 2):
        x = xs0 + 0.02 + i * wc
        p.append(C.box_da(f'schedario_divisorio{i}', (x - 0.012, ys0, za + 0.025), (x, ys1 - 0.02, za + 0.32), 'legno_scuro', smussa=0))
    cassettini = []
    for j in (1, 0):
        for i in range(3):
            x0 = xs0 + 0.02 + i * wc
            x1 = x0 + wc - 0.012
            z0 = za + 0.025 + j * 0.155
            q = [C.box_da(f'cassettino{i}{j}', (x0, W / 2 - 0.43, z0), (x1, W / 2 - 0.415, z0 + 0.14), 'legno_chiaro', smussa=0.006)]
            q.append(C.box(f'maniglietta{i}{j}', (0.06, 0.014, 0.018), ((x0 + x1) / 2, W / 2 - 0.437, z0 + 0.1), 'ottone', smussa=0.006))
            q.append(C.box(f'etichetta{i}{j}', (0.05, 0.006, 0.025), ((x0 + x1) / 2, W / 2 - 0.433, z0 + 0.06), 'carta', smussa=0.002, seg=1))
            # cassettino aperto in alto, pieno di schede in piedi con un separatore colorato
            q += _scatola(f'cassettino_scatola{i}{j}', (x0 + 0.008, W / 2 - 0.415, z0 + 0.008), (x1 - 0.008, ys1 - 0.025, z0 + 0.12), 'legno_chiaro', s=0.008, smussa=0)
            q.append(C.box(f'schede{i}{j}', (x1 - x0 - 0.035, 0.26, 0.09), ((x0 + x1) / 2, 0.14, z0 + 0.016 + 0.045), 'carta', smussa=0))
            sep = ('cartella_azzurra', 'cartella_rossa', 'cartella_gialla', 'plastica_verde')[(i + 3 * j) % 4]
            q.append(C.box(f'separatore{i}{j}', (x1 - x0 - 0.035, 0.004, 0.11), ((x0 + x1) / 2, 0.05 + 0.04 * i, z0 + 0.016 + 0.055), sep, smussa=0))
            cassettini.append(C.unisci(f'E3_Cassettino_{len(cassettini) + 1}', q, ((x0 + x1) / 2, W / 2 - 0.43, z0 + 0.07)))
    libri('libri_alzata', -0.2, L / 2 - 0.05, W / 2 - 0.19, za + 0.03, -1, p, seme=7, hmax=0.26, prof=0.15, pieno=0.95)
    # cartello PRESTITO su due ritti, sopra la fila di libri
    zc0, zc1 = 1.1, 1.3
    p.append(C.box_da('cartello', (0.0, W / 2 - 0.035, zc0), (0.8, W / 2 - 0.015, zc1), 'cartella_azzurra', smussa=0.012))
    p.append(C.box_da('cartello_fondo', (0.025, W / 2 - 0.039, zc0 + 0.025), (0.775, W / 2 - 0.034, zc1 - 0.025), 'targhetta', smussa=0.004, seg=1))
    p.append(C.testo('scritta', 'PRESTITO', 0.1, 0.008, (0.4, W / 2 - 0.042, (zc0 + zc1) / 2), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.003))
    for x in (0.08, 0.72):
        p.append(C.cil(f'ritto{x}', 0.012, zc0 - za - 0.03 + 0.02, (x, W / 2 - 0.025, (za + 0.03 + zc0) / 2 + 0.01), 'ferro_medio', seg=8))
    # sul piano: registro aperto, timbro con il tampone, libri resi
    xr, yr = -0.05, -0.08
    for s in (-1, 1):
        p.append(C.box(f'registro{s}', (0.21, 0.3, 0.02), (xr + s * 0.107, yr, H + 0.012), 'carta', smussa=0.004, seg=1, rot=(0, s * math.radians(-3), 0)))
        for r in range(5):
            p.append(C.box(f'righe{s}{r}', (0.17, 0.008, 0.002), (xr + s * 0.107, yr + 0.1 - r * 0.045, H + 0.0225 + 0.003 * (abs(s * 0.107) / 0.107)), 'inchiostro', smussa=0, rot=(0, s * math.radians(-3), 0)))
    p.append(C.box('registro_copertina', (0.44, 0.315, 0.008), (xr, yr, H + 0.004), 'legno_scuro', smussa=0.003, seg=1))
    p.append(C.box('tampone', (0.12, 0.08, 0.02), (0.38, -0.1, H + 0.01), 'stoffa_blu', smussa=0.006, seg=1))
    p.append(C.tornio('timbro', [(0.028, H), (0.028, H + 0.02), (0.012, H + 0.03), (0.012, H + 0.07), (0.022, H + 0.08), (0.02, H + 0.1), (0.0, H + 0.105)], (0.5, -0.08, 0), 'legno_scuro', seg=12))
    p.append(C.box('timbro_base', (0.07, 0.04, 0.02), (0.5, -0.08, H + 0.01), 'plastica_nera', smussa=0.004))
    for k in range(4):
        p.append(C.box(f'reso{k}', (0.16 - 0.01 * k, 0.23 - 0.012 * k, 0.03 + 0.008 * (k % 2)), (0.72, 0.0, H + 0.017 + k * 0.035), COPERTINE[(k * 3 + 1) % len(COPERTINE)], smussa=0.004, seg=1, rot=(0, 0, 0.12 * ((-1) ** k))))
    banco = C.unisci('E3_BancoPrestito', p)
    for o in cassetti + cassettini:
        C.figlio(o, banco)
    return banco, cassetti[::-1], cassettini


def _scatola(nome, p0, p1, mat, s=0.01, smussa=0.002):
    """Scatola del cassetto, aperta in alto: fondo, due fianchi e il retro (il davanti è il frontale)."""
    (x0, y0, z0), (x1, y1, z1) = p0, p1
    q = [C.box_da(nome + '_fondo', (x0, y0, z0), (x1, y1, z0 + s), mat, smussa=0)]
    for sx in (-1, 1):
        xa = x0 if sx < 0 else x1 - s
        q.append(C.box_da(f'{nome}_fianco{sx}', (xa, y0, z0), (xa + s, y1, z1), mat, smussa=smussa, seg=1))
    q.append(C.box_da(nome + '_retro', (x0 + s, y1 - s, z0), (x1 - s, y1, z1), mat, smussa=smussa, seg=1))
    return q


def _dentro_cassetto(k, xm, z, q):
    """Qualcosa in ogni cassetto del banco: dal basso, due registri vecchi; libri da riparare; le schede del prestito."""
    if k == 0:
        for j, col in enumerate(('legno_scuro', 'stoffa_verde')):
            q.append(C.box(f'registro_vecchio{j}', (0.24, 0.32, 0.04), (xm + 0.02 * j, 0.0 - 0.02 * j, z + 0.02 + j * 0.04), col, smussa=0.004, seg=1, rot=(0, 0, 0.06 * j)))
    elif k == 1:
        for j, col in enumerate(('stoffa_rossa', 'cartella_gialla', 'stoffa_blu')):
            q.append(C.box(f'da_riparare{j}', (0.16, 0.23, 0.035), (xm - 0.04 + 0.05 * (j % 2), -0.1 + 0.2 * (j // 2), z + 0.0175 + 0.035 * (j % 2)), col, smussa=0.004, seg=1, rot=(0, 0, 0.15 * (j - 1))))
    else:
        q.append(C.box('schede_prestito', (0.1, 0.15, 0.05), (xm - 0.07, -0.08, z + 0.025), 'carta', smussa=0.004, seg=1))
        q.append(C.box('elastico', (0.104, 0.012, 0.052), (xm - 0.07, -0.08, z + 0.025), 'plastica_rossa', smussa=0.002, seg=1))
        for j, col in enumerate(('plastica_blu', 'plastica_rossa', 'inchiostro')):
            q.append(C.cil(f'penna{j}', 0.006, 0.14, (xm + 0.08, 0.02 + 0.03 * j, z + 0.006), col, asse='Y', seg=6))


def costruisci(contorno=True):
    C.collezione('E3 Biblioteca')
    scaffale = _scaffale()
    tavolo = _tavolo()
    banco, cassetti, cassettini = _banco()
    radici = [scaffale, tavolo, banco]

    cont = []
    if contorno:
        cont = C.plastico(-2.6, -1.45, 2.4, 0.95, muri=('N', 'W'), alto=2.3, zoccolo=1.2)

    y0 = [o.location.y for o in cassetti + cassettini]

    def posa():
        banco.location = (-1.55, 0.6, 0)
        scaffale.location = (1.4, 0.3, 0)
        tavolo.location = (-0.6, -0.75, 0)

    def posa_aperto():
        # il banco da vicino: due cassetti e due cassettini dello schedario tirati fuori
        posa()
        tavolo.hide_render = True          # sta davanti al banco: in questa vista copre i cassetti
        corse = [0.3, 0.0, 0.18] + [0.0, 0.2, 0.0, 0.12, 0.0, 0.0]
        for o, y, d in zip(cassetti + cassettini, y0, corse):
            o.location.y = y - d

    mobili = cassetti + cassettini
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'pezzi': {o.name[3:].lower(): o for o in mobili},
        'viste': [dict(nome='', azimut=28, quota=22, lente=50, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1300, 1000)),
                  dict(nome='aperto', azimut=16, quota=26, lente=50, posa=posa_aperto, inquadra=[banco] + mobili, margine=0.9, lato=(1200, 1000))],
    }
