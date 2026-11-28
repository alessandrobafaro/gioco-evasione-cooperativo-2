# E1 · Infermeria: lettino dell'ambulatorio, letto della degenza, paravento e carrello medico.
# Dalla pianta: lettino 0,70 × 1,90 m, letti della degenza 0,90 × 2,00 m, carrello 0,50 × 0,75 m.
#
# Oggetti per il gioco (un kit: le radici sono tutte esportate nell'origine; origine a terra al centro dell'ingombro):
#   E1_Lettino        lungo X, la testa (lo schienale rialzato e il rotolo di carta) verso -X
#   E1_LettoDegenza   lungo X, la testiera verso -X; sponde laterali e ruote con il freno
#   E1_Paravento      tre pannelli di tela su ruote; il pannello centrale è fisso, i due di lato sono figli:
#     E1_PannelloSx   perno sulla cerniera a x = -0,31; ruota su Z da -90° a +90° (positivo = si chiude verso -Y)
#     E1_PannelloDx   perno sulla cerniera a x = +0,31; ruota su Z da -90° a +90° (negativo = si chiude verso -Y)
#                     si esporta disteso, in linea retta
#   E1_Carrello       davanti (cassetti) verso -Y, maniglione a +X
#     E1_Cassetto1…3  figli del carrello, dall'alto in basso; origine al centro del frontale;
#                     si aprono scorrendo verso -Y da 0 a 0,30 m
import math
import comune as C

NOME = 'E1-infermeria-letti'
C.colori({
    'e1_imbottitura': ('#4E8FA6', 0.6, 0),     # similpelle azzurro petrolio del lettino
    'e1_testiera':    ('#9EC3D6', 0.45, 0),    # plastica azzurra delle testiere
    'e1_tela':        ('#BFD9C4', 0.95, 0),    # tela verde chiaro del paravento
})


def _ruota(nome, x, y, r, p, mat='plastica_grigia', zt=None):
    """Ruota piroettante: perno, forcella e ruota; zt = quota dell'attacco sotto il telaio."""
    zt = zt if zt is not None else 2 * r + 0.04
    p.append(C.cil(nome + '_perno', 0.012, zt - 2 * r + 0.01, (x, y, 2 * r + (zt - 2 * r) / 2), 'ferro_medio', seg=8))
    p.append(C.box(nome + '_forcella', (0.022, 2 * r * 0.9, 0.03), (x, y + r * 0.35, 2 * r + 0.005), 'ferro_medio', smussa=0.006, seg=1))
    p.append(C.cil(nome, r, 0.03, (x, y + r * 0.35, r), 'gomma_nera', asse='X', smussa=0.008, seg=12))
    p.append(C.cil(nome + '_mozzo', r * 0.45, 0.034, (x, y + r * 0.35, r), mat, asse='X', smussa=0.003, seg=8))


# ---------------------------------------------------------------- lettino da visita
def _lettino():
    p = []
    L, W, h = 1.90, 0.65, 0.72
    # telaio di tubo bianco: quattro gambe e due traversi bassi
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (L / 2 - 0.1), sy * (W / 2 - 0.06)
            p.append(C.cil(f'gamba{sx}{sy}', 0.02, h - 0.1, (x, y, (h - 0.1) / 2), 'bianco_smalto', smussa=0.006, seg=10))
            p.append(C.cil(f'puntale{sx}{sy}', 0.026, 0.03, (x, y, 0.015), 'gomma_nera', smussa=0.006, seg=10))
        p.append(C.cil(f'traverso{sx}', 0.016, W - 0.12, (sx * (L / 2 - 0.1), 0, 0.18), 'bianco_smalto', asse='Y', seg=8))
    for sy in (-1, 1):
        p.append(C.cil(f'corrente{sy}', 0.016, L - 0.2, (0, sy * (W / 2 - 0.06), 0.18), 'bianco_smalto', asse='X', seg=8))
        p.append(C.box(f'longherone{sy}', (L - 0.1, 0.04, 0.06), (0, sy * (W / 2 - 0.06), h - 0.11), 'bianco_smalto', smussa=0.01))
    # ripiano basso per le lenzuola
    p.append(C.box('ripiano', (L - 0.3, W - 0.14, 0.02), (0.05, 0, 0.19), 'bianco_smalto', smussa=0.006))
    p.append(C.box('lenzuola_piegate', (0.4, 0.35, 0.1), (0.35, 0, 0.25), 'lenzuolo', smussa=0.03, seg=3))
    # imbottitura: parte piana e schienale rialzato verso -X
    lp = 1.25
    xp = L / 2 - lp / 2
    p.append(C.box('base', (L - 0.04, W, 0.04), (0, 0, h - 0.08), 'ferro_medio', smussa=0.01))
    p.append(C.box('cuscino', (lp, W, 0.09), (xp, 0, h - 0.015), 'e1_imbottitura', smussa=0.035, seg=4))
    a = math.radians(22)
    ls = L - lp - 0.02
    xs = xp - lp / 2 - ls / 2 * math.cos(a) + 0.02
    zs = h - 0.015 + ls / 2 * math.sin(a)
    p.append(C.box('schienale', (ls, W, 0.09), (xs, 0, zs), 'e1_imbottitura', smussa=0.035, seg=4, rot=(0, a, 0)))
    p.append(C.box('staffa_schienale', (0.03, W - 0.1, 0.03), (xs - 0.1, 0, h - 0.06), 'ferro_medio', smussa=0.008, rot=(0, 0.6, 0)))
    # rotolo di carta in testa e foglio steso
    xr = -L / 2 - 0.02
    zr = h + 0.02
    for sy in (-1, 1):
        p.append(C.box(f'porta_rotolo{sy}', (0.04, 0.015, 0.12), (xr + 0.02, sy * (W / 2 - 0.02), zr - 0.04), 'bianco_smalto', smussa=0.005))
    p.append(C.cil('rotolo', 0.055, W - 0.06, (xr, 0, zr + 0.02), 'carta', asse='Y', smussa=0.01, seg=14))
    p.append(C.cil('rotolo_anima', 0.02, W - 0.04, (xr, 0, zr + 0.02), 'cartone', asse='Y', seg=8))
    w_c = W - 0.12
    p.append(C.box('carta_schienale', (ls - 0.02, w_c, 0.006), (xs + 0.01 * math.cos(a), 0, zs + 0.047 / math.cos(a)), 'carta', smussa=0.002, seg=1, rot=(0, a, 0)))
    p.append(C.box('carta_piano', (lp - 0.25, w_c, 0.006), (xp - 0.12, 0, h + 0.032), 'carta', smussa=0.002, seg=1))
    return C.unisci('E1_Lettino', p)


# ---------------------------------------------------------------- letto della degenza
def _letto():
    p = []
    L, W = 2.0, 0.9
    zr = 0.12                      # attacco delle ruote
    zt = 0.42                      # telaio del materasso
    # ruote e telaio basso
    for sx in (-1, 1):
        for sy in (-1, 1):
            _ruota(f'ruota{sx}{sy}', sx * (L / 2 - 0.1), sy * (W / 2 - 0.1), 0.05, p, zt=zr)
    p.append(C.box('telaio_basso', (L - 0.16, W - 0.3, 0.06), (0, 0, zr + 0.04), 'bianco_smalto', smussa=0.015))
    for sx in (-1, 1):
        p.append(C.box(f'traverso_basso{sx}', (0.08, W - 0.14, 0.06), (sx * (L / 2 - 0.1), 0, zr + 0.03), 'bianco_smalto', smussa=0.015))
    # colonne di sollevamento
    for sx in (-1, 1):
        p.append(C.box(f'colonna{sx}', (0.1, 0.16, zt - zr - 0.06), (sx * 0.55, 0, (zt + zr) / 2), 'ferro_medio', smussa=0.015))
    # telaio superiore
    for sy in (-1, 1):
        p.append(C.box(f'longherone{sy}', (L - 0.12, 0.04, 0.07), (0, sy * (W / 2 - 0.04), zt), 'bianco_smalto', smussa=0.012))
    # testiera e pediera di plastica azzurra con il corrimano
    for sx, ht in ((-1, 0.98), (1, 0.82)):
        x = sx * (L / 2 - 0.02)
        p.append(C.box(f'pannello{sx}', (0.05, W + 0.02, ht - zt + 0.05), (x, 0, (ht + zt - 0.05) / 2), 'e1_testiera', smussa=0.025, seg=3))
        p.append(C.cil(f'corrimano{sx}', 0.025, W + 0.04, (x, 0, ht + 0.01), 'bianco_smalto', asse='Y', smussa=0.008, seg=12))
        for sy in (-1, 1):
            p.append(C.cil(f'ritto{sx}{sy}', 0.025, ht - zr - 0.05, (x, sy * (W / 2 + 0.01), (ht + zr + 0.05) / 2), 'bianco_smalto', smussa=0.008, seg=12))
    # manovella ai piedi
    p.append(C.cil('manovella_asse', 0.012, 0.08, (L / 2 + 0.04, 0.25, zt - 0.02), 'ferro_medio', asse='X', seg=8))
    p.append(C.box('manovella', (0.02, 0.022, 0.12), (L / 2 + 0.08, 0.25, zt - 0.06), 'ferro_medio', smussa=0.006))
    p.append(C.cil('manovella_presa', 0.016, 0.06, (L / 2 + 0.11, 0.25, zt - 0.11), 'plastica_nera', asse='X', smussa=0.005, seg=8))
    # rete, materasso con lo schienale alzato, cuscino e coperta
    zm = zt + 0.035
    lpiano = 1.3
    xpiano = L / 2 - 0.05 - lpiano / 2
    p.append(C.box('rete', (L - 0.1, W - 0.08, 0.02), (0, 0, zt + 0.025), 'ferro_medio', smussa=0.006))
    p.append(C.box('materasso', (lpiano, W - 0.1, 0.14), (xpiano, 0, zm + 0.07), 'materasso', smussa=0.04, seg=4))
    a = math.radians(30)
    ls = L - 0.1 - lpiano
    xs = xpiano - lpiano / 2 - ls / 2 * math.cos(a) + 0.04
    zs = zm + 0.07 + ls / 2 * math.sin(a)
    p.append(C.box('materasso_schiena', (ls, W - 0.1, 0.14), (xs, 0, zs), 'materasso', smussa=0.04, seg=4, rot=(0, a, 0)))
    # cuscino adagiato sullo schienale: n = normale, t = verso la testa lungo la pendenza
    n, t = (math.sin(a), math.cos(a)), (-math.cos(a), math.sin(a))
    p.append(C.box('cuscino', (0.36, W - 0.3, 0.11), (xs + n[0] * 0.12 + t[0] * 0.1, 0, zs + n[1] * 0.12 + t[1] * 0.1), 'lenzuolo', smussa=0.045, seg=4, rot=(0, a, 0)))
    p.append(C.box('lenzuolo', (lpiano + 0.01, W - 0.08, 0.1), (xpiano + 0.005, 0, zm + 0.1), 'lenzuolo', smussa=0.03, seg=3))
    p.append(C.box('coperta', (lpiano - 0.3, W - 0.05, 0.1), (xpiano + 0.155, 0, zm + 0.108), 'stoffa_blu', smussa=0.03, seg=3))
    p.append(C.box('risvolto', (0.12, W - 0.04, 0.104), (xpiano - lpiano / 2 + 0.22, 0, zm + 0.112), 'lenzuolo', smussa=0.03, seg=3))
    # sponde laterali abbassabili (metà verso la testa)
    for sy in (-1, 1):
        y = sy * (W / 2 + 0.02)
        x0, x1 = -L / 2 + 0.2, -L / 2 + 0.95
        for z in (zt + 0.2, zt + 0.36):
            p.append(C.box(f'sponda{sy}{z}', (x1 - x0, 0.03, 0.04), ((x0 + x1) / 2, y, z), 'bianco_smalto', smussa=0.012))
        for x in (x0 + 0.04, x1 - 0.04):
            p.append(C.box(f'sponda_ritto{sy}{x}', (0.035, 0.03, 0.22), (x, y, zt + 0.26), 'bianco_smalto', smussa=0.01))
        p.append(C.box(f'sponda_attacco{sy}', (0.06, 0.06, 0.08), (x0 + 0.04, sy * (W / 2 - 0.01), zt + 0.08), 'ferro_medio', smussa=0.01))
        p.append(C.box(f'sponda_attacco2{sy}', (0.06, 0.06, 0.08), (x1 - 0.04, sy * (W / 2 - 0.01), zt + 0.08), 'ferro_medio', smussa=0.01))
    # cartella clinica appesa alla pediera
    p.append(C.box('cartella', (0.012, 0.24, 0.3), (L / 2 + 0.035, -0.12, 0.62), 'cartella_azzurra', smussa=0.006))
    p.append(C.box('cartella_foglio', (0.006, 0.2, 0.25), (L / 2 + 0.043, -0.12, 0.61), 'carta', smussa=0.003, seg=1))
    p.append(C.box('cartella_molla', (0.016, 0.1, 0.03), (L / 2 + 0.044, -0.12, 0.75), 'ferro_medio', smussa=0.006))
    return C.unisci('E1_LettoDegenza', p)


# ---------------------------------------------------------------- paravento
LP, HP = 0.60, 1.75          # pannello


def _pannello(nome, xc, p, ruote=True):
    """Telaio di tubo con la tela, centrato in xc lungo X."""
    for s in (-1, 1):
        x = xc + s * (LP / 2 - 0.02)
        p.append(C.cil(f'{nome}_ritto{s}', 0.016, HP - 0.06, (x, 0, 0.06 + (HP - 0.06) / 2), 'inox', smussa=0.005, seg=10))
        p.append(C.sfera(f'{nome}_pomo{s}', 0.022, (x, 0, HP), 'inox', seg=10))
        if ruote:
            _ruota(f'{nome}_ruota{s}', x, 0, 0.025, p, zt=0.07)
    for z in (0.32, HP - 0.06):
        p.append(C.cil(f'{nome}_traverso{z}', 0.014, LP - 0.04, (xc, 0, z), 'inox', asse='X', seg=8))
    # tela un po' arricciata: tre pieghe morbide
    for k in range(3):
        x = xc - LP / 2 + 0.04 + (LP - 0.08) * (k + 0.5) / 3
        p.append(C.box(f'{nome}_tela{k}', ((LP - 0.08) / 3 + 0.01, 0.02 + 0.008 * (k % 2), HP - 0.48), (x, 0.004 * (k % 2), (0.34 + HP - 0.08) / 2), 'e1_tela', smussa=0.008, seg=2))


def _paravento():
    p = []
    _pannello('centro', 0, p)
    centro = C.unisci('E1_Paravento', p)
    xs = LP / 2 + 0.01
    q = []
    _pannello('sx', -xs - LP / 2, q)
    for z in (0.45, HP - 0.3):
        q.append(C.cil(f'cerniera_sx{z}', 0.02, 0.06, (-xs, 0, z), 'ferro_medio', smussa=0.004, seg=10))
    sx = C.unisci('E1_PannelloSx', q, (-xs, 0, 0))
    r = []
    _pannello('dx', xs + LP / 2, r)
    for z in (0.45, HP - 0.3):
        r.append(C.cil(f'cerniera_dx{z}', 0.02, 0.06, (xs, 0, z), 'ferro_medio', smussa=0.004, seg=10))
    dx = C.unisci('E1_PannelloDx', r, (xs, 0, 0))
    C.figlio(sx, centro)
    C.figlio(dx, centro)
    return centro, sx, dx


# ---------------------------------------------------------------- carrello medico
CW, CP, CH = 0.62, 0.46, 0.92


def _carrello():
    p = []
    zb = 0.13                 # fondo del mobile
    for sx in (-1, 1):
        for sy in (-1, 1):
            _ruota(f'ruota{sx}{sy}', sx * (CW / 2 - 0.06), sy * (CP / 2 - 0.06), 0.04, p, zt=zb)
    p.append(C.box_da('mobile', (-CW / 2, -CP / 2 + 0.02, zb), (CW / 2, CP / 2, CH - 0.04), 'bianco_smalto', smussa=0.015, seg=2))
    p.append(C.box_da('paracolpi', (-CW / 2 - 0.015, -CP / 2 + 0.005, zb), (CW / 2 + 0.015, CP / 2 + 0.015, zb + 0.05), 'plastica_grigia', smussa=0.02, seg=3))
    # piano con il bordo rialzato
    p.append(C.box_da('piano', (-CW / 2 - 0.02, -CP / 2 - 0.01, CH - 0.04), (CW / 2 + 0.02, CP / 2 + 0.02, CH - 0.01), 'plastica_grigia', smussa=0.012))
    for sy in (-1, 1):
        p.append(C.box_da(f'bordo{sy}', (-CW / 2 - 0.02, sy * (CP / 2 + 0.005) - 0.015, CH - 0.01), (CW / 2 + 0.02, sy * (CP / 2 + 0.005) + 0.015, CH + 0.03), 'plastica_grigia', smussa=0.01))
    p.append(C.box_da('bordo_sx', (-CW / 2 - 0.02, -CP / 2 - 0.01, CH - 0.01), (-CW / 2 + 0.01, CP / 2 + 0.02, CH + 0.03), 'plastica_grigia', smussa=0.01))
    # maniglione da spingere
    p.append(C.tubo('maniglione', [(CW / 2, -0.15, CH - 0.08), (CW / 2 + 0.07, -0.14, CH - 0.06), (CW / 2 + 0.07, 0.14, CH - 0.06), (CW / 2, 0.15, CH - 0.08)], 0.016, 'inox'))
    # cestino a lato
    p.append(C.box_da('cestino', (-CW / 2 - 0.13, -0.12, CH - 0.34), (-CW / 2 - 0.01, 0.12, CH - 0.12), 'giallo_sicurezza', smussa=0.012))
    p.append(C.box_da('cestino_coperchio', (-CW / 2 - 0.14, -0.13, CH - 0.12), (-CW / 2 - 0.0, 0.13, CH - 0.095), 'plastica_rossa', smussa=0.01))
    # sopra: bacinella reniforme, flaconi, scatola di garze e lo sfigmomanometro
    p.append(C.tornio('bacinella', [(0.0, CH - 0.01), (0.09, CH - 0.01), (0.11, CH + 0.02), (0.1, CH + 0.03)], (-0.12, 0.05, 0), 'inox', seg=16))
    p.append(C.tornio('flacone', [(0.035, CH - 0.01), (0.035, CH + 0.12), (0.016, CH + 0.15), (0.016, CH + 0.17)], (0.16, 0.1, 0), 'plastica_bianca', seg=12))
    p.append(C.cil('flacone_tappo', 0.018, 0.03, (0.16, 0.1, CH + 0.18), 'plastica_rossa', smussa=0.004, seg=10))
    p.append(C.tornio('flacone2', [(0.03, CH - 0.01), (0.03, CH + 0.09), (0.014, CH + 0.11), (0.014, CH + 0.13)], (0.23, 0.0, 0), 'acqua', seg=12))
    p.append(C.cil('flacone2_tappo', 0.016, 0.025, (0.23, 0.0, CH + 0.14), 'plastica_blu', smussa=0.004, seg=10))
    p.append(C.box('garze', (0.16, 0.1, 0.07), (0.08, -0.12, CH + 0.025), 'carta', smussa=0.008, rot=(0, 0, 0.2)))
    p.append(C.box('garze_striscia', (0.162, 0.03, 0.072), (0.08, -0.12, CH + 0.025), 'plastica_blu', smussa=0.004, rot=(0, 0, 0.2)))
    cassetti = []
    hc = (CH - 0.04 - zb - 0.06) / 3
    for k in range(3):
        z0 = CH - 0.05 - (k + 1) * hc
        q = [C.box_da(f'frontale{k}', (-CW / 2 + 0.02, -CP / 2 - 0.004, z0 + 0.006), (CW / 2 - 0.02, -CP / 2 + 0.02, z0 + hc - 0.006), ('azzurro', 'plastica_verde', 'plastica_gialla')[k], smussa=0.012, seg=2)]
        q.append(C.box_da(f'cassetto_scatola{k}', (-CW / 2 + 0.04, -CP / 2 + 0.02, z0 + 0.02), (CW / 2 - 0.04, CP / 2 - 0.04, z0 + hc - 0.03), 'plastica_bianca', smussa=0.006))
        q.append(C.box(f'maniglia{k}', (0.26, 0.03, 0.025), (0, -CP / 2 - 0.02, z0 + hc - 0.04), 'inox', smussa=0.01))
        q.append(C.box(f'etichetta{k}', (0.1, 0.006, 0.04), (0, -CP / 2 - 0.006, z0 + hc / 2 - 0.02), 'targhetta', smussa=0.004, seg=1))
        cas = C.unisci(f'E1_Cassetto{k + 1}', q, (0, -CP / 2, z0 + hc / 2))
        cassetti.append(cas)
    carr = C.unisci('E1_Carrello', p)
    for cas in cassetti:
        C.figlio(cas, carr)
    return carr, cassetti


def costruisci(contorno=True):
    C.collezione('E1 Infermeria')
    lettino = _lettino()
    letto = _letto()
    paravento, psx, pdx = _paravento()
    carrello, cassetti = _carrello()
    radici = [lettino, letto, paravento, carrello]

    cont = []
    if contorno:
        cont = C.plastico(-2.55, -1.2, 2.7, 1.0, muri=('N', 'W'), alto=2.0, zoccolo=1.2)

    def posa():
        lettino.location = (-1.45, 0.55, 0)
        letto.location = (1.5, 0.45, 0)
        paravento.location = (0.0, 0.05, 0)
        paravento.rotation_euler.z = math.radians(-90)
        psx.rotation_euler.z = math.radians(35)
        pdx.rotation_euler.z = math.radians(-35)
        carrello.location = (-0.85, -0.75, 0)
        carrello.rotation_euler.z = math.radians(-10)
        cassetti[0].location.y -= 0.22

    tutti = radici + [psx, pdx] + cassetti + cont
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'pezzi': {'pannello_sx': psx, 'pannello_dx': pdx, **{f'cassetto{k + 1}': c for k, c in enumerate(cassetti)}},
        'viste': [dict(nome='', azimut=26, quota=22, lente=50, posa=posa, inquadra=tutti, margine=0.95, lato=(1400, 1000))],
    }
