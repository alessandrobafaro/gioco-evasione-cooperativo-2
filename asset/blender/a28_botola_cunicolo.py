# A28 · Botola del cunicolo in fondo al corridoio di servizio del sotterraneo, con la scritta (via di fuga 1).
# È la botola A18 (stesso telaio, stesso collare, stesse cerniere, luce 0,80 × 0,80 m) con un altro coperchio: non la
# lamiera con l'anello, ma un chiusino di ghisa pesante con la scritta in rilievo «CUNICOLO IMPIANTI · PORTINERIA»,
# senza anello (è incastrato: si solleva solo con il piede di porco, L19), con la tacca per la leva sul bordo davanti e
# la ruggine nella fessura. La botola della portineria resta A18.
#
# Oggetti per il gioco (origine a filo pavimento, al centro del foro, come A18):
#   A28_Botola             telaio a filo pavimento, collare del pozzo (scende 0,60 m), metà fisse delle cerniere,
#                          ruggine e tacca per la leva nel telaio (lato -Y)
#     A28_BotolaCoperchio  figlio; perno sull'asse delle cerniere (lato +Y: y = +0,42, z = -0,005), come in A18. Si apre
#                          ruotando su X da 0 a -105° (si alza il lato davanti, quello con la tacca). La scritta si legge
#                          stando dal lato -Y (il lato della tacca).
import math
import bpy
import comune as C
import a18_botola_tombino as A18

NOME = 'A28-botola-cunicolo'
LB = A18.LB
SCRITTA = ('CUNICOLO IMPIANTI', 'PORTINERIA')      # «Cunicolo impianti · portineria»

C.colori({
    'a28_ghisa':      ('#4A4F57', 0.55, 0),
    'a28_rilievo':    ('#9AA2AA', 0.40, 0),
})


def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0, risoluzione=2):
    """Come C.testo, ma con le curve delle lettere più rade (come in C5): le scritte pesano meno."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = risoluzione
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


def _coperchio():
    a = LB / 2
    s = a - 0.008
    q = []
    piastra = C.box_da('piastra', (-s, -s, -0.045), (s, s, -0.002), 'a28_ghisa', smussa=0.006)
    # tacca per la leva sul bordo davanti
    C.buca(piastra, 'tacca', (0.12, 0.06, 0.03), (0, -s, -0.006))
    q.append(piastra)
    # cornice in rilievo e la fascia con la scritta
    for nome, q0, q1 in (('n', (-s + 0.02, s - 0.05), (s - 0.02, s - 0.025)), ('s', (-s + 0.02, -s + 0.025), (s - 0.02, -s + 0.05)),
                         ('e', (s - 0.05, -s + 0.02), (s - 0.025, s - 0.02)), ('w', (-s + 0.025, -s + 0.02), (-s + 0.05, s - 0.02))):
        q.append(C.box_da('cornice_' + nome, (q0[0], q0[1], -0.004), (q1[0], q1[1], 0.004), 'a28_rilievo', smussa=0.003, seg=1))
    q.append(_testo('scritta1', SCRITTA[0], 0.068, 0.006, (0, 0.08, 0.0), (0, 0, 0), 'a28_rilievo', grassetto=0.0018))
    q.append(C.cil('punto', 0.011, 0.006, (0, 0.0, 0.0), 'a28_rilievo', seg=10))
    q.append(_testo('scritta2', SCRITTA[1], 0.08, 0.006, (0, -0.08, 0.0), (0, 0, 0), 'a28_rilievo', grassetto=0.0018))
    # bugne a rombo agli angoli, come sui chiusini di ghisa
    for sx in (-1, 1):
        for sy in (-1, 1):
            q.append(C.box(f'bugna{sx}{sy}', (0.045, 0.045, 0.008), (sx * (s - 0.1), sy * (s - 0.1), 0.0), 'a28_rilievo', smussa=0.003, seg=1,
                           rot=(0, 0, math.radians(45))))
    # metà mobili delle cerniere, con le bandelle sotto (come in A18)
    for x in (-0.24, 0.24):
        q.append(C.cil(f'cern{x}', 0.018, 0.055, (x, a + 0.02, -0.005), 'ferro_scuro', asse='X'))
        q.append(C.box_da(f'bandella{x}', (x - 0.025, a - 0.12, -0.012), (x + 0.025, a + 0.02, 0.0), 'ferro_scuro', smussa=0.003))
    return C.unisci('A28_BotolaCoperchio', q, (0, a + 0.02, -0.005))


def costruisci(contorno=True):
    C.collezione('A28 Botola del cunicolo')
    telaio18, cop18 = A18._botola()
    # del pezzo di A18 si tiene il telaio; il coperchio è nuovo
    bpy.data.objects.remove(cop18)
    q = [telaio18]
    a = LB / 2
    # tacca nel telaio davanti (dove entra la leva) e ruggine nella fessura
    q.append(C.box_da('tacca_telaio', (-0.06, -a - 0.062, -0.03), (0.06, -a - 0.045, 0.0005), 'ferro_scuro', smussa=0.003, seg=1))
    for k, (x0, y0, x1, y1) in enumerate(((-0.38, -a - 0.03, -0.12, -a - 0.012), (0.1, -a - 0.03, 0.31, -a - 0.012),
                                          (a + 0.012, -0.3, a + 0.03, -0.05), (-a - 0.03, 0.05, -a - 0.012, 0.33),
                                          (-0.2, a + 0.03, 0.05, a + 0.045))):
        q.append(C.box_da(f'ruggine{k}', (x0, y0, -0.001), (x1, y1, 0.0012), 'ruggine', smussa=0, seg=1))
    telaio = C.unisci('A28_Botola', q, (0, 0, 0))
    cop = _coperchio()
    C.figlio(cop, telaio)

    Q = 0.9
    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        pav = C.box_da('pavimento_corridoio', (-1.2, -1.6, 0), (1.2, 1.2, Q), 'cemento', smussa=0.02)
        C.buca(pav, 'foro', (LB + 0.28, LB + 0.28, 3), (0, 0, Q))
        cont = [pav, C.box_da('buio', (-0.5, -0.5, 0.02), (0.5, 0.5, 0.06), 'lente', smussa=0)]

    def posa(aperta):
        def f():
            telaio.location = (0, 0, Q)
            cop.rotation_euler.x = math.radians(-80 if aperta else 0)
        return f

    return {
        'nome': NOME, 'radici': [telaio], 'contorno': cont, 'pezzi': {'coperchio': cop},
        'viste': [dict(nome='', azimut=8, quota=48, lente=50, posa=posa(False), inquadra=[telaio, cop], margine=0.84, lato=(1100, 1000)),
                  dict(nome='aperta', azimut=24, quota=30, lente=50, posa=posa(True), inquadra=[telaio, cop], margine=0.84, lato=(1100, 1000))],
    }
