# C9 · Quadro elettrico a parete (baia di carico / officina): cassetta d'acciaio grigia 0,60 × 0,80 × 0,22 m appesa
# con il fondo a 1,00 m da terra, sportello con l'oblò fumé e il cartello giallo di pericolo, dentro tre file di
# interruttori. Sul fianco destro la grande leva dell'interruttore generale: abbassarla toglie corrente
# (ed è così che il capo d'arte esce dall'officina). I tubi dei cavi salgono nella canalina a muro (fino a 2,37 m).
#
# Oggetti per il gioco (origine sul muro, piano y = 0, a livello del pavimento; il quadro sporge verso -Y):
#   C9_Quadro       fisso
#     C9_Sportello  perno sulla cerniera a sinistra: si apre ruotando su Z da 0 a -110°
#     C9_Generale   leva sul fianco destro, perno sul suo asse: in su è acceso; si stacca la corrente
#                   ruotandola su X da 0 a +140° (la leva viene avanti e si abbassa)
import math
import bmesh
import comune as C

NOME = 'C9-quadro-elettrico'
W, H, D = 0.60, 0.80, 0.22
Z0 = 1.00
YF = -D                         # faccia davanti della cassetta

C.colori({
    'c9_quadro':  ('#C8CCC6', 0.50, 0),
    'c9_fume':    ('#7D93A3', 0.10, 0, 0.35),
    'c9_piastra': ('#D7B46A', 0.60, 0),
})


def _piatto(nome, punti, x, z, y0, y1, mat):
    """Poligono (u, v) estruso fra y0 e y1 nel piano verticale XZ (u → X, v → Z)."""
    bm = bmesh.new()
    vs = [bm.verts.new((x + u, y0, z + v)) for u, v in punti]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for e in r['geom']:
        if isinstance(e, bmesh.types.BMVert):
            e.co.y = y1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _cartello(x, z, y, lato, p):
    """Triangolo giallo col bordo nero e il fulmine."""
    h = lato * math.sqrt(3) / 2
    tri = lambda s: [(-s / 2, -s * math.sqrt(3) / 6), (s / 2, -s * math.sqrt(3) / 6), (0, s * math.sqrt(3) / 3)]
    p.append(_piatto('cartello_bordo', tri(lato), x, z, y, y - 0.004, 'inchiostro'))
    p.append(_piatto('cartello_giallo', tri(lato * 0.8), x, z, y - 0.004, y - 0.006, 'giallo_sicurezza'))
    k = lato / 0.16
    fulmine = [(0.012, 0.045), (-0.02, -0.002), (0.0, -0.002), (-0.014, -0.045), (0.022, 0.006), (0.002, 0.006), (0.016, 0.045)]
    p.append(_piatto('fulmine', [(u * k, v * k) for u, v in fulmine], x, z - 0.004 * k, y - 0.006, y - 0.008, 'inchiostro'))


def costruisci(contorno=True):
    C.collezione('C9 Quadro elettrico')
    p = []
    a = W / 2
    # cassetta cava, aperta davanti
    cassa = C.box_da('cassa', (-a, YF, Z0), (a, 0, Z0 + H), 'c9_quadro', smussa=0.012, seg=2)
    C.buca(cassa, 'vano', (W - 0.04, D, H - 0.04), (0, YF, Z0 + H / 2))
    p.append(cassa)
    p.append(C.box_da('piastra', (-a + 0.03, -0.03, Z0 + 0.03), (a - 0.03, -0.02, Z0 + H - 0.03), 'c9_piastra', smussa=0.004, seg=1))
    # tre file di interruttori dietro le mostrine
    for r, z in enumerate((Z0 + 0.62, Z0 + 0.42, Z0 + 0.22)):
        p.append(C.box_da(f'guida{r}', (-a + 0.04, -0.06, z - 0.02), (a - 0.04, -0.03, z + 0.02), 'ferro_medio', smussa=0.003, seg=1))
        p.append(C.box_da(f'mostrina{r}', (-a + 0.03, -0.12, z - 0.09), (a - 0.03, -0.11, z - 0.035), 'plastica_bianca', smussa=0.004, seg=1))
        p.append(C.box_da(f'mostrina_alta{r}', (-a + 0.03, -0.12, z + 0.035), (a - 0.03, -0.11, z + 0.09), 'plastica_bianca', smussa=0.004, seg=1))
        moduli = ([(-0.215, 0.07)] + [(-0.143 + j * 0.036, 0.034) for j in range(10)]) if r == 0 else [(-0.215 + j * 0.036, 0.034) for j in range(12)]
        for k, (x0, larg) in enumerate(moduli):
            p.append(C.box_da(f'interruttore{r}{k}', (x0, -0.125, z - 0.035), (x0 + larg - 0.003, -0.05, z + 0.035), 'plastica_bianca', smussa=0.003, seg=1))
            diff = r == 0 and k == 0                 # differenziale generale, col tasto di prova
            giu = r == 2 and k == 7                  # uno è già scattato
            xm = x0 + larg / 2 - 0.0015
            p.append(C.box_da(f'levetta{r}{k}', (xm - 0.009, -0.148, z - (0.024 if giu else -0.002)), (xm + 0.009, -0.125, z + (-0.002 if giu else 0.024)),
                              'plastica_blu' if diff else 'plastica_nera', smussa=0))
            if diff:
                p.append(C.box_da('tasto_prova', (x0 + 0.045, -0.132, z - 0.025), (x0 + 0.06, -0.125, z - 0.012), 'plastica_gialla', smussa=0.002, seg=1))
        # targhette scritte a mano sotto ogni fila
        p.append(C.box_da(f'etichette{r}', (-a + 0.05, -0.124, z - 0.075), (a - 0.05, -0.12, z - 0.055), 'carta', smussa=0, seg=1))
    # morsettiera e cavi in basso
    for k in range(10):
        x = -0.2 + k * 0.045
        p.append(C.box_da(f'morsetto{k}', (x - 0.016, -0.07, Z0 + 0.06), (x + 0.016, -0.03, Z0 + 0.1), 'plastica_grigia' if k % 3 else 'plastica_blu', smussa=0.002, seg=1))
    # tubi dei cavi che salgono nella canalina a muro, con le fascette
    zc = Z0 + H + 0.45
    for k, x in enumerate((-0.16, 0.0, 0.16)):
        p.append(C.cil(f'tubo{k}', 0.025, 0.46, (x, -0.06, Z0 + H + 0.23), 'plastica_grigia', seg=10))
        p.append(C.cil(f'raccordo{k}', 0.032, 0.035, (x, -0.06, Z0 + H + 0.016), 'plastica_nera', seg=10))
        p.append(C.box_da(f'fascetta{k}', (x - 0.035, -0.09, Z0 + H + 0.24), (x + 0.035, 0, Z0 + H + 0.264), 'ferro_medio', smussa=0.004, seg=1))
    p.append(C.box_da('canalina', (-0.5, -0.11, zc), (0.5, 0, zc + 0.12), 'plastica_grigia', smussa=0.01, seg=1))
    p.append(C.box_da('canalina_coperchio', (-0.5, -0.118, zc + 0.01), (0.5, -0.108, zc + 0.11), 'plastica_bianca', smussa=0.004, seg=1))
    # cerniere fisse e sede della leva sul fianco destro, coi bollini acceso/spento
    for z in (Z0 + 0.12, Z0 + H - 0.12):
        p.append(C.cil(f'cerniera{z}', 0.012, 0.06, (-a - 0.005, YF - 0.012, z - 0.035), 'ferro_medio', seg=8))
    xl, zl = a, Z0 + 0.52
    p.append(C.box_da('sede_leva', (xl - 0.005, -0.17, zl - 0.12), (xl + 0.05, -0.05, zl + 0.12), 'c9_quadro', smussa=0.012, seg=2))
    p.append(C.cil('bollino_acceso', 0.016, 0.006, (xl + 0.052, -0.08, zl + 0.085), 'led_verde', asse='X', seg=10))
    p.append(C.cil('bollino_spento', 0.016, 0.006, (xl + 0.052, -0.08, zl - 0.085), 'led_rosso', asse='X', seg=10))
    quadro = C.unisci('C9_Quadro', p, (0, 0, 0))

    # sportello con l'oblò fumé, la serratura e il cartello
    q = []
    y1 = YF - 0.002
    sp = C.box_da('sportello', (-a, y1 - 0.025, Z0), (a, y1, Z0 + H), 'c9_quadro', smussa=0.012, seg=2)
    C.buca(sp, 'oblo', (0.42, 0.2, 0.36), (0.0, y1, Z0 + 0.44))
    q.append(sp)
    q.append(C.box_da('vetro', (-0.22, y1 - 0.016, Z0 + 0.25), (0.22, y1 - 0.008, Z0 + 0.63), 'c9_fume', smussa=0.004, seg=1))
    q.append(C.box_da('guarnizione_oblo', (-0.225, y1 - 0.004, Z0 + 0.245), (0.225, y1 + 0.004, Z0 + 0.635), 'gomma_nera', smussa=0.002, seg=1))
    _cartello(0.0, Z0 + 0.715, y1 - 0.025, 0.12, q)
    q.append(C.cil('serratura', 0.02, 0.03, (a - 0.05, y1 - 0.035, Z0 + 0.44), 'acciaio_anello', asse='Y', smussa=0.004, seg=12))
    q.append(C.box_da('toppa', (a - 0.054, y1 - 0.052, Z0 + 0.425), (a - 0.046, y1 - 0.048, Z0 + 0.455), 'inchiostro', smussa=0))
    for z in (Z0 + 0.12, Z0 + H - 0.12):
        q.append(C.cil(f'cerniera_m{z}', 0.012, 0.06, (-a - 0.005, YF - 0.012, z + 0.035), 'ferro_medio', seg=8))
    sportello = C.unisci('C9_Sportello', q, (-a - 0.005, YF - 0.012, 0))

    # leva dell'interruttore generale
    r = []
    yl = -0.11
    r.append(C.cil('mozzo', 0.045, 0.04, (xl + 0.07, yl, zl), 'ferro_scuro', asse='X', smussa=0.008, seg=14))
    inc = math.radians(20)
    lb = 0.26
    r.append(C.box('braccio', (0.03, 0.035, lb), (xl + 0.075, yl - math.sin(inc) * lb / 2, zl + math.cos(inc) * lb / 2), 'ferro_medio', smussa=0.01, seg=2, rot=(inc, 0, 0)))
    r.append(C.cil('pomo', 0.032, 0.09, (xl + 0.075, yl - math.sin(inc) * lb, zl + math.cos(inc) * lb), 'rosso_sicurezza', asse='X', smussa=0.012, seg=12))
    generale = C.unisci('C9_Generale', r, (xl + 0.07, yl, zl))
    C.figlio(sportello, quadro)
    C.figlio(generale, quadro)

    cont = []
    if contorno:
        cont = C.plastico(-0.8, -0.8, 0.8, 0.0, muri=('N',), alto=2.5, zoccolo=1.2)

    def posa(aperto):
        def f():
            sportello.rotation_euler.z = math.radians(-105 if aperto else 0)
            generale.rotation_euler.x = math.radians(140 if aperto else 0)
        return f

    tutti = [quadro, sportello, generale]
    return {
        'nome': NOME, 'radici': [quadro], 'contorno': cont, 'pezzi': {'sportello': sportello, 'generale': generale},
        'viste': [
            dict(nome='chiuso', azimut=30, quota=10, lente=55, posa=posa(False), inquadra=tutti, margine=0.86, lato=(1100, 1100)),
            dict(nome='aperto', azimut=24, quota=8, lente=55, posa=posa(True), inquadra=tutti, margine=0.86, lato=(1100, 1100)),
        ],
    }
