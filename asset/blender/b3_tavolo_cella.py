# B3 · Tavolino e sgabelli fissi della cella doppia (Ala A). Dalla pianta: tavolo 1,25 × 0,50 m contro il muro, sotto
# la finestra; due sgabelli tondi (diametro 0,32 m) a 0,57 m dal centro del tavolo, uno a -0,33 e uno a +0,38 m.
# Tutto imbullonato: il tavolo ha due gambe davanti con la piastra a pavimento e due squadrette nel muro; gli
# sgabelli una colonna sola su una flangia con quattro bulloni. Telaio blu come il letto (B1), piani di laminato.
#
# Oggetti per il gioco (nessuna parte mobile):
#   B3_Tavolo     origine a terra al centro dell'ingombro; davanti verso -Y, il retro va contro il muro (+Y)
#   B3_Sgabello   origine a terra al centro della colonna
import math
import bpy
import comune as C

NOME = 'B3-tavolo-cella'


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
L, P, HT = 1.25, 0.50, 0.75     # tavolo: lunghezza, profondità, quota del piano
HS, RS = 0.46, 0.16             # sgabello: quota della seduta, raggio


def _bulloni(nome, cx, cy, d, z, parti, n=4, r=0.011):
    for k in range(n):
        a = math.pi / 4 + 2 * math.pi * k / n
        parti.append(C.cil(f'{nome}{k}', r, 0.012, (cx + d * math.cos(a), cy + d * math.sin(a), z + 0.006), 'ferro_scuro', seg=8))


def _tavolo():
    p = []
    # piano di laminato con il bordo in rilievo
    p.append(C.box_da('piano', (-L / 2, -P / 2, HT - 0.035), (L / 2, P / 2, HT), 'legno_chiaro', smussa=0.012, seg=3))
    p.append(C.box_da('bordo', (-L / 2 - 0.004, -P / 2 - 0.004, HT - 0.03), (L / 2 + 0.004, P / 2 + 0.004, HT - 0.012), 'legno_scuro', smussa=0.006))
    # telaio sotto il piano
    T = 0.045
    zt = HT - 0.035
    p.append(C.box_da('telaio_davanti', (-L / 2 + 0.04, -P / 2 + 0.03, zt - 0.06), (L / 2 - 0.04, -P / 2 + 0.03 + T, zt), 'blu_letto', smussa=0.01))
    p.append(C.box_da('telaio_dietro', (-L / 2 + 0.04, P / 2 - 0.02 - T, zt - 0.06), (L / 2 - 0.04, P / 2 - 0.02, zt), 'blu_letto', smussa=0.01))
    for s in (-1, 1):
        x = s * (L / 2 - 0.04 - T / 2)
        p.append(C.box_da(f'telaio_fianco{s}', (x - T / 2, -P / 2 + 0.03, zt - 0.06), (x + T / 2, P / 2 - 0.02, zt), 'blu_letto', smussa=0.01))
        # gamba davanti, piastra a pavimento e bulloni
        yg = -P / 2 + 0.03 + T / 2
        p.append(C.box(f'gamba{s}', (0.055, 0.055, zt - 0.06 - 0.012), (x, yg, (zt - 0.06 + 0.012) / 2), 'blu_letto', smussa=0.015, seg=2))
        p.append(C.box(f'piastra{s}', (0.13, 0.13, 0.012), (x, yg, 0.006), 'blu_letto', smussa=0.004, seg=1))
        _bulloni(f'bullone{s}', x, yg, 0.045, 0.012, p)
        # squadretta nel muro, sotto il piano
        xs = s * (L / 2 - 0.25)
        p.append(C.box_da(f'piatto_muro{s}', (xs - 0.03, P / 2 - 0.012, zt - 0.26), (xs + 0.03, P / 2, zt), 'blu_letto', smussa=0.004, seg=1))
        p.append(_tubo(f'saetta{s}', [(xs, P / 2 - 0.01, zt - 0.23), (xs, P / 2 - 0.08, zt - 0.12), (xs, P / 2 - 0.2, zt - 0.03)], 0.012, 'blu_letto'))
        for z in (zt - 0.05, zt - 0.21):
            p.append(C.cil(f'tassello{s}{z}', 0.011, 0.01, (xs, P / 2 - 0.015, z), 'ferro_scuro', asse='Y', seg=8))
    # poggiapiedi fra le gambe
    p.append(C.cil('poggiapiedi', 0.016, L - 0.14, (0, -P / 2 + 0.03 + T / 2, 0.16), 'blu_letto', asse='X'))
    return C.unisci('B3_Tavolo', p, (0, 0, 0))


def _sgabello():
    p = []
    # seduta di laminato su un piatto di ferro
    p.append(C.cil('seduta', RS, 0.035, (0, 0, HS - 0.0175), 'legno_chiaro', smussa=0.012, seg=20))
    p.append(C.cil('bordo_seduta', RS + 0.004, 0.012, (0, 0, HS - 0.022), 'legno_scuro', seg=20))
    p.append(C.cil('piatto', 0.10, 0.02, (0, 0, HS - 0.045), 'blu_letto', seg=16))
    # colonna con il collare e la flangia imbullonata
    p.append(C.cil('colonna', 0.032, HS - 0.06, (0, 0, (HS - 0.06) / 2 + 0.005), 'blu_letto', seg=14))
    p.append(C.cil('collare', 0.045, 0.04, (0, 0, HS - 0.075), 'blu_letto', smussa=0.01, seg=14))
    p.append(C.cil('flangia', 0.12, 0.014, (0, 0, 0.007), 'blu_letto', smussa=0.004, seg=16))
    p.append(C.cil('raccordo', 0.05, 0.03, (0, 0, 0.025), 'blu_letto', smussa=0.012, seg=14, r2=0.034))
    _bulloni('bullone', 0, 0, 0.085, 0.014, p)
    return C.unisci('B3_Sgabello', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('B3 Tavolo e sgabelli della cella')
    tavolo = _tavolo()
    sgabello = _sgabello()

    cont = []
    if contorno:
        cont += C.plastico(-1.0, -1.1, 1.0, P / 2, muri=('N', 'W'), alto=2.4)
        C.collezione('Anteprima (non si esporta)')
        # il secondo sgabello
        s2 = _sgabello()
        s2.name = 'sgabello_2'
        s2.location = (0.375, -0.57, 0)
        cont.append(s2)
        # la finestra sopra il tavolo: davanzale, telaio, vetro e inferriata (in rilievo sul muro)
        yw = P / 2
        cont.append(C.box_da('davanzale', (-0.56, yw - 0.06, 1.18), (0.56, yw, 1.22), 'cemento', smussa=0.01))
        cont.append(C.box_da('vetro', (-0.5, yw - 0.01, 1.22), (0.5, yw, 2.1), 'vetro', smussa=0))
        for x0, x1, z0, z1 in ((-0.53, -0.47, 1.22, 2.13), (0.47, 0.53, 1.22, 2.13), (-0.53, 0.53, 2.07, 2.13), (-0.03, 0.03, 1.22, 2.1)):
            cont.append(C.box_da(f'telaio{x0}{z0}', (x0, yw - 0.03, z0), (x1, yw, z1), 'bianco_smalto', smussa=0.006))
        for k in range(5):
            x = -0.4 + 0.2 * k
            cont.append(C.cil(f'sbarra{k}', 0.014, 0.9, (x, yw - 0.05, 1.67), 'ferro_scuro', seg=10))
        for z in (1.4, 1.95):
            cont.append(C.box_da(f'piatto{z}', (-0.5, yw - 0.065, z - 0.02), (0.5, yw - 0.035, z + 0.02), 'ferro_scuro', smussa=0.006))

    def posa():
        sgabello.location = (-0.325, -0.57, 0)

    return {
        'nome': NOME, 'radici': [tavolo, sgabello], 'contorno': cont,
        'viste': [dict(nome='', azimut=32, quota=20, lente=50, posa=posa, inquadra=[tavolo, sgabello] + cont, margine=0.94, lato=(1200, 1100))],
    }
