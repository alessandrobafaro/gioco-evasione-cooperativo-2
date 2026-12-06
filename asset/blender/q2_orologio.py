# Q2 · Orologio da muro degli spazi comuni (sale comuni, mensa, corridoi, biblioteca, infermeria, lavanderia, box
# agenti, uffici): tondo, Ø 30 cm, cassa nera, quadrante bianco con le tacche e i numeri, due lancette. Segna l'ora
# del gioco: le lancette le gira il gioco (src/arredi/tempo.gd) una volta al minuto di gioco, uguali per tutti.
#
# Oggetti per il gioco (una radice, esportata nell'origine):
#   Q2_Orologio          cassa e quadrante: origine sul muro (y = 0) al centro del quadrante, sporge 4,8 cm verso -Y
#     Q2_LancettaOre     figlia, perno nell'origine (sul muro, sull'asse del quadrante); punta verso +Z (le 12).
#     Q2_LancettaMinuti  figlia, come sopra.
#   Le lancette girano attorno all'asse Y di Blender (Z del .glb, la normale al muro): in senso orario guardando il
#   quadrante, cioè di -360° · minuti / 60 attorno a +Z del .glb (la lancetta dei minuti) e di -360° · ore / 12
#   (quella delle ore, con i minuti). A riposo segnano le 12 in punto.
# Le parti davanti al quadrante ne stanno fuori almeno 3 mm l'una dall'altra (tacche, numeri, lancette, perno).
import math
import bpy
import comune as C

NOME = 'Q2-orologio'

R = 0.15            # raggio della cassa
D = 0.003           # quanto ogni decoro sta davanti a quello che ha sotto
Y_QUADRANTE = -0.030


def _numero(nome, s, alto, x, z, y, mat):
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = D / 2
    cu.offset = 0.0006
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = 2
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
    ob.location = (x, y - D / 2, z)
    ob.rotation_euler = (math.pi / 2, 0, 0)
    return ob


def _lancetta(nome, lungo, largo, coda, y0, mat):
    """Lancetta piatta nel piano del quadrante, da y0 a y0 - D, dalla coda (sotto il perno) alla punta (verso +Z)."""
    import bmesh
    bm = bmesh.new()
    pts = [(-largo / 2, -coda), (largo / 2, -coda), (largo * 0.35, lungo - largo * 1.2), (0.0, lungo), (-largo * 0.35, lungo - largo * 1.2)]
    dietro = [bm.verts.new((x, y0, z)) for x, z in pts]
    davanti = [bm.verts.new((x, y0 - D, z)) for x, z in pts]
    bm.faces.new(dietro)
    bm.faces.new(list(reversed(davanti)))
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((dietro[i], dietro[j], davanti[j], davanti[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def costruisci(contorno=True):
    C.collezione('Q2 Orologio')
    p = []
    # cassa nera (un cilindro basso con l'asse sulla normale al muro) e il bordo che rigira sul quadrante
    p.append(C.cil('cassa', R, -Y_QUADRANTE, (0, Y_QUADRANTE / 2, 0), 'plastica_nera', asse='Y', seg=28, smussa=0.006))
    # (affonda mezzo millimetro nella cassa: la faccia di dietro mai a filo con quella della cassa)
    p.append(C.cil('quadrante', R - 0.013, D + 0.0005, (0, Y_QUADRANTE - D / 2 + 0.00025, 0), 'bianco_smalto', asse='Y', seg=28))
    yq = Y_QUADRANTE - D                       # faccia del quadrante
    p.append(C._oggetto('bordo', C._toro(R - 0.009, 0.0095, 28, 6), 'plastica_nera', (0, yq - 0.002, 0), (math.pi / 2, 0, 0), 0, 1))
    # tacche: grosse alle 12, 3, 6, 9; numeri da 1 a 12
    for h in range(12):
        a = math.radians(h * 30)
        grossa = h % 3 == 0
        lung, larg = (0.020, 0.007) if grossa else (0.012, 0.004)
        rr = R - 0.03 - lung / 2
        p.append(C.box(f'tacca{h}', (larg, D, lung), (math.sin(a) * rr, yq - D / 2, math.cos(a) * rr), 'plastica_nera', smussa=0,
                       rot=(0, a, 0)))
        rn = R - 0.067
        p.append(_numero(f'numero{h}', str(12 if h == 0 else h), 0.026, math.sin(a) * rn, math.cos(a) * rn, yq, 'plastica_nera'))
    # perno al centro, davanti alle lancette
    y_ore = yq - 0.0015
    y_min = y_ore - D - 0.0015
    p.append(C.cil('perno', 0.008, 0.006, (0, y_min - D - 0.003, 0), 'plastica_rossa', asse='Y', seg=10))
    corpo = C.unisci('Q2_Orologio', p, (0, 0, 0))
    ore = _lancetta('Q2_LancettaOre', 0.068, 0.012, 0.016, y_ore, 'plastica_nera')
    minuti = _lancetta('Q2_LancettaMinuti', 0.100, 0.008, 0.02, y_min, 'plastica_nera')
    for l in (ore, minuti):
        C.figlio(l, corpo)

    cont = C.parete(-0.4, 0.4, 0.7, 1.3) if contorno else []

    def posa():
        corpo.location = (0, 0, 1.0)      # sopra il pavimento dell'anteprima
        # le 10 e 10, l'ora delle foto degli orologi (in Blender il senso orario, visto dal davanti, è +Y)
        minuti.rotation_euler = (0, math.radians(10 * 6), 0)
        ore.rotation_euler = (0, math.radians(10 * 30 + 5), 0)

    return {
        'nome': NOME, 'radici': [corpo], 'contorno': cont,
        'viste': [dict(nome='', azimut=0, quota=4, lente=60, posa=posa, inquadra=[corpo], margine=0.8, lato=(900, 900))],
    }
