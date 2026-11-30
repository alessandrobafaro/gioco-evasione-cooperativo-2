# C2 · Banco di distribuzione della mensa, con la pila dei vassoi e i contenitori del cibo.
# In pianta il varco fra mensa e cucina è lungo 5,80 m: il banco è un modulo da 2,90 × 0,75 m (piano a 0,88 m),
# due affiancati riempiono il varco. Davanti (-Y) c'è la mensa con lo scorrivassoi e il vetro paraschizzi;
# dietro (+Y) la cucina, da dove si serve, con le manopole del bagnomaria.
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine):
#   C2_Banco             origine a terra al centro dell'ingombro; cinque vaschette col cibo, vetro paraschizzi,
#                        scorrivassoi (sporge 0,30 m verso -Y). Fisso.
#   C2_PilaVassoi        dodici vassoi impilati; origine al centro della base (si posa sul banco o su un carrello)
#   C2_Vassoio           vassoio a scomparti, oggetto da raccogliere; origine al centro, appoggiato sul piano XY
#   C2_Termocontenitore  contenitore isotermico per portare il vitto in sezione; origine a terra al centro
#     C2_CoperchioTermo  figlio, perno sull'asse della cerniera dietro (+Y): si apre ruotando su X da 0 a -105°
#   C2_Pentola           pentolone col sugo; origine a terra al centro
#     C2_CoperchioPentola figlio, origine al centro dell'orlo: si toglie sollevandolo lungo +Z
import math
import comune as C

NOME = 'C2-banco-distribuzione'
LB, PB, HB = 2.90, 0.75, 0.88      # banco: lunghezza, profondità, quota del piano
PASSO = 0.345                     # passo delle vaschette (GN 1/1 vista dall'alto: 0,325 × 0,53 m)
NV = 5
X0V = -LB / 2 + 0.52              # orlo sinistro della prima vaschetta: a sinistra resta il posto per i vassoi

C.colori({
    'c2_vassoio':  ('#7E95A8', 0.45, 0),
    'c2_verdure':  ('#6FA34A', 0.80, 0),
    'c2_pure':     ('#F1DEA2', 0.80, 0),
    'c2_carne':    ('#8A5235', 0.75, 0),
    'c2_mela':     ('#D2483A', 0.50, 0),
})


# ---------------------------------------------------------------- banco
def _vaschetta(i, x0, cibo, p):
    """Vaschetta d'acciaio incassata nel piano, col cibo dentro; x0 = orlo sinistro."""
    xc, yc = x0 + PASSO / 2, 0.02
    v = C.box_da(f'vaschetta{i}', (x0 + 0.005, yc - 0.27, HB - 0.11), (x0 + PASSO - 0.005, yc + 0.27, HB + 0.014), 'inox', smussa=0.006, seg=1)
    C.buca(v, f'vaschetta_vuoto{i}', (PASSO - 0.05, 0.49, 0.2), (xc, yc, HB - 0.09 + 0.1))
    p.append(v)
    zc = HB - 0.035              # pelo del cibo
    base = {'pasta': 'cibo', 'polpette': 'sugo', 'verdure': 'c2_verdure', 'pure': 'c2_pure', 'frutta': 'inox'}[cibo]
    p.append(C.box(f'cibo{i}', (PASSO - 0.055, 0.485, 0.05), (xc, yc, zc - 0.025), base, smussa=0.018, seg=2))
    if cibo == 'pasta':
        p.append(C.sfera(f'sugo{i}', 0.11, (xc, yc - 0.03, zc), 'sugo', seg=12, scala=(1, 1.4, 0.18)))
    elif cibo == 'polpette':
        for k, (dx, dy) in enumerate([(-0.07, -0.15), (0.06, -0.12), (-0.05, 0.0), (0.07, 0.03), (-0.06, 0.14), (0.06, 0.16)]):
            p.append(C.sfera(f'polpetta{i}{k}', 0.038, (xc + dx, yc + dy, zc + 0.005), 'c2_carne', seg=8, scala=(1, 1, 0.8)))
    elif cibo == 'verdure':
        for k, (dx, dy) in enumerate([(-0.07, -0.16), (0.06, -0.13), (-0.04, -0.02), (0.07, 0.04), (-0.07, 0.12), (0.05, 0.17), (0.0, 0.08)]):
            p.append(C.sfera(f'verdura{i}{k}', 0.042, (xc + dx, yc + dy, zc), 'c2_verdure', seg=7, scala=(1, 1, 0.65)))
    elif cibo == 'pure':
        p.append(C.sfera(f'pure{i}', 0.12, (xc, yc, zc - 0.005), 'c2_pure', seg=14, scala=(1, 1.6, 0.25)))
    elif cibo == 'frutta':
        for k, (dx, dy) in enumerate([(-0.07, -0.16), (0.07, -0.15), (0.0, -0.05), (-0.07, 0.06), (0.07, 0.07), (0.0, 0.17)]):
            mat = 'arancio' if k % 2 == 0 else 'c2_mela'
            p.append(C.sfera(f'frutto{i}{k}', 0.045, (xc + dx, yc + dy, zc + 0.02), mat, seg=8))
            if k % 2:
                p.append(C.cil(f'picciolo{i}{k}', 0.004, 0.02, (xc + dx, yc + dy, zc + 0.07), 'legno_scuro', seg=6))


def _banco():
    p = []
    a, b = LB / 2, PB / 2
    # zoccolo scuro rientrato, mobile d'acciaio con i pannelli colorati davanti
    p.append(C.box_da('zoccolo', (-a + 0.04, -b + 0.05, 0), (a - 0.04, b - 0.05, 0.1), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('mobile', (-a, -b, 0.1), (a, b, HB - 0.04), 'inox', smussa=0.012))
    for k in range(3):
        xa = -a + 0.06 + k * (LB - 0.12) / 3
        p.append(C.box_da(f'pannello{k}', (xa + 0.02, -b - 0.012, 0.16), (xa + (LB - 0.12) / 3 - 0.02, -b + 0.01, HB - 0.1), 'azzurro', smussa=0.01))
    # piano con il vano delle vaschette
    piano = C.box_da('piano', (-a - 0.015, -b - 0.015, HB - 0.04), (a + 0.015, b + 0.015, HB), 'inox', smussa=0.008)
    C.buca(piano, 'vano', (NV * PASSO, 0.54, 0.2), (X0V + NV * PASSO / 2, 0.02, HB))
    p.append(piano)
    for i, cibo in enumerate(('pasta', 'polpette', 'verdure', 'pure', 'frutta')):
        _vaschetta(i, X0V + i * PASSO, cibo, p)
    # mestolo nella vaschetta delle polpette, col manico verso chi serve
    xm = X0V + 1.5 * PASSO
    p.append(C.sfera('mestolo_coppa', 0.045, (xm + 0.02, 0.05, HB - 0.02), 'inox', seg=12, scala=(1, 1, 0.45)))
    for nome, x, y0 in (('mestolo_manico', xm + 0.02, 0.06), ('paletta_manico', X0V + 3.5 * PASSO, 0.0)):
        a_m = math.atan2(0.09, 0.3)
        p.append(C.cil(nome, 0.009, 0.31, (x, y0 + 0.15, HB + 0.03), 'inox', asse='Y', seg=8))
        p[-1].rotation_euler.x = math.pi / 2 + a_m
    # vetro paraschizzi: tre ritti, lastra inclinata verso la mensa e mensola di vetro in cima
    xg0, xg1 = X0V - 0.03, X0V + NV * PASSO + 0.03
    yr = -b + 0.07
    for k, x in enumerate((xg0, (xg0 + xg1) / 2, xg1)):
        p.append(C.cil(f'ritto{k}', 0.016, 0.56, (x, yr, HB + 0.28), 'inox', seg=10))
        p.append(C.box_da(f'mensola_staffa{k}', (x - 0.012, yr - 0.1, HB + 0.545), (x + 0.012, yr + 0.22, HB + 0.565), 'inox', smussa=0.004, seg=1))
    inc = math.radians(16)
    hv = 0.32
    zv, yv = HB + 0.22 + hv / 2 * math.cos(inc), yr - 0.03 - hv / 2 * math.sin(inc)
    p.append(C.box('vetro', (xg1 - xg0 - 0.04, 0.01, hv), (0, 0, 0), 'vetro', smussa=0.003, rot=(inc, 0, 0)))
    p[-1].location = ((xg0 + xg1) / 2, yv, zv)
    p.append(C.cil('vetro_orlo', 0.012, xg1 - xg0 - 0.02, ((xg0 + xg1) / 2, yv - hv / 2 * math.sin(inc), zv + hv / 2 * math.cos(inc)), 'inox', asse='X'))
    p.append(C.box_da('mensola_vetro', (xg0 - 0.02, yr - 0.12, HB + 0.565), (xg1 + 0.02, yr + 0.24, HB + 0.577), 'vetro', smussa=0.003))
    # scorrivassoi: tre tubi su quattro mensole
    for k, x in enumerate((-a + 0.12, -a + 0.12 + (LB - 0.24) / 3, a - 0.12 - (LB - 0.24) / 3, a - 0.12)):
        p.append(C.box_da(f'mensola_vassoi{k}', (x - 0.018, -b - 0.31, HB - 0.095), (x + 0.018, -b, HB - 0.07), 'inox', smussa=0.005, seg=1))
        sa = math.atan2(0.17, 0.25)
        p.append(C.box(f'saetta{k}', (0.024, 0.3, 0.024), (x, -b - 0.125, HB - 0.165), 'inox', smussa=0.006, seg=1, rot=(-sa, 0, 0)))
    for k, y in enumerate((-b - 0.08, -b - 0.17, -b - 0.26)):
        p.append(C.cil(f'binario{k}', 0.014, LB, (0, y, HB - 0.056), 'inox', asse='X', seg=10))
    # lato cucina: le manopole del bagnomaria e la spia
    for i in range(NV):
        x = X0V + (i + 0.5) * PASSO
        p.append(C.cil(f'manopola{i}', 0.026, 0.03, (x, b + 0.015, HB - 0.14), 'plastica_nera', asse='Y', seg=10))
        p.append(C.box_da(f'indice{i}', (x - 0.004, b + 0.029, HB - 0.14), (x + 0.004, b + 0.034, HB - 0.115), 'plastica_bianca', smussa=0))
    p.append(C.sfera('spia', 0.014, (X0V - 0.12, b + 0.006, HB - 0.14), 'luce_gialla', seg=10))
    return C.unisci('C2_Banco', p, (0, 0, 0))


# ---------------------------------------------------------------- vassoi
def _vassoio_parti(nome, z0, mat='c2_vassoio'):
    """Vassoio a scomparti 0,45 × 0,33 m, alto 2,4 cm, con il fondo a quota z0."""
    v = C.box(nome, (0.45, 0.33, 0.024), (0, 0, z0 + 0.012), mat, smussa=0.007, seg=2)
    for k, (dim, loc) in enumerate((((0.25, 0.17), (-0.085, -0.065)), ((0.12, 0.17), (0.125, -0.065)),
                                    ((0.15, 0.1), (-0.135, 0.1)), ((0.24, 0.1), (0.075, 0.1)))):
        C.buca(v, f'{nome}_scomparto{k}', (dim[0], dim[1], 0.04), (loc[0], loc[1], z0 + 0.006 + 0.02))
    return v


def _pila():
    p = []
    n = 12
    for k in range(n - 1):
        t = C.box(f'vassoio_pila{k}', (0.45, 0.33, 0.017), (0.004 * ((k * 7) % 3 - 1), 0.004 * ((k * 5) % 3 - 1), 0.0085 + k * 0.018),
                  'c2_vassoio', smussa=0.006, rot=(0, 0, math.radians(1.2 * ((k * 3) % 5 - 2))))
        p.append(t)
    p.append(_vassoio_parti('vassoio_cima', (n - 1) * 0.018))
    return C.unisci('C2_PilaVassoi', p, (0, 0, 0))


# ---------------------------------------------------------------- contenitori
def _termocontenitore():
    p = []
    lx, ly, hz = 0.64, 0.44, 0.34
    p.append(C.box_da('corpo', (-lx / 2, -ly / 2, 0.015), (lx / 2, ly / 2, hz), 'plastica_blu', smussa=0.05, seg=3))
    # maniglie stampate sui fianchi
    for s in (-1, 1):
        p.append(C.box_da(f'maniglia{s}', (s * lx / 2 - 0.02, -0.13, hz - 0.11), (s * lx / 2 + s * 0.03, 0.13, hz - 0.075), 'plastica_blu', smussa=0.012))
    # targhetta col nome della sezione, piedini
    p.append(C.box_da('targhetta', (-0.15, -ly / 2 - 0.006, 0.11), (0.15, -ly / 2 + 0.01, 0.23), 'targhetta', smussa=0.008))
    p.append(C.testo('scritta', 'ALA A', 0.075, 0.004, (0, -ly / 2 - 0.008, 0.17), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.001))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box(f'piede{sx}{sy}', (0.08, 0.06, 0.02), (sx * (lx / 2 - 0.08), sy * (ly / 2 - 0.07), 0.01), 'plastica_nera', smussa=0.006, seg=1))
    # ganci di chiusura (metà fissa)
    for x in (-0.16, 0.16):
        p.append(C.box_da(f'gancio{x}', (x - 0.035, -ly / 2 - 0.018, hz - 0.07), (x + 0.035, -ly / 2 + 0.01, hz - 0.01), 'plastica_nera', smussa=0.008))
    corpo = C.unisci('C2_Termocontenitore', p, (0, 0, 0))

    q = []
    q.append(C.box_da('coperchio', (-lx / 2 - 0.005, -ly / 2 - 0.005, hz), (lx / 2 + 0.005, ly / 2 + 0.005, hz + 0.07), 'plastica_blu', smussa=0.035, seg=3))
    q.append(C.box_da('coperchio_rilievo', (-lx / 2 + 0.07, -ly / 2 + 0.07, hz + 0.06), (lx / 2 - 0.07, ly / 2 - 0.07, hz + 0.08), 'plastica_blu', smussa=0.012))
    for x in (-0.16, 0.16):
        q.append(C.box_da(f'linguetta{x}', (x - 0.03, -ly / 2 - 0.022, hz - 0.012), (x + 0.03, -ly / 2 + 0.005, hz + 0.05), 'plastica_nera', smussa=0.008))
    for x in (-0.2, 0.2):
        q.append(C.cil(f'cerniera{x}', 0.014, 0.1, (x, ly / 2 + 0.008, hz + 0.01), 'plastica_nera', asse='X', smussa=0.004))
    perno = (0, ly / 2 + 0.008, hz + 0.01)
    coperchio = C.unisci('C2_CoperchioTermo', q, perno)
    C.figlio(coperchio, corpo)
    return corpo, coperchio


def _pentola():
    r, h = 0.2, 0.34
    p = []
    p.append(C.tornio('pentola', [(0, 0), (r - 0.012, 0), (r, 0.012), (r, h - 0.006), (r + 0.008, h), (r - 0.008, h + 0.006),
                                  (r - 0.012, h - 0.01), (r - 0.012, 0.025), (0, 0.025)], (0, 0, 0), 'inox', seg=24))
    p.append(C.cil('sugo', r - 0.013, 0.02, (0, 0, h - 0.07), 'sugo', seg=24))
    for s in (-1, 1):
        p.append(C.tubo(f'manico{s}', [(s * (r - 0.005), -0.065, h - 0.07), (s * (r + 0.05), 0, h - 0.045), (s * (r - 0.005), 0.065, h - 0.07)], 0.012, 'inox', seg=6))
    corpo = C.unisci('C2_Pentola', p, (0, 0, 0))

    q = []
    q.append(C.tornio('coperchio', [(0, h + 0.07), (0.05, h + 0.066), (0.15, h + 0.04), (r + 0.01, h + 0.012), (r + 0.012, h + 0.002),
                                    (r - 0.01, h + 0.002), (0, h + 0.01)], (0, 0, 0), 'inox', seg=24))
    q.append(C.cil('pomolo_asta', 0.012, 0.03, (0, 0, h + 0.08), 'plastica_nera', seg=10))
    q.append(C.sfera('pomolo', 0.03, (0, 0, h + 0.105), 'plastica_nera', seg=12, scala=(1, 1, 0.7)))
    coperchio = C.unisci('C2_CoperchioPentola', q, (0, 0, h + 0.002))
    C.figlio(coperchio, corpo)
    return corpo, coperchio


def costruisci(contorno=True):
    C.collezione('C2 Banco di distribuzione')
    banco = _banco()
    pila = _pila()
    vassoio = C.unisci('C2_Vassoio', [_vassoio_parti('vassoio', -0.012)], (0, 0, 0))
    termo, coperchio_t = _termocontenitore()
    pentola, coperchio_p = _pentola()

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        # il varco nel muro fra cucina (dietro) e mensa (davanti): il banco ci sta dentro
        cont.append(C.box_da('pavimento', (-2.3, -1.55, -0.08), (2.3, 1.2, 0), 'pavimento', smussa=0.02))
        muro = C.box_da('muro', (-2.3, 0.2, 0), (2.3, 0.34, 2.4), 'intonaco', smussa=0.01)
        C.buca(muro, 'varco', (LB + 0.06, 0.5, 2.0), (0, 0.27, 0.95))
        cont.append(muro)
        cont.append(C.box_da('zoccolo_sx', (-2.3, 0.194, 0), (-LB / 2 - 0.03, 0.2, 1.2), 'zoccolo', smussa=0))
        cont.append(C.box_da('zoccolo_dx', (LB / 2 + 0.03, 0.194, 0), (2.3, 0.2, 1.2), 'zoccolo', smussa=0))

    def posa():
        pila.location = (-LB / 2 + 0.26, 0.02, HB)
        vassoio.location = (-0.65, -PB / 2 - 0.17, HB - 0.03)
        pentola.location = (LB / 2 - 0.26, 0.06, HB)
        termo.location = (1.75, -0.95, 0)
        termo.rotation_euler.z = math.radians(-12)
        coperchio_t.rotation_euler.x = math.radians(-100)

    tutti = [banco, pila, vassoio, termo, coperchio_t, pentola, coperchio_p] + cont
    return {
        'nome': NOME, 'radici': [banco, pila, vassoio, termo, pentola], 'contorno': cont,
        'pezzi': {'coperchio_termo': coperchio_t, 'coperchio_pentola': coperchio_p},
        'viste': [dict(nome='', azimut=28, quota=24, lente=50, posa=posa, inquadra=tutti, margine=0.94, lato=(1300, 1000))],
    }
