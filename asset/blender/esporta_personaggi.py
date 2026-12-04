# Esporta i personaggi per il gioco: ogni personaggio con lo scheletro e i pesi (scheletro.py), un .glb ciascuno.
# Non è un asset: il nome non comincia con lettera+numero, così genera.py non lo prende per un oggetto dell'elenco.
#
#   python asset/blender/esporta_personaggi.py                 tutti i personaggi e la libreria delle animazioni
#   python asset/blender/esporta_personaggi.py M1_Rosso_Propri M4    solo quelli indicati (nome intero o prefisso)
#
# Scrive:
#   gioco/modelli/personaggi/<Nome>.glb     mesh pesata + scheletro, in posa di riposo, senza animazioni
#   asset/modelli/personaggi/<Nome>.glb     la stessa copia (git la salva una volta sola: è lo stesso contenuto)
#   gioco/modelli/personaggi/animazioni.tres   la libreria delle animazioni condivisa (animazioni.py), e la copia
#   gioco/src/personaggi/aspetti.gd         l'elenco degli aspetti con le loro misure (altezza, scala, occhi...),
#                                           per Personaggio
#
# I personaggi vengono dagli stessi dati di M1–M5 (m1_detenuti.py, m2_agente.py, m3_..., m4_..., m5_...).
import os
import shutil
import sys
import json
import struct
import time

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import bpy
import comune as C
import personaggi as P
import scheletro as S
import animazioni as A
import m1_detenuti as M1
import m2_agente as M2
import m3_personaggi_non_giocanti as M3
import m4_detenuti_generici as M4
import m5_agenti as M5

RADICE = os.path.dirname(os.path.dirname(QUI))
DIR_GIOCO = os.path.join(RADICE, 'gioco', 'modelli', 'personaggi')
DIR_ASSET = os.path.join(RADICE, 'asset', 'modelli', 'personaggi')
ASPETTI_GD = os.path.join(RADICE, 'gioco', 'src', 'personaggi', 'aspetti.gd')


def elenco():
    """Nome → argomenti di personaggi.personaggio(), nell'ordine in cui compaiono nel gioco."""
    out = {}
    for colore, g in M1.GIOCATORI.items():
        for tipo in M1.ABITI:
            ab, acc = M1._abiti(g, tipo)
            out[f'M1_{colore}_{tipo}'] = dict(abiti=ab, accessori=acc, **g['corpo'])
    for nome, d in M2.AGENTI.items():
        d = dict(d)
        ab, acc = P.abiti_agente()
        out[nome] = dict(abiti=ab, accessori=acc + d.pop('accessori', []), **d)
    out.update(M3.PERSONAGGI)
    # il tecnico senza la borsa addosso: nel gioco la posa a terra (la borsa è G10-borsa-tecnico, un modello a parte)
    tecnico = dict(M3.PERSONAGGI['M3_Tecnico'])
    tecnico['accessori'] = [a for a in tecnico.get('accessori', []) if a != 'borsa_attrezzi']
    out['M3_Tecnico_SenzaBorsa'] = tecnico
    out.update(M4.dati())
    out.update(M5.dati())
    return out


def pesi_in_byte(percorso):
    """Riscrive i WEIGHTS_0 del .glb da float a byte normalizzati (glTF lo permette): un quarto dello spazio."""
    with open(percorso, 'rb') as f:
        dati = f.read()
    n = struct.unpack('<I', dati[12:16])[0]
    j = json.loads(dati[20:20 + n])
    binario = bytearray(dati[20 + n + 8:])
    nuovo = bytearray()
    viste = []
    pesi = set()
    for m in j['meshes']:
        for p in m['primitives']:
            pesi.add(p['attributes']['WEIGHTS_0'])
    for i, v in enumerate(j['bufferViews']):
        pezzo = binario[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]
        acc = [a for a in j['accessors'] if a.get('bufferView') == i]
        if acc and j['accessors'].index(acc[0]) in pesi and acc[0]['componentType'] == 5126:
            a = acc[0]
            fl = struct.unpack(f'<{a["count"] * 4}f', pezzo)
            b = bytearray()
            for k in range(a['count']):
                w = fl[4 * k:4 * k + 4]
                q = [round(x * 255) for x in w]
                q[q.index(max(q))] += 255 - sum(q)      # la somma deve restare 255
                b += bytes(q)
            pezzo = b
            a['componentType'] = 5121
            a['normalized'] = True
            v.pop('byteStride', None)
        while len(nuovo) % 4:
            nuovo += b'\0'
        v['byteOffset'] = len(nuovo)
        v['byteLength'] = len(pezzo)
        nuovo += pezzo
        viste.append(v)
    while len(nuovo) % 4:
        nuovo += b'\0'
    j['buffers'][0]['byteLength'] = len(nuovo)
    js = json.dumps(j, separators=(',', ':')).encode()
    while len(js) % 4:
        js += b' '
    totale = 12 + 8 + len(js) + 8 + len(nuovo)
    with open(percorso, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, totale))
        f.write(struct.pack('<II', len(js), 0x4E4F534A) + js)
        f.write(struct.pack('<II', len(nuovo), 0x004E4942) + nuovo)


def esporta(nome, dati):
    C.nuova_scena()
    C.collezione('Personaggi')
    arm, ob, m = S.personaggio_animabile(nome, **dati)
    bpy.context.view_layer.update()
    cima = max(v.co.z for v in ob.data.vertices)
    k = m.k
    # la pancia: fin dove arriva il davanti del corpo (abiti e accessori compresi) fra il cavallo e le spalle
    pancia = max([-v.co.y for v in ob.data.vertices if k.z_ing < v.co.z < k.z_br and abs(v.co.x) < 0.22] or [0.2])
    os.makedirs(DIR_GIOCO, exist_ok=True)
    os.makedirs(DIR_ASSET, exist_ok=True)
    p = os.path.join(DIR_GIOCO, nome + '.glb')
    S.esporta_glb(p, arm, ob)
    pesi_in_byte(p)
    shutil.copyfile(p, os.path.join(DIR_ASSET, nome + '.glb'))
    return dict(altezza=dati.get('altezza', 1.65), scala=m.scala, cima=round(cima, 3), occhi=round(P.MISURE[nome]['occhi'], 3),
                spalle=round(k.z_br, 3), mento=round(k.z_mento, 3), pancia=round(pancia, 3), triangoli=P.triangoli(ob),
                kb=os.path.getsize(p) // 1024)


def scrivi_aspetti(info):
    righe = ['# Generato da asset/blender/esporta_personaggi.py: non modificare a mano.',
             '# Gli aspetti dei personaggi (i .glb in res://modelli/personaggi/) con le loro misure, in metri del modello',
             '# (nel mondo per Mondo.SCALA_PERSONE). Per ogni aspetto, in quest\'ordine (gli indici sono in Personaggio):',
             '#   altezza nominale (cima del cranio), cima vera (capelli e cappello compresi), scala delle animazioni',
             '#   (anca / anca del riferimento: la motion_scale dello scheletro), occhi, spalle (l\'asse delle braccia),',
             '#   mento, pancia (fin dove arriva il davanti del corpo, abiti compresi, fra il cavallo e le spalle).',
             '', 'const NOMI: Array[String] = [']
    righe += [f'\t"{n}",' for n in info]
    righe += [']', '', 'const MISURE := {']
    righe += [f'\t"{n}": [{d["altezza"]}, {d["cima"]}, {round(d["scala"], 5)}, {d["occhi"]}, {d["spalle"]}, {d["mento"]}, '
              f'{d["pancia"]}],' for n, d in info.items()]
    righe += ['}', '']
    # le comparse degli agenti (Sim.scegli_aspetto): gli agenti di M5 (non il portiere) e le varianti di M2
    agenti = [n for n in info if n.startswith('M5_Agente_')] + [n for n in M2.AGENTI if n != 'M2_Agente' and n in info]
    righe += ['## Gli aspetti fra cui Sim sceglie quello di un agente che non ne ha uno suo (sempre lo stesso per lo stesso codice).',
              'const AGENTI: Array[String] = [']
    righe += [f'\t"{n}",' for n in agenti]
    righe += [']', '']
    with open(ASPETTI_GD, 'w') as f:
        f.write('\n'.join(righe))


if __name__ == '__main__':
    richiesti = [a for a in sys.argv[1:] if not a.startswith('--')]
    tutti = elenco()
    scelti = [n for n in tutti if not richiesti or any(n == r or n.startswith(r) for r in richiesti)]
    info = {}
    t0 = time.time()
    for n in scelti:
        info[n] = esporta(n, tutti[n])
        d = info[n]
        print(f'{n:24s} {d["triangoli"]:6d} triangoli {d["kb"]:4d} kB  alto {d["cima"]:.2f} m', flush=True)
    if not richiesti:
        scrivi_aspetti(info)
        A.scrivi()
        print(f'== {len(info)} personaggi e {len(A.ANIMAZIONI)} animazioni in {time.time() - t0:.0f} s')
