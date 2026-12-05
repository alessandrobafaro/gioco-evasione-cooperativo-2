# I5 · Cartelli, targhe e fogli con i testi degli indizi della via di fuga 1. Le scritte sono piatte (una faccia sola:
# pochi triangoli) e grandi quanto il cartello permette, perché si leggano da un paio di metri.
# Ogni strato sta STACCO (2,4 mm) davanti a quello che ha sotto: fasce, riquadri e bordi davanti al fondo, le scritte
# davanti al fondo o alla fascia su cui stanno. Dopo la scala 0,8446 fanno 2 mm: di fronte puliti fino a una ventina di
# metri; con meno di un millimetro i colori si contendevano i pixel già da pochi metri.
# Le parole sono quelle della via (strumenti/gen4.js); dove c'è una fascia in maiuscolo è la stessa frase.
#
# Oggetti per il gioco (cinque radici, tutte esportate nell'origine; nessuna parte mobile). Tutti a muro: origine sul
# muro (piano y = 0) al centro del retro, sporgono verso -Y, la scritta guarda -Y.
#   I5_TargaGeneratore   targa d'acciaio smaltato 0,56 × 0,40 m, accanto alla porta blindata del gruppo elettrogeno
#                        (dal lato del corridoio), centro a 1,60 m: «Accesso riservato. La chiave è del tecnico della
#                        manutenzione. Porta a chiusura automatica.»
#   I5_CartelloLavoranti cartello 0,60 × 0,34 m sotto la telecamera del corridoio di servizio, centro a 1,70 m:
#                        «Corridoio riservato ai lavoranti della lavanderia.» con il disegno della divisa.
#   I5_FoglioGuasti      foglio A3 orizzontale (0,42 × 0,30 m) fissato con le puntine sulla bacheca della lavanderia
#                        (I4_Bacheca, staccato 2,5 cm dal muro: va davanti ai suoi fogli, centro a 1,50 m):
#                        «Caldaie in blocco: chiamare il tecnico. Non chiudere mai la saracinesca dell'acqua, le caldaie
#                        si bloccano.»
#   I5_CartelloPausa     foglio A3 orizzontale (0,42 × 0,30 m) attaccato con il nastro sul vetro dell'inferriata della
#                        portineria (A30): «Pausa del portiere dalle 13 alle 14. Lo sostituisce l'agente di turno.»
#                        Su A30 va dalla parte della portineria, girato verso il corridoio: vedi A30.
#   I5_Regolamento       regolamento della sezione in una cornice di legno 0,62 × 0,86 m, in sala comune, centro a 1,55 m.
#                        La regola che conta è la 4, evidenziata in giallo: «Chi si fa male viene portato in infermeria.»
import math
import bpy
import comune as C

NOME = 'I5-cartelli-via1'
DAVANTI = (math.pi / 2, 0, 0)
STACCO = 0.0024

C.colori({
    'i5_evidenziatore': ('#FFE45C', 0.60, 0),
    'i5_nastro':        ('#E9E4C8', 0.40, 0, 0.8),
    'i5_penna':         ('#2A4E9A', 0.60, 0),
})


def scritta(nome, s, alto, loc, mat, largo=None, allinea='CENTER', res=2):
    """Scritta piatta nel piano XZ che guarda -Y (una faccia sola). Se `largo` è dato, la riga non lo supera:
    la scritta si rimpicciolisce finché ci sta."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.align_x = allinea
    cu.align_y = 'CENTER'
    cu.resolution_u = res
    tmp = bpy.data.objects.new(nome + '_t', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    if largo:
        xs = [v.co.x for v in me.vertices]
        w = max(xs) - min(xs)
        if w > largo:
            k = largo / w
            for v in me.vertices:
                v.co.x *= k
                v.co.y *= k
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = DAVANTI
    return ob


def lastra(nome, w, h, sp, mat, y0=0.0, smussa=0.006, z=0.0, x=0.0):
    """Lastra rettangolare appoggiata al muro (da y0 verso -Y), centrata in (x, z)."""
    return C.box_da(nome, (x - w / 2, y0 - sp, z - h / 2), (x + w / 2, y0, z + h / 2), mat, smussa=smussa, seg=1)


def poligono(nome, punti, y, sp, mat):
    """Figura piatta [(x, z), ...] spessa sp, appoggiata sul piano y verso -Y."""
    import bmesh
    bm = bmesh.new()
    a = [bm.verts.new((x, y, z)) for x, z in punti]
    b = [bm.verts.new((x, y - sp, z)) for x, z in punti]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def viti(pref, w, h, y, p, m=0.025):
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.append(C.cil(f'{pref}vite{sx}{sz}', 0.009, 0.006, (sx * (w / 2 - m), y - 0.003, sz * (h / 2 - m)), 'acciaio_anello', asse='Y', seg=8))


# ---------------------------------------------------------------- i cinque cartelli
def _targa_generatore():
    p = []
    W, H, S = 0.56, 0.40, 0.012
    p.append(lastra('lastra', W, H, S, 'bianco_smalto', smussa=0.01))
    yf = -S - STACCO
    p.append(C.box_da('fascia', (-W / 2 + 0.012, yf, H / 2 - 0.095), (W / 2 - 0.012, -S + 0.001, H / 2 - 0.012), 'rosso_sicurezza', smussa=0))
    p.append(scritta('titolo', 'ACCESSO RISERVATO', 0.056, (0, yf - STACCO, H / 2 - 0.0535), 'bianco_smalto', largo=W - 0.07))
    # chiave disegnata accanto alle prime righe
    zk = 0.045
    p.append(C.toro('chiave_anello', 0.02, 0.007, (-W / 2 + 0.055, yf, zk), 'ottone', rot=(math.pi / 2, 0, 0), seg=14))
    p.append(C.box_da('chiave_canna', (-W / 2 + 0.072, yf - 0.004, zk - 0.006), (-W / 2 + 0.12, -S + 0.001, zk + 0.006), 'ottone', smussa=0))
    p.append(C.box_da('chiave_dente', (-W / 2 + 0.104, yf - 0.004, zk - 0.024), (-W / 2 + 0.116, -S + 0.001, zk - 0.006), 'ottone', smussa=0))
    for k, (s, z) in enumerate((('La chiave è del tecnico', 0.065), ('della manutenzione.', 0.012))):
        p.append(scritta(f'riga{k}', s, 0.043, (-W / 2 + 0.135, yf, z), 'inchiostro', largo=W - 0.16, allinea='LEFT'))
    p.append(C.box_da('separatore', (-W / 2 + 0.03, yf, -0.035), (W / 2 - 0.03, -S + 0.001, -0.03), 'inchiostro', smussa=0))
    for k, (s, z) in enumerate((('Porta a chiusura', -0.075), ('automatica.', -0.13))):
        p.append(scritta(f'riga{k + 2}', s, 0.046, (0, yf, z), 'inchiostro', largo=W - 0.06))
    viti('', W, H, -S, p)
    return C.unisci('I5_TargaGeneratore', p, (0, 0, 0))


def _cartello_lavoranti():
    p = []
    W, H, S = 0.60, 0.34, 0.01
    p.append(lastra('lastra', W, H, S, 'bianco_smalto', smussa=0.01))
    yf = -S - STACCO
    for nome, q0, q1 in (('bordo_su', (-W / 2 + 0.01, H / 2 - 0.025), (W / 2 - 0.01, H / 2 - 0.01)), ('bordo_giu', (-W / 2 + 0.01, -H / 2 + 0.01), (W / 2 - 0.01, -H / 2 + 0.025)),
                         ('bordo_sx', (-W / 2 + 0.01, -H / 2 + 0.01), (-W / 2 + 0.025, H / 2 - 0.01)), ('bordo_dx', (W / 2 - 0.025, -H / 2 + 0.01), (W / 2 - 0.01, H / 2 - 0.01))):
        p.append(C.box_da(nome, (q0[0], yf, q0[1]), (q1[0], -S + 0.001, q1[1]), 'blu_agenti', smussa=0))
    # riquadro azzurro con la divisa (la maglia da lavorante) a sinistra
    xd = -W / 2 + 0.115
    p.append(C.box_da('riquadro', (xd - 0.08, yf, -0.09), (xd + 0.08, -S + 0.001, 0.09), 'plastica_blu', smussa=0))
    maglia = [(-0.055, 0.03), (-0.03, 0.06), (-0.012, 0.06), (0.0, 0.045), (0.012, 0.06), (0.03, 0.06), (0.055, 0.03), (0.04, 0.012),
              (0.03, 0.022), (0.03, -0.06), (-0.03, -0.06), (-0.03, 0.022), (-0.04, 0.012)]
    p.append(poligono('maglia', [(xd + x, z) for x, z in maglia], -S - 0.0008, 2 * STACCO - 0.0008, 'bianco_smalto'))
    xt = xd + 0.1
    for k, (s, z) in enumerate((('Corridoio riservato', 0.085), ('ai lavoranti', 0.02), ('della lavanderia.', -0.045))):
        p.append(scritta(f'riga{k}', s, 0.048, (xt, yf, z), 'blu_agenti' if k == 0 else 'inchiostro', largo=W / 2 - 0.055 - xt, allinea='LEFT'))
    viti('', W, H, -S, p, m=0.04)
    return C.unisci('I5_CartelloLavoranti', p, (0, 0, 0))


def _foglio_guasti():
    p = []
    W, H, S = 0.42, 0.297, 0.002
    y0 = -0.025                                   # davanti ai fogli della bacheca I4
    p.append(C.box_da('foglio', (-W / 2, y0 - S, -H / 2), (W / 2, y0, H / 2), 'carta', smussa=0))
    # il cartone dietro il foglio comincia mezzo millimetro più indietro: la sua faccia davanti sta 2,5 mm dietro quella
    # del foglio (a 2 mm sfarfallava attraverso il foglio guardandolo da lontano) e 2,5 mm davanti alla testata della
    # bacheca I4 (più indietro finiva a un millimetro dall'inchiostro dei suoi fogli)
    p.append(C.box_da('spessore', (-W / 2 + 0.02, y0 + 0.0005, -H / 2 + 0.02), (W / 2 - 0.02, 0.0, H / 2 - 0.02), 'cartone', smussa=0))
    yf = y0 - S - STACCO
    p.append(scritta('titolo', 'GUASTI', 0.046, (0, yf, H / 2 - 0.04), 'rosso_sicurezza'))
    p.append(C.box_da('sottolineato', (-0.08, yf, H / 2 - 0.07), (0.08, y0 - S + 0.0005, H / 2 - 0.064), 'rosso_sicurezza', smussa=0))
    righe = (('Caldaie in blocco:', 'i5_penna'), ('chiamare il tecnico.', 'i5_penna'),
             ('Non chiudere mai la', 'rosso_sicurezza'), ("saracinesca dell'acqua,", 'rosso_sicurezza'), ('le caldaie si bloccano.', 'rosso_sicurezza'))
    for k, (s, mat) in enumerate(righe):
        z = H / 2 - 0.105 - k * 0.039 - (0.01 if k >= 2 else 0)
        p.append(scritta(f'riga{k}', s, 0.034, (-W / 2 + 0.025, yf, z), mat, largo=W - 0.05, allinea='LEFT'))
    # due puntine in alto
    for x in (-W / 2 + 0.03, W / 2 - 0.03):
        p.append(C.sfera(f'puntina{x}', 0.011, (x, y0 - 0.01, H / 2 - 0.022), 'plastica_rossa', seg=8))
    return C.unisci('I5_FoglioGuasti', p, (0, 0, 0))


def _cartello_pausa():
    p = []
    W, H, S = 0.42, 0.297, 0.002
    p.append(C.box_da('foglio', (-W / 2, -S, -H / 2), (W / 2, 0, H / 2), 'carta', smussa=0))
    yf = -S - STACCO
    p.append(scritta('riga0', 'Pausa del portiere', 0.048, (0, yf, 0.095), 'inchiostro', largo=W - 0.04))
    p.append(scritta('riga1', 'dalle 13 alle 14.', 0.066, (0, yf, 0.025), 'rosso_sicurezza', largo=W - 0.04))
    p.append(scritta('riga2', 'Lo sostituisce', 0.04, (0, yf, -0.05), 'inchiostro', largo=W - 0.04))
    p.append(scritta('riga3', "l'agente di turno.", 0.04, (0, yf, -0.1), 'inchiostro', largo=W - 0.04))
    # nastro adesivo sugli angoli in alto: entra nel foglio e sporge 4 mm, davanti alle scritte che tocca
    for sx in (-1, 1):
        p.append(C.box('nastro' + str(sx), (0.09, 0.0046, 0.03), (sx * (W / 2 - 0.014), -S - 0.0017, H / 2 - 0.008), 'i5_nastro', smussa=0,
                       rot=(0, math.radians(35 * sx), 0)))
    return C.unisci('I5_CartelloPausa', p, (0, 0, 0))


# (riga, è la regola che conta?): la 4 va su due righe, ed è quella della via
REGOLE = (('1. Sveglia e conta alle 7.', False), ("2. Ora d'aria alle 10:30.", False), ('3. Gli attrezzi tornano', False),
          ('    in gabbia.', False), ('4. Chi si fa male viene', True), ('    portato in infermeria.', True),
          ('5. Conta e chiusura alle 21.', False))


def _regolamento():
    p = []
    W, H = 0.62, 0.86
    f = 0.04
    for nome, q0, q1 in (('cornice_su', (-W / 2, H / 2 - f), (W / 2, H / 2)), ('cornice_giu', (-W / 2, -H / 2), (W / 2, -H / 2 + f)),
                         ('cornice_sx', (-W / 2, -H / 2 + f), (-W / 2 + f, H / 2 - f)), ('cornice_dx', (W / 2 - f, -H / 2 + f), (W / 2, H / 2 - f))):
        p.append(C.box_da(nome, (q0[0], -0.03, q0[1]), (q1[0], 0, q1[1]), 'legno_scuro', smussa=0.008))
    p.append(C.box_da('fondo', (-W / 2 + f, -0.012, -H / 2 + f), (W / 2 - f, 0, H / 2 - f), 'carta', smussa=0))
    yf = -0.012 - STACCO
    p.append(C.box_da('testata', (-W / 2 + f, yf, H / 2 - f - 0.1), (W / 2 - f, -0.0115, H / 2 - f), 'verde_istituto', smussa=0))
    p.append(scritta('titolo', 'REGOLAMENTO', 0.06, (0, yf - STACCO, H / 2 - f - 0.05), 'bianco_smalto', largo=W - 2 * f - 0.04))
    largo = W - 2 * f - 0.04
    zs = []
    for k, (s, conta) in enumerate(REGOLE):
        z = H / 2 - f - 0.165 - k * 0.075 - (0.02 if k >= 4 else 0) - (0.02 if k >= 6 else 0)
        if conta:
            zs.append(z)
        p.append(scritta(f'regola{k}', s, 0.04, (-W / 2 + f + 0.02, yf - (STACCO if conta else 0), z), 'rosso_sicurezza' if conta else 'inchiostro',
                         largo=largo, allinea='LEFT'))
    p.append(C.box_da('evidenziatore', (-W / 2 + f + 0.008, yf, min(zs) - 0.036), (W / 2 - f - 0.008, -0.0115, max(zs) + 0.036), 'i5_evidenziatore', smussa=0))
    p.append(scritta('firma', 'La Direzione', 0.024, (W / 2 - f - 0.02, yf, -H / 2 + f + 0.035), 'inchiostro', allinea='RIGHT'))
    return C.unisci('I5_Regolamento', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('I5 Cartelli della via 1')
    radici = [_targa_generatore(), _cartello_lavoranti(), _foglio_guasti(), _cartello_pausa(), _regolamento()]
    cont = []
    if contorno:
        cont = C.parete(-1.9, 1.9, 0.6, 2.25, y=0.0)

    def posa():
        C.in_fila(radici, spazio=0.12)
        for o in radici:
            o.location.z = 1.45
            o.location.y = 0.0

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=4, quota=4, lente=50, posa=posa, inquadra=radici, margine=0.95, lato=(1800, 700))],
    }
