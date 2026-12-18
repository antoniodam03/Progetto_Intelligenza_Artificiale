# Robot autonomo per la raccolta di attrezzature sportive

Il robot esplora una griglia, riconosce gli oggetti dalle caratteristiche fisiche e li consegna ai cesti compatibili rispettando la capacità di carico K. L'obiettivo è completare tutte le consegne nel minor numero di azioni.

[Guida per la dimostrazione](docs/esame.md) · [Verifiche e differenze rispetto alla proposta](docs/verifica_finale.md)

## Avvio sul Mac

Servono SWI-Prolog con le librerie JSON e YAML, Python 3 e Tk 9 per le icone SVG. La versione provata usa SWI-Prolog 10.0.2 e Python 3.14 con Tk 9.1.

Con il disco T7 collegato, fai doppio clic su [Avvia.command](Avvia.command). In alternativa dalla cartella del progetto esegui

```sh
export PATH="/Volumes/T7/Applicazioni/SWI-Prolog.app/Contents/MacOS:$PATH"
/opt/homebrew/bin/python3.14 -m view.app
```

Premi **Genera campo**, scegli la rete e il metodo, poi **Avvia**. Prova **Pausa** e **Indietro** con **Spazio degli stati** attivo. Un clic su un oggetto, cesto o nome nella legenda mostra la regola appresa. Premi **Confronta** nel pannello Ricerca per vedere costo, nodi espansi e tempi dei tre metodi sullo stesso campo.

## Struttura

La [proposta di progetto](main.pdf) descrive il problema. Le due cartelle separano le regole del robot dalla loro rappresentazione grafica.

| Cartella | Responsabilità |
| --- | --- |
| [engine/](engine/README.md) | Prolog genera e valida il campo, classifica gli oggetti, calcola il piano e misura la ricerca. |
| [view/](view/README.md) | Python raccoglie le dimensioni, disegna il campo e mostra il piano e le misure ricevute. |

Il [progetto tecnico](docs/designs/robot_raccolta.md) è stato approvato. Il [dataset Prolog](engine/dataset.pl) è già disponibile con 14 esempi per le sette categorie sportive. La [guida del motore](engine/README.md#induzione-di-regole) descrive il metodo scelto per ricavare le regole dagli esempi e una prova ripetibile in SWI-Prolog. Sono disponibili il [classificatore](engine/classificatore.pl), la [generazione del campo](engine/mappa.pl) e le [azioni del robot](engine/azioni.pl). Sono pronti anche [BFS](engine/bfs.pl) e [A*](engine/astar.pl). Puoi [confrontarli in SWI-Prolog](engine/README.md#prova-dei-pianificatori). Il [client Python](view/motore.py) comunica con Prolog. La [finestra Tkinter](view/app.py) riproduce il piano un passo alla volta.

Per le scelte di apprendimento automatico usiamo le dispense del corso come primo riferimento. Tra i metodi che risolvono il problema preferiamo quello più semplice da implementare e da spiegare.

La [sezione sull’architettura](docs/designs/robot_raccolta.md#technical-plan-architecture) descrive i moduli e i messaggi tra Python e Prolog.

## Verifiche

I risultati sono disponibili nella [verifica finale](docs/verifica_finale.md). La suite automatica è archiviata separatamente.

Per provare una griglia da terminale segui la [guida della mappa](engine/README.md#prova-della-mappa). Il limite iniziale di 900 celle si modifica con `ricerca.massimo_celle` in [config.yaml](config.yaml).

## Avvio e configurazione del campo

All'avvio l'utente indica le dimensioni del campo in **righe e colonne**. Può anche specificare il **numero totale di oggetti**. Il programma costruisce la matrice, colloca gli oggetti in celle casuali e riserva sette posizioni fisse ai contenitori. Ogni contenitore accetta un solo tipo di oggetto.

### Disposizione proposta

| Oggetto | Contenitore fisso | Esempio su 5 × 7 |
| --- | --- | --- |
| Pallone da calcio | In alto a sinistra | (1, 1) |
| Pallone da basket | In alto a destra | (1, 7) |
| Pallina da tennis | In basso a sinistra | (5, 1) |
| Cinesino | In basso a destra | (5, 7) |
| Vortex | Al centro del lato superiore | (1, 4) |
| Cerchio da ginnastica | Al centro del lato inferiore | (5, 4) |
| Pallone da pallavolo | Al centro del lato destro | (3, 7) |

Senza rete il robot parte al centro, in (3, 4) nell'esempio. A parità di dimensioni e tipo di rete, rigenerare il campo cambia la distribuzione degli oggetti e lascia fissi robot e contenitori. I contenitori rimangono presenti anche quando manca la rispettiva categoria.

Proponiamo un minimo di 3 × 3 celle. Se l'utente lascia vuota la quantità, il [motore](engine/README.md) colloca un oggetto per categoria, fino a un massimo di sette o al numero di posti disponibili.

### Rete facoltativa

Il campo parte libero. Prima della ricerca si può aggiungere una rete, cambiarne il tipo o rimuoverla. La scelta vale per l'intera esecuzione. Il pallone da pallavolo può comparire con qualsiasi configurazione.

| Configurazione | Celle bloccate | Movimento del robot |
| --- | --- | --- |
| Nessuna rete | Nessuna | Può attraversare l'intero campo. |
| Tennis, rete bassa | Tutte le celle contigue da un palo all'altro, estremi inclusi | Deve aggirare la rete. |
| Pallavolo, rete alta | Solo le due celle dei pali | Può passare sotto la rete tra i pali. |

Entrambe le reti seguono **la linea di centrocampo, parallela al lato corto**. La rete è verticale su un campo più largo che alto, orizzontale su un campo più alto che largo. Nei campi quadrati proponiamo la verticale. Il robot parte accanto alla rete, a destra se verticale o sotto se orizzontale, nella stessa posizione per entrambi gli sport.

Il robot si muove di una cella alla volta verso nord, sud, est o ovest, entro i bordi. Oggetti e contenitori sono attraversabili. Per mantenere un passaggio oltre ciascun palo e almeno una cella tra i pali, la rete richiede un lato corto di almeno cinque celle. I campi più piccoli restano disponibili senza rete.

## Capacità del robot

Il robot può trasportare oggetti di tipi diversi fino a **16 unità di spazio**. La capacità è condivisa e indipendente dal numero di oggetti generati sul campo. Gli [ingombri per categoria](engine/README.md#carico-misto) determinano quali raccolte sono possibili.

Un pallone da basket, un cerchio e una pallina da tennis occupano insieme 10 + 4 + 2 = 16 unità. Se il robot consegna il cerchio, il carico scende a 12 e restano disponibili 4 unità.

## Confronto tra BFS e A*

I due algoritmi di ricerca hanno [moduli Prolog separati](engine/README.md#moduli-del-motore). BFS si trova in `engine/bfs.pl` e A\* in `engine/astar.pl`. Entrambi pianificano l'intera missione, dalla partenza fino all'ultimo deposito.

- **BFS** esplora prima i piani da una sola azione, poi quelli da due e così via. Poiché ogni azione costa 1, il primo piano completo trovato ha costo minimo.
- **A\*** dà priorità ai piani con il minor costo totale stimato. Somma le azioni già svolte a una stima delle azioni ancora necessarie. La [stima usata dal motore](engine/README.md#euristica) è costruita per non superare il costo minimo rimanente.

Il confronto usa lo stesso campo e lo stesso [stato iniziale](engine/README.md#stato-e-regole). Ci aspettiamo lo stesso costo minimo, anche quando le sequenze di azioni differiscono. Nella [schermata dei risultati](view/README.md#risultati-della-missione) si confrontano BFS e le due varianti di A\*, con distanza di Manhattan e con distanze reali precalcolate. Il [protocollo di confronto](engine/README.md#misure-del-confronto) distingue il costo del piano, il lavoro della ricerca e il tempo di preparazione.

## Dal campo al piano

1. Python invia le dimensioni e l'eventuale quantità a Prolog. Il motore genera lo scenario e restituisce alla vista la mappa completa e lo stato iniziale.
2. Python mostra il campo e richiede a Prolog l'eventuale modifica della rete. Ogni algoritmo riceve lo stesso scenario iniziale, compresi pali e celle bloccate.
3. Durante la ricerca Prolog può inviare i conteggi parziali degli stati esplorati. Il robot resta alla partenza finché il piano è completo. Se lo scenario è invalido o la ricerca termina senza soluzione, la vista mostra l'esito.
4. Nella [simulazione in tempo reale](view/README.md#simulazione-in-tempo-reale), Python anima il piano e aggiorna carico e consegne a ogni azione. Il pannello facoltativo **Spazio degli stati** mostra le alternative immediate e l'azione scelta. La missione termina quando il robot ha consegnato tutti gli oggetti previsti.

Il [collegamento Python–Prolog](view/README.md#client-python) usa messaggi JSON tra processi locali tramite ingresso e uscita standard. In questo modo è possibile provare il motore anche da terminale.

## Quanto costa un piano

Il costo del piano è il numero di azioni eseguite dal robot. Si parte da zero. Ogni spostamento di una cella, ogni raccolta e ogni deposito aggiungono 1. Il robot può passare su un oggetto e raccoglierlo più avanti se così completa tutte le consegne con meno azioni.

Su un campo 5 × 7 senza rete, il robot parte in (3, 4). L'unico oggetto è un vortex in (2, 4), con il contenitore in (1, 4). Servono due spostamenti, una raccolta e un deposito.

| Costo finora | Azione | Posizione | A terra | A bordo | Carico | Nel contenitore del vortex |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 0 | Inizio | (3, 4) | 1 | 0 | 0/16 | 0 |
| 1 | Nord | (2, 4) | 1 | 0 | 0/16 | 0 |
| 2 | Raccogli | (2, 4) | 0 | 1 | 5/16 | 0 |
| 3 | Nord | (1, 4) | 0 | 1 | 5/16 | 0 |
| 4 | Deposita | (1, 4) | 0 | 0 | 0/16 | 1 |

La raccolta del vortex costa 1 azione e occupa 5 unità di spazio. Dopo il deposito il carico torna a zero e il costo totale rimane 4. Questo piano è minimo perché per arrivare al contenitore servono almeno due spostamenti e sia la raccolta sia il deposito sono indispensabili.

## Tempo massimo di esplorazione

Il file [config.yaml](config.yaml) contiene il limite in secondi. Per concedere mezzo minuto a ogni ricerca, cambia il valore di `tempo_massimo_secondi` da `15` a `30` e salva il file prima di avviare il programma.

Il [motore Prolog](engine/README.md#limite-di-esplorazione) legge il valore prima della ricerca. BFS e ciascuna variante di A\* avranno a disposizione l’intero intervallo. Il precalcolo delle distanze e la riproduzione del piano sono esclusi. Il modulo [ricerca.pl](engine/ricerca.pl) applica il limite di tempo e quello sugli stati distinti. Il limite sulle distanze si applica al precalcolo.
