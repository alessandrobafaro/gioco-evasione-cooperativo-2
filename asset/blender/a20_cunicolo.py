# A20 · Cunicolo impianti (sotterraneo, dal gruppo elettrogeno alla portineria, 36 m, con un ramo al tombino del cortile).
# Sezione netta 1,20 × 1,80 m in cemento (pareti e solette da 20 cm, pavimento più scuro con la canaletta).
# Tutti gli impianti stanno sulla parete di sinistra (+Y, guardando verso +X): in basso i tubi su staffe a binario
# (scarico grigio, acqua azzurra, antincendio rossa), in mezzo le plafoniere stagne, in alto la passerella dei cavi.
# La parete di destra resta libera: di lì si passa.
#
# Oggetti per il gioco (tre radici, tutte esportate nell'origine; origine sul pavimento finito, z = 0):
#   A20_Dritto    modulo dritto lungo 2,00 m sull'asse X (teste aperte a x = ±1,00), origine al centro.
#   A20_Curva     camera d'angolo 1,60 × 1,60 aperta su -X e su +Y (curva a sinistra); origine al centro della
#                 camera, dove si incontrano gli assi. Le teste sono a x = -0,80 e y = +0,80: il modulo dritto che
#                 riparte va ruotato di 90°.
#   A20_Pozzetto  fondo cieco 1,60 × 1,60 aperto solo su -X, con il pozzo 0,70 × 0,70 che sale fino al cortile:
#                 la bocca del pozzo è a z = +3,50 (il cortile è 3,50 m sopra il pavimento del cunicolo), centrata in
#                 (x = +0,25, y = 0); lì si posa il tombino A18. Pioli arancioni sulla parete +X, ogni 30 cm.
# L'anteprima è in sezione (soletta, parete libera e mezzo pozzo tolti) solo per far vedere dentro.
import math
from mathutils import Vector
import comune as C

NOME = 'A20-cunicolo'
LI, HI, SP = 1.20, 1.80, 0.20   # larghezza, altezza netta, spessore di pareti e solette
A = LI / 2
HP = 3.50                       # dal pavimento del cunicolo al cortile
TUBI = [(0.11, 0.30, 'ferro_medio'), (0.07, 0.68, 'azzurro'), (0.06, 1.00, 'rosso_sicurezza')]   # raggio, quota, colore
ZP = 1.52                       # quota della passerella dei cavi
ZL = 1.28                       # quota delle plafoniere
CAVI = [(0.024, 'gomma_nera'), (0.02, 'plastica_arancio'), (0.026, 'gomma_nera'), (0.018, 'plastica_grigia')]
XQ, LQ = 0.25, 0.70             # centro e luce del pozzo (pozzetto)


def asta(nome, p0, p1, r, mat, seg=10):
    """Tondino dritto da p0 a p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C.cil(nome, r, d.length, tuple((p0 + p1) / 2), mat, seg=seg)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def y_tubo(r):
    return A - 0.06 - r


def guscio(pref, x0, x1, y0, y1, p, pareti, soffitto=True, buco=None, basse=''):
    """Pavimento, soletta e pareti di una camera rettangolare (misure nette). pareti: lati chiusi fra 'n','s','e','w'.
    buco: (x0, x1, y0, y1) foro nella soletta. basse: pareti tagliate a 0,5 m (solo per la sezione)."""
    p.append(C.box_da(f'{pref}_pavimento', (x0 - SP, y0 - SP, -SP), (x1 + SP, y1 + SP, 0), 'cemento_scuro', smussa=0.01))
    if soffitto:
        if buco is None:
            p.append(C.box_da(f'{pref}_soletta', (x0 - SP, y0 - SP, HI), (x1 + SP, y1 + SP, HI + SP), 'cemento', smussa=0.01))
        else:
            bx0, bx1, by0, by1 = buco
            for nome, q0, q1 in (('a', (x0 - SP, y0 - SP), (bx0, y1 + SP)), ('b', (bx1, y0 - SP), (x1 + SP, y1 + SP)),
                                 ('c', (bx0, y0 - SP), (bx1, by0)), ('d', (bx0, by1), (bx1, y1 + SP))):
                p.append(C.box_da(f'{pref}_soletta_{nome}', (q0[0], q0[1], HI), (q1[0], q1[1], HI + SP), 'cemento', smussa=0.01))
    lati = {'n': ((x0 - SP, y1), (x1 + SP, y1 + SP)), 's': ((x0 - SP, y0 - SP), (x1 + SP, y0)),
            'e': ((x1, y0 - SP), (x1 + SP, y1 + SP)), 'w': ((x0 - SP, y0 - SP), (x0, y1 + SP))}
    for k in pareti:
        q0, q1 = lati[k]
        p.append(C.box_da(f'{pref}_parete_{k}', (q0[0], q0[1], 0), (q1[0], q1[1], 0.5 if k in basse else HI), 'cemento', smussa=0.01))


def canaletta(pref, x0, x1, p):
    p.append(C.box_da(f'{pref}_canaletta', (x0, -0.12, -0.004), (x1, 0.0, 0.002), 'cemento', smussa=0))
    p.append(C.box_da(f'{pref}_fondo_can', (x0, -0.1, -0.006), (x1, -0.02, 0.003), 'ferro_scuro', smussa=0))


def staffa_tubi(pref, x, p, y_muro=A):
    """Binario verticale sulla parete +Y con i collari dei tubi."""
    p.append(C.box_da(f'{pref}_binario', (x - 0.025, y_muro - 0.045, 0.12), (x + 0.025, y_muro, 1.2), 'ferro_scuro', smussa=0.005))
    for r, z, _ in TUBI:
        y = y_tubo(r)
        p.append(C.box_da(f'{pref}_braccio{z}', (x - 0.02, y, z - 0.015), (x + 0.02, y_muro - 0.045, z + 0.015), 'ferro_scuro', smussa=0.004))
        p.append(C.toro(f'{pref}_collare{z}', r + 0.012, 0.012, (x, y, z), 'ferro_scuro', rot=(0, math.pi / 2, 0), seg=16))


def plafoniera(pref, c, verso, p):
    """Plafoniera stagna ovale sulla parete, con la griglia di protezione. verso: normale della parete (verso l'interno)."""
    c, v = Vector(c), Vector(verso)
    rot = (0, 0, math.atan2(v.y, v.x) - math.pi / 2)
    b = C.box(f'{pref}_corpo', (0.36, 0.08, 0.14), tuple(c + v * 0.04), 'plastica_grigia', smussa=0.03, seg=3, rot=rot)
    l = C.box(f'{pref}_vetro', (0.3, 0.05, 0.09), tuple(c + v * 0.085), 'luce_gialla', smussa=0.025, seg=3, rot=rot)
    p += [b, l]
    lat = Vector((-v.y, v.x, 0))
    for dz in (-0.03, 0.0, 0.03):
        g = asta(f'{pref}_griglia{dz}', c + v * 0.115 + lat * 0.15 + Vector((0, 0, dz)), c + v * 0.115 - lat * 0.15 + Vector((0, 0, dz)), 0.006, 'ferro_scuro', seg=6)
        p.append(g)


def passerella(pref, punti, p):
    """Passerella dei cavi (fondo forato e sponde) lungo una spezzata di punti a terra (x, y), a quota ZP,
    con i cavi dentro."""
    w = 0.30
    for i, (a, b) in enumerate(zip(punti, punti[1:])):
        a, b = Vector((a[0], a[1], ZP)), Vector((b[0], b[1], ZP))
        d = (b - a)
        L = d.length
        ang = math.atan2(d.y, d.x)
        m = (a + b) / 2
        p.append(C.box(f'{pref}_fondo{i}', (L + w, w, 0.012), tuple(m), 'acciaio_zincato', smussa=0.003, rot=(0, 0, ang)))
        lat = Vector((-d.y, d.x, 0)) / L
        for s in (-1, 1):
            p.append(C.box(f'{pref}_sponda{i}{s}', (L + w, 0.01, 0.07), tuple(m + lat * s * w / 2 + Vector((0, 0, 0.035))), 'acciaio_zincato', smussa=0.003, rot=(0, 0, ang)))
    for k, (r, mat) in enumerate(CAVI):
        off = -0.10 + k * 0.065
        pts = []
        for j, q in enumerate(punti):
            q = Vector((q[0], q[1], ZP + 0.008 + r))
            pts.append(q)
        # i cavi stanno dentro la passerella, spostati di lato in modo uguale in tutti i tratti
        lat0 = Vector((-(punti[1][1] - punti[0][1]), punti[1][0] - punti[0][0], 0)).normalized()
        sp = [pt + lat0 * off for pt in pts]
        if len(punti) > 2:
            lat1 = Vector((-(punti[2][1] - punti[1][1]), punti[2][0] - punti[1][0], 0)).normalized()
            sp[1] = pts[1] + (lat0 + lat1) * off
            sp[2] = pts[2] + lat1 * off
        p.append(C.tubo(f'{pref}_cavo{k}', [tuple(v) for v in sp], r, mat))


def mensole_passerella(pref, punti_muro, p):
    """Mensole a muro della passerella: (x, y_muro, verso) con verso la direzione dal muro all'interno."""
    for i, (x, y, v) in enumerate(punti_muro):
        v = Vector(v)
        a = Vector((x, y, ZP - 0.02))
        b = a + v * 0.36
        p.append(asta(f'{pref}_mensola{i}', a, b, 0.016, 'ferro_scuro', seg=8))
        p.append(asta(f'{pref}_saetta{i}', a + Vector((0, 0, -0.22)), a + v * 0.24, 0.012, 'ferro_scuro', seg=8))


def _dritto(nome, sezione=False):
    p = []
    L = 2.0
    guscio('g', -L / 2, L / 2, -A, A, p, 'ns', not sezione, basse='s' if sezione else '')
    canaletta('c', -L / 2, L / 2, p)
    for r, z, mat in TUBI:
        p.append(C.cil(f'tubo{z}', r, L, (0, y_tubo(r), z), mat, asse='X', seg=16))
        p.append(C.cil(f'manicotto{z}', r + 0.014, 0.08, (0, y_tubo(r), z), mat, asse='X', seg=16))
    for x in (-0.55, 0.55):
        staffa_tubi(f's{x}', x, p)
    plafoniera('luce', (0.0, A, ZL), (0, -1, 0), p)
    p.append(asta('corrugato', (-L / 2, A - 0.025, 1.74), (L / 2, A - 0.025, 1.74), 0.014, 'plastica_grigia', seg=8))
    passerella('pc', [(-L / 2, A - 0.18), (L / 2, A - 0.18)], p)
    mensole_passerella('mp', [(-0.55, A, (0, -1, 0)), (0.55, A, (0, -1, 0))], p)
    return C.unisci(nome, p)


def _curva(nome, sezione=False):
    p = []
    h = A
    guscio('g', -h, h, -h, h, p, '', not sezione)
    # pareti esterne (+X e -Y) e il pilastrino nell'angolo interno
    p.append(C.box_da('parete_e', (h, -h - SP, 0), (h + SP, h + SP, 0.5 if sezione else HI), 'cemento', smussa=0.01))
    p.append(C.box_da('parete_s', (-h - SP, -h - SP, 0), (h, -h, HI), 'cemento', smussa=0.01))
    p.append(C.box_da('pilastrino', (-h - SP, h, 0), (-h, h + SP, HI), 'cemento', smussa=0.01))
    # canaletta che gira
    p.append(C.box_da('canaletta_a', (-h - SP, -0.12, -0.004), (0.0, 0.0, 0.002), 'cemento', smussa=0))
    p.append(C.box_da('canaletta_b', (-0.12, -0.12, -0.004), (0.0, h + SP, 0.002), 'cemento', smussa=0))
    # tubi: lungo la parete interna, girano con una curva
    for r, z, mat in TUBI:
        y = y_tubo(r)
        x = -y
        rr = 0.28
        p.append(C.tubo(f'tubo{z}', [(-h - SP, y, z), (x - rr, y, z), (x - rr * 0.29, y - rr * 0.29, z), (x, y + rr, z), (x, h + SP, z)], r, mat, seg=14))
    plafoniera('luce', (0.0, -h, ZL), (0, 1, 0), p)
    # passerella sopra i tubi, che gira nell'angolo interno
    yc = A - 0.18
    xc = -yc
    passerella('pc', [(-h - SP, yc), (xc, yc), (xc, h + SP)], p)
    p.append(asta('corrugato', (-h - SP, A - 0.025, 1.74), (-A + 0.025, A - 0.025, 1.74), 0.014, 'plastica_grigia', seg=8))
    return C.unisci(nome, p)


def _pozzetto(nome, sezione=False):
    p = []
    h = A
    b = (XQ - LQ / 2, XQ + LQ / 2, -LQ / 2, LQ / 2)
    guscio('g', -h, h, -h, h, p, 'nse', soffitto=not sezione, buco=b, basse='s' if sezione else '')
    if sezione:
        # nella sezione resta la metà lontana della soletta
        p.append(C.box_da('soletta_n', (-h - SP, LQ / 2, HI), (h + SP, h + SP, HI + SP), 'cemento', smussa=0.01))
    # pozzo che sale fino al cortile
    zq0 = HI
    q = {'n': ((b[0] - SP, b[3]), (b[1], b[3] + SP)), 's': ((b[0] - SP, b[2] - SP), (b[1], b[2])),
         'w': ((b[0] - SP, b[2]), (b[0], b[3]))}
    for k, (q0, q1) in q.items():
        if sezione and k in ('s', 'w'):
            continue
        p.append(C.box_da(f'pozzo_{k}', (q0[0], q0[1], zq0), (q1[0], q1[1], HP), 'cemento', smussa=0.01))
    p.append(C.box_da('pozzo_e', (b[1], b[2] - SP, zq0), (b[1] + SP, b[3] + SP, HP), 'cemento', smussa=0.01))
    canaletta('c', -h - SP, h, p)
    # pioli a U sulla parete +X, dal pavimento alla bocca
    xm = h
    for k in range(11):
        z = 0.38 + k * 0.30
        if z > HP - 0.15:
            break
        p.append(asta(f'piolo{k}', (xm - 0.15, -0.17, z), (xm - 0.15, 0.17, z), 0.016, 'plastica_arancio', seg=10))
        for s in (-1, 1):
            p.append(asta(f'gamba{k}{s}', (xm - 0.15, s * 0.17, z), (xm, s * 0.17, z + 0.02), 0.016, 'plastica_arancio', seg=10))
    # tubi che finiscono entrando nella parete +Y; passerella che finisce in una scatola di derivazione
    for r, z, mat in TUBI:
        y = y_tubo(r)
        p.append(C.tubo(f'tubo{z}', [(-h - SP, y, z), (-0.25, y, z), (-0.05, y + 0.06, z), (0.0, h + 0.05, z)], r, mat, seg=14))
    plafoniera('luce', (-0.5, h, ZL), (0, -1, 0), p)
    passerella('pc', [(-h - SP, A - 0.18), (-0.3, A - 0.18)], p)
    mensole_passerella('mp', [(-0.55, A, (0, -1, 0))], p)
    p.append(C.box_da('scatola', (-0.05, A - 0.12, 1.36), (0.3, A, 1.76), 'plastica_grigia', smussa=0.02))
    for k, (r, mat) in enumerate(CAVI):
        off = -0.10 + k * 0.065
        y = A - 0.18 + off
        p.append(C.tubo(f'cavo{k}', [(-0.3, y, ZP + 0.01 + r), (-0.18, y, ZP + 0.03), (-0.05, A - 0.06, 1.45 + k * 0.06)], r, mat))
    return C.unisci(nome, p)


def costruisci(contorno=True):
    C.collezione('A20 Cunicolo')
    dritto = _dritto('A20_Dritto')
    curva = _curva('A20_Curva')
    pozz = _pozzetto('A20_Pozzetto')
    radici = [dritto, curva, pozz]

    cont = []
    sez = {}
    if contorno:
        # gli stessi pezzi senza soletta (e con il pozzo aperto), solo per l'anteprima in sezione
        C.collezione('Anteprima (non si esporta)')
        sez['dritto'] = _dritto('sez_dritto', sezione=True)
        sez['curva'] = _curva('sez_curva', sezione=True)
        sez['pozzetto'] = _pozzetto('sez_pozzetto', sezione=True)
        cont += list(sez.values())
        cont.append(C.manichino((0.2, -0.1, 0)))

    def posa():
        for o in radici:
            o.hide_render = True
        sez['pozzetto'].location = (1.8, 0, 0)
        sez['dritto'].location = (0, 0, 0)
        sez['curva'].location = (-1.8, 0, 0)
        sez['curva'].rotation_euler.z = -math.pi / 2

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=18, quota=42, lente=45, posa=posa, inquadra=cont, margine=0.94, lato=(1400, 1000))],
    }
