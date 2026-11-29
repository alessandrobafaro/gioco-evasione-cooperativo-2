# B8 · Docce della testata ovest (Ala A): sei docce aperte lungo la parete, ognuna in un posto di 0,90 × 0,90 m,
# una panca per cambiarsi (in pianta 2,80 × 0,40 m) e l'appendiabiti a muro. Tubi a vista, come nelle docce comuni
# degli istituti: miscelatore a leva a 1,10 m, tubo che sale e soffione a 2,05 m.
#
# Oggetti per il gioco (tutte le radici sono esportate nell'origine):
#   B8_Doccia         origine sul muro (y = 0) a livello del pavimento, sotto l'asse del tubo: le quote sono vere;
#                     sporge verso -Y (il soffione a 0,32 m dal muro). Una per posto doccia, ogni 0,95 m
#   B8_Panca          origine a terra al centro; lunga 2,80 m su X, seduta a 0,45 m, imbullonata
#   B8_Appendiabiti   tavola con sei ganci doppi: origine sul muro (y = 0) al centro della tavola; sporge verso -Y.
#                     Va a circa 1,65 m da terra
#   B8_Asciugamano    figlio dell'appendiabiti: l'asciugamano arancio appeso al quarto gancio da sinistra. Origine nel
#                     punto d'aggancio (sul gancio, in cima all'asciugamano); si prende
import math
import bpy
from mathutils import Matrix
import comune as C

NOME = 'B8-docce'


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva: per tubetti, ganci e cavi piccoli (un terzo dei triangoli)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 2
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
ZM, ZS = 1.10, 2.05            # miscelatore, soffione
YS = -0.32                     # sporgenza del soffione


def _doccia():
    p = []
    yt = -0.05                 # asse del tubo a vista
    # miscelatore: rosone, corpo e leva
    p.append(C.cil('rosone', 0.07, 0.012, (0, -0.006, ZM), 'inox', asse='Y', smussa=0.004, seg=20))
    p.append(C.cil('corpo', 0.042, 0.075, (0, -0.045, ZM), 'inox', asse='Y', smussa=0.012, seg=18))
    p.append(C.cil('cappuccio', 0.03, 0.02, (0, -0.09, ZM), 'acciaio_anello', asse='Y', smussa=0.006, seg=16))
    p.append(_tubo('leva', [(0, -0.09, ZM), (0.05, -0.1, ZM - 0.02), (0.13, -0.1, ZM - 0.05)], 0.011, 'inox'))
    p.append(C.sfera('pomello', 0.018, (0.135, -0.1, ZM - 0.052), 'inox', seg=12))
    for x, m in ((-0.022, 'rosso_etichetta'), (0.022, 'plastica_blu')):
        p.append(C.cil(f'bollino{x}', 0.009, 0.006, (x, -0.1, ZM + 0.02), m, asse='Y', seg=10))
    # tubo che sale dal miscelatore, fascette a muro, gomito e braccio
    p.append(_tubo('tubo', [(0, yt, ZM + 0.03), (0, yt, ZM + 0.5), (0, yt, ZS - 0.05)], 0.015, 'acciaio_zincato'))
    for z in (ZM + 0.35, ZM + 0.75):
        p.append(C.box_da(f'fascetta{z}', (-0.03, yt - 0.02, z - 0.015), (0.03, 0, z + 0.015), 'ferro_medio', smussa=0.006, seg=1))
    p.append(_tubo('braccio', [(0, yt, ZS - 0.06), (0, yt - 0.01, ZS + 0.02), (0, yt - 0.08, ZS + 0.04), (0, YS + 0.04, ZS + 0.04)], 0.015, 'acciaio_zincato'))
    p.append(C.sfera('snodo', 0.026, (0, YS + 0.03, ZS + 0.035), 'inox', seg=12))
    # soffione largo, un po' inclinato in avanti
    p.append(C.tornio('soffione', [(0.02, 0.06), (0.03, 0.05), (0.09, 0.012), (0.1, 0.0), (0.0, -0.004)], (0, YS, ZS - 0.04), 'inox', seg=24, rot=(math.radians(-12), 0, 0)))
    for k in range(7):
        a = 2 * math.pi * k / 7
        r = 0.05 if k else 0.0
        p.append(C.cil(f'ugello{k}', 0.008, 0.008, (r * math.cos(a), YS + r * math.sin(a) * math.cos(math.radians(12)), ZS - 0.045 + r * math.sin(a) * math.sin(math.radians(-12))), 'ferro_scuro', seg=8))
    # portasapone a griglia
    p.append(C.box_da('portasapone', (-0.24, -0.11, 1.32), (-0.1, 0, 1.335), 'inox', smussa=0.004, seg=1))
    p.append(_tubo('ringhierina', [(-0.24, -0.11, 1.33), (-0.24, -0.11, 1.36), (-0.1, -0.11, 1.36), (-0.1, -0.11, 1.33)], 0.005, 'inox'))
    return C.unisci('B8_Doccia', p, (0, 0, 0))


def _panca():
    p = []
    L, P, H = 2.80, 0.40, 0.45
    for k in range(3):
        y = -P / 2 + 0.06 + k * (P - 0.12) / 2
        p.append(C.box('doga' + str(k), (L, 0.11, 0.035), (0, y, H - 0.0175), 'legno_chiaro', smussa=0.012, seg=2))
    # tre cavalletti di tubo quadro con la piastra a pavimento e la traversa per le scarpe
    for x in (-L / 2 + 0.18, 0, L / 2 - 0.18):
        p.append(C.box_da(f'traverso{x}', (x - 0.025, -P / 2 + 0.02, H - 0.085), (x + 0.025, P / 2 - 0.02, H - 0.035), 'acciaio_zincato', smussa=0.01, seg=1))
        for s in (-1, 1):
            y = s * (P / 2 - 0.06)
            p.append(C.box_da(f'gamba{x}{s}', (x - 0.025, y - 0.025, 0.012), (x + 0.025, y + 0.025, H - 0.085), 'acciaio_zincato', smussa=0.01, seg=1))
            p.append(C.box(f'piastra{x}{s}', (0.09, 0.09, 0.012), (x, y, 0.006), 'acciaio_zincato', smussa=0.004, seg=1))
            p.append(C.cil(f'bullone{x}{s}', 0.012, 0.012, (x, y + s * 0.03, 0.018), 'ferro_scuro', seg=8))
        p.append(C.box_da(f'piede_basso{x}', (x - 0.02, -P / 2 + 0.06, 0.12), (x + 0.02, P / 2 - 0.06, 0.16), 'acciaio_zincato', smussa=0.008, seg=1))
    for y in (-0.08, 0.08):
        p.append(C.box('scarpiera' + str(y), (L - 0.3, 0.09, 0.025), (0, y, 0.172), 'legno_chiaro', smussa=0.008, seg=1))
    return C.unisci('B8_Panca', p, (0, 0, 0))


def _appendiabiti():
    p = []
    L = 1.20
    p.append(C.box_da('tavola', (-L / 2, -0.022, -0.06), (L / 2, 0, 0.06), 'legno_chiaro', smussa=0.01, seg=2))
    for k in range(6):
        x = -L / 2 + 0.1 + k * (L - 0.2) / 5
        p.append(C.cil(f'base{k}', 0.018, 0.012, (x, -0.028, 0), 'inox', asse='Y', seg=12))
        # gancio doppio: il braccio lungo in alto, quello corto sotto
        p.append(_tubo(f'alto{k}', [(x, -0.03, 0.0), (x, -0.11, 0.03), (x, -0.135, 0.09)], 0.007, 'inox', passi=2))
        p.append(_tubo(f'basso{k}', [(x, -0.03, -0.005), (x, -0.06, -0.01), (x, -0.075, 0.015)], 0.007, 'inox', passi=2))
        p.append(C.sfera(f'punta{k}', 0.011, (x, -0.135, 0.092), 'inox', seg=6))
    for x in (-L / 2 + 0.04, L / 2 - 0.04):
        p.append(C.cil(f'vite{x}', 0.008, 0.006, (x, -0.024, 0), 'ferro_medio', asse='Y', seg=8))
    app = C.unisci('B8_Appendiabiti', p, (0, 0, 0))
    # asciugamano appeso al quarto gancio: il braccio lungo gli passa dentro, in cima
    x = -L / 2 + 0.1 + 3 * (L - 0.2) / 5
    asc = C.unisci('B8_Asciugamano', [C.box('asciugamano', (0.26, 0.03, 0.5), (x, -0.12, -0.2), 'stoffa_arancio', smussa=0.012, seg=3)], (x, -0.12, 0.05))
    C.figlio(asc, app)
    return app, asc


def costruisci(contorno=True):
    C.collezione('B8 Docce')
    doccia = _doccia()
    panca = _panca()
    app, asc = _appendiabiti()

    cont = []
    if contorno:
        x0, x1 = -1.75, 2.0
        cont += C.plastico(x0, -2.0, x1, 0, muri=('N', 'W'), alto=2.5)
        C.collezione('Anteprima (non si esporta)')
        # parete piastrellata e una seconda doccia accanto
        cont.append(C.box_da('piastrelle', (x0, -0.012, 0), (x1, 0, 2.2), 'piastrella', smussa=0))
        for k in range(1, 11):
            z = 0.2 * k
            cont.append(C.box_da(f'fuga_o{k}', (x0, -0.014, z - 0.003), (x1, -0.011, z + 0.003), 'cemento', smussa=0))
        for k in range(1, 17):
            x = x0 + 0.2 * k
            if x < x1:
                cont.append(C.box_da(f'fuga_v{k}', (x - 0.003, -0.014, 0), (x + 0.003, -0.011, 2.2), 'cemento', smussa=0))
        cont.append(C.box_da('coprifilo', (x0, -0.03, 2.2), (x1, 0, 2.23), 'piastrella', smussa=0.008))
        d2 = _doccia()
        d2.name = 'doccia_2'
        d2.location = (0.48, -0.014, 0)
        cont.append(d2)
        # canalina di scolo a pavimento, sotto le docce
        cont.append(C.box_da('canalina', (-1.3, -0.66, -0.004), (1.3, -0.54, 0.004), 'acciaio_zincato', smussa=0))
        for k in range(25):
            x = -1.2 + k * 0.1
            cont.append(C.box_da(f'fessura{k}', (x - 0.02, -0.64, 0.002), (x + 0.02, -0.56, 0.006), 'ferro_scuro', smussa=0))

    def posa():
        doccia.location = (-0.47, -0.014, 0)
        panca.location = (0, -1.55, 0)
        app.location = (x0, -1.05, 1.65)
        app.rotation_euler.z = math.radians(90)

    def aperto():
        posa()
        # l'asciugamano tolto dal gancio e steso sulla panca
        bpy.context.view_layer.update()
        asc.matrix_world = Matrix.Translation((-0.9, -1.56, 0.465)) @ Matrix.Rotation(math.radians(-88), 4, 'Z') @ Matrix.Rotation(math.radians(90), 4, 'X')

    return {
        'nome': NOME, 'radici': [doccia, panca, app], 'contorno': cont, 'pezzi': {'asciugamano': asc},
        'viste': [dict(nome='', azimut=30, quota=22, lente=50, posa=posa, inquadra=[doccia, panca, app] + cont, margine=0.95, lato=(1200, 1100)),
                  dict(nome='aperto', azimut=30, quota=22, lente=50, posa=aperto, inquadra=[doccia, panca, app] + cont, margine=0.95, lato=(1200, 1100))],
    }
