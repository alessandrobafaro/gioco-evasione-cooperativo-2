# E2 · Infermeria: armadio blindato dei farmaci e scrivania del medico.
# Armadio 1,00 × 0,50 × 1,95 m, con la tastiera della serratura elettronica, la croce verde e i catenacci;
# dentro, tre ripiani di scatole e flaconi. Scrivania 1,60 × 0,70 m (come in pianta), con la cassettiera a destra.
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; origine a terra al centro dell'ingombro):
#   E2_Armadio      davanti verso -Y, contro il muro a +Y
#     E2_Anta       figlia dell'armadio; perno sull'asse delle cerniere (spigolo davanti a sinistra);
#                   si apre ruotando su Z da 0 a -110°
#   E2_Scrivania    il medico siede dal lato -Y; la cassettiera a destra è vuota, fatta di pannelli
#     E2_Cassetto   figlio della scrivania (il primo della cassettiera, con la serratura e il badge dentro);
#                   origine al centro del frontale; si apre scorrendo verso -Y da 0 a 0,35 m
#     E2_Cassetto_2, E2_Cassetto_3  figli della scrivania: il secondo (ricettario e campioni di farmaci) e il
#                   terzo (cartelle cliniche appese); come il primo: origine al centro del frontale, scorrono verso
#                   -Y da 0 a 0,35 m. I cassetti sono scatole aperte in alto.
import math
from mathutils import Euler, Vector
import comune as C

NOME = 'E2-armadio-farmaci'
AW, AP, AH = 1.00, 0.50, 1.95
SP = 0.045            # spessore delle pareti blindate
TA = 0.07             # spessore dell'anta
C.colori({'e2_interno': ('#E4E8EA', 0.5, 0)})


def _armadio():
    p = []
    corpo = C.box_da('corpo', (-AW / 2, -AP / 2, 0.06), (AW / 2, AP / 2, AH), 'grigio_armadio', smussa=0.012, seg=2)
    C.buca(corpo, 'vano', (AW - 2 * SP, AP, AH - 0.06 - 2 * SP), (0, -SP, (AH + 0.06) / 2))
    p.append(corpo)
    p.append(C.box_da('fondo_interno', (-AW / 2 + SP, AP / 2 - SP - 0.005, 0.06 + SP), (AW / 2 - SP, AP / 2 - SP, AH - SP), 'e2_interno', smussa=0))
    p.append(C.box_da('zoccolo', (-AW / 2 + 0.03, -AP / 2 + 0.03, 0), (AW / 2 - 0.03, AP / 2 - 0.03, 0.065), 'ferro_scuro', smussa=0.008))
    # riscontri dei catenacci sul fianco destro del vano
    for z in (0.4, 1.0, 1.6):
        p.append(C.box_da(f'riscontro{z}', (AW / 2 - SP - 0.004, -AP / 2 + 0.01, z - 0.04), (AW / 2 - SP + 0.002, -AP / 2 + 0.08, z + 0.04), 'ferro_scuro', smussa=0.004))
    # ripiani con scatole e flaconi
    zi0, zi1 = 0.06 + SP, AH - SP
    cols = ['plastica_bianca', 'azzurro', 'cartella_gialla', 'plastica_verde', 'carta', 'cartella_rossa', 'plastica_blu']
    n = 0
    for k in range(4):
        z = zi0 + (zi1 - zi0) * k / 4
        if k:
            p.append(C.box_da(f'ripiano{k}', (-AW / 2 + SP, -AP / 2 + 0.06, z - 0.012), (AW / 2 - SP, AP / 2 - SP, z), 'e2_interno', smussa=0.004))
        x = -AW / 2 + SP + 0.03
        j = 0
        while x < AW / 2 - SP - 0.12:
            j += 1
            n += 1
            if (j + k) % 4 == 0:
                # flacone
                r = 0.035
                p.append(C.tornio(f'flacone{n}', [(r, z), (r, z + 0.13), (0.016, z + 0.16), (0.016, z + 0.18)], (x + r, 0.0, 0), 'plastica_bianca' if k % 2 else 'cartone', seg=10))
                p.append(C.cil(f'tappo{n}', 0.019, 0.025, (x + r, 0.0, z + 0.19), 'plastica_rossa' if j % 2 else 'plastica_blu', seg=8))
                x += 2 * r + 0.02
            else:
                w = 0.06 + 0.03 * ((j * 7 + k * 3) % 3)
                h = 0.1 + 0.04 * ((j * 5 + k) % 3)
                p.append(C.box(f'scatola{n}', (w, 0.22, h), (x + w / 2, 0.02, z + h / 2), cols[(j + 2 * k) % len(cols)], smussa=0.006, seg=1))
                x += w + 0.012
    blindo = C.unisci('E2_Armadio', p)

    # anta blindata
    q = []
    y0, y1 = -AP / 2 - TA + 0.012, -AP / 2 + 0.012
    x0, x1 = -AW / 2 + 0.005, AW / 2 - 0.005
    q.append(C.box_da('anta', (x0, y0, 0.065), (x1, y1, AH - 0.005), 'grigio_armadio', smussa=0.014, seg=3))
    # cornice in rilievo
    b = 0.06
    for nome, a, c in (('sx', (x0 + 0.03, 0.095), (x0 + 0.03 + b, AH - 0.035)), ('dx', (x1 - 0.03 - b, 0.095), (x1 - 0.03, AH - 0.035)),
                       ('basso', (x0 + 0.03 + b, 0.095), (x1 - 0.03 - b, 0.095 + b)), ('alto', (x0 + 0.03 + b, AH - 0.035 - b), (x1 - 0.03 - b, AH - 0.035))):
        q.append(C.box_da(f'cornice_{nome}', (a[0], y0 - 0.012, a[1]), (c[0], y0 + 0.002, c[1]), 'grigio_armadio', smussa=0.006))
    # croce verde e scritta
    zc = 1.55
    q.append(C.box_da('targa', (-0.2, y0 - 0.018, zc - 0.17), (0.2, y0 - 0.008, zc + 0.17), 'bianco_smalto', smussa=0.012))
    q.append(C.box('croce_v', (0.08, 0.012, 0.21), (0, y0 - 0.022, zc + 0.045), 'plastica_verde', smussa=0.006))
    q.append(C.box('croce_o', (0.21, 0.012, 0.08), (0, y0 - 0.022, zc + 0.045), 'plastica_verde', smussa=0.006))
    q.append(C.testo('scritta', 'FARMACI', 0.045, 0.006, (0, y0 - 0.02, zc - 0.125), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002))
    # tastiera della serratura elettronica, con il display e il led
    xk, zk = 0.3, 1.12
    q.append(C.box_da('tastiera', (xk - 0.07, y0 - 0.03, zk - 0.11), (xk + 0.07, y0, zk + 0.11), 'plastica_nera', smussa=0.012))
    q.append(C.box_da('display', (xk - 0.05, y0 - 0.034, zk + 0.05), (xk + 0.05, y0 - 0.028, zk + 0.09), 'schermo_verde', smussa=0.003))
    for i in range(3):
        for j in range(4):
            q.append(C.box(f'tasto{i}{j}', (0.026, 0.008, 0.022), (xk - 0.034 + i * 0.034, y0 - 0.033, zk + 0.02 - j * 0.032), 'plastica_grigia', smussa=0.004, seg=1))
    q.append(C.sfera('led', 0.007, (xk + 0.055, y0 - 0.032, zk + 0.1), 'led_rosso', seg=8))
    # maniglione a leva e toppa di riserva
    zm = 0.95
    q.append(C.cil('mozzo', 0.045, 0.04, (xk, y0 - 0.02, zm), 'ferro_scuro', asse='Y', smussa=0.01, seg=16))
    q.append(C.box('leva', (0.26, 0.035, 0.05), (xk - 0.11, y0 - 0.055, zm), 'ferro_scuro', smussa=0.018, seg=3))
    q.append(C.sfera('leva_pomo', 0.032, (xk - 0.24, y0 - 0.055, zm), 'ferro_scuro', seg=12))
    q.append(C.cil('toppa_ghiera', 0.022, 0.016, (xk, y0 - 0.008, 0.78), 'ottone', asse='Y', smussa=0.004, seg=12))
    q.append(C.box('toppa', (0.008, 0.01, 0.024), (xk, y0 - 0.017, 0.78), 'inchiostro', smussa=0))
    # catenacci sullo spessore libero (si vedono ad anta aperta)
    for z in (0.4, 1.0, 1.6):
        q.append(C.cil(f'catenaccio{z}', 0.018, 0.035, (x1 - 0.012, (y0 + y1) / 2 + 0.01, z), 'acciaio_anello', asse='X', seg=10))
    # dentro l'anta: il pannello chiaro e il registro dei farmaci appeso
    q.append(C.box_da('controanta', (x0 + 0.06, y1, 0.2), (x1 - 0.06, y1 + 0.006, AH - 0.14), 'e2_interno', smussa=0.004, seg=1))
    q.append(C.box_da('registro', (-0.14, y1 + 0.006, 1.05), (0.14, y1 + 0.016, 1.45), 'cartella_gialla', smussa=0.005, seg=1))
    q.append(C.box_da('registro_foglio', (-0.12, y1 + 0.016, 1.07), (0.12, y1 + 0.02, 1.4), 'carta', smussa=0.002, seg=1))
    q.append(C.box_da('registro_molla', (-0.06, y1 + 0.016, 1.39), (0.06, y1 + 0.03, 1.43), 'ferro_medio', smussa=0.006))
    # cerniere a cilindro, sullo spigolo sinistro
    for z in (0.3, 1.0, 1.7):
        q.append(C.cil(f'cerniera{z}', 0.022, 0.14, (x0 - 0.008, y0 + 0.012, z), 'ferro_scuro', smussa=0.006, seg=12))
    anta = C.unisci('E2_Anta', q, (x0 - 0.008, y0 + 0.012, 0))
    C.figlio(anta, blindo)
    return blindo, anta


# ---------------------------------------------------------------- scrivania del medico
SW, SD, SH = 1.60, 0.70, 0.75


def _scatola(nome, p0, p1, mat, s=0.008):
    """Scatola del cassetto, aperta in alto: fondo, due fianchi e il retro (il davanti è il frontale)."""
    (x0, y0, z0), (x1, y1, z1) = p0, p1
    q = [C.box_da(nome + '_fondo', (x0, y0, z0), (x1, y1, z0 + s), mat, smussa=0)]
    for sx in (-1, 1):
        xa = x0 if sx < 0 else x1 - s
        q.append(C.box_da(f'{nome}_fianco{sx}', (xa, y0, z0), (xa + s, y1, z1), mat, smussa=0.002, seg=1))
    q.append(C.box_da(nome + '_retro', (x0 + s, y1 - s, z0), (x1 - s, y1, z1), mat, smussa=0.002, seg=1))
    return q


def sul_vetro(nome, dim, centro, rot, sp_vetro, du, dv, mat, sporge=0.0024):
    """Lastrina sul vetro inclinato di uno schermo (centro e rotazione del vetro, spesso sp_vetro): (du, dv) spostamento
    nel piano del vetro dal suo centro; la faccia davanti sta `sporge` davanti al vetro (2,4 mm: 2 mm dopo la scala,
    puliti fino a una ventina di metri) e il retro dentro il vetro."""
    m = Euler(rot).to_matrix()
    c = Vector(centro) + m @ Vector((du, -(sp_vetro / 2 + sporge - dim[1] / 2), dv))
    return C.box(nome, dim, tuple(c), mat, smussa=0, rot=rot)


def _scrivania():
    p = []
    p.append(C.box_da('piano', (-SW / 2, -SD / 2, SH - 0.03), (SW / 2, SD / 2, SH), 'legno_chiaro', smussa=0.01, seg=3))
    # gambe a sinistra e pannello di fondo
    for sy in (-1, 1):
        p.append(C.box_da(f'gamba{sy}', (-SW / 2 + 0.03, sy * (SD / 2 - 0.05) - 0.025, 0), (-SW / 2 + 0.08, sy * (SD / 2 - 0.05) + 0.025, SH - 0.03), 'ferro_medio', smussa=0.01))
    p.append(C.box_da('traverso', (-SW / 2 + 0.03, -SD / 2 + 0.05, 0.0), (-SW / 2 + 0.08, SD / 2 - 0.05, 0.04), 'ferro_medio', smussa=0.01))
    p.append(C.box_da('pannello_fondo', (-SW / 2 + 0.08, SD / 2 - 0.05, 0.3), (SW / 2 - 0.45, SD / 2 - 0.03, SH - 0.03), 'grigio_armadio', smussa=0.006))
    # cassettiera a destra: vuota, a pannelli (fianchi, schiena, zoccolo, cielo e traversi davanti)
    xc0, xc1 = SW / 2 - 0.45, SW / 2 - 0.02
    yc0, yc1 = -SD / 2 + 0.04, SD / 2 - 0.03
    t = 0.02
    for s in (-1, 1):
        xa = xc0 if s < 0 else xc1 - t
        p.append(C.box_da(f'cassettiera_fianco{s}', (xa, yc0, 0.0), (xa + t, yc1, SH - 0.03), 'grigio_armadio', smussa=0.01))
    p.append(C.box_da('cassettiera_schiena', (xc0 + t, yc1 - t, 0.0), (xc1 - t, yc1, SH - 0.03), 'grigio_armadio', smussa=0.004, seg=1))
    p.append(C.box_da('cassettiera_zoccolo', (xc0 + t, yc0, 0.0), (xc1 - t, yc1 - t, 0.04), 'grigio_armadio', smussa=0.004, seg=1))
    p.append(C.box_da('cassettiera_cielo', (xc0 + t, yc0, SH - 0.03 - t), (xc1 - t, yc1 - t, SH - 0.03), 'grigio_armadio', smussa=0.004, seg=1))
    hc = (SH - 0.03 - 0.06) / 3
    for k in (1, 2):
        z = 0.04 + k * hc
        p.append(C.box_da(f'traverso{k}', (xc0 + t, yc0, z - 0.008), (xc1 - t, yc0 + 0.02, z + 0.008), 'grigio_armadio', smussa=0.003, seg=1))
    # sopra: computer, tastiera, cartelle dei turni, fonendoscopio e portapenne
    p.append(C.box('monitor_piede', (0.2, 0.14, 0.015), (-0.1, 0.18, SH + 0.008), 'plastica_nera', smussa=0.006))
    p.append(C.box('monitor_collo', (0.05, 0.03, 0.12), (-0.1, 0.2, SH + 0.07), 'plastica_nera', smussa=0.01))
    p.append(C.box('monitor', (0.5, 0.05, 0.32), (-0.1, 0.17, SH + 0.28), 'plastica_nera', smussa=0.015, seg=2, rot=(math.radians(-6), 0, 0)))
    rs = (math.radians(-6), 0, 0)
    cs = (-0.1, 0.143, SH + 0.285)
    p.append(C.box('schermo', (0.45, 0.008, 0.27), cs, 'schermo_acceso', smussa=0.003, seg=1, rot=rs))
    # le due fasce della cartella clinica sul vetro inclinato: 2,4 mm davanti al vetro, il retro dentro il vetro
    p.append(sul_vetro('schermo_riga', (0.3, 0.006, 0.03), cs, rs, 0.008, -0.04, 0.074, 'azzurro'))
    p.append(sul_vetro('schermo_riga2', (0.36, 0.006, 0.12), cs, rs, 0.008, -0.01, -0.035, 'bianco_smalto'))
    p.append(C.box('tastiera', (0.42, 0.14, 0.022), (-0.1, -0.12, SH + 0.011), 'plastica_bianca', smussa=0.008, rot=(0, 0, 0.03)))
    for r in range(3):
        p.append(C.box(f'tasti{r}', (0.38, 0.028, 0.008), (-0.1, -0.165 + r * 0.04, SH + 0.024), 'plastica_grigia', smussa=0.002, seg=1, rot=(0, 0, 0.03)))
    p.append(C.box('mouse', (0.06, 0.1, 0.03), (0.2, -0.12, SH + 0.015), 'plastica_bianca', smussa=0.014, seg=2))
    for k, col in enumerate(('cartella_azzurra', 'cartella_gialla', 'cartella_rossa', 'cartella_azzurra')):
        p.append(C.box(f'cartella{k}', (0.24, 0.32, 0.018), (-0.55, 0.05, SH + 0.009 + k * 0.019), col, smussa=0.004, seg=1, rot=(0, 0, 0.1 * ((-1) ** k))))
    p.append(C.box('foglio_turni', (0.21, 0.29, 0.004), (-0.55, 0.05, SH + 0.08), 'carta', smussa=0.001, seg=1, rot=(0, 0, 0.1)))
    for r in range(4):
        p.append(C.box(f'riga_turni{r}', (0.17, 0.012, 0.002), (-0.55 - 0.01 * r * 0.1, 0.13 - r * 0.05 + 0.0, SH + 0.083), 'inchiostro', smussa=0, rot=(0, 0, 0.1)))
    p.append(C.tubo('fonendo_tubo', [(0.3, 0.1, SH + 0.01), (0.42, 0.18, SH + 0.01), (0.55, 0.1, SH + 0.01), (0.5, -0.06, SH + 0.01), (0.38, -0.03, SH + 0.01)], 0.007, 'gomma_nera'))
    p.append(C.cil('fonendo_testa', 0.025, 0.014, (0.37, -0.035, SH + 0.008), 'inox', smussa=0.004, seg=12))
    p.append(C.tubo('fonendo_archetto', [(0.3, 0.1, SH + 0.01), (0.26, 0.16, SH + 0.01), (0.22, 0.12, SH + 0.01)], 0.004, 'inox'))
    p.append(C.tornio('portapenne', [(0.035, SH), (0.035, SH + 0.1), (0.032, SH + 0.1)], (0.62, 0.22, 0), 'plastica_nera', seg=12))
    for k, (dx, col) in enumerate(((-0.01, 'plastica_blu'), (0.012, 'plastica_rossa'), (0.0, 'inchiostro'))):
        p.append(C.cil(f'penna{k}', 0.005, 0.15, (0.62 + dx, 0.22 + 0.01 * k - 0.01, SH + 0.12), col, seg=6))
    scr = C.unisci('E2_Scrivania', p)

    # i tre cassetti, mobili: frontale, maniglia e scatola aperta in alto; il primo ha la serratura e il badge
    xm = (xc0 + xc1) / 2
    cassetti = []
    for k in range(3):
        z0 = 0.04 + (2 - k) * hc
        q = [C.box_da(f'frontale{k}', (xc0 + 0.015, -SD / 2 + 0.02, z0 + 0.01), (xc1 - 0.015, -SD / 2 + 0.045, z0 + hc - 0.01), 'grigio_armadio', smussa=0.008)]
        q += _scatola(f'scatola{k}', (xc0 + 0.03, -SD / 2 + 0.045, z0 + 0.03), (xc1 - 0.03, SD / 2 - 0.06, z0 + hc - 0.03), 'grigio_armadio')
        q.append(C.box(f'maniglia{k}', (0.14, 0.025, 0.02), (xm, -SD / 2 + 0.01, z0 + hc - 0.05), 'ferro_scuro', smussa=0.008))
        zf = z0 + 0.03 + 0.008          # fondo della scatola
        if k == 0:
            q.append(C.box('serratura', (0.025, 0.01, 0.025), (xm, -SD / 2 + 0.016, z0 + hc - 0.025), 'ottone', smussa=0.003))
            # dentro: un badge con il cordino
            q.append(C.box('badge', (0.06, 0.09, 0.005), (xm - 0.05, -0.05, zf + 0.0025), 'plastica_bianca', smussa=0.004, seg=1))
            q.append(C.box('badge_foto', (0.025, 0.03, 0.003), (xm - 0.06, -0.035, zf + 0.0065), 'cartella_azzurra', smussa=0, seg=1))
            q.append(C.tubo('cordino', [(xm - 0.05, -0.01, zf + 0.004), (xm + 0.04, 0.05, zf + 0.004), (xm + 0.08, -0.06, zf + 0.004), (xm - 0.05, -0.09, zf + 0.004)], 0.004, 'plastica_rossa'))
        elif k == 1:
            # il ricettario e due scatole di campioni di farmaci
            q.append(C.box('ricettario', (0.15, 0.21, 0.018), (xm - 0.08, -0.12, zf + 0.009), 'carta', smussa=0.003, seg=1, rot=(0, 0, 0.08)))
            # il dorso sporge 3 mm sopra le pagine (con 1 mm il verde e la carta si contendevano i pixel)
            q.append(C.box('ricettario_dorso', (0.152, 0.03, 0.022), (xm - 0.08 - 0.008, -0.225, zf + 0.010), 'plastica_verde', smussa=0.003, seg=1, rot=(0, 0, 0.08)))
            for j, col in enumerate(('plastica_bianca', 'azzurro')):
                q.append(C.box(f'campione{j}', (0.12, 0.06, 0.04), (xm + 0.09, 0.05 + j * 0.08, zf + 0.02), col, smussa=0.004, seg=1, rot=(0, 0, -0.1 * j)))
        else:
            # le cartelle cliniche appese, in fila
            for j, col in enumerate(('cartella_gialla', 'cartella_azzurra', 'cartella_rossa', 'cartella_gialla', 'cartella_azzurra')):
                q.append(C.box(f'cartella_appesa{j}', (0.3, 0.012, 0.15), (xm, -0.2 + j * 0.09, zf + 0.075), col, smussa=0.003, seg=1, rot=(math.radians(-6), 0, 0)))
        nome = 'E2_Cassetto' if k == 0 else f'E2_Cassetto_{k + 1}'
        cas = C.unisci(nome, q, (xm, -SD / 2 + 0.02, z0 + hc / 2))
        C.figlio(cas, scr)
        cassetti.append(cas)
    return scr, cassetti


def costruisci(contorno=True):
    C.collezione('E2 Armadio dei farmaci')
    armadio, anta = _armadio()
    scr, cassetti = _scrivania()
    cas = cassetti[0]

    cont = []
    if contorno:
        cont = C.plastico(-2.1, -0.95, 1.2, 0.55, muri=('N', 'W'), alto=2.3, zoccolo=1.2)

    def posa(aperto):
        def f():
            armadio.location = (-1.3, 0.29, 0)
            scr.location = (0.3, 0.18, 0)
            anta.rotation_euler.z = math.radians(-100 if aperto else 0)
            for c, y, d in zip(cassetti, cas0, (0.25, 0.0, 0.18)):
                c.location.y = y - (d if aperto else 0)
        return f

    cas0 = [c.location.y for c in cassetti]
    tutti = [armadio, anta, scr] + cassetti + cont
    return {
        'nome': NOME, 'radici': [armadio, scr], 'contorno': cont,
        'pezzi': {'anta': anta, 'cassetto': cas, 'cassetto_2': cassetti[1], 'cassetto_3': cassetti[2]},
        'viste': [dict(nome='chiuso', azimut=24, quota=16, lente=50, posa=posa(False), inquadra=tutti, margine=0.95, lato=(1300, 1000)),
                  dict(nome='aperto', azimut=24, quota=16, lente=50, posa=posa(True), inquadra=tutti, margine=0.95, lato=(1300, 1000))],
    }
