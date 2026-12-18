# Interfaccia grafica Python

## Client Python

Il modulo [motore.py](motore.py) è operativo. [app.py](app.py) gestisce comandi e riproduzione, [griglia.py](griglia.py) disegna il campo. Per l’avvio consulta la [guida](../README.md#avvio-sul-mac). Per provare il collegamento dalla radice del progetto con il T7 montato esegui

```sh
export PATH="/Volumes/T7/Applicazioni/SWI-Prolog.app/Contents/MacOS:$PATH"
/opt/homebrew/bin/python3.14 -m view.app
```

Il client usa la variabile di ambiente `SWIPL` se impostata, altrimenti cerca `swipl` nel PATH. Il seguente esempio Python usa un'attesa solo per la prova da terminale.

```python
from view.motore import Motore

m = Motore()
try:
    m.invia("genera", righe=5, colonne=7, quantita=3)
    print(m.ricevi(5))
    m.invia("cerca", algoritmo="astar", metodo="reale")
    while m.occupato:
        evento = m.ricevi(1)
        if evento:
            print(evento)
finally:
    m.chiudi()
```

Nella finestra Tkinter chiamare `ricevi()` senza attesa tramite `after`. Attendere la risposta di generazione prima di inviare `rete` o `cerca`. Per confrontare i metodi accodare le tre richieste sul medesimo campo. Il dizionario `piani` conserva i successi per revisione, algoritmo e metodo. Un cambio di campo riuscito lo svuota.

Per ispezionare un passo usare `invia("successori", stato=stato, passo=i)`. Quando si cambia passo o piano chiamare `cambia_passo()` per scartare risposte superate. In caso di disconnessione il client elimina le richieste pendenti e conserva campo e piani. La prossima richiesta esplicita avvia un nuovo processo.

## Moduli

| File | Compito |
| --- | --- |
| `app.py` | Raccoglie le dimensioni e la quantità facoltativa, gestisce i comandi e mostra esiti e statistiche. |
| `griglia.py` | Disegna la mappa, il robot, gli oggetti, il carico e i cesti per il passo selezionato. |
| `motore.py` | Invia le richieste a Prolog e legge le risposte senza bloccare la finestra. Segnala eventuali errori di comunicazione. |

## Avvio



| Campo | Obbligatorio | Esempio |
| --- | --- | --- |
| Righe | Sì | 5 |
| Colonne | Sì | 7 |
| Numero totale di oggetti | No | Vuoto per la quantità automatica |

Con **Genera campo**, Python invia i valori a [Prolog](../engine/README.md). Il campo della quantità vuoto equivale a una richiesta senza quantità. Uno zero inserito esplicitamente resta zero. Se il motore segnala un valore non valido, la finestra conserva i dati inseriti e mostra il motivo accanto al campo interessato.

## Visualizzazione

Il campo parte libero. Il comando facoltativo **Rete** permette di scegliere tra nessuna rete, tennis e pallavolo prima della ricerca. Il motore restituisce l'orientamento della linea di centrocampo, le coordinate dei pali, le celle bloccate e la posizione iniziale del robot.

La linea di centrocampo attraversa il centro geometrico della griglia, parallela al lato corto. È verticale se le colonne sono almeno tante quante le righe e orizzontale altrimenti. La rete e i due pali si disegnano esattamente su questa linea. Con lato lungo pari, il colore di blocco indica le celle a sinistra della linea verticale o sopra quella orizzontale.

- **Tennis**. La rete bassa occupa una fascia continua di celle, pali inclusi.
- **Pallavolo**. Si evidenziano solo i due pali come ostacoli. Una linea tratteggiata indica il tratto alto sotto il quale può passare il robot.

La vista mostra il numero di celle bloccate e di posti disponibili. Se il campo è troppo piccolo o troppo pieno per la rete richiesta, conserva la configurazione precedente e mostra il motivo. Quando il robot attraversa una cella occupata, la vista mantiene riconoscibile l'oggetto o il contenitore presente.

La vista disegna una matrice di celle quadrate secondo le dimensioni ricevute. Mostra il robot e sette contenitori, anche se una categoria è assente. Per ciascun tipo il simbolo dell'oggetto compare anche sul contenitore dedicato. Una legenda distingue calcio, basket, tennis, cinesini, vortex, cerchi da ginnastica e palloni da pallavolo senza affidarsi solo al colore. La palla da pallavolo ha fasce curve blu e gialle. Il cerchio appare come un anello viola con il centro vuoto. Il cinesino ha un profilo conico con un piccolo foro in cima.

**Genera campo** richiede una nuova distribuzione casuale. Quando l'utente avvia o confronta le ricerche, Python restituisce al motore lo stesso scenario già visualizzato. Un nuovo campo sostituisce il precedente insieme al piano e alle statistiche associati.

## Simulazione in tempo reale

La vista distingue il calcolo del piano dalla sua esecuzione. **Avvia** richiede il piano. Durante il calcolo il robot resta alla partenza e la finestra mostra i progressi. La ricerca ha un timeout automatico e non prevede un comando di arresto manuale. Quando Prolog ha trovato un piano, Python lo riproduce a intervalli regolari. **Pausa** e **Riprendi** agiscono solo sul timer della riproduzione. È possibile avanzare di una sola azione, tornare indietro e ricominciare. I comandi di riproduzione riutilizzano gli stati ricevuti da Prolog.

La schermata principale mostra il campo, l'azione corrente e il carico. A ogni passo la vista aggiorna insieme la posizione, gli oggetti a terra, la barra del carico su 16 unità, lo spazio libero e gli oggetti consegnati. Nei contenitori si conta quanti oggetti sono arrivati. L'unico limite di capacità definito finora riguarda il robot.

### Spazio degli stati

Il pannello è facoltativo e si può aprire senza fermare il robot.

- **Durante la ricerca** si aggiornano i conteggi degli stati distinti scoperti, dei nodi espansi e degli stati in attesa di esame. Lo spazio completo può essere molto grande, quindi la vista riceve un riepilogo.
- **Durante la simulazione** i totali della ricerca restano fermi. La vista mostra lo stato attuale e, per ogni azione consentita, la posizione e il carico che ne risulterebbero. Evidenzia l'azione successiva del piano e distingue le alternative che il robot avrebbe potuto scegliere. Alla fine mostra l'esito della missione.

Per esempio, nella cella del vortex lo stato prima della raccolta ha carico 0/16 e un oggetto a terra. Dopo la raccolta la posizione è identica, il carico sale a 5/16 e l'oggetto scompare dal campo. Tornando indietro di un passo si ripristinano tutti e tre i valori.

## Risultati della missione

Quando il robot completa l'ultima consegna, la vista mostra il numero di oggetti consegnati, il carico finale e le azioni eseguite. Per il [caso del vortex](../README.md#quanto-costa-un-piano), dopo la raccolta si leggono **Azioni 2/4** e **Carico 5/16**. Alla fine si leggono **Azioni 4/4**, **Carico 0/16** e **Consegnati 1/1**.

La vista presenta subito il risultato dell'algoritmo scelto. **Confronta** chiede a Prolog di eseguire le configurazioni mancanti sulla stessa situazione di partenza. In questo modo chi ha scelto A\* può vedere la propria soluzione anche quando BFS richiede molto tempo.

| Configurazione | Distanza usata per la ricerca |
| --- | --- |
| BFS | Nessuna stima |
| A\* · Manhattan | Distanza calcolata dalle sole coordinate |
| A\* · Distanze reali | Percorsi minimi che rispettano le celle bloccate |

Per ogni riga la vista mostra azioni, nodi espansi e tempo di ricerca. La finestra [Confronta](confronto.py) usa una sola tabella. Il confronto mette in pausa la riproduzione e conserva il passo selezionato. Il tempo di precalcolo delle distanze è indicato separatamente. Le [definizioni delle misure](../engine/README.md#misure-del-confronto) sono comuni alle tre configurazioni.

**Inizio** e **Riprendi** riproducono il piano attivo. **Genera campo** crea una nuova configurazione. Se cambiano rete, oggetti o dimensioni, la vista scarta i risultati della mappa precedente.

### Casi limite

- Con zero oggetti la missione è già conclusa. La vista mostra zero azioni e zero espansioni, senza calcolare riduzioni percentuali rispetto a zero.
- Se Prolog raggiunge un limite di risorse, la vista indica il limite raggiunto e conserva le altre soluzioni dello stesso campo.
- Se Prolog restituisce `tempo_scaduto`, la tabella mostra **Tempo scaduto**. Le altre ricerche possono proseguire. Il [limite configurato](../config.yaml) riguarda solo l’esplorazione e lascia liberi i tempi di riproduzione.
- Se i costi dei piani validi differiscono, la vista segnala la discrepanza. Percorsi diversi con la stessa lunghezza sono ammessi.
