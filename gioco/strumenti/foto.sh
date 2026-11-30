#!/bin/sh
# Lancia una scena con lo schermo finto e il disegno via software, per fare fotografie del gioco da controllare a occhio.
# Uso: strumenti/foto.sh res://test/<modulo>/<scena>.tscn [argomenti dopo --]
# La scena salva da sé le immagini (get_viewport().get_texture().get_image().save_png("res://foto/nome.png"), dopo
# `await RenderingServer.frame_post_draw`) e poi chiama get_tree().quit(). La cartella foto/ non va nel repository.
cd "$(dirname "$0")/.." || exit 2
mkdir -p foto && touch foto/.gdignore
# reimporta sempre: senza, dopo aver cambiato un modello Godot userebbe quello vecchio senza avvisare
godot --headless --import >/dev/null 2>&1
exec xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --resolution 1600x900 "$@" 2>&1 | grep -v -E "ALSA|audio_driver|audio drivers|audio_server"
