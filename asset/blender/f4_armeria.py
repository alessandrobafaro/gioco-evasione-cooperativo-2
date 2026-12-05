# F4 · Armeria (primo piano, Ala C): rastrelliera chiusa con otto fucili, armadio delle munizioni e leggio con il
# registro delle armi. Dalla pianta: rastrelliere lunghe 8 m e profonde 0,40 m lungo i muri (qui un modulo da
# 2,00 × 0,40 × 1,80 m, da ripetere), armadio delle munizioni 1,40 × 0,70 m (alto 1,90 m).
# I fucili sono sagome generiche (calcio in legno, castello, caricatore, canna), non un modello vero.
#
# Oggetti per il gioco (origine a terra al centro dell'ingombro, davanti verso -Y, salvo dove detto):
#   F4_Rastrelliera      la rastrelliera con i fucili
#   F4_Barra             figlia della rastrelliera, perno nella cerniera a sinistra; si alza ruotando su Y da 0 a -80°
#   F4_Lucchetto         figlio della rastrelliera, origine in cima all'arco: tiene la barra chiusa (si toglie)
#   F4_ArmadioMunizioni  l'armadio
#   F4_AntaSx, F4_AntaDx figlie dell'armadio, perno sulle cerniere; si aprono su Z: sinistra 0 → -110°, destra 0 → +110°
#   F4_Leggio            il leggio
#   F4_Registro          figlio del leggio, il registro aperto (origine al centro del libro, sul piano del leggio)
import math
import bpy, bmesh
from mathutils import Vector
import comune as C

NOME = 'F4-armeria'
RW, RD, RH = 2.00, 0.40, 1.80          # rastrelliera
NF = 8                                 # fucili
YF = 0.07                              # piano medio dei fucili
ZBARRA = 0.56
AW, AD, AH = 1.40, 0.70, 1.90          # armadio munizioni

C.colori({
    'f4_verde_militare': ('#66704A', 0.60, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def prisma(nome, profilo, a0, a1, mat, asse='X', smussa=0.01, seg=2):
    """Solido a sezione costante. asse 'X': profilo [(y, z), ...] tirato lungo X da a0 a a1;
    asse 'Y': profilo [(x, z), ...] tirato lungo Y."""
    bm = bmesh.new()
    if asse == 'X':
        a = [bm.verts.new((a0, u, v)) for u, v in profilo]
        b = [bm.verts.new((a1, u, v)) for u, v in profilo]
    else:
        a = [bm.verts.new((u, a0, v)) for u, v in profilo]
        b = [bm.verts.new((u, a1, v)) for u, v in profilo]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(profilo)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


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


def piano(origine, alfa):
    """Riferimento su un pannello ruotato di alfa attorno a X: p(x, s, h) con s in salita sul pannello e h sulla normale."""
    o = Vector(origine)
    v = Vector((0, math.cos(alfa), math.sin(alfa)))
    n = Vector((0, -math.sin(alfa), math.cos(alfa)))
    return lambda x, s, h=0.0: tuple(o + Vector((x, 0, 0)) + v * s + n * h)


DAVANTI = (math.pi / 2, 0, 0)


# ---------------------------------------------------------------- rastrelliera
def _fucile(k, x, z0, p):
    """Sagoma di fucile in piedi, canna in alto, di profilo verso -Y: (x, z0) è il centro del calcio a terra."""
    y0, y1 = YF - 0.022, YF + 0.022
    def P(u, v):
        return (x + u, z0 + v)
    p.append(C.box_da(f'calciolo{k}', (x - 0.05, y0 - 0.002, z0), (x + 0.065, y1 + 0.002, z0 + 0.025), 'gomma_nera', smussa=0.006, seg=1))
    p.append(prisma(f'calcio{k}', [P(-0.05, 0.025), P(0.065, 0.025), P(0.03, 0.36), P(-0.03, 0.36)], y0, y1, 'legno_scuro', asse='Y', smussa=0.008, seg=1))
    p.append(prisma(f'impugnatura{k}', [P(0.02, 0.36), P(0.035, 0.42), P(0.095, 0.37), P(0.075, 0.33)], y0 + 0.004, y1 - 0.004, 'plastica_nera', asse='Y', smussa=0.006, seg=1))
    p.append(C.box_da(f'castello{k}', (x - 0.032, y0, z0 + 0.36), (x + 0.032, y1, z0 + 0.68), 'plastica_nera', smussa=0.008, seg=1))
    p.append(prisma(f'caricatore{k}', [P(0.03, 0.62), P(0.03, 0.49), P(0.1, 0.45), P(0.11, 0.59)], y0 + 0.006, y1 - 0.006, 'ferro_scuro', asse='Y', smussa=0.006, seg=1))
    p.append(C.box_da(f'astina{k}', (x - 0.027, y0 + 0.002, z0 + 0.68), (x + 0.027, y1 - 0.002, z0 + 0.95), 'legno_scuro', smussa=0.008, seg=1))
    p.append(C.cil(f'canna{k}', 0.011, 0.32, (x, YF, z0 + 0.95 + 0.16), 'ferro_scuro', seg=8))
    p.append(C.box(f'mirino{k}', (0.01, 0.012, 0.035), (x - 0.012, YF, z0 + 1.24), 'ferro_scuro', smussa=0.003, seg=1))
    p.append(C.box(f'tacca{k}', (0.012, 0.03, 0.04), (x - 0.034, YF, z0 + 0.64), 'ferro_scuro', smussa=0.004, seg=1))


def _rastrelliera():
    p = []
    a, y0, y1 = RW / 2, -RD / 2, RD / 2
    # fianchi, schienale, cielo e vasca dei calci
    p.append(C.box_da('fianco_sx', (-a, y0, 0), (-a + 0.03, y1, RH), 'grigio_armadio', smussa=0.012))
    p.append(C.box_da('fianco_dx', (a - 0.03, y0, 0), (a, y1, RH), 'grigio_armadio', smussa=0.012))
    p.append(C.box_da('schienale', (-a + 0.03, y1 - 0.025, 0.1), (a - 0.03, y1, RH - 0.04), 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('cielo', (-a, y0, RH - 0.04), (a, y1, RH), 'grigio_armadio', smussa=0.012))
    p.append(C.box_da('zoccolo', (-a + 0.03, y0 + 0.03, 0), (a - 0.03, y1, 0.06), 'gomma_nera', smussa=0.008))
    p.append(C.box_da('vasca', (-a + 0.03, y0 + 0.02, 0.06), (a - 0.03, y1 - 0.025, 0.12), 'grigio_armadio', smussa=0.01))
    p.append(C.box_da('vasca_bordo', (-a + 0.03, y0 + 0.02, 0.12), (a - 0.03, y0 + 0.05, 0.17), 'grigio_armadio', smussa=0.01))
    # rastrello in alto: trave contro lo schienale e forchette in gomma per le canne
    zr = 1.12
    p.append(C.box_da('rastrello', (-a + 0.03, YF + 0.03, zr), (a - 0.03, y1 - 0.025, zr + 0.06), 'grigio_armadio', smussa=0.01))
    passo = (RW - 0.2) / NF
    xs = [-a + 0.1 + passo * (k + 0.5) for k in range(NF)]
    for k, x in enumerate(xs):
        p.append(C.box_da(f'cuscinetto{k}', (x - 0.07, y0 + 0.05, 0.12), (x + 0.07, YF + 0.04, 0.135), 'gomma_nera', smussa=0.004, seg=1))
        for s in (-1, 1):
            p.append(C.box_da(f'forchetta{k}{s}', (x + s * 0.03 - 0.009, YF - 0.035, zr + 0.005), (x + s * 0.03 + 0.009, YF + 0.03, zr + 0.055), 'gomma_nera', smussa=0.004, seg=1))
        _fucile(k, x, 0.135, p)
    # cerniera della barra a sinistra e occhiello del lucchetto a destra
    # le staffe finiscono 3 mm prima della faccia di dentro dei fianchi: a filo, le due facce si contendevano i pixel
    p.append(C.box_da('staffa_cerniera', (-a - 0.012, -0.06, ZBARRA - 0.05), (-a + 0.027, 0.01, ZBARRA + 0.05), 'ferro_scuro', smussa=0.006))
    p.append(C.box_da('staffa_occhiello', (a - 0.027, -0.06, ZBARRA - 0.05), (a + 0.012, 0.01, ZBARRA + 0.05), 'ferro_scuro', smussa=0.006))
    p.append(C.box_da('occhiello', (a - 0.0, -0.035, ZBARRA - 0.055), (a + 0.04, -0.015, ZBARRA - 0.035), 'ferro_scuro', smussa=0.004))
    rack = C.unisci('F4_Rastrelliera', p, (0, 0, 0))

    # barra di chiusura, rossa, che passa davanti ai castelli
    pv = (-a + 0.012, -0.025, ZBARRA)
    q = [C.cil('barra', 0.02, RW - 0.03, (0.0, pv[1], ZBARRA), 'rosso_sicurezza', asse='X', smussa=0.005, seg=12),
         C.cil('occhio_cerniera', 0.03, 0.06, pv, 'ferro_scuro', asse='Y', smussa=0.005, seg=12),
         C.box_da('linguetta', (a - 0.06, pv[1] - 0.012, ZBARRA - 0.035), (a + 0.035, pv[1] + 0.012, ZBARRA + 0.025), 'ferro_scuro', smussa=0.005)]
    barra = C.unisci('F4_Barra', q, pv)
    # lucchetto: arco che passa nell'occhiello e corpo in ottone
    xl, yl, zl = a + 0.02, -0.025, ZBARRA - 0.03
    r = [C.tubo('arco', [(xl - 0.018, yl, zl - 0.05), (xl - 0.018, yl, zl - 0.01), (xl, yl, zl + 0.008), (xl + 0.018, yl, zl - 0.01), (xl + 0.018, yl, zl - 0.05)], 0.0055, 'acciaio_anello', seg=6),
         C.box('corpo', (0.06, 0.028, 0.055), (xl, yl, zl - 0.075), 'ottone', smussa=0.01, seg=2),
         C.cil('toppa', 0.007, 0.004, (xl, yl - 0.015, zl - 0.085), 'inchiostro', asse='Y', seg=8)]
    lucchetto = C.unisci('F4_Lucchetto', r, (xl, yl, zl + 0.008))
    C.figlio(barra, rack)
    C.figlio(lucchetto, rack)
    return rack, barra, lucchetto


# ---------------------------------------------------------------- armadio delle munizioni
def _cassetta(nome, x, y, z, p):
    """Cassetta metallica verde per le munizioni, con il manico in alto."""
    p.append(C.box_da(nome, (x - 0.14, y - 0.09, z), (x + 0.14, y + 0.09, z + 0.17), 'f4_verde_militare', smussa=0.01, seg=1))
    p.append(C.box_da(nome + '_coperchio', (x - 0.145, y - 0.095, z + 0.15), (x + 0.145, y + 0.095, z + 0.18), 'f4_verde_militare', smussa=0.008, seg=1))
    p.append(C.box_da(nome + '_manico', (x - 0.05, y - 0.012, z + 0.18), (x + 0.05, y + 0.012, z + 0.2), 'ferro_scuro', smussa=0.006, seg=1))
    p.append(C.box_da(nome + '_etichetta', (x - 0.07, y - 0.093, z + 0.06), (x + 0.07, y - 0.09, z + 0.11), 'giallo_sicurezza', smussa=0.002, seg=1))


def _armadio():
    p = []
    a, y0, y1 = AW / 2, -AD / 2, AD / 2
    t = 0.03
    p.append(C.box_da('zoccolo', (-a + 0.03, y0 + 0.03, 0), (a - 0.03, y1, 0.07), 'gomma_nera', smussa=0.01))
    for nome, q0, q1 in (('fianco_sx', (-a, y0, 0.07), (-a + t, y1, AH)), ('fianco_dx', (a - t, y0, 0.07), (a, y1, AH)),
                         ('cielo', (-a, y0, AH - t), (a, y1, AH)), ('fondo', (-a, y0, 0.07), (a, y1, 0.07 + t)),
                         ('retro', (-a, y1 - t, 0.07), (a, y1, AH)), ('montante', (-0.015, y0, 0.07), (0.015, y0 + 0.04, AH))):
        p.append(C.box_da(nome, q0, q1, 'ferro_scuro', smussa=0.012))
    for k, z in enumerate((0.1, 0.62, 1.12)):
        if k:
            p.append(C.box_da(f'ripiano{k}', (-a + t, y0 + 0.04, z - 0.025), (a - t, y1 - t, z), 'ferro_medio', smussa=0.006))
        for j, x in enumerate((-0.48, -0.16, 0.16, 0.48)):
            if (k, j) == (2, 3):
                continue
            _cassetta(f'cassetta{k}{j}', x, -0.02, z, p)
            if k < 2 and j % 2 == 0:
                _cassetta(f'cassetta_sopra{k}{j}', x, -0.02, z + 0.2, p)
    p.append(C.box_da('ripiano3', (-a + t, y0 + 0.04, 1.6), (a - t, y1 - t, 1.625), 'ferro_medio', smussa=0.006))
    for j, x in enumerate((-0.45, -0.1)):
        p.append(C.box_da(f'scatola{j}', (x - 0.15, -0.15, 1.625), (x + 0.15, 0.15, 1.8), 'cartone', smussa=0.008))
    armadio = C.unisci('F4_ArmadioMunizioni', p, (0, 0, 0))

    ante = []
    for s in (-1, 1):
        px, py = s * (a - 0.005), y0 - 0.02
        q = []
        xa, xb = sorted((s * (a - 0.005), s * 0.003))
        q.append(C.box_da('anta', (xa, y0 - 0.035, 0.08), (xb, y0 - 0.005, AH - 0.01), 'ferro_scuro', smussa=0.01))
        # costole di rinforzo e feritoie
        xc = (xa + xb) / 2
        for z in (0.5, 1.45):
            q.append(C.box_da(f'costola{z}', (xa + 0.06, y0 - 0.05, z - 0.03), (xb - 0.06, y0 - 0.035, z + 0.03), 'ferro_scuro', smussa=0.008))
        for k in range(4):
            z = 1.62 + k * 0.05
            q.append(C.box_da(f'feritoia{k}', (xc - 0.18, y0 - 0.04, z), (xc + 0.18, y0 - 0.035, z + 0.018), 'inchiostro', smussa=0.003, seg=1))
        # cartello giallo con le strisce di pericolo
        q.append(C.box_da('cartello', (xc - 0.22, y0 - 0.04, 0.95), (xc + 0.22, y0 - 0.035, 1.2), 'giallo_sicurezza', smussa=0.006))
        for k in range(4):
            q.append(C.box(f'striscia{k}', (0.03, 0.004, 0.06), (xc - 0.15 + k * 0.1, y0 - 0.0405, 0.99), 'inchiostro', smussa=0, rot=(0, math.radians(35), 0)))
        q.append(scritta('scritta', 'MUNIZIONI' if s < 0 else 'NON FUMARE', 0.06, (xc, y0 - 0.042, 1.11), DAVANTI, 'inchiostro'))
        # maniglia verticale vicino al centro
        xm = s * 0.07
        q.append(C.box_da('maniglia_base', (xm - 0.02, y0 - 0.05, 0.85), (xm + 0.02, y0 - 0.035, 1.05), 'ferro_medio', smussa=0.006))
        q.append(C.tubo('maniglia', [(xm, y0 - 0.045, 0.87), (xm, y0 - 0.085, 0.9), (xm, y0 - 0.085, 1.0), (xm, y0 - 0.045, 1.03)], 0.012, 'ferro_medio', seg=6))
        for z in (0.3, 1.0, 1.7):
            q.append(C.cil(f'cerniera{z}', 0.016, 0.1, (px, py, z), 'ferro_medio', seg=8))
        anta = C.unisci('F4_AntaSx' if s < 0 else 'F4_AntaDx', q, (px, py, 0))
        C.figlio(anta, armadio)
        ante.append(anta)
    return armadio, ante


# ---------------------------------------------------------------- leggio con il registro
def _leggio():
    p = []
    p.append(C.box('base', (0.5, 0.4, 0.05), (0, 0, 0.025), 'legno_scuro', smussa=0.015, seg=3))
    p.append(C.box('colonna', (0.1, 0.1, 0.95), (0, 0.03, 0.5), 'legno_scuro', smussa=0.015, seg=2))
    th = math.radians(20)
    yf, yb, zf = -0.2, 0.2, 1.0
    zb = zf + (yb - yf) * math.tan(th)
    p.append(prisma('piano', [(yf, zf - 0.06), (yf, zf), (yb, zb), (yb, zf - 0.06)], -0.3, 0.3, 'legno_scuro', smussa=0.012))
    p.append(prisma('bordino', [(yf - 0.025, zf - 0.03), (yf - 0.025, zf + 0.035), (yf + 0.005, zf + 0.035), (yf + 0.005, zf - 0.03)], -0.3, 0.3, 'legno_scuro', smussa=0.008))
    leggio = C.unisci('F4_Leggio', p, (0, 0, 0))

    # registro aperto sul piano inclinato
    q = piano((0, yf + 0.2, zf + 0.2 * math.tan(th)), th)
    rot = (th, 0, 0)
    r = []
    r.append(C.box('copertina', (0.54, 0.34, 0.014), q(0, 0, 0.007), 'cartella_rossa', smussa=0.004, seg=2, rot=rot))
    for s in (-1, 1):
        r.append(C.box(f'pagine{s}', (0.25, 0.32, 0.022), q(s * 0.127, 0, 0.022), 'carta', smussa=0.008, seg=2, rot=rot))
        for k in range(7):
            r.append(C.box(f'riga{s}{k}', (0.19, 0.004, 0.002), q(s * 0.13, 0.09 - k * 0.032, 0.0335), 'inchiostro', smussa=0, rot=rot))
    r.append(scritta('intestazione', 'ARMI', 0.04, q(-0.13, 0.125, 0.034), rot, 'rosso_etichetta'))
    r.append(scritta('intestazione2', 'SCORTE', 0.035, q(0.13, 0.125, 0.034), rot, 'rosso_etichetta'))
    # penna appoggiata
    pen = C.cil('penna', 0.006, 0.15, q(0.13, -0.06, 0.04), 'plastica_blu', asse='X', seg=8)
    pen.rotation_euler = (th, 0, math.radians(25))
    r.append(pen)
    registro = C.unisci('F4_Registro', r, q(0, 0, 0))
    C.figlio(registro, leggio)
    return leggio, registro


def costruisci(contorno=True):
    C.collezione('F4 Armeria')
    rack, barra, lucchetto = _rastrelliera()
    armadio, ante = _armadio()
    leggio, registro = _leggio()

    cont = []
    if contorno:
        cont = C.plastico(-2.2, -1.9, 2.9, 0.4, muri=('N', 'W'), alto=2.4)

    def posa():
        rack.location = (-0.9, 0.18, 0)
        armadio.location = (1.95, 0.03, 0)
        ante[1].rotation_euler.z = math.radians(105)
        leggio.location = (0.95, -1.35, 0)
        leggio.rotation_euler.z = math.radians(-25)

    return {
        'nome': NOME, 'radici': [rack, armadio, leggio], 'contorno': cont,
        'pezzi': {'barra': barra, 'lucchetto': lucchetto, 'anta_sx': ante[0], 'anta_dx': ante[1], 'registro': registro},
        'viste': [dict(nome='', azimut=24, quota=20, lente=50, posa=posa, inquadra=[rack, armadio, leggio] + cont, margine=0.95, lato=(1300, 1000)),
                  dict(nome='rastrelliera', azimut=32, quota=12, lente=50, posa=posa, inquadra=[rack, barra, lucchetto], margine=0.9, lato=(1200, 1000))],
    }
