# C5 · Cella frigorifera della dispensa: box di pannelli isolati 1,60 × 2,10 m, alto 2,30 m (dalla pianta), con il
# gruppo frigorifero sul tetto. Porta isolata da 0,80 × 1,90 m (vano) con la grande maniglia a leva; dentro, scaffali
# su tre lati con casse, cartoni e forme di formaggio. Si chiude da fuori: dentro non c'è la maniglia.
#
# Oggetti per il gioco:
#   C5_Cella   origine a terra al centro dell'ingombro; porta sul lato -Y. Pareti, pavimento e tetto sono cavi:
#              dentro si cammina (pavimento interno a 0,10 m, soffitto interno a 2,22 m)
#     C5_Porta perno sull'asse delle cerniere (a sinistra): si apre ruotando su Z da 0 a -110°
#       C5_Leva perno sul fulcro della maniglia: si sblocca ruotando su Y da 0 a +55° (la leva si alza)
import math
import comune as C

NOME = 'C5-cella-frigorifera'
LX, LY, HZ = 1.60, 2.10, 2.30       # ingombro esterno (senza il gruppo sul tetto)
T = 0.08                            # spessore dei pannelli
ZF = 0.10                           # pavimento interno
VANO = (-0.40, 0.40, ZF, ZF + 1.90)  # x0, x1, z0, z1
YF = -LY / 2                        # faccia davanti

C.colori({
    'c5_pannello':  ('#EEF1F0', 0.55, 0),
    'c5_profilo':   ('#AEB8BE', 0.40, 0),
    'c5_formaggio': ('#F0C850', 0.70, 0),
    'c5_crosta':    ('#C98E3C', 0.70, 0),
    'c5_insalata':  ('#7DBA55', 0.80, 0),
    'c5_carote':    ('#EE8A3C', 0.80, 0),
})


def _cassa(nome, x, y, z, w, d, h, mat, contenuto, p):
    """Cassa di plastica con le maniglie a foro e il contenuto colorato in cima."""
    c = C.box_da(nome, (x - w / 2, y - d / 2, z), (x + w / 2, y + d / 2, z + h), mat, smussa=0.012, seg=1)
    lungo = 0 if w > d else 1           # le prese stanno sui lati corti
    for s in (-1, 1):
        if lungo == 0:
            C.buca(c, f'{nome}_presa{s}', (0.1, 0.09, 0.03), (x + s * w / 2, y, z + h - 0.045))
        else:
            C.buca(c, f'{nome}_presa{s}', (0.09, 0.1, 0.03), (x, y + s * d / 2, z + h - 0.045))
    p.append(c)
    if contenuto:
        p.append(C.box_da(nome + '_dentro', (x - w / 2 + 0.02, y - d / 2 + 0.02, z + h - 0.01), (x + w / 2 - 0.02, y + d / 2 - 0.02, z + h + 0.035), contenuto, smussa=0.018, seg=1))


def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0, risoluzione=2):
    """Come C.testo, ma con le curve delle lettere più rade: le scritte lunghe pesano meno."""
    import bpy
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = risoluzione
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
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def _scaffale(nome, x0, x1, y0, y1, p):
    """Scaffale d'alluminio a quattro ripiani fra (x0, y0) e (x1, y1)."""
    for x in (x0 + 0.02, x1 - 0.02):
        for y in (y0 + 0.02, y1 - 0.02):
            p.append(C.box_da(f'{nome}_ritto{x:.2f}{y:.2f}', (x - 0.018, y - 0.018, ZF), (x + 0.018, y + 0.018, ZF + 1.85), 'alluminio', smussa=0.005, seg=1))
    for k in range(4):
        z = ZF + 0.3 + k * 0.48
        p.append(C.box_da(f'{nome}_ripiano{k}', (x0, y0, z - 0.03), (x1, y1, z), 'alluminio', smussa=0.006, seg=1))


def costruisci(contorno=True):
    C.collezione('C5 Cella frigorifera')
    p = []
    a, b = LX / 2, LY / 2
    # pannelli: pavimento, tetto, tre pareti e la parete con il vano della porta
    p.append(C.box_da('pavimento', (-a, -b, 0), (a, b, ZF), 'c5_profilo', smussa=0.01, seg=1))
    p.append(C.box_da('tetto', (-a, -b, HZ - T), (a, b, HZ), 'c5_pannello', smussa=0.015))
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * a - (T if s > 0 else 0), -b, ZF), (s * a + (T if s < 0 else 0), b, HZ - T), 'c5_pannello', smussa=0.012))
    p.append(C.box_da('fondo', (-a + T, b - T, ZF), (a - T, b, HZ - T), 'c5_pannello', smussa=0.012))
    davanti = C.box_da('davanti', (-a + T, -b, ZF), (a - T, -b + T, HZ - T), 'c5_pannello', smussa=0.012)
    # il foro nel pannello è 5 mm più largo e più alto del vano: i fianchi e la testa finiscono dentro stipiti e
    # architrave (a filo, le facce del foro e quelle del telaio si contenderebbero i pixel)
    C.buca(davanti, 'vano', (VANO[1] - VANO[0] + 0.01, 0.3, VANO[3] - VANO[2] + 0.105), ((VANO[0] + VANO[1]) / 2, -b + T / 2, (VANO[2] + VANO[3] - 0.095) / 2))
    p.append(davanti)
    # profili d'angolo e giunti fra i pannelli, che fanno capire che è un box prefabbricato
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box_da(f'angolare{sx}{sy}', (sx * a - 0.035, sy * b - 0.035, 0), (sx * a + 0.035, sy * b + 0.035, HZ), 'c5_profilo', smussa=0.01, seg=1))
    for s in (-1, 1):
        for y in (-0.35, 0.35):
            p.append(C.box_da(f'giunto{s}{y}', (s * a - 0.006, y - 0.012, ZF), (s * a + 0.006, y + 0.012, HZ - T), 'c5_profilo', smussa=0.003, seg=1))
    p.append(C.box_da('zoccolo', (-a - 0.01, -b - 0.01, 0), (a + 0.01, b + 0.01, 0.12), 'c5_profilo', smussa=0.01, seg=1))
    # telaio del vano, soglia, riscontro della leva e cerniere fisse. Il telaio finisce 2 mm prima della faccia di dentro
    # del pannello: a filo, dentro la cella le due facce si contenderebbero i pixel
    x0, x1, z0, z1 = VANO
    for nome, q0, q1 in (('stipite_s', (x0 - 0.06, z0), (x0, z1 + 0.06)), ('stipite_d', (x1, z0), (x1 + 0.06, z1 + 0.06)), ('architrave', (x0, z1), (x1, z1 + 0.06))):
        p.append(C.box_da(nome, (q0[0], -b - 0.015, q0[1]), (q1[0], -b + T - 0.002, q1[1]), 'c5_profilo', smussa=0.006, seg=1))
    p.append(C.box_da('soglia', (x0, -b - 0.06, 0.0), (x1, -b + T, ZF + 0.012), 'alluminio', smussa=0.006, seg=1))
    p.append(C.box_da('riscontro', (x1 + 0.06, -b - 0.06, 1.02), (x1 + 0.14, -b, 1.14), 'ferro_medio', smussa=0.008, seg=2))
    for z in (0.35, 1.75):
        p.append(C.cil(f'cerniera{z}', 0.03, 0.1, (x0 - 0.1, -b - 0.075, z), 'acciaio_anello', seg=10))
        p.append(C.box_da(f'cerniera_piastra{z}', (x0 - 0.13, -b - 0.06, z - 0.05), (x0 - 0.07, -b, z + 0.05), 'acciaio_anello', smussa=0.005, seg=1))
    # termometro a display accanto alla porta e il cartello sopra
    p.append(C.box_da('termometro', (x1 + 0.15, -b - 0.035, 1.5), (x1 + 0.35, -b, 1.64), 'plastica_bianca', smussa=0.01, seg=2))
    p.append(C.box_da('display', (x1 + 0.17, -b - 0.039, 1.54), (x1 + 0.33, -b - 0.03, 1.62), 'schermo', smussa=0.003, seg=1))
    p.append(_testo('gradi', '+2', 0.06, 0.003, (x1 + 0.25, -b - 0.041, 1.58), (math.pi / 2, 0, 0), 'led_rosso', grassetto=0.001))
    p.append(C.box_da('cartello', (-0.42, -b - 0.012, z1 + 0.085), (0.42, -b, z1 + 0.245), 'azzurro', smussa=0.008, seg=1))
    p.append(_testo('scritta', 'CELLA FRIGO', 0.1, 0.004, (0, -b - 0.014, z1 + 0.165), (math.pi / 2, 0, 0), 'plastica_bianca', grassetto=0.002))
    # gruppo frigorifero sul tetto, con la ventola grande e il tubo che entra nel tetto
    gx, gy = 0.1, 0.35
    p.append(C.box_da('gruppo', (gx - 0.45, gy - 0.3, HZ), (gx + 0.45, gy + 0.3, HZ + 0.42), 'grigio_armadio', smussa=0.02))
    p.append(C.cil('ventola_bocca', 0.16, 0.02, (gx - 0.15, gy - 0.3 - 0.005, HZ + 0.21), 'ferro_scuro', asse='Y', seg=20))
    for k in range(4):
        p.append(C.box(f'ventola_razza{k}', (0.3, 0.012, 0.022), (gx - 0.15, gy - 0.3 - 0.018, HZ + 0.21), 'ferro_medio', smussa=0, rot=(0, math.radians(45 * k), 0)))
    p.append(C.toro('ventola_griglia', 0.1, 0.006, (gx - 0.15, gy - 0.3 - 0.018, HZ + 0.21), 'ferro_medio', rot=(math.pi / 2, 0, 0), seg=14))
    for k in range(5):
        p.append(C.box_da(f'feritoia{k}', (gx + 0.06, gy - 0.31, HZ + 0.1 + k * 0.05), (gx + 0.36, gy - 0.295, HZ + 0.12 + k * 0.05), 'ferro_scuro', smussa=0, seg=1))
    p.append(C.tubo('tubo_gas', [(gx + 0.45, gy, HZ + 0.15), (gx + 0.56, gy, HZ + 0.12), (gx + 0.56, gy, HZ)], 0.018, 'rame', seg=6))
    # dentro: plafoniera e scaffali su tre lati, con casse, cartoni e formaggi
    p.append(C.box_da('plafoniera', (-0.25, -0.1, HZ - T - 0.05), (0.25, 0.1, HZ - T), 'luce_neon', smussa=0.012, seg=1))
    ai, bi = a - T, b - T
    _scaffale('sc_fondo', -ai + 0.02, ai - 0.02, bi - 0.42, bi - 0.01, p)
    _scaffale('sc_sx', -ai + 0.01, -ai + 0.42, -bi + 0.25, bi - 0.46, p)
    _scaffale('sc_dx', ai - 0.42, ai - 0.01, -bi + 0.25, bi - 0.46, p)
    ripiani = [ZF + 0.3 + k * 0.48 for k in range(4)]
    roba = [
        # (scaffale, ripiano, posizione, tipo, colore)
        ('fondo', 0, -0.35, 'cassa', 'plastica_verde', 'c5_insalata'), ('fondo', 0, 0.2, 'cassa', 'plastica_blu', 'c5_carote'),
        ('fondo', 1, -0.3, 'formaggio', None, None), ('fondo', 1, 0.05, 'formaggio', None, None), ('fondo', 1, 0.38, 'cartone', 'cartone', None),
        ('fondo', 2, -0.3, 'cassa', 'plastica_rossa', 'c5_insalata'), ('fondo', 2, 0.25, 'cartone', 'cartone', None),
        ('fondo', 3, 0.0, 'cartone', 'cartone', None),
        ('sx', 0, -0.4, 'cassa', 'plastica_blu', 'c5_carote'), ('sx', 0, 0.2, 'cassa', 'plastica_verde', 'sugo'),
        ('sx', 1, -0.3, 'cartone', 'cartone', None), ('sx', 1, 0.25, 'formaggio', None, None),
        ('sx', 2, 0.0, 'cassa', 'plastica_gialla', 'c5_insalata'),
        ('dx', 0, -0.35, 'cartone', 'cartone', None), ('dx', 0, 0.25, 'cassa', 'plastica_verde', 'c5_carote'),
        ('dx', 1, 0.0, 'cassa', 'plastica_rossa', 'sugo'), ('dx', 2, -0.3, 'formaggio', None, None), ('dx', 2, 0.25, 'cartone', 'cartone', None),
    ]
    for i, (sc, r, pos, tipo, col, cont) in enumerate(roba):
        z = ripiani[r]
        if sc == 'fondo':
            x, y, ruota = pos, bi - 0.215, False
        else:
            x, y, ruota = (-ai + 0.215) * (1 if sc == 'sx' else -1), pos, True
        if tipo == 'cassa':
            w, d = (0.4, 0.3) if not ruota else (0.3, 0.4)
            _cassa(f'cassa{i}', x, y, z, w, d, 0.22, col, cont, p)
        elif tipo == 'cartone':
            w, d = (0.32, 0.3) if not ruota else (0.3, 0.32)
            p.append(C.box_da(f'cartone{i}', (x - w / 2, y - d / 2, z), (x + w / 2, y + d / 2, z + 0.24), 'cartone', smussa=0.012, seg=1))
            p.append(C.box_da(f'nastro{i}', (x - w / 2 - 0.002, y - 0.03, z + 0.2), (x + w / 2 + 0.002, y + 0.03, z + 0.242), 'giallo_sicurezza', smussa=0.003, seg=1))
        else:
            p.append(C.cil(f'formaggio{i}', 0.14, 0.11, (x, y, z + 0.055), 'c5_crosta', smussa=0.02, seg=12))
            # la pasta comincia 3 mm sopra il fondo della crosta, dentro: con i due fondi sullo stesso piano, posati sul
            # ripiano, i due gialli si contendevano i pixel
            p.append(C.cil(f'formaggio_faccia{i}', 0.12, 0.109, (x, y, z + 0.0575), 'c5_formaggio', seg=12))
    cella = C.unisci('C5_Cella', p, (0, 0, 0))

    # porta isolata: battente spesso con la guarnizione e le cerniere; sul davanti la sede della leva
    q = []
    yp0, yp1 = -b - 0.12, -b - 0.02
    px0, px1, pz0, pz1 = x0 - 0.06, x1 + 0.05, ZF + 0.005, z1 + 0.05
    q.append(C.box_da('battente', (px0, yp0, pz0), (px1, yp1, pz1), 'c5_pannello', smussa=0.02, seg=3))
    q.append(C.box_da('guarnizione', (px0 + 0.02, yp1 - 0.002, pz0 + 0.02), (px1 - 0.02, yp1 + 0.015, pz1 - 0.02), 'gomma_nera', smussa=0.008, seg=1))
    q.append(C.box_da('controporta', (x0 + 0.03, yp1, z0 + 0.03), (x1 - 0.03, yp1 + 0.06, z1 - 0.03), 'c5_pannello', smussa=0.015, seg=1))
    q.append(C.box_da('paracolpi', (px0 + 0.04, yp0 - 0.012, pz0 + 0.04), (px1 - 0.04, yp0, pz0 + 0.3), 'inox', smussa=0.006, seg=1))
    for z in (0.35, 1.75):
        q.append(C.cil(f'cerniera_m{z}', 0.03, 0.1, (x0 - 0.1, -b - 0.075, z + 0.1), 'acciaio_anello', seg=10))
        q.append(C.box_da(f'bandella{z}', (x0 - 0.1, yp0 - 0.012, z + 0.06), (x0 + 0.12, yp0, z + 0.14), 'acciaio_anello', smussa=0.005, seg=1))
    xf, zf = x1 - 0.03, 1.08                       # fulcro della leva
    q.append(C.box_da('sede_leva', (xf - 0.07, yp0 - 0.05, zf - 0.08), (xf + 0.07, yp0, zf + 0.08), 'ferro_medio', smussa=0.015, seg=2))
    q.append(C.cil('toppa', 0.014, 0.012, (xf, yp0 - 0.055, zf - 0.045), 'inchiostro', asse='Y', seg=8))
    porta = C.unisci('C5_Porta', q, (x0 - 0.1, -b - 0.075, 0))

    # leva: perno tondo, braccio lungo verso il centro della porta e impugnatura rossa
    r = []
    yl = yp0 - 0.07
    r.append(C.cil('mozzo', 0.04, 0.05, (xf, yp0 - 0.065, zf), 'ferro_medio', asse='Y', smussa=0.008, seg=14))
    r.append(C.box_da('braccio', (xf - 0.36, yl - 0.022, zf - 0.025), (xf, yl + 0.022, zf + 0.025), 'ferro_medio', smussa=0.012, seg=2))
    r.append(C.cil('impugnatura', 0.03, 0.2, (xf - 0.3, yl - 0.01, zf), 'rosso_sicurezza', asse='X', smussa=0.012, seg=12))
    leva = C.unisci('C5_Leva', r, (xf, yp0 - 0.065, zf))
    C.figlio(leva, porta)
    C.figlio(porta, cella)

    cont = []
    if contorno:
        cont = C.plastico(-1.5, -2.2, 1.4, 1.35, muri=('N', 'W'), alto=3.2, zoccolo=1.2)

    def posa(aperta):
        def f():
            porta.rotation_euler.z = math.radians(-105 if aperta else 0)
            leva.rotation_euler.y = math.radians(55 if aperta else 0)
        return f

    tutti = [cella, porta, leva] + cont
    return {
        'nome': NOME, 'radici': [cella], 'contorno': cont, 'pezzi': {'porta': porta, 'leva': leva},
        'viste': [
            dict(nome='chiusa', azimut=32, quota=20, lente=45, posa=posa(False), inquadra=tutti, margine=0.95, lato=(1100, 1100)),
            dict(nome='aperta', azimut=14, quota=12, lente=40, posa=posa(True), inquadra=tutti, margine=0.95, lato=(1100, 1100)),
        ],
    }
