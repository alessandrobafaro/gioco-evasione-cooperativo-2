# L19 · Piede di porco dell'officina (via di fuga 1): la leva che solleva il chiusino del cunicolo e, in mano, stende il
# tecnico. Sta sul pannello a sagome della gabbia degli attrezzi (D3); appesa al suo posto è D11, che ha anche la sagoma.
# Oggetto da raccogliere. SCALA: grandezza vera, lunga 73 cm (barra Ø 25 mm, un po' più grossa del vero perché si legga).
# Barra rossa a collo d'oca: da una parte il gancio a J con la penna spaccata (il "piede di porco"), dall'altra la punta
# a scalpello piegata di 12°; le due punte sono d'acciaio lucido.
#
# Oggetti per il gioco (uno, nessuna parte mobile):
#   L19_PiedeDiPorco  adagiato sul piano XY come se fosse a terra: la barra lungo X, il gancio a -X che si apre verso +Y,
#                     la punta a scalpello a +X. Origine al centro dell'ingombro (73 × 16,5 × 3,6 cm): il fondo sta a
#                     z = -0,018, quindi a terra va a z = +0,018.
#                     Presa per la mano del personaggio: sulla barra, a (+0,12, 0, 0) dall'origine; la barra corre
#                     lungo X (da tenere con la punta a scalpello in avanti, il gancio dietro la mano).
# Le funzioni parti() e sagoma() servono anche a D11 (la stessa leva appesa al pannello, con la sua sagoma gialla).
import math
import bmesh
from mathutils import Vector, Matrix
import comune as C

NOME = 'L19-piede-di-porco'

R = 0.0125                     # raggio della barra
RHO = 0.065                    # raggio del collo d'oca (asse)
XG = -0.255                    # dove la barra comincia a piegare
XS = 0.33                      # dove comincia la punta a scalpello
PIEGA_S = 12                   # gradi della punta a scalpello (verso +Y)
L_S, L_P = 0.07, 0.055         # lunghezza dello scalpello e della penna
FINE_ARCO = -300               # il gancio gira da -90° a -300° attorno al centro (XG, RHO)


def _arco(n=14):
    """Punti dell'asse del collo d'oca, dalla barra dritta alla penna."""
    out = []
    for i in range(n + 1):
        t = math.radians(-90 + (FINE_ARCO + 90) * i / n)
        out.append(Vector((XG + RHO * math.cos(t), RHO + RHO * math.sin(t), 0.0)))
    return out


def _dir_penna():
    t = math.radians(FINE_ARCO)
    return Vector((math.sin(t), -math.cos(t), 0.0))       # tangente in fondo all'arco (l'arco gira all'indietro)


def guaina(nome, punti, r, mat, lati=10):
    """Tubo a sezione tonda lungo una spezzata, chiuso alle teste (come in L15)."""
    bm = bmesh.new()
    P = [Vector(q) for q in punti]
    n = len(P)
    T = [(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized() for i in range(n)]
    u = Vector((0, 0, 1))
    giri = []
    for i in range(n):
        u = (u - T[i] * u.dot(T[i])).normalized()
        v = T[i].cross(u)
        giri.append([bm.verts.new(P[i] + r * (math.cos(2 * math.pi * j / lati) * u + math.sin(2 * math.pi * j / lati) * v))
                     for j in range(lati)])
    for i in range(n - 1):
        A, B = giri[i], giri[i + 1]
        for j in range(lati):
            k = (j + 1) % lati
            bm.faces.new((A[j], B[j], B[k], A[k]))
    bm.faces.new(giri[0][::-1])
    bm.faces.new(giri[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def cuneo(nome, L, base, punta, mat, dove, angolo, tacca=False):
    """Punta schiacciata lungo +X: sezione base (spessore in Y, larghezza in Z) che si stringe fino alla punta.
    Poi girata di `angolo` gradi attorno a Z e portata in `dove`. Con tacca, la punta è spaccata in due (la penna)."""
    bm = bmesh.new()
    (tb, wb), (tp, wp) = base, punta
    vs = []
    for x, t, w in ((0.0, tb, wb), (L, tp, wp)):
        vs.append([bm.verts.new((x, sy * t / 2, sz * w / 2)) for sy, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    a, b = vs
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    for j in range(4):
        k = (j + 1) % 4
        bm.faces.new((a[j], a[k], b[k], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0.002, 1)
    if tacca:
        C.buca(ob, nome + '_tacca', (L * 1.1, 0.05, wp * 0.36), (L, 0, 0))
    M = Matrix.Translation(dove) @ Matrix.Rotation(math.radians(angolo), 4, 'Z')
    ob.matrix_world = M
    for c in ob.modifiers:
        if c.type == 'BOOLEAN' and c.object:
            c.object.matrix_world = M @ c.object.matrix_world
    return ob


def parti(pref=''):
    """I pezzi della leva nella posa di riferimento (adagiata, asse della barra a z = 0, gancio a -X verso +Y)."""
    asse = [Vector((XS, 0, 0)), Vector((0.1, 0, 0)), Vector((-0.1, 0, 0))] + _arco()
    p = [guaina(pref + 'barra', asse, R, 'rosso_sicurezza')]
    # punta a scalpello, piegata verso +Y
    p.append(cuneo(pref + 'scalpello', L_S, (2 * R * 0.95, 2 * R * 0.95), (0.004, 0.032), 'acciaio_anello',
                   Vector((XS - 0.004, 0, 0)), PIEGA_S))
    # penna spaccata in fondo al gancio
    fine = asse[-1]
    d = _dir_penna()
    p.append(cuneo(pref + 'penna', L_P, (2 * R * 0.95, 2 * R * 0.95), (0.005, 0.046), 'acciaio_anello',
                   fine - d * 0.004, math.degrees(math.atan2(d.y, d.x)), tacca=True))
    return p


def _asse_e_larghezze():
    """Asse della leva vista dall'alto, dalla punta dello scalpello alla punta della penna, con il mezzo spessore."""
    a = math.radians(PIEGA_S)
    pts = [(Vector((XS + L_S * math.cos(a), L_S * math.sin(a), 0)), 0.002),
           (Vector((XS + L_S * 0.5 * math.cos(a), L_S * 0.5 * math.sin(a), 0)), R * 0.55),
           (Vector((XS, 0, 0)), R)]
    for x in (0.2, 0.0, -0.2):
        pts.append((Vector((x, 0, 0)), R))
    pts += [(q, R) for q in _arco()]
    fine = pts[-1][0]
    d = _dir_penna()
    pts += [(fine + d * L_P * 0.5, R * 0.6), (fine + d * L_P, 0.0025)]
    return pts


def sagoma(scarto):
    """Contorno della leva vista dall'alto, allargato di `scarto` (la sagoma del pannello). Restituisce il contorno
    [(x, y), ...] e la stessa figura come vertici [(x, y), ...] e facce [(i, j, k[, l]), ...]."""
    pts = _asse_e_larghezze()
    n = len(pts)
    sx, dx = [], []
    for i, (c, w) in enumerate(pts):
        t = (pts[min(i + 1, n - 1)][0] - pts[max(i - 1, 0)][0]).normalized()
        nr = Vector((-t.y, t.x, 0))
        sx.append(c + nr * (w + scarto))
        dx.append(c - nr * (w + scarto))
    def tappo(c, t, w, verso):
        nr = Vector((-t.y, t.x, 0))
        return [c + (nr * math.cos(a) + t * math.sin(a) * verso) * (w + scarto) for a in
                [math.radians(90 - 180 * k / 6) for k in range(1, 6)]]
    t_fine = (pts[-1][0] - pts[-2][0]).normalized()
    t_ini = (pts[1][0] - pts[0][0]).normalized()
    tf = tappo(pts[-1][0], t_fine, pts[-1][1], 1)
    ti = tappo(pts[0][0], -t_ini, pts[0][1], 1)
    # il contorno, e la stessa sagoma già divisa in facce: un nastro di quadrilateri lungo l'asse e due ventagli in
    # fondo (il poligono concavo del gancio non si fa tagliare bene in triangoli)
    giro = sx + tf + dx[::-1] + ti
    vert = sx + dx + [pts[-1][0], pts[0][0]] + tf + ti
    cf, ci, kf, ki = 2 * n, 2 * n + 1, 2 * n + 2, 2 * n + 2 + len(tf)
    facce = [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)]
    anello = [n - 1] + list(range(kf, kf + len(tf))) + [2 * n - 1]
    facce += [(cf, anello[k], anello[k + 1]) for k in range(len(anello) - 1)]
    anello = [n] + list(range(ki, ki + len(ti))) + [0]
    facce += [(ci, anello[k], anello[k + 1]) for k in range(len(anello) - 1)]
    return [(q.x, q.y) for q in giro], [(q.x, q.y) for q in vert], facce


def centro_ingombro(oggetti):
    import bpy
    bpy.context.view_layer.update()
    pts = C._punti(oggetti)
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    return (lo + hi) / 2, lo, hi


def costruisci(contorno=True):
    C.collezione('L19 Piede di porco')
    p = parti()
    centro, lo, hi = centro_ingombro(p)
    leva = C.unisci('L19_PiedeDiPorco', p, tuple(centro))
    leva.location = (0, 0, 0)
    alto = centro.z - lo.z

    def posa():
        leva.location.z = alto
        leva.rotation_euler.z = math.radians(-24)

    return {
        'nome': NOME, 'radici': [leva], 'contorno': [],
        'viste': [dict(nome='', azimut=14, quota=46, lente=60, posa=posa, inquadra=[leva], margine=0.84, lato=(1200, 900))],
    }
