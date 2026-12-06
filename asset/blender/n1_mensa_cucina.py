# N1 · Gli oggetti del mestiere della mensa, della cucina, della dispensa e della baia di carico: quello che ci si
# aspetta di trovare dove si cucina e si mangia per duecento persone, messo dove nessuno passa (contro i muri, negli
# angoli, sui piani di lavoro). Non si prendono e non hanno regole: sono arredo (strumenti/arredi/aggiunte/mensa_cucina.js).
# SCALA: grandezza vera. Pochi triangoli: ogni nodo è una mesh sola (il gioco la fonde in una superficie), le cose
# piccole stanno sotto qualche centinaio di triangoli.
#
# Origini e orientamento (radici separate, tutte esportate nell'origine; il davanti verso -Y):
#   - le cose a terra o su un piano: origine sul piano d'appoggio al centro dell'ingombro, il retro verso +Y;
#   - le cose appese (barra degli utensili, grembiuli): origine sul muro (y = 0) all'altezza della barra o dei ganci,
#     sporgono verso -Y.
#
#   N1_CentroTavola_1     al centro del tavolo della mensa: caraffa d'acqua, portatovaglioli, sale e pepe (lungo X)
#   N1_CentroTavola_2     cestino del pane, olio e aceto nel portaoliera, portatovaglioli
#   N1_StazioneVassoi     tavolo d'acciaio a muro con due pile di vassoi puliti, il portaposate, le colonne di
#                         bicchieri e le caraffe (120 × 40 cm, piano a 85 cm)
#   N1_Differenziata      tre bidoni della raccolta differenziata con il pedale (umido, plastica, carta)
#   N1_Pentolone          pentolone d'acciaio col coperchio, Ø 40 cm (sui fuochi dietro dell'isola)
#   N1_Padella            padella con la frittata e il manico nero, Ø 28 cm
#   N1_BarraUtensili      barra a muro con mestoli, schiumarola, frusta, spatola e due padelle appese (110 cm)
#   N1_Taglieri           portataglieri di legno con quattro taglieri dei colori della cucina
#   N1_Affettatrice       affettatrice rossa con la lama tonda
#   N1_Bilancia           bilancia da cucina con la ciotola
#   N1_Grembiuli          listello con tre ganci e tre grembiuli appesi
#   N1_CarrelloTeglie     carrello portateglie d'acciaio su quattro ruote, con cinque teglie (alto 1,30 m)
#   N1_AngoloVerdure      due cassette impilate (patate e carote), un sacco di patate e un sacco di farina
#   N1_CasseAcqua         dodici confezioni da sei bottiglie, impilate su tre strati
#   N1_ScorteSecche       due cartoni chiusi, un cartone aperto di scatolame e una pila di sacchi di farina
#   N1_AngoloBaia         bidone blu e quattro cassette vuote impilate
import math
import bpy
import comune as C
import c2_banco_distribuzione as C2     # il colore dei vassoi della mensa

NOME = 'N1-mensa-cucina'

C.colori({
    'n1_caraffa':  ('#BFD9E6', 0.30, 0),
    'n1_olio':     ('#C9B53C', 0.40, 0),
    'n1_aceto':    ('#7A2E2A', 0.40, 0),
    'n1_cestino':  ('#9A5B3A', 0.60, 0),
    'n1_umido':    ('#7B5A3E', 0.45, 0),
    'n1_frittata': ('#E8C04E', 0.80, 0),
    'n1_cassetta': ('#3F8F5A', 0.45, 0),
    'n1_patate':   ('#C9A36A', 0.85, 0),
    'n1_film':     ('#C7E0EC', 0.25, 0),
    'n1_lasagna':  ('#D9773F', 0.70, 0),
    'n1_nastro':   ('#B78F55', 0.60, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def B(nome, p0, p1, mat):
    """Parallelepipedo senza smusso (12 triangoli)."""
    return C.box_da(nome, p0, p1, mat, smussa=0)


def Bs(nome, p0, p1, mat, s=0.008):
    """Parallelepipedo con uno smusso a un segmento (le cose morbide o arrotondate)."""
    return C.box_da(nome, p0, p1, mat, smussa=s, seg=1)


def disco(nome, r, z, h, x, y, mat, seg=10, r2=None):
    return C.cil(nome, r, h, (x, y, z + h / 2), mat, seg=seg, r2=r2)


def ruota(o, ang):
    o.rotation_euler.z = ang
    return o


def fondi(nome, parti):
    return C.unisci(nome, parti, (0, 0, 0))


def caraffa(p, nome, x, y, z=0.0):
    """Caraffa di plastica azzurrina col coperchio bianco e il manico (alta 22,5 cm)."""
    p.append(C.tornio(nome, [(0.05, z), (0.057, z + 0.02), (0.06, z + 0.16), (0.052, z + 0.205), (0.0, z + 0.205)],
                      (x, y, 0), 'n1_caraffa', seg=10))
    p.append(disco(nome + '_coperchio', 0.05, z + 0.2, 0.02, x, y, 'plastica_bianca', seg=10))
    p.append(B(nome + '_manico', (x - 0.085, y - 0.008, z + 0.05), (x - 0.074, y + 0.008, z + 0.18), 'plastica_bianca'))
    for zz in (z + 0.05, z + 0.165):
        p.append(B(nome + f'_attacco{zz:.2f}', (x - 0.08, y - 0.008, zz), (x - 0.052, y + 0.008, zz + 0.015), 'plastica_bianca'))


def portatovaglioli(p, nome, x, y, z=0.0):
    """Portatovaglioli d'acciaio con i tovaglioli di carta in piedi (15 × 7 cm)."""
    p.append(B(nome + '_base', (x - 0.075, y - 0.035, z), (x + 0.075, y + 0.035, z + 0.008), 'inox'))
    for s in (-1, 1):
        p.append(B(nome + f'_lastra{s}', (x - 0.07, y + s * 0.031 - 0.002, z), (x + 0.07, y + s * 0.031 + 0.002, z + 0.1), 'inox'))
    p.append(B(nome + '_carta', (x - 0.065, y - 0.0305, z + 0.006), (x + 0.065, y + 0.0305, z + 0.118), 'carta'))


def bidone(p, nome, x, mat_coperchio):
    """Bidone della differenziata: corpo grigio un po' svasato, coperchio colorato, pedale, etichetta (alto 70 cm)."""
    r0, r1, h = 0.17 * math.sqrt(2), 0.19 * math.sqrt(2), 0.66
    corpo = C.cil(nome, r0, h, (x, 0, h / 2), 'plastica_grigia', seg=4, r2=r1)
    corpo.rotation_euler.z = math.pi / 4
    p.append(corpo)
    p.append(B(nome + '_coperchio', (x - 0.2, -0.2, h - 0.004), (x + 0.2, 0.2, h + 0.04), mat_coperchio))
    p.append(B(nome + '_bordo', (x - 0.205, -0.205, h - 0.02), (x + 0.205, -0.19, h + 0.025), mat_coperchio))
    # etichetta sulla faccia davanti (inclinata): affonda 3 mm, sporge 3,5 mm
    zc = 0.42
    yf = -(0.17 + 0.02 * zc / h)
    e = B(nome + '_etichetta', (x - 0.09, yf - 0.0035, zc - 0.07), (x + 0.09, yf + 0.003, zc + 0.07), mat_coperchio)
    p.append(e)
    p.append(B(nome + '_pedale', (x - 0.07, -0.23, 0.02), (x + 0.07, -0.16, 0.045), 'plastica_nera'))


def cassetta(p, nome, x, y, z, mat='n1_cassetta', lx=0.5, ly=0.3, h=0.25, ruota_z=0.0):
    """Cassetta aperta di plastica: fondo e quattro sponde (60 triangoli)."""
    s = 0.012
    a, b = lx / 2, ly / 2
    parti = [B(nome + '_fondo', (-a, -b, 0), (a, b, 0.012), mat),
             B(nome + '_n', (-a, b - s, 0), (a, b, h), mat),
             B(nome + '_s', (-a, -b, 0), (a, -b + s, h), mat),
             B(nome + '_e', (a - s, -b + s, 0), (a, b - s, h), mat),
             B(nome + '_o', (-a, -b + s, 0), (-a + s, b - s, h), mat)]
    for o in parti:
        if ruota_z:
            o.location.rotate(__import__('mathutils').Euler((0, 0, ruota_z)))
            o.rotation_euler.z += ruota_z
        o.location.x += x
        o.location.y += y
        o.location.z += z
    p += parti


def mucchio(p, nome, x, y, z, lx, ly, mat, n=4, r=0.045, seme=0):
    """Il contenuto di una cassetta: un piano e qualche cupola sopra (patate, carote, cipolle)."""
    p.append(B(nome + '_piano', (x - lx / 2, y - ly / 2, z - 0.06), (x + lx / 2, y + ly / 2, z), mat))
    pos = [(-0.32, -0.25), (0.05, 0.22), (0.3, -0.18), (-0.1, -0.05), (0.38, 0.28), (-0.38, 0.3)]
    for i in range(n):
        dx, dy = pos[(i + seme) % len(pos)]
        cx, cy = x + dx * lx * 0.75, y + dy * ly * 0.75
        p.append(C.tornio(f'{nome}_{i}', [(r, z - 0.012), (r * 0.85, z + r * 0.45), (r * 0.45, z + r * 0.8), (0.0, z + r * 0.9)],
                          (cx, cy, 0), mat, seg=6))


# ---------------------------------------------------------------- mensa
def centro_tavola_1():
    p = []
    caraffa(p, 'caraffa', -0.12, 0.0)
    portatovaglioli(p, 'tovaglioli', 0.04, 0.0)
    for nome, x, mat in (('sale', 0.155, 'plastica_bianca'), ('pepe', 0.205, 'plastica_nera')):
        p.append(disco(nome, 0.018, 0.0, 0.07, x, 0.0, mat, seg=8))
        p.append(disco(nome + '_tappo', 0.019, 0.068, 0.018, x, 0.0, 'inox', seg=8, r2=0.012))
    return fondi('N1_CentroTavola_1', p)


def centro_tavola_2():
    p = []
    # cestino del pane: fondo e sponde svasate, tre panini
    a, b, h, s = 0.11, 0.075, 0.065, 0.008
    xc = -0.12
    p.append(B('cestino_fondo', (xc - a + 0.01, -b + 0.01, 0), (xc + a - 0.01, b - 0.01, 0.008), 'n1_cestino'))
    for sx in (-1, 1):
        p.append(B(f'cestino_x{sx}', (xc + sx * a - (s if sx > 0 else 0), -b, 0), (xc + sx * a + (0 if sx > 0 else s), b, h), 'n1_cestino'))
        p.append(B(f'cestino_y{sx}', (xc - a + s, sx * b - (s if sx > 0 else 0), 0), (xc + a - s, sx * b + (0 if sx > 0 else s), h), 'n1_cestino'))
    for i, (dx, dy) in enumerate(((-0.05, -0.02), (0.045, 0.015), (0.0, 0.03))):
        p.append(C.sfera(f'panino{i}', 0.045, (xc + dx, dy, 0.045 + 0.012 * i), 'pane', seg=7, scala=(1.25, 0.95, 0.7)))
    # olio e aceto: due spremibottiglie nel portaoliera d'acciaio
    xo = 0.05
    p.append(B('oliera_base', (xo - 0.035, -0.065, 0), (xo + 0.035, 0.065, 0.008), 'inox'))
    p.append(B('oliera_manico', (xo - 0.005, -0.004, 0.008), (xo + 0.005, 0.004, 0.21), 'inox'))
    p.append(B('oliera_presa', (xo - 0.02, -0.006, 0.19), (xo + 0.02, 0.006, 0.215), 'inox'))
    for nome, y, mat in (('olio', -0.032, 'n1_olio'), ('aceto', 0.032, 'n1_aceto')):
        p.append(C.tornio(nome, [(0.024, 0.008), (0.026, 0.02), (0.026, 0.13), (0.012, 0.155), (0.004, 0.18), (0.0, 0.182)],
                          (xo, y, 0), mat, seg=8))
        p.append(disco(nome + '_tappo', 0.013, 0.135, 0.02, xo, y, 'plastica_bianca', seg=8))
    portatovaglioli(p, 'tovaglioli', 0.19, 0.0)
    return fondi('N1_CentroTavola_2', p)


def stazione_vassoi():
    """Tavolo d'acciaio con quello che si prende prima della fila: vassoi, posate, bicchieri, caraffe."""
    p = []
    L, P, H = 1.2, 0.4, 0.85
    a, b = L / 2, P / 2
    p.append(B('piano', (-a, -b, H - 0.03), (a, b, H), 'inox'))
    p.append(B('alzatina', (-a, b - 0.012, H), (a, b, H + 0.06), 'inox'))
    p.append(B('ripiano', (-a + 0.03, -b + 0.03, 0.17), (a - 0.03, b - 0.03, 0.19), 'inox'))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(B(f'gamba{sx}{sy}', (sx * (a - 0.02) - 0.018, sy * (b - 0.02) - 0.018, 0), (sx * (a - 0.02) + 0.018, sy * (b - 0.02) + 0.018, H - 0.03), 'inox'))
    # pile di vassoi: un blocco a righe e il vassoio di sopra aperto
    def pila(nome, x, y, z, n):
        hp = 0.011 * n
        p.append(B(nome, (x - 0.225, y - 0.165, z), (x + 0.225, y + 0.165, z + hp), 'c2_vassoio'))
        for i in range(1, n, 3):
            p.append(B(f'{nome}_riga{i}', (x - 0.228, y - 0.168, z + 0.011 * i - 0.002), (x + 0.228, y + 0.168, z + 0.011 * i + 0.001), 'acciaio_zincato'))
        s = 0.012
        zz = z + hp
        p.append(B(nome + '_bn', (x - 0.225, y + 0.165 - s, zz - 0.002), (x + 0.225, y + 0.165, zz + 0.016), 'c2_vassoio'))
        p.append(B(nome + '_bs', (x - 0.225, y - 0.165, zz - 0.002), (x + 0.225, y - 0.165 + s, zz + 0.016), 'c2_vassoio'))
        p.append(B(nome + '_be', (x + 0.225 - s, y - 0.165 + s, zz - 0.002), (x + 0.225, y + 0.165 - s, zz + 0.016), 'c2_vassoio'))
        p.append(B(nome + '_bo', (x - 0.225, y - 0.165 + s, zz - 0.002), (x - 0.225 + s, y + 0.165 - s, zz + 0.016), 'c2_vassoio'))
    pila('vassoi', -0.34, -0.01, H, 12)
    pila('vassoi_sotto', -0.3, 0.0, 0.19, 9)
    # portaposate: vaschetta d'acciaio con tre scomparti, i manici che spuntano
    xp = 0.07
    p.append(B('portaposate', (xp - 0.15, -0.07, H), (xp + 0.15, 0.07, H + 0.1), 'inox'))
    for i, (dx, mat) in enumerate(((-0.1, 'plastica_nera'), (0.0, 'plastica_blu'), (0.1, 'plastica_nera'))):
        for k, (ox, oy, rz) in enumerate(((-0.02, -0.02, 0.1), (0.015, 0.0, -0.15), (-0.005, 0.025, 0.25))):
            m = B(f'manici{i}{k}', (xp + dx + ox - 0.006, oy - 0.0035, H + 0.06), (xp + dx + ox + 0.006, oy + 0.0035, H + 0.15), mat)
            m.rotation_euler = (rz * 0.3, rz, 0)
            p.append(m)
    # colonne di bicchieri di plastica capovolti
    for i, x in enumerate((0.3, 0.385)):
        p.append(C.tornio(f'bicchieri{i}', [(0.036, H), (0.036, H + 0.012), (0.031, H + 0.2), (0.0, H + 0.2)], (x, 0.06, 0), 'plastica_bianca', seg=8))
    caraffa(p, 'caraffa1', 0.5, -0.07, H)
    caraffa(p, 'caraffa2', 0.33, -0.1, H)
    return fondi('N1_StazioneVassoi', p)


def differenziata():
    p = []
    for x, mat in ((-0.41, 'n1_umido'), (0.0, 'plastica_gialla'), (0.41, 'plastica_blu')):
        bidone(p, f'bidone{x}', x, mat)
    return fondi('N1_Differenziata', p)


# ---------------------------------------------------------------- cucina
def pentolone():
    p = [C.tornio('corpo', [(0.19, 0.0), (0.2, 0.012), (0.2, 0.33), (0.205, 0.34), (0.0, 0.34)], (0, 0, 0), 'inox', seg=14),
         C.tornio('coperchio', [(0.205, 0.336), (0.19, 0.352), (0.07, 0.368), (0.0, 0.37)], (0, 0, 0), 'inox', seg=14),
         disco('pomolo', 0.025, 0.365, 0.03, 0, 0, 'plastica_nera', seg=8)]
    for s in (-1, 1):
        p.append(B(f'maniglia{s}', (s * 0.195 - 0.02 + s * 0.02, -0.045, 0.27), (s * 0.195 + 0.02 + s * 0.02, 0.045, 0.29), 'inox'))
    return fondi('N1_Pentolone', p)


def padella():
    p = [C.tornio('padella', [(0.0, 0.0), (0.1, 0.0), (0.14, 0.05), (0.132, 0.05), (0.094, 0.007), (0.0, 0.007)], (0, 0, 0), 'ferro_scuro', seg=14),
         disco('frittata', 0.098, 0.005, 0.016, 0, 0, 'n1_frittata', seg=12, r2=0.1)]
    m = B('manico', (-0.012, -0.36, 0.03), (0.012, -0.14, 0.05), 'plastica_nera')
    m.rotation_euler.x = math.radians(-8)
    p.append(m)
    # l'attacco abbraccia il manico (3 mm più largo per parte: niente fianchi sullo stesso piano)
    p.append(B('attacco', (-0.015, -0.16, 0.025), (0.015, -0.125, 0.048), 'ferro_scuro'))
    return fondi('N1_Padella', p)


def barra_utensili():
    """Barra appesa a muro: origine sul muro all'altezza della barra."""
    p = [C.cil('barra', 0.009, 1.16, (0.04, -0.045, 0), 'inox', asse='X', seg=8)]
    for x in (-0.48, 0.56):
        p.append(B(f'staffa{x}', (x - 0.008, -0.05, -0.012), (x + 0.008, 0.0, 0.012), 'inox'))

    def gancio(nome, x):
        p.append(B(nome + '_gancio', (x - 0.004, -0.052, -0.04), (x + 0.004, -0.04, 0.012), 'acciaio_zincato'))

    def mestolo(nome, x, r, lungo):
        gancio(nome, x)
        p.append(B(nome + '_manico', (x - 0.009, -0.05, -0.03 - lungo), (x + 0.009, -0.043, -0.03), 'inox'))
        p.append(C.sfera(nome + '_coppa', r, (x, -0.046 - r * 0.45, -0.03 - lungo - r * 0.8), 'inox', seg=8, scala=(1, 0.55, 1)))

    mestolo('mestolo1', -0.42, 0.05, 0.3)
    mestolo('mestolo2', -0.3, 0.038, 0.26)
    gancio('schiumarola', -0.18)
    p.append(B('schiumarola_manico', (-0.189, -0.05, -0.33), (-0.171, -0.043, -0.03), 'inox'))
    p.append(C.cil('schiumarola_disco', 0.06, 0.006, (-0.18, -0.05, -0.385), 'inox', asse='Y', seg=10))
    gancio('frusta', -0.06)
    p.append(C.cil('frusta_manico', 0.012, 0.13, (-0.06, -0.05, -0.1), 'plastica_nera', seg=6))
    p.append(C.tornio('frusta', [(0.008, -0.165), (0.03, -0.22), (0.036, -0.29), (0.024, -0.34), (0.0, -0.355)], (-0.06, -0.05, 0), 'inox', seg=6))
    gancio('spatola', 0.06)
    p.append(B('spatola_manico', (0.051, -0.05, -0.24), (0.069, -0.043, -0.03), 'plastica_nera'))
    p.append(B('spatola_lama', (0.025, -0.05, -0.36), (0.095, -0.046, -0.24), 'inox'))

    def padella_appesa(nome, x, r, lungo):
        gancio(nome, x)
        zc = -0.035 - lungo - r
        p.append(B(nome + '_manico', (x - 0.012, -0.05, zc + r - 0.01), (x + 0.012, -0.036, -0.035), 'plastica_nera'))
        # la padella appesa col fondo verso il muro (3 mm di distacco) e l'interno verso la stanza
        p.append(C.tornio(nome, [(0.0, 0.0), (r * 0.72, 0.0), (r, 0.05), (r - 0.008, 0.05), (r * 0.68, 0.007), (0.0, 0.007)],
                          (x, -0.003, zc), 'ferro_scuro', seg=12, rot=(math.pi / 2, 0, 0)))

    padella_appesa('padella1', 0.25, 0.14, 0.18)
    padella_appesa('padella2', 0.5, 0.11, 0.2)
    return fondi('N1_BarraUtensili', p)


def taglieri():
    p = [B('portataglieri', (-0.16, -0.09, 0), (0.16, 0.09, 0.035), 'legno_chiaro')]
    for i, (y, h, mat) in enumerate(((-0.055, 0.3, 'plastica_bianca'), (-0.018, 0.34, 'plastica_verde'),
                                     (0.019, 0.37, 'plastica_rossa'), (0.056, 0.4, 'plastica_blu'))):
        p.append(B(f'tagliere{i}', (-0.145, y - 0.007, 0.012), (0.145, y + 0.007, 0.012 + h), mat))
        p.append(B(f'buco{i}', (-0.03, y - 0.0095, h - 0.03), (0.03, y + 0.0095, h - 0.012), 'legno_scuro'))
    return fondi('N1_Taglieri', p)


def affettatrice():
    p = [Bs('base', (-0.2, -0.15, 0), (0.2, 0.15, 0.08), 'rosso_sicurezza', s=0.015),
         Bs('motore', (-0.02, 0.04, 0.07), (0.15, 0.15, 0.3), 'rosso_sicurezza', s=0.02),
         C.cil('copri_lama', 0.135, 0.02, (0.03, 0.03, 0.2), 'inox', asse='Y', seg=16),
         C.cil('lama', 0.125, 0.008, (0.03, 0.016, 0.2), 'acciaio_anello', asse='Y', seg=16),
         C.cil('pomello', 0.028, 0.03, (0.03, 0.003, 0.2), 'plastica_nera', asse='Y', seg=8),
         B('carrello', (-0.19, -0.14, 0.085), (0.0, -0.03, 0.1), 'inox'),
         B('spingitore', (-0.17, -0.135, 0.1), (-0.15, -0.035, 0.17), 'inox'),
         C.cil('impugnatura', 0.012, 0.06, (-0.16, -0.085, 0.2), 'plastica_nera', seg=6),
         B('piatto', (-0.19, -0.145, 0.08), (0.19, 0.15, 0.086), 'inox')]
    return fondi('N1_Affettatrice', p)


def bilancia():
    p = [Bs('base', (-0.11, -0.09, 0), (0.11, 0.09, 0.06), 'plastica_bianca', s=0.01),
         B('display', (-0.06, -0.0935, 0.018), (0.06, -0.087, 0.045), 'schermo'),
         disco('piatto', 0.085, 0.058, 0.008, 0, 0.01, 'inox', seg=12),
         C.tornio('ciotola', [(0.05, 0.066), (0.085, 0.085), (0.1, 0.13), (0.093, 0.13), (0.045, 0.072), (0.0, 0.072)], (0, 0.01, 0), 'inox', seg=12)]
    return fondi('N1_Bilancia', p)


def grembiuli():
    """Listello coi ganci e i grembiuli appesi: origine sul muro all'altezza dei ganci."""
    p = [B('listello', (-0.36, -0.022, -0.035), (0.36, 0.0, 0.035), 'legno_chiaro')]
    for i, (x, y0, mat) in enumerate(((-0.25, -0.024, 'lenzuolo'), (0.0, -0.04, 'stoffa_blu'), (0.25, -0.024, 'lenzuolo'))):
        p.append(B(f'gancio{i}', (x - 0.006, -0.06 if i == 1 else -0.045, -0.006), (x + 0.006, -0.02, 0.012), 'inox'))
        t = 0.012
        # pettorina, gonna e il laccio del collo
        p.append(B(f'pettorina{i}', (x - 0.12, y0 - t, -0.42), (x + 0.12, y0, -0.13), mat))
        p.append(B(f'gonna{i}', (x - 0.22, y0 - t - 0.003, -0.98), (x + 0.22, y0 - 0.003, -0.4), mat))
        p.append(B(f'tasca{i}', (x - 0.12, y0 - t - 0.0065, -0.7), (x + 0.12, y0 - t - 0.002, -0.56), mat))
        for s in (-1, 1):
            c = B(f'laccio{i}{s}', (x - 0.006, y0 - 0.008, -0.14), (x + 0.006, y0 - 0.002, 0.0), mat)
            c.rotation_euler.y = s * 0.55
            c.location.x += s * 0.04
            p.append(c)
            p.append(B(f'cintura{i}{s}', (x + s * 0.2 - 0.008, y0 - t - 0.006, -0.62), (x + s * 0.2 + 0.008, y0 - t - 0.0035, -0.41), mat))
    return fondi('N1_Grembiuli', p)


def carrello_teglie():
    p = []
    a, b, H = 0.2, 0.28, 1.3
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(B(f'montante{sx}{sy}', (sx * a - 0.013, sy * b - 0.013, 0.1), (sx * a + 0.013, sy * b + 0.013, H), 'inox'))
            p.append(C.cil(f'ruota{sx}{sy}', 0.045, 0.03, (sx * (a - 0.02), sy * (b - 0.04), 0.045), 'gomma_nera', asse='X', seg=8))
            p.append(B(f'forcella{sx}{sy}', (sx * (a - 0.02) - 0.022, sy * (b - 0.04) - 0.02, 0.07), (sx * (a - 0.02) + 0.022, sy * (b - 0.04) + 0.02, 0.1), 'acciaio_zincato'))
    for z in (0.1, H - 0.025):
        for sx in (-1, 1):
            p.append(B(f'traverso{z}{sx}', (sx * a - 0.013, -b, z), (sx * a + 0.013, b, z + 0.025), 'inox'))
        for sy in (-1, 1):
            p.append(B(f'trasverso{z}{sy}', (-a, sy * b - 0.013, z), (a, sy * b + 0.013, z + 0.025), 'inox'))
    livelli = [0.25 + 0.16 * k for k in range(7)]
    for k, z in enumerate(livelli):
        for sx in (-1, 1):
            p.append(B(f'guida{k}{sx}', (sx * (a - 0.035) - 0.012, -b + 0.013, z - 0.012), (sx * (a - 0.013), b - 0.013, z), 'acciaio_zincato'))
    for k, cibo in ((0, None), (1, 'n1_lasagna'), (3, 'n1_lasagna'), (4, 'cibo'), (6, None)):
        z = livelli[k]
        p.append(B(f'teglia{k}', (-0.163, -0.265, z), (0.163, 0.265, z + 0.065), 'inox'))
        if cibo:
            p.append(B(f'cibo{k}', (-0.15, -0.252, z + 0.03), (0.15, 0.252, z + 0.0685), cibo))
    return fondi('N1_CarrelloTeglie', p)


def angolo_verdure():
    p = []
    # due cassette impilate: sotto le carote (si vedono dai lati aperti? no: solo sopra), sopra le patate
    cassetta(p, 'cassetta_sotto', -0.35, 0.0, 0.0)
    cassetta(p, 'cassetta_sopra', -0.35, 0.0, 0.25)
    mucchio(p, 'patate', -0.35, 0.0, 0.47, 0.47, 0.27, 'n1_patate', n=5, r=0.045)
    p.append(B('carote', (-0.585, -0.135, 0.17), (-0.115, 0.135, 0.23), 'arancio'))
    # sacco di patate (juta) e sacco di farina (carta), in piedi
    p.append(C.tornio('sacco_patate', [(0.15, 0.0), (0.18, 0.05), (0.175, 0.36), (0.12, 0.47), (0.05, 0.52), (0.0, 0.53)],
                      (0.12, 0.0, 0), 'tela_grezza', seg=8))
    p[-1].scale = (1.0, 0.8, 1.0)
    p.append(C.cil('legaccio', 0.035, 0.05, (0.12, 0.0, 0.53), 'tela_grezza', seg=6, r2=0.06))
    p.append(Bs('sacco_farina', (0.36, -0.12, 0.0), (0.6, 0.12, 0.6), 'carta', s=0.03))
    p.append(B('farina_fascia', (0.355, -0.1255, 0.32), (0.605, 0.1255, 0.42), 'rosso_etichetta'))
    p.append(Bs('farina_piega', (0.37, -0.1, 0.6), (0.59, 0.1, 0.64), 'carta', s=0.015))
    return fondi('N1_AngoloVerdure', p)


def casse_acqua():
    p = []
    lx, ly, lz = 0.27, 0.18, 0.32
    for i in range(2):
        for j in range(2):
            for k in range(3):
                x0, y0, z0 = -lx + i * lx, -ly + j * ly, k * lz
                nome = f'cassa{i}{j}{k}'
                p.append(B(nome, (x0 + 0.003, y0 + 0.003, z0), (x0 + lx - 0.003, y0 + ly - 0.003, z0 + lz - 0.002), 'n1_film'))
                p.append(B(nome + '_etichetta', (x0, y0, z0 + 0.12), (x0 + lx, y0 + ly, z0 + 0.2), 'plastica_blu'))
                if k == 2:
                    p.append(B(nome + '_maniglia', (x0 + lx / 2 - 0.05, y0 + ly / 2 - 0.012, z0 + lz - 0.004), (x0 + lx / 2 + 0.05, y0 + ly / 2 + 0.012, z0 + lz + 0.004), 'plastica_bianca'))
                    for cx in (-1, 0, 1):
                        p.append(B(nome + f'_tappi{cx}', (x0 + lx / 2 + cx * 0.09 - 0.017, y0 + 0.02, z0 + lz - 0.006), (x0 + lx / 2 + cx * 0.09 + 0.017, y0 + 0.04, z0 + lz + 0.006), 'plastica_blu'))
    return fondi('N1_CasseAcqua', p)


def scorte_secche():
    p = []
    # due cartoni chiusi impilati, col nastro
    for k, (x, z, lx, ly, lz) in enumerate(((-0.45, 0.0, 0.4, 0.32, 0.3), (-0.47, 0.3, 0.36, 0.3, 0.26))):
        p.append(B(f'cartone{k}', (x - lx / 2, -ly / 2, z), (x + lx / 2, ly / 2, z + lz - 0.002), 'cartone'))
        p.append(B(f'nastro{k}', (x - 0.03, -ly / 2 - 0.003, z + lz - 0.06), (x + 0.03, ly / 2 + 0.003, z + lz + 0.0005), 'n1_nastro'))
        p.append(B(f'scritta{k}', (x - 0.1, -ly / 2 - 0.0035, z + 0.08), (x + 0.1, -ly / 2 + 0.002, z + 0.15), 'carta'))
    # cartone aperto con le scatolette
    xa = 0.0
    p.append(B('cartone_aperto', (xa - 0.2, -0.15, 0), (xa + 0.2, 0.15, 0.22), 'cartone'))
    for s in (-1, 1):
        f = B(f'falda{s}', (xa - 0.2, -0.004, 0), (xa + 0.2, 0.004, 0.13), 'cartone')
        f.rotation_euler.x = s * math.radians(35)
        f.location = (xa, s * 0.19, 0.25)
        p.append(f)
    for i in range(3):
        for j in range(2):
            x, y = xa - 0.12 + i * 0.12, -0.065 + j * 0.13
            p.append(disco(f'scatoletta{i}{j}', 0.05, 0.14, 0.12, x, y, 'inox', seg=8))
            p.append(disco(f'scatoletta_et{i}{j}', 0.0515, 0.165, 0.07, x, y, 'rosso_etichetta' if (i + j) % 2 else 'plastica_verde', seg=8))
    # pila di sacchi di farina sdraiati
    for k in range(4):
        x = 0.52 + (0.012 if k % 2 else -0.01)
        p.append(Bs(f'sacco{k}', (x - 0.26, -0.18, k * 0.13), (x + 0.26, 0.18, k * 0.13 + 0.13), 'carta', s=0.03))
        p.append(B(f'sacco_fascia{k}', (x - 0.06, -0.181 - 0.003, k * 0.13 + 0.025), (x + 0.06, 0.181 + 0.003, k * 0.13 + 0.105), 'rosso_etichetta'))
    return fondi('N1_ScorteSecche', p)


def angolo_baia():
    p = []
    # bidone blu di plastica coi tappi
    xb = -0.33
    p.append(C.tornio('bidone', [(0.26, 0.0), (0.285, 0.03), (0.29, 0.2), (0.28, 0.25), (0.29, 0.3), (0.29, 0.62), (0.28, 0.67),
                                 (0.29, 0.72), (0.29, 0.88), (0.27, 0.92), (0.0, 0.92)], (xb, 0, 0), 'plastica_blu', seg=12))
    for dx in (-0.14, 0.12):
        p.append(disco(f'tappo{dx}', 0.035, 0.915, 0.022, xb + dx, 0.05, 'plastica_blu', seg=8))
    # quattro cassette vuote impilate (una storta)
    for k in range(4):
        cassetta(p, f'vuota{k}', 0.31 + (0.015 if k == 2 else 0.0), 0.0, k * 0.24, mat='plastica_grigia', lx=0.6, ly=0.4, h=0.24,
                 ruota_z=0.04 if k == 2 else 0.0)
    return fondi('N1_AngoloBaia', p)


# ---------------------------------------------------------------- costruzione
def costruisci(contorno=True):
    C.collezione('N1 Mensa e cucina')
    mensa = [centro_tavola_1(), centro_tavola_2(), stazione_vassoi(), differenziata()]
    cucina = [pentolone(), padella(), barra_utensili(), taglieri(), affettatrice(), bilancia(), grembiuli(), carrello_teglie()]
    scorte = [angolo_verdure(), casse_acqua(), scorte_secche(), angolo_baia()]
    radici = mensa + cucina + scorte

    def posa():
        for fila, y in ((mensa, 1.6), (cucina, 0.0), (scorte, -1.6)):
            C.in_fila(fila, spazio=0.25, y=y)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=20, quota=32, lente=50, posa=posa, inquadra=radici, margine=0.95, lato=(1800, 1300))],
    }
