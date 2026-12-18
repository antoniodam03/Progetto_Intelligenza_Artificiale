#!/bin/sh
cd "$(dirname "$0")" || exit 1
export PATH="/Volumes/T7/Applicazioni/SWI-Prolog.app/Contents/MacOS:$PATH"
if ! command -v swipl >/dev/null && [ ! -x "${SWIPL:-}" ]; then
    echo "SWI-Prolog non trovato. Collega il T7 o aggiungi swipl al PATH."
    exit 1
fi
for python in /opt/homebrew/bin/python3.14 python3; do
    if "$python" -c 'import tkinter as tk; raise SystemExit(tk.TkVersion < 9)' 2>/dev/null; then
        exec "$python" -m view.app
    fi
done
echo "Serve Python 3 con Tk 9 per le icone SVG."
exit 1
