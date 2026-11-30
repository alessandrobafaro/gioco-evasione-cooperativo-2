# D4 · Sala visite: tavolo senza vetro divisorio, sedia dei familiari e sgabello pieno del detenuto.
# Dalla pianta: tavolo 1,20 × 0,70 m, sedute di 0,34 m di diametro a 0,65 m dal centro del tavolo; da una parte
# lo sgabello del detenuto, dall'altra due sedie per i familiari. Dal 2000 niente vetro: resta solo un pannello
# sotto il piano, che separa le gambe delle due parti, e un listello basso a metà del piano.
#
# Oggetti per il gioco (un kit: tre radici, tutte esportate nell'origine):
#   D4_TavoloVisite      origine a terra al centro; lato lungo su X; i due piedi sono imbullonati al pavimento
#   D4_SediaFamiliari    origine a terra al centro; chi siede guarda verso -Y (schienale a +Y)
#   D4_SgabelloDetenuto  origine a terra al centro; pieno e fissato a terra: sotto non si nasconde niente
# Nessuna parte mobile.
import math
import bpy
import comune as C

NOME = 'D4-tavolo-visite'
LT, PT, HT = 1.20, 0.70, 0.75      # tavolo
HS = 0.45                          # piano delle sedute


def _tavolo():
    p = []
    sp = 0.04
    # piano in laminato con il bordo scuro e il listello di separazione
    p.append(C.box('piano', (LT, PT, sp), (0, 0, HT - sp / 2), 'legno_chiaro', smussa=0.012, seg=3))
    p.append(C.box('bordo', (LT + 0.012, PT + 0.012, 0.022), (0, 0, HT - sp / 2), 'legno_scuro', smussa=0.008))
    p.append(C.box('listello', (LT - 0.10, 0.03, 0.09), (0, 0, HT + 0.04), 'plastica_grigia', smussa=0.012, seg=3))
    for s in (-1, 1):
        p.append(C.box(f'listello_piede{s}', (0.06, 0.07, 0.02), (s * (LT / 2 - 0.09), 0, HT + 0.008), 'ferro_scuro', smussa=0.006))
    # telaio sotto il piano
    for s in (-1, 1):
        p.append(C.box(f'fascia{s}', (LT - 0.16, 0.03, 0.07), (0, s * (PT / 2 - 0.07), HT - sp - 0.035), 'ferro_scuro', smussa=0.008))
    # due piedi a colonna con la crociera a terra e i bulloni
    for s in (-1, 1):
        x = s * (LT / 2 - 0.16)
        p.append(C.box(f'traverso{s}', (0.06, PT - 0.12, 0.05), (x, 0, HT - sp - 0.025), 'ferro_scuro', smussa=0.01))
        p.append(C.box(f'colonna{s}', (0.08, 0.08, HT - sp - 0.06), (x, 0, (HT - sp) / 2), 'ferro_scuro', smussa=0.015, seg=3))
        p.append(C.box(f'crociera{s}', (0.07, 0.56, 0.05), (x, 0, 0.035), 'ferro_scuro', smussa=0.015, seg=3))
        p.append(C.box(f'piastra{s}', (0.2, 0.2, 0.012), (x, 0, 0.006), 'ferro_medio', smussa=0.004))
        for dx in (-0.07, 0.07):
            for dy in (-0.07, 0.07):
                p.append(C.cil(f'bullone{s}{dx}{dy}', 0.013, 0.02, (x + dx, dy, 0.02), 'ferro_medio', smussa=0.004, seg=8))
        for dy in (-0.25, 0.25):
            p.append(C.box(f'piedino{s}{dy}', (0.08, 0.06, 0.012), (x, dy, 0.006), 'gomma_nera', smussa=0.004))
    # pannello sotto il piano: le gambe di qua non toccano quelle di là
    p.append(C.box('pannello', (LT - 0.40, 0.025, HT - sp - 0.20), (0, 0, (HT - sp) / 2 + 0.06), 'grigio_armadio', smussa=0.008))
    return C.unisci('D4_TavoloVisite', p)


def _sedia():
    p = []
    w = 0.44
    # quattro gambe di tubo con i puntali, un po' svasate
    for sx in (-1, 1):
        for sy in (-1, 1):
            x0, y0 = sx * 0.19, sy * 0.18
            x1, y1 = sx * 0.21, sy * 0.21
            p.append(C.tubo(f'gamba{sx}{sy}', [(x1, y1, 0.02), ((x0 + x1) / 2, (y0 + y1) / 2, 0.22), (x0, y0, HS - 0.04)], 0.014, 'ferro_medio'))
            p.append(C.cil(f'puntale{sx}{sy}', 0.017, 0.025, (x1, y1, 0.0125), 'gomma_nera', smussa=0.006, seg=8))
    # telaio della seduta e montanti dello schienale (prolungano le gambe di dietro)
    for sx in (-1, 1):
        p.append(C.cil(f'telaio_lato{sx}', 0.012, 0.40, (sx * 0.19, 0, HS - 0.045), 'ferro_medio', asse='Y', seg=8))
        p.append(C.tubo(f'montante{sx}', [(sx * 0.19, 0.18, HS - 0.05), (sx * 0.19, 0.20, HS + 0.12), (sx * 0.185, 0.235, HS + 0.36)], 0.014, 'ferro_medio'))
    p.append(C.cil('telaio_avanti', 0.012, 0.38, (0, -0.18, HS - 0.045), 'ferro_medio', asse='X', seg=8))
    # seduta e schienale di plastica
    p.append(C.box('seduta', (w, 0.42, 0.04), (0, -0.01, HS - 0.01), 'plastica_arancio', smussa=0.016, seg=3))
    p.append(C.cil('seduta_orlo', 0.024, w - 0.02, (0, -0.215, HS - 0.014), 'plastica_arancio', asse='X', smussa=0.008, seg=10))
    p.append(C.box('schienale', (w - 0.02, 0.035, 0.22), (0, 0.225, HS + 0.27), 'plastica_arancio', smussa=0.015, seg=3, rot=(math.radians(-10), 0, 0)))
    for sx in (-1, 1):
        p.append(C.cil(f'rivetto{sx}', 0.012, 0.012, (sx * 0.185, 0.203, HS + 0.27), 'ferro_scuro', asse='Y', seg=8))
    return C.unisci('D4_SediaFamiliari', p)


def _sgabello():
    p = []
    # colonna piena a tronco di cono, con la flangia imbullonata e il cuscinetto in similpelle
    p.append(C.tornio('fusto', [(0.20, 0.0), (0.20, 0.02), (0.155, 0.035), (0.13, 0.12), (0.13, 0.36), (0.16, 0.40), (0.17, 0.41)], (0, 0, 0), 'verde_istituto', seg=24))
    p.append(C.tornio('cuscino', [(0.15, 0.405), (0.175, 0.41), (0.185, 0.425), (0.18, 0.44), (0.16, 0.452), (0.0, 0.455)], (0, 0, 0), 'similpelle', seg=24))
    p.append(C.toro('anello', 0.132, 0.012, (0, 0, 0.2), 'ferro_scuro', seg=24))
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        p.append(C.cil(f'bullone{k}', 0.014, 0.022, (0.172 * math.cos(a), 0.172 * math.sin(a), 0.022), 'ferro_scuro', smussa=0.005, seg=8))
    return C.unisci('D4_SgabelloDetenuto', p)


def _copia(ob, nome):
    """Copia per l'anteprima (stessa mesh), nella collezione che non si esporta."""
    c = ob.copy()
    c.name = nome
    bpy.data.collections['Anteprima (non si esporta)'].objects.link(c)
    return c


def costruisci(contorno=True):
    C.collezione('D4 Tavolo della sala visite')
    tavolo = _tavolo()
    sedia = _sedia()
    sgabello = _sgabello()

    cont = []
    if contorno:
        cont = C.plastico(-0.95, -0.98, 0.98, 1.05, muri=('N', 'W'), alto=1.4, zoccolo=1.0)
        cont.append(_copia(sedia, 'sedia_2'))

    def posa():
        # come in pianta: il detenuto da una parte, i familiari dall'altra
        sgabello.location = (0, -0.65, 0)
        sedia.location = (-0.33, 0.66, 0)
        sedia.rotation_euler.z = math.radians(4)
        if contorno:
            cont[-1].location = (0.36, 0.68, 0)
            cont[-1].rotation_euler.z = math.radians(-6)

    return {
        'nome': NOME, 'radici': [tavolo, sedia, sgabello], 'contorno': cont,
        'viste': [dict(nome='', azimut=32, quota=24, lente=50, posa=posa, inquadra=[tavolo, sedia, sgabello] + cont, margine=0.94, lato=(1200, 1000))],
    }
