# A14 · Scala aperta in acciaio che sale dalla sala comune ai ballatoi (Ala A; in pianta 4,00 × 1,20 m, lato est).
# Sale di 3,50 m in 4,00 m di sviluppo: 18 alzate da 19,4 cm, 17 pedate da 23,5 cm (circa 41°, una scala da officina).
# Due cosciali in lamiera piegata, gradini a vassoio in lamiera striata con il bordo giallo e niente alzate (ci si vede
# attraverso: sotto la rampa c'è l'unico punto che la telecamera di testata non copre), ringhiere a bacchette sui due lati.
#
# Oggetti per il gioco (un solo oggetto, niente parti mobili):
#   A14_ScalaBallatoi  origine a terra, al centro dell'ingombro 1,27 × 4,00 m. Sale verso +Y: il piede è a y = -2,00
#                      (il davanti, verso -Y), l'ultima alzata arriva a +3,50 sul filo y = +2,00, dove comincia il
#                      ballatoio (si aggancia al varco della ringhiera, A15_Varco).
import math
from mathutils import Vector
import bmesh
import comune as C

NOME = 'A14-scala-ballatoi'
DISL, SVIL = 3.50, 4.00
N = 18                       # alzate
A = DISL / N                 # alzata
G = SVIL / (N - 1)           # pedata
Y0, Y1 = -SVIL / 2, SVIL / 2
XS = 0.60                    # asse dei cosciali
XR = 0.635                   # piano delle ringhiere (montanti fissati di fianco ai cosciali)
H_CORR = 1.00                # corrimano sopra lo spigolo dei gradini
PEND = A / G


def zs(y):
    """Linea degli spigoli dei gradini."""
    return A + (y - Y0) * PEND


def prisma(nome, profilo, x0, x1, mat, smussa=0.0, seg=2):
    """Profilo (y, z) chiuso, estruso lungo X da x0 a x1."""
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in profilo]
    b = [bm.verts.new((x1, y, z)) for y, z in profilo]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(profilo)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], b[i], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def asta(nome, p0, p1, r, mat, seg=10):
    """Tondino dritto da p0 a p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C.cil(nome, r, d.length, tuple((p0 + p1) / 2), mat, seg=seg)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def costruisci(contorno=True):
    C.collezione('A14 Scala ai ballatoi')
    p = []
    # cosciali: lamiera alta 30 cm, il bordo alto 6 cm sopra gli spigoli; in basso poggiano su una piastra
    ya = Y0 - 0.10
    zt = lambda y: zs(y) + 0.06
    yb = ya + (0.30 - zt(ya)) / PEND + 0.0
    for s in (-1, 1):
        prof = [(ya, 0), (ya, zt(ya)), (Y1, zt(Y1)), (Y1, zt(Y1) - 0.30), (yb, 0)]
        p.append(prisma(f'cosciale{s}', prof, s * XS - 0.016, s * XS + 0.016, 'ferro_scuro', smussa=0.006))
        # risvolti della C (ali in alto e in basso, verso l'interno)
        for nome, dz in (('ala_alta', 0.0), ('ala_bassa', -0.30)):
            q0 = Vector((s * XS, ya + 0.02, zt(ya + 0.02) + dz))
            q1 = Vector((s * XS, Y1, zt(Y1) + dz))
            if dz < 0:
                q0 = Vector((s * XS, yb + 0.02, zt(yb + 0.02) + dz))
            d = q1 - q0
            ala = C.box(f'{nome}{s}', (0.05, d.length, 0.016), tuple((q0 + q1) / 2 + Vector((-s * 0.02, 0, -0.008 if dz == 0 else 0.008))), 'ferro_scuro', smussa=0.004)
            ala.rotation_euler.x = math.atan2(d.z, d.y)
            p.append(ala)
        p.append(C.box_da(f'piastra{s}', (s * XS - 0.08, ya - 0.04, 0), (s * XS + 0.08, yb + 0.04, 0.015), 'ferro_scuro', smussa=0.005))
        for dy in (ya + 0.02, yb - 0.02):
            p.append(C.cil(f'tassello{s}{dy}', 0.014, 0.02, (s * (XS + 0.05), dy, 0.02), 'ferro_medio', smussa=0.004))
        # piastra in cima, che si imbullona al bordo del ballatoio
        p.append(C.box_da(f'attacco{s}', (s * XS - 0.07, Y1 - 0.01, zt(Y1) - 0.34), (s * XS + 0.07, Y1 + 0.012, zt(Y1)), 'ferro_scuro', smussa=0.004))
    # gradini a vassoio: piano in lamiera striata, bordo giallo, squadrette sotto
    xi = XS - 0.016
    for k in range(1, N):
        y, z = Y0 + (k - 1) * G - 0.02, k * A
        p.append(C.box_da(f'pedata{k}', (-xi, y, z - 0.035), (xi, y + 0.27, z), 'ferro_medio', smussa=0.006, seg=1))
        p.append(C.box_da(f'bordo{k}', (-xi + 0.01, y - 0.006, z - 0.05), (xi - 0.01, y + 0.045, z + 0.004), 'giallo_sicurezza', smussa=0.004, seg=1))
        for r in range(3):
            yr = y + 0.09 + r * 0.06
            p.append(C.box_da(f'striatura{k}_{r}', (-xi + 0.06, yr, z), (xi - 0.06, yr + 0.018, z + 0.006), 'ferro_medio', smussa=0.0))
        for s in (-1, 1):
            p.append(C.box_da(f'squadretta{k}{s}', (s * xi - (0.035 if s > 0 else 0), y + 0.04, z - 0.09), (s * xi + (0.035 if s < 0 else 0), y + 0.23, z - 0.035), 'ferro_scuro', smussa=0))
    # ringhiere sui due lati: montanti avvitati ai cosciali, corrimano, corrente basso e bacchette
    for s in (-1, 1):
        x = s * XR
        yp = [Y0 + 0.06, Y0 + 1.3, Y0 + 2.55, Y1 - 0.40]
        for i, y in enumerate(yp):
            zb = 0 if i == 0 else zt(y) - 0.26
            p.append(C.box_da(f'montante{s}{i}', (x - 0.02, y - 0.02, zb), (x + 0.02, y + 0.02, zs(y) + H_CORR - 0.01), 'blu_letto', smussa=0.006))
        p.append(C.box_da(f'piedino{s}', (x - 0.05, yp[0] - 0.05, 0), (x + 0.05, yp[0] + 0.05, 0.012), 'ferro_scuro', smussa=0.004))
        ye = Y1 + 0.02
        p.append(asta(f'corrimano{s}', (x, yp[0], zs(yp[0]) + H_CORR), (x, ye, zs(ye) + H_CORR), 0.026, 'ferro_scuro', seg=12))
        p.append(C.sfera(f'tappo{s}', 0.03, (x, yp[0], zs(yp[0]) + H_CORR), 'ferro_scuro', seg=12))
        p.append(asta(f'corrente{s}', (x, yp[0], zs(yp[0]) + 0.14), (x, ye, zs(ye) + 0.14), 0.014, 'blu_letto', seg=8))
        nb = int((ye - yp[0]) / 0.13)
        for b in range(1, nb):
            y = yp[0] + b * (ye - yp[0]) / nb
            if any(abs(y - q) < 0.04 for q in yp):
                continue
            p.append(asta(f'bacchetta{s}_{b}', (x, y, zs(y) + 0.14), (x, y, zs(y) + H_CORR - 0.01), 0.011, 'blu_letto', seg=8))
    scala = C.unisci('A14_ScalaBallatoi', p)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont += C.plastico(-1.9, -2.9, 1.9, Y1 + 1.2, muri=('N',), alto=4.7)
        # il ballatoio d'arrivo, attaccato al muro di fondo, con un pezzo di ringhiera e il varco
        cont.append(C.box_da('ballatoio', (-1.9, Y1, DISL - 0.16), (1.9, Y1 + 1.2, DISL), 'acciaio_zincato', smussa=0.01))
        cont.append(C.box_da('fascia', (-1.9, Y1 - 0.02, DISL - 0.2), (1.9, Y1 + 0.01, DISL + 0.1), 'ferro_scuro', smussa=0.006))
        for s in (-1, 1):
            x0, x1 = s * 0.635, s * 1.9
            cont.append(C.box_da(f'ring{s}', (min(x0, x1) - 0.02, Y1 - 0.02, DISL + 1.07), (max(x0, x1) + 0.02, Y1 + 0.02, DISL + 1.1), 'ferro_scuro', smussa=0.006))
            for x in (x0, s * 1.3, x1 - s * 0.02):
                cont.append(C.box_da(f'mont{s}{x}', (x - 0.02, Y1 - 0.02, DISL), (x + 0.02, Y1 + 0.02, DISL + 1.07), 'blu_letto', smussa=0.006))
        cont.append(C.manichino((-1.0, -2.6, 0)))

    return {
        'nome': NOME, 'radici': [scala], 'contorno': cont,
        'viste': [dict(nome='', azimut=58, quota=16, lente=50, inquadra=[scala] + cont, margine=0.9, lato=(1100, 1100))],
    }
