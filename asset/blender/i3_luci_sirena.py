# I3 · Luci e allarme: plafoniera al neon con la gabbia antivandalo, lampada d'emergenza a muro, sirena con
# lampeggiante. Le parti che fanno luce hanno i materiali luminosi della palette (luce_neon, luce_gialla, led_verde,
# led_rosso): nel gioco si accendono e si spengono cambiando o spegnendo quei materiali.
#
# Oggetti per il gioco (tre radici, ognuna esportata nell'origine; nessuna parte mobile):
#   I3_Neon               plafoniera a due tubi lunga 1,30 m: origine al soffitto (piano z = 0) al centro; pende
#                         verso -Z, lunghezza su X
#   I3_LampadaEmergenza   origine sul muro (y = 0) al centro; sporge verso -Y. Va sopra le porte, a circa 2,30 m.
#                         Il diffusore è luce_gialla (accesa quando manca la corrente), la spia di carica led_verde
#   I3_Sirena             sirena tonda con il lampeggiante in cima (led_rosso): origine sul muro al centro del corpo;
#                         sporge verso -Y
import math
import bpy
import comune as C

NOME = 'I3-luci-sirena'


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


def _neon():
    p = []
    L, Wd, H = 1.30, 0.20, 0.06
    p.append(C.box_da('cassa', (-L / 2, -Wd / 2, -H), (L / 2, Wd / 2, 0), 'bianco_smalto', smussa=0.014, seg=3))
    p.append(C.box_da('fondo_riflettore', (-L / 2 + 0.06, -Wd / 2 + 0.02, -H - 0.006), (L / 2 - 0.06, Wd / 2 - 0.02, -H + 0.004), 'plastica_bianca', smussa=0.004))
    # portalampade e due tubi accesi
    zt = -H - 0.03
    for s in (-1, 1):
        p.append(C.box_da(f'portalampade{s}', (s * (L / 2 - 0.06), -Wd / 2 + 0.02, zt - 0.025), (s * (L / 2 - 0.01), Wd / 2 - 0.02, -H), 'plastica_grigia', smussa=0.01))
    for y in (-0.045, 0.045):
        p.append(C.cil(f'tubo{y}', 0.017, L - 0.12, (0, y, zt), 'luce_neon', asse='X', seg=12))
    # gabbia antivandalo: archetti e due correnti
    for k in range(6):
        x = -L / 2 + 0.12 + k * (L - 0.24) / 5
        p.append(_tubo(f'archetto{k}', [(x, -Wd / 2 + 0.006, -H + 0.005), (x, -Wd / 2 + 0.01, zt - 0.03), (x, 0, zt - 0.05), (x, Wd / 2 - 0.01, zt - 0.03), (x, Wd / 2 - 0.006, -H + 0.005)], 0.0045, 'ferro_medio', passi=2))
    for y in (-0.055, 0.055):
        p.append(C.cil(f'corrente{y}', 0.0045, L - 0.24, (0, y, zt - 0.043), 'ferro_medio', asse='X', seg=8))
    # due tasselli a soffitto
    for x in (-0.4, 0.4):
        p.append(C.cil(f'tassello{x}', 0.012, 0.006, (x, 0, -H - 0.0), 'ferro_scuro', seg=8))
    return C.unisci('I3_Neon', p, (0, 0, 0))


def _emergenza():
    p = []
    W, H, D = 0.34, 0.13, 0.06
    p.append(C.box_da('base', (-W / 2, -0.03, -H / 2), (W / 2, 0, H / 2), 'plastica_bianca', smussa=0.016, seg=3))
    # diffusore bombato davanti
    d = C.box_da('diffusore', (-W / 2 + 0.015, -D, -H / 2 + 0.012), (W / 2 - 0.015, -0.026, H / 2 - 0.012), 'luce_gialla', smussa=0.018, seg=3)
    p.append(d)
    # targhetta verde con l'uomo che corre, in basso a destra, spia e pulsante di prova
    p.append(C.box_da('fascia', (W / 2 - 0.105, -D - 0.004, -H / 2 + 0.018), (W / 2 - 0.02, -D + 0.004, -H / 2 + 0.058), 'plastica_verde', smussa=0.004))
    xo, zo, yo = W / 2 - 0.08, -H / 2 + 0.038, -D - 0.006
    p.append(C.sfera('omino_testa', 0.004, (xo + 0.004, yo, zo + 0.012), 'bianco_smalto', seg=8))
    p.append(_tubo('omino_corpo', [(xo + 0.002, yo, zo + 0.006), (xo - 0.002, yo, zo - 0.004)], 0.0025, 'bianco_smalto', passi=2))
    p.append(_tubo('omino_gambe', [(xo - 0.009, yo, zo - 0.014), (xo - 0.002, yo, zo - 0.004), (xo + 0.006, yo, zo - 0.012), (xo + 0.004, yo, zo - 0.016)], 0.002, 'bianco_smalto', passi=2))
    p.append(_tubo('omino_braccia', [(xo - 0.008, yo, zo + 0.0), (xo + 0.001, yo, zo + 0.005), (xo + 0.01, yo, zo + 0.002)], 0.002, 'bianco_smalto', passi=2))
    p.append(C.box('freccia', (0.024, 0.004, 0.005), (xo + 0.03, yo, zo), 'bianco_smalto', smussa=0))
    p.append(C.cil('punta', 0.008, 0.004, (xo + 0.044, yo, zo), 'bianco_smalto', asse='Y', seg=3))
    p.append(C.sfera('spia', 0.006, (-W / 2 + 0.03, -0.031, -H / 2 + 0.006), 'led_verde', seg=8))
    p.append(C.cil('prova', 0.006, 0.006, (-W / 2 + 0.05, -0.031, -H / 2 + 0.006), 'plastica_rossa', asse='Z', seg=8))
    return C.unisci('I3_LampadaEmergenza', p, (0, 0, 0))


def _sirena():
    p = []
    R = 0.11
    p.append(C.box_da('piastra', (-0.13, -0.02, -0.13), (0.13, 0, 0.12), 'plastica_grigia', smussa=0.02, seg=3))
    # corpo tondo rosso con la tromba a cerchi concentrici
    p.append(C.cil('corpo', R, 0.07, (0, -0.055, 0), 'rosso_sicurezza', asse='Y', smussa=0.02, seg=24))
    p.append(C.cil('tromba', R * 0.78, 0.02, (0, -0.095, 0), 'ferro_scuro', asse='Y', seg=24))
    for k, r in enumerate((0.068, 0.044, 0.02)):
        p.append(C._oggetto(f'cerchio{k}', C._toro(r, 0.006, 16, 5), 'rosso_sicurezza', (0, -0.104, 0), (math.radians(90), 0, 0), 0, 1))
    p.append(C.cil('centro', 0.012, 0.02, (0, -0.105, 0), 'rosso_sicurezza', asse='Y', smussa=0.004, seg=12))
    # lampeggiante in cima
    zl = R + 0.01
    p.append(C.cil('base_lamp', 0.045, 0.03, (0, -0.055, zl), 'plastica_grigia', seg=16))
    p.append(C.tornio('cupola', [(0.04, 0.0), (0.04, 0.03), (0.032, 0.06), (0.018, 0.075), (0.0, 0.08)], (0, -0.055, zl + 0.015), 'led_rosso', seg=16))
    p.append(_tubo('cavo', [(0, -0.01, -0.13), (0, -0.03, -0.16), (0, -0.01, -0.21), (0, 0.0, -0.23)], 0.008, 'gomma_nera'))
    return C.unisci('I3_Sirena', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('I3 Luci e sirena')
    neon = _neon()
    emerg = _emergenza()
    sirena = _sirena()
    radici = [neon, emerg, sirena]
    ZC = 2.6                      # soffitto dell'anteprima

    cont = []
    if contorno:
        cont += C.parete(-1.6, 1.6, 1.4, ZC + 0.12)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('soffitto', (-1.6, -0.75, ZC), (1.6, 0.0, ZC + 0.12), 'intonaco', smussa=0.01))

    def posa():
        neon.location = (0, -0.4, ZC)
        emerg.location.z = ZC - 0.3
        sirena.location.z = ZC - 0.42
        C.in_fila(radici, spazio=0.3)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=24, quota=-16, lente=55, posa=posa, inquadra=radici, margine=0.93, lato=(1200, 800))],
    }
