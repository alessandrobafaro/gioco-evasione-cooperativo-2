# L10 · Detersivi della lavanderia: flacone di candeggina e bottiglia di ammoniaca (generici, nessun marchio).
# Oggetti da raccogliere. SCALA: grandezza vera (tanica di candeggina 13 × 8 × 27 cm, bottiglia di ammoniaca
# Ø 8,5 × 25 cm). Insieme sono la trappola chimica: le etichette hanno il rombo rosso del pericolo.
# Due oggetti, in piedi sul piano XY con l'etichetta verso -Y; origine al centro dell'ingombro. Nessuna parte mobile
# (i tappi sono fusi nel flacone).
#   L10_Candeggina   tanica bianca col manico forato, tappo blu, etichetta blu "CANDEGGINA" e il rombo di pericolo
#   L10_Ammoniaca    bottiglia tonda verdina, tappo giallo, etichetta verde "AMMONIACA" (scritta che gira sulla
#                    bottiglia) e il rombo di pericolo
import math
import bmesh
import comune as C

NOME = 'L10-detersivi'

C.colori({
    'l10_verdino': ('#D3E6D2', 0.35, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def scritta(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0006, ris=2):
    """Come C.testo, ma con le curve delle lettere più rade: la metà dei triangoli."""
    import bpy
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = ris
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


def toro(nome, R, r, loc, mat, rot=(0, 0, 0), schiaccia=1.0, seg=24, seg_tubo=6):
    """Come C.toro, ma con meno facce attorno al tubo (gli anelli sottili non ne hanno bisogno)."""
    bm = bmesh.new()
    anelli = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        giro = []
        for j in range(seg_tubo):
            b = 2 * math.pi * j / seg_tubo
            rr = R + r * math.cos(b)
            giro.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b) * schiaccia)))
        anelli.append(giro)
    for i in range(seg):
        A, B = anelli[i], anelli[(i + 1) % seg]
        for j in range(seg_tubo):
            bm.faces.new((A[j], B[j], B[(j + 1) % seg_tubo], A[(j + 1) % seg_tubo]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, rot, 0, 1)


def fondi(nome, parti):
    """Fonde i pezzi con l'origine al centro dell'ingombro e lo riporta nell'origine.
    Restituisce l'oggetto e la quota a cui va messo per stare appoggiato a terra."""
    import bpy
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    centro = tuple((a + b) / 2 for a, b in zip(lo, hi))
    ob = C.unisci(nome, parti, centro)
    ob.location = (0, 0, 0)
    return ob, centro[2] - lo[2]


def pericolo(nome, x, y, z, lato=0.03, verso=-1, ang=None):
    """Rombo di pericolo: bordo rosso, fondo bianco e punto esclamativo nero, sulla faccia che guarda verso -Y."""
    if ang is None:
        rot = (0, math.radians(45), 0)
        rt = (math.pi / 2, 0, 0)
        d = (0, -1)
    else:
        rot = (0, math.radians(45), ang + math.pi / 2)
        rt = (math.pi / 2, 0, ang + math.pi / 2)
        d = (math.cos(ang), math.sin(ang))
    out = [C.box(f'{nome}_rosso', (lato, 0.0016, lato), (x, y, z), 'rosso_sicurezza', smussa=0, rot=rot)]
    out.append(C.box(f'{nome}_bianco', (lato * 0.72, 0.0016, lato * 0.72), (x + d[0] * 0.0008, y + d[1] * 0.0008, z), 'bianco_smalto', smussa=0, rot=rot))
    out.append(scritta(f'{nome}_punto', '!', lato * 0.75, 0.0012, (x + d[0] * 0.0016, y + d[1] * 0.0016, z), rt, 'inchiostro', grassetto=0.0012))
    return out


def scritta_curva(nome, s, alto, r, z, mat, passo=0.68):
    """Scritta che gira attorno a un cilindro di raggio r, centrata davanti (-Y)."""
    out = []
    largo = {'I': 0.38, 'M': 0.86, 'W': 0.9}                # le lettere non sono larghe tutte uguali
    passi = [largo.get(ch, passo) * alto for ch in s]
    tot = sum(passi)
    x0 = -tot / 2
    for i, ch in enumerate(s):
        x = x0 + passi[i] / 2
        x0 += passi[i]
        a = -math.pi / 2 + x / r
        out.append(scritta(f'{nome}{i}', ch, alto, 0.0012, (r * math.cos(a), r * math.sin(a), z), (math.pi / 2, 0, a + math.pi / 2), mat, grassetto=0.0007))
    return out


# ---------------------------------------------------------------- candeggina
def _candeggina():
    p = []
    w, d = 0.13, 0.075
    p.append(C.box_da('corpo', (-w / 2, -d / 2, 0), (w / 2, d / 2, 0.2), 'plastica_bianca', smussa=0.022, seg=3))
    p.append(C.box_da('spalla', (-w / 2 + 0.006, -d / 2 + 0.004, 0.17), (w / 2 - 0.006, d / 2 - 0.004, 0.224), 'plastica_bianca', smussa=0.022, seg=3))
    # manico forato, sopra a destra
    manico = C.box_da('manico', (0.0, -0.017, 0.19), (w / 2 - 0.004, 0.017, 0.258), 'plastica_bianca', smussa=0.013, seg=3)
    C.buca(manico, 'foro_manico', (0.034, 0.1, 0.03), (0.031, 0, 0.226))
    p.append(manico)
    # collo e tappo blu
    xc = -0.035
    p.append(C.cil('collo', 0.019, 0.03, (xc, 0, 0.23), 'plastica_bianca', seg=16))
    p.append(C.cil('tappo', 0.024, 0.032, (xc, 0, 0.258), 'plastica_blu', seg=18, smussa=0.004))
    for k in range(3):
        p.append(toro(f'tappo_riga{k}', 0.0242, 0.0016, (xc, 0, 0.25 + k * 0.007), 'plastica_blu', seg=18))
    # etichetta blu con la scritta e il rombo
    yf = -d / 2
    p.append(C.box_da('etichetta', (-0.052, yf - 0.002, 0.03), (0.052, yf + 0.002, 0.155), 'plastica_blu', smussa=0.004))
    p.append(C.box_da('etichetta_bianca', (-0.046, yf - 0.0028, 0.036), (0.046, yf, 0.095), 'bianco_smalto', smussa=0.002))
    p.append(scritta('scritta', 'CANDEGGINA', 0.0118, 0.0014, (0, yf - 0.0026, 0.128), (math.pi / 2, 0, 0), 'bianco_smalto', grassetto=0.0007))
    for k, z in enumerate((0.11, 0.104)):
        p.append(C.box_da(f'onda{k}', (-0.035, yf - 0.0026, z), (0.035, yf - 0.002, z + 0.0022), 'azzurro', smussa=0))
    p += pericolo('pericolo', 0.0, yf - 0.0034, 0.066)
    return fondi('L10_Candeggina', p)


# ---------------------------------------------------------------- ammoniaca
def _ammoniaca():
    p = []
    r = 0.042
    corpo = [(0.0, 0.0), (0.038, 0.0), (r, 0.006), (r, 0.165), (0.037, 0.19), (0.022, 0.208), (0.0165, 0.214), (0.0165, 0.224), (0.0, 0.224)]
    p.append(C.tornio('corpo', corpo, (0, 0, 0), 'l10_verdino', seg=24))
    for z in (0.02, 0.03):
        p.append(toro(f'anello{z}', r - 0.0005, 0.0018, (0, 0, z), 'l10_verdino', seg=24))
    p.append(C.cil('tappo', 0.02, 0.03, (0, 0, 0.234), 'plastica_gialla', seg=16, smussa=0.004))
    for k in range(3):
        p.append(toro(f'tappo_riga{k}', 0.0202, 0.0015, (0, 0, 0.226 + k * 0.008), 'plastica_gialla', seg=16))
    # etichetta verde che fa tutto il giro, con la scritta curva e il rombo
    p.append(C.cil('etichetta', r + 0.0012, 0.11, (0, 0, 0.098), 'plastica_verde', seg=24))
    p.append(C.cil('etichetta_filo', r + 0.0018, 0.006, (0, 0, 0.142), 'bianco_smalto', seg=24))
    p += scritta_curva('scritta', 'AMMONIACA', 0.0125, r + 0.0022, 0.124, 'bianco_smalto')
    p += pericolo('pericolo', 0.0, -(r + 0.0026), 0.077, lato=0.026)
    return fondi('L10_Ammoniaca', p)


def costruisci(contorno=True):
    C.collezione('L10 Detersivi')
    pezzi = [_candeggina(), _ammoniaca()]
    radici = [o for o, _ in pezzi]

    def posa():
        for (o, z), r in zip(pezzi, (-8, 6)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.06)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=14, quota=20, lente=60, posa=posa, inquadra=radici, margine=0.84, lato=(1000, 1000))],
    }
