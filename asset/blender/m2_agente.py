# M2 · Agente penitenziario: divisa blu generica (nessuno stemma o scritta reale), berretto con visiera e soggolo,
# camicia azzurra al collo, spalline, tasche a patta, cinturone nero con la radio (sul fianco destro) e il mazzo
# di chiavi (sul fianco sinistro). Alto 1,80 m (cima del cranio; col berretto 1,88).
#
# Oggetto per il gioco:
#   M2_Agente   una mesh sola, in T-pose per l'auto-rig di Mixamo: origine a terra fra i piedi, guarda verso -Y.
#               Nessuna parte mobile: lo scheletro lo mette Mixamo. Esportato anche da solo in
#               modelli/personaggi/M2_Agente.fbx. Il corpo lo costruisce personaggi.py.
import os
import comune as C
import personaggi as P

NOME = 'M2-agente'


def costruisci(contorno=True):
    C.collezione('M2 Agente')
    abiti, acc = P.abiti_agente()
    agente = P.personaggio('M2_Agente', altezza=1.80, corporatura='robusta', pelle='pelle_2',
                           capelli=('corti', 'capelli_neri'),
                           faccia=dict(sopracciglia='arrabbiate', naso='grosso', bocca='seria', baffi='folti', mascella=0.12),
                           abiti=abiti, accessori=acc)
    os.makedirs(os.path.join(C.DIR_MODELLI, 'personaggi'), exist_ok=True)
    C.esporta_fbx('personaggi/M2_Agente', [agente])

    cont = []
    if contorno:
        cont = C.plastico(-2.4, -1.0, 2.4, 0.55, muri=('N',), alto=2.6)

    return {
        'nome': NOME, 'radici': [agente], 'contorno': cont, 'fbx': True,
        'viste': [dict(nome='', azimut=18, quota=8, lente=60, inquadra=[agente], margine=0.9, lato=(1200, 1100))],
    }
