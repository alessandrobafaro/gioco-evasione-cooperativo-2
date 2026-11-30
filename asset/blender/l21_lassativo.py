# L21 · Scatola di lassativo, dal carrello dei farmaci dell'infermeria (via di fuga 1). "Una dose. Fa effetto 90 minuti
# dopo che lo si è mangiato." Confezione generica, nessun marchio: scatola bianca con la fascia color prugna, la prugna
# disegnata sul coperchio e la scritta LASSATIVO grande sopra e sul fianco.
# Oggetto da raccogliere. SCALA 2:1 come la chiave L1 (la scatola vera è 10 × 5 × 2,8 cm, qui 20 × 10 × 5,5).
#
# Oggetti per il gioco (uno, nessuna parte mobile):
#   L21_Lassativo  scatola distesa sul piano XY, lunga lungo X, con la faccia stampata in alto (+Z) e il fianco con la
#                  scritta verso -Y. Origine al centro della base (z = 0 è dove poggia). Sul carrello dei farmaci (E1_Carrello,
#                  piano a z = 0,91) sta sul piano, accanto alla bacinella.
import math
import bpy
import comune as C

NOME = 'L21-lassativo'
LX, LY, LZ = 0.20, 0.10, 0.055

C.colori({
    'l21_prugna':       ('#6E3A86', 0.55, 0),
    'l21_prugna_chiara': ('#9B62B3', 0.55, 0),
    'l21_foglia':       ('#4FA36A', 0.55, 0),
})


def scritta(nome, s, alto, loc, rot, mat, res=2):
    """Scritta piatta (una faccia sola, pochi triangoli), come in B13: staccata di un millimetro dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = res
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


def costruisci(contorno=True):
    C.collezione('L21 Lassativo')
    p = []
    zt = LZ + 0.0008
    p.append(C.box_da('scatola', (-LX / 2, -LY / 2, 0), (LX / 2, LY / 2, LZ), 'plastica_bianca', smussa=0.004, seg=1))
    # fascia color prugna che gira attorno alla scatola, nella metà sinistra
    p.append(C.box_da('fascia', (-LX / 2 - 0.0012, -LY / 2 - 0.0012, -0.0004), (-0.035, LY / 2 + 0.0012, LZ + 0.0012), 'l21_prugna', smussa=0.004, seg=1))
    # la prugna sul coperchio, dentro la fascia: frutto, picciolo e foglia
    xp = -LX / 2 + 0.034
    p.append(C.sfera('prugna', 0.022, (xp, -0.004, zt + 0.004), 'l21_prugna_chiara', seg=14, scala=(1.0, 1.15, 0.35)))
    p.append(C.box('picciolo', (0.003, 0.012, 0.003), (xp + 0.002, 0.026, zt + 0.006), 'legno_scuro', smussa=0, rot=(0, 0, math.radians(-15))))
    p.append(C.sfera('foglia', 0.011, (xp + 0.012, 0.03, zt + 0.004), 'l21_foglia', seg=10, scala=(1.3, 0.6, 0.25)))
    # scritte: LASSATIVO sul coperchio e sul fianco, la dose sotto
    xs = 0.033
    p.append(scritta('nome_sopra', 'LASSATIVO', 0.022, (xs, 0.012, zt), (0, 0, 0), 'l21_prugna'))
    p.append(scritta('dose_sopra', '1 dose · effetto in 90 minuti', 0.0085, (xs, -0.016, zt), (0, 0, 0), 'inchiostro'))
    p.append(C.box_da('riga_sopra', (xs - 0.055, -0.033, LZ), (xs + 0.055, -0.029, zt), 'l21_prugna', smussa=0))
    p.append(scritta('nome_fianco', 'LASSATIVO', 0.024, (xs, -LY / 2 - 0.0008, LZ / 2), (math.pi / 2, 0, 0), 'l21_prugna'))
    p.append(scritta('nome_fianco_retro', 'LASSATIVO', 0.024, (xs, LY / 2 + 0.0008, LZ / 2), (math.pi / 2, 0, math.pi), 'l21_prugna'))
    scatola = C.unisci('L21_Lassativo', p, (0, 0, 0))

    def posa():
        scatola.rotation_euler.z = math.radians(-18)

    return {
        'nome': NOME, 'radici': [scatola], 'contorno': [],
        'viste': [dict(nome='', azimut=16, quota=40, lente=60, posa=posa, inquadra=[scatola], margine=0.8, lato=(1100, 900))],
    }
