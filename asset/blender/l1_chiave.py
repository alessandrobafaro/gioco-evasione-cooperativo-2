# L1 · Chiave di cella con anello ed etichetta numerata. Oggetto da raccogliere.
# Un solo oggetto, adagiato sul piano XY (come se fosse a terra); origine al centro, per farlo girare quando aspetta
# di essere raccolto. È grande il doppio di una chiave vera, come le chiavi dei cartoni: deve leggersi da lontano.
import math
import comune as C

NOME = 'L1-chiave'


def costruisci(contorno=True):
    C.collezione('L1 Chiave')
    p = []
    sp = 0.012               # spessore della chiave
    # testa ad anello
    p.append(C.toro('anello_testa', 0.05, 0.016, (-0.11, 0, 0), 'ottone', schiaccia=0.55, seg=28))
    p.append(C.cil('collo', 0.017, 0.04, (-0.05, 0, 0), 'ottone', asse='X', smussa=0.004))
    for x in (-0.06, -0.035):
        p.append(C.cil(f'collare{x}', 0.024, 0.012, (x, 0, 0), 'ottone', asse='X', smussa=0.004))
    # canna
    p.append(C.cil('canna', 0.014, 0.2, (0.07, 0, 0), 'ottone', asse='X'))
    p.append(C.sfera('punta', 0.016, (0.17, 0, 0), 'ottone', seg=14))
    # mappa a tre denti
    for nome, x0, x1, y0 in (('base', 0.10, 0.165, -0.026), ('dente1', 0.10, 0.118, -0.068),
                             ('dente2', 0.127, 0.14, -0.058), ('dente3', 0.148, 0.165, -0.068)):
        p.append(C.box_da(f'mappa_{nome}', (x0, y0, -sp / 2), (x1, -0.004, sp / 2), 'ottone', smussa=0.003))
    # anello portachiavi e targhetta rossa con il numero
    p.append(C.toro('anello', 0.032, 0.0045, (-0.17, 0.0, 0.002), 'acciaio_anello', rot=(math.radians(14), 0, 0), seg=28))
    xe, ye = -0.255, -0.03
    rot = math.radians(-18)
    p.append(C.box('etichetta', (0.11, 0.058, 0.009), (xe, ye, 0), 'rosso_etichetta', smussa=0.012, seg=3, rot=(0, 0, rot)))
    p.append(C.toro('occhiello', 0.008, 0.003, (xe + 0.045 * math.cos(rot), ye + 0.045 * math.sin(rot), 0.002), 'acciaio_anello', seg=16))
    p.append(C.testo('numero', '12', 0.036, 0.003, (xe - 0.008 * math.cos(rot), ye - 0.008 * math.sin(rot), 0.0055), (0, 0, rot), 'targhetta', grassetto=0.0015))

    chiave = C.unisci('L1_Chiave', p, (-0.05, -0.02, 0))
    chiave.location = (0, 0, 0)

    def posa():
        chiave.location.z = 0.017       # appoggiata a terra
        chiave.rotation_euler.z = math.radians(-20)

    return {
        'nome': NOME, 'radici': [chiave], 'contorno': [],
        'viste': [dict(nome='', azimut=10, quota=48, lente=60, posa=posa, inquadra=[chiave], margine=0.8, lato=(1100, 900))],
    }
