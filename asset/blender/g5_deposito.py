# G5 · Deposito (sotterraneo sotto cucina e dispensa, 10,60 × 10,00 m, h 3,00 m): scaffalature, latte di vernice,
# ferramenta, brande smontate, coperte. In pianta cinque file di scaffali lunghe 7 m e profonde 0,50 m.
# È un kit: ogni pezzo è una radice a sé, esportata nell'origine; il davanti guarda verso -Y.
#   G5_Scaffalatura  una campata 2,00 × 0,50 m, h 2,20 m: spalle blu, correnti arancio, ripiani di truciolare
#                    con il piano di appoggio a 0,15 / 0,75 / 1,35 / 1,95 m. Le campate si accostano ogni 2,00 m.
#   G5_Coperte       pila di coperte da ripiano con la fascetta di carta (0,58 × 0,42 m, h 0,47 m con le lenzuola);
#                    origine sotto, al centro. Un oggetto per pila: il gioco dà una coperta alla volta.
#     G5_Lenzuola    figlia: le due lenzuola piegate in cima alla pila (le "lenzuola per una corda"); origine al centro
#                    della sua base, a 0,326 m sopra quella delle coperte.
#   G5_Latta         latta di vernice da 5 litri con il manico: oggetto da raccogliere, origine al centro della latta
#                    (sta 0,105 m sotto e sopra l'origine: per appoggiarla si alza di 0,105).
#   G5_Ferramenta    cassettine di viti, matassa di fil di ferro, cassetta degli attrezzi e scatola (0,90 × 0,40 m);
#                    origine sotto, al centro. Nella cassetta: martello, cacciavite e chiave inglese (fusi).
#     G5_CoperchioCassetta  figlio: il coperchio rosso della cassetta degli attrezzi con il manico. Perno sull'asse
#                    della cerniera, sul bordo di dietro (x = 0,32, y = 0,005, z = 0,135), lungo X. Ruota su X da 0°
#                    (chiuso) a -110° (aperto: il davanti si alza e il coperchio va all'indietro).
#   G5_Brande        brande smontate legate in pila su due travetti, a terra (2,00 × 0,90 m, h 0,50 m).
# Parte mobile: il coperchio della cassetta degli attrezzi.
import math
import comune as C

NOME = 'G5-deposito'
SL, SP, SH = 2.00, 0.50, 2.20
PIANI = (0.15, 0.75, 1.35, 1.95)
HL = 0.21                        # altezza della latta
CERNIERA_CASSETTA = (0.32, 0.005, 0.135)     # asse del coperchio della cassetta degli attrezzi (lungo X)

C.colori({'g5_truciolare': ('#D9C29A', 0.85, 0)})


# ---------------------------------------------------------------- scaffalatura
def _scaffalatura():
    p = []
    for s in (-1, 1):
        x = s * (SL / 2 - 0.035)
        for y in (-SP / 2 + 0.025, SP / 2 - 0.025):
            p.append(C.box_da(f'ritto{s}{y}', (x - 0.035, y - 0.025, 0.01), (x + 0.035, y + 0.025, SH), 'blu_letto', smussa=0.008))
            p.append(C.box_da(f'piastra{s}{y}', (x - 0.06, y - 0.045, 0), (x + 0.06, y + 0.045, 0.012), 'ferro_scuro', smussa=0.003))
            for k in range(10):
                p.append(C.box_da(f'asola{s}{y}{k}', (x - 0.012, y - 0.026 if y < 0 else y + 0.022, 0.3 + k * 0.18), (x + 0.012, y - 0.022 if y < 0 else y + 0.026, 0.34 + k * 0.18), 'ferro_scuro', smussa=0))
        # diagonali della spalla
        for k in range(4):
            za, zb = 0.1 + k * 0.5, 0.6 + k * 0.5
            ya, yb = (-SP / 2 + 0.05, SP / 2 - 0.05) if k % 2 == 0 else (SP / 2 - 0.05, -SP / 2 + 0.05)
            p.append(C.tubo(f'diag{s}{k}', [(x, ya, za), (x, yb, min(zb, SH - 0.1))], 0.011, 'blu_letto', seg=6))
        p.append(C.box_da(f'cappuccio{s}', (x - 0.04, -SP / 2, SH - 0.01), (x + 0.04, SP / 2, SH + 0.02), 'blu_letto', smussa=0.006))
    for z in PIANI:
        for y in (-SP / 2 + 0.01, SP / 2 - 0.035):
            p.append(C.box_da(f'corrente{z}{y}', (-SL / 2 + 0.07, y, z - 0.1), (SL / 2 - 0.07, y + 0.025, z - 0.018), 'arancio', smussa=0.008))
        p.append(C.box_da(f'ripiano{z}', (-SL / 2 + 0.07, -SP / 2 + 0.02, z - 0.02), (SL / 2 - 0.07, SP / 2 - 0.02, z), 'g5_truciolare', smussa=0.004))
    # cartello di portata sulla spalla
    p.append(C.box_da('portata', (-SL / 2 + 0.08, -SP / 2 - 0.006, 1.5), (-SL / 2 + 0.26, -SP / 2 + 0.01, 1.62), 'targhetta', smussa=0.006))
    p.append(C.testo('portata_scritta', '200 kg', 0.045, 0.004, (-SL / 2 + 0.17, -SP / 2 - 0.008, 1.56), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0012))
    return C.unisci('G5_Scaffalatura', p, (0, 0, 0))


# ---------------------------------------------------------------- coperte
def _coperte():
    """Pila di cinque coperte con la fascetta di carta (G5_Coperte) e sopra due lenzuola (G5_Lenzuola, figlia)."""
    p, q = [], []
    colori = ['coperta', 'stoffa_grigia', 'coperta', 'coperta_bordo', 'stoffa_grigia', 'lenzuolo', 'lenzuolo']
    alto = 0.068
    for k, m in enumerate(colori):
        a = math.radians(((k * 7) % 5 - 2) * 1.5)
        (p if k < 5 else q).append(C.box(f'capo{k}', (0.56 - 0.02 * (k % 2), 0.4, alto), (0.008 * ((k * 3) % 3 - 1), 0.006 * ((k * 5) % 3 - 1), alto / 2 + k * alto * 0.96), m,
                                         smussa=0.028, seg=2, rot=(0, 0, a)))
    # piega visibile sul davanti delle coperte
    for k in (0, 2):
        p.append(C.box(f'piega{k}', (0.5, 0.01, 0.012), (0, -0.203, alto / 2 + k * alto * 0.96), 'coperta_bordo', smussa=0))
    # fascetta di carta con l'etichetta
    p.append(C.box('fascetta', (0.07, 0.43, 0.25), (-0.15, 0, 0.13), 'carta', smussa=0.01))
    coperte = C.unisci('G5_Coperte', p, (0, 0, 0))
    lenzuola = C.unisci('G5_Lenzuola', q, (0, 0, 5 * alto * 0.96))
    C.figlio(lenzuola, coperte)
    return coperte, lenzuola


# ---------------------------------------------------------------- latta di vernice
def _latta(nome, colore, centro=True):
    """Latta da 5 l; con centro=True l'origine è al centro della latta, se no sotto."""
    p = []
    r, h = 0.1, 0.18
    z0 = -HL / 2 if centro else 0.0
    p.append(C.cil('fondo', r * 0.98, 0.012, (0, 0, z0 + 0.006), 'acciaio_zincato', seg=20))
    p.append(C.cil('corpo', r, h, (0, 0, z0 + 0.008 + h / 2), 'acciaio_zincato', seg=20))
    p.append(C.cil('etichetta', r * 1.015, 0.11, (0, 0, z0 + 0.09), colore, seg=20))
    p.append(C.cil('striscia', r * 1.02, 0.025, (0, 0, z0 + 0.1), 'bianco_smalto', seg=20))
    zt = z0 + 0.008 + h
    p.append(C.toro('orlo', r - 0.004, 0.007, (0, 0, zt), 'acciaio_zincato', seg=20))
    p.append(C.cil('coperchio', r - 0.008, 0.01, (0, 0, zt), colore, seg=20))
    # colature di vernice dal bordo
    for k, (a, l) in enumerate(((20, 0.07), (55, 0.04), (160, 0.055))):
        x, y = (r + 0.002) * math.cos(math.radians(a)), (r + 0.002) * math.sin(math.radians(a))
        p.append(C.sfera(f'colatura{k}', 0.012, (x, y, zt - l / 2), colore, seg=8, scala=(0.7, 0.7, l / 0.024)))
    # manico di filo con l'impugnatura
    for s in (-1, 1):
        p.append(C.box(f'orecchio{s}', (0.012, 0.03, 0.03), (s * (r + 0.004), 0, zt - 0.025), 'acciaio_zincato', smussa=0.004))
    p.append(C.tubo('manico', [(-r - 0.008, 0, zt - 0.025), (-r * 0.9, -0.02, zt + 0.05), (0, -0.035, zt + 0.08), (r * 0.9, -0.02, zt + 0.05), (r + 0.008, 0, zt - 0.025)], 0.0035, 'ferro_medio', seg=6))
    p.append(C.cil('impugnatura', 0.011, 0.06, (0, -0.035, zt + 0.08), 'plastica_nera', asse='X', seg=8, smussa=0.003))
    return C.unisci(nome, p, (0, 0, 0))


# ---------------------------------------------------------------- ferramenta
def _cassettina(nome, x, y, mat, p, w=0.24, d=0.34, h=0.13):
    """Cassettina di plastica aperta, piena di viti e bulloni."""
    t = 0.012
    p.append(C.box_da(nome + '_fondo', (x - w / 2, y - d / 2, 0), (x + w / 2, y + d / 2, t), mat, smussa=0.005))
    for s in (-1, 1):
        p.append(C.box_da(f'{nome}_fianco{s}', (x + s * w / 2 - (t if s > 0 else 0), y - d / 2, 0), (x + s * w / 2 + (0 if s > 0 else t), y + d / 2, h), mat, smussa=0.005))
    p.append(C.box_da(nome + '_retro', (x - w / 2, y + d / 2 - t, 0), (x + w / 2, y + d / 2, h), mat, smussa=0.005))
    # davanti basso con la tacca per prendere: tipica cassettina da magazzino
    p.append(C.box_da(nome + '_davanti', (x - w / 2, y - d / 2, 0), (x + w / 2, y - d / 2 + t, h * 0.55), mat, smussa=0.005))
    p.append(C.box_da(nome + '_etichetta', (x - 0.06, y - d / 2 - 0.004, h * 0.15), (x + 0.06, y - d / 2, h * 0.45), 'targhetta', smussa=0))
    p.append(C.box_da(nome + '_mucchio', (x - w / 2 + t, y - d / 2 + t, t), (x + w / 2 - t, y + d / 2 - t, h * 0.5), 'ferro_medio', smussa=0.02, seg=2))
    for k in range(5):
        xx = x - w / 2 + 0.04 + (k * 0.037) % (w - 0.08)
        yy = y - d / 2 + 0.05 + ((k * 0.071) % (d - 0.1))
        p.append(C.cil(f'{nome}_vite{k}', 0.008, 0.06, (xx, yy, h * 0.5 + 0.004), 'ferro_scuro', asse='X' if k % 2 else 'Y', seg=6))
        p.append(C.cil(f'{nome}_dado{k}', 0.014, 0.012, (xx + 0.02, yy - 0.03, h * 0.5 + 0.006), 'ottone', seg=6))


def _ferramenta():
    p = []
    _cassettina('cass_blu', -0.32, 0.02, 'plastica_blu', p)
    _cassettina('cass_rossa', -0.06, 0.02, 'plastica_rossa', p)
    # matassa di fil di ferro: tre giri un po' sfalsati
    for k in range(4):
        p.append(C.toro(f'filo{k}', 0.11 - 0.006 * k, 0.009, (0.17 + 0.004 * k, 0.09 - 0.003 * k, 0.01 + k * 0.016), 'acciaio_zincato',
                        rot=(math.radians(3 * (k - 1)), math.radians(2 * k), 0), seg=24))
    p.append(C.box('legaccio', (0.03, 0.03, 0.07), (0.28, 0.09, 0.035), 'arancio', smussa=0.008))
    # cassetta degli attrezzi rossa: scatola vuota fatta di pannelli, dentro martello, cacciavite e chiave inglese
    xa = 0.31
    x0, x1, y0, y1, t = xa - 0.1, xa + 0.12, -0.18, 0.0, 0.01
    p.append(C.box_da('cassetta_fondo', (x0, y0, 0), (x1, y1, 0.012), 'rosso_sicurezza', smussa=0.005))
    for s in (0, 1):
        x = (x0, x1 - t)[s]
        p.append(C.box_da(f'cassetta_fianco{s}', (x, y0, 0), (x + t, y1, 0.12), 'rosso_sicurezza', smussa=0.005))
        y = (y0, y1 - t)[s]
        p.append(C.box_da(f'cassetta_parete{s}', (x0, y, 0), (x1, y + t, 0.12), 'rosso_sicurezza', smussa=0.005))
    p.append(C.box_da('cassetta_fermo', (xa - 0.01, -0.19, 0.08), (xa + 0.03, -0.18, 0.14), 'ferro_medio', smussa=0.004))
    p.append(C.box('martello_manico', (0.17, 0.024, 0.02), (xa + 0.0, -0.05, 0.03), 'legno_chiaro', smussa=0.006, rot=(0, 0, math.radians(4))))
    p.append(C.box('martello_testa', (0.03, 0.09, 0.03), (xa + 0.09, -0.044, 0.035), 'ferro_scuro', smussa=0.006, rot=(0, 0, math.radians(4))))
    p.append(C.cil('cacciavite_manico', 0.013, 0.07, (xa - 0.04, -0.12, 0.027), 'plastica_gialla', asse='X', seg=8, smussa=0.004))
    p.append(C.cil('cacciavite_lama', 0.0045, 0.09, (xa + 0.04, -0.12, 0.027), 'ferro_medio', asse='X', seg=6))
    p.append(C.box('chiave_inglese', (0.16, 0.026, 0.012), (xa + 0.01, -0.145, 0.05), 'ferro_medio', smussa=0.004, rot=(0, 0, math.radians(-8))))
    p.append(C.box('chiave_testa', (0.04, 0.05, 0.014), (xa + 0.085, -0.155, 0.05), 'ferro_medio', smussa=0.006, rot=(0, 0, math.radians(-8))))
    # scatola di cartone dietro
    p.append(C.box_da('scatola', (0.06, 0.04, 0), (0.44, 0.2, 0.2), 'cartone', smussa=0.008))
    p.append(C.box_da('scatola_nastro', (0.235, 0.035, 0.12), (0.265, 0.205, 0.202), 'tela_grezza', smussa=0))
    ferramenta = C.unisci('G5_Ferramenta', p, (0, 0, 0))

    # coperchio della cassetta degli attrezzi, con il manico: cerniera sul bordo di dietro
    q = []
    q.append(C.box_da('coperchio', (xa - 0.105, -0.185, 0.12), (xa + 0.125, 0.005, 0.15), 'rosso_sicurezza', smussa=0.012))
    for x in (xa - 0.05, xa + 0.07):
        q.append(C.box_da(f'piede{x}', (x - 0.01, -0.1, 0.15), (x + 0.01, -0.08, 0.18), 'plastica_nera', smussa=0.004))
    q.append(C.cil('manico', 0.012, 0.15, (xa + 0.01, -0.09, 0.185), 'plastica_nera', asse='X', seg=8, smussa=0.004))
    coperchio = C.unisci('G5_CoperchioCassetta', q, CERNIERA_CASSETTA)
    C.figlio(coperchio, ferramenta)
    return ferramenta, coperchio


# ---------------------------------------------------------------- brande smontate
def _brande():
    p = []
    L, W = 1.92, 0.82
    for y in (-0.28, 0.28):
        p.append(C.box_da(f'travetto{y}', (-0.95, y - 0.05, 0), (0.95, y + 0.05, 0.08), 'legno_scuro', smussa=0.008))
    z = 0.08
    for k in range(4):
        dx, a = 0.02 * ((k * 3) % 3 - 1), math.radians(((k * 7) % 5 - 2) * 0.8)
        q = []
        for s in (-1, 1):
            q.append(C.box_da(f'rete{k}_lato{s}', (-L / 2, s * (W / 2) - 0.02, z), (L / 2, s * (W / 2) + 0.02, z + 0.04), 'blu_letto', smussa=0.008))
            q.append(C.box_da(f'rete{k}_testa{s}', (s * L / 2 - 0.02, -W / 2, z), (s * L / 2 + 0.02, W / 2, z + 0.04), 'blu_letto', smussa=0.008))
        for j in range(6):
            x = -L / 2 + 0.18 + j * (L - 0.36) / 5
            q.append(C.box_da(f'rete{k}_doga{j}', (x - 0.03, -W / 2 + 0.02, z + 0.012), (x + 0.03, W / 2 - 0.02, z + 0.026), 'ferro_medio', smussa=0.004, seg=1))
        for o in q:
            o.location.x += dx
            o.rotation_euler.z = a
        p += q
        z += 0.045
    # due testiere stese sopra
    for k, x in enumerate((-0.48, 0.46)):
        zt = z + 0.0
        p.append(C.box_da(f'testiera{k}_corrente', (x - 0.42, -0.21, zt), (x + 0.42, -0.165, zt + 0.045), 'blu_letto', smussa=0.012))
        p.append(C.box_da(f'testiera{k}_base', (x - 0.42, 0.165, zt), (x + 0.42, 0.21, zt + 0.045), 'blu_letto', smussa=0.012))
        for j in range(4):
            xx = x - 0.3 + j * 0.2
            p.append(C.cil(f'testiera{k}_sbarra{j}', 0.014, 0.34, (xx, 0, zt + 0.022), 'blu_letto', asse='Y', seg=8))
    z += 0.05
    # fascio di montanti legato
    for j in range(5):
        y = -0.12 + j * 0.06
        p.append(C.box_da(f'montante{j}', (-0.9, y - 0.028, z + (0.055 if j % 2 else 0)), (0.9, y + 0.028, z + 0.055 + (0.055 if j % 2 else 0)), 'blu_letto', smussa=0.012))
    # due legacci di corda attorno a tutto
    zt = z + 0.115
    for x in (-0.62, 0.62):
        p.append(C.box_da(f'corda_sopra{x}', (x - 0.02, -W / 2 - 0.015, zt), (x + 0.02, W / 2 + 0.015, zt + 0.016), 'tela_grezza', smussa=0.006))
        for s in (-1, 1):
            p.append(C.box_da(f'corda_lato{x}{s}', (x - 0.02, s * (W / 2 + 0.015) - 0.008, 0.1), (x + 0.02, s * (W / 2 + 0.015) + 0.008, zt + 0.016), 'tela_grezza', smussa=0.006))
    return C.unisci('G5_Brande', p, (0, 0, 0))


def _copia(o, padre=None):
    """Copia di un oggetto con tutti i figli (stessa mesh), solo per l'anteprima: [radice, figli...]."""
    c = o.copy()
    C.collezione('Anteprima (non si esporta)').objects.link(c)
    if padre is not None:
        c.parent = padre
        c.matrix_parent_inverse = o.matrix_parent_inverse.copy()     # assegnare il padre la azzera
    out = [c]
    for f in o.children:
        out += _copia(f, c)
    return out


def costruisci(contorno=True):
    C.collezione('G5 Deposito')
    scaff = _scaffalatura()
    coperte, lenzuola = _coperte()
    latta = _latta('G5_Latta', 'verde_istituto')
    ferr, coperchio = _ferramenta()
    brande = _brande()
    radici = [scaff, coperte, latta, ferr, brande]

    cont, copie = [], []
    if contorno:
        cont = C.plastico(-2.6, -2.35, 2.45, 0.0, muri=('N', 'W'), alto=3.0)
        C.collezione('Anteprima (non si esporta)')
        # seconda campata e altra roba sui ripiani, solo per l'anteprima
        dove = []
        def copia(o, loc, rz=0.0):
            cc = _copia(o)
            dove.append((cc[0], loc, rz))
            copie.extend(cc)
        copia(scaff, (1.0, -0.27, 0))
        copia(coperte, (0.42, -0.29, PIANI[3]), math.radians(4))
        copia(coperte, (1.45, -0.28, PIANI[3]), math.radians(2))
        copia(coperte, (-0.5, -0.28, PIANI[3]), math.radians(-2))
        copia(ferr, (1.2, -0.27, PIANI[1]))
        for k, (col, x) in enumerate((('bianco_smalto', -0.45), ('rosso_sicurezza', -0.2), ('giallo_sicurezza', 0.6), ('verde_istituto', 0.85), ('plastica_grigia', 1.1), ('bianco_smalto', 1.62))):
            c = _latta(f'latta_anteprima{k}', col, centro=False)
            dove.append((c, (x, -0.3, PIANI[2]), math.radians(30 * k)))
            copie.append(c)
        for k, (x, w) in enumerate(((-1.6, 0.5), (-0.6, 0.4), (0.3, 0.6), (1.3, 0.5))):
            c = C.box_da(f'scatola_anteprima{k}', (x - w / 2, -0.47, PIANI[0]), (x + w / 2, -0.07, PIANI[0] + 0.32 + 0.05 * (k % 2)), 'cartone', smussa=0.01)
            copie.append(c)
            dove.append((c, None, 0))
        cont_pose = dove
    else:
        cont_pose = []
    riposo = lenzuola.matrix_local.copy()

    def posa(aperto=False):
        def f():
            scaff.location = (-1.02, -0.27, 0)
            coperte.location = (-1.55, -0.28, PIANI[3])
            ferr.location = (-1.0, -0.27, PIANI[1])
            latta.location = (-1.6, -0.3, PIANI[2] + HL / 2)
            brande.location = (-0.3, -1.55, 0)
            brande.rotation_euler.z = math.radians(-6)
            for c, loc, rz in cont_pose:
                if loc is not None:
                    c.location = loc
                    c.rotation_euler.z = rz
            coperchio.rotation_euler.x = math.radians(-110 if aperto else 0)
            lenzuola.matrix_local = riposo.copy()
            if aperto:
                # le lenzuola prese dalla pila sono a terra, sulle brande
                lenzuola.location = (1.05, -1.2, 0.42 - PIANI[3])
                lenzuola.rotation_euler.z = math.radians(-20)
        return f

    tutti = radici + [lenzuola, coperchio]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont + copie, 'pezzi': {'coperchio': coperchio},
        'viste': [dict(nome='', azimut=26, quota=20, lente=45, posa=posa(), inquadra=tutti + copie + cont, margine=0.95, lato=(1300, 1100)),
                  dict(nome='aperto', azimut=22, quota=24, lente=50, posa=posa(True), inquadra=[ferr, coperchio, coperte, lenzuola, latta, brande], margine=0.92, lato=(1200, 1000))],
    }
