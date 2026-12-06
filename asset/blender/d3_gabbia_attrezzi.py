# D3 · Gabbia degli attrezzi dell'officina: il recinto di rete con la porta col lucchetto e lo sportello di consegna.
# Dalla pianta: 3,40 × 3,00 m nell'angolo sud-est della stanza (x 22,5–25,9, y 40,8–43,8). Il recinto sale fino al
# soffitto (3,20 m) sul davanti (-Y, la linea y = 40,8 della pianta) e sul fianco destro (+X, la linea x = 22,5);
# dietro (+Y) e a sinistra (-X) ci sono i muri della stanza, e sul davanti, a sinistra della porta, il moncone di muro
# della pianta (x 25,4–26). La porta (luce 0,9 m, x 24,5–25,4 in pianta) ha le cerniere sul moncone e il lucchetto;
# sopra la porta l'edificio mette l'architrave in muratura (spesso 10 cm, y 40,75–40,85, dalla cima della porta al
# soffitto): lì niente rete né correnti, che ci finirebbero sepolti, e la targa ATTREZZI sta sulla sua faccia;
# sul fianco destro, all'altezza della scrivania del capo d'arte che sta dentro, lo sportello di consegna con la
# mensola passante. Dentro non c'è altro: il pannello a sagome è D12 (sul muro di fondo), la scrivania e la sedia D10,
# gli attrezzi e il registro sono oggetti del gioco.
#
# Oggetti per il gioco:
#   D3_Gabbia        origine a terra al centro dell'ingombro (x 24,2, y 42,3 in pianta, con dir 270 e senza specchio:
#                    x di pianta = 24,2 - x, y di pianta = 42,3 + y); fissa (rete, montanti, correnti, sportello, cartello)
#     D3_Scritta     la scritta ATTREZZI sul cartello sopra la porta, origine al suo centro
#     D3_Porta       perno sulla cerniera a sinistra (sul moncone di muro): si apre verso fuori ruotando su Z da 0 a -100°
#       D3_Lucchetto origine dove l'arco entra nell'occhiello: si toglie (lungo -Y) prima di aprire
# La collisione delle reti e della porta è quella delle grate e della porta della pianta (edificio): l'arredo non ne ha.
import math
from mathutils import Matrix
import comune as C

NOME = 'D3-gabbia-attrezzi'
A = 1.70                         # fianco destro (+X): la linea x = 22,5 della pianta
B = 1.50                         # davanti (-Y): la linea y = 40,8; dietro, la faccia del muro sud
HZ = 3.20
PASSO = 0.15                     # maglia della rete (più larga del vero, per leggerla)
PORTA = (-1.19, -0.33, 2.1)      # cerniera, battuta, altezza: x 25,39–24,53 in pianta (la porta pt:91 è 24,5–25,4)
SPORT = (-1.13, -0.57, 0.95, 1.35)  # sportello sul fianco: y0, y1, z0, z1 (y 41,17–41,73 in pianta, sopra la scrivania)
MONCONE = -1.195                 # dove finisce il moncone di muro (x 25,4 in pianta), 5 mm prima
ARCHITRAVE = 0.05                # mezzo spessore dell'architrave sopra la porta: la sua faccia sulla stanza è a yf - 0,05
# In gioco la gabbia è alta K volte il vero fino a 2,15 m e poi si allunga fino al soffitto (dati/proporzioni.json,
# «soffitto»: [2,15, 3,05]): fra le due quote un centimetro del modello diventa ALLUNGA centimetri. La targa, che sta
# lì in mezzo, è disegnata schiacciata di tanto in altezza, perché in gioco torni alle sue proporzioni.
ALLUNGA = (3.05 - 0.8446 * 2.15) / (3.05 - 2.15)

C.colori({
    'd3_rete':     ('#B3BCC1', 0.45, 0),
})


def _rete(nome, x0, y0, x1, y1, z0, z1, p, passo=PASSO, filo=0.012):
    """Rete elettrosaldata in un piano verticale da (x0, y0) a (x1, y1), fra z0 e z1."""
    lung = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / lung, (y1 - y0) / lung
    nv = max(1, round(lung / passo))
    nz = max(1, round((z1 - z0) / passo))
    for k in range(1, nv):
        t = lung * k / nv
        x, y = x0 + ux * t, y0 + uy * t
        p.append(C.box_da(f'{nome}_v{k}', (x - filo / 2, y - filo / 2, z0), (x + filo / 2, y + filo / 2, z1), 'd3_rete', smussa=0))
    for k in range(1, nz):
        z = z0 + (z1 - z0) * k / nz
        # i fili orizzontali stanno appena fuori dai verticali
        ox, oy = -uy * filo, ux * filo
        p.append(C.box_da(f'{nome}_o{k}', (min(x0, x1) + ox - filo / 2 * abs(uy), min(y0, y1) + oy - filo / 2 * abs(ux), z - filo / 2),
                          (max(x0, x1) + ox + filo / 2 * abs(uy), max(y0, y1) + oy + filo / 2 * abs(ux), z + filo / 2), 'd3_rete', smussa=0))


def _montante(nome, x, y, p, z1=HZ, piede=True):
    p.append(C.box_da(nome, (x - 0.025, y - 0.025, 0), (x + 0.025, y + 0.025, z1), 'ferro_scuro', smussa=0.006, seg=1))
    if piede:
        p.append(C.box_da(nome + '_piede', (x - 0.05, y - 0.05, 0), (x + 0.05, y + 0.05, 0.01), 'ferro_scuro', smussa=0.003, seg=1))


def _corrente(nome, q0, q1, z, p):
    p.append(C.box_da(nome, (min(q0[0], q1[0]) - 0.02, min(q0[1], q1[1]) - 0.02, z - 0.02),
                      (max(q0[0], q1[0]) + 0.02, max(q0[1], q1[1]) + 0.02, z + 0.02), 'ferro_scuro', smussa=0.004, seg=1))


def costruisci(contorno=True):
    C.collezione('D3 Gabbia degli attrezzi')
    p = []
    yf = -B
    yd = B - 0.03                 # l'ultimo montante del fianco, 5 mm prima del muro di fondo
    xb = PORTA[1] + 0.03          # montante della battuta
    # montanti: battuta, a metà del davanti, angolo, lungo il fianco (ai lati dello sportello) e in fondo
    for nome, x, y in (('m_battuta', xb, yf), ('m_davanti', 0.7, yf), ('m_angolo', A, yf), ('m_sport0', A, SPORT[0] - 0.03),
                       ('m_sport1', A, SPORT[1] + 0.03), ('m_fianco', A, 0.55), ('m_fondo', A, yd)):
        # il montante d'angolo sta nel moncone di muro della pianta (spesso 10 cm, x 22,45–22,55): il suo piede, largo
        # 10 cm, aveva le facce sulle facce del muro
        _montante(nome, x, y, p, piede=nome != 'm_angolo')
    # correnti in basso, all'altezza della porta e in cima, sul davanti e sul fianco
    for z in (0.06, PORTA[2] + 0.05, HZ - 0.03):
        _corrente(f'corr_f{z}', (xb, yf), (A, yf), z, p)
        _corrente(f'corr_d{z}', (A, yf), (A, yd), z, p)
    # sopra la porta, fra la sua cima (in gioco 1,77 m) e l'architrave in muratura (1,84 m), il traverso di ferro: entra
    # 1 cm nel muro e finisce 1 cm prima della sua faccia di testa, dentro il montante della battuta
    za_muro = 2.15 + (0.8446 * 2.18 - 0.8446 * 2.15) / ALLUNGA
    p.append(C.box_da('architrave_porta', (MONCONE, yf - 0.02, PORTA[2] + 0.005), (xb - 0.01, yf + 0.02, za_muro + 0.01 / ALLUNGA), 'ferro_scuro', smussa=0.004, seg=1))
    # reti: davanti e sul fianco (intorno allo sportello). Quella del davanti comincia 1 cm dentro il montante della
    # battuta, non al suo centro: lì cade la faccia di testa dell'architrave (x 24,5 in pianta), e i capi dei fili
    # orizzontali ci stavano sopra
    _rete('rete_f', xb - 0.01, yf, A, yf, 0.08, HZ - 0.05, p)
    y0, y1, z0, z1 = SPORT
    _rete('rete_d1', A, yf, A, y0 - 0.03, 0.08, HZ - 0.05, p)
    _rete('rete_d2a', A, y0 - 0.03, A, y1 + 0.03, 0.08, z0, p)
    _rete('rete_d2b', A, y0 - 0.03, A, y1 + 0.03, z1, HZ - 0.05, p)
    _rete('rete_d3', A, y1 + 0.03, A, yd, 0.08, HZ - 0.05, p)
    # sportello di consegna: cornice, mensola passante (dentro sta sopra la scrivania, fuori ci si appoggia),
    # cartello delle firme
    for nome, q0, q1 in (('sp_basso', (y0, z0 - 0.02), (y1, z0 + 0.02)), ('sp_alto', (y0, z1 - 0.02), (y1, z1 + 0.02))):
        p.append(C.box_da(nome, (A - 0.025, q0[0], q0[1]), (A + 0.025, q1[0], q1[1]), 'ferro_scuro', smussa=0.004, seg=1))
    p.append(C.box_da('mensola', (A - 0.2, y0 + 0.02, z0 + 0.02), (A + 0.2, y1 - 0.02, z0 + 0.045), 'legno_chiaro', smussa=0.006, seg=1))
    p.append(C.box_da('cartello_firme', (A + 0.02, y0 + 0.08, z1 + 0.05), (A + 0.03, y1 - 0.08, z1 + 0.2), 'targhetta', smussa=0.006, seg=1))
    for k in range(2):
        p.append(C.box_da(f'cartello_riga{k}', (A + 0.028, y0 + 0.12 + 0.1 * k, z1 + 0.09 + k * 0.05), (A + 0.034, y1 - 0.12, z1 + 0.11 + k * 0.05),
                          'inchiostro', smussa=0))
    # cartello ATTREZZI sull'architrave sopra la porta (in gioco a 2,45 m, alto 20 cm): la targa sporge 12 mm dalla
    # faccia del muro e ci entra di 1 cm, la scritta sporge 3 mm dalla targa e ci entra di 3 (nessuna faccia sulle
    # facce dell'altro); riscontro del lucchetto
    xm = (PORTA[0] + PORTA[1]) / 2
    zs = 2.15 + (2.45 - 0.8446 * 2.15) / ALLUNGA
    ht = 0.1 / ALLUNGA
    ym = yf - ARCHITRAVE
    p.append(C.box_da('targa', (xm - 0.4, ym - 0.012, zs - ht), (xm + 0.4, ym + 0.01, zs + ht), 'giallo_sicurezza', smussa=0.006, seg=1))
    scritta = C.testo('D3_Scritta', 'ATTREZZI', 0.11, 0.006, (xm, ym - 0.012, zs), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002)
    scritta.data.transform(Matrix.Diagonal((1, 1 / ALLUNGA, 1, 1)))     # la y della scritta, ruotata, è l'altezza
    p.append(C.box_da('occhiello_piastra', (PORTA[1] + 0.005, yf - 0.035, 1.02), (PORTA[1] + 0.055, yf - 0.025, 1.12), 'ferro_medio', smussa=0.003, seg=1))
    p.append(C.toro('occhiello', 0.02, 0.006, (PORTA[1] + 0.03, yf - 0.06, 1.07), 'ferro_medio', rot=(0, math.pi / 2, 0), seg=12))
    gabbia = C.unisci('D3_Gabbia', p, (0, 0, 0))
    C.figlio(scritta, gabbia)

    # porta: telaio, rete, cerniere (sul moncone di muro), maniglia e chiavistello col lucchetto
    q = []
    x0, x1 = PORTA[0] + 0.005, PORTA[1] - 0.005
    za, zb = 0.06, PORTA[2]
    yd2 = yf - 0.045
    for nome, c0, c1 in (('p_sx', (x0, za), (x0 + 0.04, zb)), ('p_dx', (x1 - 0.04, za), (x1, zb)), ('p_basso', (x0, za), (x1, za + 0.04)),
                         ('p_alto', (x0, zb - 0.04), (x1, zb)), ('p_mezzo', (x0, 1.0), (x1, 1.04))):
        q.append(C.box_da(nome, (c0[0], yd2 - 0.02, c0[1]), (c1[0], yd2 + 0.02, c1[1]), 'ferro_scuro', smussa=0.005, seg=1))
    _rete('rete_porta_a', x0 + 0.04, yd2, x1 - 0.04, yd2, za + 0.04, 1.0, q)
    _rete('rete_porta_b', x0 + 0.04, yd2, x1 - 0.04, yd2, 1.04, zb - 0.04, q)
    for z in (0.3, 1.05, 1.85):
        q.append(C.cil(f'cerniera{z}', 0.016, 0.1, (PORTA[0] - 0.005, yd2, z), 'ferro_medio', seg=8))
    q.append(C.box_da('chiavistello', (x1 - 0.12, yd2 - 0.04, 1.05), (x1 + 0.03, yd2 - 0.025, 1.09), 'ferro_medio', smussa=0.004, seg=1))
    q.append(C.box_da('maniglia', (x1 - 0.12, yd2 - 0.08, 1.18), (x1 - 0.09, yd2 - 0.02, 1.36), 'plastica_nera', smussa=0.012, seg=1))
    porta = C.unisci('D3_Porta', q, (PORTA[0] - 0.005, yd2, 0))
    yl, zl = yf - 0.06, 1.07
    lp = [C.box_da('lucchetto_corpo', (PORTA[1] + 0.03 - 0.032, yl - 0.012, zl - 0.085), (PORTA[1] + 0.03 + 0.032, yl + 0.012, zl - 0.03), 'ottone', smussa=0.008, seg=2),
          C.toro('lucchetto_arco', 0.021, 0.0055, (PORTA[1] + 0.03, yl, zl - 0.03), 'acciaio_anello', rot=(math.pi / 2, 0, 0), seg=14)]
    lucchetto = C.unisci('D3_Lucchetto', lp, (PORTA[1] + 0.03, yl, zl - 0.01))
    C.figlio(lucchetto, porta)
    C.figlio(porta, gabbia)

    cont = []
    if contorno:
        # il pavimento, il muro di fondo e quello di sinistra; il moncone di muro accanto alla porta
        cont = C.plastico(-A, -B - 0.9, A + 0.6, B, muri=('N', 'W'), alto=HZ, zoccolo=1.2)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('moncone', (-A, yf - 0.05, 0), (MONCONE - 0.005, yf + 0.05, HZ), 'intonaco', smussa=0))
        # l'architrave sopra la porta, da dove comincia in gioco (1,84 m) al soffitto, nelle quote del modello
        cont.append(C.box_da('architrave', (MONCONE - 0.005, yf - ARCHITRAVE, za_muro), (xb, yf + ARCHITRAVE, HZ), 'intonaco', smussa=0))

    def posa(aperta):
        def f():
            porta.rotation_euler.z = math.radians(-95 if aperta else 0)
            lucchetto.hide_render = aperta
        return f

    tutti = [gabbia, porta, lucchetto] + cont
    return {
        'nome': NOME, 'radici': [gabbia], 'contorno': cont, 'pezzi': {'porta': porta, 'lucchetto': lucchetto},
        'viste': [
            dict(nome='', azimut=22, quota=14, lente=40, posa=posa(True), inquadra=tutti, margine=0.95, lato=(1200, 1100)),
            dict(nome='chiusa', azimut=-30, quota=12, lente=40, posa=posa(False), inquadra=tutti, margine=0.95, lato=(1200, 1100)),
        ],
    }
