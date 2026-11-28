# F8 · Archivio (primo piano, Ala D): scaffale dei fascicoli e cassettiera dei disegni.
# Dalla pianta: file di scaffali profonde 0,45 m (qui una campata da 1,00 × 0,45 × 2,03 m, da ripetere; i faldoni
# sull'ultimo ripiano arrivano a 2,30 m) e la cassettiera dei disegni (qui 1,40 × 0,95 × 0,90 m, il formato per i
# fogli A0), con sette cassetti larghi e bassi.
# Il terzo cassetto dall'alto è mobile: dentro c'è la pianta dell'istituto, con il cunicolo segnato in rosso.
# Sopra la cassettiera, un foglio steso e due rotoli.
#
# Oggetti per il gioco (origine a terra al centro dell'ingombro, davanti verso -Y):
#   F8_Scaffale       la campata con i faldoni (si ripete in fila)
#   F8_Cassettiera    la cassettiera
#   F8_Cassetto       figlio della cassettiera, origine al centro del frontale chiuso; si apre traslando
#                     verso -Y da 0 a 0,80 m
import math
import random
import bpy
import comune as C

NOME = 'F8-archivio'
SW, SD, SH = 1.0, 0.45, 2.03         # scaffale (l'ultimo ripiano è in cima ai montanti)
RIPIANI = [0.1, 0.48, 0.86, 1.24, 1.62, 2.0]
CW, CD, CH = 1.4, 0.95, 0.9          # cassettiera
NC, PASSO, ZC0 = 7, 0.1, 0.12        # cassetti: quanti, passo, quota del primo
MOBILE = 4                           # indice dal basso del cassetto mobile (il terzo dall'alto)
FALDONI = ['cartella_gialla', 'cartella_azzurra', 'cartella_rossa', 'cartone', 'stoffa_verde', 'cartella_azzurra', 'cartone']

C.colori({
    'f8_linee': ('#3C6FA8', 0.80, 0),
})


SOPRA = (0, 0, 0)


# ---------------------------------------------------------------- scaffale
def _scaffale():
    p = []
    a, y0, y1 = SW / 2, -SD / 2, SD / 2
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.02), sy * (SD / 2 - 0.02)
            p.append(C.box_da(f'montante{sx}{sy}', (x - 0.02, y - 0.02, 0), (x + 0.02, y + 0.02, SH), 'grigio_armadio', smussa=0.006))
            p.append(C.box_da(f'piedino{sx}{sy}', (x - 0.025, y - 0.025, 0), (x + 0.025, y + 0.025, 0.012), 'gomma_nera', smussa=0.004))
        # croce di controvento sul fianco
        for k, (za, zb) in enumerate(((0.25, 1.05), (1.15, 1.95))):
            d = math.hypot(SD - 0.06, zb - za)
            ang = math.atan2(zb - za, SD - 0.06)
            for s in (-1, 1):
                p.append(C.box(f'croce{sx}{k}{s}', (0.008, d, 0.025), (sx * (a - 0.02), 0, (za + zb) / 2), 'ferro_medio', smussa=0, rot=(s * ang, 0, 0)))
    rnd = random.Random(8)
    for k, z in enumerate(RIPIANI):
        p.append(C.box_da(f'ripiano{k}', (-a, y0, z - 0.03), (a, y1, z), 'grigio_armadio', smussa=0.006))
        # cartellino sul bordo del ripiano
        p.append(C.box_da(f'cartellino{k}', (-0.07, y0 - 0.004, z - 0.027), (0.07, y0, z - 0.004), 'targhetta', smussa=0, seg=1))
        # faldoni in piedi con il dorso verso -Y, ogni tanto uno inclinato o una pila coricata
        x = -a + 0.05
        n = 0
        while x < a - 0.1:
            if rnd.random() < 0.12 and x < a - 0.3:
                # pila di cartelle coricate
                for j in range(rnd.randint(2, 4)):
                    p.append(C.box_da(f'pila{k}{n}{j}', (x, y0 + 0.04, z + j * 0.035), (x + 0.24, y1 - 0.06, z + j * 0.035 + 0.032), rnd.choice(FALDONI), smussa=0.004, seg=1))
                x += 0.27
                n += 1
                continue
            w = rnd.choice((0.06, 0.08, 0.08, 0.1))
            h = rnd.choice((0.3, 0.3, 0.32, 0.26))
            mat = rnd.choice(FALDONI)
            inclina = rnd.random() < 0.1
            if inclina:
                ang = math.radians(rnd.choice((12, 18)))
                cx = x + w / 2 + math.sin(ang) * h / 2
                p.append(C.box(f'faldone{k}{n}', (w, SD - 0.1, h), (cx, -0.02, z + h / 2 * math.cos(ang) + 0.005), mat, smussa=0.006, seg=1, rot=(0, ang, 0)))
                x += w + math.sin(ang) * h + 0.01
            else:
                p.append(C.box_da(f'faldone{k}{n}', (x, y0 + 0.03, z), (x + w - 0.004, y1 - 0.05, z + h), mat, smussa=0.006, seg=1))
                # etichetta bianca e anello del dorso
                p.append(C.box_da(f'etichetta{k}{n}', (x + 0.012, y0 + 0.026, z + h * 0.45), (x + w - 0.016, y0 + 0.03, z + h * 0.85), 'carta', smussa=0, seg=1))
                p.append(C.box_da(f'anello{k}{n}', (x + w / 2 - 0.013, y0 + 0.026, z + h * 0.18), (x + w / 2 + 0.009, y0 + 0.03, z + h * 0.3), 'ferro_scuro', smussa=0, seg=1))
                x += w
            n += 1
    return C.unisci('F8_Scaffale', p, (0, 0, 0))


# ---------------------------------------------------------------- cassettiera dei disegni
def _pianta(nome, x, y, z, w, d, p, cunicolo=False, rot=0.0):
    """Foglio con la pianta dell'istituto disegnata in blu (le quattro ali attorno al cortile)."""
    r = (0, 0, rot)
    c, s = math.cos(rot), math.sin(rot)
    def P(u, v, h=0.0):
        return (x + u * c - v * s, y + u * s + v * c, z + h)
    p.append(C.box(nome, (w, d, 0.004), P(0, 0, 0.002), 'carta', smussa=0, rot=r))
    k = min(w / 60, d / 50)
    t = 0.006
    for i, (x0, y0, x1, y1) in enumerate(((0, 0, 54, 12), (0, 34, 54, 44), (0, 12, 13, 34), (41, 12, 54, 34))):
        u0, u1 = (x0 - 27) * k, (x1 - 27) * k
        v0, v1 = (22 - y1) * k, (22 - y0) * k
        for j, (cu, cv, lu, lv) in enumerate((((u0 + u1) / 2, v0, u1 - u0, t), ((u0 + u1) / 2, v1, u1 - u0, t), (u0, (v0 + v1) / 2, t, v1 - v0), (u1, (v0 + v1) / 2, t, v1 - v0))):
            p.append(C.box(f'{nome}_ala{i}{j}', (lu, lv, 0.001), P(cu, cv, 0.0045), 'f8_linee', smussa=0, rot=r))
    # celle dell'Ala A
    for xc in (13, 16.5, 20, 23.5, 27, 30.5, 34, 37.5):
        p.append(C.box(f'{nome}_cella{xc}', (t * 0.6, 12 * k, 0.001), P((xc - 27) * k, 16 * k, 0.0045), 'f8_linee', smussa=0, rot=r))
    if cunicolo:
        # il cunicolo: tratteggio rosso dal cortile verso l'esterno, con un cerchio
        for j in range(6):
            u = (30 - 27) * k + j * 0.045
            p.append(C.box(f'{nome}_tratto{j}', (0.03, 0.016, 0.002), P(u, -0.05, 0.005), 'rosso_sicurezza', smussa=0, rot=r))
        p.append(C.toro(f'{nome}_cerchio', 0.05, 0.009, P((30 - 27) * k + 0.29, -0.05, 0.005), 'rosso_sicurezza', schiaccia=0.2, seg=16))


def _cassettiera():
    p = []
    a, y0, y1 = CW / 2, -CD / 2, CD / 2
    t = 0.025
    p.append(C.box_da('zoccolo', (-a + 0.03, y0 + 0.04, 0), (a - 0.03, y1 - 0.02, ZC0 - 0.01), 'gomma_nera', smussa=0.01))
    for nome, q0, q1 in (('fianco_sx', (-a, y0, ZC0 - 0.02), (-a + t, y1, CH)), ('fianco_dx', (a - t, y0, ZC0 - 0.02), (a, y1, CH)),
                         ('retro', (-a, y1 - t, ZC0 - 0.02), (a, y1, CH)), ('fondo', (-a, y0, ZC0 - 0.02), (a, y1, ZC0))):
        p.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('cielo', (-a - 0.01, y0 - 0.02, CH - 0.035), (a + 0.01, y1, CH), 'grigio_armadio', smussa=0.012))
    zc = []
    for i in range(NC):
        z0 = ZC0 + i * PASSO
        zc.append(z0)
        if i == MOBILE:
            continue
        # cassetti fissi: un blocco pieno con il frontale, la maniglia lunga e il portacartellino
        p.append(C.box_da(f'cassetto{i}', (-a + t, y0 + 0.02, z0 + 0.004), (a - t, y1 - t, z0 + PASSO - 0.004), 'grigio_armadio', smussa=0.006))
        p.append(C.box_da(f'frontale{i}', (-a + t + 0.003, y0, z0 + 0.006), (a - t - 0.003, y0 + 0.02, z0 + PASSO - 0.006), 'grigio_armadio', smussa=0.008))
        p.append(C.box_da(f'maniglia{i}', (-0.35, y0 - 0.025, z0 + 0.06), (0.35, y0, z0 + 0.078), 'ferro_scuro', smussa=0.006))
        p.append(C.box_da(f'cartellino{i}', (0.45, y0 - 0.004, z0 + 0.03), (0.58, y0, z0 + 0.07), 'targhetta', smussa=0, seg=1))
    # sopra: un foglio steso e due rotoli
    _pianta('foglio_sopra', -0.15, -0.05, CH, 0.9, 0.62, p, rot=math.radians(-4))
    for k, (x, y, mat) in enumerate(((0.45, 0.28, 'carta'), (0.38, 0.16, 'cartella_azzurra'))):
        p.append(C.cil(f'rotolo{k}', 0.04, 0.9, (x - 0.35, y, CH + 0.04), mat, asse='X', smussa=0.006, seg=12))
        p.append(C.cil(f'elastico{k}', 0.042, 0.015, (x - 0.55, y, CH + 0.04), 'plastica_rossa', asse='X', seg=12))
    cassettiera = C.unisci('F8_Cassettiera', p, (0, 0, 0))

    # cassetto mobile: frontale, fondo, sponde e la pila di disegni con la pianta in cima
    z0 = zc[MOBILE]
    q = []
    q.append(C.box_da('frontale', (-a + t + 0.003, y0, z0 + 0.006), (a - t - 0.003, y0 + 0.02, z0 + PASSO - 0.006), 'grigio_armadio', smussa=0.008))
    q.append(C.box_da('maniglia', (-0.35, y0 - 0.025, z0 + 0.06), (0.35, y0, z0 + 0.078), 'ferro_scuro', smussa=0.006))
    q.append(C.box_da('cartellino', (0.45, y0 - 0.004, z0 + 0.03), (0.58, y0, z0 + 0.07), 'targhetta', smussa=0, seg=1))
    xi0, xi1, yi1 = -a + t + 0.01, a - t - 0.01, y1 - t - 0.01
    q.append(C.box_da('fondo', (xi0, y0 + 0.02, z0 + 0.01), (xi1, yi1, z0 + 0.02), 'grigio_armadio', smussa=0.003))
    for nome, q0, q1 in (('sponda_sx', (xi0, y0 + 0.02, z0 + 0.01), (xi0 + 0.012, yi1, z0 + 0.075)), ('sponda_dx', (xi1 - 0.012, y0 + 0.02, z0 + 0.01), (xi1, yi1, z0 + 0.075)),
                         ('sponda_retro', (xi0, yi1 - 0.012, z0 + 0.01), (xi1, yi1, z0 + 0.075))):
        q.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.004))
    q.append(C.box_da('disegni', (xi0 + 0.03, y0 + 0.05, z0 + 0.02), (xi1 - 0.03, yi1 - 0.03, z0 + 0.04), 'carta', smussa=0.003))
    _pianta('pianta', 0, (y0 + yi1) / 2 + 0.01, z0 + 0.04, 1.18, 0.8, q, cunicolo=True)
    cassetto = C.unisci('F8_Cassetto', q, (0, y0, z0 + PASSO / 2))
    C.figlio(cassetto, cassettiera)
    return cassettiera, cassetto


def costruisci(contorno=True):
    C.collezione('F8 Archivio')
    scaffale = _scaffale()
    cassettiera, cassetto = _cassettiera()

    cont = []
    if contorno:
        cont = C.plastico(-2.4, -2.0, 2.4, 0.3, muri=('N', 'W'), alto=2.6)

    def posa():
        scaffale.location = (-1.85, 0.05, 0)
        # una seconda campata accanto, solo per l'anteprima (stessa mesh)
        C.collezione('Anteprima (non si esporta)')
        copia = bpy.data.objects.new('scaffale_copia', scaffale.data)
        C._coll.objects.link(copia)
        copia.location = (-0.85, 0.05, 0)
        cassettiera.location = (1.3, -0.2, 0)
        cassetto.location.y = -CD / 2 - 0.62               # aperto di 62 cm

    return {
        'nome': NOME, 'radici': [scaffale, cassettiera], 'contorno': cont, 'pezzi': {'cassetto': cassetto},
        'viste': [dict(nome='', azimut=26, quota=24, lente=50, posa=posa, inquadra=[scaffale, cassettiera, cassetto] + cont, margine=0.95, lato=(1200, 1050))],
    }
