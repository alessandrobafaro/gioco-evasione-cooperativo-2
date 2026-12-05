# A22 · Montacarichi delle merci (baia di carico ↔ sotterraneo: lavanderia, deposito, gruppo elettrogeno).
# Cabina a gabbia 2,00 × 2,90 m, alta 2,40: pavimento in lamiera striata, pannelli bassi in lamiera e rete sopra,
# paracolpi in legno, cancelletto a ghigliottina giallo sul davanti, botola di soccorso sul tetto.
# Al piano: porta a due ante scorrevoli (luce 1,80 × 2,10) con gli oblò, targa e pulsantiera di chiamata.
# "Si chiama solo da sopra": la pulsantiera di piano ha il tasto di chiamata e la chiave; quella di sotto si può
# fare con lo stesso oggetto (il gioco decide quale funziona).
#
# Oggetti per il gioco:
#   A22_Cabina      origine sul piano del pavimento della cabina (z = 0), al centro; il davanti (cancello) verso -Y.
#                   Tutta la cabina si muove su Z. Pianale sotto lo zero fino a -0,15.
#     A22_Cancello  figlio; origine al centro del bordo basso. Si apre scorrendo su Z da 0 a +1,85.
#     A22_Botola    figlio: la botola di soccorso sul tetto (0,70 × 0,70, foro 0,62 × 0,62). Perno sull'asse delle
#                   cerniere, sull'orlo di dietro (y = +0,905, z = +2,425). Si apre ruotando su X da 0 a -110°
#                   (si alza il lato davanti, quello con la maniglia): da lì si sale sul tetto della cabina.
#   A22_PortaPiano  a muro: origine sul muro (piano y = 0) a filo pavimento, al centro del vano; la cornice sporge
#                   verso -Y, le ante stanno nel vano (da y = +0,02 a +0,06), la cabina va dietro, verso +Y.
#     A22_AntaSx    figlio; origine al centro del bordo basso. Si apre scorrendo su X da 0 a -0,90 (dentro il muro).
#     A22_AntaDx    figlio; come la sinistra, da 0 a +0,90.
import math
import comune as C

NOME = 'A22-montacarichi'
LX, LY, HC = 2.00, 2.90, 2.40       # cabina
LV, HV = 1.80, 2.10                 # vano della porta di piano


def _cabina():
    p = []
    ax, ay = LX / 2, LY / 2
    # pianale: telaio scuro e lamiera striata
    p.append(C.box_da('pianale', (-ax, -ay, -0.15), (ax, ay, -0.02), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('lamiera', (-ax + 0.04, -ay + 0.04, -0.02), (ax - 0.04, ay - 0.04, 0), 'ferro_medio', smussa=0.004))
    for i in range(6):
        for j in range(9):
            x = -ax + 0.04 + (i + 0.5) * (LX - 0.08) / 6
            y = -ay + 0.04 + (j + 0.5) * (LY - 0.08) / 9
            a = math.radians(45 if (i + j) % 2 else -45)
            p.append(C.box(f'bugna{i}_{j}', (0.12, 0.03, 0.008), (x, y, 0.0), 'ferro_medio', smussa=0, rot=(0, 0, a)))
    # (la soglia finisce 2 mm sopra il fondo della cabina: le due facce di sotto non stanno sullo stesso piano)
    p.append(C.box_da('soglia', (-ax, -ay - 0.02, -0.148), (ax, -ay + 0.05, 0.004), 'giallo_sicurezza', smussa=0.006))
    # montanti d'angolo, cornice alta e tetto
    m = 0.08
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box_da(f'montante{sx}{sy}', (sx * ax - (m if sx > 0 else 0), sy * ay - (m if sy > 0 else 0), 0), (sx * ax + (0 if sx > 0 else m), sy * ay + (0 if sy > 0 else m), HC), 'ferro_scuro', smussa=0.01))
    for nome, q0, q1 in (('alta_d', (-ax, -ay), (ax, -ay + m)), ('alta_r', (-ax, ay - m), (ax, ay)), ('alta_s', (-ax, -ay), (-ax + m, ay)), ('alta_e', (ax - m, -ay), (ax, ay))):
        p.append(C.box_da(f'cornice_{nome}', (q0[0], q0[1], HC - 0.12), (q1[0], q1[1], HC), 'ferro_scuro', smussa=0.01))
    tetto = C.box_da('tetto', (-ax + 0.02, -ay + 0.02, HC - 0.02), (ax - 0.02, ay - 0.02, HC + 0.01), 'grigio_armadio', smussa=0.006)
    # foro della botola di soccorso, con il collare; la botola è un oggetto a parte
    C.buca(tetto, 'foro_botola', (0.62, 0.62, 0.2), (0, 0.55, HC))
    p.append(tetto)
    for nome, q0, q1 in (('collare_d', (-0.33, 0.22), (0.33, 0.24)), ('collare_r', (-0.33, 0.86), (0.33, 0.88)),
                         ('collare_s', (-0.33, 0.24), (-0.31, 0.86)), ('collare_e', (0.31, 0.24), (0.33, 0.86))):
        p.append(C.box_da(nome, (q0[0], q0[1], HC - 0.06), (q1[0], q1[1], HC + 0.01), 'ferro_scuro', smussa=0))
    # metà fisse delle cerniere della botola
    for x in (-0.2, 0.2):
        p.append(C.box_da(f'cerniera_botola{x}', (x - 0.05, 0.9, HC + 0.01), (x + 0.05, 0.93, HC + 0.03), 'ferro_scuro', smussa=0.004))
    # traversa di sospensione con il gancio e le funi
    p.append(C.box_da('traversa', (-ax, -0.1, HC + 0.01), (ax, 0.1, HC + 0.2), 'ferro_scuro', smussa=0.012))
    p.append(C.cil('puleggia', 0.16, 0.12, (0, 0, HC + 0.34), 'ferro_medio', asse='Y', smussa=0.01, seg=20))
    p.append(C.box_da('staffa_puleggia', (-0.05, -0.08, HC + 0.18), (0.05, 0.08, HC + 0.36), 'ferro_scuro', smussa=0.006))
    for x in (-0.06, -0.02, 0.02, 0.06):
        p.append(C.cil(f'fune{x}', 0.009, 1.0, (x * 1.5 + 0.0, 0.0, HC + 0.95), 'acciaio_anello', seg=8))
    # pattini sulle guide, ai due fianchi
    for sx in (-1, 1):
        for z in (0.1, HC - 0.1):
            xa, xb = sorted((sx * ax, sx * (ax + 0.10)))
            p.append(C.box_da(f'pattino{sx}{z}', (xa, -0.12, z - 0.1), (xb, 0.12, z + 0.1), 'ferro_scuro', smussa=0.01))
    # pareti: lamiera in basso, rete sopra (fianchi e fondo), paracolpi in legno
    zl = 1.05
    for nome, x0, y0, x1, y1, lungo in (('sx', -ax, -ay + m, -ax + 0.025, ay - m, 'y'), ('dx', ax - 0.025, -ay + m, ax, ay - m, 'y'), ('fondo', -ax + m, ay - 0.025, ax - m, ay, 'x')):
        p.append(C.box_da(f'pannello_{nome}', (x0, y0, 0), (x1, y1, zl), 'grigio_armadio', smussa=0.004))
        L = (y1 - y0) if lungo == 'y' else (x1 - x0)
        n = int(L / 0.11)
        for k in range(1, n):
            t = k / n
            if lungo == 'y':
                y = y0 + t * (y1 - y0)
                p.append(C.box_da(f'rete_{nome}{k}', (x0, y - 0.008, zl), (x1, y + 0.008, HC - 0.12), 'acciaio_zincato', smussa=0))
            else:
                x = x0 + t * (x1 - x0)
                p.append(C.box_da(f'rete_{nome}{k}', (x - 0.008, y0, zl), (x + 0.008, y1, HC - 0.12), 'acciaio_zincato', smussa=0))
        for z in (1.45, 1.85):
            p.append(C.box_da(f'rete_o_{nome}{z}', (x0, y0, z - 0.008), (x1, y1, z + 0.008), 'acciaio_zincato', smussa=0))
        p.append(C.box_da(f'corrente_{nome}', (x0 - 0.005, y0, zl - 0.02), (x1 + 0.005, y1, zl + 0.03), 'ferro_scuro', smussa=0.005))
        # paracolpi dentro
        if lungo == 'y':
            s = 1 if nome == 'sx' else -1
            xi = (x1 if nome == 'sx' else x0)
            p.append(C.box_da(f'paracolpi_{nome}', (min(xi, xi + s * 0.05), y0 + 0.05, 0.75), (max(xi, xi + s * 0.05), y1 - 0.05, 0.9), 'legno_chiaro', smussa=0.012))
        else:
            p.append(C.box_da(f'paracolpi_{nome}', (x0 + 0.05, y0 - 0.05, 0.75), (x1 - 0.05, y0, 0.9), 'legno_chiaro', smussa=0.012))
    # guide del cancello sui montanti davanti
    for sx in (-1, 1):
        x = sx * (ax - m - 0.02)
        p.append(C.box_da(f'guida{sx}', (x - 0.025, -ay - 0.09, 0), (x + 0.025, -ay - 0.03, HC + 0.05), 'ferro_scuro', smussa=0.006))
    # pulsantiera di cabina, sul fianco destro vicino all'ingresso
    xi = ax - 0.025
    p.append(C.box_da('pulsantiera', (xi - 0.05, -ay + 0.25, 1.05), (xi, -ay + 0.45, 1.45), 'plastica_grigia', smussa=0.012))
    for k, (z, mat) in enumerate(((1.36, 'plastica_verde'), (1.28, 'plastica_verde'), (1.2, 'plastica_gialla'), (1.12, 'plastica_rossa'))):
        p.append(C.cil(f'tasto{k}', 0.022, 0.02, (xi - 0.055, -ay + 0.35, z), mat, asse='X', smussa=0.005))
    cab = C.unisci('A22_Cabina', p)

    q = []
    w, h = LX - 2 * m - 0.04, 1.85
    y = -ay - 0.06
    for nome, x0, z0, x1, z1 in (('basso', -w / 2, 0.02, w / 2, 0.09), ('alto', -w / 2, h - 0.07, w / 2, h), ('mezzo', -w / 2, 1.0, w / 2, 1.06),
                                 ('sx', -w / 2, 0.02, -w / 2 + 0.06, h), ('dx', w / 2 - 0.06, 0.02, w / 2, h)):
        q.append(C.box_da(f'telaio_{nome}', (x0, y - 0.02, z0), (x1, y + 0.02, z1), 'giallo_sicurezza', smussa=0.008))
    n = 14
    for k in range(1, n):
        x = -w / 2 + k * w / n
        q.append(C.cil(f'sbarra{k}', 0.011, h - 0.14, (x, y, h / 2), 'giallo_sicurezza', seg=8))
    q.append(C.cil('maniglia', 0.018, 0.5, (0, y - 0.06, 1.03), 'ferro_scuro', asse='X'))
    for x in (-0.25, 0.25):
        q.append(C.cil(f'ritto{x}', 0.012, 0.06, (x, y - 0.035, 1.03), 'ferro_scuro', asse='Y'))
    canc = C.unisci('A22_Cancello', q, (0, y, 0))
    C.figlio(canc, cab)

    # botola di soccorso: lamiera con l'orlo rialzato, maniglia davanti, metà mobili delle cerniere dietro
    r = []
    r.append(C.box_da('botola', (-0.35, 0.2, HC + 0.01), (0.35, 0.9, HC + 0.04), 'grigio_armadio', smussa=0.008))
    r.append(C.box_da('botola_maniglia', (-0.08, 0.25, HC + 0.04), (0.08, 0.29, HC + 0.07), 'ferro_scuro', smussa=0.006))
    for x in (-0.2, 0.2):
        r.append(C.cil(f'cerniera_botola{x}', 0.015, 0.1, (x, 0.905, HC + 0.025), 'ferro_scuro', asse='X', seg=8))
    botola = C.unisci('A22_Botola', r, (0, 0.905, HC + 0.025))
    C.figlio(botola, cab)
    return cab, canc, botola


def _porta():
    p = []
    a = LV / 2
    t = 0.14
    # portale in lamiera con la soglia gialla
    for nome, q0, q1 in (('sx', (-a - t, 0), (-a, HV)), ('dx', (a, 0), (a + t, HV)), ('alto', (-a - t, HV), (a + t, HV + t))):
        p.append(C.box_da(f'portale_{nome}', (q0[0], -0.05, q0[1]), (q1[0], 0.0, q1[1]), 'grigio_armadio', smussa=0.012))
    p.append(C.box_da('soglia', (-a - t, -0.08, 0), (a + t, 0.08, 0.012), 'giallo_sicurezza', smussa=0.004))
    p.append(C.box_da('architrave', (-a, -0.01, HV - 0.06), (a, 0.08, HV), 'ferro_scuro', smussa=0.006))
    # targa
    p.append(C.box_da('targa', (-0.5, -0.06, HV + t + 0.08), (0.5, -0.045, HV + t + 0.3), 'targhetta', smussa=0.01))
    p.append(C.testo('scritta', 'MONTACARICHI', 0.09, 0.006, (0, -0.063, HV + t + 0.21), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002))
    p.append(C.testo('scritta2', 'SOLO MERCI', 0.05, 0.006, (0, -0.063, HV + t + 0.12), (math.pi / 2, 0, 0), 'rosso_etichetta', grassetto=0.0015))
    # pulsantiera di chiamata a destra, con la chiave e la spia
    x = a + t + 0.22
    p.append(C.box_da('pulsantiera', (x - 0.08, -0.05, 1.05), (x + 0.08, 0.0, 1.4), 'plastica_grigia', smussa=0.015))
    p.append(C.cil('chiama', 0.03, 0.025, (x, -0.06, 1.27), 'plastica_verde', asse='Y', smussa=0.006))
    p.append(C.cil('stop', 0.024, 0.025, (x, -0.06, 1.17), 'plastica_rossa', asse='Y', smussa=0.006))
    p.append(C.cil('blocchetto', 0.02, 0.02, (x, -0.058, 1.09), 'ferro_medio', asse='Y'))
    p.append(C.box('feritoia', (0.006, 0.01, 0.022), (x, -0.07, 1.09), 'inchiostro', smussa=0))
    p.append(C.sfera('spia', 0.018, (x, -0.05, 1.35), 'led_verde', seg=10))
    porta = C.unisci('A22_PortaPiano', p)

    ante = []
    for s, nome in ((-1, 'A22_AntaSx'), (1, 'A22_AntaDx')):
        q = []
        x0, x1 = (-a, 0) if s < 0 else (0, a)
        q.append(C.box_da('anta', (x0 + 0.005, 0.02, 0.015), (x1 - 0.005, 0.06, HV - 0.06), 'grigio_armadio', smussa=0.01))
        for z in (0.35, 1.75):
            q.append(C.box_da(f'fascia{z}', (x0 + 0.06, 0.012, z - 0.03), (x1 - 0.06, 0.02, z + 0.03), 'grigio_armadio', smussa=0.004))
        xo = (x0 + x1) / 2
        q.append(C.box_da('cornice_oblo', (xo - 0.12, 0.012, 1.25), (xo + 0.12, 0.02, 1.62), 'ferro_scuro', smussa=0.01))
        q.append(C.box_da('oblo', (xo - 0.09, 0.008, 1.28), (xo + 0.09, 0.03, 1.59), 'vetro_blindato', smussa=0.006))
        xm = x1 - 0.08 if s < 0 else x0 + 0.08
        q.append(C.box_da('maniglia', (xm - 0.025, 0.0, 0.9), (xm + 0.025, 0.02, 1.2), 'ferro_scuro', smussa=0.008))
        an = C.unisci(nome, q, ((x0 + x1) / 2, 0.04, 0))
        C.figlio(an, porta)
        ante.append(an)
    return porta, ante


def costruisci(contorno=True):
    C.collezione('A22 Montacarichi')
    cab, canc, botola = _cabina()
    porta, (sx, dx) = _porta()

    XP = -2.4
    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        muro = C.box_da('muro', (XP - 1.6, 0, 0), (XP + 1.6, 0.25, 3.0), 'intonaco', smussa=0.01)
        C.buca(muro, 'vano', (LV, 1.0, HV), (XP, 0.1, HV / 2))
        cont.append(muro)
        cont.append(C.box_da('zoccolo_a', (XP - 1.6, -0.006, 0), (XP - LV / 2 - 0.14, 0, 1.2), 'zoccolo', smussa=0))
        cont.append(C.box_da('zoccolo_b', (XP + LV / 2 + 0.14, -0.006, 0), (XP + 1.6, 0, 1.2), 'zoccolo', smussa=0))
        cont.append(C.box_da('buio', (XP - LV / 2, 0.6, 0), (XP + LV / 2, 0.65, HV), 'lente', smussa=0))
        cont.append(C.box_da('pavimento', (XP - 1.6, -1.6, -0.08), (3.0, 1.8, 0), 'pavimento', smussa=0.02))
        cont.append(C.manichino((0.2, -1.2, 0)))

    def posa():
        porta.location = (XP, 0, 0)
        sx.location.x -= 0.55
        dx.location.x += 0.55
        cab.location = (1.55, 0.2, 0.15)
        cab.rotation_euler.z = math.radians(-12)
        canc.location.z = 1.05

    def posa_aperto():
        posa()
        botola.rotation_euler.x = math.radians(-110)

    return {
        'nome': NOME, 'radici': [cab, porta], 'contorno': cont, 'pezzi': {'cancello': canc, 'anta_sx': sx, 'anta_dx': dx, 'botola': botola},
        'viste': [dict(nome='', azimut=20, quota=16, lente=50, posa=posa, inquadra=[cab, canc, botola, porta, sx, dx] + cont, margine=0.86, lato=(1400, 1000)),
                  dict(nome='aperto', azimut=40, quota=55, lente=50, posa=posa_aperto, inquadra=[cab, canc, botola], margine=0.9, lato=(1200, 1100))],
    }
