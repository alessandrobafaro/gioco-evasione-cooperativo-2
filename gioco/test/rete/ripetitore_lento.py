#!/usr/bin/env python3
"""Ripetitore UDP che rallenta e perde pacchetti, per provare la rete come se passasse da internet.

Sta fra i client e il server: i client si collegano alla porta --ascolta, il ripetitore inoltra al server sulla porta
--verso (su 127.0.0.1) e rimanda indietro le risposte. In tutte e due le direzioni ogni pacchetto arriva dopo
--ritardo millisecondi (più o meno --variazione, quindi a volte fuori ordine) oppure si perde con probabilità
--perdita per cento. Serve dove `tc netem` non c'è.

Uso: python3 ripetitore_lento.py --ascolta 26003 --verso 26000 --ritardo 60 --variazione 20 --perdita 3
"""
import argparse
import asyncio
import random
import signal
import sys


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--ascolta", type=int, required=True)
    p.add_argument("--verso", type=int, required=True)
    p.add_argument("--ritardo", type=float, default=60.0)
    p.add_argument("--variazione", type=float, default=20.0)
    p.add_argument("--perdita", type=float, default=3.0)
    p.add_argument("--seme", type=int, default=None)
    a = p.parse_args()
    if a.seme is not None:
        random.seed(a.seme)
    asyncio.run(ripeti(a))


async def ripeti(a) -> None:
    ciclo = asyncio.get_running_loop()
    conti = {"passati": 0, "persi": 0}
    clienti = {}          # indirizzo del client -> trasporto verso il server

    def spedisci(trasporto, dati, dove=None):
        if random.random() * 100.0 < a.perdita:
            conti["persi"] += 1
            return
        conti["passati"] += 1
        attesa = max(0.0, random.gauss(a.ritardo, a.variazione)) / 1000.0
        if dove is None:
            ciclo.call_later(attesa, lambda: trasporto.is_closing() or trasporto.sendto(dati))
        else:
            ciclo.call_later(attesa, lambda: trasporto.is_closing() or trasporto.sendto(dati, dove))

    class Retro(asyncio.DatagramProtocol):
        def __init__(self, cliente):
            self.cliente = cliente

        def datagram_received(self, dati, _da):
            spedisci(fronte, dati, self.cliente)

    class Fronte(asyncio.DatagramProtocol):
        def datagram_received(self, dati, da):
            voce = clienti.get(da)
            if voce is None:
                voce = clienti[da] = {"trasporto": None, "in_attesa": [dati]}
                ciclo.create_task(apri_retro(da, voce))
            elif voce["trasporto"] is None:
                voce["in_attesa"].append(dati)
            else:
                spedisci(voce["trasporto"], dati)

    async def apri_retro(da, voce):
        trasporto, _ = await ciclo.create_datagram_endpoint(lambda: Retro(da), remote_addr=("127.0.0.1", a.verso))
        voce["trasporto"] = trasporto
        for d in voce["in_attesa"]:
            spedisci(trasporto, d)
        voce["in_attesa"] = []

    fronte, _ = await ciclo.create_datagram_endpoint(Fronte, local_addr=("127.0.0.1", a.ascolta))
    fine = asyncio.Event()
    for s in (signal.SIGTERM, signal.SIGINT):
        ciclo.add_signal_handler(s, fine.set)
    print(f"ripetitore: {a.ascolta} -> {a.verso}, ritardo {a.ritardo}±{a.variazione} ms, perdita {a.perdita}%", flush=True)
    await fine.wait()
    print(f"ripetitore: passati {conti['passati']}, persi {conti['persi']}", flush=True)
    sys.exit(0)


if __name__ == "__main__":
    main()
