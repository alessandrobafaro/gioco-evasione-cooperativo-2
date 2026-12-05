# A30 · Inferriata della portineria (via di fuga 1): l'apertura da 1,20 m nel muro fra il fondo del corridoio dell'Ala C e
# la portineria (piano terra, x = 46, y da 34,6 a 35,8). Da qui il portiere parla con chi arriva dal corridoio, e sul
# vetro c'è il cartello con l'orario della sua pausa (I5_CartelloPausa). Non è una porta: è uno sportello fisso.
# Luce 1,20 × 2,40 m nel muro da 20 cm: in basso il pannello di lamiera verde (fino a 1,00), il bancone d'acciaio dal
# lato del corridoio, sopra il vetro blindato con il passavoce (come A10), davanti al vetro le sbarre tonde con i due
# piatti, in cima un pannello pieno.
#
# Oggetti per il gioco (uno, fisso):
#   A30_Inferriata  origine a terra al centro del vano, sull'asse del muro. Il lato del corridoio (dove stanno i giocatori,
#                   con il bancone e le sbarre) è -Y; il lato della portineria è +Y. Il telaio sporge 1 cm dal muro.
#                   Collisione: ferma i corpi, non lo sguardo.
# Il cartello I5_CartelloPausa va attaccato con il nastro sulla faccia del vetro che dà sul corridoio, fra il vetro e le
# sbarre, girato verso il corridoio (rotazione nulla rispetto ad A30): origine in (0,22, 0,015, 1,24) rispetto ad A30, sotto il primo piatto.
import math
import comune as C
import a10_vetro_blindato as A10

NOME = 'A30-inferriata-portineria'
W, H = 1.20, 2.40
P = 0.08                          # profilo del telaio
YM = 0.11
ZV0, ZV1 = 1.04, 2.10             # vetro
CARTELLO = (0.22, 0.015, 1.24)    # dove va I5_CartelloPausa (sulla faccia del vetro verso il corridoio)


def _inferriata():
    p = []
    a = W / 2
    for s in (-1, 1):
        p.append(C.box_da(f'montante{s}', (s * a, -YM, 0), (s * (a - P), YM, H), 'ferro_scuro', smussa=0.012))
    p.append(C.box_da('traverso_alto', (-a + P, -YM, H - P), (a - P, YM, H), 'ferro_scuro', smussa=0.012))
    # pannello basso di lamiera, con la cornice e la piastra paracolpi
    # il pannello si ferma 2 mm sotto la cima del traverso sotto il vetro, dentro di lui (con le due cime sullo stesso
    # piano i colori si contendevano i pixel); quello in cima comincia 2 mm sopra il fondo del suo traverso
    p.append(C.box_da('pannello_basso', (-a + P, -0.02, 0.0), (a - P, 0.02, ZV0 - 0.002), 'verde_blindo', smussa=0.008))
    for f in (-1, 1):
        y0, y1 = sorted((f * 0.02, f * 0.03))
        p.append(C.box_da(f'specchiatura{f}', (-a + P + 0.08, y0, 0.25), (a - P - 0.08, y1, ZV0 - 0.12), 'verde_blindo', smussa=0.01))
    p.append(C.box_da('paracolpi', (-a + P, -0.035, 0.0), (a - P, -0.02, 0.2), 'acciaio_zincato', smussa=0.005))
    # traverso sotto il vetro e pannello pieno in cima
    p.append(C.box_da('traverso_vetro', (-a + P, -YM, ZV0 - 0.04), (a - P, YM, ZV0), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('pannello_alto', (-a + P, -0.02, ZV1 + 0.002), (a - P, 0.02, H - P), 'verde_blindo', smussa=0.008))
    p.append(C.box_da('traverso_alto_vetro', (-a + P, -YM, ZV1), (a - P, YM, ZV1 + 0.04), 'ferro_scuro', smussa=0.008))
    # vetro blindato con i fermavetri, spostato verso la portineria. I fermavetri entrano 3 mm nello spessore del vetro:
    # a contatto, guardando attraverso il vetro, la sua faccia e quella del ferro si contendevano i pixel
    yv0, yv1 = 0.015, 0.045
    p.append(C.box_da('vetro', (-a + P - 0.01, yv0, ZV0 - 0.01), (a - P + 0.01, yv1, ZV1 + 0.01), 'vetro_blindato', smussa=0.004))
    for k, (q0, q1) in enumerate((((-a + P, ZV0), (-a + P + 0.025, ZV1)), ((a - P - 0.025, ZV0), (a - P, ZV1)),
                                  ((-a + P, ZV0), (a - P, ZV0 + 0.025)), ((-a + P, ZV1 - 0.025), (a - P, ZV1)))):
        p.append(C.box_da(f'fermavetro{k}', (q0[0], yv1 - A10.INCASSO, q0[1]), (q1[0], yv1 + 0.02, q1[1]), 'ferro_scuro', smussa=0.005))
    for f, y in ((-1, yv0), (1, yv1)):
        A10._passavoce(p, -0.22, 1.58, y, f)
    # bancone d'acciaio dal lato del corridoio, sotto il vetro, con i sostegni
    p.append(C.box_da('bancone', (-a - 0.04, -YM - 0.3, ZV0 - 0.04), (a + 0.04, -YM + 0.02, ZV0 - 0.005), 'inox', smussa=0.01))
    p.append(C.box_da('bancone_bordo', (-a - 0.04, -YM - 0.3, ZV0 - 0.005), (a + 0.04, -YM - 0.285, ZV0 + 0.01), 'inox', smussa=0.005))
    for x in (-a + 0.12, a - 0.12):
        p.append(C.box_da(f'sostegno{x}', (x - 0.012, -YM - 0.24, ZV0 - 0.24), (x + 0.012, -YM, ZV0 - 0.04), 'ferro_medio', smussa=0.006))
    # sbarre davanti al vetro, dal lato del corridoio
    ys = -0.07
    n = 8
    for k in range(n):
        x = -a + P + (W - 2 * P) * (k + 0.5) / n
        p.append(C.cil(f'sbarra{k}', 0.016, ZV1 + 0.04 - ZV0, (x, ys, (ZV0 + ZV1 + 0.04) / 2), 'ferro_scuro', seg=10))
    for z in (1.42, 1.8):
        p.append(C.box_da(f'piatto{z}', (-a + P, ys - 0.024, z - 0.022), (a - P, ys + 0.024, z + 0.022), 'ferro_scuro', smussa=0.007))
    # viti
    for f in (-1, 1):
        for x in (-a + P / 2, a - P / 2):
            for z in (0.3, 1.2, 2.1):
                p.append(C.cil(f'vite{f}{x}{z}', 0.01, 0.006, (x, f * (YM + 0.002), z), 'ferro_medio', asse='Y', smussa=0.002, seg=8))
    return C.unisci('A30_Inferriata', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('A30 Inferriata della portineria')
    inf = _inferriata()
    cont = []
    if contorno:
        import i5_cartelli_via1 as I5
        C.collezione('Anteprima (non si esporta)')
        cart = I5._cartello_pausa()
        cart.location = CARTELLO
        cont.append(cart)
        t = 0.1
        a = W / 2
        cont.append(C.box_da('pavimento', (-1.6, -1.6, -0.08), (1.6, 1.2, 0), 'pavimento', smussa=0.02))
        for nome, q0, q1 in (('muro_sx', (-1.6, 0), (-a, 3.2)), ('muro_dx', (a, 0), (1.6, 3.2)), ('muro_sopra', (-a, H), (a, 3.2))):
            cont.append(C.box_da(nome, (q0[0], -t, q0[1]), (q1[0], t, q1[1]), 'intonaco', smussa=0))
            if q0[1] < 1.2:
                cont.append(C.box_da(nome + '_zoccolo', (q0[0], -t - 0.005, q0[1]), (q1[0], -t, min(q1[1], 1.2)), 'zoccolo', smussa=0))

    return {
        'nome': NOME, 'radici': [inf], 'contorno': cont,
        'viste': [dict(nome='', azimut=22, quota=10, lente=45, posa=None, inquadra=[inf, cont[0]], margine=0.92, lato=(1100, 1200))],
    }
