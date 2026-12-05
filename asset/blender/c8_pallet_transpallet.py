# C8 · Pallet e transpallet della baia di carico.
# Pallet di legno 1,20 × 0,80 × 0,144 m (tre correnti sotto, nove blocchetti, tre traverse, cinque assi sopra), vuoto e
# carico di cartoni avvolti nel film; transpallet manuale con forche da 1,15 m, larghezza 0,49 m.
# Il lato lungo del pallet è lungo Y: le forche entrano da -Y (davanti) o da +Y.
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine, a terra al centro dell'ingombro):
#   C8_Pallet         pallet vuoto
#   C8_PalletCarico   pallet con due strati e mezzo di cartoni avvolti nel film (alto 1,20 m)
#   C8_Transpallet    corpo e forche (le forche guardano -Y), origine a terra al centro delle forche
#     C8_Sterzo       pompa e ruote sterzanti, perno sull'asse della pompa: sterza ruotando su Z da -90° a +90°
#       C8_Timone     timone, perno sul fulcro in cima alla pompa: si abbassa verso chi tira ruotando su X
#                     da 0 (dritto) a -75°
import math
import comune as C

NOME = 'C8-pallet-transpallet'
PX, PY = 0.80, 1.20            # pallet: larghezza e lunghezza
FX = 0.165                     # centro delle forche (|x|)
FL = 1.15                      # lunghezza delle forche
YP = 0.62                      # asse della pompa (y)

C.colori({
    'c8_legno':  ('#CFA46A', 0.80, 0),
    'c8_blocco': ('#B8874F', 0.80, 0),
    'c8_film':   ('#DDEBF0', 0.20, 0, 0.3),
})


def _pallet_parti(nome, p):
    a, b = PX / 2, PY / 2
    xs = (-a + 0.05, 0.0, a - 0.05)
    for k, x in enumerate(xs):
        w = 0.1 if k != 1 else 0.145
        p.append(C.box_da(f'{nome}_corrente{k}', (x - w / 2, -b, 0), (x + w / 2, b, 0.022), 'c8_legno', smussa=0.004, seg=1))
        for j, y in enumerate((-b + 0.0725, 0.0, b - 0.0725)):
            p.append(C.box_da(f'{nome}_blocco{k}{j}', (x - w / 2, y - 0.0725, 0.022), (x + w / 2, y + 0.0725, 0.1), 'c8_blocco', smussa=0.006, seg=1))
    for j, y in enumerate((-b + 0.0725, 0.0, b - 0.0725)):
        p.append(C.box_da(f'{nome}_traversa{j}', (-a, y - 0.0725, 0.1), (a, y + 0.0725, 0.122), 'c8_legno', smussa=0.004, seg=1))
    larghe = (0.145, 0.1, 0.145, 0.1, 0.145)
    passo = (PX - sum(larghe)) / 4
    x = -a
    for k, w in enumerate(larghe):
        p.append(C.box_da(f'{nome}_asse{k}', (x, -b, 0.122), (x + w, b, 0.144), 'c8_legno', smussa=0.004, seg=1))
        # i chiodi, tre per traversa
        for j, y in enumerate((-b + 0.0725, 0.0, b - 0.0725)):
            p.append(C.cil(f'{nome}_chiodo{k}{j}', 0.008, 0.004, (x + w / 2, y, 0.145), 'ferro_scuro', seg=6))
        x += w + passo


def _carico(p):
    """Cartoni su due strati e mezzo, il film estensibile e il foglio della bolla."""
    z0 = 0.144
    cart = [(-0.2, -0.3, 0.4, 0.6), (0.2, -0.3, 0.4, 0.6), (-0.2, 0.3, 0.4, 0.6), (0.2, 0.3, 0.4, 0.6)]
    for s, h in enumerate((0.36, 0.36)):
        for k, (x, y, w, d) in enumerate(cart):
            z = z0 + s * 0.36
            p.append(C.box_da(f'cartone{s}{k}', (x - w / 2 + 0.004, y - d / 2 + 0.004, z), (x + w / 2 - 0.004, y + d / 2 - 0.004, z + h - 0.004), 'cartone', smussa=0.012, seg=1))
            p.append(C.box_da(f'nastro{s}{k}', (x - 0.025, y - d / 2 + 0.002, z + h - 0.06), (x + 0.025, y + d / 2 - 0.002, z + h - 0.002), 'giallo_sicurezza', smussa=0.002, seg=1))
    for k, (x, y) in enumerate(((-0.2, -0.3), (0.2, -0.3), (-0.2, 0.3))):
        z = z0 + 0.72
        p.append(C.box_da(f'cartone_cima{k}', (x - 0.196, y - 0.296, z), (x + 0.196, y + 0.296, z + 0.32), 'cartone', smussa=0.012, seg=1))
        p.append(C.box_da(f'nastro_cima{k}', (x - 0.025, y - 0.294, z + 0.26), (x + 0.025, y + 0.294, z + 0.322), 'giallo_sicurezza', smussa=0.002, seg=1))
    # film: avvolge i due strati pieni
    p.append(C.box_da('film', (-PX / 2 - 0.012, -PY / 2 - 0.012, z0 + 0.05), (PX / 2 + 0.012, PY / 2 + 0.012, z0 + 0.72), 'c8_film', smussa=0.03, seg=2))
    # la bolla sta 3 mm fuori dal film: appoggiata sulla sua faccia, attraverso il velo la carta si contendeva i pixel
    p.append(C.box_da('bolla', (-0.12, -PY / 2 - 0.018, z0 + 0.42), (0.12, -PY / 2 - 0.015, z0 + 0.62), 'carta', smussa=0.002, seg=1))
    p.append(C.box_da('bolla_righe', (-0.09, -PY / 2 - 0.020, z0 + 0.5), (0.09, -PY / 2 - 0.018, z0 + 0.58), 'inchiostro', smussa=0, seg=1))


def _transpallet():
    p = []
    # forche: profilo a U basso, punta smussata, rullini sotto la punta
    for s in (-1, 1):
        x = s * FX
        p.append(C.box_da(f'forca{s}', (x - 0.08, -FL / 2, 0.035), (x + 0.08, YP - 0.12, 0.085), 'rosso_sicurezza', smussa=0.012, seg=2))
        p.append(C.box(f'punta{s}', (0.15, 0.12, 0.05), (x, -FL / 2 - 0.03, 0.055), 'rosso_sicurezza', smussa=0.015, seg=2, rot=(math.radians(-14), 0, 0)))
        for k, y in enumerate((-FL / 2 + 0.06, -FL / 2 + 0.17)):
            p.append(C.cil(f'rullino{s}{k}', 0.035, 0.07, (x, y, 0.035), 'plastica_grigia', asse='X', seg=10))
        p.append(C.box_da(f'puntone{s}', (x - 0.03, -FL / 2 + 0.03, 0.03), (x + 0.03, -FL / 2 + 0.2, 0.05), 'ferro_scuro', smussa=0.006, seg=1))
    # telaio dietro, che unisce le forche e porta la pompa
    p.append(C.box_da('telaio', (-FX - 0.08, YP - 0.22, 0.035), (FX + 0.08, YP - 0.02, 0.2), 'rosso_sicurezza', smussa=0.03, seg=2))
    p.append(C.box_da('scudo', (-FX - 0.08, YP - 0.23, 0.18), (FX + 0.08, YP - 0.17, 0.34), 'rosso_sicurezza', smussa=0.025, seg=2))
    p.append(C.box_da('targhetta', (-0.08, YP - 0.236, 0.24), (0.08, YP - 0.23, 0.3), 'targhetta', smussa=0.003, seg=1))
    for k in range(3):
        p.append(C.box_da(f'righina{k}', (-0.06, YP - 0.238, 0.252 + k * 0.016), (0.06 - 0.03 * (k == 2), YP - 0.235, 0.259 + k * 0.016), 'inchiostro', smussa=0))
    corpo = C.unisci('C8_Transpallet', p, (0, 0, 0))

    q = []
    q.append(C.cil('pompa', 0.06, 0.26, (0, YP, 0.25), 'ferro_medio', seg=14))
    q.append(C.cil('pompa_testa', 0.075, 0.07, (0, YP, 0.4), 'rosso_sicurezza', smussa=0.01, seg=14))
    q.append(C.box_da('forcella', (-0.11, YP - 0.06, 0.04), (0.11, YP + 0.06, 0.15), 'rosso_sicurezza', smussa=0.015, seg=1))
    for s in (-1, 1):
        q.append(C.cil(f'ruota{s}', 0.09, 0.05, (s * 0.075, YP, 0.09), 'gomma_nera', asse='X', smussa=0.012, seg=16))
        q.append(C.cil(f'ruota_mozzo{s}', 0.045, 0.054, (s * 0.075, YP, 0.09), 'ferro_medio', asse='X', seg=10))
    sterzo = C.unisci('C8_Sterzo', q, (0, YP, 0))

    r = []
    zf = 0.42
    for s in (-1, 1):
        r.append(C.box_da(f'attacco{s}', (s * 0.05 - 0.012, YP - 0.04, zf - 0.03), (s * 0.05 + 0.012, YP + 0.04, zf + 0.08), 'rosso_sicurezza', smussa=0.006, seg=1))
    r.append(C.cil('fulcro', 0.018, 0.13, (0, YP, zf), 'ferro_medio', asse='X', seg=10))
    r.append(C.cil('asta', 0.022, 0.9, (0, YP, zf + 0.5), 'rosso_sicurezza', seg=10))
    # impugnatura ad anello con la levetta di sollevamento
    zt = zf + 1.0
    r.append(C.tubo('anello', [(-0.012, YP, zt - 0.06), (-0.13, YP, zt), (-0.12, YP, zt + 0.12), (0.0, YP, zt + 0.16), (0.12, YP, zt + 0.12), (0.13, YP, zt), (0.012, YP, zt - 0.06)],
                    0.02, 'rosso_sicurezza', seg=6))
    r.append(C.cil('presa', 0.026, 0.2, (0, YP, zt + 0.16), 'plastica_nera', asse='X', seg=10))
    r.append(C.box_da('levetta', (-0.015, YP - 0.06, zt + 0.06), (0.015, YP - 0.01, zt + 0.08), 'plastica_nera', smussa=0.006, seg=1))
    timone = C.unisci('C8_Timone', r, (0, YP, zf))
    C.figlio(timone, sterzo)
    C.figlio(sterzo, corpo)
    return corpo, sterzo, timone


def costruisci(contorno=True):
    C.collezione('C8 Pallet e transpallet')
    p = []
    _pallet_parti('pallet', p)
    pallet = C.unisci('C8_Pallet', p, (0, 0, 0))
    p = []
    _pallet_parti('pallet', p)
    _carico(p)
    carico = C.unisci('C8_PalletCarico', p, (0, 0, 0))
    trans, sterzo, timone = _transpallet()

    cont = []
    if contorno:
        cont = C.plastico(-1.7, -1.5, 1.7, 1.45, muri=('N', 'W'), alto=2.0, zoccolo=1.2)
        C.collezione('Anteprima (non si esporta)')
        for k in range(2):
            c = pallet.copy()
            C._coll.objects.link(c)
            c.location = (0.9, 0.75, 0.144 * (k + 1))
            c.rotation_euler.z = math.radians(90 + 2 * (k - 0.5) * 3)
            cont.append(c)

    def posa():
        carico.location = (-1.1, 0.6, 0)
        pallet.location = (0.9, 0.75, 0)
        pallet.rotation_euler.z = math.radians(90)
        trans.location = (0.15, -0.75, 0)
        trans.rotation_euler.z = math.radians(-62)
        sterzo.rotation_euler.z = math.radians(25)
        timone.rotation_euler.x = math.radians(-35)

    tutti = [pallet, carico, trans, sterzo, timone] + cont
    return {
        'nome': NOME, 'radici': [pallet, carico, trans], 'contorno': cont, 'pezzi': {'sterzo': sterzo, 'timone': timone},
        'viste': [dict(nome='', azimut=28, quota=24, lente=45, posa=posa, inquadra=tutti, margine=0.95, lato=(1200, 1000))],
    }
