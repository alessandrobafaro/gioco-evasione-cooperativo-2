# M2 · Agenti penitenziari: tre agenti con la stessa divisa blu generica (nessuno stemma o scritta reale) e corpi e
# facce diversi, per variare le guardie nel gioco. Divisa (abiti_agente in personaggi.py): berretto con visiera e
# soggolo, camicia azzurra al collo, spalline, tasche a patta, cinturone nero con la radio (sul fianco destro) e il
# mazzo di chiavi (sul fianco sinistro), pantaloni blu scuro con la riga. Figurine-giocattolo come i detenuti.
#   M2_Agente          robusto (1,62 m alla cima del cranio, 1,69 col berretto), capelli neri, baffoni, severo:
#                      guarda di traverso
#   M2_AgenteGiovane   alto e secco (1,72 m), biondino, orecchie a sventola, occhi grandi, spaesato
#   M2_AgenteDonna     bassa e robusta (1,50 m), coda di cavallo nera che spunta sotto il berretto, rossetto e
#                      orecchini, severa
#
# Oggetti per il gioco: M2_Agente, M2_AgenteGiovane, M2_AgenteDonna, tutti nell'origine. Ognuno è una mesh sola in
# T-pose per l'auto-rig di Mixamo: origine a terra fra i piedi, guarda verso -Y. Nessuna parte mobile: lo scheletro lo
# mette Mixamo. Ognuno è esportato anche da solo in modelli/personaggi/<nome>.fbx. Il corpo lo costruisce personaggi.py.
import os
import comune as C
import personaggi as P

NOME = 'M2-agente'

AGENTI = {
    'M2_Agente': dict(
        altezza=1.62, corporatura='robusta', pelle='pelle_2', capelli=('corti', 'capelli_neri'),
        faccia=dict(espressione='severo', naso='grosso', baffi='folti', mascella=0.06)),
    'M2_AgenteGiovane': dict(
        altezza=1.72, corporatura='magra', pelle='pelle_1', capelli=('corti', 'capelli_biondi'),
        faccia=dict(espressione='spaesato', orecchie='grandi', occhi='grandi', naso='piccolo', mascella=0.18)),
    'M2_AgenteDonna': dict(
        altezza=1.50, corporatura='tosta', pelle='pelle_3', capelli=('coda', 'capelli_neri'),
        faccia=dict(espressione='severo', sguardo=(0.0, 0.0), bocca='broncio', ciglia=True, sopracciglia_sottili=True,
                    labbra='m_rossetto', naso='tondo', mascella=0.12), accessori=['orecchini']),
}


def costruisci(contorno=True):
    C.collezione('M2 Agenti')
    os.makedirs(os.path.join(C.DIR_MODELLI, 'personaggi'), exist_ok=True)
    tutti = []
    for nome, dati in AGENTI.items():
        dati = dict(dati)
        abiti, acc = P.abiti_agente()
        acc += dati.pop('accessori', [])
        tutti.append(P.personaggio(nome, abiti=abiti, accessori=acc, **dati))
    for ob in tutti:
        C.esporta_fbx('personaggi/' + ob.name, [ob])

    cont = []
    if contorno:
        cont = C.plastico(-3.4, -1.2, 3.4, 0.55, muri=('N',), alto=2.6)

    def posa():
        C.in_fila(tutti, spazio=0.14)

    return {
        'nome': NOME, 'radici': tutti, 'contorno': cont, 'fbx': True,
        'viste': [dict(nome='', azimut=14, quota=7, lente=60, posa=posa, inquadra=tutti, margine=0.92, lato=(1800, 1000))],
    }
