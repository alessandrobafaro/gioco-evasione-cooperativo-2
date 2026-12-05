#!/usr/bin/env python3
"""Porta nel progetto (gioco/suoni/) solo i suoni che gioco/dati/suoni.json usa davvero, presi dalla raccolta
suoni/ della radice, e ne misura il volume per scrivere in suoni.json «volume» e «correzioni».

Uso, dalla radice del progetto (dopo strumenti/suoni_sintesi.py, che scrive gioco/suoni/sintesi/):
    python3 strumenti/suoni_copia.py            # copia, toglie quelli non usati, misura e scrive suoni.json
    python3 strumenti/suoni_copia.py --prova    # dice solo che cosa farebbe

Il volume: per ogni file si misura il pezzo più forte (la media dei quadrati su 50 ms, in dB rispetto al massimo
digitale; ffmpeg lo decodifica a 22050 Hz mono). Per ogni evento «volume» = «livello» (quello voluto, in suoni.json)
meno la media dei file dell'evento; un file che si scosta dalla media di più di SOGLIA dB prende una «correzione»
(fino a ±8 dB), così le varianti dello stesso evento suonano forti uguali (resta la variazione naturale entro SOGLIA).
Le voci (sezione «voci») sono un gruppo solo: un «volume» per tutte.
Dopo la copia: godot --headless --import da gioco/, per i file .import.
"""
import json
import os
import re
import shutil
import subprocess
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.normpath(os.path.join(QUI, ".."))
RACCOLTA = os.path.join(RADICE, "suoni")
PROGETTO = os.path.join(RADICE, "gioco", "suoni")
DATI = os.path.join(RADICE, "gioco", "dati", "suoni.json")
SOGLIA = 2.0
TENERE = {"CREDITI.md"}


def espandi(modello):
    """«a-{0-8}.ogg» → a-0 … a-8; «{01-25}» tiene gli zeri; «{,2,3}» è un elenco (anche vuoto)."""
    m = re.search(r"\{([^}]*)\}", modello)
    if not m:
        return [modello]
    dentro = m.group(1)
    r = re.fullmatch(r"(\d+)-(\d+)", dentro)
    if r:
        larghezza = len(r.group(1))
        pezzi = [str(i).zfill(larghezza) for i in range(int(r.group(1)), int(r.group(2)) + 1)]
    else:
        pezzi = dentro.split(",")
    out = []
    for p in pezzi:
        out += espandi(modello[:m.start()] + p + modello[m.end():])
    return out


def file_evento(ev):
    out = []
    for f in ev.get("file", []):
        out += espandi(f)
    return out


def file_voci(voci):
    return [voci["cartella"] + v + "/" + t + ".ogg" for v in [voci["guardia"]] + voci["voci"] for t in voci["toni"]]


def misura(percorso):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", percorso, "-f", "f32le", "-ac", "1", "-ar", "22050", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32)
    w = 1102
    n = len(x) // w
    if n == 0:
        r = float(np.sqrt(np.mean(x ** 2)))
    else:
        r = float(np.sqrt((x[:n * w].reshape(n, w) ** 2).mean(axis=1)).max())
    return 20 * np.log10(max(r, 1e-9)), len(x) / 22050


def compatto(v, rientro, larghezza=150):
    s = json.dumps(v, ensure_ascii=False, separators=(", ", ": "))
    if len(s) + len(rientro) <= larghezza or not isinstance(v, (dict, list)) or not v:
        return s
    dentro = rientro + "\t"
    if isinstance(v, dict):
        righe = ['%s"%s": %s' % (dentro, k, compatto(x, dentro, larghezza)) for k, x in v.items()]
        return "{\n" + ",\n".join(righe) + "\n" + rientro + "}"
    righe = [dentro + compatto(x, dentro, larghezza) for x in v]
    return "[\n" + ",\n".join(righe) + "\n" + rientro + "]"


def scrivi_dati(d):
    righe = []
    for k, v in d.items():
        if k == "eventi":
            dentro = ['\t\t"%s": %s' % (n, json.dumps(e, ensure_ascii=False, separators=(", ", ": "))) for n, e in v.items()]
            righe.append('\t"eventi": {\n' + ",\n".join(dentro) + "\n\t}")
        else:
            righe.append('\t"%s": %s' % (k, compatto(v, "\t")))
    with open(DATI, "w", encoding="utf-8") as f:
        f.write("{\n" + ",\n".join(righe) + "\n}\n")


def main():
    prova = "--prova" in sys.argv
    with open(DATI, encoding="utf-8") as f:
        d = json.load(f)
    usati = set()
    for ev in d["eventi"].values():
        usati.update(file_evento(ev))
    usati.update(file_voci(d["voci"]))
    mancano = []
    copiati = 0
    for rel in sorted(usati):
        dst = os.path.join(PROGETTO, rel)
        if rel.startswith("sintesi/"):
            if not os.path.exists(dst):
                mancano.append(rel + " (lancia strumenti/suoni_sintesi.py)")
            continue
        src = os.path.join(RACCOLTA, rel)
        if not os.path.exists(src):
            mancano.append(rel)
            continue
        if os.path.exists(dst) and os.path.getsize(dst) == os.path.getsize(src):
            continue
        copiati += 1
        if not prova:
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copy2(src, dst)
    tolti = 0
    for cartella, _, nomi in os.walk(PROGETTO):
        for n in nomi:
            rel = os.path.relpath(os.path.join(cartella, n), PROGETTO).replace(os.sep, "/")
            base = rel[:-7] if rel.endswith(".import") else rel
            if base in usati or rel in TENERE:
                continue
            tolti += 1
            if not prova:
                os.remove(os.path.join(cartella, n))
    print("file usati: %d, copiati: %d, tolti: %d" % (len(usati), copiati, tolti))
    if mancano:
        print("MANCANO:\n  " + "\n  ".join(mancano))
        sys.exit(1)
    if prova:
        return
    # misure e volumi
    cache = {}
    for rel in usati:
        cache[rel] = misura(os.path.join(PROGETTO, rel))
    for nome, ev in d["eventi"].items():
        if "livello" not in ev:
            continue
        fs = file_evento(ev)
        livelli = [cache[f][0] for f in fs]
        media = float(np.mean(livelli))
        ev["volume"] = round((ev["livello"] - media) * 2) / 2
        corr = {}
        for f, l in zip(fs, livelli):
            scarto = media - l
            if abs(scarto) > SOGLIA:
                corr[f] = round(max(-8.0, min(8.0, scarto)) * 2) / 2
        if corr:
            ev["correzioni"] = corr
        else:
            ev.pop("correzioni", None)
    v = d["voci"]
    media = float(np.mean([cache[f][0] for f in file_voci(v)]))
    v["volume"] = round((v["livello"] - media) * 2) / 2
    scrivi_dati(d)
    peso = sum(os.path.getsize(os.path.join(PROGETTO, f)) for f in usati)
    durata = sum(c[1] for c in cache.values())
    print("scritto %s; %d file, %.1f MB, %.0f s di suono" % (os.path.relpath(DATI, RADICE), len(usati), peso / 1e6, durata))


if __name__ == "__main__":
    main()
