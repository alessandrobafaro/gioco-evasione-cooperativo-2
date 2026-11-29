# E6 · Matricola: casellario a sacchi numerati e cassetta dei valori.
# Gli effetti personali di chi entra (abiti civili, documenti) finiscono in sacchi di tela con il numero di
# matricola, sugli scaffali del casellario; soldi e oggetti di valore nella cassetta blindata, a parte.
# Dalla pianta: tre file di scaffali 4,40 × 0,45 m (qui un modulo da 2,20 m: due moduli fanno una fila);
# cassetta 0,90 × 0,60 m.
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; origine a terra al centro dell'ingombro):
#   E6_Casellario       scaffale metallico a quattro piani per 16 sacchi numerati (da 101 a 116), davanti verso -Y;
#                       il posto del 116 è vuoto. Nessuno sportello né cassetto: è uno scaffale aperto.
#     E6_Sacco_101…115  figli del casellario: i sacchi di tela con gli abiti civili, uno per oggetto (con il laccio e
#                       il cartellino col numero); origine al centro della faccia di sotto, sul piano dello scaffale
#                       (z = 0,12 / 0,60 / 1,08 / 1,56). Si prendono staccandoli dallo scaffale.
#   E6_CassettaValori   cassa blindata a terra, davanti (lucchetto) verso -Y; dentro, un vassoio a scomparti con
#                       buste, orologio, telefono, chiavi di casa e portafoglio
#     E6_Coperchio      figlio della cassetta; perno sull'asse delle cerniere (orlo di dietro, in alto);
#                       si apre ruotando su X da 0 a -100° (il davanti si alza)
import math
import bpy
import random
from mathutils import Matrix
import comune as C

NOME = 'E6-casellario'
SL, SP, SH = 2.20, 0.45, 2.0
LIV = (0.12, 0.6, 1.08, 1.56)        # piani degli scaffali
KW, KP, KH, KL = 0.90, 0.60, 0.46, 0.08   # cassetta: larghezza, profondità, altezza del corpo, coperchio
C.colori({'e6_sacco': ('#D9CCAA', 0.95, 0), 'e6_sacco_scuro': ('#B8A57E', 0.95, 0)})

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



def _sacco(nome, x, y, z, numero, rnd, p):
    """Sacco di tela panciuto, con il collo legato e il cartellino col numero appeso davanti (verso -Y)."""
    k = rnd.uniform(0.9, 1.08)
    h = rnd.uniform(0.92, 1.05)
    col = 'e6_sacco' if rnd.random() < 0.7 else 'e6_sacco_scuro'
    prof = [(0.0, 0.0), (0.12, 0.0), (0.16, 0.035), (0.172, 0.13), (0.15, 0.23), (0.08, 0.3), (0.045, 0.33), (0.062, 0.37), (0.035, 0.39)]
    sac = C.tornio(nome, [(r * k, zz * h) for r, zz in prof], (x, y, z), col, seg=12)
    sac.scale = (1.0, 0.78, 1.0)
    sac.rotation_euler.z = rnd.uniform(-0.3, 0.3)
    p.append(sac)
    p.append(C.cil(nome + '_laccio', 0.05 * k, 0.022, (x, y, z + 0.322 * h), 'stoffa_rossa', seg=12))
    # cartellino appeso al laccio, girato verso -Y
    xt, yt, zt = x + 0.03, y - 0.172 * k * 0.78 - 0.012, z + 0.2 * h
    p.append(C.box(nome + '_spago', (0.004, 0.004, 0.32 * h - 0.22 * h), (xt, yt + 0.006, z + 0.27 * h), 'inchiostro', smussa=0, rot=(math.radians(-20), 0, 0)))
    p.append(C.box(nome + '_cartellino', (0.1, 0.008, 0.065), (xt, yt, zt), 'targhetta', smussa=0.006, seg=1, rot=(math.radians(-8), 0, 0)))
    p.append(_testo(nome + '_numero', str(numero), 0.042, 0.004, (xt, yt - 0.006, zt), (math.radians(82), 0, 0), 'inchiostro', grassetto=0.0015))


def _casellario():
    p = []
    rnd = random.Random(11)
    # quattro montanti a L forati, piani di lamiera con il bordo, crociere dietro
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (SL / 2 - 0.02), sy * (SP / 2 - 0.02)
            p.append(C.box(f'montante{sx}{sy}', (0.04, 0.04, SH), (x, y, SH / 2), 'grigio_armadio', smussa=0.006))
            p.append(C.box(f'piedino{sx}{sy}', (0.07, 0.07, 0.012), (x, y, 0.006), 'gomma_nera', smussa=0.004))
            for k in range(8):
                p.append(C.box(f'asola{sx}{sy}{k}', (0.012, 0.006, 0.03), (x, y + sy * 0.021, 0.3 + k * 0.22), 'ferro_scuro', smussa=0))
    piani = list(LIV) + [SH - 0.02]
    for i, z in enumerate(piani):
        p.append(C.box_da(f'piano{i}', (-SL / 2, -SP / 2, z - 0.025), (SL / 2, SP / 2, z), 'grigio_armadio', smussa=0.006))
        if i < len(LIV):
            # etichetta di piano con la serie dei numeri
            p.append(C.box(f'etichetta{i}', (0.22, 0.006, 0.02), (-SL / 2 + 0.25, -SP / 2 - 0.003, z - 0.0125), 'targhetta', smussa=0.002, seg=1))
    for s in (-1, 1):
        p.append(C.tubo(f'crociera{s}', [(-s * (SL / 2 - 0.04), SP / 2 - 0.02, 0.15), (s * (SL / 2 - 0.04), SP / 2 - 0.02, SH - 0.1)], 0.007, 'ferro_scuro'))
    # i sacchi: quattro per piano, ognuno un oggetto a parte (si prendono)
    sacchi = []
    n = 101
    for i, z in enumerate(LIV):
        for j in range(4):
            if (i, j) == (3, 3):
                n += 1
                continue                  # un posto vuoto: il sacco è stato ritirato
            x = -SL / 2 + 0.29 + j * (SL - 0.58) / 3 + rnd.uniform(-0.03, 0.03)
            y = rnd.uniform(-0.03, 0.02)
            q = []
            _sacco(f'sacco{n}', x, y, z, n, rnd, q)
            sacchi.append(C.unisci(f'E6_Sacco_{n}', q, (x, y, z)))
            n += 1
    cas = C.unisci('E6_Casellario', p)
    for o in sacchi:
        C.figlio(o, cas)
    return cas, sacchi


def _cassetta():
    p = []
    sp = 0.03
    corpo = C.box_da('corpo', (-KW / 2, -KP / 2, 0.05), (KW / 2, KP / 2, KH), 'ferro_scuro', smussa=0.012, seg=2)
    C.buca(corpo, 'vano', (KW - 2 * sp, KP - 2 * sp, KH), (0, 0, KH / 2 + 0.05 + sp + 0.01))
    p.append(corpo)
    # piedi, rinforzi agli angoli, maniglie laterali
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box(f'piede{sx}{sy}', (0.08, 0.08, 0.05), (sx * (KW / 2 - 0.06), sy * (KP / 2 - 0.06), 0.025), 'gomma_nera', smussa=0.01))
            p.append(C.box(f'angolare{sx}{sy}', (0.05, 0.05, KH - 0.06), (sx * (KW / 2 - 0.012), sy * (KP / 2 - 0.012), (KH + 0.06) / 2), 'ferro_medio', smussa=0.012))
    for s in (-1, 1):
        x = s * (KW / 2 + 0.01)
        p.append(C.tubo(f'maniglia{s}', [(x, -0.11, KH - 0.08), (x + s * 0.05, -0.1, KH - 0.1), (x + s * 0.05, 0.1, KH - 0.1), (x, 0.11, KH - 0.08)], 0.013, 'ferro_medio'))
    # fascia di rinforzo sul davanti, con la piastra del lucchetto
    p.append(C.box_da('fascia', (-KW / 2 + 0.03, -KP / 2 - 0.01, 0.16), (KW / 2 - 0.03, -KP / 2 + 0.002, 0.22), 'ferro_medio', smussa=0.006))
    p.append(C.box_da('occhiello_piastra', (-0.05, -KP / 2 - 0.014, KH - 0.1), (0.05, -KP / 2 + 0.002, KH - 0.02), 'ferro_medio', smussa=0.006))
    p.append(C.toro('occhiello', 0.022, 0.007, (0, -KP / 2 - 0.022, KH - 0.04), 'acciaio_anello', rot=(0, math.pi / 2, 0), seg=12))
    # metà fisse delle cerniere
    for x in (-0.28, 0.28):
        p.append(C.cil(f'cerniera{x}', 0.016, 0.1, (x, KP / 2 + 0.012, KH), 'ferro_medio', asse='X', smussa=0.004, seg=10))
    # dentro: vassoio a scomparti con i valori
    zv = KH - 0.07
    p.append(C.box_da('pieno', (-KW / 2 + sp, -KP / 2 + sp, 0.08), (KW / 2 - sp, KP / 2 - sp, zv), 'ferro_scuro', smussa=0))
    p.append(C.box_da('vassoio', (-KW / 2 + sp + 0.005, -KP / 2 + sp + 0.005, zv), (KW / 2 - sp - 0.005, KP / 2 - sp - 0.005, zv + 0.012), 'stoffa_blu', smussa=0.003))
    for i in range(1, 3):
        x = -KW / 2 + sp + (KW - 2 * sp) * i / 3
        p.append(C.box_da(f'divisorio_x{i}', (x - 0.006, -KP / 2 + sp, zv), (x + 0.006, KP / 2 - sp, zv + 0.06), 'plastica_grigia', smussa=0.003))
    p.append(C.box_da('divisorio_y', (-KW / 2 + sp, -0.006, zv), (KW / 2 - sp, 0.006, zv + 0.06), 'plastica_grigia', smussa=0.003))
    cx = [-KW / 2 + sp + (KW - 2 * sp) * (i + 0.5) / 3 for i in range(3)]
    cy = [-(KP / 2 - sp) / 2, (KP / 2 - sp) / 2]
    z = zv + 0.012
    # buste gialle con il numero
    for k in range(3):
        p.append(C.box(f'busta{k}', (0.2, 0.13, 0.012), (cx[0] + 0.01 * k, cy[1] - 0.01 * k, z + 0.006 + 0.012 * k), 'cartella_gialla', smussa=0.003, seg=1, rot=(0, 0, 0.15 * (k - 1))))
    # orologio
    p.append(C.cil('orologio_cassa', 0.03, 0.014, (cx[1], cy[1], z + 0.01), 'acciaio_anello', smussa=0.004, seg=16))
    p.append(C.cil('orologio_vetro', 0.024, 0.004, (cx[1], cy[1], z + 0.018), 'bianco_smalto', seg=16))
    p.append(C.box('lancetta', (0.004, 0.018, 0.002), (cx[1], cy[1] + 0.008, z + 0.021), 'inchiostro', smussa=0))
    for s in (-1, 1):
        p.append(C.box(f'cinturino{s}', (0.03, 0.07, 0.006), (cx[1], cy[1] + s * 0.06, z + 0.004), 'similpelle', smussa=0.003, seg=1))
    # telefono
    p.append(C.box('telefono', (0.075, 0.15, 0.012), (cx[2], cy[1], z + 0.006), 'plastica_nera', smussa=0.008, seg=2, rot=(0, 0, 0.2)))
    p.append(C.box('telefono_schermo', (0.063, 0.125, 0.002), (cx[2], cy[1], z + 0.013), 'schermo', smussa=0, rot=(0, 0, 0.2)))
    # portafoglio
    p.append(C.box('portafoglio', (0.12, 0.095, 0.022), (cx[1], cy[0], z + 0.011), 'similpelle', smussa=0.008, seg=2, rot=(0, 0, -0.3)))
    # chiavi di casa sull'anello
    p.append(C.toro('anello', 0.022, 0.003, (cx[2] - 0.03, cy[0], z + 0.004), 'acciaio_anello', seg=14))
    for k, a in enumerate((0.3, 1.2)):
        p.append(C.box(f'chiave{k}', (0.06, 0.014, 0.004), (cx[2] - 0.03 + 0.05 * math.cos(a), cy[0] + 0.05 * math.sin(a), z + 0.004), 'ottone', smussa=0.002, seg=1, rot=(0, 0, a)))
        p.append(C.cil(f'chiave_testa{k}', 0.012, 0.005, (cx[2] - 0.03 + 0.022 * math.cos(a), cy[0] + 0.022 * math.sin(a), z + 0.004), 'ottone', seg=10))
    # catenina e fede
    p.append(C.toro('fede', 0.012, 0.0035, (cx[0] + 0.05, cy[0] + 0.03, z + 0.004), 'ottone', seg=14))
    p.append(C.box('documento', (0.13, 0.09, 0.006), (cx[0] - 0.03, cy[0] - 0.02, z + 0.003), 'cartella_rossa', smussa=0.003, seg=1, rot=(0, 0, 0.1)))
    cassa = C.unisci('E6_CassettaValori', p)

    q = []
    yh = KP / 2 + 0.012
    q.append(C.box_da('coperchio', (-KW / 2 - 0.012, -KP / 2 - 0.015, KH), (KW / 2 + 0.012, KP / 2 + 0.005, KH + KL), 'ferro_scuro', smussa=0.014, seg=3))
    # nervature e targa
    for x in (-0.28, 0.28):
        q.append(C.box_da(f'nervatura{x}', (x - 0.03, -KP / 2 - 0.01, KH + KL), (x + 0.03, KP / 2, KH + KL + 0.012), 'ferro_medio', smussa=0.005))
    q.append(C.box_da('targa', (-0.15, -0.09, KH + KL), (0.15, 0.09, KH + KL + 0.008), 'targhetta', smussa=0.005))
    q.append(C.testo('scritta', 'VALORI', 0.06, 0.006, (0, 0.0, KH + KL + 0.011), (0, 0, 0), 'inchiostro', grassetto=0.002))
    # lingua del lucchetto che scende sull'occhiello, e il lucchetto aperto appeso
    q.append(C.box_da('lingua', (-0.04, -KP / 2 - 0.03, KH - 0.07), (0.04, -KP / 2 - 0.015, KH + KL - 0.01), 'ferro_medio', smussa=0.006))
    q.append(C.box('feritoia', (0.016, 0.02, 0.03), (0, -KP / 2 - 0.03, KH - 0.04), 'inchiostro', smussa=0))
    for x in (-0.28, 0.28):
        for s in (-1, 1):
            q.append(C.cil(f'cerniera{x}{s}', 0.016, 0.05, (x + s * 0.08, yh, KH), 'ferro_medio', asse='X', smussa=0.004, seg=10))
    cop = C.unisci('E6_Coperchio', q, (0, yh, KH))
    C.figlio(cop, cassa)
    return cassa, cop


def _lucchetto():
    """Lucchetto aperto per l'anteprima (non si esporta)."""
    p = [C.box('lucchetto', (0.06, 0.025, 0.055), (0, 0, 0), 'ottone', smussa=0.01, seg=2)]
    p.append(C.tubo('arco', [(-0.018, 0, 0.02), (-0.02, 0, 0.07), (0.0, 0, 0.09), (0.02, 0, 0.07), (0.02, 0, 0.045)], 0.006, 'acciaio_anello'))
    return C.unisci('lucchetto_anteprima', p)


def costruisci(contorno=True):
    C.collezione('E6 Casellario')
    cas, sacchi = _casellario()
    cassa, cop = _cassetta()

    cont = []
    if contorno:
        cont = C.plastico(-1.4, -1.55, 2.0, 0.55, muri=('N', 'W'), alto=2.3, zoccolo=1.2)
        C.collezione('Anteprima (non si esporta)')
        luc = _lucchetto()
        cont.append(luc)

    def posa():
        cas.location = (-0.1, 0.28, 0)
        cassa.location = (1.25, -0.9, 0)
        cassa.rotation_euler.z = math.radians(-18)
        cop.rotation_euler.x = math.radians(-100)
        if contorno:
            luc.location = (0.8, -1.3, 0.0125)
            luc.rotation_euler = (math.radians(90), 0, math.radians(30))

    def posa_aperto():
        # due sacchi tolti dallo scaffale e posati a terra davanti; il coperchio della cassetta resta aperto
        posa()
        bpy.context.view_layer.update()
        dove = {'E6_Sacco_106': ((0.35, -0.75, 0.0), 0.5), 'E6_Sacco_111': ((-0.3, -0.95, 0.0), -0.3)}
        for o in sacchi:
            if o.name in dove:
                (x, y, z), rz = dove[o.name]
                o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z')

    return {
        'nome': NOME, 'radici': [cas, cassa], 'contorno': cont, 'pezzi': {'coperchio': cop, **{o.name[3:].lower(): o for o in sacchi}},
        'viste': [dict(nome='', azimut=24, quota=20, lente=50, posa=posa, inquadra=[cas, cassa, cop] + sacchi + cont, margine=0.95, lato=(1300, 1100)),
                  dict(nome='aperto', azimut=24, quota=20, lente=50, posa=posa_aperto, inquadra=[cas, cassa, cop] + sacchi + cont, margine=0.95, lato=(1300, 1100))],
    }
