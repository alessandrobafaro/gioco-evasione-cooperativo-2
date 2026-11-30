# E7 · Posta e telefoni: telefono a parete con la cuffia acustica e casellario della posta a caselle.
# I telefoni sono quattro, sul muro est: ogni chiamata è registrata e ha una durata fissa. Il casellario della
# posta (in pianta 2,20 × 0,40 m) tiene lettere e pacchi in attesa del controllo.
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine):
#   E7_Telefono         appeso al muro: origine sul muro (piano y = 0) a terra, sporge verso -Y. La cuffia
#                       va da 1,15 a 1,95 m; il telefono d'acciaio è dentro, con la tastiera a 1,45 m.
#                       Il cavo corazzato fa parte del telefono e arriva fin sotto la cornetta appesa.
#     E7_Cornetta       figlia del telefono; origine al centro della cornetta appesa: si stacca dal gancio
#                       e si porta all'orecchio
#   E7_CasellarioPosta  a terra, origine al centro dell'ingombro, caselle verso -Y; 8 × 6 caselle numerate
#                       con lettere e pacchetti. Nessuna parte mobile.
import math
import bpy
import random
import comune as C

NOME = 'E7-telefono-posta'
C.colori({'e7_fonoassorbente': ('#6F7780', 0.95, 0)})

def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0015, ris=2):
    """Come C.testo, ma con le curve delle lettere più rade (ris): per le scritte piccole e numerose."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = ris
    tmp = bpy.data.objects.new(nome + '_t', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


# ---------------------------------------------------------------- telefono con la cuffia
CW, CP, Z0, Z1 = 0.66, 0.44, 1.15, 1.95     # cuffia: larghezza, sporgenza, quote
ZT = 1.5                                    # centro del telefono


def _telefono():
    p = []
    # guscio arrotondato: il vuoto si scava dopo lo smusso, con un attrezzo smussato anche lui
    # (C.buca scava prima dello smusso, e su un guscio sottile lo smusso largo chiude la bocca)
    cuffia = C.box_da('cuffia', (-CW / 2, -CP, Z0), (CW / 2, 0.0, Z1), 'plastica_blu', smussa=0.13, seg=3)
    vuoto = C.box('cuffia_vuoto', (CW - 0.08, CP + 0.1, Z1 - Z0 - 0.08), (0, -CP / 2 - 0.09, (Z0 + Z1) / 2), 'plastica_blu', smussa=0.09, seg=3)
    vuoto.hide_render = True
    vuoto.display_type = 'WIRE'
    m = cuffia.modifiers.new('Vuoto', 'BOOLEAN')
    m.operation = 'DIFFERENCE'
    m.object = vuoto
    p.append(cuffia)
    # rivestimento fonoassorbente dentro, a pannelli forati
    p.append(C.box_da('fonoassorbente', (-CW / 2 + 0.05, -0.045, Z0 + 0.05), (CW / 2 - 0.05, -0.03, Z1 - 0.05), 'e7_fonoassorbente', smussa=0.01))
    for i in range(5):
        for j in range(6):
            x = -CW / 2 + 0.1 + i * (CW - 0.2) / 4
            z = Z0 + 0.1 + j * (Z1 - Z0 - 0.2) / 5
            if abs(x) < 0.15 and ZT - 0.24 < z < ZT + 0.26:
                continue
            p.append(C.cil(f'foro{i}{j}', 0.011, 0.004, (x, -0.047, z), 'ferro_scuro', asse='Y', seg=8))
    # cartello "chiamate registrate"
    p.append(C.box_da('cartello', (-0.19, -0.05, Z1 - 0.2), (0.19, -0.045, Z1 - 0.12), 'giallo_sicurezza', smussa=0.004))
    p.append(_testo('cartello_scritta', 'REGISTRATO', 0.04, 0.003, (0, -0.052, Z1 - 0.16), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0015))
    # corpo d'acciaio con viti, display, tastiera
    p.append(C.box_da('corpo', (-0.11, -0.11, ZT - 0.2), (0.11, -0.045, ZT + 0.22), 'inox', smussa=0.02, seg=3))
    for x in (-0.085, 0.085):
        for z in (ZT - 0.175, ZT + 0.195):
            p.append(C.cil(f'vite{x}{z}', 0.008, 0.006, (x, -0.112, z), 'ferro_scuro', asse='Y', seg=8))
    p.append(C.box_da('display', (-0.07, -0.114, ZT + 0.09), (0.07, -0.108, ZT + 0.16), 'schermo_verde', smussa=0.004))
    for i in range(3):
        for j in range(4):
            p.append(C.cil(f'tasto{i}{j}', 0.014, 0.014, (-0.05 + i * 0.05, -0.115, ZT + 0.04 - j * 0.05), 'acciaio_anello', asse='Y', smussa=0.004, seg=10))
    # gancio a sinistra del corpo, dove sta appesa la cornetta
    p.append(C.box_da('gancio', (-0.17, -0.1, ZT + 0.05), (-0.11, -0.06, ZT + 0.2), 'inox', smussa=0.012))
    p.append(C.box_da('forcella', (-0.165, -0.13, ZT + 0.16), (-0.115, -0.09, ZT + 0.18), 'inox', smussa=0.008))
    # cavo corazzato che esce dal fondo del corpo e risale alla cornetta
    p.append(C.tubo('cavo', [(-0.07, -0.085, ZT - 0.2), (-0.09, -0.1, ZT - 0.33), (-0.14, -0.13, ZT - 0.3), (-0.14, -0.14, ZT - 0.18)], 0.008, 'acciaio_anello', seg=6))
    tel = C.unisci('E7_Telefono', p)

    q = []
    xc, yc = -0.14, -0.14
    q.append(C.box('impugnatura', (0.05, 0.045, 0.2), (xc, yc, ZT + 0.0), 'inox', smussa=0.02, seg=3))
    q.append(C.box('auricolare', (0.075, 0.06, 0.07), (xc, yc - 0.01, ZT + 0.12), 'inox', smussa=0.025, seg=3))
    q.append(C.box('microfono', (0.07, 0.06, 0.065), (xc, yc - 0.01, ZT - 0.115), 'inox', smussa=0.025, seg=3))
    for z in (ZT + 0.12, ZT - 0.115):
        q.append(C.cil(f'griglia{z}', 0.024, 0.006, (xc, yc - 0.041, z), 'ferro_scuro', asse='Y', seg=12))
    q.append(C.cil('attacco_cavo', 0.012, 0.03, (xc, yc, ZT - 0.165), 'ferro_medio', seg=8))
    cor = C.unisci('E7_Cornetta', q, (xc, yc, ZT))
    C.figlio(cor, tel)
    return tel, cor


# ---------------------------------------------------------------- casellario della posta
PL, PP, PH = 2.20, 0.40, 1.90
NC, NR = 8, 6


def _casellario():
    p = []
    rnd = random.Random(5)
    t = 0.02
    z0, z1 = 0.12, 1.78
    p.append(C.box_da('zoccolo', (-PL / 2 + 0.02, -PP / 2 + 0.03, 0), (PL / 2 - 0.02, PP / 2, z0), 'legno_scuro', smussa=0.008))
    p.append(C.box_da('fondo', (-PL / 2, PP / 2 - t, z0), (PL / 2, PP / 2, z1), 'compensato', smussa=0.004))
    p.append(C.box_da('cielo', (-PL / 2 - 0.02, -PP / 2 - 0.02, z1), (PL / 2 + 0.02, PP / 2, z1 + 0.04), 'legno_scuro', smussa=0.01))
    for c in range(NC + 1):
        x = -PL / 2 + c * PL / NC
        x = min(max(x, -PL / 2 + t / 2), PL / 2 - t / 2)
        p.append(C.box_da(f'verticale{c}', (x - t / 2, -PP / 2, z0), (x + t / 2, PP / 2 - t, z1), 'legno_chiaro', smussa=0.004))
    hc = (z1 - z0) / NR
    wc = PL / NC
    for r in range(NR + 1):
        z = z0 + r * hc
        p.append(C.box_da(f'orizzontale{r}', (-PL / 2, -PP / 2, z - t / 2), (PL / 2, PP / 2 - t, z + t / 2), 'legno_chiaro', smussa=0.004))
    # targa sul cielo
    p.append(C.box_da('targa', (-0.3, -PP / 2 - 0.035, z1 + 0.04), (0.3, -PP / 2 - 0.02, z1 + 0.17), 'targhetta', smussa=0.01))
    p.append(C.testo('targa_scritta', 'POSTA', 0.08, 0.006, (0, -PP / 2 - 0.037, z1 + 0.105), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.003))
    p.append(C.box_da('targa_sostegno', (-0.28, -PP / 2 - 0.02, z1 + 0.035), (0.28, -PP / 2 + 0.06, z1 + 0.06), 'legno_scuro', smussa=0.006))
    # targhette bianche sotto ogni casella e il contenuto
    for r in range(NR):
        for c in range(NC):
            xm = -PL / 2 + (c + 0.5) * wc
            zb = z0 + r * hc + t / 2
            p.append(C.box(f'targhetta{r}{c}', (0.08, 0.006, 0.022), (xm, -PP / 2 - 0.003, zb - 0.002), 'targhetta', smussa=0.002, seg=1))
            u = rnd.random()
            if u < 0.38:
                # mazzetto di lettere inclinate
                for k in range(rnd.randint(1, 3)):
                    a = math.radians(rnd.uniform(-22, 22))
                    w = rnd.uniform(0.16, 0.2)
                    h = rnd.uniform(0.1, 0.12)
                    p.append(C.box(f'lettera{r}{c}{k}', (w, 0.006, h), (xm + rnd.uniform(-0.03, 0.03), -0.05 + k * 0.03, zb + h / 2 * math.cos(a) + 0.01), rnd.choice(('carta', 'carta', 'bianco_smalto', 'cartella_azzurra')), smussa=0.002, seg=1, rot=(math.radians(rnd.uniform(-8, -2)), a, 0)))
            elif u < 0.55:
                # lettere coricate in pila
                for k in range(rnd.randint(2, 4)):
                    p.append(C.box(f'pila{r}{c}{k}', (0.2, 0.13, 0.008), (xm, -0.06, zb + 0.004 + k * 0.009), rnd.choice(('carta', 'bianco_smalto', 'cartella_gialla')), smussa=0.002, seg=1, rot=(0, 0, rnd.uniform(-0.12, 0.12))))
            elif u < 0.68:
                # pacchetto con lo spago
                w, d, h = rnd.uniform(0.15, 0.2), rnd.uniform(0.15, 0.25), rnd.uniform(0.1, 0.16)
                rz = rnd.uniform(-0.15, 0.15)
                p.append(C.box(f'pacco{r}{c}', (w, d, h), (xm, -0.03, zb + h / 2), 'cartone', smussa=0.01, seg=1, rot=(0, 0, rz)))
                p.append(C.box(f'spago{r}{c}', (w + 0.004, 0.008, h + 0.004), (xm, -0.03, zb + h / 2), 'tela_grezza', smussa=0, rot=(0, 0, rz)))
                p.append(C.box(f'etichetta{r}{c}', (0.06, 0.004, 0.04), (xm - 0.04, -0.03 - d / 2 - 0.002, zb + h / 2), 'carta', smussa=0, rot=(0, 0, rz)))
    return C.unisci('E7_CasellarioPosta', p)


def costruisci(contorno=True):
    C.collezione('E7 Telefono e posta')
    tel, cor = _telefono()
    cas = _casellario()

    cont = []
    if contorno:
        cont = C.plastico(-1.55, -1.2, 2.25, 0.0, muri=('N', 'W'), alto=2.5, zoccolo=1.0)

    def posa():
        cas.location = (-0.35, -0.2, 0)
        tel.location = (1.55, 0, 0)

    return {
        'nome': NOME, 'radici': [tel, cas], 'contorno': cont, 'pezzi': {'cornetta': cor},
        'viste': [dict(nome='', azimut=22, quota=14, lente=50, posa=posa, inquadra=[tel, cor, cas] + cont, margine=0.95, lato=(1300, 1000))],
    }
