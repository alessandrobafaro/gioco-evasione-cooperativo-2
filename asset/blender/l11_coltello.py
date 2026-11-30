# L11 · Coltello da cucina (da cuoco), preso dall'armadio a sagome della cucina.
# Oggetto da raccogliere. SCALA: grandezza vera, 33 cm (lama 20 cm); la lama è più spessa del vero perché si legga.
# Un oggetto, adagiato sul piano XY con la punta verso +X e il filo verso -Y; origine al centro dell'ingombro.
# Nessuna parte mobile.
#   L11_Coltello   lama d'acciaio con il filo chiaro, ghiera, manico nero con tre rivetti
import math
import bmesh
import comune as C

NOME = 'L11-coltello'

C.colori({
    'l11_filo': ('#EEF3F6', 0.20, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def prisma(nome, pts, z0, z1, mat, smussa=0.0, seg=2):
    bm = bmesh.new()
    vb = [bm.verts.new((x, y, z0)) for x, y in pts]
    vt = [bm.verts.new((x, y, z1)) for x, y in pts]
    bm.faces.new(vb)
    bm.faces.new(vt)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((vb[i], vb[j], vt[j], vt[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def fondi(nome, parti):
    """Fonde i pezzi con l'origine al centro dell'ingombro e lo riporta nell'origine.
    Restituisce l'oggetto e la quota a cui va messo per stare appoggiato a terra."""
    import bpy
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    centro = tuple((a + b) / 2 for a, b in zip(lo, hi))
    ob = C.unisci(nome, parti, centro)
    ob.location = (0, 0, 0)
    return ob, centro[2] - lo[2]


def _coltello():
    p = []
    sp = 0.0045
    # profilo della lama: filo dritto che poi risale con la pancia fino alla punta, dorso dritto che scende alla punta
    xp, yp = 0.206, 0.005                                  # punta
    filo = [(0.0, -0.034)] + [(0.08 + (xp - 0.08) * t, -0.034 + (yp + 0.034) * t ** 2.2) for t in [i / 9 for i in range(10)]]
    dorso = [(0.12 + (xp - 0.12) * t, 0.018 - (0.018 - yp) * t ** 1.8) for t in [i / 7 for i in range(6, -1, -1)]] + [(0.0, 0.018)]
    lama = filo + dorso                                    # in giro: filo fino alla punta, poi il dorso all'indietro
    p.append(prisma('lama', lama, -sp / 2, sp / 2, 'inox', smussa=0.0012))
    # il filo affilato: una striscia chiara lungo il taglio, sopra e sotto
    dentro = [(x, y + 0.0055 * (1 - (max(0.0, x - 0.08) / (xp - 0.08)) ** 3)) for x, y in filo[:-1]]
    f = filo + dentro[::-1]
    p.append(prisma('filo_sopra', f, sp / 2 - 0.0002, sp / 2 + 0.0004, 'l11_filo'))
    p.append(prisma('filo_sotto', f, -sp / 2 - 0.0004, -sp / 2 + 0.0002, 'l11_filo'))
    # ghiera (il collo d'acciaio fra lama e manico)
    p.append(C.box_da('ghiera', (-0.014, -0.035, -0.009), (0.003, 0.021, 0.009), 'inox', smussa=0.005, seg=3))
    # manico nero, un po' panciuto, con i tre rivetti
    man = [(-0.014, -0.015), (-0.06, -0.0165), (-0.1, -0.017), (-0.122, -0.016), (-0.13, -0.011), (-0.13, 0.017),
           (-0.124, 0.022), (-0.1, 0.0215), (-0.06, 0.019), (-0.014, 0.0175)]
    p.append(prisma('manico', man, -0.0085, 0.0085, 'plastica_nera', smussa=0.006, seg=3))
    for x in (-0.034, -0.068, -0.102):
        p.append(C.cil(f'rivetto{x}', 0.0045, 0.0185, (x, 0.001, 0), 'alluminio', seg=12, smussa=0.0012))
    return fondi('L11_Coltello', p)


def costruisci(contorno=True):
    C.collezione('L11 Coltello')
    coltello, z = _coltello()

    def posa():
        coltello.location.z = z
        coltello.rotation_euler.z = math.radians(-18)

    return {
        'nome': NOME, 'radici': [coltello], 'contorno': [],
        'viste': [dict(nome='', azimut=10, quota=48, lente=60, posa=posa, inquadra=[coltello], margine=0.8, lato=(1100, 800))],
    }
