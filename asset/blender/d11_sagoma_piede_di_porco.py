# D11 · Il piede di porco sul pannello a sagome dell'officina, con la sua sagoma gialla (via di fuga 1).
# Il pannello della gabbia degli attrezzi (D3) non ha il piede di porco: questo pezzo lo aggiunge senza rifare D3.
# Va messo con la STESSA posizione e la stessa rotazione di D3_Gabbia: la sagoma cade sul pannello verde, nello spazio
# libero a destra della lima e sotto la livella (x da 1,08 a 1,26, z da 1,22 a 1,96 nelle coordinate di D3).
# La leva è L19 (stessa forma, stessi colori), appesa per il collo d'oca a un piolo, con lo scalpello in basso.
# Quando la leva manca resta la sagoma gialla vuota, come quella del martello di D3.
#
# Oggetti per il gioco:
#   D11_Sagoma         sagoma gialla della leva (2 mm sopra la faccia del pannello, come le sagome di D3) e il piolo a cui
#                      si appende; origine = origine di D3_Gabbia (a terra al centro della gabbia). Fissa.
#     D11_PiedeDiPorco figlio: la leva appesa. Origine al centro del suo ingombro, in (1,170, 1,546, 1,586) rispetto a
#                      D11_Sagoma. Si prende tirandola verso -Y (fuori dal piolo); al suo posto il giocatore riceve L19.
#                      Rimessa a posto, torna lì con rotazione nulla.
import math
import bmesh
from mathutils import Vector, Matrix
import comune as C
import l19_piede_di_porco as L19

NOME = 'D11-sagoma-piede-di-porco'
YP = 3.20 / 2 - 0.025          # faccia del pannello di D3 (B - 0,025)
U0, V0 = 1.105, 1.6175         # dove va l'origine della leva di riferimento (L19) sul pannello: x e z
YC = YP - 0.006 - 0.023        # asse della leva appesa: la penna (larga 4,6 cm) resta staccata dal pannello
SCARTO = 0.012                 # la sagoma è più grande della leva, come in D3

C.colori({
    'd3_pannello': ('#3F5E55', 0.70, 0),
    'd3_sagoma':   ('#F2C230', 0.60, 0),
})

# dalla posa di riferimento di L19 (adagiata, gancio a -X verso +Y) al pannello: X → -Z, Y → +X, Z → -Y
GIRA = Matrix(((0, 1, 0, U0), (0, 0, -1, YC), (-1, 0, 0, V0), (0, 0, 0, 1)))


def _piatto(nome, vertici, facce, y0, y1, mat):
    """Figura piana nel piano y0 (vertici [(x, z), ...] e facce), estrusa fino a y1 (come le sagome di D3)."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y0, z)) for x, z in vertici]
    ff = [bm.faces.new([vs[i] for i in f]) for f in facce]
    r = bmesh.ops.extrude_face_region(bm, geom=ff)
    for e in r['geom']:
        if isinstance(e, bmesh.types.BMVert):
            e.co.y = y1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def costruisci(contorno=True):
    C.collezione('D11 Sagoma del piede di porco')
    # sagoma e piolo
    _, vert, facce = L19.sagoma(SCARTO)
    p = [_piatto('sagoma', [(U0 + y, V0 - x) for x, y in vert], facce, YP, YP - 0.002, 'd3_sagoma')]
    piolo = GIRA @ Vector((-0.30, L19.RHO, 0))
    p.append(C.cil('piolo', 0.007, 0.05, (piolo.x, YP - 0.025, piolo.z), 'ferro_medio', asse='Y', seg=8))
    p.append(C.cil('piolo_testa', 0.011, 0.008, (piolo.x, YP - 0.048, piolo.z), 'ferro_medio', asse='Y', seg=10))
    sagoma = C.unisci('D11_Sagoma', p, (0, 0, 0))

    # la leva appesa
    q = L19.parti('d11_')
    import bpy
    bpy.context.view_layer.update()
    for o in q:
        o.matrix_world = GIRA @ o.matrix_world
        for m in o.modifiers:
            if m.type == 'BOOLEAN' and m.object:
                m.object.matrix_world = GIRA @ m.object.matrix_world
    centro, lo, hi = L19.centro_ingombro(q)
    leva = C.unisci('D11_PiedeDiPorco', q, tuple(centro))
    C.figlio(leva, sagoma)

    cont, cornice = [], []
    if contorno:
        # la gabbia D3 intera, solo per l'anteprima
        import d3_gabbia_attrezzi as D3
        d3 = D3.costruisci(contorno=False)
        ant = C.collezione('Anteprima (non si esporta)')
        tutti_d3 = [o for r in d3['radici'] for o in [r] + list(r.children_recursive)]
        for o in tutti_d3:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            ant.objects.link(o)
        cont = tutti_d3 + C.plastico(-1.75, -1.6 - 0.9, 1.75 + 0.6, 1.6, muri=('N', 'W'), alto=3.2, zoccolo=1.2)
        C.collezione('Anteprima (non si esporta)')
        r = C.box_da('riquadro', (0.25, 1.5, 1.0), (1.45, 1.6, 2.4), 'pavimento', smussa=0)
        r.hide_render = True
        cornice = [r]

    def posa(con_leva):
        def f():
            leva.hide_render = not con_leva
        return f

    return {
        'nome': NOME, 'radici': [sagoma], 'contorno': cont, 'pezzi': {'leva': leva},
        'viste': [
            dict(nome='', azimut=16, quota=8, lente=40, posa=posa(True), inquadra=cornice, margine=0.95, lato=(1000, 1100)),
            dict(nome='vuota', azimut=16, quota=8, lente=40, posa=posa(False), inquadra=cornice, margine=0.95, lato=(1000, 1100)),
        ],
    }
