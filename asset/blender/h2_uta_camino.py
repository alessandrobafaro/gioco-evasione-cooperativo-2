# H2 · Tetto basso dell'Ala B (quota +3,50): macchina di trattamento aria (UTA) e camino della cappa della cucina.
# In pianta: UTA 2,50 × 1,60 m; camino con il condotto 0,80 × 0,60 m e il cappello Ø 1,50 m.
# Il camino è una via di fuga: chi sale dalla cappa della cucina esce dallo sportello d'ispezione sul fianco.
#
# Oggetti per il gioco (a terra sul tetto, origine al centro dell'ingombro, davanti verso -Y):
#   H2_UTA          2,50 × 1,60 m, h 1,85 m: pannelli grigi, presa d'aria con le alette, ventilatore sopra, due condotti
#                   che entrano nel tetto (scendono fino a 0,00). La cassa è vuota: dietro le portine due vani profondi
#                   0,70 m, con i filtri a tasche (a sinistra) e il ventilatore con il motore (a destra).
#     H2_Portina_1  figlia dell'UTA: la portina d'ispezione di sinistra, con la targa (x da -0,40 a +0,30, z da 0,42
#                   a 1,68); perno sull'asse delle cerniere a sinistra (x = -0,40, y = -0,835); si apre ruotando su Z
#                   da 0 a -110°
#     H2_Portina_2  figlia dell'UTA: la portina di destra (da x = +0,40 a +1,17); perno sulle sue cerniere a sinistra
#                   (x = +0,40, y = -0,835); si apre ruotando su Z da 0 a -110°
#   H2_Camino       condotto 0,80 × 0,60 m (dentro 0,72 × 0,52: ci passa una persona magra) alto 1,60 m sul tetto,
#                   con il cappello parapioggia; Ø del cappello 1,30 m.
#   H2_Sportello    figlio del camino: lo sportello d'ispezione sul davanti (0,56 × 0,66 m, da 0,75 a 1,41 m).
#                   Perno sulla cerniera verticale a sinistra (x = -0,30); ruota su Z da 0° (chiuso) a -105° (aperto).
import math
import comune as C

NOME = 'H2-uta-camino'
CW, CD, CH = 0.80, 0.60, 1.60       # condotto del camino (sezione esterna) e altezza sul tetto
SPZ = (0.75, 1.41)                  # quota dello sportello
SPX = (-0.28, 0.28)
CERN = (-0.30, -CD / 2 - 0.035)     # cerniera dello sportello (x, y)
PORTINE = ((-0.42, 0.32), (0.38, 1.25 - 0.06))     # portine dell'UTA: da x a x (cerniera a sinistra)
VANI = ((-0.38, 0.28), (0.42, 1.15))                # bocche dei vani dietro le portine, un po' più strette

C.colori({'h2_fuliggine': ('#4A4540', 0.90, 0)})


# ---------------------------------------------------------------- UTA
def _uta():
    p = []
    L, W, H = 2.5, 1.6, 1.5
    z0 = 0.3
    # basamento su profilati e piedini
    for y in (-W / 2 + 0.12, W / 2 - 0.12):
        p.append(C.box_da(f'profilato{y}', (-L / 2 + 0.05, y - 0.06, 0.06), (L / 2 - 0.05, y + 0.06, z0), 'ferro_scuro', smussa=0.01))
        for x in (-L / 2 + 0.2, 0, L / 2 - 0.2):
            p.append(C.box_da(f'piedino{x}{y}', (x - 0.1, y - 0.1, 0), (x + 0.1, y + 0.1, 0.06), 'gomma_nera', smussa=0.01))
    # cassa a pannelli con i profili di alluminio: è un guscio vuoto (cielo, fondo, fianchi, schiena e il pannello
    # davanti con le due bocche delle portine); le giunte stanno tutte sotto i profili. Dietro ogni portina c'è un
    # vano rivestito di lamiera zincata, profondo 0,70 m: i filtri a sinistra, il ventilatore a destra.
    t = 0.03
    p.append(C.box_da('cassa_cielo', (-L / 2, -W / 2, z0 + H - t), (L / 2, W / 2, z0 + H), 'grigio_armadio', smussa=0.015))
    p.append(C.box_da('cassa_fondo', (-L / 2, -W / 2, z0), (L / 2, W / 2, z0 + t), 'grigio_armadio', smussa=0.015))
    for sx in (-1, 1):
        p.append(C.box_da(f'cassa_fianco{sx}', (sx * L / 2 - t * (sx > 0), -W / 2, z0 + t), (sx * L / 2 + t * (sx < 0), W / 2, z0 + H - t), 'grigio_armadio', smussa=0.015))
    p.append(C.box_da('cassa_schiena', (-L / 2 + t, W / 2 - t, z0 + t), (L / 2 - t, W / 2, z0 + H - t), 'grigio_armadio', smussa=0.015))
    davanti = C.box_da('cassa_davanti', (-L / 2 + t, -W / 2, z0 + t), (L / 2 - t, -W / 2 + t, z0 + H - t), 'grigio_armadio', smussa=0.015)
    vz0, vz1, vy1 = z0 + 0.14, z0 + H - 0.14, -W / 2 + 0.7
    for k, (va, vb) in enumerate(VANI):
        C.buca(davanti, f'bocca{k}', (vb - va, 0.2, vz1 - vz0), ((va + vb) / 2, -W / 2 + t / 2, (vz0 + vz1) / 2))
        # rivestimento del vano: fondo, cielo, pareti e schiena
        y0 = -W / 2 + t
        p.append(C.box_da(f'vano{k}_fondo', (va - 0.02, y0, vz0 - 0.02), (vb + 0.02, vy1, vz0), 'acciaio_zincato', smussa=0))
        p.append(C.box_da(f'vano{k}_cielo', (va - 0.02, y0, vz1), (vb + 0.02, vy1, vz1 + 0.02), 'acciaio_zincato', smussa=0))
        for x in (va - 0.02, vb):
            p.append(C.box_da(f'vano{k}_parete{x}', (x, y0, vz0), (x + 0.02, vy1, vz1), 'acciaio_zincato', smussa=0))
        p.append(C.box_da(f'vano{k}_schiena', (va, vy1 - 0.02, vz0), (vb, vy1, vz1), 'acciaio_zincato', smussa=0))
    p.append(davanti)
    # nel vano a sinistra: il telaio con tre filtri a tasche
    va, vb = VANI[0]
    yfi = -W / 2 + 0.38
    p.append(C.box_da('filtri_telaio', (va, yfi - 0.03, vz0), (vb, yfi + 0.03, vz1), 'ferro_medio', smussa=0.006))
    for k in range(3):
        xk = va + 0.04 + k * (vb - va - 0.08) / 3
        wk = (vb - va - 0.08) / 3 - 0.02
        p.append(C.box_da(f'filtro{k}', (xk, yfi - 0.035, vz0 + 0.05), (xk + wk, yfi + 0.25, vz1 - 0.05), 'tela_grezza', smussa=0.03, seg=2))
        for j in range(1, 3):
            p.append(C.box_da(f'filtro_piega{k}{j}', (xk + j * wk / 3 - 0.004, yfi - 0.04, vz0 + 0.06), (xk + j * wk / 3 + 0.004, yfi - 0.03, vz1 - 0.06), 'cartone', smussa=0))
    # nel vano a destra: il ventilatore centrifugo (chiocciola), il motore e la cinghia
    va, vb = VANI[1]
    xv0 = va + 0.33
    zv = (vz0 + vz1) / 2 + 0.05
    p.append(C.cil('chiocciola', 0.3, 0.36, (xv0, -W / 2 + 0.45, zv), 'ferro_medio', asse='Y', smussa=0.03, seg=20))
    p.append(C.cil('chiocciola_bocca', 0.17, 0.04, (xv0, -W / 2 + 0.25, zv), 'ferro_scuro', asse='Y', seg=16))
    p.append(C.box_da('chiocciola_mandata', (xv0 - 0.3, -W / 2 + 0.27, zv + 0.12), (xv0 - 0.04, -W / 2 + 0.63, vz1), 'ferro_medio', smussa=0.01))
    p.append(C.cil('motore', 0.13, 0.3, (vb - 0.15, -W / 2 + 0.45, vz0 + 0.16), 'verde_istituto', asse='Y', smussa=0.02, seg=14))
    p.append(C.box_da('motore_base', (vb - 0.27, -W / 2 + 0.28, vz0), (vb - 0.01, -W / 2 + 0.62, vz0 + 0.03), 'ferro_scuro', smussa=0.006))
    p.append(C.tubo('cinghia', [(xv0 + 0.05, -W / 2 + 0.66, zv - 0.06), (vb - 0.15, -W / 2 + 0.66, vz0 + 0.17)], 0.02, 'gomma_nera', seg=6))
    sez = (-L / 2, -0.45, 0.35, L / 2)
    for x in sez:
        for y in (-W / 2, W / 2):
            p.append(C.box_da(f'profilo_v{x}{y}', (x - 0.035, y - 0.035, z0), (x + 0.035, y + 0.035, z0 + H), 'alluminio', smussa=0.012))
    for z in (z0, z0 + H):
        for y in (-W / 2, W / 2):
            p.append(C.box_da(f'profilo_x{z}{y}', (-L / 2, y - 0.035, z - 0.035), (L / 2, y + 0.035, z + 0.035), 'alluminio', smussa=0.012))
        for x in (-L / 2, L / 2):
            p.append(C.box_da(f'profilo_y{z}{x}', (x - 0.035, -W / 2, z - 0.035), (x + 0.035, W / 2, z + 0.035), 'alluminio', smussa=0.012))
    # portine d'ispezione con le maniglie a leva: oggetti a parte (si aprono), vedi sotto
    yf = -W / 2
    # presa d'aria esterna sul lato -X: cornice, alette inclinate, tettuccio parapioggia
    xs = -L / 2
    p.append(C.box_da('presa_cornice', (xs - 0.06, -0.62, z0 + 0.18), (xs, 0.62, z0 + H - 0.18), 'alluminio', smussa=0.012))
    for k in range(9):
        z = z0 + 0.26 + k * 0.115
        p.append(C.box(f'aletta{k}', (0.08, 1.14, 0.025), (xs - 0.07, 0, z), 'ferro_medio', smussa=0.004, rot=(0, math.radians(35), 0)))
    p.append(C.box('tettuccio', (0.3, 1.36, 0.03), (xs - 0.13, 0, z0 + H - 0.12), 'acciaio_zincato', smussa=0.008, rot=(0, math.radians(-22), 0)))
    for y in (-0.66, 0.66):
        p.append(C.box_da(f'fianchetto{y}', (xs - 0.26, y - 0.012, z0 + H - 0.4), (xs, y + 0.012, z0 + H - 0.08), 'acciaio_zincato', smussa=0.004))
    # ventilatore d'espulsione sopra, con la griglia
    xv, zt = 0.85, z0 + H
    p.append(C.cil('vent_virola', 0.42, 0.24, (xv, 0, zt + 0.12), 'alluminio', smussa=0.015, seg=28))
    p.append(C.cil('vent_fondo', 0.36, 0.02, (xv, 0, zt + 0.22), 'ferro_scuro', seg=28))
    for r in (0.38, 0.26, 0.14):
        p.append(C.toro(f'vent_griglia{r}', r, 0.012, (xv, 0, zt + 0.245), 'ferro_medio', seg=24))
    for a in (0, 90):
        p.append(C.box(f'vent_croce{a}', (0.8, 0.025, 0.025), (xv, 0, zt + 0.245), 'ferro_medio', smussa=0, rot=(0, 0, math.radians(a))))
    p.append(C.cil('vent_mozzo', 0.08, 0.05, (xv, 0, zt + 0.25), 'ferro_scuro', seg=14, smussa=0.01))
    # quadretto elettrico con il sezionatore rosso sul fianco +X
    xe = L / 2
    p.append(C.box_da('quadretto', (xe, -0.35, z0 + 0.55), (xe + 0.14, -0.05, z0 + 0.95), 'plastica_grigia', smussa=0.015))
    p.append(C.box_da('sezionatore_base', (xe + 0.14, -0.27, z0 + 0.68), (xe + 0.16, -0.13, z0 + 0.82), 'giallo_sicurezza', smussa=0.005))
    p.append(C.box_da('sezionatore', (xe + 0.16, -0.22, z0 + 0.72), (xe + 0.2, -0.18, z0 + 0.86), 'rosso_sicurezza', smussa=0.01))
    p.append(C.tubo('cavo', [(xe + 0.07, -0.2, z0 + 0.55), (xe + 0.1, -0.2, z0 - 0.05), (xe + 0.25, -0.1, 0.05), (xe + 0.4, -0.05, 0.03)], 0.02, 'gomma_nera', seg=8))
    # condotti di mandata e ripresa che scendono nel tetto
    for k, x in enumerate((-0.15, 0.6)):
        p.append(C.box_da(f'condotto{k}', (x - 0.25, 0.1, -0.02), (x + 0.25, 0.6, z0), 'acciaio_zincato', smussa=0.008))
        p.append(C.box_da(f'giunto{k}', (x - 0.27, 0.08, z0 - 0.12), (x + 0.27, 0.62, z0 - 0.04), 'gomma_nera', smussa=0.01))
        p.append(C.box_da(f'scossalina{k}', (x - 0.34, 0.01, 0), (x + 0.34, 0.69, 0.05), 'acciaio_zincato', smussa=0.01))
    uta = C.unisci('H2_UTA', p, (0, 0, 0))
    portine = []
    for k, (xa, xb) in enumerate(PORTINE):
        q = [C.box_da(f'portina{k}', (xa + 0.02, yf - 0.02, z0 + 0.12), (xb - 0.02, yf + 0.005, z0 + H - 0.12), 'grigio_armadio', smussa=0.012)]
        for z in (z0 + 0.35, z0 + H - 0.35):
            q.append(C.box_da(f'maniglia{k}{z}', (xb - 0.12, yf - 0.06, z - 0.025), (xb - 0.06, yf - 0.02, z + 0.025), 'inchiostro', smussa=0.008))
            q.append(C.box_da(f'leva{k}{z}', (xb - 0.2, yf - 0.075, z - 0.018), (xb - 0.06, yf - 0.055, z + 0.018), 'inchiostro', smussa=0.006))
        for z in (z0 + 0.3, z0 + H - 0.3):
            q.append(C.box_da(f'cerniera{k}{z}', (xa + 0.02, yf - 0.035, z - 0.05), (xa + 0.06, yf, z + 0.05), 'ferro_medio', smussa=0.006))
        if k == 0:
            # la targa sta sulla portina di sinistra
            q.append(C.box_da('targa', (-0.2, yf - 0.03, z0 + H - 0.3), (0.2, yf - 0.02, z0 + H - 0.16), 'targhetta', smussa=0.006))
            q.append(C.testo('targa_scritta', 'UTA 2', 0.08, 0.004, (0.0, yf - 0.032, z0 + H - 0.23), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002))
        portina = C.unisci(f'H2_Portina_{k + 1}', q, (xa + 0.02, yf - 0.035, 0))
        C.figlio(portina, uta)
        portine.append(portina)
    return uta, portine


# ---------------------------------------------------------------- camino della cappa
def _camino():
    p = []
    a, b = CW / 2, CD / 2
    # zoccolo di cemento e scossalina
    p.append(C.box_da('zoccolo', (-a - 0.12, -b - 0.12, 0), (a + 0.12, b + 0.12, 0.2), 'cemento', smussa=0.02))
    p.append(C.box_da('scossalina', (-a - 0.05, -b - 0.05, 0.2), (a + 0.05, b + 0.05, 0.28), 'acciaio_zincato', smussa=0.01))
    # condotto: quattro pareti di lamiera, cavo dentro, con il foro dello sportello davanti
    t = 0.04
    davanti = C.box_da('parete_davanti', (-a, -b, 0.2), (a, -b + t, CH), 'acciaio_zincato', smussa=0.01)
    C.buca(davanti, 'foro_sportello', (SPX[1] - SPX[0], 0.2, SPZ[1] - SPZ[0]), ((SPX[0] + SPX[1]) / 2, -b, (SPZ[0] + SPZ[1]) / 2))
    p.append(davanti)
    p.append(C.box_da('parete_dietro', (-a, b - t, 0.2), (a, b, CH), 'acciaio_zincato', smussa=0.01))
    for s in (-1, 1):
        p.append(C.box_da(f'parete{s}', (s * a - (t if s > 0 else 0), -b, 0.2), (s * a + (0 if s > 0 else t), b, CH), 'acciaio_zincato', smussa=0.01))
    # dentro è scuro (fodera sottile sulle pareti): il condotto resta vuoto, ci si passa
    p.append(C.box_da('fodera_dietro', (-a + t, b - t - 0.006, 0.2), (a - t, b - t, CH), 'ferro_scuro', smussa=0))
    p.append(C.box_da('fodera_davanti', (-a + t, -b + t, 0.2), (a - t, -b + t + 0.006, CH), 'ferro_scuro', smussa=0))
    for s in (-1, 1):
        p.append(C.box_da(f'fodera{s}', (s * (a - t) - (0.006 if s > 0 else 0), -b + t, 0.2), (s * (a - t) + (0 if s > 0 else 0.006), b - t, CH), 'ferro_scuro', smussa=0))
    # flange di giunzione orizzontali
    for z in (0.62, CH - 0.06):
        p.append(C.box_da(f'flangia{z}', (-a - 0.025, -b - 0.025, z - 0.03), (a + 0.025, b + 0.025, z + 0.03), 'ferro_medio', smussa=0.008))
    # cornice dello sportello, con i quattro galletti
    m = 0.035
    for nome, q0, q1 in (('sx', (SPX[0] - m, SPZ[0] - m), (SPX[0], SPZ[1] + m)), ('dx', (SPX[1], SPZ[0] - m), (SPX[1] + m, SPZ[1] + m)),
                         ('su', (SPX[0], SPZ[1]), (SPX[1], SPZ[1] + m)), ('giu', (SPX[0], SPZ[0] - m), (SPX[1], SPZ[0]))):
        p.append(C.box_da(f'cornice_{nome}', (q0[0], -b - 0.012, q0[1]), (q1[0], -b, q1[1]), 'ferro_medio', smussa=0.005))
    # cappello parapioggia su quattro gambe, con la fuliggine
    zc = CH + 0.3
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box_da(f'gamba{sx}{sy}', (sx * (a - 0.06) - 0.02, sy * (b - 0.06) - 0.02, CH - 0.1), (sx * (a - 0.06) + 0.02, sy * (b - 0.06) + 0.02, zc + 0.04), 'ferro_medio', smussa=0.006))
    p.append(C.tornio('cappello', [(0.0, zc + 0.42), (0.12, zc + 0.38), (0.65, zc + 0.06), (0.65, zc), (0.6, zc - 0.01), (0.1, zc + 0.3), (0.0, zc + 0.32)], (0, 0, 0), 'acciaio_zincato', seg=24))
    p.append(C.toro('cappello_orlo', 0.64, 0.025, (0, 0, zc + 0.03), 'acciaio_zincato', seg=24))
    p.append(C.box_da('fuliggine', (-a + 0.01, -b - 0.004, CH - 0.28), (a - 0.01, b + 0.004, CH - 0.1), 'h2_fuliggine', smussa=0.004))
    # cartello
    p.append(C.box_da('cartello', (-a - 0.004, -0.17, 0.32), (-a + 0.01, 0.17, 0.52), 'giallo_sicurezza', smussa=0.004))
    p.append(C.testo('cartello_scritta', 'CAPPA', 0.07, 0.004, (-a - 0.006, 0, 0.42), (math.pi / 2, 0, -math.pi / 2), 'inchiostro', grassetto=0.0015))
    camino = C.unisci('H2_Camino', p, (0, 0, 0))

    # sportello d'ispezione
    q = []
    y = -b - 0.012
    q.append(C.box_da('pannello', (SPX[0] - 0.03, y - 0.03, SPZ[0] - 0.03), (SPX[1] + 0.03, y, SPZ[1] + 0.03), 'acciaio_zincato', smussa=0.008))
    q.append(C.box_da('rinforzo', (SPX[0] + 0.05, y - 0.04, SPZ[0] + 0.05), (SPX[1] - 0.05, y - 0.03, SPZ[1] - 0.05), 'acciaio_zincato', smussa=0.006))
    for x in (SPX[0] + 0.01, SPX[1] - 0.01):
        for z in (SPZ[0] + 0.01, SPZ[1] - 0.01):
            q.append(C.cil(f'galletto_perno{x}{z}', 0.01, 0.03, (x, y - 0.045, z), 'ferro_medio', asse='Y', seg=8))
            q.append(C.box(f'galletto{x}{z}', (0.06, 0.015, 0.022), (x, y - 0.06, z), 'ferro_medio', smussa=0.006))
    q.append(C.tubo('maniglia', [(SPX[1] - 0.06, y - 0.03, 1.0), (SPX[1] - 0.06, y - 0.08, 1.03), (SPX[1] - 0.06, y - 0.08, 1.15), (SPX[1] - 0.06, y - 0.03, 1.18)], 0.014, 'inchiostro', seg=8))
    for z in (SPZ[0] + 0.1, SPZ[1] - 0.1):
        q.append(C.cil(f'cerniera{z}', 0.018, 0.1, (CERN[0], CERN[1], z), 'ferro_medio', seg=10))
        q.append(C.box_da(f'bandella{z}', (CERN[0], y - 0.035, z - 0.03), (CERN[0] + 0.12, y - 0.025, z + 0.03), 'ferro_medio', smussa=0.004))
    sportello = C.unisci('H2_Sportello', q, (CERN[0], CERN[1], 0))
    C.figlio(sportello, camino)
    return camino, sportello


def costruisci(contorno=True):
    C.collezione('H2 UTA e camino')
    uta, portine = _uta()
    camino, sportello = _camino()

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('tetto', (-2.2, -1.9, -0.12), (3.4, 1.6, 0), 'cemento_scuro', smussa=0.02))
        cont.append(C.box_da('parapetto', (-2.2, 1.6, -0.12), (3.4, 1.85, 0.9), 'intonaco', smussa=0.01))
        cont.append(C.box_da('copertina', (-2.25, 1.55, 0.9), (3.45, 1.9, 0.96), 'cemento', smussa=0.01))

    def posa(aperto=0, portine_aperte=0):
        def f():
            uta.location = (-0.45, 0.35, 0)
            camino.location = (2.45, -0.15, 0)
            sportello.rotation_euler.z = math.radians(-aperto)
            for o, a in zip(portine, (portine_aperte, portine_aperte * 0.8)):
                o.rotation_euler.z = math.radians(-a)
        return f

    return {
        'nome': NOME, 'radici': [uta, camino], 'contorno': cont,
        'pezzi': {'sportello': sportello, 'portina_1': portine[0], 'portina_2': portine[1]},
        'viste': [
            dict(nome='', azimut=-28, quota=20, lente=45, posa=posa(), inquadra=[uta, camino, sportello] + portine + cont, margine=0.95, lato=(1300, 1000)),
            dict(nome='camino-aperto', azimut=24, quota=14, lente=50, posa=posa(105), inquadra=[camino, sportello], margine=0.88, lato=(1000, 1000)),
            dict(nome='aperto', azimut=14, quota=16, lente=45, posa=posa(105, 110), inquadra=[uta, camino, sportello] + portine, margine=0.92, lato=(1300, 1000)),
        ],
    }
