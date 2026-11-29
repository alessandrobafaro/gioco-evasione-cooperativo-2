# C7 · Furgone per le consegne (generico, nessun marchio): furgone lamierato bianco 5,20 × 2,00 m, alto 2,45 m.
# Entra in retromarcia nella baia di carico; il vano merci è cavo (pianale a 0,78 m, 3,3 m di lunghezza utile):
# ci si può nascondere dentro, ed è per questo che lo ispezionano sopra e sotto prima che riparta.
# Davanti verso -Y, porte posteriori verso +Y. Il lato sinistro del furgone (quello del guidatore) è +X.
#
# Oggetti per il gioco:
#   C7_Furgone            origine a terra al centro dell'ingombro
#     C7_AntaPostSinistra anta posteriore sul lato +X, perno sull'asse delle sue cerniere:
#                         si apre ruotando su Z da 0 a -180°
#     C7_AntaPostDestra   anta posteriore sul lato -X (quella con la maniglia), perno sulle sue cerniere:
#                         si apre ruotando su Z da 0 a +180°
#     C7_PortieraSinistra portiera della cabina sul lato +X (il guidatore), con il finestrino: perno sull'asse delle
#                         cerniere, verticale sullo spigolo davanti (x = +1,004, y = -1,947): si apre ruotando su Z
#                         da 0 a -80°
#     C7_PortieraDestra   portiera della cabina sul lato -X (il passeggero): perno in (x = -1,004, y = -1,947),
#                         si apre ruotando su Z da 0 a +80°. Dentro la cabina: sedile del guidatore, panca a due
#                         posti, cruscotto e volante.
#     C7_PortaLaterale    porta scorrevole del vano merci sul lato -X (vano 1,20 × 1,42 m, dal pianale). Origine sulla
#                         faccia di fuori, al centro del bordo basso (x = -1,004, y = -0,24, z = 0,45). Si apre in due
#                         tempi: si scosta lungo X da 0 a -0,07 m, poi scorre all'indietro lungo Y da 0 a +1,25 m
#                         (sul binario, fuori dalla fiancata).
# _scocca() costruisce il furgone con le tre portiere della cabina e del vano chiuse, figlie (C10 la usa per la sua
# anteprima); le ante posteriori le aggiunge costruisci().
import math
import bmesh
import bpy
import comune as C

NOME = 'C7-furgone'
L, W, H = 5.20, 2.00, 2.45
ZB = 0.38                      # fondo della scocca
ZP = 0.78                      # pianale del vano merci
ASSI = (-1.72, 1.35)           # assi delle ruote (y)
RR = 0.34                      # raggio delle ruote
Y_RETRO = L / 2
PROFILO = [(Y_RETRO, ZB), (Y_RETRO, H), (-1.2, H), (-1.95, 1.3), (-2.5, 1.05), (-L / 2, 0.85), (-L / 2, ZB)]
XV = 0.82                      # mezza luce del vano posteriore
YC = -1.947                    # asse delle cerniere delle portiere della cabina (y)
XA = 0.88                      # asse delle cerniere posteriori (|x|)
YA = Y_RETRO + 0.035

C.colori({
    'c7_carrozzeria': ('#F4F4F0', 0.40, 0),
    'c7_vetro':       ('#34475A', 0.10, 0),
    'c7_riflesso':    ('#8FB3CC', 0.10, 0),
    'c7_plastica':    ('#4A4E55', 0.60, 0),
    'c7_faro':        ('#F2F6FA', 0.15, 0.6),
    'c7_freccia':     ('#F29A2E', 0.30, 0.4),
    'c7_stop':        ('#D8392E', 0.30, 0.4),
    'c7_targa_blu':   ('#2F55A4', 0.50, 0),
})


def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0, risoluzione=2):
    """Come C.testo, ma con le curve delle lettere più rade: la targa pesa un terzo."""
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


def _estruso(nome, punti_yz, x0, x1, mat, smussa=0.0, seg=1):
    """Poligono nel piano YZ estruso lungo X da x0 a x1."""
    bm = bmesh.new()
    vs = [bm.verts.new((x0, y, z)) for y, z in punti_yz]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for e in r['geom']:
        if isinstance(e, bmesh.types.BMVert):
            e.co.x = x1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def _fora_cilindro(ob, nome, r, h, loc, asse='X'):
    """Come C.buca, ma il foro è un cilindro (i passaruota)."""
    t = C.cil(nome, r, h, loc, 'ferro_scuro', asse=asse, seg=24)
    t.hide_render = True
    t.display_type = 'WIRE'
    m = ob.modifiers.new('Foro', 'BOOLEAN')
    m.operation = 'DIFFERENCE'
    m.object = t
    ob.modifiers.move(len(ob.modifiers) - 1, 0)


def _ruota(nome, x, y, p):
    s = 1 if x > 0 else -1
    p.append(C.cil(nome + '_gomma', RR, 0.22, (x, y, RR), 'gomma_nera', asse='X', smussa=0.06, seg=20))
    p.append(C.cil(nome + '_cerchio', 0.2, 0.226, (x, y, RR), 'acciaio_anello', asse='X', smussa=0.015, seg=16))
    p.append(C.cil(nome + '_mozzo', 0.075, 0.24, (x, y, RR), 'ferro_scuro', asse='X', seg=10))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p.append(C.cil(f'{nome}_foro{k}', 0.028, 0.23, (x, y + 0.13 * math.cos(a), RR + 0.13 * math.sin(a)), 'ferro_scuro', asse='X', seg=8))


def _profilo_portiera():
    """Sagoma della portiera della cabina nel piano YZ: dietro dritta, davanti segue il montante del parabrezza
    (3 cm più indietro), sotto gira sopra il passaruota davanti."""
    p1, p2 = (-1.95, 1.3), (-1.2, H)
    lg = math.hypot(p2[0] - p1[0], p2[1] - p1[1])
    d = ((p2[0] - p1[0]) / lg, (p2[1] - p1[1]) / lg)
    n = (d[1], -d[0])                              # verso l'interno della cabina
    o = (p1[0] + 0.03 * n[0], p1[1] + 0.03 * n[1])

    def sul_montante(z):
        return (o[0] + d[0] * (z - o[1]) / d[1], z)
    pts = [(-0.95, 0.45), (-0.95, 2.28), sul_montante(2.28), sul_montante(1.25), (YC, 1.25)]
    # arco sopra il passaruota (centro sull'asse davanti, raggio 0,42)
    ra = 0.42
    f0 = math.acos((YC - ASSI[0]) / ra)
    f1 = math.asin((0.45 - RR) / ra)
    for k in range(9):
        f = f0 + (f1 - f0) * k / 8
        pts.append((ASSI[0] + ra * math.cos(f), RR + ra * math.sin(f)))
    return pts


def _corpo():
    p = []
    a = W / 2
    scocca = _estruso('scocca', PROFILO, -a, a, 'c7_carrozzeria', smussa=0.09, seg=3)
    # vano merci cavo, aperto dietro
    C.buca(scocca, 'vano', (2 * XV + 0.06 * 2, Y_RETRO + 0.75 + 0.2, H - 0.1 - ZP), (0, (Y_RETRO - 0.75 + 0.2) / 2, ZP + (H - 0.1 - ZP) / 2))
    for i, y in enumerate(ASSI):
        for s in (-1, 1):
            _fora_cilindro(scocca, f'passaruota{i}{s}', 0.40, 0.44, (s * a, y, RR))
    # cabina cava: si toglie da parte a parte la sagoma delle portiere; vano della porta scorrevole sul lato -X.
    # Tutti e due dopo lo smusso (gli spigoli dei vani restano vivi, le portiere ci si chiudono contro).
    t = _estruso('vano_cabina', _profilo_portiera(), -a - 0.1, a + 0.1, 'ferro_scuro')
    t2 = C.box_da('vano_laterale', (-a - 0.1, -0.8, ZP), (-XV - 0.03, 0.4, 2.2), 'ferro_scuro', smussa=0)
    for k, tt in enumerate((t, t2)):
        tt.hide_render = True
        tt.display_type = 'WIRE'
        m = scocca.modifiers.new(f'Vano{k}', 'BOOLEAN')
        m.operation = 'DIFFERENCE'
        m.object = tt
    p.append(scocca)
    # dentro la cabina: pavimento di gomma, cruscotto con il volante, sedile del guidatore (+X) e panca a due posti
    p.append(C.box_da('cabina_tappeto', (-a + 0.05, YC, 0.45), (a - 0.05, -0.95, 0.47), 'gomma_nera', smussa=0))
    p.append(C.box_da('cruscotto', (-a + 0.03, YC - 0.003, 0.95), (a - 0.03, -1.62, 1.28), 'c7_plastica', smussa=0.04, seg=1))
    p.append(C.box_da('cruscotto_strumenti', (0.32, -1.63, 1.12), (0.68, -1.6, 1.24), 'plastica_nera', smussa=0.015, seg=1))
    p.append(C.box_da('vano_piedi', (-a + 0.03, YC - 0.003, 0.47), (a - 0.03, -1.82, 0.95), 'c7_plastica', smussa=0))
    p.append(C.cil('piantone', 0.03, 0.34, (0.5, -1.5, 1.2), 'plastica_nera', seg=8))
    p[-1].rotation_euler.x = math.radians(-55)
    p.append(C.toro('volante', 0.18, 0.018, (0.5, -1.38, 1.3), 'plastica_nera', rot=(math.radians(-35), 0, 0), seg=12))
    p.append(C.box('volante_razze', (0.34, 0.03, 0.03), (0.5, -1.38, 1.3), 'plastica_nera', smussa=0.008, seg=1, rot=(math.radians(-35), 0, 0)))
    for nome, x0, x1 in (('sedile', 0.25, 0.8), ('panca', -0.85, -0.08)):
        p.append(C.box_da(f'{nome}_base', (x0 + 0.05, -1.4, 0.47), (x1 - 0.05, -1.02, 0.72), 'c7_plastica', smussa=0))
        p.append(C.box_da(f'{nome}_cuscino', (x0, -1.5, 0.72), (x1, -1.0, 0.86), 'stoffa_grigia', smussa=0.04, seg=1))
        p.append(C.box(f'{nome}_schienale', (x1 - x0, 0.12, 0.66), ((x0 + x1) / 2, -1.02, 1.2), 'stoffa_grigia', smussa=0.04, seg=1, rot=(math.radians(-12), 0, 0)))
        p.append(C.box(f'{nome}_poggiatesta', (0.26 if nome == 'sedile' else 0.5, 0.09, 0.16), ((x0 + x1) / 2, -0.97, 1.62), 'stoffa_grigia', smussa=0.035, seg=1, rot=(math.radians(-12), 0, 0)))
    p.append(C.cil('leva_cambio', 0.012, 0.25, (0.08, -1.55, 0.85), 'plastica_nera', seg=6))
    p.append(C.sfera('pomello_cambio', 0.03, (0.08, -1.55, 0.98), 'plastica_nera', seg=8))
    # portale posteriore: la luce del vano è più stretta della scocca
    p.append(C.box_da('portale_sx', (XV, Y_RETRO - 0.06, ZP - 0.02), (XV + 0.06, Y_RETRO, H - 0.1), 'c7_carrozzeria', smussa=0.01, seg=1))
    p.append(C.box_da('portale_dx', (-XV - 0.06, Y_RETRO - 0.06, ZP - 0.02), (-XV, Y_RETRO, H - 0.1), 'c7_carrozzeria', smussa=0.01, seg=1))
    p.append(C.box_da('portale_alto', (-XV - 0.06, Y_RETRO - 0.06, H - 0.16), (XV + 0.06, Y_RETRO, H - 0.1), 'c7_carrozzeria', smussa=0.01, seg=1))
    # vano: pianale e fodere di compensato (a destra s'interrompe sul vano della porta scorrevole), paratia della cabina
    p.append(C.box_da('pianale', (-XV - 0.06, -0.8, ZP), (XV + 0.06, Y_RETRO - 0.02, ZP + 0.02), 'compensato', smussa=0.004, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'fodera{s}', (s * (XV + 0.06) - (0.012 if s > 0 else 0), -0.75 if s > 0 else 0.4, ZP + 0.02), (s * (XV + 0.06) + (0.012 if s < 0 else 0), Y_RETRO - 0.07, ZP + 1.2), 'compensato', smussa=0.003, seg=1))
        for k, y in enumerate((-0.1, 0.9, 1.9)):
            p.append(C.box_da(f'anello{s}{k}', (s * (XV + 0.04) - 0.02, y - 0.04, ZP + 0.03), (s * (XV + 0.04) + 0.02, y + 0.04, ZP + 0.06), 'ferro_medio', smussa=0.006, seg=1))
    p.append(C.box_da('paratia', (-XV - 0.06, -0.75, ZP), (XV + 0.06, -0.73, H - 0.1), 'compensato', smussa=0.003, seg=1))
    p.append(C.box_da('plafoniera', (-0.15, 0.6, H - 0.115), (0.15, 0.75, H - 0.1), 'luce_neon', smussa=0.005, seg=1))

    # parabrezza col riflesso e i tergicristalli
    dy, dz = 0.75, 1.15
    lg = math.hypot(dy, dz)
    phi = -math.atan2(dy, dz)
    nrm = (-dz / lg, dy / lg)
    ym, zm = (-1.2 - 1.95) / 2 + nrm[0] * 0.012, (H + 1.3) / 2 + nrm[1] * 0.012
    p.append(C.box('parabrezza', (W - 0.26, 0.02, lg - 0.24), (0, ym, zm), 'c7_vetro', smussa=0.03, seg=2, rot=(phi, 0, 0)))
    p.append(C.box('riflesso', (0.1, 0.02, lg - 0.5), (0.35, ym + nrm[0] * 0.006, zm + nrm[1] * 0.006), 'c7_riflesso', smussa=0.008, seg=1, rot=(phi, 0, math.radians(0))))
    for k, x in enumerate((-0.45, 0.25)):
        p.append(C.box(f'tergi{k}', (0.6, 0.02, 0.02), (x, -1.9 + 0.03, 1.39), 'plastica_nera', smussa=0.004, seg=1, rot=(phi, 0, math.radians(12))))
    # portiere della cabina (a parte, con i finestrini e le maniglie)
    for s in (-1, 1):
        # specchietto, sul montante davanti alla portiera
        p.append(C.box_da(f'braccio_specchio{s}', (s * a, -1.86, 1.48), (s * (a + 0.17), -1.8, 1.53), 'plastica_nera', smussa=0.012, seg=1))
        p.append(C.box_da(f'specchio{s}', (s * (a + 0.14), -1.9, 1.42), (s * (a + 0.22), -1.74, 1.78), 'plastica_nera', smussa=0.025, seg=2))
        p.append(C.box_da(f'specchio_vetro{s}', (s * (a + 0.15), -1.735, 1.45), (s * (a + 0.21), -1.731, 1.75), 'c7_riflesso', smussa=0))
        # paracolpi laterale (i pezzi sulle portiere sono con le portiere), freccia laterale sul parafango
        tratti = (((-0.95, ASSI[1] - 0.46),) if s > 0 else ((-0.95, -0.9), (0.42, ASSI[1] - 0.46))) + ((ASSI[1] + 0.46, Y_RETRO - 0.12),)
        for k, (y0, y1) in enumerate(tratti):
            p.append(C.box_da(f'paracolpi{s}{k}', (min(s * (a - 0.01), s * (a + 0.025)), y0, 0.54), (max(s * (a - 0.01), s * (a + 0.025)), y1, 0.64), 'c7_plastica', smussa=0.015 if y1 - y0 > 0.1 else 0.008, seg=2))
        p.append(C.box_da(f'freccia_lat{s}', (s * (a - 0.005), -2.07, 0.9), (s * (a + 0.014), -1.99, 0.94), 'c7_freccia', smussa=0.006, seg=1))
    # binario della porta scorrevole sul lato destro (-X), che corre all'indietro (la porta è a parte)
    xg = -a - 0.004
    p.append(C.box_da('binario', (xg - 0.02, 0.43, 1.62), (xg + 0.006, Y_RETRO - 0.15, 1.66), 'c7_plastica', smussa=0.006, seg=1))
    p.append(C.cil('tappo_serbatoio', 0.06, 0.02, (a + 0.004, 0.7, 0.92), 'c7_plastica', asse='X', seg=12))

    # frontale: calandra, fari, paraurti, targa
    p.append(C.box_da('calandra', (-0.6, -L / 2 - 0.02, 0.62), (0.6, -L / 2 + 0.05, 0.88), 'plastica_nera', smussa=0.03, seg=2))
    for k, z in enumerate((0.69, 0.75, 0.81)):
        p.append(C.box_da(f'listello{k}', (-0.55, -L / 2 - 0.03, z - 0.01), (0.55, -L / 2 - 0.015, z + 0.01), 'c7_plastica', smussa=0.004, seg=1))
    for s in (-1, 1):
        p.append(C.box(f'faro_cornice{s}', (0.38, 0.07, 0.22), (s * 0.77, -2.535, 0.93), 'plastica_nera', smussa=0.035, seg=2, rot=(math.radians(-25), 0, 0)))
        p.append(C.box(f'faro{s}', (0.3, 0.08, 0.15), (s * 0.75, -2.55, 0.93), 'c7_faro', smussa=0.03, seg=2, rot=(math.radians(-25), 0, 0)))
        p.append(C.box(f'freccia{s}', (0.06, 0.08, 0.14), (s * 0.93, -2.545, 0.94), 'c7_freccia', smussa=0.02, seg=1, rot=(math.radians(-25), 0, 0)))
        p.append(C.cil(f'fendinebbia{s}', 0.045, 0.02, (s * 0.75, -L / 2 - 0.085, 0.42), 'c7_faro', asse='Y', seg=12))
    p.append(C.box_da('paraurti', (-a - 0.02, -L / 2 - 0.08, 0.28), (a + 0.02, -L / 2 + 0.35, 0.6), 'c7_plastica', smussa=0.06, seg=3))
    p.append(C.box_da('targa_ant', (-0.26, -L / 2 - 0.095, 0.44), (0.26, -L / 2 - 0.08, 0.55), 'targhetta', smussa=0.006, seg=1))

    # retro: paraurti con lo scalino, fanali sui montanti, terzo stop, targa
    p.append(C.box_da('paraurti_post', (-a - 0.02, Y_RETRO - 0.35, 0.28), (a + 0.02, Y_RETRO + 0.1, 0.5), 'c7_plastica', smussa=0.05, seg=3))
    p.append(C.box_da('scalino', (-0.45, Y_RETRO + 0.05, 0.36), (0.45, Y_RETRO + 0.22, 0.42), 'ferro_scuro', smussa=0.01, seg=1))
    for s in (-1, 1):
        x = s * (XV + 0.06 + (a - XV - 0.06) / 2)
        p.append(C.box_da(f'fanale{s}', (x - 0.05, Y_RETRO - 0.01, 0.62), (x + 0.05, Y_RETRO + 0.03, 1.25), 'c7_stop', smussa=0.02, seg=2))
        p.append(C.box_da(f'fanale_freccia{s}', (x - 0.045, Y_RETRO + 0.02, 0.9), (x + 0.045, Y_RETRO + 0.035, 1.02), 'c7_freccia', smussa=0.006, seg=1))
        p.append(C.box_da(f'fanale_retro{s}', (x - 0.045, Y_RETRO + 0.02, 0.68), (x + 0.045, Y_RETRO + 0.035, 0.78), 'c7_faro', smussa=0.006, seg=1))
    p.append(C.box_da('terzo_stop', (-0.2, Y_RETRO - 0.01, H - 0.09), (0.2, Y_RETRO + 0.03, H - 0.04), 'c7_stop', smussa=0.012, seg=1))
    p.append(C.box_da('targa_post', (-0.26, Y_RETRO + 0.1, 0.33), (0.26, Y_RETRO + 0.115, 0.44), 'targhetta', smussa=0.006, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'targa_blu{s}', (s * 0.26 - (0.045 if s > 0 else 0), Y_RETRO + 0.114, 0.335), (s * 0.26 + (0.045 if s < 0 else 0), Y_RETRO + 0.12, 0.435), 'c7_targa_blu', smussa=0))
    p.append(_testo('targa_testo', 'AB 123 CD', 0.065, 0.003, (0, Y_RETRO + 0.12, 0.385), (math.pi / 2, 0, math.pi), 'inchiostro', grassetto=0.001))
    # sotto: assali, scarico, serbatoio e il fondo scuro (lo si ispeziona con lo specchio)
    p.append(C.box_da('sottoscocca', (-0.85, -2.2, ZB - 0.04), (0.85, 2.3, ZB + 0.01), 'ferro_scuro', smussa=0.01, seg=1))
    for i, y in enumerate(ASSI):
        p.append(C.cil(f'assale{i}', 0.05, W - 0.4, (0, y, RR), 'ferro_scuro', asse='X', seg=10))
        if i == 1:
            p.append(C.box_da(f'differenziale{i}', (-0.15, y - 0.12, RR - 0.1), (0.15, y + 0.12, RR + 0.08), 'ferro_scuro', smussa=0.03, seg=1))
    p.append(C.box_da('serbatoio', (0.15, -0.2, 0.22), (0.8, 0.6, ZB - 0.03), 'ferro_scuro', smussa=0.03, seg=1))
    p.append(C.cil('scarico', 0.03, 3.0, (-0.5, 1.0, 0.26), 'ferro_medio', asse='Y', seg=8))
    p.append(C.cil('scarico_uscita', 0.035, 0.08, (-0.5, 2.52, 0.26), 'ferro_scuro', asse='Y', seg=8))
    # ruote
    for i, y in enumerate(ASSI):
        for s in (-1, 1):
            _ruota(f'ruota{i}{s}', s * (a - 0.13), y, p)
    return C.unisci('C7_Furgone', p, (0, 0, 0))


def _portiera(nome, s):
    """Portiera della cabina: s = +1 sul lato +X (guidatore), -1 sul lato -X."""
    a = W / 2
    q = []
    xe, xi = s * (a + 0.004), s * (a - 0.042)          # faccia di fuori e di dentro
    q.append(_estruso('lamiera', _profilo_portiera(), min(xe, xi), max(xe, xi), 'c7_carrozzeria', smussa=0.012))
    # finestrino col riflesso fuori, vetro anche dentro
    finestrino = [(-1.75, 1.42), (-1.0, 1.42), (-1.0, 2.22), (-1.23, 2.22)]
    x0, x1 = (a - 0.005, a + 0.012) if s > 0 else (-a + 0.005, -a - 0.012)
    q.append(_estruso('finestrino', finestrino, x0, x1, 'c7_vetro', smussa=0.008))
    q.append(_estruso('riflesso_f', [(-1.62, 1.6), (-1.55, 1.6), (-1.28, 2.05), (-1.35, 2.05)], x1 - s * 0.002, x1 + s * 0.003, 'c7_riflesso'))
    q.append(_estruso('finestrino_dentro', finestrino, xi - s * 0.006, xi + s * 0.002, 'c7_vetro'))
    # maniglia di fuori, pannello di dentro col bracciolo e la maniglia
    q.append(C.box_da('maniglia_portiera', (xe - s * 0.004, -1.12, 1.24), (xe + s * 0.025, -1.0, 1.28), 'c7_plastica', smussa=0.008, seg=1))
    q.append(C.box_da('pannello', (xi - s * 0.012, -1.82, 0.78), (xi + s * 0.002, -1.02, 1.36), 'plastica_grigia', smussa=0.01, seg=1))
    q.append(C.box_da('bracciolo', (xi - s * 0.06, -1.6, 1.08), (xi, -1.15, 1.14), 'c7_plastica', smussa=0.015, seg=1))
    q.append(C.box_da('maniglia_dentro', (xi - s * 0.03, -1.78, 1.2), (xi - s * 0.012, -1.68, 1.24), 'plastica_nera', smussa=0.006, seg=1))
    # il pezzo di paracolpi che sta sulla portiera e le cerniere
    q.append(C.box_da('paracolpi', (min(s * (a - 0.01), s * (a + 0.025)), -1.26, 0.54), (max(s * (a - 0.01), s * (a + 0.025)), -0.95, 0.64), 'c7_plastica', smussa=0.015, seg=2))
    for z in (0.95, 1.12):
        q.append(C.cil(f'cerniera{z}', 0.014, 0.08, (xe, YC, z), 'ferro_scuro', seg=8))
    return C.unisci(nome, q, (xe, YC, 0))


def _porta_laterale():
    """Porta scorrevole del vano merci sul lato -X, senza finestrino."""
    a = W / 2
    q = []
    xe, xi = -a - 0.004, -a + 0.04
    y0, y1, z0, z1 = -0.9, 0.42, 0.45, 2.28
    q.append(C.box_da('lamiera', (xe, y0, z0), (xi, y1, z1), 'c7_carrozzeria', smussa=0.012, seg=2))
    q.append(C.box_da('maniglia_scorrevole', (xe - 0.025, -0.82, 1.22), (xe + 0.004, -0.7, 1.26), 'c7_plastica', smussa=0.008, seg=1))
    q.append(C.box_da('paracolpi', (-a - 0.025, y0, 0.54), (-a + 0.01, y1, 0.64), 'c7_plastica', smussa=0.015, seg=2))
    # dentro: fodera, maniglia, carrelli di scorrimento in alto e in basso
    q.append(C.box_da('fodera', (xi - 0.002, y0 + 0.08, ZP + 0.02), (xi + 0.01, y1 - 0.06, 2.12), 'plastica_grigia', smussa=0.01, seg=1))
    q.append(C.box_da('maniglia_dentro', (xi + 0.01, -0.82, 1.3), (xi + 0.035, -0.78, 1.5), 'plastica_nera', smussa=0.008, seg=1))
    for z in (0.5, 1.64):
        q.append(C.box_da(f'carrello{z}', (xe - 0.03, y1 - 0.12, z - 0.03), (xe, y1 - 0.02, z + 0.03), 'ferro_scuro', smussa=0.006, seg=1))
    return C.unisci('C7_PortaLaterale', q, (xe, (y0 + y1) / 2, z0))


def _scocca():
    """Il furgone chiuso: corpo con le due portiere della cabina e la porta scorrevole, figlie."""
    corpo = _corpo()
    for porta in (_portiera('C7_PortieraSinistra', 1), _portiera('C7_PortieraDestra', -1), _porta_laterale()):
        C.figlio(porta, corpo)
    return corpo


def _anta(nome, s):
    """Anta posteriore: s = +1 sul lato +X, -1 sul lato -X."""
    q = []
    y0, y1 = Y_RETRO + 0.005, Y_RETRO + 0.055
    xa, xb = sorted((s * 0.004, s * (XA - 0.012)))
    za, zb = 0.52, H - 0.1
    q.append(C.box_da(nome, (xa, y0, za), (xb, y1, zb), 'c7_carrozzeria', smussa=0.025, seg=2))
    # pannelli stampati e fodera interna
    for z0, z1 in ((za + 0.12, 1.42), (1.58, zb - 0.12)):
        q.append(C.box_da(f'{nome}_pannello{z0}', (xa + 0.1, y1 - 0.01, z0), (xb - 0.1, y1 + 0.012, z1), 'c7_carrozzeria', smussa=0.02, seg=2))
    q.append(C.box_da(f'{nome}_fodera', (xa + 0.06, y0 - 0.012, za + 0.08), (xb - 0.06, y0 + 0.002, zb - 0.08), 'plastica_grigia', smussa=0.01, seg=1))
    # cerniere
    for z in (0.78, 1.5, 2.12):
        q.append(C.box_da(f'{nome}_bandella{z}', (min(s * (XA - 0.16), s * (XA + 0.01)), y1, z - 0.04), (max(s * (XA - 0.16), s * (XA + 0.01)), y1 + 0.018, z + 0.04), 'ferro_scuro', smussa=0.006, seg=1))
        q.append(C.cil(f'{nome}_perno{z}', 0.018, 0.1, (s * XA, YA + 0.012, z), 'ferro_scuro', seg=8))
    if s < 0:
        # maniglia verticale e serratura sull'anta che si apre per prima
        xm = -0.1
        q.append(C.box_da(f'{nome}_maniglia_base', (xm - 0.03, y1, 1.15), (xm + 0.03, y1 + 0.02, 1.4), 'c7_plastica', smussa=0.008, seg=1))
        q.append(C.box_da(f'{nome}_maniglia', (xm - 0.016, y1 + 0.02, 1.18), (xm + 0.016, y1 + 0.055, 1.37), 'plastica_nera', smussa=0.012, seg=2))
        q.append(C.cil(f'{nome}_serratura', 0.016, 0.015, (xm, y1 + 0.02, 1.48), 'acciaio_anello', asse='Y', seg=10))
    return C.unisci(nome, q, (s * XA, YA, 0))


def costruisci(contorno=True):
    C.collezione('C7 Furgone')
    furgone = _scocca()
    porte = {o.name: o for o in furgone.children}
    ps, pd, pl = porte['C7_PortieraSinistra'], porte['C7_PortieraDestra'], porte['C7_PortaLaterale']
    sx = _anta('C7_AntaPostSinistra', 1)
    dx = _anta('C7_AntaPostDestra', -1)
    C.figlio(sx, furgone)
    C.figlio(dx, furgone)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-2.2, -3.4, -0.08), (2.2, 4.4, 0), 'cemento', smussa=0.02))
        for s in (-1, 1):
            cont.append(C.box_da(f'striscia{s}', (s * 1.6 - 0.06, -3.3, 0), (s * 1.6 + 0.06, 4.3, 0.004), 'giallo_sicurezza', smussa=0))
        # qualche collo nel vano, per vedere che è cavo
        for k, (x, y, w, h) in enumerate(((-0.45, 1.9, 0.5, 0.45), (-0.45, 1.9, 0.45, 0.4), (0.35, 1.5, 0.55, 0.5), (0.4, 0.6, 0.6, 0.6))):
            z = ZP + 0.02 + (0.45 if k == 1 else 0)
            cont.append(C.box_da(f'collo{k}', (x - w / 2, y - w / 2, z), (x + w / 2, y + w / 2, z + h), 'cartone', smussa=0.015, seg=1))

    def posa(aperto):
        def f():
            sx.rotation_euler.z = math.radians(-175 if aperto else 0)
            dx.rotation_euler.z = math.radians(175 if aperto else 0)
            for o in cont[3:]:
                o.hide_render = not aperto
        return f

    xl = pl.location.copy()

    def posa_porte():
        posa(False)()
        for o in cont[3:]:
            o.hide_render = False
        ps.rotation_euler.z = math.radians(-78)
        pd.rotation_euler.z = math.radians(78)
        pl.location = (xl.x - 0.07, xl.y + 1.2, xl.z)

    tutti = [furgone, sx, dx] + cont
    return {
        'nome': NOME, 'radici': [furgone], 'contorno': cont,
        'pezzi': {'anta_sinistra': sx, 'anta_destra': dx, 'portiera_sinistra': ps, 'portiera_destra': pd, 'porta_laterale': pl},
        'viste': [
            dict(nome='chiuso', azimut=35, quota=16, lente=45, posa=posa(False), inquadra=tutti[:3] + cont[:1], margine=0.95, lato=(1300, 1000)),
            dict(nome='aperto', azimut=212, quota=14, lente=45, posa=posa(True), inquadra=tutti[:3] + cont[:1], margine=0.95, lato=(1300, 1000)),
            dict(nome='porte', azimut=-62, quota=20, lente=45, posa=posa_porte, inquadra=[furgone, ps, pd, pl] + cont[:1], margine=0.95, lato=(1300, 1000)),
        ],
    }
