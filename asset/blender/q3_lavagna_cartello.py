# Q3 · Gli oggetti che cambiano con l'ora: la lavagna del menù della mensa e il cartello giallo «pavimento bagnato».
#
# Oggetti per il gioco (radici separate, esportate nell'origine):
#   Q3_LavagnaMenu       lavagna nera a muro 0,70 × 0,90 m con la cornice di legno, la testata «MENÙ» dipinta e la
#                        mensolina dei gessi: origine sul muro (y = 0) al centro della lavagna, sporge verso -Y.
#     Q3_MenuColazione   figlie: le scritte a gesso, una per pasto (quello che c'è sui vassoi del banco: res://dati/
#     Q3_MenuPranzo      oggetti_in_mano.json, «scorte»; i vassoi sono quelli di L24), e «CHIUSO» fuori dai pasti.
#     Q3_MenuCena        Stanno tutte nello stesso posto, 2,6 mm davanti alla lavagna: il gioco ne mostra una sola
#     Q3_MenuChiuso      (src/arredi/tempo.gd).
#   Q3_CartelloBagnato   cavalletto giallo a due pannelli (0,30 × 0,62 m, aperto a 30°) con l'omino che scivola e
#                        «ATTENZIONE PAVIMENTO BAGNATO»: origine a terra al centro, il davanti verso -Y.
import math
import bpy
import comune as C

NOME = 'Q3-lavagna-cartello'

C.colori({
    'q3_lavagna': ('#2E3A35', 0.90, 0),
    'q3_gesso':   ('#ECEBE2', 0.95, 0),
    'q3_gesso_giallo': ('#EBD77A', 0.95, 0),
})

D = 0.0026
W, H = 0.70, 0.90

MENU = {
    'Q3_MenuColazione': ('COLAZIONE', ['CAFFELLATTE', 'PANE E MARMELLATA', 'MELA']),
    'Q3_MenuPranzo': ('PRANZO', ['PASTA AL SUGO', 'CARNE E PISELLI', 'PANE', 'ACQUA']),
    'Q3_MenuCena': ('CENA', ['PASTA AL SUGO', 'CARNE E PISELLI', 'PANE', 'ACQUA']),
    'Q3_MenuChiuso': ('CHIUSO', []),
}


def scritta(nome, s, alto, x, z, y, mat, spessore=D, grassetto=0.0008, allinea='CENTER'):
    """Scritta piatta parallela al muro, con le lettere da y a y - spessore."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = allinea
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
    ob.location = (x, y - spessore / 2, z)
    ob.rotation_euler = (math.pi / 2, 0, 0)
    return ob


def _lavagna():
    p = []
    yl = -0.018                                  # faccia della lavagna
    p.append(C.box_da('lavagna', (-W / 2, yl, -H / 2), (W / 2, 0.0, H / 2), 'q3_lavagna', smussa=0))
    c = 0.04
    for n, a, b in (('sx', (-W / 2 - c, -H / 2 - c), (-W / 2, H / 2 + c)), ('dx', (W / 2, -H / 2 - c), (W / 2 + c, H / 2 + c)),
                    ('su', (-W / 2, H / 2), (W / 2, H / 2 + c)), ('giu', (-W / 2, -H / 2 - c), (W / 2, -H / 2))):
        p.append(C.box_da('cornice_' + n, (a[0], -0.03, a[1]), (b[0], 0.0, b[1]), 'legno_chiaro', smussa=0.008))
    # mensolina dei gessi, con due gessetti e il cancellino
    p.append(C.box_da('mensola', (-W / 2, -0.085, -H / 2 - c - 0.018), (W / 2, -0.03, -H / 2 - c + 0.004), 'legno_chiaro', smussa=0.006))
    zm = -H / 2 - c + 0.004
    p.append(C.cil('gesso1', 0.0055, 0.08, (-0.18, -0.06, zm + 0.0055), 'q3_gesso', asse='X', seg=8))
    p.append(C.cil('gesso2', 0.0055, 0.05, (-0.07, -0.055, zm + 0.0055), 'q3_gesso_giallo', asse='X', seg=8))
    p.append(C.box_da('cancellino', (0.12, -0.075, zm), (0.25, -0.035, zm + 0.025), 'legno_chiaro', smussa=0.006))
    p.append(C.box_da('feltro', (0.124, -0.071, zm + 0.025), (0.246, -0.039, zm + 0.032), 'stoffa_grigia', smussa=0.002))
    # testata dipinta: MENÙ sottolineato
    p.append(scritta('menu', 'MENÙ', 0.075, 0, H / 2 - 0.08, yl, 'q3_gesso_giallo', grassetto=0.0015))
    p.append(C.box_da('sottolineato', (-0.15, yl - D, H / 2 - 0.135), (0.15, yl + 0.0005, H / 2 - 0.128), 'q3_gesso_giallo', smussa=0))
    corpo = C.unisci('Q3_LavagnaMenu', p, (0, 0, 0))
    figli = []
    for nodo, (titolo, righe) in MENU.items():
        q = []
        z = H / 2 - 0.21
        q.append(scritta('titolo', titolo, 0.06, 0, z, yl, 'q3_gesso', grassetto=0.0012))
        z -= 0.12
        for i, r in enumerate(righe):
            q.append(scritta(f'riga{i}', '- ' + r, 0.042, -W / 2 + 0.06, z, yl, 'q3_gesso', allinea='LEFT'))
            z -= 0.085
        if not righe:
            q.append(scritta('riapre', 'RIAPRE AL', 0.036, 0, z - 0.04, yl, 'q3_gesso'))
            q.append(scritta('prossimo', 'PROSSIMO PASTO', 0.036, 0, z - 0.11, yl, 'q3_gesso'))
        figli.append(C.unisci(nodo, q, (0, 0, 0)))
    for f in figli:
        C.figlio(f, corpo)
    return corpo, figli


def _pannello(nome, L, A, sp):
    """Un pannello del cavalletto, dritto come un cartello a muro: da z = 0 a z = A, spesso sp attorno a y = 0, con il
    triangolo, l'omino che scivola e la scritta sulla faccia davanti (-Y), ognuno D fuori da quello che ha sotto."""
    p = [C.box_da('pannello', (-L / 2, -sp / 2, 0.0), (L / 2, sp / 2, A), 'giallo_sicurezza', smussa=0.006, seg=1)]
    y = -sp / 2
    zt = 0.40
    p.append(C.box('triangolo', (0.17, D, 0.17), (0, y - D / 2, zt), 'plastica_nera', smussa=0, rot=(0, math.radians(45), 0)))
    p.append(C.box('triangolo_dentro', (0.135, D, 0.135), (0, y - D * 1.5, zt), 'giallo_sicurezza', smussa=0, rot=(0, math.radians(45), 0)))
    y2 = y - 2 * D
    p.append(C.sfera('testa', 0.013, (0.03, y2 - 0.003, zt + 0.06), 'plastica_nera', seg=8, scala=(1, 0.25, 1)))
    p.append(C.box('busto', (0.016, D, 0.055), (0.012, y2 - D / 2, zt + 0.02), 'plastica_nera', smussa=0, rot=(0, math.radians(30), 0)))
    p.append(C.box('braccio', (0.012, D, 0.045), (0.03, y2 - D / 2, zt + 0.03), 'plastica_nera', smussa=0, rot=(0, math.radians(100), 0)))
    p.append(C.box('gamba1', (0.013, D, 0.05), (-0.01, y2 - D / 2, zt - 0.02), 'plastica_nera', smussa=0, rot=(0, math.radians(-55), 0)))
    p.append(C.box('gamba2', (0.013, D, 0.045), (0.022, y2 - D / 2, zt - 0.025), 'plastica_nera', smussa=0, rot=(0, math.radians(20), 0)))
    p.append(C.box('suolo', (0.11, D, 0.008), (0, y2 - D / 2, zt - 0.052), 'plastica_nera', smussa=0))
    for k, (t, z) in enumerate((('ATTENZIONE', 0.22), ('PAVIMENTO', 0.16), ('BAGNATO', 0.115))):
        p.append(scritta(f'scritta{k}', t, 0.03 if k == 0 else 0.027, 0, z, y, 'plastica_nera', grassetto=0.0008))
    return C.unisci(nome, p, (0, 0, 0))


def _cartello():
    L, A, a = 0.30, 0.62, math.radians(15)           # 15° per parte dalla verticale
    sp = 0.012
    yb = A * math.sin(a)                             # i piedi stanno a ±yb
    davanti = _pannello('davanti', L, A, sp)
    davanti.rotation_euler = (-a, 0, 0)
    davanti.location = (0, -yb, 0)
    dietro = _pannello('dietro', L, A, sp)
    dietro.rotation_euler = (-a, 0, math.pi)
    dietro.location = (0, yb, 0)
    bpy.context.view_layer.update()
    p = [davanti, dietro]
    zc = A * math.cos(a)
    p.append(C.cil('cerniera', 0.012, L - 0.02, (0, 0, zc), 'giallo_sicurezza', asse='X', seg=10))
    p.append(C.box_da('maniglia', (-0.06, -0.008, zc), (0.06, 0.008, zc + 0.06), 'giallo_sicurezza', smussa=0.006))
    p.append(C.box_da('foro', (-0.04, -0.0085 - D, zc + 0.014), (0.04, 0.0085 + D, zc + 0.04), 'plastica_nera', smussa=0))
    return C.unisci('Q3_CartelloBagnato', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('Q3 Lavagna e cartello')
    lavagna, menu = _lavagna()
    cartello = _cartello()
    cont = []
    if contorno:
        cont += C.parete(-0.6, 0.6, 0.6, 2.4)
        cont += C.plastico(-0.8, -1.4, 1.6, 0.0, muri=(), alto=0.0)

    def posa():
        lavagna.location = (0, 0, 1.5)
        cartello.location = (1.05, -0.5, 0)
        cartello.rotation_euler = (0, 0, math.radians(-25))
        for f in menu:
            f.hide_render = f.name != 'Q3_MenuPranzo'

    return {
        'nome': NOME, 'radici': [lavagna, cartello], 'contorno': cont,
        'viste': [dict(nome='', azimut=18, quota=8, lente=50, posa=posa, inquadra=[lavagna, cartello], margine=0.9, lato=(1200, 1000))],
    }
