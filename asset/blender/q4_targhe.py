# Q4 · Le targhe con il nome delle stanze, accanto alle porte dalla parte del corridoio (per orientarsi): lastrina
# color targhetta alta 9 cm, larga quanto la scritta, con le lettere nere in rilievo e una striscia del colore del
# reparto a sinistra (gli stessi colori delle linee a terra di Q1: giallo mensa, verde infermeria e biblioteca, blu
# lavoro, rosso visite, grigio il resto).
#
# Oggetti per il gioco: una radice per targa, Q4_Targa<Chiave> (elenco TARGHE), origine sul muro (y = 0) al centro
# della targa, sporge 8,6 mm verso -Y. Le lettere stanno 2,6 mm davanti alla lastrina.
import math
import bpy
import comune as C

NOME = 'Q4-targhe'

C.colori({
    'q4_reparto_giallo': ('#F0C43A', 0.70, 0),
    'q4_reparto_verde':  ('#3FA05C', 0.70, 0),
    'q4_reparto_blu':    ('#3C73C4', 0.70, 0),
    'q4_reparto_rosso':  ('#D2463A', 0.70, 0),
    'q4_reparto_grigio': ('#8C9196', 0.70, 0),
})

D = 0.0026
ALTO = 0.09
LETTERE = 0.038

# chiave del nodo, scritta, colore del reparto
TARGHE = [
    ('SalaComune', 'SALA COMUNE', 'grigio'),
    ('Docce', 'DOCCE', 'grigio'),
    ('Biancheria', 'BIANCHERIA', 'blu'),
    ('Pulizie', 'PULIZIE', 'blu'),
    ('BoxAgenti', 'BOX AGENTI', 'grigio'),
    ('Posta', 'POSTA E TELEFONI', 'grigio'),
    ('Spaccio', 'SPACCIO', 'giallo'),
    ('Mensa', 'MENSA', 'giallo'),
    ('Cucina', 'CUCINA', 'giallo'),
    ('Dispensa', 'DISPENSA', 'giallo'),
    ('Officina', 'OFFICINA', 'blu'),
    ('QuadroElettrico', 'QUADRO ELETTRICO', 'grigio'),
    ('SalaVisite', 'SALA VISITE', 'rosso'),
    ('Perquisizione', 'PERQUISIZIONE', 'rosso'),
    ('ControlloVisitatori', 'CONTROLLO VISITATORI', 'rosso'),
    ('Portineria', 'PORTINERIA', 'grigio'),
    ('Matricola', 'MATRICOLA', 'grigio'),
    ('Biblioteca', 'BIBLIOTECA', 'verde'),
    ('Infermeria', 'INFERMERIA', 'verde'),
    ('Degenza', 'DEGENZA', 'verde'),
    ('Cortile', 'CORTILE', 'grigio'),
    ('Lavanderia', 'LAVANDERIA', 'blu'),
    ('Deposito', 'DEPOSITO', 'grigio'),
    ('CentraleTermica', 'CENTRALE TERMICA', 'grigio'),
    ('Contatori', 'CONTATORI', 'grigio'),
    ('LocalePompe', 'LOCALE POMPE', 'grigio'),
    ('GruppoElettrogeno', 'GRUPPO ELETTROGENO', 'grigio'),
    ('Isolamento', 'ISOLAMENTO', 'grigio'),
    ('ScalaS1', 'SCALA S1', 'grigio'),
    ('ScalaS2', 'SCALA S2', 'grigio'),
    ('ScalaS3', 'SCALA S3', 'grigio'),
    ('ScalaS4', 'SCALA S4', 'grigio'),
    ('Montacarichi', 'MONTACARICHI', 'grigio'),
    ('Comandante', 'COMANDANTE', 'grigio'),
    ('Direttore', 'DIRETTORE', 'grigio'),
    ('Segreteria', 'SEGRETERIA', 'grigio'),
    ('Archivio', 'ARCHIVIO', 'grigio'),
    ('Armeria', 'ARMERIA', 'grigio'),
    ('Spogliatoio', 'SPOGLIATOIO', 'grigio'),
    ('SalaRistoro', 'SALA RISTORO', 'grigio'),
    ('Uffici', 'UFFICI', 'grigio'),
    ('SalaControllo', 'SALA CONTROLLO', 'grigio'),
    ('SalaTvcc', 'SALA TVCC', 'grigio'),
    ('Bagni', 'BAGNI', 'grigio'),
]


def _testo(nome, s):
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = LETTERE
    cu.extrude = D / 2
    cu.offset = 0.0009
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = 2
    tmp = bpy.data.objects.new(nome + '_t', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale('inchiostro'))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    ob.rotation_euler = (math.pi / 2, 0, 0)
    xs = [v.co.x for v in me.vertices]
    return ob, (max(xs) - min(xs)) if xs else 0.0


def _targa(chiave, s, reparto):
    lettere, largo = _testo('scritta', s)
    striscia = 0.022
    W = largo + 0.05 + striscia
    yf = -0.006
    p = [C.box_da('lastra', (-W / 2, yf, -ALTO / 2), (W / 2, 0.0, ALTO / 2), 'targhetta', smussa=0.003)]
    p.append(C.box_da('striscia', (-W / 2 + 0.008, yf - D, -ALTO / 2 + 0.008), (-W / 2 + 0.008 + striscia - 0.006, yf + 0.0005, ALTO / 2 - 0.008),
                      'q4_reparto_' + reparto, smussa=0))
    lettere.location = (striscia / 2, yf - D / 2, 0)
    p.append(lettere)
    return C.unisci('Q4_Targa' + chiave, p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('Q4 Targhe')
    radici = [_targa(*t) for t in TARGHE]
    cont = C.parete(-2.2, 2.2, -0.4, 1.5) if contorno else []

    def posa():
        colonne = 3
        righe = math.ceil(len(radici) / colonne)
        for i, r in enumerate(radici):
            c, k = i // righe, i % righe
            r.location = (-1.4 + c * 1.4, 0, 1.4 - k * 0.12)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=0, quota=2, lente=50, posa=posa, inquadra=radici, margine=0.9, lato=(1400, 1400))],
    }
