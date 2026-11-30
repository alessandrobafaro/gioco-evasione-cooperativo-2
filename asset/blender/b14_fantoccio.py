# B14 · Fantoccio nel letto: il trucco classico per ingannare la conta di notte. Sul letto di sotto di B1, una sagoma
# fatta con un cuscino legato in vita con una cintura (il busto), un maglione arrotolato (le spalle), un asciugamano
# arrotolato (i fianchi) e due pantaloni della tuta arrotolati (le gambe), sotto la coperta tirata fino alle spalle;
# i piedi li fa la coperta piegata di B1, che resta sotto. Sul cuscino di B1 spunta una testa di cartapesta dipinta,
# con gli occhi chiusi e i capelli veri presi dal barbiere.
#
# Oggetti per il gioco (in B1 la testa del letto è verso -X e il lato aperto verso -Y):
#   B14_Fantoccio  origine al centro della faccia di sotto (sul piano del materasso): va sul materasso del letto
#                  basso di B1, nel punto (-0,03, 0, 0,49) del letto, senza rotazione. Il materasso di sotto di B1 è
#                  l'oggetto B1_MaterassoSotto, che si solleva: conviene agganciare il fantoccio a lui (nel suo spazio il
#                  punto è (-0,03, -0,37, 0))
#   B14_Coperta    figlia del fantoccio, con la stessa origine: la coperta con il risvolto del lenzuolo, adagiata sulla
#                  sagoma e ricadente sui fianchi del materasso. È rigida: si solleva o si toglie intera (per esempio
#                  tirandola su e verso -Y). Nell'anteprima "scoperto" c'è una sua copia piegata indietro verso i piedi.
#   B14_Testa      figlia del fantoccio, origine al centro della testa: si toglie
import math
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import comune as C
import b1_letto_a_castello as B1

NOME = 'B14-fantoccio'

C.colori({
    'b14_cartapesta':  ('#E8C29C', 0.85, 0),
    'b14_rotolo_blu':  ('#34507A', 0.95, 0),     # la testa dei rotoli: gli strati più scuri
    'b14_rotolo_gri':  ('#6C7178', 0.95, 0),
    'b14_rotolo_ara':  ('#B85E26', 0.95, 0),
})

ZM = 0.49            # piano del materasso basso di B1 (PIANI[0] - 0,02 + 0,15)
YM = 0.36            # metà larghezza del piano del materasso, dove la coperta comincia a ricadere
RHO = 0.035          # raggio della piega della coperta sullo spigolo del materasso
CAL = 0.10           # quanto ricade la coperta oltre lo spigolo
U0, U1 = -0.52, 0.90     # la coperta va dalle spalle fino ai piedi del letto
SP = 0.02            # spessore della coperta
TESTA = Vector((-0.70, 0.0, 0.652))     # centro della testa, sul cuscino di B1


def _rotolo(nome, a, b, r, mat, mat_testa, seg=10):
    """Indumento arrotolato da a a b: cilindro con le teste arrotondate e la spirale (un disco più scuro) alle teste."""
    a, b = Vector(a), Vector(b)
    d = b - a
    lun = d.length
    rot = d.to_track_quat('Z', 'Y').to_euler()
    prof = [(0.0, 0.004), (r * 0.75, 0.0), (r, 0.022), (r, lun - 0.022), (r * 0.75, lun), (0.0, lun - 0.004)]
    ob = C.tornio(nome, prof, tuple(a), mat, seg=seg, rot=rot)
    out = [ob]
    for k, (p, s) in enumerate(((a, -1), (b, 1))):
        q = p + d.normalized() * s * 0.0005
        disco = C.cil(f'{nome}_testa{k}', r * 0.6, 0.004, tuple(q), mat_testa, seg=8)
        disco.rotation_euler = rot
        out.append(disco)
    return out


def _fantoccio_parti():
    p = []
    # le spalle: un maglione grigio arrotolato di traverso, appena davanti al cuscino di B1
    p += _rotolo('spalle', (-0.47, -0.235, ZM + 0.066), (-0.47, 0.25, ZM + 0.066), 0.066, 'stoffa_grigia', 'b14_rotolo_gri')
    # il busto: un cuscino in lunghezza, stretto in vita da una cintura
    p.append(C.box('busto', (0.52, 0.36, 0.16), (-0.15, 0.01, ZM + 0.08), 'lenzuolo', smussa=0.06, seg=3, rot=(0, 0, math.radians(2))))
    p.append(C.box('cintura', (0.04, 0.368, 0.166), (-0.05, 0.012, ZM + 0.08), 'similpelle', smussa=0.06, seg=2, rot=(0, 0, math.radians(2))))
    p.append(C.box('fibbia', (0.05, 0.012, 0.04), (-0.05, -0.17, ZM + 0.085), 'ottone', smussa=0))
    # le gambe: due pantaloni della tuta arrotolati
    for k, y in enumerate((-0.085, 0.09)):
        p += _rotolo(f'gamba{k}', (0.06, y, ZM + 0.062), (0.47, y + 0.012 * (1 - 2 * k), ZM + 0.062), 0.062, 'stoffa_blu', 'b14_rotolo_blu')
    # i fianchi: un asciugamano arrotolato di traverso, sopra l'attacco delle gambe
    p += _rotolo('fianchi', (0.03, -0.19, ZM + 0.11), (0.045, 0.2, ZM + 0.11), 0.056, 'stoffa_arancio', 'b14_rotolo_ara')
    return p


def _testa():
    c = TESTA
    p = []
    # testa sdraiata sul fianco: la nuca verso il muro (+Y), la faccia verso la stanza (-Y), la cima verso -X
    p.append(C.sfera('cranio', 1.0, tuple(c), 'b14_cartapesta', seg=12, scala=(0.11, 0.092, 0.076)))
    p.append(C.sfera('capelli', 1.0, tuple(c + Vector((-0.02, 0.024, 0.0))), 'capelli_neri', seg=12, scala=(0.106, 0.088, 0.079)))
    for k, (d, r) in enumerate((((-0.1, 0.035, 0.035), 0.032),)):
        p.append(C.sfera(f'ciuffo{k}', r, tuple(c + Vector(d)), 'capelli_neri', seg=8, scala=(1, 1, 0.8)))
    p.append(C.sfera('naso', 0.02, tuple(c + Vector((0.03, -0.09, 0.0))), 'b14_cartapesta', seg=8, scala=(1.5, 1.0, 0.8)))
    p.append(C.sfera('orecchio', 0.026, tuple(c + Vector((0.0, 0.012, 0.074))), 'b14_cartapesta', seg=8, scala=(1.0, 0.75, 0.35)))
    # occhi chiusi e bocca, dipinti
    for z in (-0.03, 0.03):
        p.append(C.box(f'occhio{z}', (0.006, 0.006, 0.028), tuple(c + Vector((-0.008, -0.083, z))), 'inchiostro', smussa=0))
    p.append(C.box('bocca', (0.005, 0.006, 0.03), tuple(c + Vector((0.07, -0.07, 0.0))), 'rosso_etichetta', smussa=0))
    return C.unisci('B14_Testa', p, tuple(c))


# ---------------------------------------------------------------- la coperta adagiata sulla sagoma
def _proxy_scatola(dim, centro, rz):
    """Vertici e facce di una scatola (per il calcolo dell'appoggio della coperta)."""
    c, s = math.cos(rz), math.sin(rz)
    v = []
    for z in (-1, 1):
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            px, py = x * dim[0] / 2, y * dim[1] / 2
            v.append(Vector((centro[0] + c * px - s * py, centro[1] + s * px + c * py, centro[2] + z * dim[2] / 2)))
    f = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return v, f


class _Appoggio:
    """Quota della faccia di sotto della coperta: sagoma vista dall'alto (raggi verso il basso), lisciata come un telo
    teso che non entra mai nelle cose che copre."""
    PASSO = 0.02

    def __init__(self, fantoccio):
        verts, facce = [], []
        bpy.context.view_layer.update()
        mw = fantoccio.matrix_world
        for poly in fantoccio.data.polygons:
            facce.append([len(verts) + i for i in range(len(poly.vertices))])
            verts += [mw @ fantoccio.data.vertices[i].co for i in poly.vertices]
        # coperta piegata e cuscino di B1, che restano sotto
        for dim, cen, rz in (((0.36, B1.W - 0.26, 0.11), (B1.L / 2 - 0.3, 0, ZM + 0.05), -5), ((0.34, B1.W - 0.24, 0.11), (-B1.L / 2 + 0.26, 0, ZM + 0.045), -3)):
            v, f = _proxy_scatola(dim, cen, math.radians(rz))
            n = len(verts)
            verts += v
            facce += [[n + i for i in q] for q in f]
        albero = BVHTree.FromPolygons(verts, facce)
        p = self.PASSO
        self.x0, self.y0 = U0 - 0.1, -YM
        self.nx, self.ny = int((U1 - U0 + 0.2) / p) + 1, int(2 * YM / p) + 1
        grezzo = [[ZM] * self.nx for _ in range(self.ny)]
        for j in range(self.ny):
            for i in range(self.nx):
                x, y = self.x0 + i * p, self.y0 + j * p
                hit = albero.ray_cast(Vector((x, y, 2.0)), Vector((0, 0, -1)))
                if hit[0] is not None:
                    grezzo[j][i] = max(ZM, hit[0].z)
        base = [[g + 0.008 for g in riga] for riga in grezzo]
        h = [r[:] for r in base]
        for _ in range(40):
            n = [r[:] for r in h]
            for j in range(self.ny):
                for i in range(self.nx):
                    s, k = 0.0, 0
                    for dj in (-1, 0, 1):
                        for di in (-1, 0, 1):
                            jj, ii = min(max(j + dj, 0), self.ny - 1), min(max(i + di, 0), self.nx - 1)
                            s += h[jj][ii]
                            k += 1
                    n[j][i] = max(base[j][i], s / k)
            h = n
        # allargata di 4 cm (massimo sui vicini) e ri-lisciata: la griglia della coperta, più rada, non ci entra dentro
        r = 2
        d = [[max(h[jj][ii] for jj in range(max(j - r, 0), min(j + r, self.ny - 1) + 1) for ii in range(max(i - r, 0), min(i + r, self.nx - 1) + 1))
              for i in range(self.nx)] for j in range(self.ny)]
        for _ in range(3):
            n = [r_[:] for r_ in d]
            for j in range(self.ny):
                for i in range(self.nx):
                    vic = [d[min(max(j + dj, 0), self.ny - 1)][min(max(i + di, 0), self.nx - 1)] for dj in (-1, 0, 1) for di in (-1, 0, 1)]
                    n[j][i] = max(h[j][i], sum(vic) / 9)
            d = n
        self.h = d

    def __call__(self, x, y):
        p = self.PASSO
        fx = min(max((x - self.x0) / p, 0), self.nx - 1.001)
        fy = min(max((y - self.y0) / p, 0), self.ny - 1.001)
        i, j = int(fx), int(fy)
        a, b = fx - i, fy - j
        h = self.h
        return (h[j][i] * (1 - a) * (1 - b) + h[j][i + 1] * a * (1 - b) + h[j + 1][i] * (1 - a) * b + h[j + 1][i + 1] * a * b)


def _punto(app, x, v, sopra=0.0):
    """Punto della coperta (faccia di sotto) alla coordinata x e alla coordinata v misurata sul telo di traverso:
    sul materasso v = y; oltre ±YM la coperta gira sullo spigolo e ricade. `sopra` solleva lo strato (per la piega)."""
    s = 1 if v >= 0 else -1
    d = abs(v) - YM
    if d <= 0:
        return Vector((x, v, app(x, v) + sopra))
    he = app(x, s * YM)
    rho = RHO + min(sopra, 0.03)
    cz = he - RHO
    th = d / RHO
    if th <= math.pi / 2:
        return Vector((x, s * (YM + rho * math.sin(th)), cz + rho * math.cos(th)))
    return Vector((x, s * (YM + rho), cz - (d - RHO * math.pi / 2)))


def _telo(nome, app, nu, vs, piega=None):
    """Coperta: griglia nu × len(vs) adagiata con _punto, con il risvolto del lenzuolo in cima e il bordo cucito ai
    piedi e ai lati (spessore con Solidify). piega = (x della piega, raggio): la parte sopra la piega è rivoltata
    verso i piedi."""
    us = [U0 + (U1 - U0) * i / nu for i in range(nu + 1)]
    bm = bmesh.new()
    V = []
    for u in us:
        riga = []
        for v in vs:
            if piega and u < piega[0]:
                xf, r = piega
                t = xf - u
                if t <= math.pi * r:
                    th = t / r
                    q = _punto(app, xf, v, r * (1 - math.cos(th)))
                    q.x = xf - r * math.sin(th)
                else:
                    q = _punto(app, xf + (t - math.pi * r), v, 2 * r)
            else:
                q = _punto(app, u, v)
            riga.append(bm.verts.new(q + Vector((0, 0, SP))))
        V.append(riga)
    for i in range(nu):
        for j in range(len(vs) - 1):
            f = bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
            um = (us[i] + us[i + 1]) / 2
            vm = abs((vs[j] + vs[j + 1]) / 2)
            if um < U0 + 0.1:
                f.material_index = 1              # risvolto del lenzuolo
            elif um > U1 - 0.05 or vm > YM + 0.065:
                f.material_index = 2              # bordo cucito
    # le normali in su (sulla parte rivoltata vengono in giù: lo spessore va verso l'alto)
    for f in bm.faces:
        f.normal_update()
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    for m in ('coperta', 'lenzuolo', 'coperta_bordo'):
        me.materials.append(C.materiale(m))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    so = ob.modifiers.new('Spessore', 'SOLIDIFY')
    so.thickness = SP
    so.offset = -1
    so.material_offset_rim = 0
    so.use_even_offset = True
    return ob


def _vs(n_su):
    """Coordinate di traverso: n_su intervalli sul materasso, due file per parte per la ricaduta."""
    su = [-YM + 2 * YM * k / n_su for k in range(n_su + 1)]
    return [-(YM + CAL), -(YM + 0.045)] + su + [YM + 0.045, YM + CAL]


# ---------------------------------------------------------------- costruzione
def costruisci(contorno=True):
    C.collezione('B14 Fantoccio')
    parti = _fantoccio_parti()
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    o = Vector(((min(q.x for q in pts) + max(q.x for q in pts)) / 2, 0.0, ZM))
    fantoccio = C.unisci('B14_Fantoccio', parti, tuple(o))
    app = _Appoggio(fantoccio)
    telo = _telo('B14_Coperta_telo', app, 22, _vs(9))
    coperta = C.unisci('B14_Coperta', [telo], tuple(o))
    testa = _testa()
    for f in (coperta, testa):
        C.figlio(f, fantoccio)
    fantoccio.location = (0, 0, 0)          # si esporta nell'origine; in B1 va in o (vedi in testa)

    cont = []
    piegata = None
    if contorno:
        b1 = B1.costruisci(contorno=True)
        cont += b1['radici'] + b1['contorno']
        C.collezione('Anteprima (non si esporta)')
        piegata = _telo('coperta_piegata', app, 70, _vs(14), piega=(0.30, 0.075))
        cont.append(piegata)

    def posa(notte):
        def f():
            fantoccio.location = o
            coperta.hide_render = not notte
            piegata.hide_render = notte
        return f

    oggetti = [fantoccio, coperta, testa]
    return {
        'nome': NOME, 'radici': [fantoccio], 'contorno': cont, 'pezzi': {'coperta': coperta, 'testa': testa},
        'viste': [dict(nome='notte', azimut=-24, quota=14, lente=50, posa=posa(True), inquadra=oggetti, margine=0.6, lato=(1200, 950)),
                  dict(nome='scoperto', azimut=-24, quota=14, lente=50, posa=posa(False), inquadra=oggetti, margine=0.6, lato=(1200, 950))],
    }
