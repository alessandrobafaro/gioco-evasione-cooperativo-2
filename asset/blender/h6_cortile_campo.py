# H6 · Cortile passeggi: sbarra per le trazioni, righe del campo da calcetto, pallone.
# Dalla pianta (Cortile passeggi): campo 16,00 × 10,00 m con il cerchio di centrocampo (r 1,50) e le due aree
# 1,60 × 3,20 m davanti alle porte (H1); sbarra lunga 2,00 m fra due pali, vicino all'angolo sud-est del cortile.
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine; nessuna parte mobile):
#   H6_Sbarra   sbarra per le trazioni: due pali d'acciaio zincato a 2,00 m l'uno dall'altro con la sbarra a 2,20 m,
#               e a lato (verso +X) un terzo palo più basso con una seconda sbarra a 1,20 m (per le flessioni e gli
#               esercizi a terra). Origine a terra al centro della sbarra alta (è il segmento della pianta); il pezzo
#               basso sporge di 1,00 m verso +X. Plinti di cemento a filo terra (+4 cm).
#   H6_Righe    righe bianche del campo, strisce piatte larghe 8 cm a 2 mm sopra il pavimento (una mesh sola, senza
#               sovrapposizioni): perimetro 16 × 10 (le righe stanno dentro il rettangolo), linea di metà campo,
#               cerchio di centrocampo r 1,50 (asse della riga), dischetto di centrocampo, le due aree 1,60 × 3,20 e i
#               due dischetti del rigore a 2,50 m dalla linea di porta. Origine al centro del campo; il lato lungo è X.
#               Le porte H1 vanno con il filo davanti dei pali sulla linea di fondo (x = ±8,00).
#   H6_Pallone  pallone da calcio Ø 22 cm a pentagoni neri ed esagoni bianchi (generico), da raccogliere:
#               origine al centro (per stare a terra va a z = 0,11).
import math
import bpy
import bmesh
from mathutils import Vector
import comune as C

NOME = 'H6-cortile-campo'
CL, CW = 16.0, 10.0               # campo
LR = 0.08                         # larghezza delle righe
ZR = 0.002                        # quota delle righe
RC = 1.50                         # cerchio di centrocampo
AL, AW = 1.60, 3.20               # aree
DISCHETTO = 2.50                  # rigore: distanza dalla linea di porta
RP = 0.11                         # raggio del pallone
HS, HB = 2.20, 1.20               # quota della sbarra alta e della bassa
XS = 1.00                         # semidistanza dei pali della sbarra alta


# ---------------------------------------------------------------- righe del campo
def _righe():
    bm = bmesh.new()
    vv = {}

    def V(x, y):
        k = (round(x, 5), round(y, 5))
        if k not in vv:
            vv[k] = bm.verts.new((x, y, ZR))
        return vv[k]

    def faccia(pts):
        f = bm.faces.new([V(*q) for q in pts])
        if f.normal.z < 0:
            f.normal_flip()

    a, b, w, hw = CL / 2, CW / 2, LR, LR / 2
    ya = AW / 2
    # perimetro: quattro trapezi con gli angoli a 45°; sui lati corti i vertici dove arrivano le righe delle aree
    faccia([(-a, -b), (a, -b), (a - w, -b + w), (hw, -b + w), (-hw, -b + w), (-a + w, -b + w)])
    faccia([(a, b), (-a, b), (-a + w, b - w), (-hw, b - w), (hw, b - w), (a - w, b - w)])
    faccia([(-a, b), (-a, -b), (-a + w, -b + w), (-a + w, -ya), (-a + w, -ya + w), (-a + w, ya - w), (-a + w, ya), (-a + w, b - w)])
    faccia([(a, -b), (a, b), (a - w, b - w), (a - w, ya), (a - w, ya - w), (a - w, -ya + w), (a - w, -ya), (a - w, -b + w)])
    # aree: riga davanti (parallela alla linea di porta) e due righe di fianco
    for s in (-1, 1):
        xf = s * (a - AL)                 # filo esterno della riga davanti
        xi = xf + s * w                   # filo verso la porta
        x0, x1 = sorted((xf, xi))
        if s < 0:
            faccia([(x0, -ya), (x1, -ya), (x1, ya), (x0, ya), (x0, ya - w), (x0, -ya + w)])
        else:
            faccia([(x0, -ya), (x1, -ya), (x1, -ya + w), (x1, ya - w), (x1, ya), (x0, ya)])
        xg = s * (a - w)
        q0, q1 = sorted((xi, xg))
        faccia([(q0, ya - w), (q1, ya - w), (q1, ya), (q0, ya)])
        faccia([(q0, -ya), (q1, -ya), (q1, -ya + w), (q0, -ya + w)])
    # cerchio di centrocampo: i vertici speciali sono dove la linea di metà campo lo attraversa
    ro, ri = RC + hw, RC - hw
    to, ti = math.asin(hw / ro), math.asin(hw / ri)
    yo, yi = math.sqrt(ro * ro - hw * hw), math.sqrt(ri * ri - hw * hw)
    n = 64
    ang = [2 * math.pi * k / n - math.pi for k in range(n)]
    ang = [t for t in ang if min(abs(t - math.pi / 2), abs(t + math.pi / 2)) > ti + 0.02]
    for c in (math.pi / 2, -math.pi / 2):
        ang += [c - ti, c - to, c + to, c + ti]
    ang.sort()
    O = [(ro * math.cos(t), ro * math.sin(t)) for t in ang]
    I = [(ri * math.cos(t), ri * math.sin(t)) for t in ang]
    for k in range(len(ang)):
        j = (k + 1) % len(ang)
        faccia([O[k], O[j], I[j], I[k]])

    def interno(c, s):
        """Vertici del bordo interno del cerchio fra i due punti dove passa la riga (c = ±90°), in ordine di x crescente."""
        pts = [(ri * math.cos(t), ri * math.sin(t)) for t in (c - s * ti, c - s * to, c + s * to, c + s * ti)]
        return sorted(pts)
    # dischetto di centrocampo
    rs = 0.11
    ts = math.asin(hw / rs)
    ys = math.sqrt(rs * rs - hw * hw)
    ad = [2 * math.pi * k / 16 - math.pi for k in range(16)]
    ad = [t for t in ad if min(abs(t - math.pi / 2), abs(t + math.pi / 2)) > ts + 0.05]
    ad += [math.pi / 2 - ts, math.pi / 2 + ts, -math.pi / 2 - ts, -math.pi / 2 + ts]
    ad.sort()
    faccia([(rs * math.cos(t), rs * math.sin(t)) for t in ad])
    # linea di metà campo: quattro pezzi, fuori e dentro il cerchio
    faccia([(-hw, -b + w), (hw, -b + w), (hw, -yo), (-hw, -yo)])
    faccia([(-hw, yo), (hw, yo), (hw, b - w), (-hw, b - w)])
    giu = interno(-math.pi / 2, 1)
    faccia(giu + [(hw, -ys), (-hw, -ys)])
    su = interno(math.pi / 2, 1)
    faccia([(-hw, ys), (hw, ys)] + su[::-1])
    # dischetti del rigore
    for s in (-1, 1):
        xd = s * (a - DISCHETTO)
        faccia([(xd + 0.09 * math.cos(2 * math.pi * k / 12), 0.09 * math.sin(2 * math.pi * k / 12)) for k in range(12)])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    o = C._oggetto('righe', bm, 'linee_campo', (0, 0, 0), (0, 0, 0), 0, 1)
    return C.unisci('H6_Righe', [o], (0, 0, 0))


# ---------------------------------------------------------------- sbarra per le trazioni
def _palo(nome, x, h, p):
    p.append(C.box_da(nome + '_plinto', (x - 0.14, -0.14, 0), (x + 0.14, 0.14, 0.04), 'cemento', smussa=0.012, seg=1))
    p.append(C.cil(nome + '_flangia', 0.075, 0.016, (x, 0, 0.048), 'acciaio_zincato', seg=12))
    p.append(C.cil(nome, 0.045, h - 0.04, (x, 0, 0.04 + (h - 0.04) / 2), 'acciaio_zincato', seg=14))
    p.append(C.tornio(nome + '_tappo', [(0.049, h - 0.01), (0.049, h + 0.012), (0.035, h + 0.03), (0, h + 0.036)], (x, 0, 0), 'plastica_nera', seg=12))


def _sbarra():
    p = []
    _palo('palo_sx', -XS, HS + 0.12, p)
    _palo('palo_dx', XS, HS + 0.12, p)
    _palo('palo_basso', XS + 1.0, HB + 0.12, p)
    # sbarra alta: passa nei manicotti dei pali e sporge un poco
    p.append(C.cil('sbarra', 0.019, 2 * XS + 0.2, (0, 0, HS), 'acciaio_anello', asse='X', seg=12))
    for x in (-XS, XS):
        p.append(C.cil(f'manicotto{x}', 0.058, 0.09, (x, 0, HS), 'acciaio_zincato', seg=14))
    for s in (-1, 1):
        p.append(C.cil(f'tappo_sbarra{s}', 0.024, 0.02, (s * (XS + 0.1), 0, HS), 'plastica_nera', asse='X', seg=10))
    # sbarra bassa fra il palo destro e il palo basso
    p.append(C.cil('sbarra_bassa', 0.019, 1.1, (XS + 0.55, 0, HB), 'acciaio_anello', asse='X', seg=12))
    for x in (XS, XS + 1.0):
        p.append(C.cil(f'manicotto_b{x}', 0.058, 0.09, (x, 0, HB), 'acciaio_zincato', seg=14))
    p.append(C.cil('tappo_bassa', 0.024, 0.02, (XS + 1.1, 0, HB), 'plastica_nera', asse='X', seg=10))
    return C.unisci('H6_Sbarra', p, (0, 0, 0))


# ---------------------------------------------------------------- pallone
def _pallone():
    """Icosaedro diviso in 6 (36 triangolini per faccia) e gonfiato a sfera: le punte dell'icosaedro diventano i
    12 pentagoni neri (i triangolini con una coordinata baricentrica > 2/3), il resto i 20 esagoni bianchi."""
    t = (1 + 5 ** 0.5) / 2
    Vi = [Vector(v).normalized() for v in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t),
                                           (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    Fi = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
          (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    n = 6
    bm = bmesh.new()
    vv = {}

    def V(p):
        p = p.normalized() * RP
        k = (round(p.x, 6), round(p.y, 6), round(p.z, 6))
        if k not in vv:
            vv[k] = bm.verts.new(p)
        return vv[k]
    for A, B, Cc in Fi:
        A, B, Cc = Vi[A], Vi[B], Vi[Cc]

        def P(i, j):
            return A + (B - A) * (i / n) + (Cc - A) * (j / n)
        for i in range(n):
            for j in range(n - i):
                tris = [((i, j), (i + 1, j), (i, j + 1), (i + 1 / 3, j + 1 / 3))]
                if i + j < n - 1:
                    tris.append(((i + 1, j), (i + 1, j + 1), (i, j + 1), (i + 2 / 3, j + 2 / 3)))
                for q0, q1, q2, (ci, cj) in tris:
                    f = bm.faces.new((V(P(*q0)), V(P(*q1)), V(P(*q2))))
                    bb, cc = ci / n, cj / n
                    f.material_index = 1 if max(1 - bb - cc, bb, cc) > 2 / 3 else 0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = C._oggetto('pallone', bm, 'bianco_smalto', (0, 0, 0), (0, 0, 0), 0, 1)
    o.data.materials.append(C.materiale('inchiostro'))
    pallone = C.unisci('H6_Pallone', [o], (0, 0, 0), angolo_liscio=60)
    pallone.modifiers.remove(pallone.modifiers['Normali'])      # sulla sfera le normali pesate fanno le faccette
    return pallone


def costruisci(contorno=True):
    C.collezione('H6 Cortile campo')
    righe = _righe()
    sbarra = _sbarra()
    pallone = _pallone()
    radici = [sbarra, righe, pallone]

    cont, porte = [], []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('cortile', (-12.0, -10.8, -0.08), (13.2, 6.6, 0), 'asfalto', smussa=0.02))
        cont.append(C.box_da('campo', (-CL / 2 - 0.6, -CW / 2 - 0.6, -0.03), (CL / 2 + 0.6, CW / 2 + 0.6, 0.0008), 'campo_verde', smussa=0.01))
        # le porte del cortile (H1), solo per l'anteprima
        import h1_cortile as H1
        porte = [H1._porta(), H1._porta()]
        cont += porte
        C.collezione('H6 Cortile campo')

    def posa(vicino):
        def f():
            sbarra.location = (10.5, -7.5, 0)
            if porte:
                porte[0].location = (-CL / 2 - 0.45, 0, 0)
                porte[0].rotation_euler.z = math.radians(90)
                porte[1].location = (CL / 2 + 0.45, 0, 0)
                porte[1].rotation_euler.z = math.radians(-90)
            if vicino:
                pallone.location = (10.25, -8.05, RP)
            else:
                pallone.location = (2.2, -1.9, RP)
            pallone.rotation_euler = (math.radians(20), math.radians(-35), math.radians(10))
            # le righe sono vernice: nell'anteprima niente contorno nero (a 8 cm, visto da lontano, le coprirebbe)
            terra = bpy.data.collections.get('Terra (anteprima)')
            if terra and righe.name not in terra.objects:
                terra.objects.link(righe)
        return f

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=18, quota=30, lente=40, posa=posa(False), inquadra=radici + porte + cont[1:2], margine=0.95, lato=(1400, 1000)),
                  dict(nome='sbarra', azimut=-32, quota=12, lente=50, posa=posa(True), inquadra=[sbarra, pallone], margine=0.85, lato=(1100, 900))],
    }
