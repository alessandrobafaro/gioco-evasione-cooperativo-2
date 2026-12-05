# A15 · Ballatoio del blocco celle (Ala A, primo piano a +3,50): kit di passerelle larghe 1,20 m in lamiera
# striata zincata, a sbalzo dal muro delle celle su mensole, con la ringhiera alta 1,10 m sul lato del vuoto.
# Nel blocco: due ballatoi lungo le celle, il vuoto in mezzo è largo 2,00 m, un ponte a metà e i pianerottoli di testata.
#
# Oggetti per il gioco (quattro radici, tutte esportate nell'origine; niente parti mobili).
# Origine sempre sul piano di calpestio (z = 0, il filo alto della lamiera; le bugne sporgono di 4 mm).
#   A15_Ballatoio  modulo dritto 2,00 × 1,20. Origine sul muro (piano y = 0) a metà del modulo; la passerella
#                  sporge verso -Y fino a y = -1,20, la ringhiera sta sul bordo (y = -1,227). Montanti e mensole a
#                  x = ±0,50: messi uno dopo l'altro ogni 2,00 m, i montanti tornano sempre a passo 1,00 m.
#   A15_Varco      come il Ballatoio, ma la ringhiera ha un varco di 1,20 m nel mezzo (montanti a x = ±0,63):
#                  ci arriva la scala A14 o ci si attacca il ponte.
#   A15_Ponte      ponte sul vuoto, 2,00 × 1,20, lungo X, ringhiere sui due lati (y = ±0,627). Origine al centro.
#                  Le teste (x = ±1,00) poggiano sul bordo di due Varchi affacciati.
#   A15_Angolo     quadrato 1,20 × 1,20 nell'angolo fra il muro delle celle (piano y = 0) e il muro di testata
#                  (piano x = -0,60). Origine sul muro, a metà del lato. Ha solo il montante d'angolo verso il vuoto
#                  (x = +0,627, y = -1,227), dove si incontrano le ringhiere dei due moduli vicini.
import math
from mathutils import Vector
import comune as C

NOME = 'A15-ballatoio'
LM, LP = 2.00, 1.20          # lunghezza del modulo, larghezza della passerella
HR = 1.10                    # altezza della ringhiera
YR = -LP - 0.027             # piano della ringhiera del ballatoio
XV = 0.63                    # montanti del varco
SG = 0.04                    # spessore del piano di calpestio


def asta(nome, p0, p1, r, mat, seg=10):
    """Tondino dritto da p0 a p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C.cil(nome, r, d.length, tuple((p0 + p1) / 2), mat, seg=seg)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def grigliato(pref, x0, x1, y0, y1, p):
    """Piano di calpestio in lamiera striata: lastra zincata con le bugne in rilievo, alternate a 45°."""
    p.append(C.box_da(f'{pref}_lamiera', (x0, y0, -SG), (x1, y1, 0), 'acciaio_zincato', smussa=0.006))
    nx, ny = round((x1 - x0) / 0.2), round((y1 - y0) / 0.2)
    for i in range(nx):
        for j in range(ny):
            x = x0 + (i + 0.5) * (x1 - x0) / nx
            y = y0 + (j + 0.5) * (y1 - y0) / ny
            a = math.radians(45 if (i + j) % 2 else -45)
            p.append(C.box(f'{pref}_bugna{i}_{j}', (0.075, 0.02, 0.008), (x, y, 0.0), 'ferro_medio', smussa=0, rot=(0, 0, a)))


def ringhiera(pref, x0, x1, y, montanti, p, z0=-0.17):
    """Ringhiera lungo X sul piano y: montanti quadri, corrimano tondo, corrente basso e bacchette."""
    for i, x in enumerate(montanti):
        p.append(C.box_da(f'{pref}_montante{i}', (x - 0.025, y - 0.025, z0), (x + 0.025, y + 0.025, HR - 0.02), 'blu_letto', smussa=0.007))
        for zb in (z0 + 0.05, -0.08):
            p.append(C.cil(f'{pref}_bullone{i}{zb}', 0.012, 0.03, (x, y + 0.02, zb), 'ferro_medio', asse='Y'))
    p.append(asta(f'{pref}_corrimano', (x0, y, HR), (x1, y, HR), 0.028, 'ferro_scuro', seg=12))
    p.append(asta(f'{pref}_corrente', (x0, y, 0.15), (x1, y, 0.15), 0.014, 'blu_letto', seg=8))
    n = max(1, round((x1 - x0) / 0.115))
    for i in range(n):
        x = x0 + (i + 0.5) * (x1 - x0) / n
        if any(abs(x - m) < 0.045 for m in montanti):
            continue
        p.append(asta(f'{pref}_bacchetta{i}', (x, y, 0.15), (x, y, HR - 0.01), 0.011, 'blu_letto', seg=8))


def fascia(pref, x0, x1, y, verso, p, alta=0.10, fino=None):
    """Trave di bordo a C (alta 30 cm) con il risvolto che fa da fermapiede sopra il grigliato.
    verso = +1 se il vuoto è verso +Y. fino: tratti (x0, x1) dove il fermapiede si interrompe (varchi)."""
    t = 0.02
    # la faccia verso il vuoto sporge 2 mm oltre il bordo del grigliato: a filo, la testa della lamiera e la trave si
    # contenderebbero i pixel (si vedono dalla sala comune)
    ya, yb = (y - t, y + 0.002) if verso > 0 else (y - 0.002, y + t)
    # e la testa finisce 2 mm sotto il grigliato (nei varchi, dove manca il fermapiede, starebbe a filo della lamiera)
    p.append(C.box_da(f'{pref}_anima', (x0, ya, -0.20), (x1, yb, -0.002), 'ferro_scuro', smussa=0.004))
    tratti = [(x0, x1)] if not fino else fino
    for i, (a, b) in enumerate(tratti):
        p.append(C.box_da(f'{pref}_fermapiede{i}', (a, ya, -0.01), (b, yb, alta), 'ferro_scuro', smussa=0.004))
    yi = ya - 0.05 if verso > 0 else yb
    yi2 = ya if verso > 0 else yb + 0.05
    p.append(C.box_da(f'{pref}_ala', (x0, min(yi, yi2), -0.20), (x1, max(yi, yi2), -0.185), 'ferro_scuro', smussa=0.003))


def mensola(pref, x, p, lungo=LP):
    """Mensola a squadra murata: piastra sul muro, braccio sotto il grigliato, puntone inclinato."""
    p.append(C.box_da(f'{pref}_piastra', (x - 0.07, -0.015, -0.98), (x + 0.07, 0, -0.03), 'ferro_scuro', smussa=0.005))
    p.append(C.box_da(f'{pref}_braccio', (x - 0.03, -lungo, -0.15), (x + 0.03, -0.015, -SG), 'ferro_scuro', smussa=0.006))
    a, b = Vector((x, -0.02, -0.86)), Vector((x, -lungo * 0.72, -0.15))
    d = b - a
    pu = C.box(f'{pref}_puntone', (0.05, d.length, 0.05), tuple((a + b) / 2), 'ferro_scuro', smussa=0.006)
    pu.rotation_euler.x = math.atan2(d.z, d.y)
    p.append(pu)
    for z in (-0.9, -0.12):
        p.append(C.cil(f'{pref}_tassello{z}', 0.016, 0.02, (x, -0.025, z), 'ferro_medio', asse='Y'))


def _ballatoio(nome, varco=False):
    p = []
    grigliato('g', -LM / 2, LM / 2, -LP, 0, p)
    p.append(C.box_da('angolare_muro', (-LM / 2, -0.04, -0.12), (LM / 2, 0, -SG), 'ferro_scuro', smussa=0.004))
    fascia('f', -LM / 2, LM / 2, -LP, -1, p, fino=[(-LM / 2, -XV), (XV, LM / 2)] if varco else None)
    for x in (-0.5, 0.5):
        mensola(f'm{x}', x, p)
    if varco:
        ringhiera('ra', -LM / 2, -XV, YR, [-XV], p)
        ringhiera('rb', XV, LM / 2, YR, [XV], p)
        for x in (-XV, XV):
            p.append(C.sfera(f'tappo{x}', 0.032, (x, YR, HR), 'ferro_scuro', seg=12))
    else:
        ringhiera('r', -LM / 2, LM / 2, YR, [-0.5, 0.5], p)
    return C.unisci(nome, p)


def _ponte():
    p = []
    grigliato('g', -LM / 2, LM / 2, -LP / 2, LP / 2, p)
    for s in (-1, 1):
        fascia(f'f{s}', -LM / 2, LM / 2, s * LP / 2, s, p)
        ringhiera(f'r{s}', -LM / 2 - 0.035, LM / 2 + 0.035, s * (LP / 2 + 0.027), [-0.5, 0.5], p)
    # traversi sotto il grigliato e piastre d'appoggio alle teste
    for x in (-0.95, -0.5, 0, 0.5, 0.95):
        p.append(C.box_da(f'traverso{x}', (x - 0.03, -LP / 2, -0.16), (x + 0.03, LP / 2, -SG), 'ferro_scuro', smussa=0.005))
    for s in (-1, 1):
        p.append(C.box_da(f'testata{s}', (s * LM / 2 - 0.012, -LP / 2, -0.20), (s * LM / 2 + 0.012, LP / 2, -SG), 'ferro_scuro', smussa=0.004))
    return C.unisci('A15_Ponte', p)


def _angolo():
    p = []
    h = LP / 2
    grigliato('g', -h, h, -LP, 0, p)
    p.append(C.box_da('angolare_muro', (-h, -0.04, -0.12), (h, 0, -SG), 'ferro_scuro', smussa=0.004))
    p.append(C.box_da('angolare_testata', (-h, -LP, -0.12), (-h + 0.04, -0.04, -SG), 'ferro_scuro', smussa=0.004))
    # mensola in diagonale dall'angolo dei muri allo spigolo sul vuoto
    a, b = Vector((-h + 0.03, -0.03, -0.095)), Vector((h, -LP, -0.095))
    d = b - a
    tr = C.box('trave_diagonale', (0.06, d.length, 0.11), tuple((a + b) / 2), 'ferro_scuro', smussa=0.006)
    tr.rotation_euler.z = math.atan2(d.y, d.x) - math.pi / 2
    p.append(tr)
    a2 = Vector((-h + 0.06, -0.06, -0.95))
    b2 = a + (b - a) * 0.7 + Vector((0, 0, -0.05))
    d2 = b2 - a2
    pu = C.box('puntone', (0.05, d2.length, 0.05), tuple((a2 + b2) / 2), 'ferro_scuro', smussa=0.006)
    pu.rotation_euler = d2.to_track_quat('Y', 'Z').to_euler()
    p.append(pu)
    p.append(C.box_da('piastra', (-h, -0.13, -1.05), (-h + 0.015, -0.015, -0.03), 'ferro_scuro', smussa=0.004))
    p.append(C.box_da('piastra2', (-h + 0.015, -0.015, -1.05), (-h + 0.13, 0, -0.03), 'ferro_scuro', smussa=0.004))
    # montante d'angolo con due spezzoni di fermapiede
    x, y = h + 0.027, YR
    p.append(C.box_da('montante', (x - 0.03, y - 0.03, -0.17), (x + 0.03, y + 0.03, HR - 0.02), 'blu_letto', smussa=0.008))
    p.append(C.sfera('tappo', 0.034, (x, y, HR), 'ferro_scuro', seg=12))
    p.append(C.box_da('fermapiede_x', (h - 0.12, -LP - 0.02, -0.20), (h + 0.01, -LP, 0.10), 'ferro_scuro', smussa=0.004))
    p.append(C.box_da('fermapiede_y', (h, -LP - 0.01, -0.20), (h + 0.02, -LP + 0.12, 0.10), 'ferro_scuro', smussa=0.004))
    return C.unisci('A15_Angolo', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('A15 Ballatoio')
    ball = _ballatoio('A15_Ballatoio')
    varco = _ballatoio('A15_Varco', varco=True)
    ponte = _ponte()
    angolo = _angolo()
    radici = [ball, varco, ponte, angolo]

    Z = 3.5
    cont, copie = [], {}
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        # il vuoto della sala comune visto per il lungo: pavimento, muri delle celle a nord e a sud, testata a ovest
        X0, X1, YS, YN = -4.2, 3.0, -2.2, 2.2
        cont += C.plastico(X0, YS, X1, YN, muri=('N', 'S', 'W'), alto=Z + 1.9, zoccolo=1.2)
        # porte delle celle, a terra e al piano
        for i, x in enumerate((-2.0, 1.5)):
            for z in (0, Z):
                for yy, s in ((YN, -1), (YS, 1)):
                    cont.append(C.box_da(f'porta{i}{z}{s}', (x - 0.45, yy + s * 0.03, z), (x + 0.45, yy, z + 2.1), 'verde_blindo', smussa=0.01))
        # copie dei pezzi, solo per comporre la scena
        for nome, sorg in (('b_n2', ball), ('a_s', angolo), ('b_s1', ball), ('v_s', varco), ('b_s2', ball), ('b_w', ball)):
            c = sorg.copy()
            c.name = nome
            C._coll.objects.link(c)
            copie[nome] = c
            cont.append(c)
        cont.append(C.manichino((0.0, -0.2, Z)))
    # seconda vista: i quattro pezzi da soli, i tre a sbalzo davanti a un muro
    pezzi = []
    if contorno:
        pezzi += C.parete(-4.45, 1.65, 0, 2.6, y=0.0, verso=-1, spessore=0.12)
        pezzi.append(C.box_da('muro_testata', (-4.42, -1.35, 0), (-4.3, 0, 2.6), 'intonaco', smussa=0.01))
        pezzi.append(C.box_da('terra_pezzi', (-4.6, -2.0, -0.06), (3.9, 0.12, 0), 'pavimento', smussa=0.02))

    def mostra(vista):
        for o in cont:
            o.hide_render = vista != 1
        for o in pezzi:
            o.hide_render = vista != 2

    def posa():
        mostra(1)
        k = copie
        ang = lambda o, a: setattr(o.rotation_euler, 'z', math.radians(a))
        angolo.location = (-3.6, 2.2, Z)
        ball.location = (-2.0, 2.2, Z)
        varco.location = (0.0, 2.2, Z)
        k['b_n2'].location = (2.0, 2.2, Z)
        ang(k['a_s'], 90)
        k['a_s'].location = (-4.2, -1.6, Z)
        k['b_s1'].location = (-2.0, -2.2, Z); ang(k['b_s1'], 180)
        k['v_s'].location = (0.0, -2.2, Z); ang(k['v_s'], 180)
        k['b_s2'].location = (2.0, -2.2, Z); ang(k['b_s2'], 180)
        k['b_w'].location = (-4.2, 0.0, Z); ang(k['b_w'], 90)
        ponte.location = (0.0, 0.0, Z)
        ang(ponte, 90)

    def posa_pezzi():
        mostra(2)
        angolo.location = (-3.7, 0, 1.2)
        ball.location = (-1.8, 0, 1.2)
        varco.location = (0.5, 0, 1.2)
        ponte.location = (2.95, -0.85, 0.2)
        ponte.rotation_euler.z = math.radians(90)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [
            dict(nome='', azimut=90, quota=17, lente=30, posa=posa, inquadra=radici + cont, margine=0.88, lato=(1300, 1100)),
            dict(nome='pezzi', azimut=24, quota=20, lente=50, posa=posa_pezzi, inquadra=radici + pezzi, margine=0.85, lato=(1400, 900)),
        ],
    }
