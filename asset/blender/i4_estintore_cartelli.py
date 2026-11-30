# I4 · Elementi ricorrenti di corridoi e stanze: estintore, tre cartelli generici (estintore, vietato fumare, uscita
# di emergenza), bacheca degli avvisi e cestino. Cartelli e scritte sono generici, senza marchi né stemmi.
#
# Oggetti per il gioco (sei radici, ognuna esportata nell'origine; nessuna parte mobile):
#   I4_Estintore           estintore a polvere da 6 kg (un po' più grosso del vero): origine a terra al centro del
#                          fondo, si può raccogliere; la manichetta guarda -Y
#   I4_CartelloEstintore   cartello rosso quadrato con l'estintore bianco: origine sul muro (y = 0) al centro; sporge verso -Y
#   I4_CartelloDivietoFumo cartello bianco con il cerchio barrato e la scritta: come sopra
#   I4_CartelloUscita      cartello verde con l'omino che corre verso la porta e la freccia: come sopra
#   I4_Bacheca             bacheca di sughero 0,90 × 0,60 m con fogli e puntine: origine sul muro al centro
#   I4_Cestino             cestino a terra con il sacco nero risvoltato: origine a terra al centro
import math
import bpy
import comune as C

NOME = 'I4-estintore-cartelli'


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


def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.001):
    """Come C.testo, ma con le curve delle lettere più grossolane: scritte piccole, meno triangoli."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = 3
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


def _estintore():
    p = []
    R, H = 0.085, 0.50
    p.append(C.tornio('bombola', [(R - 0.01, 0.0), (R, 0.015), (R, H - 0.06), (R - 0.012, H - 0.025), (0.05, H - 0.004), (0.03, H)], (0, 0, 0), 'rosso_sicurezza', seg=24))
    p.append(C.cil('piede', R + 0.004, 0.03, (0, 0, 0.015), 'plastica_nera', smussa=0.01, seg=24))
    # etichetta bianca con le righe
    p.append(C.cil('etichetta', R + 0.002, 0.16, (0, 0, 0.26), 'targhetta', seg=24))
    for k, z in enumerate((0.3, 0.27, 0.24)):
        p.append(C.box(f'riga{k}', (0.06 - 0.012 * k, 0.004, 0.009), (0, -R - 0.003, z), 'inchiostro', smussa=0))
    p.append(C.box('pittogramma', (0.03, 0.004, 0.03), (0, -R - 0.003, 0.2), 'rosso_etichetta', smussa=0))
    # valvola, leve e spina di sicurezza
    zv = H
    p.append(C.cil('collo', 0.026, 0.04, (0, 0, zv + 0.02), 'ottone', smussa=0.005, seg=14))
    p.append(C.box('valvola', (0.07, 0.05, 0.05), (0, 0, zv + 0.06), 'ferro_medio', smussa=0.012, seg=1))
    p.append(C.box('leva_bassa', (0.03, 0.15, 0.016), (0, 0.06, zv + 0.075), 'ferro_scuro', smussa=0.006, seg=1, rot=(math.radians(-6), 0, 0)))
    p.append(C.box('leva_alta', (0.03, 0.14, 0.016), (0, 0.055, zv + 0.115), 'ferro_scuro', smussa=0.006, seg=1, rot=(math.radians(10), 0, 0)))
    p.append(C.cil('perno_leve', 0.01, 0.05, (0, -0.012, zv + 0.095), 'ferro_medio', asse='X', seg=8))
    p.append(C.cil('spina', 0.004, 0.09, (0, 0.0, zv + 0.09), 'acciaio_anello', asse='X', seg=6))
    p.append(C._oggetto('anello_spina', C._toro(0.014, 0.004, 14, 5), 'giallo_sicurezza', (0.055, 0.0, zv + 0.09), (0, math.radians(90), 0), 0, 1))
    # manometro con il settore verde e la lancetta
    p.append(C.cil('manometro', 0.022, 0.018, (0, -0.032, zv + 0.065), 'ferro_medio', asse='Y', smussa=0.004, seg=16))
    p.append(C.cil('quadrante', 0.017, 0.004, (0, -0.042, zv + 0.065), 'bianco_smalto', asse='Y', seg=16))
    p.append(C.box('settore', (0.012, 0.003, 0.006), (0.004, -0.045, zv + 0.074), 'plastica_verde', smussa=0, rot=(0, math.radians(-30), 0)))
    p.append(C.box('lancetta', (0.002, 0.003, 0.014), (0.002, -0.046, zv + 0.068), 'inchiostro', smussa=0, rot=(0, math.radians(-35), 0)))
    # manichetta che scende lungo la bombola fino all'erogatore agganciato
    p.append(_tubo('manichetta', [(0, 0.02, zv + 0.045), (0.02, 0.07, zv + 0.02), (0.06, R + 0.02, zv - 0.08), (0.075, R + 0.01, 0.2)], 0.012, 'gomma_nera'))
    p.append(C.cil('erogatore', 0.017, 0.07, (0.075, R + 0.01, 0.15), 'plastica_nera', seg=10, r2=0.012))
    p.append(C.box('gancio', (0.03, 0.02, 0.025), (0.06, R - 0.002, 0.2), 'plastica_nera', smussa=0.006, seg=1))
    return C.unisci('I4_Estintore', p, (0, 0, 0))


def _piastra(nome, w, h, mat, p):
    p.append(C.box_da(nome, (-w / 2, -0.008, -h / 2), (w / 2, 0, h / 2), mat, smussa=0.006, seg=2))
    return -0.008


def _cartello_estintore():
    p = []
    y = _piastra('piastra', 0.25, 0.25, 'rosso_sicurezza', p) - 0.003
    # sagoma bianca dell'estintore: bombola, testa con la leva, manichetta ed erogatore
    b = 'bianco_smalto'
    p.append(C.box('corpo', (0.07, 0.004, 0.13), (-0.02, y, -0.025), b, smussa=0.02))
    p.append(C.box('testa', (0.03, 0.004, 0.03), (-0.02, y, 0.055), b, smussa=0.005))
    p.append(C.box('leva', (0.06, 0.004, 0.012), (-0.01, y, 0.076), b, smussa=0.003, rot=(0, math.radians(-12), 0)))
    p.append(_tubo('manichetta', [(-0.005, y, 0.06), (0.045, y, 0.05), (0.06, y, 0.0), (0.055, y, -0.06)], 0.006, b, passi=2))
    p.append(C.box('erogatore', (0.016, 0.004, 0.035), (0.055, y, -0.075), b, smussa=0.004))
    return C.unisci('I4_CartelloEstintore', p, (0, 0, 0))


def _cartello_fumo():
    p = []
    y = _piastra('piastra', 0.25, 0.33, 'bianco_smalto', p) - 0.003
    zc = 0.035
    # sigaretta con la brace e il fumo
    p.append(C.box('sigaretta', (0.1, 0.004, 0.018), (-0.005, y + 0.001, zc), 'inchiostro', smussa=0.004))
    p.append(C.box('brace', (0.014, 0.004, 0.018), (0.052, y + 0.001, zc), 'arancio', smussa=0.004))
    p.append(_tubo('fumo', [(0.055, y + 0.001, zc + 0.015), (0.045, y + 0.001, zc + 0.035), (0.06, y + 0.001, zc + 0.055)], 0.0035, 'inchiostro', passi=2))
    # cerchio rosso barrato
    p.append(C._oggetto('cerchio', C._toro(0.078, 0.01, 32, 6, 0.4), 'rosso_sicurezza', (0, y - 0.001, zc), (math.radians(90), 0, 0), 0, 1))
    p.append(C.box('barra', (0.16, 0.005, 0.018), (0, y - 0.002, zc), 'rosso_sicurezza', smussa=0.002, rot=(0, math.radians(45), 0)))
    p.append(_testo('scritta1', 'VIETATO', 0.042, 0.004, (0, y, -0.088), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0012))
    p.append(_testo('scritta2', 'FUMARE', 0.042, 0.004, (0, y, -0.137), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0012))
    return C.unisci('I4_CartelloDivietoFumo', p, (0, 0, 0))


def _cartello_uscita():
    p = []
    y = _piastra('piastra', 0.40, 0.20, 'plastica_verde', p) - 0.003
    b = 'bianco_smalto'
    # porta: riquadro bianco con dentro il vano verde
    p.append(C.box_da('porta', (0.07, y - 0.002, -0.075), (0.16, y, 0.075), b, smussa=0.003))
    p.append(C.box_da('vano', (0.085, y - 0.004, -0.06), (0.145, y - 0.002, 0.075), 'plastica_verde', smussa=0))
    # omino che corre verso la porta
    xo, zo = 0.0, 0.0
    p.append(C.sfera('testa', 0.016, (xo + 0.02, y - 0.004, zo + 0.06), b, seg=10, scala=(1, 0.3, 1)))
    p.append(_tubo('busto', [(xo + 0.012, y - 0.004, zo + 0.038), (xo - 0.004, y - 0.004, zo - 0.004)], 0.011, b, passi=2))
    p.append(_tubo('braccio_avanti', [(xo + 0.01, y - 0.004, zo + 0.03), (xo + 0.035, y - 0.004, zo + 0.02), (xo + 0.05, y - 0.004, zo + 0.035)], 0.0065, b, passi=2))
    p.append(_tubo('braccio_dietro', [(xo + 0.008, y - 0.004, zo + 0.03), (xo - 0.02, y - 0.004, zo + 0.02), (xo - 0.03, y - 0.004, zo + 0.0)], 0.0065, b, passi=2))
    p.append(_tubo('gamba_avanti', [(xo - 0.004, y - 0.004, zo - 0.004), (xo + 0.025, y - 0.004, zo - 0.02), (xo + 0.025, y - 0.004, zo - 0.06)], 0.008, b, passi=2))
    p.append(_tubo('gamba_dietro', [(xo - 0.004, y - 0.004, zo - 0.004), (xo - 0.02, y - 0.004, zo - 0.035), (xo - 0.045, y - 0.004, zo - 0.045)], 0.008, b, passi=2))
    # freccia a sinistra dell'omino, verso la porta
    p.append(C.box_da('freccia', (-0.16, y - 0.004, -0.009), (-0.08, y, 0.009), b, smussa=0.002))
    p.append(C.cil('punta', 0.03, 0.004, (-0.075, y - 0.002, 0.0), b, asse='Y', seg=3))
    return C.unisci('I4_CartelloUscita', p, (0, 0, 0))


def _bacheca():
    p = []
    W, H = 0.90, 0.60
    p.append(C.box_da('sughero', (-W / 2, -0.015, -H / 2), (W / 2, 0, H / 2), 'cartone', smussa=0.004))
    for n, a, b in (('sx', (-W / 2 - 0.02, -H / 2 - 0.02), (-W / 2 + 0.01, H / 2 + 0.02)), ('dx', (W / 2 - 0.01, -H / 2 - 0.02), (W / 2 + 0.02, H / 2 + 0.02)),
                    ('su', (-W / 2 + 0.01, H / 2 - 0.01), (W / 2 - 0.01, H / 2 + 0.02)), ('giu', (-W / 2 + 0.01, -H / 2 - 0.02), (W / 2 - 0.01, -H / 2 + 0.01))):
        p.append(C.box_da('cornice_' + n, (a[0], -0.03, a[1]), (b[0], 0, b[1]), 'alluminio', smussa=0.008))
    # testata con la scritta
    p.append(C.box_da('testata', (-0.14, -0.022, H / 2 - 0.085), (0.14, -0.015, H / 2 - 0.03), 'blu_agenti', smussa=0.004))
    p.append(_testo('scritta', 'AVVISI', 0.035, 0.004, (0, -0.024, H / 2 - 0.0575), (math.pi / 2, 0, 0), 'bianco_smalto', grassetto=0.0012))
    # fogli appesi con le puntine, qualcuno con le righe stampate
    fogli = [((-0.3, 0.05), (0.16, 0.22), 4, 'carta', 'plastica_rossa'), ((-0.08, 0.02), (0.16, 0.22), -3, 'carta', 'plastica_blu'),
             ((0.16, 0.06), (0.15, 0.2), 6, 'cartella_gialla', 'plastica_verde'), ((0.33, -0.05), (0.12, 0.16), -5, 'cartella_azzurra', 'plastica_rossa'),
             ((-0.22, -0.18), (0.2, 0.12), -2, 'carta', 'plastica_gialla'), ((0.1, -0.18), (0.16, 0.11), 3, 'carta', 'plastica_blu')]
    for i, ((x, z), (w, h), r, mat, pin) in enumerate(fogli):
        rot = (0, math.radians(r), 0)
        p.append(C.box(f'foglio{i}', (w, 0.003, h), (x, -0.017 - 0.001 * (i % 2), z), mat, smussa=0, rot=rot))
        a = math.radians(r)
        def su_foglio(u, v):          # punto del foglio (u lungo la larghezza, v lungo l'altezza) girato come il foglio
            return (x + u * math.cos(a) + v * math.sin(a), z - u * math.sin(a) + v * math.cos(a))
        if mat == 'carta':
            for k in range(3):
                lx = w * (0.7 if k < 2 else 0.45)
                rx, rz = su_foglio(-(w - lx) / 2 + 0.01, h / 2 - 0.05 - k * 0.03)
                p.append(C.box(f'riga{i}{k}', (lx - 0.02, 0.002, 0.008), (rx, -0.0195 - 0.001 * (i % 2), rz), 'inchiostro', smussa=0, rot=rot))
        px, pz = su_foglio(0, h / 2 - 0.015)
        p.append(C.sfera(f'puntina{i}', 0.009, (px, -0.024, pz), pin, seg=8))
    return C.unisci('I4_Bacheca', p, (0, 0, 0))


def _cestino():
    p = []
    p.append(C.tornio('secchio', [(0.135, 0.0), (0.142, 0.01), (0.165, 0.43), (0.168, 0.44), (0.155, 0.44), (0.152, 0.43), (0.128, 0.03), (0.0, 0.03)], (0, 0, 0), 'plastica_grigia', seg=24))
    # sacco nero risvoltato sull'orlo
    p.append(C.cil('sacco_risvolto', 0.172, 0.06, (0, 0, 0.415), 'plastica_nera', smussa=0.012, seg=24, r2=0.174))
    p.append(C._oggetto('sacco_orlo', C._toro(0.165, 0.012, 24, 6), 'plastica_nera', (0, 0, 0.445), (0, 0, 0), 0, 1))
    p.append(C.cil('sacco_dentro', 0.153, 0.15, (0, 0, 0.36), 'plastica_nera', seg=24))
    # carta appallottolata
    for i, (x, y, z, r) in enumerate(((0.04, 0.03, 0.445, 0.05), (-0.06, -0.02, 0.43, 0.045), (0.0, -0.07, 0.42, 0.04))):
        p.append(C.sfera(f'pallottola{i}', r, (x, y, z), 'carta', seg=7, scala=(1, 0.9, 0.8)))
    return C.unisci('I4_Cestino', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('I4 Estintore, cartelli, bacheca, cestino')
    estintore = _estintore()
    c_est = _cartello_estintore()
    c_fumo = _cartello_fumo()
    c_usc = _cartello_uscita()
    bacheca = _bacheca()
    cestino = _cestino()
    radici = [estintore, c_est, c_fumo, c_usc, bacheca, cestino]

    cont = []
    if contorno:
        cont += C.parete(-2.3, 2.3, 0, 2.4)

    def posa():
        fila = [estintore, c_fumo, bacheca, c_usc, cestino]
        quote = {c_fumo: 1.55, bacheca: 1.4, c_usc: 1.95}
        for o in fila:
            o.location.z = quote.get(o, 0)
        C.in_fila(fila, spazio=0.32)
        for o in (estintore, cestino):
            o.location.y = -0.2
        c_est.location = (estintore.location.x, 0, 1.0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=20, quota=10, lente=55, posa=posa, inquadra=radici, margine=0.86, lato=(1300, 900))],
    }
