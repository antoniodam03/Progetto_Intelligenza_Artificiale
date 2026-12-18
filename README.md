# Robot raccoglitore di attrezzature sportive

## Descrizione del progetto

Il simulatore mostra un robot che riconosce sette tipi di attrezzature sportive e le porta nei rispettivi cesti, evitando gli ostacoli e rispettando la capacità di carico. Il motore Prolog cerca il piano con il minor numero di azioni. L’interfaccia Python permette di confrontare BFS e A* sullo stesso campo.

## Come avviare il progetto

Servono Python 3 con Tk 9 per le icone SVG e SWI-Prolog con le librerie JSON e YAML. Assicurati che il comando `swipl` sia disponibile nel `PATH`.

### Windows

Apri PowerShell nella cartella del progetto. Verifica che Python usi Tk 9 o superiore con `py -3 -c "import tkinter as tk; print(tk.TkVersion)"`. Se compare 8.6, usa un’installazione di Python con Tk 9.

Avvia il simulatore con

```powershell
py -3 -m view.app
```

Se PowerShell non trova `swipl`, imposta il percorso di SWI-Prolog nella stessa finestra e ripeti il comando di avvio. Adatta il percorso alla tua installazione.

```powershell
$env:SWIPL = "C:\Program Files\swipl\bin\swipl.exe"
```

### macOS

Fai doppio clic su [Avvia.command](Avvia.command) oppure esegui `./Avvia.command` dalla cartella del progetto. Lo script cerca Python con Tk 9 e include il percorso di SWI-Prolog sul disco T7.

### Linux

Apri il terminale nella cartella del progetto ed esegui

```sh
python3 -m view.app
```

### Simulazione

Imposta le dimensioni del campo e il numero di oggetti, premi **Genera campo**, scegli l’algoritmo e premi **Avvia**.
