# G2 · Quadro elettrico generale (centrale termica) e contatori con la saracinesca generale dell'acqua (locale contatori).
# In pianta: quadro lungo 1,80 m contro il muro ovest della centrale; contatori su 1,80 m di muro nel locale accanto.
# Dal quadro passano le telecamere e le serrature elettriche di tutto l'istituto: la leva lo spegne.
#
# Oggetti per il gioco (due radici):
#   G2_Quadro      armadio a tre scomparti 1,80 × 0,45 × 2,13 m, con la canalina dei cavi che sale fino al soffitto
#                  (3,00 m); origine a terra al centro, davanti verso -Y.
#   G2_Leva        figlia del quadro: la leva generale sul fianco destro (+X). Perno sul mozzo, a 1,30 m da terra.
#                  Ruota su X: 0° = su, acceso (riposo); +180° = giù, spento (passa davanti, verso -Y).
#   G2_Porta_1, G2_Porta_2, G2_Porta_3   figlie del quadro: le tre porte davanti, da sinistra (1: con la finestra
#                  sugli interruttori; 2: targa, strumenti e spie; 3: il cartello grande). Cerniere a sinistra:
#                  perno sull'asse delle cerniere (x = -0,875 / -0,285 / 0,315; y = -0,23), verticale. Ruotano su Z
#                  da 0° (chiuse) a -105° (aperte: il bordo con la maniglia viene avanti, verso -Y).
#                  Dentro, tre scomparti con le piastre di fondo arancio: a sinistra le tre file di interruttori
#                  (dietro il vetro della porta), al centro contattori e trasformatore, a destra il sezionatore
#                  generale comandato dalla leva e le sbarre di rame.
#   G2_Contatori   pannello a muro con tre contatori elettrici e il tubo dell'acqua con contatore e saracinesca;
#                  origine sul muro (piano y = 0) a terra, al centro dei 1,80 m; sporge verso -Y.
#   G2_Volantino   figlio dei contatori: il volantino rosso della saracinesca, perno sull'asse dello stelo (verticale).
#                  Ruota su Z; chiudere l'acqua = tre giri in senso orario visto dall'alto (da 0° a -1080°).
import math
import bpy, bmesh
import comune as C

NOME = 'G2-quadro-generale'
W, D, H = 1.80, 0.40, 2.10       # armadio (H con lo zoccolo)
PL = (W / 2 + 0.005, -0.03, 1.30)  # perno della leva, sul fianco +X
SAR = (0.33, -0.11, 0.55)        # saracinesca: centro del corpo sul tubo
ZV = 0.83                        # quota del volantino

C.colori({'g2_porta': ('#C3CACF', 0.50, 0), 'g2_vetro': ('#34495A', 0.05, 0, 0.3)})


# ---------------------------------------------------------------- attrezzi di questo file
def _prisma(nome, punti, spessore, y, mat, smussa=0.0):
    """Lastra con il contorno dato nel piano XZ [(x, z), ...], spessa lungo Y a partire dal piano y verso -Y."""
    bm = bmesh.new()
    giu = [bm.verts.new((x, y, z)) for x, z in punti]
    su = [bm.verts.new((x, y - spessore, z)) for x, z in punti]
    bm.faces.new(giu)
    bm.faces.new(list(reversed(su)))
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((giu[i], giu[j], su[j], su[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, 2)


def _volantino(nome, R, centro, mat='rosso_sicurezza'):
    """Volantino orizzontale a quattro razze (asse Z), con il pomolo per girarlo."""
    x, y, z = centro
    q = [C.toro(nome + '_anello', R, R * 0.15, centro, mat, seg=22),
         C.cil(nome + '_mozzo', R * 0.26, R * 0.45, centro, mat, seg=10, smussa=0.005)]
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        q.append(C.box(f'{nome}_razza{k}', (R, R * 0.17, R * 0.12), (x + R / 2 * math.cos(a), y + R / 2 * math.sin(a), z), mat, smussa=0, rot=(0, 0, a)))
    q.append(C.cil(nome + '_pomolo', R * 0.12, R * 0.5, (x + R, y, z + R * 0.3), 'inchiostro', seg=8, smussa=0.004))
    return q


def _strumento(nome, x, y, z, p, ago):
    """Strumento quadrato da quadro (voltmetro, amperometro) che guarda verso -Y: ago rosso sul fulcro in basso."""
    p.append(C.box_da(nome + '_cassa', (x - 0.075, y - 0.03, z - 0.075), (x + 0.075, y, z + 0.075), 'inchiostro', smussa=0.01))
    p.append(C.box_da(nome + '_faccia', (x - 0.06, y - 0.034, z - 0.06), (x + 0.06, y - 0.03, z + 0.06), 'bianco_smalto', smussa=0))
    a = math.radians(90 + ago)
    zf = z - 0.04
    p.append(C.box(nome + '_ago', (0.085, 0.005, 0.012), (x + 0.042 * math.cos(a), y - 0.037, zf + 0.042 * math.sin(a)), 'rosso_sicurezza', smussa=0, rot=(0, -a, 0)))
    p.append(C.cil(nome + '_fulcro', 0.011, 0.008, (x, y - 0.036, zf), 'inchiostro', asse='Y', seg=8))


def _pericolo(nome, x, z, lato, y, p):
    """Cartello triangolare giallo con il fulmine (pericolo elettrico generico)."""
    h = lato * math.sqrt(3) / 2
    tri = [(x - lato / 2, z - h / 3), (x + lato / 2, z - h / 3), (x, z + 2 * h / 3)]
    p.append(_prisma(nome + '_bordo', tri, 0.008, y, 'inchiostro'))
    k = 0.8
    tri2 = [(x + (px - x) * k, z + (pz - z) * k) for px, pz in tri]
    p.append(_prisma(nome + '_fondo', tri2, 0.004, y - 0.008, 'giallo_sicurezza'))
    s = lato * 0.22
    fulmine = [(x + 0.25 * s, z + 1.05 * s), (x - 0.35 * s, z - 0.05 * s), (x + 0.05 * s, z - 0.05 * s),
               (x - 0.3 * s, z - 1.0 * s), (x + 0.4 * s, z + 0.2 * s), (x + 0.0 * s, z + 0.2 * s), (x + 0.45 * s, z + 1.05 * s)]
    p.append(_prisma(nome + '_fulmine', fulmine, 0.004, y - 0.012, 'inchiostro'))


# ---------------------------------------------------------------- quadro
PORTE = [(-W / 2 + 0.02, -0.31), (-0.29, 0.29), (0.31, W / 2 - 0.02)]   # luce delle tre porte (x0, x1)


def _interruttori(nome, r, x0, x1, z, y, p):
    """Fila di sei interruttori modulari su guida, con il frontale a filo y (verso -Y)."""
    p.append(C.box_da(nome + '_guida', (x0 + 0.1, y + 0.03, z - 0.05), (x1 - 0.15, y + 0.036, z + 0.05), 'ferro_medio', smussa=0))
    for k in range(6):
        x = x0 + 0.13 + k * 0.053
        p.append(C.box_da(f'{nome}{k}', (x - 0.022, y + 0.012, z - 0.045), (x + 0.022, y + 0.03, z + 0.045), 'plastica_bianca', smussa=0.004, seg=1))
        leva = 'plastica_blu' if (r + k) % 4 else 'rosso_sicurezza'
        p.append(C.box_da(f'{nome}_levetta{k}', (x - 0.009, y, z - 0.002), (x + 0.009, y + 0.012, z + 0.022), leva, smussa=0))


def _interno(p):
    """Il vano dietro le porte: armadio fatto di pannelli, due divisori, le piastre di fondo arancio e gli apparecchi."""
    yf, yb = -D / 2, D / 2
    t = 0.02
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * W / 2 - (t if s > 0 else 0), yf, 0.1), (s * W / 2 + (0 if s > 0 else t), yb, H), 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('schiena', (-W / 2 + t, yb - t, 0.1), (W / 2 - t, yb, H), 'grigio_armadio', smussa=0.004))
    p.append(C.box_da('cielo', (-W / 2 + t, yf, H - 0.05), (W / 2 - t, yb - t, H), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('fondo', (-W / 2 + t, yf, 0.1), (W / 2 - t, yb - t, 0.14), 'grigio_armadio', smussa=0.006))
    for x in (-0.3, 0.3):
        p.append(C.box_da(f'divisorio{x}', (x - 0.01, yf, 0.14), (x + 0.01, yb - t, H - 0.05), 'grigio_armadio', smussa=0.004))
    yp = yb - t - 0.012                          # piastre di fondo
    for i, (x0, x1) in enumerate(PORTE):
        p.append(C.box_da(f'piastra{i}', (x0 + 0.04, yp, 0.24), (x1 - 0.04, yb - t, H - 0.12), 'arancio', smussa=0.004))
        # canalina dei cavi in basso e morsettiera
        p.append(C.box_da(f'canalina{i}', (x0 + 0.06, yp - 0.07, 0.5), (x1 - 0.06, yp, 0.58), 'plastica_grigia', smussa=0.006))
        for k in range(int((x1 - x0 - 0.16) / 0.03)):
            x = x0 + 0.09 + k * 0.03
            p.append(C.box_da(f'morsetto{i}{k}', (x - 0.012, yp - 0.05, 0.3), (x + 0.012, yp, 0.4), 'plastica_grigia' if k % 4 else 'giallo_sicurezza', smussa=0, seg=1))
    # scomparto sinistro: il frontalino scuro con le tre file di interruttori, che si vedono dalla finestra della porta
    x0, x1 = PORTE[0]
    yi = yf + 0.004
    p.append(C.box_da('frontalino', (x0 + 0.04, yi + 0.036, 0.95), (x1 - 0.04, yi + 0.044, 1.92), 'schermo', smussa=0.004))
    for r, z in enumerate((1.12, 1.4, 1.68)):
        _interruttori(f'interr{r}', r, x0, x1, z, yi, p)
    # scomparto centrale: contattori sulla guida, un trasformatore, la canalina
    p.append(C.box_da('guida_c', (-0.25, yp - 0.01, 1.36), (0.25, yp, 1.4), 'ferro_medio', smussa=0))
    for k, x in enumerate((-0.17, -0.06, 0.05)):
        p.append(C.box_da(f'contattore{k}', (x - 0.045, yp - 0.12, 1.31), (x + 0.045, yp - 0.01, 1.45), 'plastica_grigia', smussa=0.008, seg=1))
        p.append(C.box_da(f'contattore_fronte{k}', (x - 0.03, yp - 0.126, 1.35), (x + 0.03, yp - 0.12, 1.41), 'plastica_bianca', smussa=0, seg=1))
    p.append(C.box_da('rele', (0.12, yp - 0.1, 1.31), (0.22, yp - 0.01, 1.45), 'plastica_blu', smussa=0.008, seg=1))
    p.append(C.box_da('trasformatore', (-0.14, yp - 0.14, 0.78), (0.14, yp, 1.0), 'ferro_scuro', smussa=0.012))
    p.append(C.box_da('canalina_c', (-0.25, yp - 0.07, 1.6), (0.25, yp, 1.68), 'plastica_grigia', smussa=0.006))
    # scomparto destro: il sezionatore generale (la leva sul fianco lo comanda con l'albero), le sbarre di rame
    p.append(C.box_da('sezionatore', (0.48, -0.1, PL[2] - 0.2), (0.74, yp, PL[2] + 0.17), 'plastica_nera', smussa=0.015))
    p.append(C.box_da('sezionatore_targa', (0.52, -0.106, PL[2] + 0.06), (0.7, -0.1, PL[2] + 0.13), 'giallo_sicurezza', smussa=0, seg=1))
    p.append(C.cil('albero', 0.015, W / 2 - 0.74, ((W / 2 + 0.74) / 2, PL[1], PL[2]), 'ferro_medio', asse='X', seg=8))
    for k in range(3):
        z = 1.78 + k * 0.07
        p.append(C.box_da(f'sbarra{k}', (0.33, 0.08, z), (W / 2 - 0.02, 0.15, z + 0.02), 'rame', smussa=0.003, seg=1))
        for x in (0.4, 0.8):
            p.append(C.box_da(f'isolatore{k}{x}', (x - 0.02, 0.15, z - 0.01), (x + 0.02, yp, z + 0.03), 'rosso_sicurezza', smussa=0))
    for k, x in enumerate((0.53, 0.61, 0.69)):
        p.append(C.cil(f'cavo_sez{k}', 0.022, PL[2] - 0.2 - 0.14, (x, 0.02, (PL[2] - 0.2 + 0.14) / 2), 'gomma_nera', seg=8))
        p.append(C.cil(f'cavo_sbarra{k}', 0.016, 1.78 + k * 0.07 - PL[2] - 0.17, (x, 0.1, (1.78 + k * 0.07 + PL[2] + 0.17) / 2), 'gomma_nera', seg=8))


def _porta(i, x0, x1, extra):
    """Una delle tre porte, con le cerniere a sinistra (x0): perno sull'asse delle cerniere."""
    q = []
    yf = -D / 2
    yp = yf - 0.025
    porta = C.box_da(f'porta{i}', (x0, yp, 0.14), (x1, yf, H - 0.05), 'g2_porta', smussa=0.012)
    q.append(porta)
    for z in (0.45, 1.75):
        q.append(C.cil(f'cerniera{i}{z}', 0.012, 0.09, (x0 + 0.005, yp - 0.005, z), 'ferro_medio', seg=8))
    # maniglia a leva con la serratura
    q.append(C.box_da(f'maniglia_base{i}', (x1 - 0.08, yp - 0.015, 1.02), (x1 - 0.04, yp, 1.18), 'inchiostro', smussa=0.006))
    q.append(C.box_da(f'maniglia{i}', (x1 - 0.075, yp - 0.04, 0.96), (x1 - 0.045, yp - 0.015, 1.14), 'inchiostro', smussa=0.008))
    q.append(C.cil(f'serratura{i}', 0.012, 0.01, (x1 - 0.06, yp - 0.018, 1.155), 'ferro_medio', asse='Y', seg=8))
    # feritoie in basso
    for k in range(4):
        q.append(C.box_da(f'feritoia{i}{k}', (x0 + 0.1, yp - 0.006, 0.26 + k * 0.05), (x1 - 0.1, yp, 0.28 + k * 0.05), 'ferro_scuro', smussa=0.004, seg=1))
    extra(q, porta, x0, x1, yp)
    pr = C.unisci(f'G2_Porta_{i + 1}', q, (x0 + 0.005, yp - 0.005, 0))
    return pr


def _porta_finestra(q, porta, x0, x1, yp):
    """Porta di sinistra: la finestra sugli interruttori, con la cornice e il vetro."""
    xa, xb, za, zb = x0 + 0.09, x1 - 0.14, 1.02, 1.84
    C.buca(porta, 'finestra_foro', (xb - xa, 0.2, zb - za), ((xa + xb) / 2, yp, (za + zb) / 2))
    cornice = C.box_da('finestra_cornice', (x0 + 0.07, yp - 0.012, 1.0), (x1 - 0.12, yp, 1.86), 'ferro_scuro', smussa=0.006)
    C.buca(cornice, 'cornice_foro', (xb - xa, 0.2, zb - za), ((xa + xb) / 2, yp, (za + zb) / 2))
    q.append(cornice)
    q.append(C.box_da('finestra_vetro', (xa - 0.005, yp - 0.008, za - 0.005), (xb + 0.005, yp - 0.004, zb + 0.005), 'g2_vetro', smussa=0))


def _porta_strumenti(q, porta, x0, x1, yp):
    """Porta centrale: targa, strumenti, spie e cartello."""
    q.append(C.box_da('targa', (-0.26, yp - 0.008, 1.84), (0.26, yp, 2.0), 'targhetta', smussa=0.006))
    q.append(C.testo('targa_scritta', 'QUADRO\nGENERALE', 0.06, 0.004, (0, yp - 0.01, 1.92), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0012))
    for k, (x, ago) in enumerate(((-0.17, -25), (0, 10), (0.17, 30))):
        _strumento(f'strumento{k}', x, yp, 1.66, q, ago)
    for k, (x, m) in enumerate(((-0.12, 'led_verde'), (0, 'luce_gialla'), (0.12, 'led_rosso'))):
        q.append(C.cil(f'spia_ghiera{k}', 0.032, 0.02, (x, yp - 0.01, 1.42), 'ferro_medio', asse='Y', smussa=0.004, seg=12))
        q.append(C.sfera(f'spia{k}', 0.024, (x, yp - 0.022, 1.42), m, seg=10, scala=(1, 0.6, 1)))
    _pericolo('pericolo_c', 0.0, 1.2, 0.2, yp, q)


def _porta_cartello(q, porta, x0, x1, yp):
    """Porta di destra: il cartello grande."""
    _pericolo('pericolo_d', (x0 + x1) / 2 - 0.02, 1.55, 0.3, yp, q)


def _quadro():
    p = []
    yf = -D / 2
    p.append(C.box_da('zoccolo', (-W / 2 + 0.02, yf + 0.03, 0), (W / 2 - 0.02, D / 2 - 0.02, 0.1), 'ferro_scuro', smussa=0.01))
    _interno(p)
    p.append(C.box_da('cappello', (-W / 2 - 0.02, yf - 0.025, H - 0.02), (W / 2 + 0.02, D / 2 + 0.02, H + 0.03), 'grigio_armadio', smussa=0.012))
    # fianco destro: piastra gialla della leva con le scritte I e O
    xs = W / 2
    p.append(C.box_da('piastra_leva', (xs, PL[1] - 0.15, PL[2] - 0.15), (xs + 0.02, PL[1] + 0.15, PL[2] + 0.15), 'giallo_sicurezza', smussa=0.01))
    p.append(C.testo('scritta_I', 'I', 0.12, 0.006, (xs + 0.006, PL[1], PL[2] + 0.62), (math.pi / 2, 0, math.pi / 2), 'led_verde', grassetto=0.006))
    p.append(C.testo('scritta_O', 'O', 0.12, 0.006, (xs + 0.006, PL[1], PL[2] - 0.62), (math.pi / 2, 0, math.pi / 2), 'rosso_sicurezza', grassetto=0.006))
    # canalina dei cavi che sale al soffitto
    p.append(C.box_da('canalina_fondo', (-0.62, 0.1, H + 0.03), (-0.22, 0.12, 3.0), 'acciaio_zincato', smussa=0.004))
    for x in (-0.62, -0.24):
        p.append(C.box_da(f'canalina_fianco{x}', (x, -0.02, H + 0.03), (x + 0.02, 0.12, 3.0), 'acciaio_zincato', smussa=0.004))
    for k, x in enumerate((-0.53, -0.43, -0.33)):
        p.append(C.cil(f'cavo{k}', 0.03, 3.0 - H - 0.03, (x, 0.06, (3.0 + H + 0.03) / 2), 'gomma_nera', seg=10))
    quadro = C.unisci('G2_Quadro', p, (0, 0, 0))
    porte = [_porta(i, x0, x1, extra) for i, ((x0, x1), extra) in enumerate(zip(PORTE, (_porta_finestra, _porta_strumenti, _porta_cartello)))]
    for pr in porte:
        C.figlio(pr, quadro)

    # leva generale (parte mobile)
    q = []
    x = PL[0] + 0.02
    q.append(C.cil('mozzo', 0.065, 0.06, (x + 0.03, PL[1], PL[2]), 'ferro_scuro', asse='X', smussa=0.012, seg=16))
    q.append(C.box_da('braccio', (x + 0.04, PL[1] - 0.028, PL[2]), (x + 0.085, PL[1] + 0.028, PL[2] + 0.5), 'ferro_scuro', smussa=0.012))
    q.append(C.cil('impugnatura', 0.038, 0.2, (x + 0.15, PL[1], PL[2] + 0.48), 'rosso_sicurezza', asse='X', smussa=0.012, seg=14))
    q.append(C.sfera('pomo', 0.045, (x + 0.255, PL[1], PL[2] + 0.48), 'rosso_sicurezza', seg=14))
    q.append(C.cil('bullone', 0.03, 0.03, (x + 0.075, PL[1], PL[2]), 'ferro_medio', asse='X', seg=10))
    leva = C.unisci('G2_Leva', q, PL)
    C.figlio(leva, quadro)
    return quadro, leva, porte


# ---------------------------------------------------------------- contatori e acqua
def _contatori():
    p = []
    # tavola dei contatori elettrici
    p.append(C.box_da('tavola', (-0.88, -0.025, 1.12), (0.02, 0, 2.02), 'compensato', smussa=0.008))
    for k, x in enumerate((-0.66, -0.43, -0.2)):
        p.append(C.box_da(f'contatore{k}', (x - 0.09, -0.12, 1.4), (x + 0.09, -0.025, 1.76), 'plastica_grigia', smussa=0.02, seg=3))
        p.append(C.box_da(f'display{k}', (x - 0.06, -0.125, 1.63), (x + 0.06, -0.115, 1.69), 'schermo_verde', smussa=0))
        p.append(C.sfera(f'led{k}', 0.01, (x + 0.05, -0.122, 1.58), 'led_rosso', seg=8))
        p.append(C.box_da(f'coprimorsetti{k}', (x - 0.085, -0.115, 1.25), (x + 0.085, -0.03, 1.4), 'plastica_nera', smussa=0.015))
        p.append(C.cil(f'cavo{k}', 0.018, 0.28, (x, -0.06, 1.9), 'gomma_nera', seg=8))
        p.append(C.cil(f'cavo_basso{k}', 0.018, 0.12, (x, -0.07, 1.19), 'gomma_nera', seg=8))
    p.append(C.box_da('canalina', (-0.86, -0.07, 2.04), (0.0, 0, 2.14), 'plastica_grigia', smussa=0.01))
    p.append(C.box_da('canalina_bassa', (-0.86, -0.07, 1.06), (0.0, 0, 1.13), 'plastica_grigia', smussa=0.01))
    # tubo dell'acqua: sale da terra, corre lungo il muro ed entra nel muro
    r = 0.032
    xa, xb = 0.16, 0.84
    y, z = SAR[1], SAR[2]
    p.append(C.cil('tubo_su', r, z, (xa, y, z / 2), 'azzurro', seg=12))
    p.append(C.cil('tubo_lungo', r, xb - xa, ((xa + xb) / 2, y, z), 'azzurro', asse='X', seg=12))
    for x in (xa, xb):
        p.append(C.sfera(f'curva{x}', r * 1.3, (x, y, z), 'azzurro', seg=12))
    p.append(C.cil('tubo_muro', r, -y, (xb, y / 2, z), 'azzurro', asse='Y', seg=12))
    p.append(C.cil('rosone', 0.06, 0.012, (xb, -0.006, z), 'ferro_medio', asse='Y', seg=14))
    p.append(C.cil('rosone_terra', 0.06, 0.012, (xa, y, 0.006), 'ferro_medio', seg=14))
    for x in (0.25, 0.75):
        p.append(C.box_da(f'collare{x}', (x - 0.02, y, z - 0.045), (x + 0.02, 0, z + 0.045), 'ferro_scuro', smussa=0.006))
    # saracinesca in ottone: corpo, castello e stelo; sopra il volantino (mobile)
    x = SAR[0]
    p.append(C.cil('sar_corpo', 0.065, 0.13, (x, y, z), 'ottone', asse='X', smussa=0.012, seg=16))
    for s in (-1, 1):
        p.append(C.cil(f'sar_dado{s}', 0.048, 0.035, (x + s * 0.08, y, z), 'ottone', asse='X', seg=6))
    p.append(C.cil('sar_castello', 0.042, 0.16, (x, y, z + 0.11), 'ottone', smussa=0.008, seg=12))
    p.append(C.cil('sar_premistoppa', 0.03, 0.05, (x, y, z + 0.21), 'ottone', seg=6))
    p.append(C.cil('sar_stelo', 0.011, ZV - z - 0.2, (x, y, (ZV + z + 0.2) / 2), 'ferro_medio', seg=8))
    # contatore dell'acqua con il coperchio blu alzato
    x = 0.6
    p.append(C.cil('cont_corpo', 0.05, 0.16, (x, y, z), 'ottone', asse='X', smussa=0.01, seg=14))
    for s in (-1, 1):
        p.append(C.cil(f'cont_dado{s}', 0.045, 0.03, (x + s * 0.1, y, z), 'ottone', asse='X', seg=6))
    p.append(C.cil('cont_testa', 0.075, 0.06, (x, y, z + 0.07), 'ottone', smussa=0.01, seg=18))
    p.append(C.cil('cont_quadrante', 0.06, 0.005, (x, y, z + 0.1), 'bianco_smalto', seg=18))
    p.append(C.box('cont_ago', (0.05, 0.006, 0.004), (x + 0.01, y - 0.01, z + 0.104), 'rosso_sicurezza', smussa=0, rot=(0, 0, 0.6)))
    p.append(C.cil('cont_coperchio', 0.078, 0.014, (x, y + 0.083, z + 0.175), 'plastica_blu', asse='Y', smussa=0.004, seg=18))
    # cartello ACQUA
    p.append(C.box_da('cartello', (0.2, -0.012, 1.0), (0.48, 0, 1.12), 'plastica_blu', smussa=0.01))
    p.append(C.testo('cartello_scritta', 'ACQUA', 0.06, 0.004, (0.34, -0.014, 1.06), (math.pi / 2, 0, 0), 'bianco_smalto', grassetto=0.002))
    contatori = C.unisci('G2_Contatori', p, (0, 0, 0))

    vol = C.unisci('G2_Volantino', _volantino('volantino', 0.1, (SAR[0], SAR[1], ZV)), (SAR[0], SAR[1], ZV))
    C.figlio(vol, contatori)
    return contatori, vol


def costruisci(contorno=True):
    C.collezione('G2 Quadro generale')
    quadro, leva, porte = _quadro()
    contatori, vol = _contatori()

    cont = []
    if contorno:
        cont = C.plastico(-2.3, -1.25, 2.5, 0.0, muri=('N',), alto=3.0)

    def posa(spento=False, aperto=False):
        def f():
            quadro.location = (-1.0, -D / 2 - 0.03, 0)
            contatori.location.x = 1.45
            leva.rotation_euler.x = math.radians(180 if spento else 0)
            for pr, a in zip(porte, (-100, -95, -105)):
                pr.rotation_euler.z = math.radians(a if aperto else 0)
        return f

    tutti = [quadro, leva, contatori, vol] + porte
    return {
        'nome': NOME, 'radici': [quadro, contatori], 'contorno': cont,
        'pezzi': {'leva': leva, 'volantino': vol, 'porta_1': porte[0], 'porta_2': porte[1], 'porta_3': porte[2]},
        'viste': [
            dict(nome='', azimut=32, quota=16, lente=50, posa=posa(), inquadra=tutti + cont, margine=0.95, lato=(1300, 1000)),
            dict(nome='spento', azimut=58, quota=12, lente=50, posa=posa(True), inquadra=[quadro, leva] + porte, margine=0.9, lato=(1100, 1100)),
            dict(nome='aperto', azimut=14, quota=14, lente=45, posa=posa(aperto=True), inquadra=[quadro, leva] + porte, margine=0.92, lato=(1200, 1100)),
        ],
    }
