# B13 · Posto agente del reparto di isolamento (sotterraneo, di fronte alle quattro celle). Dalla pianta: bancone
# 2,20 × 0,80 m con la sedia, pensile 2,40 × 0,30 m sul muro dietro, quadro delle chiavi lungo 1,00 m sul muro di lato.
# Sul bancone quattro monitor piccoli, uno per cella ("CELLA 1…4", ognuno con la sua cella vista dall'alto
# nell'angolo: branda di cemento, turca, e in due celle il detenuto), il registro e il telefono interno.
# Sul pensile i faldoni, la radio nella base di ricarica e la cassetta del pronto soccorso.
# La sedia è quella del box agenti (B7_Sedia): qui non si rifà.
#
# Oggetti per il gioco:
#   B13_Bancone        origine a terra al centro; l'agente siede dal lato -Y, i monitor guardano -Y; piano a 0,76 m.
#                      Gli schermi hanno luce propria (materiali b13_*).
#   B13_Cassetto_1…3   figli del bancone: i cassetti della cassettiera a destra (1 in alto, 3 in basso, il più alto).
#                      Origine al centro della faccia davanti del frontale; scorrono su -Y da 0 a 0,50 m. Dentro:
#                      1 i moduli e la penna, 2 la torcia, 3 un faldone coricato
#   B13_Mensola        pensile aperto 2,40 × 0,30 × 0,40 m: origine sul muro (y = 0) al centro del retro, sporge
#                      verso -Y; va con il centro a circa 1,65 m da terra.
#   B13_QuadroChiavi   tavola di legno 1,00 × 0,42 m: origine sul muro (y = 0) al centro, sporge verso -Y; va con il
#                      centro a circa 1,50 m da terra.
#   B13_Chiave_1…5     figlie del quadro, origine nel punto in cui sono appese al gancio (si tolgono, o dondolano su
#                      X e Y). 1–4 le celle (ottone, cartellino giallo con il numero), 5 il cancello del reparto
#                      (acciaio, più grossa, cartellino rosso).
import math
import bpy, bmesh
import comune as C
from f14_radio_sala_controllo import parti_radio

NOME = 'B13-posto-agente-isolamento'
BW, BD, HB = 2.20, 0.80, 0.76         # bancone
MW, MP, MA = 2.40, 0.30, 0.40         # pensile
QW, QH = 1.00, 0.42                   # quadro delle chiavi
SW, SH = 0.40, 0.30                   # cassa di un monitor
XM = (-0.78, -0.26, 0.26, 0.78)       # centri dei monitor
DAVANTI = (math.pi / 2, 0, 0)

C.colori({
    'b13_muro':      ('#BDEEF8', 0.20, 1.2),
    'b13_lato':      ('#7FC6DA', 0.20, 1.0),
    'b13_pavimento': ('#3B8DA6', 0.20, 1.0),
    'b13_sagoma':    ('#24485A', 0.20, 0.4),
})


# ---------------------------------------------------------------- attrezzi di questo file
def scritta(nome, s, alto, loc, rot, mat, res=2):
    """Scritta piatta (una faccia sola, pochi triangoli): va staccata di un paio di millimetri dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = res
    tmp = bpy.data.objects.new(nome + '_t', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def poligono(nome, punti, y, mat):
    """Faccia piatta nel piano y, rivolta verso -Y: punti [(x, z), ...] (i disegni dentro gli schermi)."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, z)) for x, z in punti])
    bm.normal_update()
    if f.normal.y > 0:
        f.normal_flip()
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva: per il cordone del telefono."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 1
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, p in zip(sp.bezier_points, punti):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = passi
    tmp = bpy.data.objects.new(nome + '_curva', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    return ob


def anello(nome, R, r, loc, mat, rot=(0, 0, 0)):
    """Toro leggero (pochi segmenti) per gli anelli delle chiavi."""
    return C._oggetto(nome, C._toro(R, r, 12, 6), mat, loc, rot, 0, 1)


# ---------------------------------------------------------------- bancone
def _cella(nome, cx, y, cz, w, h, detenuto, p):
    """Cella di isolamento vista dalla telecamera nell'angolo alto: pavimento scuro, pareti, branda di cemento lungo
    la parete di sinistra, turca in fondo a destra; il detenuto (se c'è) è una sagoma scura."""
    y1, y2, y3 = y - 0.002, y - 0.004, y - 0.006
    def P(u, v):
        return (cx + u * w / 2, cz + v * h / 2)
    # le righe del pavimento fuggono verso (0, 0.9)
    def xl(v):
        return -1 + 0.5 * (v + 1) / 0.95
    def xf(x0, v):
        return x0 * (1 - (v + 1) / 1.9)
    p.append(poligono(nome + '_pav', [P(-1, -1), P(1, -1), P(0.5, -0.05), P(-0.5, -0.05)], y1, 'b13_pavimento'))
    p.append(poligono(nome + '_lato_s', [P(-1, -1), P(-0.5, -0.05), P(-0.5, 0.62), P(-1, 0.62)], y1, 'b13_lato'))
    p.append(poligono(nome + '_lato_d', [P(1, -1), P(1, 0.62), P(0.5, 0.62), P(0.5, -0.05)], y1, 'b13_lato'))
    va, vb = -0.72, -0.12
    p.append(poligono(nome + '_branda', [P(xl(va), va), P(xf(-0.3, va), va), P(xf(-0.3, vb), vb), P(xl(vb), vb)], y2, 'b13_muro'))
    p.append(poligono(nome + '_branda_f', [P(xl(va), -0.97), P(xf(-0.3, va), -0.97), P(xf(-0.3, va), va), P(xl(va), va)], y2, 'b13_lato'))
    p.append(poligono(nome + '_turca', [P(0.28, -0.32), P(0.56, -0.32), P(0.5, -0.1), P(0.3, -0.1)], y2, 'b13_muro'))
    p.append(poligono(nome + '_buco', [P(0.36, -0.26), P(0.47, -0.26), P(0.45, -0.16), P(0.37, -0.16)], y3, 'b13_lato'))
    if detenuto == 'disteso':
        p.append(poligono(nome + '_corpo', [P(-0.74, -0.62), P(-0.42, -0.62), P(-0.3, -0.26), P(-0.5, -0.26)], y3, 'b13_sagoma'))
        p.append(poligono(nome + '_testa', [P(-0.5, -0.24), P(-0.3, -0.24), P(-0.27, -0.12), P(-0.47, -0.12)], y3, 'b13_sagoma'))
    elif detenuto == 'in piedi':
        p.append(poligono(nome + '_corpo', [P(-0.02, -0.72), P(0.16, -0.72), P(0.16, 0.08), P(-0.02, 0.08)], y3, 'b13_sagoma'))
        p.append(poligono(nome + '_testa', [P(0.0, 0.12), P(0.14, 0.12), P(0.14, 0.32), P(0.0, 0.32)], y3, 'b13_sagoma'))


def _monitor(i, cx, p):
    """Monitor piccolo sul piede, con la cella i + 1."""
    y = 0.22
    zc = HB + 0.15 + SH / 2
    p.append(C.box(f'mon_base{i}', (0.18, 0.14, 0.014), (cx, y + 0.01, HB + 0.007), 'plastica_nera', smussa=0.005, seg=1))
    p.append(C.box(f'mon_collo{i}', (0.045, 0.03, 0.16), (cx, y + 0.04, HB + 0.09), 'plastica_nera', smussa=0))
    p.append(C.box(f'mon_cassa{i}', (SW, 0.045, SH), (cx, y, zc), 'plastica_nera', smussa=0.01, seg=2))
    yv = y - 0.0225 - 0.002
    w, h = SW - 0.04, SH - 0.04
    p.append(C.box(f'mon_vetro{i}', (w, 0.004, h), (cx, yv, zc), 'b13_muro', smussa=0))
    _cella(f'mon_img{i}', cx, yv - 0.002, zc - 0.02, w, h - 0.04, ('disteso', None, 'in piedi', None)[i], p)
    p.append(scritta(f'mon_scritta{i}', f'CELLA {i + 1}', 0.034, (cx - 0.04, yv - 0.007, zc + h / 2 - 0.024), DAVANTI, 'inchiostro'))
    p.append(C.cil(f'mon_rec{i}', 0.008, 0.004, (cx + w / 2 - 0.025, yv - 0.007, zc + h / 2 - 0.024), 'led_rosso', asse='Y', seg=8))
    p.append(C.cil(f'mon_acceso{i}', 0.005, 0.006, (cx + SW / 2 - 0.03, y - 0.024, zc - SH / 2 + 0.01), 'led_verde', asse='Y', seg=8))


def _telefono(p, x, y):
    """Telefono interno: base con il davanti inclinato, cornetta sopra e cordone."""
    z = HB
    from f14_radio_sala_controllo import prisma
    p.append(prisma('tel_base', [(y - 0.1, z), (y + 0.1, z), (y + 0.1, z + 0.07), (y - 0.1, z + 0.035)], x - 0.08, x + 0.08, 'plastica_nera', smussa=0.012))
    alfa = math.atan2(0.035, 0.2)
    for k in range(6):
        u, v = (k % 3 - 1) * 0.035, (k // 3) * 0.04
        p.append(C.box(f'tel_tasto{k}', (0.026, 0.024, 0.008), (x + u, y - 0.075 + v, z + 0.039 + v * math.tan(alfa)), 'plastica_grigia', smussa=0, rot=(alfa, 0, 0)))
    # cornetta appoggiata dietro, di traverso
    p.append(C.box('tel_cornetta', (0.2, 0.05, 0.03), (x, y + 0.06, z + 0.085), 'plastica_nera', smussa=0.012, seg=2))
    for s in (-1, 1):
        p.append(C.box(f'tel_capsula{s}', (0.055, 0.065, 0.035), (x + s * 0.085, y + 0.06, z + 0.08), 'plastica_nera', smussa=0.014, seg=2))
    p.append(C.cil('tel_spia', 0.006, 0.006, (x + 0.05, y - 0.101, z + 0.03), 'led_verde', asse='Y', seg=8))
    p.append(_tubo('tel_cordone', [(x - 0.1, y + 0.06, z + 0.075), (x - 0.14, y + 0.0, z + 0.012), (x - 0.11, y - 0.06, z + 0.006), (x - 0.08, y - 0.03, z + 0.02)],
                   0.006, 'plastica_nera', passi=3))


def _registro(p, x, y, z, ang):
    """Registro aperto in piano, con la penna."""
    rz = math.radians(ang)
    c, s = math.cos(rz), math.sin(rz)
    def q(u, v, h):
        return (x + u * c - v * s, y + u * s + v * c, z + h)
    rot = (0, 0, rz)
    p.append(C.box('reg_copertina', (0.42, 0.29, 0.008), q(0, 0, 0.004), 'cartella_rossa', smussa=0.003, seg=1, rot=rot))
    for k in (-1, 1):
        p.append(C.box(f'reg_pagine{k}', (0.2, 0.276, 0.012), q(k * 0.102, 0, 0.012), 'carta', smussa=0.005, seg=2, rot=rot))
        for j in range(6 if k < 0 else 7):
            p.append(C.box(f'reg_riga{k}{j}', (0.15, 0.005, 0.002), q(k * 0.104, (0.06 if k < 0 else 0.1) - j * 0.032, 0.0185), 'inchiostro', smussa=0, rot=rot))
    p.append(scritta('reg_titolo', 'ISOLAMENTO', 0.024, q(-0.104, 0.105, 0.0186), rot, 'rosso_etichetta'))
    pen = C.cil('reg_penna', 0.0055, 0.14, q(0.11, -0.08, 0.024), 'plastica_blu', asse='X', seg=8)
    pen.rotation_euler = (0, math.radians(90), rz + math.radians(30))
    p.append(pen)


CASSETTI = ((0.52, 0.7), (0.32, 0.5), (0.05, 0.3))      # frontali dei cassetti 1, 2, 3 (dall'alto)


def _fora(ob, nome, p0, p1):
    """Foro fatto con un parallelepipedo DOPO lo smusso (al contrario di C.buca): gli orli del foro restano vivi."""
    t = bpy.data.objects.new(nome, bpy.data.meshes.new(nome))
    bm = C._box(*(abs(p1[i] - p0[i]) for i in range(3)))
    bm.to_mesh(t.data)
    bm.free()
    C._coll.objects.link(t)
    t.location = tuple((p0[i] + p1[i]) / 2 for i in range(3))
    t.hide_render = True
    t.display_type = 'WIRE'
    m = ob.modifiers.new('Foro', 'BOOLEAN')
    m.operation = 'DIFFERENCE'
    m.object = t
    return t


def _cassettiera(xc0, xc1, yf, yb, zc, p, nome, roba=None):
    """Cassettiera vuota sotto il piano: il corpo è lo stesso blocco smussato di prima, scavato dentro (il vano, aperto
    in alto sotto il piano) e forato davanti con le tre bocche dei cassetti; i fori vengono dopo lo smusso, così gli
    orli restano vivi e i frontali li coprono (da chiusa la cassettiera è identica). Il corpo va nelle parti p;
    restituisce i cassetti, oggetti a parte. yf = faccia davanti del corpo, yb = retro, zc = sotto del piano; i
    frontali sporgono 1,5 cm da yf."""
    s = 0.02
    corpo = C.box_da('cassettiera', (xc0, yf, 0.0), (xc1, yb, zc), 'blu_agenti', smussa=0.012, seg=1)
    _fora(corpo, 'vano_cass', (xc0 + s, yf + s, 0.05), (xc1 - s, yb - 0.015, zc + 0.05))
    for k, (z0, z1) in enumerate(CASSETTI):
        _fora(corpo, f'bocca_cass{k}', (xc0 + s + 0.005, yf - 0.01, z0 + 0.005), (xc1 - s - 0.005, yf + s + 0.01, z1 - 0.005))
    p.append(corpo)
    xm = (xc0 + xc1) / 2
    yd = yf - 0.015                          # faccia davanti dei frontali
    cassetti = []
    for k, (z0, z1) in enumerate(CASSETTI):
        q = []
        q.append(C.box_da(f'frontale{k}', (xc0 + s, yd, z0), (xc1 - s, yf + 0.01, z1), 'grigio_armadio', smussa=0.008, seg=1))
        q.append(C.box_da(f'maniglia{k}', (xm - 0.07, yd - 0.017, z1 - 0.05), (xm + 0.07, yd + 0.001, z1 - 0.03), 'ferro_scuro', smussa=0.006, seg=1))
        # la scatola del cassetto, aperta in alto
        a0, a1, b1 = xc0 + s + 0.006, xc1 - s - 0.006, yb - 0.03
        zb, zt = z0 + 0.01, z1 - 0.03
        for x0, x1 in ((a0, a0 + 0.012), (a1 - 0.012, a1)):
            q.append(C.box_da(f'sponda{k}{x0}', (x0, yf + 0.01, zb), (x1, b1, zt), 'grigio_armadio', smussa=0.003, seg=1))
        q.append(C.box_da(f'retro{k}', (a0 + 0.012, b1 - 0.012, zb), (a1 - 0.012, b1, zt), 'grigio_armadio', smussa=0.003, seg=1))
        q.append(C.box_da(f'fondo{k}', (a0 + 0.012, yf + 0.01, zb), (a1 - 0.012, b1 - 0.012, zb + 0.012), 'grigio_armadio', smussa=0.003, seg=1))
        if roba:
            roba(k, xm, (yf + b1) / 2, zb + 0.012, q)
        cassetti.append(C.unisci(f'{nome}_Cassetto_{k + 1}', q, (xm, yd, (z0 + z1) / 2)))
    return cassetti


def _roba_cassetti(k, x, y, z, q):
    """Dentro i cassetti: moduli e penna, la torcia, un faldone coricato."""
    if k == 0:
        q.append(C.box('moduli', (0.21, 0.29, 0.03), (x - 0.06, y + 0.04, z + 0.015), 'carta', smussa=0.004, seg=1, rot=(0, 0, math.radians(-4))))
        q.append(C.cil('penna', 0.006, 0.14, (x + 0.12, y - 0.1, z + 0.006), 'plastica_rossa', asse='Y', seg=8))
    elif k == 1:
        q.append(C.cil('torcia', 0.024, 0.2, (x - 0.03, y - 0.05, z + 0.024), 'plastica_nera', asse='Y', seg=12))
        q.append(C.cil('torcia_testa', 0.034, 0.05, (x - 0.03, y - 0.17, z + 0.034), 'plastica_nera', asse='Y', smussa=0.008, seg=12))
        q.append(C.cil('torcia_vetro', 0.027, 0.006, (x - 0.03, y - 0.196, z + 0.034), 'luce_gialla', asse='Y', seg=12))
    else:
        q.append(C.box('faldone', (0.3, 0.36, 0.08), (x, y - 0.05, z + 0.04), 'cartella_gialla', smussa=0.006, seg=1, rot=(0, 0, math.radians(3))))
        q.append(C.box('faldone_etichetta', (0.12, 0.004, 0.05), (x, y - 0.23, z + 0.04), 'carta', smussa=0, rot=(0, 0, math.radians(3))))


def _bancone():
    p = []
    a, b = BW / 2, BD / 2
    p.append(C.box_da('piano', (-a, -b, HB - 0.035), (a, b, HB), 'grigio_armadio', smussa=0.012, seg=2))
    p.append(C.box_da('bordo', (-a - 0.005, -b - 0.005, HB - 0.03), (a + 0.005, b + 0.005, HB - 0.012), 'plastica_nera', smussa=0.006, seg=1))
    # cassettiera a destra (vuota, con i cassetti a parte), fianco a sinistra, pannello di fondo
    xc0, xc1 = a - 0.48, a - 0.02
    cassetti = _cassettiera(xc0, xc1, -b + 0.02, b - 0.02, HB - 0.035, p, 'B13', roba=_roba_cassetti)
    p.append(C.box_da('fianco', (-a + 0.01, -b + 0.02, 0), (-a + 0.04, b - 0.02, HB - 0.035), 'blu_agenti', smussa=0.01, seg=1))
    p.append(C.box_da('fondo', (-a + 0.04, b - 0.05, 0.18), (xc0, b - 0.03, HB - 0.035), 'blu_agenti', smussa=0.008, seg=1))
    # quattro monitor, il registro, il telefono
    for i, x in enumerate(XM):
        _monitor(i, x, p)
    _registro(p, -0.45, -0.17, HB, 4)
    _telefono(p, 0.62, -0.15)
    p.append(C.box('canalina', (1.7, 0.04, 0.025), (0, b - 0.03, HB + 0.0125), 'plastica_grigia', smussa=0))
    bancone = C.unisci('B13_Bancone', p, (0, 0, 0))
    for c in cassetti:
        C.figlio(c, bancone)
    return bancone, cassetti


# ---------------------------------------------------------------- pensile
FALDONI = ['cartella_azzurra', 'cartella_gialla', 'cartella_rossa', 'cartella_azzurra', 'stoffa_verde', 'cartella_gialla', 'cartella_azzurra']


def _mensola():
    p = []
    a = MW / 2
    y0, y1 = -MP, 0.0
    z0, z1 = -MA / 2, MA / 2
    t = 0.022
    p.append(C.box_da('retro', (-a, y1 - 0.012, z0), (a, y1, z1), 'grigio_armadio', smussa=0.006, seg=1))
    p.append(C.box_da('cielo', (-a, y0, z1 - t), (a, y1, z1), 'grigio_armadio', smussa=0.008, seg=2))
    p.append(C.box_da('fondo', (-a, y0, z0), (a, y1, z0 + t), 'grigio_armadio', smussa=0.008, seg=2))
    for x in (-a, a - t, 0.36):
        p.append(C.box_da(f'fianco{x}', (x, y0, z0 + t), (x + t, y1 - 0.012, z1 - t), 'grigio_armadio', smussa=0.006, seg=1))
    zb = z0 + t
    # faldoni in piedi, l'ultimo appoggiato di traverso
    for k, col in enumerate(FALDONI):
        x = -a + 0.07 + k * 0.08
        p.append(C.box_da(f'faldone{k}', (x - 0.036, y0 + 0.02, zb), (x + 0.036, y0 + 0.28, zb + 0.32), col, smussa=0.005, seg=1))
        p.append(C.box_da(f'etichetta{k}', (x - 0.024, y0 + 0.016, zb + 0.16), (x + 0.024, y0 + 0.02, zb + 0.26), 'carta', smussa=0))
        p.append(C.cil(f'foro{k}', 0.011, 0.006, (x, y0 + 0.018, zb + 0.08), 'inchiostro', asse='Y', seg=8))
    inc = math.radians(-24)
    xl = -a + 0.07 + 7 * 0.08 + 0.07
    f = C.box('faldone_storto', (0.072, 0.26, 0.32), (xl, y0 + 0.15, zb + 0.15), 'cartella_rossa', smussa=0.005, seg=1, rot=(0, inc, 0))
    p.append(f)
    # una pila di fogli e un raccoglitore coricati
    p.append(C.box_da('pila', (-0.2, y0 + 0.03, zb), (0.12, y0 + 0.26, zb + 0.06), 'carta', smussa=0.005, seg=1))
    p.append(C.box_da('raccoglitore', (-0.18, y0 + 0.05, zb + 0.06), (0.1, y0 + 0.25, zb + 0.1), 'cartella_azzurra', smussa=0.005, seg=1))
    # la radio nella base di ricarica
    xr = 0.6
    p.append(C.box_da('base_radio', (xr - 0.06, y0 + 0.06, zb), (xr + 0.06, y0 + 0.18, zb + 0.035), 'plastica_nera', smussa=0.008, seg=1))
    p.append(C.cil('base_led', 0.005, 0.006, (xr + 0.035, y0 + 0.058, zb + 0.02), 'led_verde', asse='Y', seg=8))
    p += parti_radio(xr, y0 + 0.12, zb + 0.02, 'radio_')
    # cassetta del pronto soccorso: bianca, con il riquadro verde e la croce bianca
    xs, w, d, h = 0.95, 0.3, 0.13, 0.24
    p.append(C.box_da('ps_cassetta', (xs - w / 2, y0 + 0.07, zb), (xs + w / 2, y0 + 0.07 + d, zb + h), 'bianco_smalto', smussa=0.012, seg=2))
    p.append(C.box_da('ps_riquadro', (xs - 0.07, y0 + 0.066, zb + 0.05), (xs + 0.07, y0 + 0.07, zb + 0.19), 'plastica_verde', smussa=0))
    p.append(C.box_da('ps_croce_v', (xs - 0.018, y0 + 0.064, zb + 0.07), (xs + 0.018, y0 + 0.066, zb + 0.17), 'bianco_smalto', smussa=0))
    p.append(C.box_da('ps_croce_o', (xs - 0.05, y0 + 0.064, zb + 0.102), (xs + 0.05, y0 + 0.066, zb + 0.138), 'bianco_smalto', smussa=0))
    p.append(C.box_da('ps_maniglia', (xs - 0.05, y0 + 0.12, zb + h), (xs + 0.05, y0 + 0.15, zb + h + 0.018), 'plastica_grigia', smussa=0.006, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'ps_chiusura{s}', (xs + s * 0.11 - 0.015, y0 + 0.062, zb + h - 0.05), (xs + s * 0.11 + 0.015, y0 + 0.07, zb + h - 0.02), 'plastica_grigia', smussa=0))
    return C.unisci('B13_Mensola', p, (0, 0, 0))


# ---------------------------------------------------------------- quadro delle chiavi
ZG = 0.03                              # quota dei ganci
XG = (-0.4, -0.2, 0.0, 0.2, 0.4)


def _chiave(i, x):
    """Chiave appesa al gancio in (x, ZG): anello, collare, canna, mappa a due denti e cartellino con il numero."""
    cancello = i == 5
    k = 1.25 if cancello else 1.0
    mat = 'acciaio_anello' if cancello else 'ottone'
    yk = -0.05
    p = []
    R = 0.026 * k
    zc = ZG - R + 0.006                  # il gancio passa nell'anello, in alto
    p.append(anello(f'anello{i}', R, 0.007 * k, (x, yk, zc), mat, rot=DAVANTI))
    zt = zc - R
    p.append(C.cil(f'collare{i}', 0.013 * k, 0.014 * k, (x, yk, zt - 0.006 * k), mat, seg=8))
    lc = 0.13 * k
    p.append(C.cil(f'canna{i}', 0.0085 * k, lc, (x, yk, zt - 0.012 * k - lc / 2), mat, seg=8))
    zb = zt - 0.012 * k - lc
    p.append(C.box_da(f'mappa{i}', (x, yk - 0.005 * k, zb), (x + 0.038 * k, yk + 0.005 * k, zb + 0.032 * k), mat, smussa=0.002, seg=1))
    p.append(C.box_da(f'dente{i}', (x + 0.02 * k, yk - 0.005 * k, zb + 0.032 * k), (x + 0.038 * k, yk + 0.005 * k, zb + 0.046 * k), mat, smussa=0.002, seg=1))
    if cancello:
        p.append(C.box_da(f'dente_b{i}', (x + 0.02 * k, yk - 0.005 * k, zb - 0.012 * k), (x + 0.038 * k, yk + 0.005 * k, zb), mat, smussa=0.002, seg=1))
    # cartellino appeso all'anello, di lato e un po' dietro
    xt, zt2 = x - R - 0.022, zc - 0.035
    rt = (0, math.radians(-12), 0)
    p.append(C.box(f'cartellino{i}', (0.042, 0.005, 0.058), (xt, yk + 0.012, zt2), 'rosso_etichetta' if cancello else 'plastica_gialla', smussa=0.006, seg=1, rot=rt))
    p.append(C.cil(f'occhiello{i}', 0.004, 0.006, (xt + 0.004, yk + 0.008, zt2 + 0.02), 'ferro_scuro', asse='Y', seg=8))
    if not cancello:
        p.append(scritta(f'numero{i}', str(i), 0.032, (xt - 0.001, yk + 0.0092, zt2 - 0.006), (math.pi / 2, math.radians(-12), 0), 'inchiostro'))
    return C.unisci(f'B13_Chiave_{i}', p, (x, yk, ZG))


def _quadro():
    p = []
    a, h = QW / 2, QH / 2
    p.append(C.box_da('tavola', (-a, -0.025, -h), (a, 0, h), 'legno_chiaro', smussa=0.01, seg=2))
    for x in (-a + 0.04, a - 0.04):
        for z in (-h + 0.04, h - 0.04):
            p.append(C.cil(f'vite{x}{z}', 0.009, 0.004, (x, -0.027, z), 'ferro_medio', asse='Y', seg=8))
    p.append(scritta('intestazione', 'ISOLAMENTO', 0.042, (0, -0.0265, h - 0.05), DAVANTI, 'inchiostro'))
    for i, x in enumerate(XG, start=1):
        if i < 5:
            p.append(C.box(f'targa{i}', (0.07, 0.006, 0.05), (x, -0.028, ZG + 0.075), 'targhetta', smussa=0.005, seg=1))
            p.append(scritta(f'num{i}', str(i), 0.038, (x, -0.0315, ZG + 0.075), DAVANTI, 'inchiostro'))
        else:
            p.append(C.box(f'targa{i}', (0.17, 0.006, 0.05), (x, -0.028, ZG + 0.075), 'rosso_etichetta', smussa=0.005, seg=1))
            p.append(scritta(f'num{i}', 'CANCELLO', 0.028, (x, -0.0315, ZG + 0.075), DAVANTI, 'bianco_smalto'))
        p.append(C.cil(f'gancio{i}', 0.0055, 0.05, (x, -0.05, ZG), 'ferro_medio', asse='Y', seg=8))
        p.append(C.box(f'punta{i}', (0.012, 0.01, 0.022), (x, -0.07, ZG + 0.008), 'ferro_medio', smussa=0.003, seg=1))
    quadro = C.unisci('B13_QuadroChiavi', p, (0, 0, 0))
    chiavi = [_chiave(i, x) for i, x in enumerate(XG, start=1)]
    for k in chiavi:
        C.figlio(k, quadro)
    return quadro, chiavi


def costruisci(contorno=True):
    C.collezione('B13 Posto agente isolamento')
    bancone, cassetti = _bancone()
    mensola = _mensola()
    quadro, chiavi = _quadro()

    # pianta → plastico: X = 16 - x, Y = y - 10 (il muro del pensile a N, quello delle chiavi a W)
    cont = []
    sedia = seduta = None
    if contorno:
        cont += C.plastico(-2.8, -1.9, 3.0, 1.6, muri=('N', 'W'), alto=2.6)
        C.collezione('Anteprima (non si esporta)')
        import b7_box_agenti as B7
        sedia, seduta = B7._sedia()
        cont += [sedia, seduta]

    def posa():
        bancone.location = (0.9, 0.0, 0)
        mensola.location = (1.5, 1.6, 1.65)
        quadro.location = (-2.8, -1.3, 1.5)
        quadro.rotation_euler.z = math.radians(90)
        chiavi[2].rotation_euler.x = math.radians(10)       # una chiave appena toccata che dondola
        if sedia:
            sedia.location = (0.75, -0.72, 0)
            seduta.rotation_euler.z = math.radians(195)

    def posa_bancone():
        posa()
        if sedia:
            sedia.hide_render = seduta.hide_render = True

    riposo = {c.name: c.location.y for c in cassetti}

    def aperto():
        posa_bancone()
        for c, d in zip(cassetti, (0.42, 0.0, 0.32)):
            c.location.y = riposo[c.name] - d

    radici = [bancone, mensola, quadro]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {**{k.name: k for k in chiavi}, **{c.name: c for c in cassetti}},
        'viste': [dict(nome='', azimut=30, quota=24, lente=50, posa=posa, inquadra=radici + chiavi + cassetti + cont, margine=0.95, lato=(1300, 1050)),
                  dict(nome='bancone', azimut=16, quota=20, lente=50, posa=posa_bancone, inquadra=[bancone] + cassetti, margine=0.92, lato=(1300, 850)),
                  dict(nome='chiavi', azimut=60, quota=8, lente=50, posa=posa, inquadra=[quadro] + chiavi, margine=0.8, lato=(1100, 800)),
                  dict(nome='aperto', azimut=34, quota=32, lente=50, posa=aperto, inquadra=[bancone] + cassetti, margine=0.9, lato=(1300, 850))],
    }
