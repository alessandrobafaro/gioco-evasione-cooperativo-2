# B7 · Box agenti dell'Ala A (testata est, accanto al cancello): il bancone sotto il vetro che guarda il nodo, la sedia
# girevole, la pulsantiera che comanda i due cancelli della sala comune e il quadro con le chiavi delle 16 celle del
# piano. In pianta il box è 2,40 m di larghezza; il piano di lavoro qui è 1,40 × 0,65 m.
#
# Oggetti per il gioco:
#   B7_Bancone        origine a terra al centro; l'agente siede dal lato -Y, il retro (+Y) va contro il vetro; piano a 0,76 m
#   B7_Sedia          base a cinque razze con le ruote: origine a terra al centro della colonna
#   B7_Seduta         figlia della sedia, perno sull'asse della colonna: gira su Z (libera, 360°); da ferma guarda -Y
#   B7_Pulsantiera    leggio da appoggiare sul bancone: origine al centro della base (va a z = 0,76); i pulsanti guardano -Y
#   B7_Pulsante_OvestApri, _OvestChiudi, _EstApri, _EstChiudi, _Allarme
#                     figli della pulsantiera, origine alla base del pulsante sul pannello inclinato; l'asse Z locale è
#                     la normale del pannello: premuto scende di 8 mm lungo -Z locale. Verdi = apri, rossi = chiudi,
#                     il fungo rosso con il collare giallo è l'allarme. Le spie sopra (led_verde, led_rosso) sono nella
#                     pulsantiera e si possono accendere e spegnere nel gioco.
#   B7_QuadroChiavi   quadro a muro con 16 chiavi in due file (cartellini rossi celle 1–8, gialli celle 9–16):
#                     origine sul muro (y = 0) al centro del quadro; sporge verso -Y. Va a circa 1,50 m da terra.
import math
import bmesh
import bpy
import comune as C

NOME = 'B7-box-agenti'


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
HB = 0.76                       # piano del bancone
# pulsantiera: base x ±0.31, y da -0.17 (davanti, basso) a +0.17 (dietro, alto)
PX, PY0, PY1, PH0, PH1 = 0.31, -0.17, 0.17, 0.06, 0.20
INCL = math.atan2(PH1 - PH0, PY1 - PY0)


def _cuneo(nome, x0, x1, y0, y1, h0, h1, mat, smussa=0.01, z0=0.0):
    """Prisma a sezione trapezia: davanti (y0) alto h0, dietro (y1) alto h1, esteso da x0 a x1."""
    bm = bmesh.new()
    sez = [(y0, z0), (y1, z0), (y1, z0 + h1), (y0, z0 + h0)]
    a = [bm.verts.new((x0, y, z)) for y, z in sez]
    b = [bm.verts.new((x1, y, z)) for y, z in sez]
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, 2)


def _sul_pannello(u, v, alto=0.0):
    """Punto sul pannello inclinato della pulsantiera: u lungo X, v lungo la pendenza dal bordo basso; alto sulla normale."""
    y = PY0 + v * math.cos(INCL) - alto * math.sin(INCL)
    z = PH0 + v * math.sin(INCL) + alto * math.cos(INCL)
    return (u, y, z)


def _bancone():
    p = []
    W, P = 1.40, 0.65
    p.append(C.box_da('piano', (-W / 2, -P / 2, HB - 0.035), (W / 2, P / 2, HB), 'grigio_armadio', smussa=0.012, seg=3))
    p.append(C.box_da('bordo', (-W / 2 - 0.005, -P / 2 - 0.005, HB - 0.03), (W / 2 + 0.005, P / 2 + 0.005, HB - 0.012), 'plastica_nera', smussa=0.006))
    # cassettiera a sinistra, fianco a destra, pannello di fondo
    xc0, xc1 = -W / 2 + 0.02, -W / 2 + 0.46
    p.append(C.box_da('cassettiera', (xc0, -P / 2 + 0.02, 0.0), (xc1, P / 2 - 0.02, HB - 0.035), 'blu_agenti', smussa=0.012))
    for k, (z0, z1) in enumerate(((0.05, 0.3), (0.32, 0.5), (0.52, 0.7))):
        p.append(C.box_da(f'cassetto{k}', (xc0 + 0.02, -P / 2 + 0.005, z0), (xc1 - 0.02, -P / 2 + 0.03, z1), 'grigio_armadio', smussa=0.008))
        p.append(C.box_da(f'maniglia{k}', ((xc0 + xc1) / 2 - 0.07, -P / 2 - 0.012, z1 - 0.05), ((xc0 + xc1) / 2 + 0.07, -P / 2 + 0.006, z1 - 0.03), 'ferro_scuro', smussa=0.006, seg=1))
    p.append(C.box_da('serratura_cass', ((xc0 + xc1) / 2 - 0.012, -P / 2 - 0.004, 0.66), ((xc0 + xc1) / 2 + 0.012, -P / 2 + 0.006, 0.69), 'ottone', smussa=0.004))
    p.append(C.box_da('fianco', (W / 2 - 0.04, -P / 2 + 0.02, 0), (W / 2 - 0.01, P / 2 - 0.02, HB - 0.035), 'blu_agenti', smussa=0.01))
    p.append(C.box_da('fondo', (xc1, P / 2 - 0.05, 0.18), (W / 2 - 0.04, P / 2 - 0.03, HB - 0.035), 'blu_agenti', smussa=0.008))
    # alzatina dietro, con il passacavi
    p.append(C.box_da('alzatina', (-W / 2, P / 2 - 0.05, HB), (W / 2, P / 2, HB + 0.09), 'grigio_armadio', smussa=0.012, seg=2))
    p.append(C.cil('passacavi', 0.03, 0.012, (0.42, P / 2 - 0.08, HB + 0.002), 'plastica_nera', smussa=0.004, seg=14))
    return C.unisci('B7_Bancone', p, (0, 0, 0))


def _sedia():
    p = []
    for k in range(5):
        a = math.radians(90 + 72 * k)
        c, s = math.cos(a), math.sin(a)
        p.append(C.box(f'razza{k}', (0.30, 0.05, 0.04), (0.15 * c, 0.15 * s, 0.085), 'plastica_nera', smussa=0.016, seg=3, rot=(0, 0, a)))
        p.append(C.box(f'forcella{k}', (0.04, 0.035, 0.05), (0.29 * c, 0.29 * s, 0.065), 'plastica_nera', smussa=0.01, seg=1, rot=(0, 0, a)))
        p.append(C.cil(f'ruota{k}', 0.03, 0.035, (0.29 * c, 0.29 * s, 0.03), 'gomma_nera', asse='X', seg=12))
    p.append(C.cil('mozzo', 0.05, 0.07, (0, 0, 0.09), 'plastica_nera', smussa=0.015, seg=14))
    p.append(C.cil('colonna', 0.024, 0.26, (0, 0, 0.24), 'acciaio_anello', seg=12))
    p.append(C.cil('soffietto', 0.032, 0.1, (0, 0, 0.17), 'plastica_nera', seg=12))
    sedia = C.unisci('B7_Sedia', p, (0, 0, 0))

    q = []
    zs = 0.47
    q.append(C.box('meccanismo', (0.2, 0.2, 0.05), (0, 0, zs - 0.08), 'plastica_nera', smussa=0.015, seg=1))
    q.append(C.box('cuscino', (0.48, 0.46, 0.08), (0, 0, zs - 0.02), 'stoffa_blu', smussa=0.035, seg=4))
    # schienale su un'asta che viene da sotto la seduta
    q.append(_tubo('asta', [(0, 0.1, zs - 0.08), (0, 0.24, zs - 0.06), (0, 0.27, zs + 0.06), (0, 0.27, zs + 0.18)], 0.022, 'plastica_nera'))
    q.append(C.box('schienale', (0.44, 0.08, 0.46), (0, 0.27, zs + 0.37), 'stoffa_blu', smussa=0.035, seg=4, rot=(math.radians(-8), 0, 0)))
    q.append(C.box('guscio', (0.42, 0.04, 0.42), (0, 0.31, zs + 0.37), 'plastica_nera', smussa=0.018, seg=3, rot=(math.radians(-8), 0, 0)))
    # braccioli
    for s in (-1, 1):
        q.append(_tubo(f'bracciolo{s}', [(s * 0.2, 0.06, zs - 0.06), (s * 0.27, 0.06, zs + 0.05), (s * 0.27, 0.05, zs + 0.18)], 0.016, 'plastica_nera'))
        q.append(C.box(f'appoggio{s}', (0.06, 0.24, 0.03), (s * 0.27, 0.03, zs + 0.195), 'plastica_nera', smussa=0.012, seg=3))
    seduta = C.unisci('B7_Seduta', q, (0, 0, 0))
    C.figlio(seduta, sedia)
    return sedia, seduta


def _pulsante(nome, colore, fungo=False):
    """Pulsante costruito dritto sull'origine; poi si gira sul pannello."""
    p = []
    if fungo:
        p.append(C.cil(nome + '_collare', 0.052, 0.02, (0, 0, 0.01), 'giallo_sicurezza', smussa=0.007, seg=16))
        p.append(C.cil(nome + '_gambo', 0.02, 0.035, (0, 0, 0.035), 'ferro_scuro', seg=10))
        p.append(C.sfera(nome + '_testa', 0.05, (0, 0, 0.052), colore, seg=16, scala=(1, 1, 0.55)))
    else:
        p.append(C.cil(nome + '_ghiera', 0.04, 0.014, (0, 0, 0.007), 'acciaio_anello', seg=16))
        p.append(C.cil(nome + '_tasto', 0.032, 0.026, (0, 0, 0.021), colore, smussa=0.01, seg=16))
    return C.unisci(nome, p, (0, 0, 0))


def _pulsantiera():
    p = []
    p.append(_cuneo('corpo', -PX, PX, PY0, PY1, PH0, PH1, 'blu_agenti', smussa=0.014))
    # pannello chiaro sul piano inclinato
    lp = math.hypot(PY1 - PY0, PH1 - PH0)
    cy, cz = _sul_pannello(0, lp / 2, 0.004)[1:]
    p.append(C.box('pannello', (2 * PX - 0.05, lp - 0.05, 0.008), (0, cy, cz), 'grigio_armadio', smussa=0.004, rot=(INCL, 0, 0)))
    # scritte e spie dei due cancelli
    for u, nome in ((-0.17, 'OVEST'), (0.03, 'EST')):
        loc = _sul_pannello(u + 0.0, lp - 0.065, 0.009)
        p.append(C.testo('scritta_' + nome, nome, 0.036, 0.004, loc, (INCL, 0, 0), 'inchiostro', grassetto=0.001))
        for du, led in ((-0.045, 'led_verde'), (0.045, 'led_rosso')):
            p.append(C.sfera(f'spia_{nome}{du}', 0.014, _sul_pannello(u + du, lp - 0.125, 0.008), led, seg=10, scala=(1, 1, 0.7)))
    # selettore a chiave per l'allarme
    loc = _sul_pannello(0.21, lp - 0.07, 0.008)
    p.append(C.cil('selettore', 0.026, 0.012, loc, 'ferro_medio', smussa=0.004, seg=14))
    p[-1].rotation_euler = (INCL, 0, 0)
    pulsantiera = C.unisci('B7_Pulsantiera', p, (0, 0, 0))

    tasti = []
    for u, gate in ((-0.17, 'Ovest'), (0.03, 'Est')):
        for du, azione, col in ((-0.045, 'Apri', 'plastica_verde'), (0.045, 'Chiudi', 'plastica_rossa')):
            t = _pulsante(f'B7_Pulsante_{gate}{azione}', col)
            t.location = _sul_pannello(u + du, 0.09, 0.008)
            t.rotation_euler = (INCL, 0, 0)
            tasti.append(t)
    t = _pulsante('B7_Pulsante_Allarme', 'rosso_sicurezza', fungo=True)
    t.location = _sul_pannello(0.21, 0.1, 0.008)
    t.rotation_euler = (INCL, 0, 0)
    tasti.append(t)
    for t in tasti:
        C.figlio(t, pulsantiera)
    return pulsantiera, tasti


def _anello(nome, R, r, loc, mat, rot):
    return C._oggetto(nome, C._toro(R, r, 10, 5), mat, loc, rot, 0, 1)


def _quadro_chiavi():
    p = []
    W, H, D = 0.70, 0.50, 0.06
    p.append(C.box_da('fondo', (-W / 2, -0.015, -H / 2), (W / 2, 0, H / 2), 'legno_chiaro', smussa=0.006))
    for n, a, b in (('sx', (-W / 2, -H / 2), (-W / 2 + 0.03, H / 2)), ('dx', (W / 2 - 0.03, -H / 2), (W / 2, H / 2)),
                    ('su', (-W / 2 + 0.03, H / 2 - 0.03), (W / 2 - 0.03, H / 2)), ('giu', (-W / 2 + 0.03, -H / 2), (W / 2 - 0.03, -H / 2 + 0.03))):
        p.append(C.box_da('cornice_' + n, (a[0], -D, a[1]), (b[0], 0, b[1]), 'legno_scuro', smussa=0.01, seg=1))
    # testata con la scritta
    p.append(C.box_da('testata', (-0.16, -0.02, H / 2 - 0.1), (0.16, -0.012, H / 2 - 0.045), 'targhetta', smussa=0.004, seg=1))
    p.append(C.testo('scritta', 'CELLE', 0.04, 0.004, (0, -0.022, H / 2 - 0.0725), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0012))
    # 16 ganci con le chiavi
    for fila, (zg, tag) in enumerate(((0.07, 'rosso_etichetta'), (-0.12, 'giallo_sicurezza'))):
        for k in range(8):
            x = -W / 2 + 0.07 + k * (W - 0.14) / 7
            p.append(C.cil(f'gancio{fila}{k}', 0.005, 0.045, (x, -0.037, zg), 'ferro_medio', asse='Y', seg=8))
            p.append(C.cil(f'testa{fila}{k}', 0.016, 0.006, (x, -0.05, zg - 0.012), 'ottone', asse='Y', seg=8))
            p.append(C.box(f'canna{fila}{k}', (0.009, 0.005, 0.05), (x, -0.05, zg - 0.05), 'ottone', smussa=0))
            p.append(C.box(f'mappa{fila}{k}', (0.014, 0.005, 0.016), (x + 0.009, -0.05, zg - 0.066), 'ottone', smussa=0))
            p.append(C.box(f'cartellino{fila}{k}', (0.032, 0.004, 0.045), (x - 0.022, -0.045, zg - 0.04), tag, smussa=0, rot=(0, math.radians(-14), 0)))
    return C.unisci('B7_QuadroChiavi', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('B7 Box agenti')
    bancone = _bancone()
    sedia, seduta = _sedia()
    pulsantiera, tasti = _pulsantiera()
    quadro = _quadro_chiavi()

    cont = []
    if contorno:
        cont += C.plastico(-1.2, -1.5, 1.2, 0.325, muri=('N', 'W'), alto=2.4)
        C.collezione('Anteprima (non si esporta)')
        # il vetro blindato sopra il bancone, verso il nodo
        yw = 0.325
        cont.append(C.box_da('vetro', (-0.75, yw - 0.008, 1.0), (0.85, yw, 2.0), 'vetro_blindato', smussa=0))
        for x0, x1, z0, z1 in ((-0.8, -0.74, 0.95, 2.05), (0.84, 0.9, 0.95, 2.05), (-0.8, 0.9, 0.95, 1.0), (-0.8, 0.9, 2.0, 2.05)):
            cont.append(C.box_da(f'telaio{x0}{z0}', (x0, yw - 0.04, z0), (x1, yw, z1), 'ferro_scuro', smussa=0.008))
        # sul bancone: registro aperto e telefono
        cont.append(C.box('registro', (0.32, 0.22, 0.02), (0.38, -0.12, HB + 0.01), 'carta', smussa=0.004, rot=(0, 0, math.radians(-6))))
        cont.append(C.box('copertina', (0.33, 0.23, 0.008), (0.38, -0.12, HB + 0.003), 'cartella_rossa', smussa=0.002, rot=(0, 0, math.radians(-6))))
        cont.append(C.box('telefono', (0.16, 0.2, 0.06), (0.58, 0.12, HB + 0.03), 'plastica_nera', smussa=0.02, seg=3))
        cont.append(C.box('cornetta', (0.2, 0.05, 0.04), (0.58, 0.12, HB + 0.075), 'plastica_nera', smussa=0.018, seg=3))

    def posa():
        pulsantiera.location = (-0.1, 0.0, HB)
        sedia.location = (-0.05, -0.62, 0)
        seduta.rotation_euler.z = math.radians(160)
        quadro.location = (-1.2, -0.75, 1.5)
        quadro.rotation_euler.z = math.radians(90)

    radici = [bancone, sedia, pulsantiera, quadro]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'seduta': seduta, **{t.name: t for t in tasti}},
        'viste': [dict(nome='', azimut=28, quota=24, lente=50, posa=posa, inquadra=radici + [seduta] + cont, margine=0.95, lato=(1200, 1100))],
    }
