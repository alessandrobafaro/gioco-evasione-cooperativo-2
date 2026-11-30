# A4 · Cancello scorrevole a sbarre, comandato a distanza (box agenti, sala controllo, portineria).
# Due misure, prese dalle piante:
#   - A4_Cancello: luce 1,80 × 2,40 m in un muro I20 (pezzo A1 Cancello180, foro 1,90 × 2,45). È la misura dei cancelli
#     fra le ali (testata ovest verso l'Ala B, nodo est, mensa, bussole). L'anta scorre davanti alla faccia -Y del
#     muro, appesa a un binario chiuso nel carter, con il motore in fondo; la serratura elettrica è sul montante di
#     battuta. Per aprire scorre verso -X.
#   - A4_Cancellata: la cancellata di testata del blocco celle, che chiude da muro a muro tutti i 4,20 m della sala
#     comune ed è alta quanto il piano (3,20 m). Metà è fissa, l'altra metà è l'anta, che si apre scorrendo davanti
#     alla metà fissa. Sopra le ante c'è il sopraluce a sbarre fisso.
#
# Oggetti per il gioco (origine a terra al centro del vano, sull'asse del muro, come A3):
#   A4_Cancello_Telaio      imbotte, binario con carter e motore, montante di battuta con l'elettroserratura,
#                           rulli di guida a terra
#   A4_Cancello_Anta        figlia del telaio; origine a terra al centro dell'anta chiusa. Si apre spostandosi
#                           lungo X da 0 a -1,85 m (location.x)
#   A4_Cancellata_Telaio    montanti, metà fissa, sopraluce, binario, motore, battuta e serratura
#   A4_Cancellata_Anta      figlia del telaio; si apre spostandosi lungo X da 0 a -2,04 m
# Nelle piante ci sono anche cancelli da 1,20, 2,00, 2,40 e 3,00 m: si fanno con l'una o l'altra misura.
import math
import comune as C
import a1_muri as A1

NOME = 'A4-cancello-scorrevole'
FERRO = 'ferro_scuro'
CARTER = 'grigio_armadio'


def _anta(nome, x0, x1, z0, z1, y, perno, battuta=1):
    """Anta a sbarre: telaio in tubo quadro, sbarre tonde, due piatti, ganci del carrello in alto, costa di gomma
    sul bordo che chiude (battuta = +1 a destra, -1 a sinistra)."""
    p = []
    t, d = 0.06, 0.05                 # tubo del telaio, spessore dell'anta
    ya, yb = y - d / 2, y + d / 2
    for nome_m, xa, xb in (('sx', x0, x0 + t), ('dx', x1 - t, x1)):
        p.append(C.box_da(f'montante_{nome_m}', (xa, ya, z0), (xb, yb, z1), FERRO, smussa=0.01))
    for z in (z0, z1 - t):
        p.append(C.box_da(f'traverso{z}', (x0 + t, ya, z), (x1 - t, yb, z + t), FERRO, smussa=0.01))
    for z in (0.78, 1.58):
        p.append(C.box_da(f'piatto{z}', (x0 + t, ya - 0.004, z), (x1 - t, yb + 0.004, z + 0.045), FERRO, smussa=0.008))
    largo = x1 - x0 - 2 * t
    n = max(3, round(largo / 0.125))
    for k in range(n):
        x = x0 + t + largo * (k + 0.5) / n
        p.append(C.cil(f'sbarra{k}', 0.017, z1 - z0 - 2 * t + 0.02, (x, y, (z0 + z1) / 2), FERRO, seg=10))
    # ganci dei carrelli: salgono nel carter
    for x in (x0 + 0.25, x1 - 0.25):
        p.append(C.box_da(f'gancio{x}', (x - 0.05, y - 0.008, z1 - 0.01), (x + 0.05, y + 0.008, z1 + 0.13), FERRO, smussa=0.006))
        p.append(C.cil(f'ruota{x}', 0.035, 0.03, (x, y - 0.03, z1 + 0.13), 'gomma_nera', asse='Y', smussa=0.006, seg=12))
    # bordo che chiude: costa sensibile in gomma, scrocco della serratura e maniglione per l'apertura a mano
    xb = x1 if battuta > 0 else x0
    p.append(C.box_da('costa', (xb - 0.012 if battuta > 0 else xb - 0.022, ya + 0.006, z0 + 0.04),
                      (xb + 0.022 if battuta > 0 else xb + 0.012, yb - 0.006, z1 - 0.04), 'gomma_nera', smussa=0.01, seg=3))
    xs = xb - battuta * 0.03
    p.append(C.box_da('scrocco', (min(xs, xs + battuta * 0.06), ya - 0.012, 1.08), (max(xs, xs + battuta * 0.06), yb + 0.012, 1.2), 'ferro_medio', smussa=0.008))
    xm = xb - battuta * 0.16
    for s in (-1, 1):
        yf = (ya if s < 0 else yb)
        p.append(C.tubo(f'maniglia{s}', [(xm, yf, 0.98), (xm, yf + s * 0.06, 1.02), (xm, yf + s * 0.065, 1.30), (xm, yf, 1.34)], 0.014, FERRO))
    return C.unisci(nome, p, perno)


def _serratura(p, x, y_muro, z, verso=-1):
    """Elettroserratura sul montante di battuta: cassetta, LED, toppa per l'apertura a mano, tubo del cavo."""
    y0, y1 = sorted((y_muro, y_muro + verso * 0.10))
    yf = y0 if verso < 0 else y1
    p.append(C.box_da('elettroserratura', (x, y0, z), (x + 0.13, y1, z + 0.30), 'ferro_medio', smussa=0.012, seg=3))
    p.append(C.sfera('led', 0.012, (x + 0.065, yf, z + 0.24), 'led_verde', seg=10, scala=(1, 0.5, 1)))
    p.append(C.cil('toppa', 0.016, 0.012, (x + 0.065, yf, z + 0.12), 'ottone', asse='Y', smussa=0.003))
    p.append(C.box('toppa_fessura', (0.006, 0.014, 0.022), (x + 0.065, yf + verso * 0.006, z + 0.12), 'inchiostro', smussa=0))
    return (x + 0.065, (y0 + y1) / 2, z + 0.30)


def _carter(p, x0, x1, y_muro, z0, z1, motore_x=None):
    """Binario chiuso nel carter (lamiera grigia) e motore."""
    y0, y1 = y_muro - 0.20, y_muro
    p.append(C.box_da('carter', (x0, y0, z0), (x1, y1, z1), CARTER, smussa=0.02, seg=3))
    p.append(C.box_da('carter_bordo', (x0 + 0.02, y0 - 0.006, z0 + 0.01), (x1 - 0.02, y0, z0 + 0.04), 'ferro_medio', smussa=0.004))
    for k in range(int((x1 - x0) / 1.0) + 1):
        x = x0 + 0.1 + k * (x1 - x0 - 0.2) / max(1, int((x1 - x0) / 1.0))
        p.append(C.cil(f'vite_carter{k}', 0.012, 0.01, (x, y0 - 0.002, (z0 + z1) / 2 + 0.04), 'ferro_medio', asse='Y', smussa=0.003))
    if motore_x is not None:
        xa, xb = motore_x
        p.append(C.box_da('motore', (xa, y0 - 0.08, z0 - 0.12), (xb, y1, z1 + 0.06), CARTER, smussa=0.03, seg=3))
        for k in range(4):
            z = z0 - 0.05 + k * 0.06
            p.append(C.box_da(f'feritoia{k}', (xa + 0.06, y0 - 0.085, z), (xb - 0.06, y0 - 0.078, z + 0.02), 'ferro_scuro', smussa=0.004))
        p.append(C.sfera('spia_motore', 0.022, ((xa + xb) / 2, y0 - 0.085, z1 - 0.02), 'led_rosso', seg=12, scala=(1, 0.5, 1)))
        p.append(C.box_da('targa_motore', (xa + 0.07, y0 - 0.084, z1 - 0.14), (xb - 0.07, y0 - 0.078, z1 - 0.07), 'giallo_sicurezza', smussa=0.004))


def _rulli(p, x, y_muro, y_anta, verso=-1):
    """Guida a terra: piastra sul muro e due rulli ai lati dell'anta."""
    y0, y1 = sorted((y_muro, y_anta + verso * 0.07))
    p.append(C.box_da('guida_base', (x - 0.08, y0, 0), (x + 0.08, y1, 0.025), FERRO, smussa=0.006))
    for s in (-1, 1):
        p.append(C.cil(f'rullo{s}', 0.024, 0.10, (x, y_anta + s * 0.045, 0.075), 'gomma_nera', smussa=0.006, seg=12))


def _cancello():
    """Luce 1,80 × 2,40 in un muro da 20 cm."""
    W, H = 1.80, 2.40
    FW, FH = A1.VANI['Cancello180'][0], A1.VANI['Cancello180'][2]
    ym = -0.10                       # faccia -Y del muro
    YA = ym - 0.075                  # piano dell'anta
    a = FW / 2
    p = []
    # imbotte in lamiera e cornice sulle due facce
    for s in (-1, 1):
        p.append(C.box_da(f'imbotte{s}', (s * W / 2, -0.106, 0), (s * a, 0.106, FH), FERRO, smussa=0.006))
        for f in (-1, 1):
            yy = sorted((f * 0.106, f * 0.12))
            p.append(C.box_da(f'cornice{s}{f}', (s * (W / 2), yy[0], 0), (s * (a + 0.03), yy[1], FH + 0.03), FERRO, smussa=0.006))
    p.append(C.box_da('imbotte_alta', (-a, -0.106, H), (a, 0.106, FH), FERRO, smussa=0.006))
    for f in (-1, 1):
        yy = sorted((f * 0.106, f * 0.12))
        p.append(C.box_da(f'cornice_alta{f}', (-a - 0.03, yy[0], FH), (a + 0.03, yy[1], FH + 0.03), FERRO, smussa=0.006))
    # binario nel carter, motore dalla parte dell'anta chiusa
    _carter(p, -a - 1.95, a + 0.12, ym, 2.50, 2.72, motore_x=(a + 0.12, a + 0.58))
    # montante di battuta a U, con l'elettroserratura e il tubo del cavo
    xb = W / 2 + 0.07
    p.append(C.box_da('battuta_fondo', (xb, ym - 0.01, 0.02), (xb + 0.06, ym, 2.48), FERRO, smussa=0.005))
    for s in (-1, 1):
        p.append(C.box_da(f'battuta_ala{s}', (xb, YA + s * 0.035 - 0.006, 0.02), (xb + 0.06, YA + s * 0.035 + 0.006, 2.46), FERRO, smussa=0.004))
    p.append(C.box_da('battuta_spalla', (xb, YA + 0.03, 0.02), (xb + 0.06, ym - 0.01, 2.48), FERRO, smussa=0.005))
    cx, cy, cz = _serratura(p, xb + 0.065, ym, 0.98)
    p.append(C.cil('cavo', 0.012, 2.50 - cz, (cx, cy, (cz + 2.50) / 2), 'gomma_nera', seg=8))
    _rulli(p, -W / 2 - 0.18, ym, YA)
    telaio = C.unisci('A4_Cancello_Telaio', p, (0, 0, 0))
    x0, x1 = -W / 2 - 0.08, W / 2 + 0.07
    anta = _anta('A4_Cancello_Anta', x0, x1, 0.04, 2.43, YA, ((x0 + x1) / 2, YA, 0), battuta=1)
    C.figlio(anta, telaio)
    return telaio, anta


def _cancellata():
    """Testata della sala comune: 4,20 × 3,20, metà fissa e metà scorrevole, sopraluce fisso."""
    L, H = 4.20, 3.20
    a = L / 2
    t = 0.08
    p = []
    YA = -0.11                        # piano dell'anta, davanti alle sbarre fisse
    for nome, xa, xb in (('sx', -a, -a + t), ('mezzo', -0.04, 0.04), ('dx', a - t, a)):
        p.append(C.box_da(f'montante_{nome}', (xa, -0.05, 0), (xb, 0.05, H), FERRO, smussa=0.012))
    # traverso dell'architrave e traverso in cima
    p.append(C.box_da('architrave', (-a + t, -0.05, 2.46), (a - t, 0.05, 2.56), FERRO, smussa=0.012))
    p.append(C.box_da('cimasa', (-a + t, -0.05, H - 0.06), (a - t, 0.05, H), FERRO, smussa=0.01))
    # sopraluce a sbarre
    n = 32
    for k in range(n):
        x = -a + t + (L - 2 * t) * (k + 0.5) / n
        if abs(x) < 0.06:
            continue
        p.append(C.cil(f'sbarra_alta{k}', 0.017, H - 0.06 - 2.56 + 0.02, (x, 0, (2.56 + H - 0.06) / 2), FERRO, seg=10))
    # metà fissa, uguale all'anta
    p.append(C.box_da('fissa_basso', (-a + t, -0.03, 0.03), (-0.04, 0.03, 0.09), FERRO, smussa=0.01))
    for z in (0.78, 1.58):
        p.append(C.box_da(f'fissa_piatto{z}', (-a + t, -0.03, z), (-0.04, 0.03, z + 0.045), FERRO, smussa=0.008))
    n = 16
    for k in range(n):
        x = -a + t + (a - t - 0.04) * (k + 0.5) / n
        p.append(C.cil(f'sbarra_fissa{k}', 0.017, 2.46 - 0.09 + 0.01, (x, 0, (0.09 + 2.46) / 2), FERRO, seg=10))
    # binario e carter davanti all'architrave, motore sopra la battuta
    _carter(p, -a + 0.02, a - 0.02, -0.05, 2.44, 2.64, motore_x=(a - 0.62, a - 0.10))
    # battuta: ali a U sul montante destro, elettroserratura
    for s in (-1, 1):
        p.append(C.box_da(f'battuta_ala{s}', (a - t - 0.06, YA + s * 0.035 - 0.006, 0.02), (a - t, YA + s * 0.035 + 0.006, 2.43), FERRO, smussa=0.004))
    p.append(C.box_da('battuta_spalla', (a - t - 0.06, YA + 0.03, 0.02), (a - t, -0.05, 2.43), FERRO, smussa=0.005))
    p.append(C.box_da('serr_fondo', (a - t - 0.02, -0.15, 0.98), (a - 0.005, -0.05, 1.28), 'ferro_medio', smussa=0.012, seg=3))
    p.append(C.sfera('led', 0.012, (a - t + 0.03, -0.15, 1.22), 'led_verde', seg=10, scala=(1, 0.5, 1)))
    p.append(C.cil('toppa', 0.016, 0.012, (a - t + 0.03, -0.152, 1.10), 'ottone', asse='Y', smussa=0.003))
    p.append(C.cil('cavo', 0.012, 2.44 - 1.28, (a - 0.04, -0.07, (1.28 + 2.44) / 2), 'gomma_nera', seg=8))
    # rulli di guida a terra, al centro
    _rulli(p, -0.12, -0.05, YA)
    telaio = C.unisci('A4_Cancellata_Telaio', p, (0, 0, 0))
    x0, x1 = -0.03, a - t - 0.01
    anta = _anta('A4_Cancellata_Anta', x0, x1, 0.04, 2.43, YA, ((x0 + x1) / 2, YA, 0), battuta=1)
    C.figlio(anta, telaio)
    return telaio, anta


def costruisci(contorno=True):
    C.collezione('A4 Cancello scorrevole')
    telaio_a, anta_a = _cancello()
    telaio_b, anta_b = _cancellata()

    cont_a, cont_b = [], []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont_a.append(C.box_da('pavimento_a', (-3.6, -1.6, -0.08), (2.6, 1.0, 0), 'pavimento', smussa=0.02))
        cont_a.append(A1.parete('I20', 3.2, -3.4, 2.4, 'Cancello180', nome='muro_a'))
        cont_b.append(C.box_da('pavimento_b', (-3.0, -1.8, -0.08), (3.0, 1.5, 0), 'pavimento', smussa=0.02))
        for s in (-1, 1):
            m = A1.parete('I20', 3.2, -1.6, 1.6, nome=f'muro_b{s}')
            m.rotation_euler.z = math.pi / 2
            m.location = (s * (2.1 + 0.1), 0, 0)
            cont_b.append(m)

    _xa0, _xb0 = anta_a.location.x, anta_b.location.x

    def posa(vista, apertura):
        def f():
            for o in [telaio_a, anta_a] + cont_a:
                o.hide_render = vista != 'a'
            for o in [telaio_b, anta_b] + cont_b:
                o.hide_render = vista != 'b'
            if vista == 'a':
                anta_a.location.x = _xa0 - apertura * 1.85
            else:
                anta_b.location.x = _xb0 - apertura * 2.04
        return f

    return {
        'nome': NOME, 'radici': [telaio_a, telaio_b], 'contorno': cont_a + cont_b,
        'pezzi': {'cancello_anta': anta_a, 'cancellata_anta': anta_b},
        'viste': [
            dict(nome='180', azimut=24, quota=13, lente=50, posa=posa('a', 0.45), inquadra=[telaio_a, anta_a] + cont_a,
                 margine=0.95, lato=(1400, 1000)),
            dict(nome='420', azimut=-24, quota=12, lente=50, posa=posa('b', 0.0), inquadra=[telaio_b, anta_b] + cont_b,
                 margine=0.95, lato=(1300, 1100)),
        ],
    }
