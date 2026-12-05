# A23 · Canalina di scolo delle docce (pianta: larga 0,22 m, lunga 5,60 lungo la parete delle docce).
# Canale in acciaio inox annegato nel pavimento, profondo 10 cm, con un velo d'acqua sul fondo e la griglia a
# feritoie trasversali appoggiata sopra, a filo pavimento. Due moduli da mettere in fila: 1 m (con lo scarico al
# centro) e 2 m. Le griglie si sollevano: sotto, nell'unica stanza della testata senza telecamera, si nasconde roba.
#
# Oggetti per il gioco (origine a filo pavimento, al centro del modulo; il canale corre lungo X):
#   A23_Canalina1m      canale 1,00 × 0,22, testate chiuse, scarico tondo al centro (scende fino a -0,25)
#     A23_Griglia1m     figlio; origine al centro, a filo pavimento: si solleva su Z (0 → +0,05) e si sposta.
#   A23_Canalina2m      canale 2,00 × 0,22, testate chiuse
#     A23_Griglia2m     figlio; come sopra.
# Le testate sono a x = ±L/2: in fila, le testate di due moduli vicini combaciano.
import math
import comune as C

NOME = 'A23-canalina-docce'
LA, LI, PR = 0.22, 0.16, 0.10       # larghezza fuori, luce, profondità


def _canalina(L, scarico):
    p = []
    a, b = LA / 2, LI / 2
    p.append(C.box_da('fondo', (-L / 2, -a + 0.01, -PR - 0.015), (L / 2, a - 0.01, -PR), 'inox', smussa=0.004))
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (-L / 2, min(s * b, s * (b + 0.012)), -PR), (L / 2, max(s * b, s * (b + 0.012)), -0.02), 'inox', smussa=0.003))
        # bordo a vista, a filo pavimento, con la battuta della griglia
        p.append(C.box_da(f'bordo{s}', (-L / 2, min(s * b, s * a), -0.02), (L / 2, max(s * b, s * a), 0.0), 'inox', smussa=0.004))
    for s in (-1, 1):
        p.append(C.box_da(f'testata{s}', (s * L / 2 - (0.012 if s > 0 else 0), -b, -PR), (s * L / 2 + (0.012 if s < 0 else 0), b, -0.02), 'inox', smussa=0.003))
    # velo d'acqua sul fondo (staccato 2 mm: l'acqua si vede dalle due parti, e la sua faccia di sotto a filo del fondo
    # si contenderebbe i pixel con l'inox)
    p.append(C.box_da('acqua', (-L / 2 + 0.012, -b + 0.002, -PR + 0.002), (L / 2 - 0.012, b - 0.002, -PR + 0.012), 'acqua', smussa=0))
    if scarico:
        p.append(C.cil('pozzetto', 0.055, 0.03, (0, 0, -PR + 0.004), 'ferro_medio', smussa=0.004, seg=16))
        p.append(C.cil('grigliola', 0.04, 0.01, (0, 0, -PR + 0.02), 'ferro_scuro', seg=12))
        p.append(C.cil('tubo', 0.04, 0.16, (0, 0, -PR - 0.095), 'plastica_grigia', seg=12))
    can = C.unisci(f'A23_Canalina{L:g}m', p)

    q = []
    g = LI / 2 - 0.004
    zt = 0.0
    q.append(C.box_da('telaio_a', (-L / 2 + 0.004, -g, zt - 0.02), (L / 2 - 0.004, -g + 0.014, zt), 'inox', smussa=0.003))
    q.append(C.box_da('telaio_b', (-L / 2 + 0.004, g - 0.014, zt - 0.02), (L / 2 - 0.004, g, zt), 'inox', smussa=0.003))
    n = int(L / 0.07)
    for k in range(n + 1):
        x = -L / 2 + 0.01 + k * (L - 0.02) / n
        q.append(C.box_da(f'barretta{k}', (x - 0.01, -g + 0.01, zt - 0.018), (x + 0.01, g - 0.01, zt - 0.001), 'inox', smussa=0))
    for x in (-L / 2 + 0.15, L / 2 - 0.15):
        q.append(C.box_da(f'presa{x}', (x - 0.03, -0.012, zt - 0.003), (x + 0.03, 0.012, zt + 0.002), 'ferro_medio', smussa=0.002))
    gr = C.unisci(f'A23_Griglia{L:g}m', q)
    C.figlio(gr, can)
    return can, gr


def costruisci(contorno=True):
    C.collezione('A23 Canalina delle docce')
    c1, g1 = _canalina(1.0, True)
    c2, g2 = _canalina(2.0, False)

    Q = 0.4                  # pavimento dell'anteprima alzato (sotto lo zero non si vede niente)
    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        pav = C.box_da('pavimento', (-2.1, -0.55, 0), (1.25, 1.2, Q), 'piastrella', smussa=0.02)
        C.buca(pav, 'scasso', (3.0, LA, 0.3), (-0.5, 0.35, Q))
        cont.append(pav)
        cont.append(C.box_da('parete', (-2.1, 1.2, 0), (1.25, 1.32, Q + 2.0), 'piastrella', smussa=0.01))
        for x in (-1.3, 0.3):
            cont.append(C.cil(f'tubo_doccia{x}', 0.016, 1.3, (x, 1.17, Q + 1.4), 'inox', seg=10))
            cont.append(C.cil(f'braccio{x}', 0.014, 0.25, (x, 1.06, Q + 2.03), 'inox', asse='Y', seg=10))
            cont.append(C.cil(f'soffione{x}', 0.07, 0.04, (x, 0.95, Q + 1.99), 'inox', smussa=0.01, seg=16))
            cont.append(C.cil(f'rubinetto{x}', 0.03, 0.06, (x, 1.17, Q + 1.1), 'inox', asse='Y', smussa=0.01))

    def posa():
        c1.location = (0.5, 0.35, Q)
        c2.location = (-1.0, 0.35, Q)
        g2.location = (0.25, -0.42, 0.022)
        g2.rotation_euler.z = math.radians(-14)

    return {
        'nome': NOME, 'radici': [c1, c2], 'contorno': cont, 'pezzi': {'griglia1m': g1, 'griglia2m': g2},
        'viste': [dict(nome='', azimut=24, quota=30, lente=50, posa=posa, inquadra=[c1, c2, g1, g2] + cont, margine=0.94, lato=(1300, 900))],
    }
