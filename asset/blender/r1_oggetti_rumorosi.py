# R1 · Gli oggetti rumorosi: il secchio di lamiera e la pila di vassoi sulla cassetta, in piedi e caduti. Chi ci va
# addosso camminando li fa cadere: il rumore richiama l'agente più vicino (src/gioco/rumorosi.gd).
#
# Oggetti per il gioco (radici separate, esportate nell'origine; ogni coppia ha la STESSA origine, così il gioco mette
# l'oggetto caduto esattamente dove stava quello in piedi e scambia solo le mesh):
#   R1_Secchio          secchio di lamiera zincata Ø 0,31 m in cima (0,24 sul fondo), alto 0,29 m, con due nervature,
#                       l'orlo arrotolato, il manico di filo con la presa di legno, un po' d'acqua sporca dentro e lo
#                       straccio grigio appeso all'orlo. Origine a terra al centro del fondo.
#   R1_SecchioCaduto    lo stesso secchio rovesciato su un fianco, la bocca verso -Y (in avanti) e un po' a destra,
#                       appoggiato sull'orlo e sullo spigolo del fondo, lo straccio per terra e la pozza d'acqua davanti.
#                       Origine: quella del secchio in piedi.
#   R1_PilaVassoi       cassetta di plastica verde capovolta (0,50 × 0,36 m, alta 0,26) con sopra una pila di quattordici
#                       vassoi grigio-azzurri (0,45 × 0,33 m, quelli della mensa, C2): in tutto 0,52 m. Origine a terra
#                       al centro della cassetta; il lato lungo lungo X.
#   R1_VassoiCaduti     la stessa cassetta con due vassoi rimasti di traverso e gli altri sparsi per terra a ventaglio
#                       davanti (verso -Y) e di lato, fino a 0,75 m dal centro. Origine: quella della pila.
# Niente parti mobili.
import math
import bpy
from mathutils import Vector
import comune as C

NOME = 'R1-oggetti-rumorosi'

C.colori({
    'r1_lamiera':  ('#B4BEC4', 0.40, 0),
    'r1_nervatura': ('#97A2A9', 0.40, 0),
    'r1_acqua_sporca': ('#8C9A86', 0.10, 0, 0.75),
    'r1_vassoio':  ('#7E95A8', 0.45, 0),
    'r1_cassetta': ('#4E9A62', 0.45, 0),
})

# il profilo del secchio: raggio in basso, in alto, altezza, spessore della lamiera
RB, RT, HS, SP = 0.12, 0.152, 0.29, 0.006


def _parti_secchio(acqua=True):
    p = []
    # guscio: fuori dal fondo all'orlo, dentro dall'orlo al fondo (il fondo di dentro 8 mm sopra quello di fuori)
    prof = [(RB, 0.0), (RT, HS), (RT - SP, HS), (RB - SP, 0.008)]
    p.append(C.tornio('guscio', prof, (0, 0, 0), 'r1_lamiera', seg=20))
    # orlo arrotolato e due nervature (anelli schiacciati attorno al fianco)
    p.append(C.toro('orlo', RT - SP / 2, 0.006, (0, 0, HS), 'r1_lamiera', seg=20))
    for z in (0.085, 0.19):
        r = RB + (RT - RB) * z / HS
        p.append(C.toro(f'nervatura{z}', r + 0.001, 0.0045, (0, 0, z), 'r1_nervatura', schiaccia=0.8, seg=20))
    # orecchie del manico, manico di filo alzato a metà e presa di legno
    zp = HS - 0.035
    rp = RB + (RT - RB) * zp / HS
    for s in (-1, 1):
        p.append(C.box(f'orecchia{s}', (0.014, 0.034, 0.036), (s * (rp + 0.004), 0, zp), 'r1_nervatura', smussa=0.005, seg=1))
    R, phi = rp + 0.012, math.radians(35)
    arco = [(R * math.cos(t), R * math.sin(t) * math.sin(phi), zp + R * math.sin(t) * math.cos(phi)) for t in [math.radians(a) for a in range(0, 181, 30)]]
    p.append(C.tubo('manico', arco, 0.0035, 'ferro_scuro', seg=6))
    p.append(C.cil('presa', 0.011, 0.08, (0, R * math.sin(phi), zp + R * math.cos(phi)), 'legno_scuro', asse='X', smussa=0.004, seg=10))
    if acqua:
        # acqua sporca a metà, appena dentro la lamiera
        za = 0.15
        ra = RB - SP + (RT - RB) * (za - 0.008) / (HS - 0.008) - 0.002
        p.append(C.cil('acqua', ra, 0.004, (0, 0, za), 'r1_acqua_sporca', seg=20))
    return p


def _straccio_appeso():
    """Lo straccio piegato sull'orlo, dalla parte di +X: un lembo dentro, uno fuori."""
    p = []
    x = RT + 0.004
    p.append(C.box('straccio_su', (0.03, 0.15, 0.012), (x - 0.01, -0.02, HS + 0.012), 'stoffa_grigia', smussa=0.004, seg=1))
    p.append(C.box('straccio_fuori', (0.012, 0.15, 0.13), (x + 0.012, -0.02, HS - 0.055), 'stoffa_grigia', smussa=0.004, seg=1, rot=(0, math.radians(-8), 0)))
    return p


def _secchio():
    return C.unisci('R1_Secchio', _parti_secchio() + _straccio_appeso(), (0, 0, 0))


def _sul_pavimento(ob):
    """Alza (o abbassa) ob perché il suo punto più basso stia a z = 0."""
    bpy.context.view_layer.update()
    zmin = min((ob.matrix_world @ v.co).z for v in ob.data.vertices)
    ob.location.z -= zmin
    bpy.context.view_layer.update()


def _secchio_caduto():
    b = C.unisci('secchio_steso', _parti_secchio(acqua=False), (0, 0, 0))
    # rovesciato: l'asse ruota di 90° meno la conicità, così il fianco poggia per tutta la lunghezza
    conico = math.atan((RT - RB) / HS)
    b.rotation_euler = (math.radians(90) - conico, 0, math.radians(-25))
    b.location = (0.05, 0.10, 0)
    _sul_pavimento(b)
    p = [b]
    # la pozza davanti alla bocca (sottile, 3 mm sopra il pavimento) e lo straccio per terra
    pz = C.cil('pozza', 0.2, 0.003, (-0.12, -0.32, 0.0045), 'r1_acqua_sporca', seg=14)
    pz.scale = (1.35, 0.85, 1.0)
    pz.rotation_euler = (0, 0, math.radians(-20))
    p.append(pz)
    p.append(C.cil('pozza2', 0.09, 0.003, (0.16, -0.42, 0.0045), 'r1_acqua_sporca', seg=10))
    st = C.box('straccio', (0.17, 0.13, 0.012), (0.25, -0.05, 0.006), 'stoffa_grigia', smussa=0.004, seg=1, rot=(0, 0, math.radians(30)))
    p.append(st)
    bpy.context.view_layer.update()
    return C.unisci('R1_SecchioCaduto', p, (0, 0, 0))


# ---------------------------------------------------------------- vassoi
LV, PV, AV = 0.45, 0.33, 0.017
LC, PC, AC = 0.50, 0.36, 0.26


def _cassetta():
    """Cassetta di plastica capovolta: il fondo (adesso in alto) con le fessure, i fianchi con le maniglie."""
    p = [C.box_da('cassetta', (-LC / 2, -PC / 2, 0.0), (LC / 2, PC / 2, AC), 'r1_cassetta', smussa=0.012, seg=2)]
    # fessure sul fondo (in alto) e maniglie sui lati corti: incavi scuri 3 mm fuori dalla plastica
    for k in range(4):
        x = -0.15 + k * 0.1
        p.append(C.box_da(f'fessura{k}', (x - 0.03, -PC / 2 + 0.05, AC - 0.002), (x + 0.03, PC / 2 - 0.05, AC + 0.003), 'plastica_nera', smussa=0))
    for s in (-1, 1):
        a, b = s * (LC / 2 - 0.002), s * (LC / 2 + 0.003)
        p.append(C.box_da(f'maniglia{s}', (min(a, b), -0.06, AC - 0.07), (max(a, b), 0.06, AC - 0.04), 'plastica_nera', smussa=0))
    # le costole dei fianchi lunghi (in rilievo di 6 mm, dello stesso verde)
    for s in (-1, 1):
        a, b = s * (PC / 2 - 0.004), s * (PC / 2 + 0.006)
        for k in range(3):
            x = -0.16 + k * 0.16
            p.append(C.box_da(f'costola{s}{k}', (x - 0.012, min(a, b), 0.03), (x + 0.012, max(a, b), AC - 0.03), 'r1_cassetta', smussa=0.004, seg=1))
    return p


def _vassoio(nome, loc, rot=(0, 0, 0)):
    """Un vassoio a scomparti, appoggiato con il fondo a loc (centro della faccia di sotto)."""
    x, y, z = loc
    p = [C.box(nome, (LV, PV, AV), (0, 0, AV / 2), 'r1_vassoio', smussa=0.006, seg=1)]
    # l'incavo degli scomparti: due righe più scure appena sopra il piano (3 mm)
    for k, (dx, w) in enumerate(((-0.12, 0.17), (0.11, 0.19))):
        p.append(C.box(f'{nome}_scomparto{k}', (w, PV - 0.06, 0.003), (dx, 0, AV + 0.0015), 'plastica_grigia', smussa=0))
    v = C.unisci(nome, p, (0, 0, 0))
    v.location = (x, y, z)
    v.rotation_euler = rot
    return v


def _pila():
    p = _cassetta()
    n = 14
    for k in range(n):
        dx, dy = 0.004 * ((k * 7) % 3 - 1), 0.004 * ((k * 5) % 3 - 1)
        if k < n - 1:
            p.append(C.box(f'vassoio{k}', (LV, PV, AV), (dx, dy, AC + AV / 2 + k * (AV + 0.001)), 'r1_vassoio', smussa=0.006, seg=1,
                           rot=(0, 0, math.radians(1.2 * ((k * 3) % 5 - 2)))))
        else:
            p.append(_vassoio('cima', (dx, dy, AC + k * (AV + 0.001))))
    bpy.context.view_layer.update()
    return C.unisci('R1_PilaVassoi', p, (0, 0, 0))


# i vassoi per terra: (x, y, giro in gradi, strato) — strato 0 sul pavimento, 1 sopra un altro
SPARSI = [(-0.42, -0.42, 25, 0), (0.05, -0.58, -10, 0), (0.48, -0.40, 40, 0), (-0.62, 0.05, 80, 0),
          (0.66, 0.08, -70, 0), (-0.20, -0.38, 60, 1), (0.30, -0.50, 15, 1), (-0.05, -0.80, 95, 0)]


def _caduti():
    p = _cassetta()
    # due vassoi rimasti sulla cassetta, di traverso
    p.append(_vassoio('rimasto0', (0.03, 0.02, AC + 0.001), (0, 0, math.radians(18))))
    p.append(_vassoio('rimasto1', (-0.04, 0.0, AC + AV + 0.003), (0, 0, math.radians(-12))))
    for k, (x, y, g, s) in enumerate(SPARSI):
        p.append(_vassoio(f'sparso{k}', (x, y, 0.001 + s * (AV + 0.003)), (0, math.radians(2.5) * s, math.radians(g))))
    bpy.context.view_layer.update()
    return C.unisci('R1_VassoiCaduti', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('R1 Oggetti rumorosi')
    secchio = _secchio()
    caduto = _secchio_caduto()
    pila = _pila()
    vassoi = _caduti()
    radici = [secchio, caduto, pila, vassoi]
    cont = []
    if contorno:
        cont += C.plastico(-0.8, -1.6, 4.6, 0.6, muri=('N',), alto=1.0)

    def posa():
        secchio.location = (0.0, 0.0, 0)
        caduto.location = (0.9, 0.0, 0)
        pila.location = (2.2, 0.0, 0)
        vassoi.location = (3.7, 0.0, 0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=25, quota=28, lente=50, posa=posa, inquadra=radici, margine=0.9, lato=(1400, 800))],
    }
