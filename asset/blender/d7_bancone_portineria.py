# D7 · Bancone della portineria, con la pulsantiera delle porte e i monitor delle telecamere.
# Dalla pianta: banco 1,60 × 0,60 m dietro il vetro della portineria; l'agente siede dal lato -Y e guarda verso +Y,
# dove ci sono il vetro e l'atrio. Piano a 0,76 m; i monitor stanno su un ripiano in fondo al banco.
#
# Oggetti per il gioco:
#   D7_Bancone      origine a terra al centro dell'ingombro; il lato dell'agente (il davanti) verso -Y
#   D7_Pulsante1…6  figli del bancone: i pulsanti delle porte (1 portone sulla strada, 2 porta dell'atrio,
#                   3 cancello dell'Ala D, 4 porta della matricola, 5 metal detector, 6 serranda della baia).
#                   Origine al centro della base del pulsante; la Z locale è la normale del pannello inclinato:
#                   si preme scorrendo di -0,012 m lungo la Z locale.
#   D7_Allarme      figlio del bancone: il fungo rosso dell'allarme, si preme come gli altri.
#   D7_Cassetto_1…3 figli del bancone: i tre cassetti della cassettiera a destra, dall'alto in basso (1 moduli,
#                   timbro e penna; 2 cartelle; 3 elenco telefonico e scatola delle pile). Scatole aperte in alto.
#                   Origine al centro del frontale chiuso: si aprono scorrendo verso -Y da 0 a 0,40 m.
# Gli schermi hanno un materiale con luce propria (schermo_acceso): nel gioco ci si mette l'immagine delle telecamere.
import math
import comune as C

NOME = 'D7-bancone-portineria'
L, P, H = 1.60, 0.60, 0.76
A = math.radians(24)              # inclinazione della pulsantiera
C.colori({'d7_targhetta_verde': ('#BFE3C4', 0.5, 0), 'd7_targhetta_rossa': ('#F2C4BC', 0.5, 0)})


def _sul_pannello(c, x, v, h=0.0):
    """Punto sul pannello inclinato: c = centro della faccia, x lungo X, v su per la pendenza, h lungo la normale."""
    u = (0, math.cos(A), math.sin(A))
    n = (0, -math.sin(A), math.cos(A))
    return (c[0] + x, c[1] + v * u[1] + h * n[1], c[2] + v * u[2] + h * n[2])


def _pulsante(nome, col, r=0.024, alto=0.03, collare=None):
    """Pulsante a fungo costruito in piedi nell'origine; poi si mette sul pannello."""
    q = []
    q.append(C.tornio(nome + '_ghiera', [(r + 0.012, 0.0), (r + 0.012, 0.008), (r + 0.004, 0.014), (r * 0.7, 0.014)], (0, 0, 0), collare or 'ferro_scuro', seg=16))
    q.append(C.tornio(nome + '_fungo', [(r * 0.7, 0.0), (r * 0.7, alto * 0.55), (r, alto * 0.62), (r * 0.98, alto * 0.85), (r * 0.6, alto), (0.0, alto + 0.002)], (0, 0, 0), col, seg=16))
    return C.unisci(nome, q, (0, 0, 0))


def _cassetti(bancone):
    """I tre cassetti della cassettiera, dall'alto in basso: frontale con la maniglia e cassa aperta in alto."""
    cassetti = []
    xa, xb = L / 2 - 0.45, L / 2 - 0.05          # frontale
    xi0, xi1 = L / 2 - 0.435, L / 2 - 0.065      # cassa
    yf0, yf1 = -P / 2 + 0.045, -P / 2 + 0.065
    yr = P / 2 - 0.075                           # retro della cassa
    for n, k in enumerate((2, 1, 0)):
        z0 = 0.06 + k * 0.215
        q = []
        q.append(C.box_da('frontale', (xa, yf0, z0), (xb, yf1, z0 + 0.2), 'grigio_armadio', smussa=0.008))
        q.append(C.box('maniglia', (0.14, 0.02, 0.022), (L / 2 - 0.25, -P / 2 + 0.035, z0 + 0.16), 'ferro_scuro', smussa=0.008))
        zb, zt = z0 + 0.02, z0 + 0.17
        q.append(C.box_da('fondo', (xi0, yf1, zb), (xi1, yr, zb + 0.01), 'grigio_armadio', smussa=0.002, seg=1))
        for nome, q0, q1 in (('sponda_sx', (xi0, yf1, zb), (xi0 + 0.01, yr, zt)), ('sponda_dx', (xi1 - 0.01, yf1, zb), (xi1, yr, zt)),
                             ('sponda_retro', (xi0, yr - 0.01, zb), (xi1, yr, zt))):
            q.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.002, seg=1))
        zf = zb + 0.01
        xm = (xi0 + xi1) / 2
        if n == 0:
            # moduli, timbro e penna
            q.append(C.box_da('moduli', (xi0 + 0.03, -0.17, zf), (xi0 + 0.24, 0.12, zf + 0.03), 'carta', smussa=0.003, seg=1))
            q.append(C.box_da('timbro_base', (xi1 - 0.1, -0.12, zf), (xi1 - 0.04, -0.08, zf + 0.025), 'plastica_nera', smussa=0.004, seg=1))
            q.append(C.cil('timbro_manico', 0.014, 0.05, (xi1 - 0.07, -0.1, zf + 0.05), 'legno_scuro', seg=8))
            q.append(C.cil('penna', 0.005, 0.14, (xi1 - 0.07, 0.05, zf + 0.005), 'plastica_blu', asse='Y', seg=6))
        elif n == 1:
            # cartelle appoggiate di piatto, un po' storte
            for j, mat in enumerate(('cartella_gialla', 'cartella_azzurra', 'cartella_rossa')):
                q.append(C.box(f'cartella{j}', (0.24, 0.32, 0.012), (xm + 0.01 * (j - 1), -0.02, zf + 0.006 + j * 0.013), mat, smussa=0.003, seg=1,
                               rot=(0, 0, math.radians(4 * (j - 1)))))
        else:
            # elenco telefonico e scatola delle pile
            q.append(C.box_da('elenco', (xi0 + 0.03, -0.16, zf), (xi0 + 0.23, 0.12, zf + 0.06), 'cartella_gialla', smussa=0.006, seg=1))
            q.append(C.box_da('scatola_pile', (xi1 - 0.13, -0.05, zf), (xi1 - 0.03, 0.1, zf + 0.07), 'cartone', smussa=0.005, seg=1))
        c = C.unisci(f'D7_Cassetto_{n + 1}', q, ((xa + xb) / 2, (yf0 + yf1) / 2, z0 + 0.1))
        C.figlio(c, bancone)
        cassetti.append(c)
    return cassetti


def costruisci(contorno=True):
    C.collezione('D7 Bancone della portineria')
    p = []
    # mobile: fianchi, pannello di fondo verso il vetro, cassettiera a destra
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * L / 2 - (0.04 if s > 0 else 0), -P / 2 + 0.04, 0), (s * L / 2 + (0 if s > 0 else 0.04), P / 2, H - 0.035), 'grigio_armadio', smussa=0.01))
    p.append(C.box_da('schermo_fondo', (-L / 2 + 0.04, P / 2 - 0.04, 0.08), (L / 2 - 0.04, P / 2, H - 0.035), 'grigio_armadio', smussa=0.008))
    # cassettiera: un vano fatto di pannelli (fianco verso il posto dell'agente, fondo, schiena); i cassetti sono a parte
    xc0, xc1 = L / 2 - 0.46, L / 2 - 0.04
    yc0, yc1 = -P / 2 + 0.06, P / 2 - 0.04
    p.append(C.box_da('cassettiera_fianco', (xc0, yc0, 0), (xc0 + 0.02, yc1, H - 0.035), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('cassettiera_fondo', (xc0, yc0, 0.03), (xc1, yc1, 0.05), 'grigio_armadio', smussa=0.004))
    p.append(C.box_da('cassettiera_schiena', (xc0, yc1 - 0.02, 0.03), (xc1, yc1, H - 0.035), 'grigio_armadio', smussa=0.004))
    p.append(C.box_da('zoccolo', (-L / 2 + 0.02, -P / 2 + 0.08, 0), (L / 2 - 0.02, P / 2 - 0.02, 0.06), 'ferro_scuro', smussa=0.006))
    # piano con il bordo arrotondato davanti
    p.append(C.box_da('piano', (-L / 2 - 0.02, -P / 2 - 0.03, H - 0.035), (L / 2 + 0.02, P / 2 + 0.01, H), 'legno_chiaro', smussa=0.012, seg=3))
    p.append(C.cil('bordo', 0.02, L + 0.04, (0, -P / 2 - 0.03, H - 0.018), 'plastica_nera', asse='X', seg=10))
    # ripiano dei monitor in fondo al banco
    zr = H + 0.12
    p.append(C.box_da('ripiano', (-L / 2 + 0.02, P / 2 - 0.24, zr - 0.025), (L / 2 - 0.02, P / 2 - 0.01, zr), 'grigio_armadio', smussa=0.008))
    for x in (-L / 2 + 0.06, 0, L / 2 - 0.06):
        p.append(C.box_da(f'mensola{x}', (x - 0.02, P / 2 - 0.23, H), (x + 0.02, P / 2 - 0.02, zr - 0.025), 'ferro_scuro', smussa=0.006))
    # tre monitor, quelli di lato un po' girati verso l'agente; ogni schermo diviso in quattro inquadrature
    for k, (x, rz) in enumerate(((-0.52, -16), (0.0, 0), (0.52, 16))):
        r = math.radians(rz)
        cy = P / 2 - 0.13
        def pt(dx, dy, dz):
            return (x + dx * math.cos(r) - dy * math.sin(r), cy + dx * math.sin(r) + dy * math.cos(r), dz)
        p.append(C.box(f'monitor_piede{k}', (0.18, 0.12, 0.02), pt(0, 0.0, zr + 0.01), 'plastica_nera', smussa=0.008, rot=(0, 0, r)))
        p.append(C.box(f'monitor_collo{k}', (0.04, 0.03, 0.1), pt(0, 0.02, zr + 0.06), 'plastica_nera', smussa=0.01, rot=(0, 0, r)))
        p.append(C.box(f'monitor{k}', (0.48, 0.05, 0.31), pt(0, 0.0, zr + 0.24), 'plastica_nera', smussa=0.015, seg=2, rot=(0, 0, r)))
        p.append(C.box(f'schermo{k}', (0.43, 0.008, 0.26), pt(0, -0.026, zr + 0.245), 'schermo_acceso', smussa=0.003, seg=1, rot=(0, 0, r)))
        p.append(C.box(f'divisione_v{k}', (0.008, 0.01, 0.26), pt(0, -0.029, zr + 0.245), 'schermo', smussa=0, rot=(0, 0, r)))
        p.append(C.box(f'divisione_o{k}', (0.43, 0.01, 0.008), pt(0, -0.029, zr + 0.245), 'schermo', smussa=0, rot=(0, 0, r)))
        # una sagoma (una porta, un corridoio) in ogni riquadro
        for j, (dx, dz) in enumerate(((-0.11, 0.065), (0.11, 0.065), (-0.11, -0.065), (0.11, -0.065))):
            w, h = ((0.06, 0.09), (0.12, 0.03), (0.03, 0.1), (0.09, 0.06))[(j + k) % 4]
            p.append(C.box(f'sagoma{k}{j}', (w, 0.006, h), pt(dx, -0.029, zr + 0.245 + dz - 0.01), 'azzurro', smussa=0, rot=(0, 0, r)))
        p.append(C.sfera(f'led_monitor{k}', 0.005, pt(0.2, -0.027, zr + 0.1), 'led_verde', seg=8))

    # pulsantiera inclinata, a destra davanti all'agente
    xc, prof, larg = 0.18, 0.30, 0.62
    zc = H + 0.07
    c = (xc, -P / 2 + 0.2, zc)
    p.append(C.box('pulsantiera', (larg, prof, 0.12), _sul_pannello(c, 0, 0, -0.06), 'ferro_scuro', smussa=0.015, seg=2, rot=(A, 0, 0)))
    p.append(C.box('pannello', (larg - 0.04, prof - 0.04, 0.01), _sul_pannello(c, 0, 0, 0.002), 'ferro_medio', smussa=0.004, seg=1, rot=(A, 0, 0)))
    p.append(C.box_da('pulsantiera_base', (c[0] - larg / 2 + 0.01, c[1] - 0.12, H), (c[0] + larg / 2 - 0.01, c[1] + 0.12, H + 0.04), 'ferro_scuro', smussa=0.01))
    # targhette sopra i pulsanti, selettore a chiave e altoparlante del citofono
    posti = []
    for riga, v in enumerate((0.065, -0.06)):
        for col in range(3):
            x = -0.2 + col * 0.12
            posti.append((x, v))
            p.append(C.box(f'targhetta{riga}{col}', (0.07, 0.025, 0.006), _sul_pannello(c, x, v + 0.048, 0.007), 'd7_targhetta_verde' if riga == 0 else 'd7_targhetta_rossa', smussa=0.003, seg=1, rot=(A, 0, 0)))
    p.append(C.cil('chiave_ghiera', 0.02, 0.012, _sul_pannello(c, 0.2, 0.075, 0.008), 'acciaio_anello', smussa=0.003, seg=12))
    p.append(C.box('chiave', (0.01, 0.04, 0.025), _sul_pannello(c, 0.2, 0.075, 0.025), 'ottone', smussa=0.004, rot=(A, 0, math.radians(30))))
    for k in range(4):
        p.append(C.box(f'griglia{k}', (0.008, 0.06, 0.004), _sul_pannello(c, -0.27 + k * 0.016, 0.0, 0.008), 'inchiostro', smussa=0, rot=(A, 0, 0)))
    # microfono del citofono a collo d'oca
    xm = -0.25
    p.append(C.cil('micro_base', 0.06, 0.03, (xm, -P / 2 + 0.2, H + 0.015), 'plastica_nera', smussa=0.01, seg=16))
    p.append(C.cil('micro_tasto', 0.018, 0.012, (xm + 0.02, -P / 2 + 0.165, H + 0.034), 'plastica_rossa', smussa=0.004, seg=10))
    p.append(C.tubo('micro_collo', [(xm, -P / 2 + 0.2, H + 0.03), (xm, -P / 2 + 0.22, H + 0.2), (xm + 0.02, -P / 2 + 0.16, H + 0.32), (xm + 0.04, -P / 2 + 0.08, H + 0.33)], 0.008, 'ferro_scuro'))
    p.append(C.cil('micro_testa', 0.018, 0.06, (xm + 0.045, -P / 2 + 0.07, H + 0.325), 'plastica_nera', asse='Y', smussa=0.008, seg=12))
    # telefono e registro delle entrate
    xt = -0.6
    p.append(C.box('telefono', (0.2, 0.22, 0.05), (xt, -P / 2 + 0.2, H + 0.025), 'plastica_grigia', smussa=0.02, seg=2, rot=(0, 0, 0.15)))
    p.append(C.box('cornetta', (0.2, 0.05, 0.04), (xt, -P / 2 + 0.25, H + 0.07), 'plastica_nera', smussa=0.018, seg=2, rot=(0, 0, 0.15)))
    for j in range(3):
        for i in range(3):
            p.append(C.box(f'tastino{i}{j}', (0.02, 0.02, 0.008), (xt - 0.025 + i * 0.026 + 0.005 * j, -P / 2 + 0.14 + j * 0.022, H + 0.052), 'plastica_bianca', smussa=0.003, seg=1, rot=(0, 0, 0.15)))
    p.append(C.box('registro', (0.32, 0.24, 0.03), (-0.2, -P / 2 + 0.36, H + 0.015), 'cartella_rossa', smussa=0.008, rot=(0, 0, -0.08)))
    p.append(C.box('registro_pagine', (0.31, 0.225, 0.022), (-0.2, -P / 2 + 0.355, H + 0.017), 'carta', smussa=0.004, rot=(0, 0, -0.08)))
    p.append(C.tubo('penna', [(-0.42, -P / 2 + 0.33, H + 0.008), (-0.3, -P / 2 + 0.25, H + 0.008)], 0.006, 'plastica_blu'))
    bancone = C.unisci('D7_Bancone', p)

    # pulsanti mobili
    pulsanti = []
    cols = ['plastica_verde'] * 3 + ['plastica_rossa', 'plastica_gialla', 'plastica_blu']
    for k, (x, v) in enumerate(posti):
        b = _pulsante(f'D7_Pulsante{k + 1}', cols[k])
        b.location = _sul_pannello(c, x, v, 0.007)
        b.rotation_euler = (A, 0, 0)
        C.figlio(b, bancone)
        pulsanti.append(b)
    al = _pulsante('D7_Allarme', 'plastica_rossa', r=0.034, alto=0.045, collare='plastica_gialla')
    al.location = _sul_pannello(c, 0.2, -0.05, 0.007)
    al.rotation_euler = (A, 0, 0)
    C.figlio(al, bancone)
    cassetti = _cassetti(bancone)

    cont = []
    if contorno:
        cont = C.plastico(-1.05, -0.75, 1.05, 0.55, muri=('E',), alto=1.6, zoccolo=1.0)
        # il vetro della portineria sopra il muretto di fondo
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('muretto', (-1.05, 0.55, 0), (1.17, 0.67, 0.95), 'intonaco', smussa=0.01))
        cont.append(C.box_da('muretto_zoccolo', (-1.05, 0.544, 0), (1.05, 0.55, 0.95), 'zoccolo', smussa=0))
        cont.append(C.box_da('davanzale', (-1.05, 0.53, 0.95), (1.17, 0.69, 0.99), 'ferro_scuro', smussa=0.008))
        cont.append(C.box_da('vetro', (-1.05, 0.59, 0.99), (1.05, 0.62, 1.6), 'vetro_blindato', smussa=0.004))
        cont.append(C.box_da('telaio_alto', (-1.05, 0.57, 1.6), (1.17, 0.64, 1.65), 'ferro_scuro', smussa=0.008))
    yc = [c.location.y for c in cassetti]

    def posa(aperto):
        def f():
            for c, y, d in zip(cassetti, yc, (0.32, 0.2, 0.1)):
                c.location.y = y - (d if aperto else 0)
        return f

    tutti = [bancone] + pulsanti + [al] + cassetti + cont
    return {
        'nome': NOME, 'radici': [bancone], 'contorno': cont,
        'pezzi': {**{f'pulsante{k + 1}': b for k, b in enumerate(pulsanti)}, 'allarme': al,
                  **{f'cassetto_{k + 1}': c for k, c in enumerate(cassetti)}},
        'viste': [dict(nome='', azimut=-28, quota=30, lente=50, posa=posa(False), inquadra=tutti, margine=0.94, lato=(1200, 1000)),
                  dict(nome='aperto', azimut=-22, quota=42, lente=50, posa=posa(True), inquadra=tutti, margine=0.94, lato=(1200, 1000))],
    }
