# G6 · Scala a pioli di legno, lunga 3,00 m, appesa di piatto al muro del deposito su due ganci.
# Nel deposito (sotterraneo, h 3,00 m) sta sul muro ovest; è la scala che serve per arrivare ai lucernari e ai tetti.
#
# Oggetti per il gioco:
#   G6_Ganci  due ganci a muro con la piastra; origine sul muro (piano y = 0) a terra, a metà fra i due ganci;
#             sporgono verso -Y. I ganci sono alla loro quota vera (piano del braccio a 1,50 m da terra).
#   G6_Scala  oggetto da raccogliere, figlio dei ganci. La mesh è costruita distesa sul piano XY come se fosse
#             a terra (lunga lungo X, larga lungo Y), origine al centro. Da appesa ha rotazione X = +90° e sta
#             a (0, -0,07, 1,72) rispetto ai ganci; quando un giocatore la prende si sgancia dal padre.
import math
import comune as C

NOME = 'G6-scala-a-pioli'
L = 3.00                 # lunghezza
W = 0.44                 # larghezza fuori tutto
MS = (0.048, 0.085)      # sezione dei montanti: larghezza nel piano della scala, spessore
N_PIOLI = 11
APPESA = (0.0, -0.072, 1.72)     # centro della scala appesa, nel riferimento dei ganci
XG = 0.95                # ganci a ±XG

C.colori({'g6_legno_pioli': ('#B98653', 0.70, 0)})


def _scala():
    p = []
    ym = W / 2 - MS[0] / 2
    for s in (-1, 1):
        p.append(C.box(f'montante{s}', (L, MS[0], MS[1]), (0, s * ym, 0), 'legno_chiaro', smussa=0.012, seg=3))
        # puntali di gomma alle due estremità
        for e in (-1, 1):
            p.append(C.box(f'puntale{s}{e}', (0.07, MS[0] + 0.012, MS[1] + 0.012), (e * (L / 2 - 0.03), s * ym, 0), 'gomma_nera', smussa=0.012, seg=2))
    passo = (L - 0.3) / (N_PIOLI - 1)
    for k in range(N_PIOLI):
        x = -L / 2 + 0.15 + k * passo
        p.append(C.cil(f'piolo{k}', 0.024, W - 0.02, (x, 0, 0), 'g6_legno_pioli', asse='Y', seg=10))
    # tiranti di ferro sotto il secondo e il penultimo piolo, con i dadi sui montanti
    for x in (-L / 2 + 0.15 + passo, L / 2 - 0.15 - passo):
        p.append(C.cil(f'tirante{x}', 0.007, W + 0.012, (x + 0.05, 0, -0.018), 'ferro_scuro', asse='Y', seg=8))
        for s in (-1, 1):
            p.append(C.cil(f'dado{x}{s}', 0.013, 0.012, (x + 0.05, s * (W / 2 + 0.006), -0.018), 'ferro_scuro', asse='Y', seg=8))
    return C.unisci('G6_Scala', p, (0, 0, 0))


def _ganci():
    p = []
    zb = APPESA[2] - (W / 2 - MS[0] / 2) - MS[0] / 2      # sotto del montante basso
    prof = 0.16                                           # sporgenza del braccio
    for s in (-1, 1):
        x = s * XG
        p.append(C.box_da(f'piastra{s}', (x - 0.04, -0.012, zb - 0.13), (x + 0.04, 0, zb + 0.06), 'ferro_scuro', smussa=0.006))
        for z in (zb - 0.095, zb + 0.03):
            p.append(C.cil(f'vite{s}{z}', 0.011, 0.012, (x, -0.016, z), 'ferro_medio', asse='Y', seg=10))
        # braccio con la punta rialzata e la guaina di gomma
        p.append(C.box_da(f'braccio{s}', (x - 0.022, -prof, zb - 0.035), (x + 0.022, -0.012, zb), 'ferro_scuro', smussa=0.008))
        p.append(C.box_da(f'puntone{s}', (x - 0.018, -0.03, zb - 0.11), (x + 0.018, -0.012, zb - 0.035), 'ferro_scuro', smussa=0.006))
        p.append(C.box_da(f'punta{s}', (x - 0.022, -prof, zb - 0.035), (x + 0.022, -prof + 0.035, zb + 0.07), 'ferro_scuro', smussa=0.008))
        p.append(C.cil(f'guaina{s}', 0.024, 0.04, (x, -prof + 0.0175, zb + 0.075), 'rosso_sicurezza', smussa=0.008, seg=10))
    return C.unisci('G6_Ganci', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('G6 Scala a pioli')
    ganci = _ganci()
    scala = _scala()
    scala.location = APPESA
    scala.rotation_euler = (math.radians(90), 0, 0)
    C.figlio(scala, ganci)

    cont = []
    if contorno:
        cont = C.plastico(-1.9, -1.1, 1.9, 0.0, muri=('N',), alto=2.6)

    return {
        'nome': NOME, 'radici': [ganci], 'contorno': cont, 'pezzi': {'scala': scala},
        'viste': [dict(nome='', azimut=24, quota=12, lente=50, inquadra=[ganci, scala], margine=0.84, lato=(1300, 800))],
    }
