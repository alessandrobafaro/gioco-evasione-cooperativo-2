# G8 · Pompe di sollevamento del cunicolo (sotterraneo, stanzino delle pompe accanto al gruppo elettrogeno).
# Il cunicolo impianti raccoglie anche lo scarico del cortile: l'acqua finisce in una vasca nel pavimento e due pompe
# sommerse la tirano su fino alla fogna della strada. In pianta: due pompe Ø 0,60 m a 0,75 m l'una dall'altra, a
# 0,85 m dal muro sud (che qui sta dietro, verso +Y) e accanto al muro est.
#
# Oggetti per il gioco (origine di tutti e due a filo pavimento, al centro della vasca; davanti verso -Y):
#   G8_Pozzetto    vasca di raccolta 1,50 × 0,80 m, profonda 0,90 m, pareti di cemento, l'acqua scura a -0,55 m
#                  (materiale "acqua"), il bordo di cemento a filo pavimento con il telaio d'acciaio, e dietro la
#                  lamiera fissa da cui passano i tubi e i cavi.
#     G8_Grigliato figlio: il coperchio a grigliato 1,50 × 0,54 m sul davanti della vasca. Perno sull'asse delle
#                  cerniere, sul bordo dietro (y = +0,14, z = -0,005): si apre ruotando su X da 0 a -95° (si alza il
#                  lato davanti, quello con le maniglie).
#   G8_Pompe       le due pompe sommerse (corpo blu, coperchio con la maniglia, cavo), i tubi di mandata che salgono
#                  dalla lamiera con la valvola di ritegno, la valvola a leva rossa (aperta = leva in su) e il
#                  manometro, poi vanno al muro e ci entrano a 2,45 m; il quadretto di comando sul muro (+Y, a 0,85 m
#                  dal centro della vasca) con le spie, i selettori, l'interruttore e il lampeggiante; la canalina
#                  dei cavi e i due galleggianti appesi nella vasca. Fisse.
#     G8_Sportello figlio delle pompe: lo sportello bianco del quadretto con i comandi (targa, spie, selettori,
#                  interruttore, serratura, tutti fusi). Perno sull'asse delle cerniere, a sinistra (x = -0,168,
#                  y = 0,678), verticale. Ruota su Z da 0° (chiuso) a -110° (aperto: il bordo destro viene avanti).
#                  Dentro: piastra arancio con i due teleruttori, tre interruttori e la morsettiera.
import math
import bpy
import bmesh
from mathutils import Vector
import comune as C

NOME = 'G8-pompe-sollevamento'
PX, PY, PZ = 0.75, 0.40, 0.90     # mezza luce in X e in Y, profondità della vasca
SPW = 0.12                        # spessore delle pareti
YG = 0.14                         # bordo dietro del grigliato = asse delle cerniere
ZC = -0.005                       # quota dell'asse delle cerniere
XP = 0.375                        # asse delle pompe (±)
YT = 0.27                         # asse dei tubi di mandata
ZA = -0.55                        # pelo dell'acqua
YM = 0.85                         # faccia del muro dietro
ZQ = 1.32                         # fondo del quadretto
QW, QD, QH = 0.36, 0.17, 0.5      # quadretto: larghezza, sporgenza dal muro, altezza
Q = 1.05                          # nell'anteprima tutto si alza (sotto lo zero c'è la terra delle ombre)

C.colori({
    'g8_pompa':     ('#3D6FA6', 0.45, 0),
    'g8_pompa_scuro': ('#2D527C', 0.45, 0),
    'g8_fango':     ('#3A3830', 0.95, 0),
    'g8_tubo':      ('#8E979E', 0.40, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def _asta(nome, a, b, r, mat, seg=8):
    """Cilindro da a a b (direzione qualsiasi)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    o = C.cil(nome, r, d.length, tuple((a + b) / 2), mat, seg=seg)
    o.rotation_euler = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return o


def _condotta(nome, punti, r, mat, curva=0.08, seg=10, passi=4):
    """Tubo lungo una spezzata, con le curve raccordate (raggio `curva`): una sola mesh, chiusa ai capi."""
    P = [Vector(q) for q in punti]
    linea = [P[0]]
    for i in range(1, len(P) - 1):
        d1, d2 = (P[i] - P[i - 1]).normalized(), (P[i + 1] - P[i]).normalized()
        th = math.acos(max(-1.0, min(1.0, d1.dot(d2))))
        if th < 1e-3:
            linea.append(P[i])
            continue
        t = curva * math.tan(th / 2)
        A, B = P[i] - d1 * t, P[i] + d2 * t
        for k in range(passi + 1):
            s = k / passi
            linea.append((1 - s) ** 2 * A + 2 * (1 - s) * s * P[i] + s * s * B)
    linea.append(P[-1])
    n = len(linea)
    T = []
    for i in range(n):
        if i == 0:
            d = linea[1] - linea[0]
        elif i == n - 1:
            d = linea[-1] - linea[-2]
        else:
            d = (linea[i + 1] - linea[i]).normalized() + (linea[i] - linea[i - 1]).normalized()
        T.append(d.normalized())
    su = Vector((0, 0, 1)) if abs(T[0].z) < 0.9 else Vector((1, 0, 0))
    N = T[0].cross(su).normalized()
    bm = bmesh.new()
    giri = []
    for i in range(n):
        if i > 0:
            N = T[i - 1].rotation_difference(T[i]) @ N
            N = (N - T[i] * N.dot(T[i])).normalized()
        Bv = T[i].cross(N)
        giri.append([bm.verts.new(linea[i] + r * (math.cos(2 * math.pi * k / seg) * N + math.sin(2 * math.pi * k / seg) * Bv)) for k in range(seg)])
    for A, B in zip(giri, giri[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((A[k], A[j], B[j], B[k]))
    bm.faces.new(giri[0])
    bm.faces.new(giri[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _cil1(nome, r, h, loc, mat, smussa, seg=16):
    """Come C.cil verticale con lo smusso, ma a un passo solo (pesa la metà)."""
    return C._oggetto(nome, C._cil(r, h, seg), mat, loc, (0, 0, 0), smussa, 1)


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva (cavi)."""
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


DAVANTI = (math.pi / 2, 0, 0)


# ---------------------------------------------------------------- vasca e grigliato
def _pozzetto():
    p = []
    a, b = PX, PY
    A, B = PX + SPW, PY + SPW
    # pareti e fondo di cemento, fango sul fondo, acqua
    for nome, q0, q1 in (('parete_n', (-A, b, -PZ), (A, B, -0.04)), ('parete_s', (-A, -B, -PZ), (A, -b, -0.04)),
                         ('parete_e', (a, -b, -PZ), (A, b, -0.04)), ('parete_w', (-A, -b, -PZ), (-a, b, -0.04)),
                         ('fondo', (-A, -B, -PZ - SPW), (A, B, -PZ))):
        p.append(C.box_da(nome, q0, q1, 'cemento_scuro', smussa=0))
    p.append(C.box_da('fango', (-a + 0.002, -b + 0.002, -PZ), (a - 0.002, b - 0.002, -PZ + 0.03), 'g8_fango', smussa=0))
    # acqua: solo la superficie (un velo), così sotto si vede scuro e si intravedono i corpi delle pompe
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, ZA)) for x, y in ((-a + 0.002, -b + 0.002), (a - 0.002, -b + 0.002), (a - 0.002, b - 0.002), (-a + 0.002, b - 0.002))]
    bm.faces.new(vs)
    p.append(C._oggetto('acqua', bm, 'acqua', (0, 0, 0), (0, 0, 0), 0, 1))
    # pareti scure sott'acqua, con l'alone poco sopra il pelo
    for nome, q0, q1 in (('alone_n', (-a, b - 0.003, -PZ), (a, b, ZA + 0.06)), ('alone_s', (-a, -b, -PZ), (a, -b + 0.003, ZA + 0.06)),
                         ('alone_w', (-a, -b, -PZ), (-a + 0.003, b, ZA + 0.06)), ('alone_e', (a - 0.003, -b, -PZ), (a, b, ZA + 0.06))):
        p.append(C.box_da(nome, q0, q1, 'g8_fango', smussa=0))
    # bordo di cemento a filo pavimento, telaio ad angolare e battuta del grigliato
    E, F = PX + 0.22, PY + 0.22
    for nome, q0, q1 in (('bordo_n', (-E, b + 0.05, -0.04), (E, F, 0.012)), ('bordo_s', (-E, -F, -0.04), (E, -b - 0.05, 0.012)),
                         ('bordo_e', (a + 0.05, -b - 0.05, -0.04), (E, b + 0.05, 0.012)), ('bordo_w', (-E, -b - 0.05, -0.04), (-a - 0.05, b + 0.05, 0.012))):
        p.append(C.box_da(nome, q0, q1, 'cemento', smussa=0.01, seg=1))
    for nome, q0, q1 in (('telaio_n', (-a - 0.05, b, -0.045), (a + 0.05, b + 0.05, 0.008)), ('telaio_s', (-a - 0.05, -b - 0.05, -0.045), (a + 0.05, -b, 0.008)),
                         ('telaio_e', (a, -b, -0.045), (a + 0.05, b, 0.008)), ('telaio_w', (-a - 0.05, -b, -0.045), (-a, b, 0.008))):
        p.append(C.box_da(nome, q0, q1, 'ferro_scuro', smussa=0.004, seg=1))
    for nome, q0, q1 in (('battuta_s', (-a, -b, -0.06), (a, -b + 0.03, -0.035)), ('battuta_e', (a - 0.03, -b, -0.06), (a, b, -0.035)),
                         ('battuta_w', (-a, -b, -0.06), (-a + 0.03, b, -0.035))):
        p.append(C.box_da(nome, q0, q1, 'ferro_scuro', smussa=0))
    # lamiera fissa dietro, con i collari dei tubi; metà fisse delle cerniere
    p.append(C.box_da('lamiera', (-a + 0.003, YG + 0.004, -0.035), (a - 0.003, b - 0.003, 0.006), 'ferro_medio', smussa=0.004, seg=1))
    for x in (-XP, XP):
        p.append(C.cil(f'collare{x}', 0.07, 0.016, (x, YT, 0.012), 'ferro_scuro', seg=14))
    for x in (-0.5, 0.5):
        for dx in (-0.045, 0.045):
            p.append(C.cil(f'cerniera{x}{dx}', 0.014, 0.035, (x + dx, YG, ZC), 'ferro_scuro', asse='X', seg=6))
    pozzetto = C.unisci('G8_Pozzetto', p, (0, 0, 0))

    # grigliato: cornice di piatto, piatti portanti lungo Y, tondini di collegamento, maniglie, cerniere
    q = []
    y0, y1 = -b + 0.004, YG - 0.004
    z0, z1 = -0.032, 0.006
    x0 = a - 0.004
    for nome, c0, c1 in (('cornice_s', (-x0, y0, z0), (x0, y0 + 0.025, z1)), ('cornice_n', (-x0, y1 - 0.025, z0), (x0, y1, z1)),
                         ('cornice_e', (x0 - 0.025, y0, z0), (x0, y1, z1)), ('cornice_w', (-x0, y0, z0), (-x0 + 0.025, y1, z1))):
        q.append(C.box_da(nome, c0, c1, 'acciaio_zincato', smussa=0.003, seg=1))
    n = 12
    for k in range(n):
        x = -x0 + 0.025 + (2 * x0 - 0.05) * (k + 0.5) / n
        q.append(C.box_da(f'portante{k}', (x - 0.006, y0 + 0.025, z0 + 0.004), (x + 0.006, y1 - 0.025, z1), 'acciaio_zincato', smussa=0))
    for k in range(2):
        y = y0 + 0.025 + (y1 - y0 - 0.05) * (k + 1) / 3
        q.append(C.box_da(f'tondino{k}', (-x0 + 0.025, y - 0.005, z1 - 0.008), (x0 - 0.025, y + 0.005, z1 + 0.002), 'acciaio_zincato', smussa=0))
    for x in (-0.45, 0.45):
        q.append(C.box_da(f'maniglia{x}', (x - 0.07, y0 + 0.03, z1 - 0.004), (x + 0.07, y0 + 0.06, z1 + 0.012), 'ferro_scuro', smussa=0.004, seg=1))
    for x in (-0.5, 0.5):
        q.append(C.cil(f'nocca{x}', 0.014, 0.05, (x, YG, ZC), 'ferro_scuro', asse='X', seg=6))
        q.append(C.box_da(f'bandella{x}', (x - 0.022, YG - 0.11, -0.004), (x + 0.022, YG, 0.008), 'ferro_scuro', smussa=0.003, seg=1))
    grigliato = C.unisci('G8_Grigliato', q, (0, YG, ZC))
    C.figlio(grigliato, pozzetto)
    return pozzetto, grigliato


# ---------------------------------------------------------------- pompe, tubi, valvole, quadretto
def _galleggiante(nome, loc, rot, mat, p):
    o = C.tornio(nome, [(0, 0), (0.035, 0.012), (0.05, 0.05), (0.042, 0.09), (0.012, 0.125)], loc, mat, seg=10, rot=rot)
    p.append(o)


def _pompe():
    p = []
    for i, x in enumerate((-XP, XP)):
        y = 0.0
        zf = -PZ
        # corpo pompa (chiocciola) scuro, motore blu con l'anello, coperchio, maniglia, pressacavo
        p.append(_cil1(f'chiocciola{i}', 0.15, 0.155, (x, y, zf + 0.0775), 'ferro_scuro', 0.012))
        zm0, zm1 = zf + 0.155, zf + 0.48
        p.append(_cil1(f'motore{i}', 0.12, zm1 - zm0, (x, y, (zm0 + zm1) / 2), 'g8_pompa', 0.016))
        p.append(C.cil(f'anello{i}', 0.127, 0.03, (x, y, zm0 + 0.1), 'g8_pompa_scuro', seg=16))
        p.append(C.tornio(f'coperchio{i}', [(0.122, zm1 - 0.01), (0.122, zm1 + 0.02), (0.09, zm1 + 0.045), (0.0, zm1 + 0.052)], (x, y, 0), 'g8_pompa_scuro', seg=16))
        zt = zm1 + 0.05
        p.append(_tubo(f'maniglia{i}', [(x - 0.075, y, zt - 0.02), (x - 0.06, y, zt + 0.07), (x, y, zt + 0.095), (x + 0.06, y, zt + 0.07), (x + 0.075, y, zt - 0.02)], 0.011, 'acciaio_anello', passi=1))
        xg, yg = x - 0.06 * (1 if x > 0 else -1), -0.06
        p.append(C.cil(f'pressacavo{i}', 0.02, 0.04, (xg, yg, zt), 'plastica_nera', seg=8))
        # cavo che sale alla lamiera
        p.append(_tubo(f'cavo{i}', [(xg, yg, zt + 0.02), (x * 0.6, 0.14, -0.25), (x * 0.15, 0.28, -0.04)], 0.009, 'gomma_nera', passi=2))
        # mandata: esce dietro dalla chiocciola, sale, va al muro e ci entra a 2,45 m
        zu = zf + 0.085
        p.append(C.cil(f'flangia_uscita{i}', 0.07, 0.025, (x, 0.145, zu), 'ferro_scuro', asse='Y', seg=12))
        p.append(_condotta(f'mandata{i}', [(x, 0.13, zu), (x, YT, zu), (x, YT, 0.98), (x, YM - 0.09, 0.98), (x, YM - 0.09, 2.45), (x, YM + 0.02, 2.45)],
                           0.045, 'g8_tubo', curva=0.085, seg=10, passi=2))
        # valvola di ritegno: due flange, corpo d'ottone e il tappo davanti
        for z in (0.2, 0.37):
            p.append(C.cil(f'flangia_r{i}{z}', 0.08, 0.025, (x, YT, z), 'ferro_scuro', seg=10))
        p.append(C.cil(f'ritegno{i}', 0.068, 0.145, (x, YT, 0.285), 'ottone', seg=12))
        sx = 1 if x > 0 else -1          # il tappo guarda di fianco: davanti c'è il grigliato quando è aperto
        p.append(C.cil(f'ritegno_tappo{i}', 0.042, 0.06, (x + sx * 0.08, YT, 0.3), 'ottone', asse='X', seg=10))
        p.append(C.cil(f'ritegno_dado{i}', 0.03, 0.02, (x + sx * 0.115, YT, 0.3), 'ferro_scuro', asse='X', seg=6))
        # valvola a leva: flange, corpo, perno davanti e leva rossa in su (aperta)
        for z in (0.55, 0.71):
            p.append(C.cil(f'flangia_v{i}{z}', 0.08, 0.025, (x, YT, z), 'ferro_scuro', seg=10))
        p.append(C.cil(f'valvola{i}', 0.07, 0.135, (x, YT, 0.63), 'ottone', seg=12))
        p.append(C.cil(f'valvola_collo{i}', 0.03, 0.07, (x, YT - 0.095, 0.63), 'ottone', asse='Y', seg=8))
        yl = YT - 0.14
        p.append(C.box_da(f'leva{i}', (x - 0.018, yl - 0.012, 0.6), (x + 0.018, yl + 0.012, 0.85), 'rosso_sicurezza', smussa=0.008, seg=1))
        p.append(C.box_da(f'leva_impugnatura{i}', (x - 0.022, yl - 0.017, 0.76), (x + 0.022, yl + 0.017, 0.86), 'rosso_sicurezza', smussa=0.012, seg=1))
        # manometro sopra il tratto che va al muro
        ym, zm = 0.52, 1.1
        p.append(C.cil(f'mano_attacco{i}', 0.009, 0.06, (x, ym, zm - 0.055), 'ottone', seg=6))
        p.append(C.cil(f'mano_cassa{i}', 0.045, 0.025, (x, ym, zm), 'inchiostro', asse='Y', seg=12))
        p.append(C.cil(f'mano_faccia{i}', 0.037, 0.004, (x, ym - 0.014, zm), 'bianco_smalto', asse='Y', seg=10))
        p.append(C.box(f'mano_ago{i}', (0.032, 0.003, 0.005), (x + 0.008, ym - 0.017, zm + 0.006), 'rosso_sicurezza', smussa=0, rot=(0, math.radians(-30), 0)))
        # staffe al muro e rosone dove il tubo entra
        for z in (1.55, 2.12):
            p.append(C.cil(f'staffa_collare{i}{z}', 0.056, 0.035, (x, YM - 0.09, z), 'ferro_scuro', seg=10))
            p.append(C.box_da(f'staffa_braccio{i}{z}', (x - 0.012, YM - 0.04, z - 0.015), (x + 0.012, YM, z + 0.015), 'ferro_scuro', smussa=0))
        p.append(C.cil(f'rosone{i}', 0.075, 0.015, (x, YM - 0.0075, 2.45), 'ferro_scuro', asse='Y', seg=12))

    # quadretto di comando a muro, fra i due tubi: cassetta vuota fatta di pannelli (lo sportello con i comandi è a
    # parte), dentro la piastra arancio con i due teleruttori, gli interruttori e la morsettiera
    w, d, h = QW, QD, QH
    yq = YM - d
    t = 0.012
    p.append(C.box_da('quadretto_retro', (-w / 2, YM - t, ZQ), (w / 2, YM, ZQ + h), 'plastica_grigia', smussa=0.006, seg=1))
    p.append(C.box_da('quadretto_cielo', (-w / 2, yq + 0.01, ZQ + h - t), (w / 2, YM, ZQ + h), 'plastica_grigia', smussa=0.006, seg=1))
    p.append(C.box_da('quadretto_fondo', (-w / 2, yq + 0.01, ZQ), (w / 2, YM, ZQ + t), 'plastica_grigia', smussa=0.006, seg=1))
    for x in (-w / 2, w / 2 - t):
        p.append(C.box_da(f'quadretto_fianco{x}', (x, yq + 0.01, ZQ), (x + t, YM, ZQ + h), 'plastica_grigia', smussa=0.006, seg=1))
    yp = YM - t - 0.006
    p.append(C.box_da('quadretto_piastra', (-w / 2 + 0.03, yp, ZQ + 0.03), (w / 2 - 0.03, YM - t, ZQ + h - 0.03), 'arancio', smussa=0.003, seg=1))
    for k, x in enumerate((-0.08, 0.02)):
        p.append(C.box_da(f'teleruttore{k}', (x - 0.04, yp - 0.1, ZQ + 0.3), (x + 0.04, yp, ZQ + 0.42), 'plastica_grigia', smussa=0.008, seg=1))
        p.append(C.box_da(f'teleruttore_fronte{k}', (x - 0.025, yp - 0.104, ZQ + 0.34), (x + 0.025, yp - 0.1, ZQ + 0.38), 'plastica_bianca', smussa=0, seg=1))
    for k in range(3):
        x = 0.09 + k * 0.03
        p.append(C.box_da(f'interr{k}', (x - 0.013, yp - 0.07, ZQ + 0.31), (x + 0.013, yp, ZQ + 0.41), 'plastica_bianca', smussa=0.003, seg=1))
        p.append(C.box_da(f'interr_levetta{k}', (x - 0.006, yp - 0.085, ZQ + 0.36), (x + 0.006, yp - 0.07, ZQ + 0.38), 'plastica_blu', smussa=0, seg=1))
    p.append(C.box_da('canalina_q', (-w / 2 + 0.04, yp - 0.05, ZQ + 0.2), (w / 2 - 0.04, yp, ZQ + 0.25), 'plastica_grigia', smussa=0.004, seg=1))
    for k in range(9):
        x = -0.12 + k * 0.03
        p.append(C.box_da(f'morsetto{k}', (x - 0.012, yp - 0.045, ZQ + 0.07), (x + 0.012, yp, ZQ + 0.15), 'plastica_grigia' if k % 4 else 'giallo_sicurezza', smussa=0, seg=1))
    # lampeggiante dell'allarme sul quadretto
    p.append(C.cil('lampeggiante_base', 0.04, 0.025, (0.1, YM - d / 2, ZQ + h + 0.0125), 'plastica_nera', seg=12))
    p.append(C.tornio('lampeggiante', [(0.032, ZQ + h + 0.025), (0.032, ZQ + h + 0.07), (0.02, ZQ + h + 0.09), (0, ZQ + h + 0.095)], (0.1, YM - d / 2, 0), 'plastica_arancio', seg=12))
    # canalina dei cavi: giù per il muro, poi a terra fino alla lamiera
    p.append(C.box_da('canalina', (-0.035, YM - 0.05, 0.012), (0.035, YM, ZQ), 'plastica_grigia', smussa=0.006, seg=1))
    p.append(C.box_da('passacavi', (-0.05, 0.25, 0.006), (0.05, YM - 0.02, 0.04), 'ferro_medio', smussa=0.008, seg=1))
    p.append(C.box_da('pressacavi', (-0.075, 0.23, 0.006), (0.075, 0.33, 0.05), 'plastica_nera', smussa=0.012, seg=1))
    # galleggianti: uno sdraiato sull'acqua, uno (allarme di livello alto) appeso più su
    p.append(_tubo('cavo_gall1', [(0.0, 0.31, -0.03), (0.01, 0.22, -0.35), (0.05, 0.08, ZA + 0.03)], 0.006, 'gomma_nera', passi=2))
    _galleggiante('galleggiante1', (0.05, 0.08, ZA + 0.03), (math.radians(-80), 0, math.radians(10)), 'plastica_arancio', p)
    p.append(_tubo('cavo_gall2', [(0.05, 0.3, -0.03), (0.1, 0.3, -0.2)], 0.006, 'gomma_nera', passi=1))
    _galleggiante('galleggiante2', (0.1, 0.3, -0.325), (0, 0, 0), 'plastica_nera', p)
    pompe = C.unisci('G8_Pompe', p, (0, 0, 0))

    # sportello del quadretto con i comandi: targa, spie, selettori, interruttore generale, serratura
    q = []
    q.append(C.box_da('sportello', (-w / 2 + 0.012, yq, ZQ + 0.012), (w / 2 - 0.012, yq + 0.012, ZQ + h - 0.012), 'plastica_bianca', smussa=0.01, seg=1))
    for z in (ZQ + 0.08, ZQ + h - 0.08):
        q.append(C.cil(f'cerniera{z}', 0.008, 0.05, (-w / 2 + 0.012, yq - 0.002, z), 'plastica_grigia', seg=8))
    yf = yq - 0.002
    q.append(C.box_da('targa', (-0.12, yf - 0.002, ZQ + h - 0.085), (0.12, yf + 0.002, ZQ + h - 0.035), 'giallo_sicurezza', smussa=0))
    q.append(scritta('scritta', 'POMPE', 0.036, (0, yf - 0.004, ZQ + h - 0.06), DAVANTI, 'inchiostro'))
    for k, m in enumerate(('led_verde', 'led_verde', 'led_rosso', 'luce_gialla')):
        xk = -0.105 + k * 0.07
        q.append(C.cil(f'spia{k}', 0.017, 0.016, (xk, yf - 0.008, ZQ + 0.35), m, asse='Y', seg=10))
    for s in (-1, 1):
        xs = s * 0.08
        q.append(C.cil(f'selettore{s}', 0.03, 0.02, (xs, yf - 0.01, ZQ + 0.22), 'plastica_nera', asse='Y', seg=12))
        q.append(C.box(f'selettore_tacca{s}', (0.008, 0.012, 0.045), (xs, yf - 0.02, ZQ + 0.22), 'bianco_smalto', smussa=0, rot=(0, math.radians(35 * s), 0)))
        q.append(C.box_da(f'selettore_targa{s}', (xs - 0.035, yf - 0.002, ZQ + 0.155), (xs + 0.035, yf + 0.002, ZQ + 0.175), 'targhetta', smussa=0))
    q.append(C.box_da('interruttore_piastra', (-0.055, yf - 0.006, ZQ + 0.03), (0.055, yf, ZQ + 0.13), 'giallo_sicurezza', smussa=0.006, seg=1))
    q.append(C.cil('interruttore', 0.025, 0.025, (0, yf - 0.018, ZQ + 0.08), 'rosso_sicurezza', asse='Y', seg=10))
    q.append(C.box('interruttore_leva', (0.11, 0.02, 0.026), (0, yf - 0.03, ZQ + 0.08), 'rosso_sicurezza', smussa=0.008, seg=1))
    q.append(C.cil('serratura', 0.01, 0.01, (w / 2 - 0.035, yf - 0.003, ZQ + 0.25), 'ferro_scuro', asse='Y', seg=8))
    sportello = C.unisci('G8_Sportello', q, (-w / 2 + 0.012, yq - 0.002, 0))
    C.figlio(sportello, pompe)
    return pompe, sportello


def costruisci(contorno=True):
    C.collezione('G8 Pompe di sollevamento')
    pozzetto, grigliato = _pozzetto()
    pompe, sportello = _pompe()

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        x0, x1, y0 = -1.075, 1.15, -1.1
        pav = C.box_da('pavimento', (x0, y0, 0), (x1, YM, Q), 'pavimento', smussa=0.02)
        C.buca(pav, 'foro', (2 * (PX + SPW) + 0.02, 2 * (PY + SPW) + 0.02, 3), (0, 0, Q))
        cont.append(pav)
        cont.append(C.box_da('muro_n', (x0 - 0.15, YM, 0), (x1, YM + 0.15, Q + 2.75), 'intonaco', smussa=0.01))
        cont.append(C.box_da('muro_w', (x0 - 0.15, y0, 0), (x0, YM + 0.15, Q + 2.75), 'intonaco', smussa=0.01))
        cont.append(C.box_da('zoccolo_n', (x0, YM - 0.006, Q), (x1, YM, Q + 1.2), 'zoccolo', smussa=0))
        cont.append(C.box_da('zoccolo_w', (x0, y0, Q), (x0 + 0.006, YM, Q + 1.2), 'zoccolo', smussa=0))

    def posa(aperto):
        def f():
            pozzetto.location.z = Q
            pompe.location.z = Q
            grigliato.rotation_euler.x = math.radians(-95 if aperto else 0)
            sportello.rotation_euler.z = math.radians(-110 if aperto else 0)
        return f

    tutti = [pozzetto, grigliato, pompe, sportello] + cont
    return {
        'nome': NOME, 'radici': [pozzetto, pompe], 'contorno': cont, 'pezzi': {'grigliato': grigliato, 'sportello': sportello},
        'viste': [dict(nome='aperto', azimut=18, quota=50, lente=45, posa=posa(True), inquadra=tutti, margine=0.95, lato=(1100, 1200)),
                  dict(nome='chiuso', azimut=26, quota=24, lente=45, posa=posa(False), inquadra=tutti, margine=0.95, lato=(1100, 1200))],
    }
