# D5 · Angolo bambini della sala visite: tappeto a incastro, tavolino con le seggioline, cassa dei giochi e
# qualche gioco. In pianta il tappeto è 1,50 × 1,10 m, nell'angolo della sala accanto alla porta dei visitatori.
# Tutto è di plastica colorata, grosso e arrotondato: è l'unico angolo colorato dell'istituto.
#
# Oggetti per il gioco (un kit: tutte le radici esportate nell'origine):
#   D5_Tappeto      origine a terra al centro; 1,50 × 1,10 m, sei piastrelle di gomma
#   D5_Tavolino     origine a terra al centro; piano 0,80 × 0,55 m a 0,48 m
#   D5_Seggiolina   origine a terra al centro; chi siede guarda verso -Y (schienale a +Y)
#   D5_Cassa        origine a terra al centro; retro verso +Y (contro il muro)
#   D5_Coperchio    figlio della cassa, perno sull'asse delle cerniere (orlo di dietro, in alto);
#                   si apre ruotando su X da 0 a -95° (il davanti si alza)
#   D5_Palla, D5_Cubi, D5_Camion, D5_Orsetto
#                   giochi da raccogliere: origine al centro dell'oggetto, appoggiati sul piano XY
#                   (l'orsetto e il camion guardano verso -Y). Un orsetto imbottito si può scucire...
import math
import bpy
import comune as C

NOME = 'D5-angolo-bambini'
TW, TD = 1.50, 1.10                 # tappeto
CW, CD, CH, CL = 0.70, 0.40, 0.36, 0.06   # cassa: larghezza, profondità, altezza del corpo, spessore coperchio


def _tappeto():
    p = []
    sp = 0.016
    cols = ['plastica_rossa', 'plastica_blu', 'plastica_gialla', 'plastica_verde', 'plastica_arancio', 'azzurro']
    nx, ny = 3, 2
    tx, ty = TW / nx, TD / ny
    for i in range(nx):
        for j in range(ny):
            x = -TW / 2 + tx * (i + 0.5)
            y = -TD / 2 + ty * (j + 0.5)
            p.append(C.box(f'piastrella{i}{j}', (tx - 0.012, ty - 0.012, sp), (x, y, sp / 2), cols[(i + 2 * j) % 6], smussa=0.006, seg=2))
            # dentini dell'incastro sul lato destro e su quello di dietro, del colore della piastrella
            if i < nx - 1:
                p.append(C.cil(f'dente_x{i}{j}', 0.05, sp, (x + tx / 2, y, sp / 2), cols[(i + 2 * j) % 6], smussa=0.004, seg=12))
            if j < ny - 1:
                p.append(C.cil(f'dente_y{i}{j}', 0.05, sp, (x, y + ty / 2, sp / 2), cols[(i + 2 * j) % 6], smussa=0.004, seg=12))
    return C.unisci('D5_Tappeto', p)


def _tavolino():
    p = []
    h, w, d = 0.48, 0.80, 0.55
    p.append(C.box('piano', (w, d, 0.04), (0, 0, h - 0.02), 'plastica_gialla', smussa=0.018, seg=3))
    p.append(C.box('bordo', (w + 0.016, d + 0.016, 0.024), (0, 0, h - 0.022), 'plastica_bianca', smussa=0.01, seg=2))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'gamba{sx}{sy}', 0.032, h - 0.04, (sx * (w / 2 - 0.07), sy * (d / 2 - 0.07), (h - 0.04) / 2), 'plastica_rossa', smussa=0.012, seg=12))
            p.append(C.cil(f'piede{sx}{sy}', 0.036, 0.02, (sx * (w / 2 - 0.07), sy * (d / 2 - 0.07), 0.01), 'plastica_bianca', smussa=0.006, seg=12))
    return C.unisci('D5_Tavolino', p)


def _seggiolina():
    p = []
    hs = 0.28
    p.append(C.box('seduta', (0.32, 0.30, 0.04), (0, -0.01, hs - 0.02), 'plastica_blu', smussa=0.016, seg=3))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'gamba{sx}{sy}', 0.022, hs - 0.04, (sx * 0.12, sy * 0.11, (hs - 0.04) / 2), 'plastica_verde', smussa=0.008, seg=10))
    for sx in (-1, 1):
        p.append(C.cil(f'ritto{sx}', 0.02, 0.22, (sx * 0.12, 0.125, hs + 0.1), 'plastica_verde', smussa=0.008, seg=10))
    p.append(C.box('schienale', (0.32, 0.04, 0.13), (0, 0.135, hs + 0.2), 'plastica_blu', smussa=0.016, seg=3, rot=(math.radians(-8), 0, 0)))
    return C.unisci('D5_Seggiolina', p)


def _cassa():
    p = []
    sp = 0.025
    # cassa di legno, con le pareti spesse e il fondo
    p.append(C.box_da('fondo', (-CW / 2, -CD / 2, 0.03), (CW / 2, CD / 2, 0.06), 'legno_chiaro', smussa=0.006))
    for nome, a, b in (('davanti', (-CW / 2, -CD / 2, 0.03), (CW / 2, -CD / 2 + sp, CH)),
                       ('dietro', (-CW / 2, CD / 2 - sp, 0.03), (CW / 2, CD / 2, CH)),
                       ('sx', (-CW / 2, -CD / 2, 0.03), (-CW / 2 + sp, CD / 2, CH)),
                       ('dx', (CW / 2 - sp, -CD / 2, 0.03), (CW / 2, CD / 2, CH))):
        p.append(C.box_da(f'parete_{nome}', a, b, 'legno_chiaro', smussa=0.008))
    # zoccolo e piedini
    p.append(C.box_da('zoccolo', (-CW / 2 + 0.02, -CD / 2 + 0.02, 0.0), (CW / 2 - 0.02, CD / 2 - 0.02, 0.04), 'legno_scuro', smussa=0.008))
    # il davanti dipinto: un pannello verde con tre pallini colorati
    p.append(C.box_da('pannello', (-CW / 2 + 0.05, -CD / 2 - 0.008, 0.08), (CW / 2 - 0.05, -CD / 2 + 0.002, CH - 0.05), 'plastica_verde', smussa=0.012, seg=3))
    for k, (col, x) in enumerate((('plastica_rossa', -0.18), ('plastica_gialla', 0.0), ('plastica_blu', 0.18))):
        p.append(C.cil(f'pallino{k}', 0.055, 0.012, (x, -CD / 2 - 0.012, (0.08 + CH - 0.05) / 2), col, asse='Y', smussa=0.004, seg=16))
    # maniglie a corda sui fianchi
    for s in (-1, 1):
        x = s * (CW / 2 + 0.006)
        p.append(C.tubo(f'maniglia{s}', [(x, -0.08, CH - 0.09), (x + s * 0.035, -0.05, CH - 0.13), (x + s * 0.035, 0.05, CH - 0.13), (x, 0.08, CH - 0.09)], 0.011, 'tela_grezza'))
    # metà fisse delle cerniere, dietro
    for x in (-0.22, 0.22):
        p.append(C.cil(f'cerniera{x}', 0.011, 0.06, (x, CD / 2 + 0.006, CH), 'ferro_medio', asse='X', smussa=0.003, seg=8))
    # dentro: qualche gioco che spunta
    p.append(C.sfera('palla_dentro', 0.09, (-0.17, 0.02, CH - 0.04), 'plastica_blu', seg=14))
    p.append(C.box('cubo_dentro', (0.09, 0.09, 0.09), (0.05, -0.05, CH - 0.08), 'plastica_rossa', smussa=0.012, rot=(0, 0, 0.4)))
    p.append(C.box('cubo_dentro2', (0.09, 0.09, 0.09), (0.18, 0.06, CH - 0.07), 'plastica_gialla', smussa=0.012, rot=(0.2, 0, -0.3)))
    p.append(C.box('pieno', (CW - 2 * sp, CD - 2 * sp, 0.18), (0, 0, CH - 0.2), 'cartone', smussa=0.01))
    cassa = C.unisci('D5_Cassa', p)

    q = []
    q.append(C.box_da('coperchio', (-CW / 2 - 0.01, -CD / 2 - 0.012, CH), (CW / 2 + 0.01, CD / 2 + 0.002, CH + CL), 'plastica_rossa', smussa=0.02, seg=3))
    q.append(C.box_da('presa', (-0.09, -CD / 2 - 0.03, CH + 0.012), (0.09, -CD / 2 - 0.008, CH + CL - 0.012), 'plastica_gialla', smussa=0.008))
    for x in (-0.15, 0.15):
        q.append(C.box_da(f'bandella{x}', (x - 0.025, CD / 2 - 0.08, CH + CL - 0.002), (x + 0.025, CD / 2 + 0.006, CH + CL + 0.004), 'ferro_medio', smussa=0.002))
    coperchio = C.unisci('D5_Coperchio', q, (0, CD / 2 + 0.006, CH))
    C.figlio(coperchio, cassa)
    return cassa, coperchio


def _palla():
    r = 0.11
    p = [C.sfera('palla', r, (0, 0, 0), 'plastica_rossa', seg=20)]
    p.append(C.toro('fascia', r * 0.985, 0.022, (0, 0, 0), 'plastica_gialla', schiaccia=0.6, seg=24))
    for s in (-1, 1):
        p.append(C.sfera(f'polo{s}', 0.04, (0, 0, s * (r - 0.02)), 'plastica_bianca', seg=12, scala=(1, 1, 0.55)))
    return C.unisci('D5_Palla', p)


def _cubi():
    """Tre cubi con le lettere, uno sull'altro (si raccolgono insieme)."""
    p = []
    l = 0.1
    dati = (('A', 'plastica_rossa', 0.0, 0.0), ('B', 'plastica_blu', 0.012, 0.3), ('C', 'plastica_gialla', -0.01, -0.25))
    for k, (lettera, col, dx, rz) in enumerate(dati):
        z = -1.5 * l + l * (k + 0.5)
        p.append(C.box(f'cubo{k}', (l, l, l), (dx, 0, z), col, smussa=0.014, seg=3, rot=(0, 0, rz)))
        # la lettera in rilievo sul davanti e sul fianco
        for a in (0, math.pi / 2):
            ang = rz + a
            d = l / 2 + 0.002
            loc = (dx + d * math.sin(ang), -d * math.cos(ang), z)
            p.append(C.testo(f'lettera{k}{a}', lettera, 0.07, 0.006, loc, (math.pi / 2, 0, ang), 'plastica_bianca', grassetto=0.004))
    return C.unisci('D5_Cubi', p)


def _camion():
    p = []
    # il davanti verso -Y; ingombro 0,32 × 0,15 × 0,15 m
    p.append(C.box('telaio', (0.11, 0.30, 0.03), (0, 0.0, -0.025), 'plastica_nera', smussa=0.008))
    p.append(C.box('cabina', (0.13, 0.10, 0.10), (0, -0.095, 0.03), 'plastica_rossa', smussa=0.025, seg=3))
    p.append(C.box('vetro', (0.11, 0.012, 0.045), (0, -0.146, 0.05), 'vetro_lente', smussa=0.008))
    for s in (-1, 1):
        p.append(C.box(f'finestrino{s}', (0.012, 0.06, 0.04), (s * 0.065, -0.095, 0.05), 'vetro_lente', smussa=0.006))
    p.append(C.box_da('cassone_fondo', (-0.07, -0.04, -0.015), (0.07, 0.155, 0.0), 'plastica_gialla', smussa=0.006))
    for nome, a, b in (('sx', (-0.07, -0.04, 0.0), (-0.058, 0.155, 0.05)), ('dx', (0.058, -0.04, 0.0), (0.07, 0.155, 0.05)),
                       ('dietro', (-0.07, 0.143, 0.0), (0.07, 0.155, 0.05)), ('avanti', (-0.07, -0.04, 0.0), (0.07, -0.028, 0.06))):
        p.append(C.box_da(f'sponda_{nome}', a, b, 'plastica_gialla', smussa=0.005))
    for s in (-1, 1):
        for y in (-0.095, 0.095):
            p.append(C.cil(f'ruota{s}{y}', 0.035, 0.03, (s * 0.07, y, -0.04), 'gomma_nera', asse='X', smussa=0.008, seg=14))
            p.append(C.cil(f'mozzo{s}{y}', 0.016, 0.034, (s * 0.07, y, -0.04), 'plastica_bianca', asse='X', smussa=0.004, seg=10))
    for s in (-1, 1):
        p.append(C.sfera(f'faro{s}', 0.014, (s * 0.04, -0.15, 0.0), 'luce_gialla', seg=10, scala=(1, 0.5, 1)))
    return C.unisci('D5_Camion', p, (0, 0, 0.0))


def _orsetto():
    p = []
    # 0,30 m da seduto; guarda verso -Y; centro dell'oggetto all'origine
    col, chiaro = 'cartone', 'tela_grezza'
    z0 = -0.15
    p.append(C.sfera('pancia', 0.085, (0, 0, z0 + 0.09), col, seg=16, scala=(1, 0.9, 1.1)))
    p.append(C.sfera('pancia_chiara', 0.055, (0, -0.045, z0 + 0.085), chiaro, seg=14, scala=(1, 0.5, 1.15)))
    p.append(C.sfera('testa', 0.07, (0, -0.005, z0 + 0.225), col, seg=16))
    p.append(C.sfera('muso', 0.032, (0, -0.065, z0 + 0.212), chiaro, seg=12, scala=(1.1, 0.8, 0.85)))
    p.append(C.sfera('naso', 0.012, (0, -0.092, z0 + 0.222), 'inchiostro', seg=10))
    for s in (-1, 1):
        p.append(C.sfera(f'orecchio{s}', 0.026, (s * 0.055, 0.0, z0 + 0.285), col, seg=12, scala=(1, 0.6, 1)))
        p.append(C.sfera(f'orecchio_in{s}', 0.015, (s * 0.055, -0.012, z0 + 0.284), chiaro, seg=10, scala=(1, 0.5, 1)))
        p.append(C.sfera(f'occhio{s}', 0.01, (s * 0.027, -0.06, z0 + 0.245), 'inchiostro', seg=10))
        p.append(C.sfera(f'braccio{s}', 0.03, (s * 0.085, -0.03, z0 + 0.11), col, seg=12, scala=(1, 1, 1.7)))
        p.append(C.sfera(f'gamba{s}', 0.036, (s * 0.05, -0.07, z0 + 0.035), col, seg=12, scala=(1, 1.6, 1)))
        p.append(C.sfera(f'pianta{s}', 0.022, (s * 0.05, -0.125, z0 + 0.04), chiaro, seg=10, scala=(1, 0.4, 1)))
    p.append(C.toro('fiocco_collo', 0.05, 0.01, (0, -0.005, z0 + 0.165), 'stoffa_rossa', seg=20))
    for s in (-1, 1):
        p.append(C.sfera(f'fiocco{s}', 0.02, (s * 0.022, -0.055, z0 + 0.165), 'stoffa_rossa', seg=10, scala=(1.2, 0.5, 0.8)))
    return C.unisci('D5_Orsetto', p)


def _copia(ob, nome):
    c = ob.copy()
    c.name = nome
    bpy.data.collections['Anteprima (non si esporta)'].objects.link(c)
    return c


def costruisci(contorno=True):
    C.collezione('D5 Angolo bambini')
    tappeto = _tappeto()
    tavolino = _tavolino()
    seggiolina = _seggiolina()
    cassa, coperchio = _cassa()
    palla, cubi, camion, orsetto = _palla(), _cubi(), _camion(), _orsetto()
    radici = [tappeto, tavolino, seggiolina, cassa, palla, cubi, camion, orsetto]

    cont = []
    if contorno:
        cont = C.plastico(-1.0, -0.95, 1.05, 0.95, muri=('N', 'W'), alto=1.3, zoccolo=1.0)
        cont.append(_copia(seggiolina, 'seggiolina_2'))

    def posa():
        tappeto.location = (0.1, -0.1, 0)
        tavolino.location = (0.25, -0.25, 0.016)
        seggiolina.location = (0.27, 0.16, 0.016)
        seggiolina.rotation_euler.z = math.radians(8)
        if contorno:
            cont[-1].location = (-0.40, -0.22, 0.016)
            cont[-1].rotation_euler.z = math.radians(96)
        cassa.location = (-0.55, 0.66, 0)
        coperchio.rotation_euler.x = math.radians(-95)
        palla.location = (-0.45, -0.55, 0.11 + 0.016)
        cubi.location = (0.78, 0.25, 0.15 + 0.016)
        cubi.rotation_euler.z = math.radians(-20)
        camion.location = (0.62, -0.62, 0.075 + 0.016)
        camion.rotation_euler.z = math.radians(-35)
        orsetto.location = (0.2, -0.25, 0.48 + 0.15)
        orsetto.rotation_euler.z = math.radians(15)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'coperchio': coperchio},
        'viste': [dict(nome='', azimut=30, quota=26, lente=50, posa=posa, inquadra=radici + [coperchio] + cont, margine=0.94, lato=(1200, 1000))],
    }
