# A17 · Lucernario apribile sul tetto: cordolo in cemento con la scossalina, coperchio vetrato incernierato.
# Due misure, prese dalle piante dei tetti (luce netta del foro):
#   piccolo 3,00 × 2,00 m: i due lucernari della mensa; va bene anche per le campate del lucernario della sala comune
#   grande  4,00 × 3,00 m: la baia di carico (sotto c'è il tetto del furgone), con due ante che si aprono a libro.
# Il cordolo sporge 32 cm sopra il tetto e scende 40 cm sotto (lo spessore del solaio: è il bordo del foro).
# Il piccolo ha il lucchetto sul davanti: si apre con la chiave o tagliando l'arco del lucchetto.
#
# Oggetti per il gioco (origine dei cordoli sul piano del tetto, al centro del foro; davanti verso -Y):
#   A17_LucernarioPiccolo   cordolo 3,30 × 2,30
#     A17_CoperchioPiccolo  figlio; perno sull'asse delle cerniere (lato +Y, y = +1,19, z = +0,355).
#                           Si apre ruotando su X da 0 a -110° (il bordo davanti si alza).
#   A17_LucernarioGrande    cordolo 4,30 × 3,30
#     A17_AntaDietro        figlio; perno sulle cerniere del lato +Y (y = +1,69, z = +0,355); si apre su X da 0 a -110°
#     A17_AntaDavanti       figlio; perno sulle cerniere del lato -Y (y = -1,69, z = +0,355); si apre su X da 0 a +110°
import math
import comune as C

NOME = 'A17-lucernario'
SC = 0.15                    # spessore del cordolo
HC = 0.32                    # altezza del cordolo sopra il tetto
GIU = 0.40                   # quanto scende sotto il tetto
ZC = HC + 0.035              # asse delle cerniere


def _cordolo(nome, lx, ly, cerniere, lucchetto):
    """Cordolo attorno al foro lx × ly; cerniere = lista di (y_asse, verso) per le metà fisse delle cerniere."""
    p = []
    ax, ay = lx / 2, ly / 2
    for nome_l, a, b in (('n', (-ax - SC, ay), (ax + SC, ay + SC)), ('s', (-ax - SC, -ay - SC), (ax + SC, -ay)),
                         ('e', (ax, -ay), (ax + SC, ay)), ('w', (-ax - SC, -ay), (-ax, ay))):
        p.append(C.box_da(f'cordolo_{nome_l}', (a[0], a[1], -GIU), (b[0], b[1], HC), 'cemento', smussa=0.012))
    # scossalina in lamiera sopra e guaina scura alla base, fuori
    e = 0.025
    for nome_l, a, b in (('n', (-ax - SC - e, ay - e), (ax + SC + e, ay + SC + e)), ('s', (-ax - SC - e, -ay - SC - e), (ax + SC + e, -ay + e)),
                         ('e', (ax - e, -ay + e), (ax + SC + e, ay - e)), ('w', (-ax - SC - e, -ay + e), (-ax + e, ay - e))):
        p.append(C.box_da(f'scossalina_{nome_l}', (a[0], a[1], HC - 0.01), (b[0], b[1], HC + 0.012), 'acciaio_zincato', smussa=0.005))
    g = 0.012
    p.append(C.box_da('guaina_n', (-ax - SC - g, ay + SC - 0.01, 0), (ax + SC + g, ay + SC + g, 0.12), 'asfalto', smussa=0.004))
    p.append(C.box_da('guaina_s', (-ax - SC - g, -ay - SC - g, 0), (ax + SC + g, -ay - SC + 0.01, 0.12), 'asfalto', smussa=0.004))
    p.append(C.box_da('guaina_e', (ax + SC - 0.01, -ay - SC, 0), (ax + SC + g, ay + SC, 0.12), 'asfalto', smussa=0.004))
    p.append(C.box_da('guaina_w', (-ax - SC - g, -ay - SC, 0), (-ax - SC + 0.01, ay + SC, 0.12), 'asfalto', smussa=0.004))
    # metà fisse delle cerniere, con l'aletta avvitata sul fianco del cordolo
    for yh, v in cerniere:
        for x in (-ax * 0.7, 0, ax * 0.7):
            for dx in (-0.075, 0.075):
                p.append(C.cil(f'cern{yh}{x}{dx}', 0.024, 0.05, (x + dx, yh, ZC), 'ferro_scuro', asse='X', smussa=0.004))
                p.append(C.box_da(f'aletta{yh}{x}{dx}', (x + dx - 0.025, min(yh, yh + v * 0.04), ZC - 0.12), (x + dx + 0.025, max(yh, yh + v * 0.04), ZC), 'ferro_scuro', smussa=0.004))
    if lucchetto:
        # occhiello sul cordolo davanti e lucchetto appeso
        y = -ay - SC - 0.03
        p.append(C.box_da('piastra_occhiello', (-0.05, y, HC - 0.16), (0.05, y + 0.03, HC - 0.02), 'ferro_scuro', smussa=0.004))
        p.append(C.toro('occhiello', 0.026, 0.008, (0, y - 0.006, HC - 0.035), 'ferro_medio', rot=(0, math.pi / 2, 0), seg=12))
        p.append(C.toro('arco', 0.022, 0.0075, (0, y - 0.03, HC - 0.07), 'acciaio_anello', rot=(math.pi / 2, 0, 0), seg=14))
        p.append(C.box('lucchetto', (0.07, 0.03, 0.065), (0, y - 0.03, HC - 0.115), 'ottone', smussa=0.012, seg=3))
        p.append(C.cil('toppa', 0.007, 0.004, (0, y - 0.046, HC - 0.125), 'inchiostro', asse='Y'))
    return C.unisci(nome, p)


def _anta(nome, x0, x1, y0, y1, perno, cerniera, maniglia, xs, chiusura=False):
    """Coperchio vetrato: telaio, vetro, traversi, metà mobili delle cerniere. cerniera: lato ('n' o 's')."""
    p = []
    z0, z1 = HC + 0.012, HC + 0.075
    t = 0.07
    for nome_l, a, b in (('a', (x0, y0), (x1, y0 + t)), ('b', (x0, y1 - t), (x1, y1)), ('c', (x0, y0 + t), (x0 + t, y1 - t)), ('d', (x1 - t, y0 + t), (x1, y1 - t))):
        p.append(C.box_da(f'telaio_{nome_l}', (a[0], a[1], z0), (b[0], b[1], z1), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('vetro', (x0 + t - 0.01, y0 + t - 0.01, z1 - 0.035), (x1 - t + 0.01, y1 - t + 0.01, z1 - 0.02), 'vetro', smussa=0))
    n = max(2, round((x1 - x0) / 0.8))
    for i in range(1, n):
        x = x0 + i * (x1 - x0) / n
        p.append(C.box_da(f'traverso{i}', (x - 0.025, y0 + t, z0 + 0.02), (x + 0.025, y1 - t, z1), 'ferro_scuro', smussa=0.008))
    # metà mobili delle cerniere
    yh = perno[1]
    for x in xs:
        p.append(C.cil(f'cern{x}', 0.024, 0.09, (x, yh, ZC), 'ferro_scuro', asse='X', smussa=0.004))
        yb = y1 - 0.12 if cerniera == 'n' else y0 + 0.12
        p.append(C.box_da(f'bandella{x}', (x - 0.03, min(yh, yb), z1 - 0.005), (x + 0.03, max(yh, yb), z1 + 0.008), 'ferro_scuro', smussa=0.004))
    # maniglia sul lato libero
    ym = maniglia
    xm = (x0 + x1) / 2 + (0.35 if chiusura else 0)
    for dx in (-0.12, 0.12):
        p.append(C.cil(f'ritto{dx}', 0.012, 0.06, (xm + dx, ym, z1 + 0.03), 'ferro_medio'))
    p.append(C.cil('presa', 0.016, 0.28, (xm, ym, z1 + 0.06), 'ferro_medio', asse='X'))
    if chiusura:
        # bandella del lucchetto che scende davanti al cordolo, con la feritoia per l'occhiello
        p.append(C.box_da('fermo', (-0.045, y0 - 0.02, HC - 0.07), (0.045, y0, z1 + 0.006), 'ferro_scuro', smussa=0.004))
        p.append(C.box_da('fermo_piega', (-0.045, y0 - 0.02, z1 - 0.012), (0.045, y0 + 0.1, z1 + 0.006), 'ferro_scuro', smussa=0.004))
    return C.unisci(nome, p, perno)


def costruisci(contorno=True):
    C.collezione('A17 Lucernario')
    m = 0.03                 # il coperchio sborda di 3 cm dal cordolo
    # piccolo: un coperchio, cerniere dietro
    lx, ly = 3.0, 2.0
    ax, ay = lx / 2 + SC, ly / 2 + SC
    yh = ay + 0.04
    picc = _cordolo('A17_LucernarioPiccolo', lx, ly, [(yh, -1)], lucchetto=True)
    xs = [-0.7 * lx / 2, 0, 0.7 * lx / 2]
    cop = _anta('A17_CoperchioPiccolo', -ax - m, ax + m, -ay - m, ay + m, (0, yh, ZC), 'n', -ay + 0.035, xs, chiusura=True)
    C.figlio(cop, picc)
    # grande: due ante, cerniere davanti e dietro
    lx, ly = 4.0, 3.0
    bx, by = lx / 2 + SC, ly / 2 + SC
    yh2 = by + 0.04
    grande = _cordolo('A17_LucernarioGrande', lx, ly, [(yh2, -1), (-yh2, 1)], lucchetto=False)
    xs = [-0.7 * lx / 2, 0, 0.7 * lx / 2]
    dietro = _anta('A17_AntaDietro', -bx - m, bx + m, 0.004, by + m, (0, yh2, ZC), 'n', 0.08, xs)
    davanti = _anta('A17_AntaDavanti', -bx - m, bx + m, -by - m, -0.004, (0, -yh2, ZC), 's', -0.08, xs)
    C.figlio(dietro, grande)
    C.figlio(davanti, grande)

    cont = []
    Q = 1.0
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        # un pezzo di tetto alzato di un metro (sotto lo zero l'anteprima non mostra niente), con i due fori
        tetto = C.box_da('tetto', (-5.6, -2.3, 0), (5.0, 2.6, Q), 'pavimento', smussa=0.02)
        C.buca(tetto, 'foro1', (3.0, 2.0, 3.0), (-3.2, 0, Q))
        C.buca(tetto, 'foro2', (4.0, 3.0, 3.0), (2.3, 0, Q))
        cont.append(tetto)
        # il buio della stanza sotto, visto dal vetro
        cont.append(C.box_da('buio1', (-4.7, -1.0, 0.05), (-1.7, 1.0, 0.1), 'lente', smussa=0))
        cont.append(C.box_da('buio2', (0.3, -1.5, 0.05), (4.3, 1.5, 0.1), 'lente', smussa=0))
        cont.append(C.manichino((-0.45, 1.2, Q)))

    def posa():
        picc.location = (-3.2, 0, Q)
        grande.location = (2.3, 0, Q)
        cop.rotation_euler.x = math.radians(-62)
        dietro.rotation_euler.x = math.radians(-58)
        davanti.rotation_euler.x = math.radians(0)

    return {
        'nome': NOME, 'radici': [picc, grande], 'contorno': cont,
        'pezzi': {'coperchio': cop, 'anta_dietro': dietro, 'anta_davanti': davanti},
        'viste': [dict(nome='', azimut=22, quota=30, lente=50, posa=posa, inquadra=[picc, grande, cop, dietro, davanti] + cont, margine=0.92, lato=(1400, 1000))],
    }
