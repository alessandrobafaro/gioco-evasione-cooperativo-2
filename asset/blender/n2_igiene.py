# N2 · Gli oggetti del mestiere delle docce e del ripostiglio delle pulizie: accappatoi ai ganci, ciabatte, tappetini
# davanti alle docce, la mensola di saponi e flaconi; il portascope a muro e la mensola dei detersivi con gli stracci.
# Non si prendono e non hanno regole: sono arredo (strumenti/arredi/aggiunte/igiene.js).
# SCALA: grandezza vera. Pochi triangoli: ogni nodo è una mesh sola.
#
# Origini e orientamento (il davanti verso -Y):
#   - a terra (ciabatte, tappetino): origine a terra al centro dell'ingombro;
#   - appesi (accappatoi, mensole, portascope): origine sul muro (y = 0) all'altezza dei ganci o del ripiano.
#
#   N2_Accappatoi        listello con tre ganci e tre accappatoi appesi (110 cm di stoffa sotto i ganci)
#   N2_Ciabatte          tre paia di ciabatte di gomma
#   N2_Tappetino         tappetino di gomma della doccia (55 × 38 cm, alto 1,2 cm)
#   N2_MensolaSaponi     mensola di plastica con flaconi di bagnoschiuma e shampoo e due saponette (origine al ripiano)
#   N2_Portascope        listello con le pinze: due scope, il mocio a frange e la paletta appesi, la testa in basso
#   N2_MensolaPulizie    mensola di metallo con spruzzini, taniche di detersivo, stracci piegati e guanti
import math
import bpy
import comune as C

NOME = 'N2-igiene'

C.colori({
    'n2_spugna':   ('#9FCBE0', 0.95, 0),
    'n2_frange':   ('#E4DFD2', 0.95, 0),
    'n2_straccio': ('#E8C35A', 0.95, 0),
    'n2_guanti':   ('#F0C33C', 0.50, 0),
    'n2_rosa':     ('#E39AA6', 0.45, 0),
})


def B(nome, p0, p1, mat):
    return C.box_da(nome, p0, p1, mat, smussa=0)


def Bs(nome, p0, p1, mat, s=0.008):
    return C.box_da(nome, p0, p1, mat, smussa=s, seg=1)


def disco(nome, r, z, h, x, y, mat, seg=10, r2=None):
    return C.cil(nome, r, h, (x, y, z + h / 2), mat, seg=seg, r2=r2)


def fondi(nome, parti):
    return C.unisci(nome, parti, (0, 0, 0))


def flacone(p, nome, x, y, z, r, h, mat, tappo='plastica_bianca', seg=6):
    p.append(C.tornio(nome, [(r * 0.9, z), (r, z + 0.01), (r, z + h * 0.78), (r * 0.55, z + h * 0.92), (r * 0.55, z + h), (0.0, z + h)],
                      (x, y, 0), mat, seg=seg))
    p.append(disco(nome + '_tappo', r * 0.6, z + h - 0.004, 0.025, x, y, tappo, seg=seg))


# ---------------------------------------------------------------- docce
def accappatoi():
    p = [B('listello', (-0.52, -0.022, -0.035), (0.52, 0.0, 0.035), 'legno_chiaro')]
    for i, (x, mat) in enumerate(((-0.34, 'stoffa_blu'), (0.0, 'lenzuolo'), (0.34, 'n2_spugna'))):
        p.append(B(f'gancio{i}', (x - 0.007, -0.075, -0.008), (x + 0.007, -0.02, 0.012), 'inox'))
        # l'accappatoio appeso per il laccio: spalle strette in alto, si allarga verso il fondo
        y0 = -0.03
        top = C.cil(f'spalle{i}', 0.05, 0.36, (x, y0 - 0.06, -0.24), mat, seg=6, r2=0.03)
        top.scale = (2.6, 1.0, 1.0)
        p.append(top)
        corpo = C.cil(f'corpo{i}', 0.07, 0.78, (x, y0 - 0.07, -0.79), mat, seg=6, r2=0.05)
        corpo.scale = (2.4, 1.0, 1.0)       # largo meno di 0,34 m: i tre non si toccano
        p.append(corpo)
        # la cintura sulla faccia davanti (a quella quota sta a y ≈ -0.147): affonda 6 mm, sporge 6 mm
        p.append(B(f'cintura{i}', (x - 0.14, -0.153, -0.6), (x + 0.14, -0.141, -0.56), mat))
        for s in (-1, 1):
            p.append(B(f'cintura_capo{i}{s}', (x + s * 0.09 - 0.018, -0.158, -0.86), (x + s * 0.09 + 0.018, -0.146, -0.58), mat))
        p.append(B(f'laccio{i}', (x - 0.0035, -0.06, -0.08), (x + 0.0035, -0.05, 0.0), mat))   # dentro il gancio
    return fondi('N2_Accappatoi', p)


def ciabatte():
    p = []
    for k, (x, y, rz, mat) in enumerate(((-0.24, 0.02, 0.15, 'plastica_blu'), (0.02, -0.04, -0.1, 'plastica_nera'),
                                        (0.27, 0.05, 0.3, 'plastica_blu'))):
        for s in (-1, 1):
            parti = [Bs(f'suola{k}{s}', (-0.045, -0.13, 0), (0.045, 0.13, 0.022), mat, s=0.012),
                     Bs(f'fascia{k}{s}', (-0.05, -0.08, 0.018), (0.05, -0.02, 0.045), mat, s=0.01)]
            for o in parti:
                o.location.rotate(__import__('mathutils').Euler((0, 0, rz)))
                o.rotation_euler.z += rz
                o.location.x += x + s * 0.055
                o.location.y += y + (0.02 if s > 0 else 0.0)
            p += parti
    return fondi('N2_Ciabatte', p)


def tappetino():
    p = [Bs('tappetino', (-0.275, -0.19, 0), (0.275, 0.19, 0.012), 'plastica_verde', s=0.006)]
    for i in range(4):
        y = -0.12 + i * 0.08
        p.append(B(f'riga{i}', (-0.23, y - 0.01, 0.009), (0.23, y + 0.01, 0.0155), 'plastica_verde'))
    return fondi('N2_Tappetino', p)


def mensola_saponi():
    """Mensola appesa: origine sul muro all'altezza del ripiano."""
    p = [B('ripiano', (-0.3, -0.13, -0.02), (0.3, 0.0, 0.0), 'plastica_bianca'),
         B('bordino', (-0.3, -0.13, 0.0), (0.3, -0.118, 0.025), 'plastica_bianca')]
    for s in (-1, 1):
        p.append(B(f'staffa{s}', (s * 0.24 - 0.01, -0.1, -0.09), (s * 0.24 + 0.01, 0.0, -0.02), 'plastica_bianca'))
    for i, (x, r, h, mat, tappo) in enumerate(((-0.22, 0.032, 0.21, 'plastica_blu', 'plastica_bianca'),
                                               (-0.14, 0.03, 0.19, 'plastica_bianca', 'plastica_blu'),
                                               (-0.065, 0.028, 0.17, 'plastica_verde', 'plastica_bianca'),
                                               (0.02, 0.033, 0.22, 'n2_rosa', 'plastica_bianca'),
                                               (0.1, 0.03, 0.18, 'plastica_arancio', 'plastica_bianca'))):
        flacone(p, f'flacone{i}', x, -0.06, 0.0, r, h, mat, tappo)
    for i, (x, mat) in enumerate(((0.19, 'bianco_smalto'), (0.255, 'n2_rosa'))):
        p.append(Bs(f'saponetta{i}', (x - 0.03, -0.085, 0.0), (x + 0.03, -0.04, 0.025), mat, s=0.008))
    return fondi('N2_MensolaSaponi', p)


# ---------------------------------------------------------------- ripostiglio delle pulizie
def portascope():
    """Listello con le pinze: origine sul muro all'altezza delle pinze; gli attrezzi pendono con la testa in basso."""
    p = [B('listello', (-0.36, -0.02, -0.03), (0.36, 0.0, 0.03), 'plastica_grigia')]
    zt = -1.12                                  # quota della testa (sotto le pinze)

    def pinza(nome, x):
        p.append(B(nome + '_pinza', (x - 0.025, -0.05, -0.025), (x + 0.025, -0.02, 0.025), 'plastica_gialla'))

    def manico(nome, x, z0, mat='plastica_blu', z1=zt):
        pinza(nome, x)
        p.append(C.cil(nome + '_manico', 0.012, z0 - z1 - 0.02, (x, -0.035, (z0 + z1) / 2 + 0.01), mat, seg=6))

    # lo spazzolone (verde) ha il manico più corto: la testa sta sopra quella della scopa, non accanto sullo stesso piano
    for nome, x, mat, dz in (('scopa1', -0.27, 'plastica_rossa', 0.0), ('scopa2', -0.1, 'plastica_verde', 0.15)):
        z1 = zt + dz
        manico(nome, x, 0.12, z1=z1)
        p.append(B(nome + '_testa', (x - 0.14, -0.065, z1 - 0.06), (x + 0.14, -0.005, z1), mat))
        p.append(B(nome + '_setole', (x - 0.135, -0.06, z1 - 0.12), (x + 0.135, -0.01, z1 - 0.055), 'cemento_scuro'))
    manico('mocio', 0.08, 0.12, 'plastica_gialla')
    # le frange stanno davanti al muro (7 mm di distacco)
    p.append(C.tornio('mocio_frange', [(0.03, zt + 0.02), (0.055, zt - 0.02), (0.068, zt - 0.2), (0.05, zt - 0.26), (0.0, zt - 0.27)],
                      (0.08, -0.075, 0), 'n2_frange', seg=8))
    p.append(disco('mocio_ghiera', 0.032, zt - 0.02, 0.05, 0.08, -0.075, 'plastica_gialla', seg=8))
    # la paletta appesa al gancio per il buco del manico
    xp = 0.25
    p.append(B('paletta_gancio', (xp - 0.004, -0.045, -0.04), (xp + 0.004, -0.02, 0.01), 'acciaio_zincato'))
    p.append(B('paletta_manico', (xp - 0.015, -0.034, -0.32), (xp + 0.015, -0.022, -0.03), 'plastica_rossa'))
    p.append(B('paletta', (xp - 0.13, -0.036, -0.6), (xp + 0.13, -0.024, -0.31), 'plastica_rossa'))
    p.append(B('paletta_bordo', (xp - 0.13, -0.075, -0.6), (xp + 0.13, -0.024, -0.58), 'plastica_rossa'))
    return fondi('N2_Portascope', p)


def mensola_pulizie():
    """Mensola di metallo: origine sul muro all'altezza del ripiano."""
    p = [B('ripiano', (-0.4, -0.25, -0.025), (0.4, 0.0, 0.0), 'grigio_armadio'),
         B('bordo', (-0.4, -0.25, -0.05), (0.4, -0.235, 0.0), 'grigio_armadio')]
    for s in (-1, 1):
        sq = B(f'squadra{s}', (s * 0.34 - 0.012, -0.2, -0.22), (s * 0.34 + 0.012, 0.0, -0.025), 'grigio_armadio')
        p.append(sq)
    # due taniche di detersivo
    for i, (x, mat) in enumerate(((-0.3, 'plastica_blu'), (-0.17, 'plastica_gialla'))):
        p.append(Bs(f'tanica{i}', (x - 0.055, -0.21, 0.0), (x + 0.055, -0.05, 0.26), mat, s=0.015))
        p.append(disco(f'tanica_tappo{i}', 0.022, 0.255, 0.03, x + 0.025, -0.17, 'plastica_bianca', seg=8))
        p.append(B(f'tanica_manico{i}', (x - 0.035, -0.1, 0.24), (x - 0.01, -0.06, 0.29), mat))
    # tre spruzzini
    for i, (x, mat) in enumerate(((-0.05, 'plastica_verde'), (0.03, 'azzurro'), (0.11, 'n2_rosa'))):
        flacone(p, f'spruzzino{i}', x, -0.14, 0.0, 0.032, 0.2, mat, 'plastica_bianca')
        p.append(B(f'spruzzino_testa{i}', (x - 0.012, -0.175, 0.205), (x + 0.012, -0.13, 0.245), 'plastica_bianca'))
        p.append(B(f'spruzzino_grilletto{i}', (x - 0.006, -0.172, 0.17), (x + 0.006, -0.162, 0.21), 'plastica_bianca'))
    # stracci piegati e guanti
    for k, (mat, dx) in enumerate((('n2_straccio', 0.0), ('azzurro', 0.01), ('n2_straccio', -0.008), ('stoffa_grigia', 0.004))):
        p.append(Bs(f'straccio{k}', (0.2 + dx, -0.2, k * 0.026), (0.36 + dx, -0.06, k * 0.026 + 0.026), mat, s=0.008))
    p.append(Bs('guanti', (0.2, -0.235, 0.104), (0.33, -0.165, 0.118), 'n2_guanti', s=0.005))
    return fondi('N2_MensolaPulizie', p)


def costruisci(contorno=True):
    C.collezione('N2 Igiene')
    radici = [accappatoi(), ciabatte(), tappetino(), mensola_saponi(), portascope(), mensola_pulizie()]

    def posa():
        C.in_fila(radici, spazio=0.25, y=0.0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=10, quota=20, lente=50, posa=posa, inquadra=radici, margine=0.95, lato=(1800, 1000))],
    }
