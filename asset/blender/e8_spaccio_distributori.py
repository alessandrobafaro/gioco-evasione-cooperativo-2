# E8 · Spaccio e distributori: banco dello spaccio con la grata, e due distributori automatici senza marchio
# (uno di merendine, uno di bevande calde) come quelli della sala visite.
# Dalla pianta: banco 4,80 × 0,50 m sotto la grata (qui un modulo da 2,40 m con la feritoia: due moduli fanno il
# banco intero); distributori 0,75 × 0,60 m.
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; origine a terra al centro dell'ingombro):
#   E8_BancoSpaccio      i detenuti stanno a -Y, lo spacciatore e gli scaffali a +Y; la grata sale fino a 2,40 m
#     E8_Sportello       figlio del banco: lo sportello d'acciaio della feritoia, scorre lungo X da 0 a +0,50 m
#                        (si esporta chiuso)
#   E8_DistributoreSnack davanti verso -Y: vetrina con cinque piani di merendine, tastiera a destra
#     E8_Ribalta         figlia del distributore: la ribalta del vano di prelievo; perno sull'orlo alto,
#                        si spinge dentro ruotando su X da 0 a +60°
#   E8_DistributoreCaffe davanti verso -Y: pannello illustrato, pulsanti, vano del bicchiere illuminato; in basso il
#                        vano dei rifiuti (secchio dei liquidi e cassetto dei fondi), profondo 0,40 m
#     E8_SportelloServizio figlio del distributore del caffè: lo sportello di servizio con la serratura (0,65 × 0,28 m);
#                        perno sull'asse delle cerniere, sullo spigolo davanti a sinistra (x = -0,325, y = -0,292);
#                        si apre ruotando su Z da 0 a -105°
# Il banco ha sul davanti (lato dei detenuti) quattro pannelli di rivestimento fissi, e dal lato dello spaccio è
# chiuso: non ha ante né cassetti. Il pannello frontale dei distributori non si apre.
import math
import random
import comune as C

NOME = 'E8-spaccio-distributori'
C.colori({'e8_interno': ('#F4F1E6', 0.5, 0), 'e8_marrone_caffe': ('#6B4429', 0.6, 0),
          'e8_vetrina': ('#BFE3F0', 0.05, 0, 0.15)})     # vetro più trasparente: le merendine si devono vedere


# ---------------------------------------------------------------- banco dello spaccio
BL, BP, BH, GH = 2.40, 0.50, 1.0, 2.40       # lunghezza, profondità, piano, cima della grata
FW, FH = 0.50, 0.30                          # feritoia


def _banco():
    p = []
    # mobile d'acciaio con il piano inox e il paracolpi
    p.append(C.box_da('mobile', (-BL / 2, -BP / 2 + 0.03, 0.08), (BL / 2, BP / 2, BH - 0.04), 'grigio_armadio', smussa=0.01))
    p.append(C.box_da('zoccolo', (-BL / 2 + 0.02, -BP / 2 + 0.06, 0), (BL / 2 - 0.02, BP / 2 - 0.02, 0.08), 'ferro_scuro', smussa=0.006))
    p.append(C.box_da('piano', (-BL / 2 - 0.01, -BP / 2 - 0.04, BH - 0.04), (BL / 2 + 0.01, BP / 2 + 0.01, BH), 'inox', smussa=0.01, seg=3))
    for k in range(4):
        x = -BL / 2 + (k + 0.5) * BL / 4
        p.append(C.box_da(f'pannello{k}', (x - BL / 8 + 0.04, -BP / 2 + 0.02, 0.16), (x + BL / 8 - 0.04, -BP / 2 + 0.035, BH - 0.12), 'grigio_armadio', smussa=0.01))
    p.append(C.box_da('paracolpi', (-BL / 2, -BP / 2 + 0.01, 0.1), (BL / 2, -BP / 2 + 0.04, 0.14), 'gomma_nera', smussa=0.012))
    # grata: telaio, piatti orizzontali e sbarre, con la feritoia al centro
    yg = 0.0
    zb = BH
    for s in (-1, 1):
        p.append(C.box_da(f'montante{s}', (s * BL / 2 - 0.04 * (s > 0), yg - 0.03, zb), (s * BL / 2 + 0.04 * (s < 0), yg + 0.03, GH), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('traverso_alto', (-BL / 2, yg - 0.03, GH - 0.06), (BL / 2, yg + 0.03, GH), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('traverso_basso', (-BL / 2, yg - 0.03, zb), (BL / 2, yg + 0.03, zb + 0.05), 'ferro_scuro', smussa=0.008))
    for z in (1.62,):
        p.append(C.box_da(f'piatto{z}', (-BL / 2, yg - 0.035, z), (BL / 2, yg + 0.035, z + 0.045), 'ferro_scuro', smussa=0.008))
    # cornice della feritoia
    zf = zb + 0.05
    for s in (-1, 1):
        p.append(C.box_da(f'feritoia_lato{s}', (s * FW / 2 - 0.03 * (s > 0), yg - 0.06, zf), (s * FW / 2 + 0.03 * (s < 0), yg + 0.04, zf + FH), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('feritoia_alto', (-FW / 2 - 0.03, yg - 0.06, zf + FH), (FW / 2 + 0.03, yg + 0.04, zf + FH + 0.05), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('feritoia_soglia', (-FW / 2, yg - 0.2, zb), (FW / 2, yg + 0.2, zb + 0.02), 'inox', smussa=0.006))
    # guide dello sportello, sopra e sotto, sul lato dello spaccio
    for z in (zf - 0.01, zf + FH + 0.005):
        p.append(C.box_da(f'guida{z}', (-FW / 2 - 0.03, yg + 0.04, z), (FW / 2 + FW + 0.06, yg + 0.06, z + 0.02), 'ferro_medio', smussa=0.004))
    n = 0
    x = -BL / 2 + 0.1
    while x < BL / 2 - 0.05:
        n += 1
        z0 = zb + 0.05
        if abs(x) < FW / 2 + 0.05:
            z0 = zf + FH + 0.05
        if not (abs(x) < FW / 2 + 0.03 and z0 < zf + FH):
            p.append(C.cil(f'sbarra{n}', 0.014, GH - 0.06 - z0, (x, yg, (z0 + GH - 0.06) / 2), 'ferro_scuro', seg=8))
        x += 0.12
    # cartello in cima
    p.append(C.box_da('cartello', (-0.42, yg - 0.05, GH + 0.02), (0.42, yg - 0.035, GH + 0.2), 'cartella_gialla', smussa=0.012))
    p.append(C.testo('cartello_scritta', 'SPACCIO', 0.11, 0.008, (0, yg - 0.052, GH + 0.11), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.003))
    for x in (-0.3, 0.3):
        p.append(C.box_da(f'cartello_staffa{x}', (x - 0.02, yg - 0.04, GH - 0.02), (x + 0.02, yg, GH + 0.05), 'ferro_scuro', smussa=0.005))
    # dal lato dello spaccio: registro dei conti, calcolatrice, pacchi di caffè, stecche e bustine
    yi = BP / 4
    for sgn in (-1, 1):
        p.append(C.box(f'registro{sgn}', (0.2, 0.28, 0.02), (-0.55 + sgn * 0.102, yi, BH + 0.012), 'carta', smussa=0.004, seg=1, rot=(0, sgn * math.radians(-3), 0)))
        for r in range(5):
            p.append(C.box(f'righe{sgn}{r}', (0.16, 0.006, 0.002), (-0.55 + sgn * 0.102, yi + 0.1 - r * 0.045, BH + 0.023), 'inchiostro', smussa=0, rot=(0, sgn * math.radians(-3), 0)))
    p.append(C.box('registro_copertina', (0.42, 0.295, 0.008), (-0.55, yi, BH + 0.004), 'cartella_azzurra', smussa=0.003, seg=1))
    p.append(C.box('calcolatrice', (0.1, 0.16, 0.025), (-0.2, yi, BH + 0.012), 'plastica_nera', smussa=0.008, rot=(0, 0, 0.2)))
    p.append(C.box('calcolatrice_display', (0.07, 0.035, 0.004), (-0.192, yi + 0.04, BH + 0.026), 'schermo_verde', smussa=0, rot=(0, 0, 0.2)))
    for k in range(6):
        x = 0.45 + (k % 3) * 0.1
        z = BH + 0.065 + (k // 3) * 0.13
        p.append(C.box(f'caffe{k}', (0.085, 0.06, 0.13), (x, yi + 0.02, z), 'rosso_etichetta', smussa=0.008, seg=1))
        p.append(C.box(f'caffe_fascia{k}', (0.087, 0.062, 0.03), (x, yi + 0.02, z + 0.02), 'ottone', smussa=0.004, seg=1))
    for k in range(3):
        p.append(C.box(f'stecca{k}', (0.27, 0.09, 0.05), (0.95, yi + 0.02, BH + 0.025 + k * 0.05), 'bianco_smalto', smussa=0.006, seg=1, rot=(0, 0, 0.05 * (k - 1))))
        p.append(C.box(f'stecca_fascia{k}', (0.272, 0.092, 0.02), (0.95, yi + 0.02, BH + 0.025 + k * 0.05), 'stoffa_rossa', smussa=0.003, seg=1, rot=(0, 0, 0.05 * (k - 1))))
    banco = C.unisci('E8_BancoSpaccio', p)

    # sportello scorrevole della feritoia, sul lato dello spaccio
    q = [C.box_da('sportello', (-FW / 2 - 0.02, yg + 0.04, zf - 0.005), (FW / 2 + 0.02, yg + 0.055, zf + FH + 0.01), 'ferro_medio', smussa=0.006)]
    q.append(C.box_da('sportello_presa', (FW / 2 - 0.08, yg + 0.055, zf + FH / 2 - 0.06), (FW / 2 - 0.04, yg + 0.085, zf + FH / 2 + 0.06), 'ferro_scuro', smussa=0.008))
    sp = C.unisci('E8_Sportello', q, (0, yg + 0.05, zf + FH / 2))
    C.figlio(sp, banco)
    return banco, sp


# ---------------------------------------------------------------- distributori
DW, DP, DH = 0.75, 0.60, 1.83


def _cassa(nome, col, p):
    """Mobile del distributore con lo zoccolo e i piedini."""
    corpo = C.box_da(nome, (-DW / 2, -DP / 2 + 0.02, 0.06), (DW / 2, DP / 2, DH), col, smussa=0.02, seg=3)
    p.append(corpo)
    p.append(C.box_da(nome + '_zoccolo', (-DW / 2 + 0.03, -DP / 2 + 0.05, 0), (DW / 2 - 0.03, DP / 2 - 0.03, 0.07), 'ferro_scuro', smussa=0.008))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'{nome}_piede{sx}{sy}', 0.025, 0.04, (sx * (DW / 2 - 0.06), sy * (DP / 2 - 0.08), 0.02), 'gomma_nera', seg=8))
    return corpo


def _snack():
    p = []
    rnd = random.Random(4)
    corpo = _cassa('cassa', 'ferro_scuro', p)
    yf = -DP / 2 + 0.02
    # vetrina a sinistra: nicchia chiara profonda 0,30 m, piani con le etichette dei prezzi, merendine, vetro
    x0, x1, z0, z1 = -DW / 2 + 0.05, DW / 2 - 0.22, 0.52, DH - 0.12
    yv = yf + 0.3
    C.buca(corpo, 'nicchia', (x1 - x0, 0.6, z1 - z0), ((x0 + x1) / 2, yv - 0.3, (z0 + z1) / 2))
    p.append(C.box_da('vano', (x0, yv - 0.005, z0), (x1, yv + 0.01, z1), 'e8_interno', smussa=0.0))
    for nome, a, b in (('sx', (x0 - 0.025, z0 - 0.025), (x0, z1 + 0.025)), ('dx', (x1, z0 - 0.025), (x1 + 0.025, z1 + 0.025)),
                       ('basso', (x0, z0 - 0.025), (x1, z0)), ('alto', (x0, z1), (x1, z1 + 0.025))):
        p.append(C.box_da(f'cornice_{nome}', (a[0], yf - 0.022, a[1]), (b[0], yf + 0.004, b[1]), 'arancio', smussa=0.006))
    cols = ['plastica_rossa', 'plastica_gialla', 'plastica_blu', 'plastica_verde', 'plastica_arancio', 'cartella_azzurra', 'e8_marrone_caffe', 'bianco_smalto']
    for r in range(5):
        z = z0 + 0.02 + r * (z1 - z0 - 0.04) / 5
        p.append(C.box_da(f'piano{r}', (x0, yf + 0.01, z - 0.012), (x1, yv, z + 0.004), 'plastica_grigia', smussa=0.003))
        for c in range(4):
            x = x0 + 0.05 + c * (x1 - x0 - 0.1) / 3
            col = cols[rnd.randrange(len(cols))]
            alto = rnd.uniform(0.1, 0.14)
            # una spirale (due spire) e la merendina appoggiata davanti
            p.append(C._oggetto(f'spira{r}{c}', C._toro(0.035, 0.004, 10, 4), 'acciaio_anello', (x, yf + 0.16, z + 0.04), (math.pi / 2, 0, 0), 0, 1))
            p.append(C.box(f'merendina{r}{c}', (0.085, 0.04, alto), (x, yf + 0.06, z + 0.004 + alto / 2), col, smussa=0.014, seg=2, rot=(math.radians(-8), 0, 0)))
            p.append(C.box(f'prezzo{r}{c}', (0.04, 0.004, 0.015), (x, yf + 0.008, z - 0.004), 'targhetta', smussa=0, seg=1))
    p.append(C.box_da('vetro', (x0, yf - 0.012, z0), (x1, yf - 0.006, z1), 'e8_vetrina', smussa=0.002))
    # colonna dei comandi a destra
    xc = DW / 2 - 0.11
    p.append(C.box_da('pannello', (xc - 0.08, yf - 0.02, 0.5), (xc + 0.08, yf + 0.004, DH - 0.12), 'plastica_grigia', smussa=0.01))
    p.append(C.box_da('display', (xc - 0.06, yf - 0.025, 1.45), (xc + 0.06, yf - 0.018, 1.53), 'schermo_verde', smussa=0.003))
    for i in range(3):
        for j in range(4):
            p.append(C.box(f'tasto{i}{j}', (0.03, 0.012, 0.025), (xc - 0.038 + i * 0.038, yf - 0.024, 1.38 - j * 0.04), 'plastica_bianca', smussa=0.004, seg=1))
    p.append(C.box_da('gettoniera', (xc - 0.03, yf - 0.03, 1.08), (xc + 0.03, yf - 0.018, 1.16), 'acciaio_anello', smussa=0.006))
    p.append(C.box('fessura', (0.006, 0.01, 0.04), (xc, yf - 0.032, 1.12), 'inchiostro', smussa=0))
    p.append(C.box_da('resto', (xc - 0.045, yf - 0.035, 0.86), (xc + 0.045, yf - 0.018, 0.94), 'ferro_scuro', smussa=0.008))
    # vano di prelievo (la ribalta è a parte)
    p.append(C.box_da('prelievo_cornice', (-DW / 2 + 0.05, yf - 0.03, 0.18), (DW / 2 - 0.22, yf + 0.002, 0.42), 'plastica_nera', smussa=0.012))
    p.append(C.box_da('fascia', (-DW / 2 - 0.004, yf - 0.006, 0.45), (DW / 2 + 0.004, DP / 2 + 0.004, 0.48), 'arancio', smussa=0.006))
    dist = C.unisci('E8_DistributoreSnack', p)
    q = [C.box_da('ribalta', (-DW / 2 + 0.07, yf - 0.036, 0.2), (DW / 2 - 0.24, yf - 0.026, 0.4), 'ferro_scuro', smussa=0.006)]
    q.append(C.box_da('ribalta_presa', (-0.12, yf - 0.05, 0.22), (0.02, yf - 0.036, 0.25), 'plastica_grigia', smussa=0.006))
    rib = C.unisci('E8_Ribalta', q, (0, yf - 0.031, 0.4))
    C.figlio(rib, dist)
    return dist, rib


def _caffe():
    p = []
    corpo = _cassa('cassa', 'bianco_smalto', p)
    yf = -DP / 2 + 0.02
    # pannello illustrato: tazzina fumante su fondo marrone
    x0, x1, z0, z1 = -DW / 2 + 0.05, DW / 2 - 0.22, 0.95, DH - 0.1
    p.append(C.box_da('pannello', (x0, yf - 0.02, z0), (x1, yf + 0.004, z1), 'e8_marrone_caffe', smussa=0.012))
    xm, zm = (x0 + x1) / 2, (z0 + z1) / 2 - 0.05
    p.append(C.tornio('tazzina', [(0.0, zm - 0.09), (0.08, zm - 0.09), (0.11, zm - 0.02), (0.12, zm + 0.08)], (xm, yf - 0.05, 0), 'bianco_smalto', seg=20))
    # il caffè sporge 2 mm dall'orlo della tazzina (a filo, il disco e il fondo bianco si contenderebbero i pixel)
    p.append(C.cil('caffe', 0.115, 0.01, (xm, yf - 0.05, zm + 0.077), 'cibo', seg=20))
    p.append(C.toro('manico', 0.04, 0.012, (xm + 0.12, yf - 0.05, zm), 'bianco_smalto', rot=(math.pi / 2, 0, 0), seg=14))
    p.append(C.cil('piattino', 0.16, 0.016, (xm, yf - 0.05, zm - 0.1), 'bianco_smalto', smussa=0.006, seg=20))
    for k, dx in enumerate((-0.05, 0.0, 0.05)):
        p.append(C.tubo(f'fumo{k}', [(xm + dx, yf - 0.03, zm + 0.12), (xm + dx + 0.025, yf - 0.03, zm + 0.18), (xm + dx - 0.02, yf - 0.03, zm + 0.24), (xm + dx + 0.01, yf - 0.03, zm + 0.29)], 0.009, 'bianco_smalto', seg=6))
    # colonna dei pulsanti delle bevande, a destra, con le etichette colorate
    xc = DW / 2 - 0.11
    p.append(C.box_da('colonna', (xc - 0.085, yf - 0.02, 0.5), (xc + 0.085, yf + 0.004, DH - 0.1), 'plastica_grigia', smussa=0.01))
    p.append(C.box_da('display', (xc - 0.06, yf - 0.025, 1.52), (xc + 0.06, yf - 0.018, 1.6), 'schermo_verde', smussa=0.003))
    etich = ['e8_marrone_caffe', 'cartella_gialla', 'bianco_smalto', 'cibo', 'cartella_rossa', 'plastica_verde']
    for j in range(6):
        z = 1.42 - j * 0.07
        p.append(C.box(f'etichetta{j}', (0.09, 0.006, 0.045), (xc - 0.025, yf - 0.022, z), etich[j], smussa=0.004, seg=1))
        p.append(C.cil(f'pulsante{j}', 0.016, 0.014, (xc + 0.05, yf - 0.024, z), 'plastica_blu', asse='Y', smussa=0.004, seg=10))
    p.append(C.box_da('gettoniera', (xc - 0.03, yf - 0.03, 0.88), (xc + 0.03, yf - 0.018, 0.96), 'acciaio_anello', smussa=0.006))
    p.append(C.box('fessura', (0.006, 0.01, 0.04), (xc, yf - 0.032, 0.92), 'inchiostro', smussa=0))
    p.append(C.box_da('resto', (xc - 0.045, yf - 0.035, 0.68), (xc + 0.045, yf - 0.018, 0.76), 'ferro_scuro', smussa=0.008))
    # vano del bicchiere illuminato, con un bicchierino pronto
    vx0, vx1, vz0, vz1 = -0.2, 0.06, 0.48, 0.8
    p.append(C.box_da('vano_cornice', (vx0 - 0.03, yf - 0.03, vz0 - 0.03), (vx1 + 0.03, yf + 0.002, vz1 + 0.03), 'plastica_nera', smussa=0.012))
    p.append(C.box_da('vano_luce', (vx0, yf - 0.034, vz0 + 0.02), (vx1, yf - 0.03, vz1), 'luce_gialla', smussa=0.004))
    p.append(C.box_da('vano_griglia', (vx0, yf - 0.1, vz0), (vx1, yf - 0.03, vz0 + 0.02), 'ferro_medio', smussa=0.004))
    p.append(C.tornio('bicchierino', [(0.0, vz0 + 0.02), (0.025, vz0 + 0.02), (0.033, vz0 + 0.11), (0.031, vz0 + 0.11)], ((vx0 + vx1) / 2, yf - 0.065, 0), 'plastica_bianca', seg=12))
    p.append(C.cil('bicchierino_caffe', 0.029, 0.004, ((vx0 + vx1) / 2, yf - 0.065, vz0 + 0.1), 'e8_marrone_caffe', seg=12))
    # dietro lo sportello di servizio: il vano dei rifiuti, scavato nel mobile (il foro esce dal davanti e si ferma
    # a 0,40 m di profondità: verificato che il .glb lo tiene vuoto), con il secchio dei liquidi e il cassetto dei fondi
    vx0, vx1, vz0, vz1 = -DW / 2 + 0.07, DW / 2 - 0.07, 0.14, 0.38
    C.buca(corpo, 'vano_rifiuti', (vx1 - vx0, 0.42 * 2, vz1 - vz0), ((vx0 + vx1) / 2, yf, (vz0 + vz1) / 2))
    p.append(C.box_da('vano_fondo', (vx0, yf + 0.405, vz0), (vx1, yf + 0.42, vz1), 'ferro_medio', smussa=0))
    p.append(C.tornio('secchio', [(0.0, vz0), (0.085, vz0), (0.095, vz0 + 0.2), (0.09, vz0 + 0.2), (0.08, vz0 + 0.012), (0.0, vz0 + 0.012)], (-0.15, yf + 0.2, 0), 'plastica_grigia', seg=14))
    p.append(C.cil('secchio_liquido', 0.083, 0.004, (-0.15, yf + 0.2, vz0 + 0.1), 'e8_marrone_caffe', seg=14))
    p.append(C.box_da('cassetto_fondi', (0.0, yf + 0.06, vz0), (0.26, yf + 0.36, vz0 + 0.16), 'plastica_nera', smussa=0.008))
    p.append(C.box_da('fondi', (0.015, yf + 0.075, vz0 + 0.16), (0.245, yf + 0.345, vz0 + 0.17), 'e8_marrone_caffe', smussa=0.004, seg=1))
    p.append(C.box_da('fascia', (-DW / 2 - 0.004, yf - 0.006, DH - 0.06), (DW / 2 + 0.004, DP / 2 + 0.004, DH - 0.03), 'e8_marrone_caffe', smussa=0.006))
    caffe = C.unisci('E8_DistributoreCaffe', p)
    # sportello di servizio con la serratura, in basso: si apre sulle cerniere a sinistra
    q = [C.box_da('servizio', (-DW / 2 + 0.05, yf - 0.012, 0.12), (DW / 2 - 0.05, yf + 0.002, 0.4), 'bianco_smalto', smussa=0.008)]
    q.append(C.cil('serratura', 0.018, 0.012, (DW / 2 - 0.12, yf - 0.018, 0.3), 'acciaio_anello', asse='Y', smussa=0.004, seg=10))
    for z in (0.16, 0.36):
        q.append(C.cil(f'cerniera{z}', 0.008, 0.04, (-DW / 2 + 0.05, yf - 0.012, z), 'ferro_medio', seg=8))
    sv = C.unisci('E8_SportelloServizio', q, (-DW / 2 + 0.05, yf - 0.012, 0))
    C.figlio(sv, caffe)
    return caffe, sv


def costruisci(contorno=True):
    C.collezione('E8 Spaccio e distributori')
    banco, sp = _banco()
    snack, rib = _snack()
    caffe, sv = _caffe()

    cont = []
    if contorno:
        cont = C.plastico(-1.45, -1.15, 3.35, 0.65, muri=('N', 'W'), alto=2.7, zoccolo=1.2)

    def posa():
        banco.location = (0.0, -0.2, 0)
        sp.location.x = 0.3
        snack.location = (1.75, 0.33, 0)
        caffe.location = (2.6, 0.33, 0)

    def posa_aperto():
        # i distributori da vicino: la ribalta spinta dentro e lo sportello di servizio del caffè aperto
        posa()
        rib.rotation_euler.x = math.radians(60)
        sv.rotation_euler.z = math.radians(-105)

    return {
        'nome': NOME, 'radici': [banco, snack, caffe], 'contorno': cont, 'pezzi': {'sportello': sp, 'ribalta': rib, 'sportello_servizio': sv},
        'viste': [dict(nome='', azimut=22, quota=14, lente=50, posa=posa, inquadra=[banco, sp, snack, rib, caffe, sv] + cont, margine=0.95, lato=(1400, 1000)),
                  dict(nome='aperto', azimut=28, quota=16, lente=50, posa=posa_aperto, inquadra=[snack, rib, caffe, sv], margine=0.9, lato=(1200, 1100))],
    }
