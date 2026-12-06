# D11 · Il piede di porco sul pannello a sagome dell'officina, con la sua sagoma gialla (via di fuga 1).
# Il pannello (D12) non ha il piede di porco: questo pezzo lo aggiunge. Va messo con la STESSA posizione, la stessa
# rotazione e la stessa scala (uniforme, K) di D12_Pannello: la sagoma cade sulla tavola verde, all'estremo est del
# pannello in pianta (x di pianta 25,42, a sinistra per chi guarda il pannello), alla quota degli altri attrezzi.
# La leva è L19 (stessa forma, stessi colori), appesa per il collo d'oca a un piolo, con lo scalpello in basso.
# Quando la leva manca resta la sagoma gialla vuota, come quelle degli altri attrezzi di D12.
#
# Oggetti per il gioco:
#   D11_Sagoma         sagoma gialla della leva (3 mm davanti alla faccia della tavola, come le sagome di D12) e il
#                      piolo a cui si appende; origine = origine di D12_Pannello (sul muro, a terra). Fissa.
#     D11_PiedeDiPorco figlio: la leva appesa. Origine al centro del suo ingombro. Si prende tirandola verso -Y (fuori
#                      dal piolo); al suo posto il giocatore riceve L19. Rimessa a posto, torna lì con rotazione nulla.
import math
import bmesh
from mathutils import Vector, Matrix
import comune as C
import l19_piede_di_porco as L19

NOME = 'D11-sagoma-piede-di-porco'
K = 0.8446                     # Mondo.SCALA_ALTEZZE (scala uniforme del pannello in gioco)
YP = -0.048                    # faccia della tavola di D12
YS = YP - 0.003                # faccia delle sagome di D12
X_LEVA = (24.21 - 25.42) / K   # centro della leva: x di pianta 25,42 (D12: X0_PIANTA 24,21)
U0, V0 = X_LEVA - 0.065, 1.6175  # dove va l'origine della leva di riferimento (L19) sul pannello: x e z
YC = YP - 0.006 - 0.023        # asse della leva appesa: la penna (larga 4,6 cm) resta staccata dal pannello
SCARTO = 0.012                 # la sagoma è più grande della leva

C.colori({
    'd12_pannello': ('#3F5E55', 0.70, 0),
    'd12_sagoma':   ('#F2C230', 0.60, 0),
})

# dalla posa di riferimento di L19 (adagiata, gancio a -X verso +Y) al pannello: X → -Z, Y → +X, Z → -Y
GIRA = Matrix(((0, 1, 0, U0), (0, 0, -1, YC), (-1, 0, 0, V0), (0, 0, 0, 1)))


def _piatto(nome, vertici, facce, y0, y1, mat):
    """Figura piana nel piano y0 (vertici [(x, z), ...] e facce), estrusa fino a y1 ."""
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
    # la sagoma comincia 4 mm dentro la tavola (il retro resta sepolto; a 1 mm la prova dei complanari lo vedeva a filo
    # della faccia verde) e arriva a YS, come quelle di D12
    p = [_piatto('sagoma', [(U0 + y, V0 - x) for x, y in vert], facce, YP + 0.004, YS, 'd12_sagoma')]
    piolo = GIRA @ Vector((-0.30, L19.RHO, 0))
    p.append(C.cil('piolo', 0.007, 0.054, (piolo.x, YP - 0.023, piolo.z), 'ferro_medio', asse='Y', seg=8))
    p.append(C.cil('piolo_testa', 0.011, 0.008, (piolo.x, YP - 0.052, piolo.z), 'ferro_medio', asse='Y', seg=10))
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
        # il pannello D12, solo per l'anteprima
        import d12_pannello_attrezzi as D12
        d12 = D12.costruisci(contorno=False)
        ant = C.collezione('Anteprima (non si esporta)')
        for o in d12['radici']:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            ant.objects.link(o)
            cont.append(o)
        cont += C.parete(U0 - 0.5, U0 + 0.6, 0.6, 2.4, y=0.0, verso=-1)
        C.collezione('Anteprima (non si esporta)')
        r = C.box_da('riquadro', (U0 - 0.25, YP - 0.1, 1.0), (U0 + 0.4, YP, 2.15), 'pavimento', smussa=0)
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
