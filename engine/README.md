# Motore Prolog

## Dataset degli oggetti

Il file [dataset.pl](dataset.pl) contiene solo dati. I fatti `attributo/2` elencano i valori ammessi. Ogni fatto `esempio/2` associa una classe a quattro caratteristiche osservabili. I 14 esempi sono sintetici, due per ciascuna categoria.

| Attributo | Cosa descrive |
| --- | --- |
| `taglia` | La dimensione indicativa dell'oggetto nella simulazione. L'ingombro nel carico dipende dalla categoria riconosciuta. |
| `forma` | Sferica per i palloni, circolare per cinesino e cerchio visti dall'alto, allungata per il vortex. |
| `foro` | L'apertura centrale visibile. Il cinesino ha un foro piccolo, il cerchio uno grande. Le valvole dei palloni sono escluse. |
| `superficie` | Il disegno o la finitura esterna. Nel modello, calcio, basket e pallavolo hanno rispettivamente poligoni, scanalature e fasce. |

Dalla cartella principale del progetto, avviare `swipl` e caricare il file con `[engine/dataset].`. La prima interrogazione cerca l'oggetto con le caratteristiche indicate.

```prolog
?- esempio(Classe, [taglia=grande, forma=sferica, foro=assente, superficie=a_fasce]).
Classe = pallavolo.
```

La seconda lascia libero il valore del foro. Premendo il tasto `;` dopo la prima risposta si ottiene anche la seconda.

```prolog
?- esempio(Classe, [taglia=media, forma=circolare, foro=Foro, superficie=liscia]).
Classe = cinesino, Foro = piccolo ;
Classe = cerchio, Foro = grande.
```

Queste due interrogazioni servono a ispezionare i fatti del dataset. Per riconoscere oggetti con combinazioni nuove di proprietà, il progetto prevede di ricavare regole dagli esempi.

## Induzione di regole

Il riferimento è *Apprendimento Automatico*, slide 12–16 del prof. Aldo Franco Dragoni. Per ogni categoria cerchiamo una condizione vera per tutti gli esempi di quella categoria e falsa per tutti gli altri. Usiamo il caso più semplice del metodo delle slide 17–22, con una sola condizione per categoria. Sul dataset attuale è sufficiente.

### Come ricavare una regola

Per il basket ci sono due esempi positivi e dodici negativi. La forma sferica compare anche nei palloni da calcio, quindi da sola non basta. La superficie scanalata compare in entrambi gli esempi di basket e in nessun altro.

Dopo aver caricato il dataset, questa interrogazione trova la condizione senza suggerire a Prolog quale attributo scegliere. La prima verifica richiede la presenza della proprietà in tutti gli esempi positivi. La seconda esclude le proprietà presenti in altre categorie.

```prolog
?- findall(A=V,
           (attributo(A, Valori), member(V, Valori),
            forall(esempio(basket, X), memberchk(A=V, X)),
            \+ (esempio(Altra, Y), Altra \== basket, memberchk(A=V, Y))),
           Regole).
Regole = [superficie=scanalata].
```

Il modulo [classificatore.pl](classificatore.pl) ripete il procedimento per ogni categoria presente. La tabella mostra il risultato sui dati attuali e serve per controllare l'apprendimento.

| Proprietà individuata | Categoria |
| --- | --- |
| `superficie=a_poligoni` | `calcio` |
| `superficie=scanalata` | `basket` |
| `superficie=a_fasce` | `pallavolo` |
| `superficie=in_feltro` | `tennis` |
| `foro=piccolo` | `cinesino` |
| `foro=grande` | `cerchio` |
| `forma=allungata` | `vortex` |

### Uso nel robot e limiti

1. Prima della pianificazione, Prolog ricava le regole dal dataset e le conserva per tutta la ricerca.
2. Per ogni oggetto, il classificatore riceve solo le proprietà. Se una sola classe corrisponde, il motore usa quella classe per determinare contenitore e ingombro. Se nessuna classe corrisponde o ne corrispondono più di una, il generatore deve segnalare l’incoerenza e interrompere la creazione del campo.
3. La taglia resta nel dataset. Per esempio, un pallone piccolo a poligoni non compare nei 14 esempi, ma la regola del calcio lo riconosce perché la taglia non è decisiva.

**Verifica del modulo.** Nei test automatici con SWI-Prolog abbiamo escluso un esempio per volta, ricavato le regole sugli altri 13 e classificato quello escluso. Tutti e 14 i casi hanno dato la classe attesa. I dati sono sintetici e ogni classe ha una caratteristica esclusiva. Il risultato vale per questo insieme di esempi.

**Quando servono più condizioni.** La slide 1 di *IA10-Apprendimento2* mostra un esempio in cui conta la combinazione di due attributi. Se in futuro una classe non ha più una proprietà distintiva, il primo passo sarà provare due condizioni insieme, come nella slide 14 della prima dispensa. Per esempio, se anche un altro oggetto avesse un foro piccolo, si potrebbe verificare se `forma=circolare` e `foro=piccolo` insieme distinguono ancora il cinesino.

### Prova del classificatore

Per leggere le regole, dalla radice del progetto avvia `swipl` e inserisci le due interrogazioni.

```prolog
?- [engine/dataset, engine/classificatore].
?- findall(esempio(C,P), esempio(C,P), Esempi),
   impara(Esempi, Regole).
```

`impara/2` restituisce una lista di termini `regola(Classe, Attributo=Valore)`. Se una classe non ha una proprietà distintiva segnala `error(nessuna_regola(Classe), _)`. `classifica(Regole, Proprieta, Classi)` restituisce le classi distinte in ordine alfabetico. Le proprietà devono includere una volta ciascuno dei quattro attributi con un valore ammesso.

## Moduli del motore

| File | Compito |
| --- | --- |
| `main.pl` | Coordina la generazione del campo, richiama il modulo di ricerca scelto, misura il tempo e restituisce i risultati alla vista. |
| `mappa.pl` | Valida le dimensioni, calcola le posizioni fisse e le celle bloccate dalla rete, verifica la raggiungibilità, distribuisce gli oggetti e costruisce lo stato iniziale. |
| `classificatore.pl` | Ricava le regole dagli esempi e le applica alle proprietà osservate per riconoscere la categoria. |
| `azioni.pl` | Definisce i movimenti cardinali, la raccolta entro la capacità e il deposito di tutti gli oggetti compatibili. Verifica l'obiettivo. |
| `bfs.pl` | Implementa la ricerca in ampiezza con una coda FIFO e un insieme degli stati visitati. |
| `astar.pl` | Implementa A\* con una coda ordinata per `g + h` e conserva il miglior costo noto per ciascuno stato. |
| `euristica.pl` | Fornisce ad A\* la stima del costo restante usando la distanza di Manhattan o le distanze effettive precalcolate sulla griglia. |

`bfs.pl` e `astar.pl` usano le stesse azioni e lo stesso test dell'obiettivo definiti in `azioni.pl`. Ciascun modulo restituisce a `main.pl` il piano e il numero di nodi espansi nello stesso formato. Solo `astar.pl` usa `euristica.pl`.

## Generazione del campo

La richiesta specifica il numero di righe R, il numero di colonne C e, facoltativamente, il totale Q di oggetti. La capacità K del robot è un parametro del motore distinto da Q. La generazione avviene una sola volta per campo, prima della ricerca.

### Prova della mappa

Dalla radice del progetto apri SWI-Prolog ed esegui le due interrogazioni.

```prolog
?- [engine/dataset, engine/classificatore, engine/mappa].
?- findall(esempio(C,P), esempio(C,P), Esempi),
   impara(Esempi, Regole),
   genera(20, 5, 3, Regole, Campo),
   cambia_rete(Campo, pallavolo, Nuovo),
   stato_iniziale(Nuovo, Stato),
   writeln(Nuovo.bloccate).
```

I pali occupano `pos(10,2)` e `pos(10,4)`. La partenza è `pos(11,3)`. La matrice è rappresentata dalle dimensioni e dalle coordinate, senza memorizzare le celle vuote. Il limite `ricerca.massimo_celle` viene letto da YAML prima di creare il campo.

- `genera/5` accetta `omessa` oppure un intero. Lo scenario conserva gli oggetti in ordine di ID nel formato `oggetto(Id, Tipo, Origine, Posizione, Proprieta)`.
- `campo_fisso(R,C,Elementi,Regole,S)` accetta una lista di `elemento(Tipo,Posizione,Proprieta)` per prove ripetibili senza estrazioni casuali.
- `cambia_rete/3` accetta `nessuna`, `tennis` e `pallavolo`. Riserva le origini ancora valide e ricolloca gli altri oggetti in ordine di ID nella prima cella libera per riga e colonna. Se manca spazio solleva `error(quantita_non_valida(Q,Max),mappa)` lasciando intatto lo scenario iniziale.
- `vicina/4` enumera i movimenti consentiti. `distanze(Scenario,Da,D)` visita le celle in ampiezza e permette di leggere la distanza con `get_assoc(pos(R,C),D,Passi)`. Questa visita considera solo le posizioni. Le decisioni di raccolta e deposito saranno gestite dal pianificatore.

### Posizioni proposte

Le coordinate sono coppie (riga, colonna) a partire da (1, 1) in alto a sinistra. Si propone R ≥ 3 e C ≥ 3. Gli indici centrali sono `Rc = (R + 1) // 2` e `Cc = (C + 1) // 2`, con divisione intera. In caso di parità si privilegiano la riga superiore e la colonna di sinistra.

| Tipo Prolog | Esempio di proprietà distintive | Posizione del contenitore |
| --- | --- | --- |
| `calcio` | Sfera grande con pannelli cuciti o incollati | (1, 1) |
| `basket` | Sfera grande con superficie granulosa e scanalature | (1, C) |
| `tennis` | Sfera piccola rivestita di feltro | (R, 1) |
| `cinesino` | Disco basso, conico e forato al centro | (R, C) |
| `vortex` | Corpo ovale con coda e alette | (1, Cc) |
| `cerchio` | Anello sottile con ampia apertura centrale | (R, Cc) |
| `pallavolo` | Sfera con pannelli curvi a fasce, senza scanalature profonde | (Rc, C) |

Senza rete il robot parte in (Rc, Cc). Il carico iniziale è sempre vuoto. Le otto celle della partenza e dei contenitori sono distinte e riservate alla generazione. Durante il movimento il robot può attraversare le celle dei contenitori e degli oggetti.

### Rete e movimento

Il campo contiene `nessuna` oppure `rete(Tipo, PaloA, PaloB)`. I pali sono distinti e allineati sulla stessa riga o colonna, con almeno una cella fra loro. La rete è un elemento statico della mappa. Il pallone da pallavolo è un oggetto raccoglibile indipendente dalla rete.

| Tipo di rete | Insieme B delle celle bloccate |
| --- | --- |
| Nessuna | Insieme vuoto |
| `tennis` | Intero segmento di celle contigue fra i due pali, estremi inclusi |
| `pallavolo` | Soltanto i due pali. Le celle intermedie restano disponibili per movimento e raccolta. |

La rete segue la linea di centrocampo parallela al lato corto. Tennis e pallavolo condividono l'orientamento, i pali e la partenza. Per i campi quadrati si adotta la verticale come convenzione.

| Dimensioni | Orientamento | Cella del primo palo | Cella del secondo palo | Partenza del robot |
| --- | --- | --- | --- | --- |
| C ≥ R | Verticale | (2, Cc) | (R − 1, Cc) | (Rc, Cc + 1) |
| R > C | Orizzontale | (Rc, 2) | (Rc, C − 1) | (Rc + 1, Cc) |

Con lato lungo pari la linea geometrica cade sul confine fra le due colonne o righe centrali. Per le collisioni si assegnano le celle alla sua sinistra o immediatamente sopra. La linea rimane al centro esatto del campo. Il robot parte dalla cella adiacente sul lato opposto, così la rete bassa non blocca la partenza.

Per avere un passaggio oltre ciascun palo e almeno una cella tra i pali serve `min(R, C) ≥ 5`. Il tennis blocca `min(R, C) − 2` celle, la pallavolo due. Su campi più piccoli è disponibile solo il campo libero.

Una mossa è valida se la destinazione è adiacente in una direzione cardinale, entro i bordi e fuori da B. La generazione, le azioni e il calcolo delle distanze usano questa stessa regola. Una visita in ampiezza dalla partenza verifica che tutti i contenitori e gli oggetti siano raggiungibili.

### Distribuzione proposta

1. Verificare che R e C siano interi di almeno 3. Calcolare B e controllare che non contenga partenza o contenitori.
2. Escludere dalla distribuzione la partenza, i sette contenitori e le celle bloccate. Con le disposizioni proposte tutte le altre celle sono raggiungibili e il massimo di oggetti è `F = R × C − 8 − |B|`.
3. Se Q è assente, usare `min(7, F)`. Se è presente, accettare solo interi da 0 a F. Con Q = 0 lo stato iniziale soddisfa già l'obiettivo. Se Q supera F, indicare il massimo e lasciare all'utente la correzione.
4. Estrarre Q celle casuali senza ripetizioni. Con meno di sette oggetti estrarre altrettanti tipi distinti a caso. Da sette in poi includere una volta ogni tipo e scegliere a caso, con ripetizione, i tipi aggiuntivi. Mescolare i tipi prima di associarli alle celle.
5. Per ogni tipo scelto, estrarre dal dataset un esempio della classe corrispondente. Assegnare all'esemplare un identificativo unico e la lista di caratteristiche. Il classificatore usa soltanto le caratteristiche. Verificare che ogni oggetto generato sia classificabile in un solo tipo e abbia un contenitore.
6. Conservare le coordinate e le proprietà generate insieme allo stato iniziale. Cambiare algoritmo, euristica o passo di riproduzione riutilizza questi dati senza ulteriori estrazioni.

Quando si modifica la rete, ripartire dalla distribuzione originale e spostare soltanto gli esemplari che cadrebbero in B o sulla nuova partenza. Conservare quantità, identità e tipo. Se manca spazio, mantenere lo scenario precedente. Alla rimozione della rete ripristinare la disposizione e la partenza originali. Dopo ogni modifica valida invalidare piano, statistiche e distanze precalcolate.

## Stato e regole

Per entrambe le ricerche usiamo la stessa rappresentazione Prolog.

```prolog
stato(pos(Riga, Colonna), A_Terra, A_Bordo, Consegnati)
```

Le due liste di oggetti contengono identificativi univoci in ordine crescente. La lista dei contatori contiene coppie `Tipo-Quantita` ordinate per tipo. Un contatore assente vale zero. Le posizioni iniziali degli oggetti, le proprietà, gli ingombri, i contenitori e la rete restano fissi nello scenario. Il carico occupato si ricava dagli identificativi a bordo.

Nel [caso del vortex](../README.md#quanto-costa-un-piano), l'oggetto ha identificativo `1`. I cinque stati attraversati dal robot sono i seguenti.

```prolog
stato(pos(3, 4), [1], [],  [])          % partenza
stato(pos(2, 4), [1], [],  [])          % nord
stato(pos(2, 4), [],  [1], [])          % raccogli
stato(pos(1, 4), [],  [1], [])          % nord
stato(pos(1, 4), [],  [],  [vortex-1])  % deposita
```

Prima e dopo la raccolta il robot si trova nella stessa cella, ma ha azioni disponibili diverse. Per riconoscere uno stato già incontrato occorre confrontare l'intero termine `stato/4`. Ordinare gli identificativi evita di distinguere due carichi identici solo perché gli oggetti sono stati raccolti in ordine diverso.

Ogni oggetto generato deve avere una sola classe coerente con il tipo estratto. Il piano termina quando tutti gli oggetti da consegnare sono stati rimossi dalla griglia e il carico è vuoto.

### Interrogare lo spazio degli stati

Dalla radice del progetto apri SWI-Prolog. Con questa interrogazione puoi scegliere una delle azioni disponibili dopo la prima mossa a nord.

```prolog
?- [engine/dataset, engine/classificatore, engine/mappa, engine/azioni].
?- findall(esempio(C,P), esempio(C,P), Esempi),
   impara(Esempi, Regole),
   once(esempio(vortex, Proprieta)),
   campo_fisso(5,7,[elemento(vortex,pos(2,4),Proprieta)],Regole,S),
   stato_iniziale(S, Inizio),
   passo(S, Inizio, nord, Prima),
   findall(A, passo(S, Prima, A, _), Azioni),
   passo(S, Prima, raccogli, Dopo),
   carico(S, Dopo, Usato), capacita(K), Libero is K-Usato.
```

Le azioni sono `[nord,sud,est,ovest,raccogli]`. Scegliendo la raccolta il carico passa a 5 e restano 11 unità libere. Il predicato `passo/4` richiede uno stato valido. Per convalidare uno stato esterno prima di espanderlo, `stato_valido/2` controlla posizione, ID, contatori e capacità. Per gli stati generati dalle regole basta `obiettivo/1` per verificare la fine della missione.

### Azioni e costo del piano

Il costo iniziale è zero. Ogni azione valida produce un nuovo stato e aggiunge 1 al costo del percorso. A parità di obiettivo, il piano migliore è quello con meno azioni.

| Azione | Quando è possibile | Effetto |
| --- | --- | --- |
| `nord`, `sud`, `est`, `ovest` | La cella di arrivo è dentro il campo e attraversabile. | Cambia solo la posizione, di una cella. |
| `raccogli` | Nella cella c'è un oggetto riconosciuto che entra nel carico. | Sposta quell'oggetto da terra a bordo. |
| `deposita` | Nella cella c'è un contenitore compatibile con almeno un oggetto a bordo. | Scarica tutti gli oggetti compatibili in una sola azione e aggiorna il contatore. |

Raccolta e deposito sono facoltativi quando disponibili. Il pianificatore può scegliere di proseguire anche se il robot ha spazio per raccogliere. Ogni oggetto riconosciuto deve comunque essere consegnato per completare il piano.

Il costo accumulato `g(n)` appartiene al percorso. Due percorsi possono raggiungere lo stesso stato con costi diversi. Le alternative esaminate durante la ricerca non aggiungono azioni al piano scelto.

### Carico misto

Il motore usa una capacità condivisa di **K = 16 unità**. Gli ingombri sono valori convenzionali del modello. Il massimo per tipo vale quando il robot trasporta solo quella categoria.

| Tipo | Ingombro per oggetto | Massimo a bordo |
| --- | ---: | ---: |
| `calcio` | 5 | 3 |
| `basket` | 10 | 1 |
| `tennis` | 2 | 8 |
| `pallavolo` | 5 | 3 |
| `cinesino` | 2 | 8 |
| `vortex` | 5 | 3 |
| `cerchio` | 4 | 4 |

Il carico occupato è la somma degli ingombri degli oggetti a bordo. La raccolta di un oggetto nella cella del robot richiede `carico + ingombro ≤ K`. Se manca spazio il robot può comunque attraversare la cella. Un deposito scarica tutti e soli gli esemplari del tipo accettato dal contenitore e libera lo spazio corrispondente. Gli altri restano a bordo.

## Ricerca con BFS e A*

Entrambi gli algoritmi pianificano sullo stato completo e usano le stesse azioni. Ogni ricerca parte da zero, con la propria struttura per gli stati visitati. Per ricostruire il piano si memorizzano il predecessore e l'azione che ha prodotto ciascuno stato.

| Aspetto | BFS | A\* |
| --- | --- | --- |
| Prossimo stato da esaminare | Il primo inserito in coda | Quello con `f = g + h` più basso |
| Stato già incontrato | Si marca all'inserimento in coda e si ignorano i duplicati | Si conserva il costo `g` migliore. Se diminuisce, si aggiornano il predecessore e la priorità e si riapre lo stato se necessario. |
| Controllo dell'obiettivo | Quando lo stato esce dalla coda | Quando lo stato esce dalla coda di priorità con il costo aggiornato |

Per A\* ignoriamo le vecchie voci della coda il cui costo supera quello migliore noto. A parità di priorità scegliamo lo stato inserito per primo. Se la coda si esaurisce, la ricerca restituisce l'esito senza soluzione.

Per il confronto contiamo un'espansione quando generiamo i successori di uno stato. Lo stato obiettivo e le voci scartate non contano come espansioni. Misuriamo a parte il tempo di preparazione delle distanze. BFS può richiedere molta memoria su campi con molti oggetti, perciò iniziamo i confronti da scenari piccoli.

### Prova dei pianificatori

Apri SWI-Prolog dalla radice del progetto. La prima interrogazione carica i moduli. La seconda confronta le tre ricerche sullo stesso campo casuale.

```prolog
?- [engine/dataset, engine/classificatore, engine/mappa, engine/bfs,
    engine/astar, engine/ricerca].
?- findall(esempio(C,P), esempio(C,P), E), impara(E,R),
   genera(5,7,3,R,Base), cambia_rete(Base,tennis,S),
   stato_iniziale(S,I),
   bfs(S,I,B,MB), astar(S,I,manhattan,A,MA), astar(S,I,reale,D,MD).
```

Ogni risultato `successo(Azioni)` ha costo pari alla lunghezza della lista. Per riprodurlo usa `verifica_piano(S,I,Azioni,Stati)` nella stessa interrogazione. La verifica include lo stato iniziale e fallisce se il piano è illegale o incompleto.

Il modulo comune [ricerca.pl](ricerca.pl) misura il tempo e ricostruisce il piano. I contatori `espansi`, `distinti` e `pendenti` descrivono il lavoro della singola ricerca. A* con `reale` misura anche `precalcolo_ms` fuori dal tempo `ricerca_ms`. Se passi una tabella già preparata con `prepara/3`, usa solo il campo da cui proviene. In questo caso il precalcolo è esterno alla chiamata.

Le soglie sperimentali in [config.yaml](../config.yaml) sono 100.000 stati distinti e 100.000 voci di distanza. Gli esiti `limite_stati(Max)`, `limite_distanze(Max)` e `tempo_scaduto(Secondi)` interrompono il calcolo senza piano. Solo una coda esaurita produce `senza_soluzione`.

### Misure del confronto

Per ciascuna configurazione si riparte dallo stesso scenario e dallo stesso stato iniziale, con coda e stati visitati vuoti. Si provano le azioni nell'ordine `nord`, `sud`, `est`, `ovest`, `raccogli`, `deposita`. Il criterio di parità resta l'ordine di inserimento. Queste convenzioni permettono di ripetere il confronto anche quando esistono più soluzioni ottime.

| Misura | Come si calcola |
| --- | --- |
| Azioni | Lunghezza del piano restituito, incluse raccolte e consegne. |
| Nodi espansi | Numero di volte in cui si generano successori. Una nuova espansione dello stesso stato conta di nuovo. |
| Stati scoperti | Numero di stati distinti incontrati dalla ricerca, compreso quello iniziale. Una riduzione del costo di uno stato già incontrato non aumenta il conteggio. |
| Ricerca in millisecondi | Tempo trascorso nel motore dalla preparazione della coda alla ricostruzione del piano. Include il calcolo di ogni stima di A\*. Generazione del campo, classificazione, trasferimento alla vista e animazione sono esclusi. |
| Precalcolo in millisecondi | Tempo necessario a preparare le distanze reali per A\*. I nodi delle visite usate per preparare le distanze sono esclusi dai conteggi della ricerca del piano. |

Per confrontare il tempo richiesto dalla prima esecuzione si sommano ricerca e precalcolo. Meno espansioni non garantiscono da sole un tempo totale minore. Se una ricerca supera il tempo massimo o esaurisce le risorse, il suo esito resta distinto da una ricerca che ha esaminato tutte le possibilità senza trovare un piano.

**Caso ripetibile per la schermata finale.** Campo 5 × 7 libero con robot in (3, 4), pallone da basket in (3, 5), cinesino in (2, 5) e cerchio in (2, 6). Con capacità 16 il robot può portare tutti e tre gli oggetti insieme. Il piano di riferimento ha 12 spostamenti, 3 raccolte e 3 depositi. Si verifica il piano riapplicando le azioni allo stato iniziale e controllando che il carico e il campo siano vuoti alla fine.

Con una rete la partenza diventa (3, 5). Per liberarla si sposta il pallone da basket in (3, 3) in entrambe le prove con rete. Il cinesino e il cerchio mantengono le coordinate originali. All'interno di ogni riga le tre ricerche partono dalla stessa configurazione.

| Scenario dell'anteprima | Azioni per ciascun piano | Nodi espansi da BFS | Nodi espansi da A\* Manhattan | Nodi espansi da A\* con distanze reali |
| --- | ---: | ---: | ---: | ---: |
| Campo libero | 18 | 773 | 132 | 132 |
| Rete da tennis | 24 | 738 | 238 | 198 |
| Rete da pallavolo | 21 | 774 | 173 | 167 |

Questi conteggi provengono dal prototipo interattivo. I test del motore Prolog hanno riprodotto gli stessi conteggi. L'anteprima riporta la mediana di cinque misure locali dopo una prova iniziale. I tempi del motore Prolog andranno misurati separatamente. Per isolare l'effetto della rete bassa rispetto a quella alta si confrontano le ultime due righe, dove partenza e oggetti coincidono.

### Dati per la simulazione

Il motore mantiene separati i dati della ricerca e gli stati del piano. Per mostrare l'avanzamento di una ricerca lunga, `main.pl` invia periodicamente un riepilogo con gli stati distinti scoperti, le espansioni effettuate e gli stati ancora da esaminare. Per A\* le vecchie voci sostituite nella coda non fanno aumentare il numero di stati in attesa.

Quando trova la soluzione, Prolog restituisce lo stato iniziale e, per ogni azione, lo stato risultante con carico occupato, spazio residuo e contatori dei contenitori. All'apertura del pannello **Spazio degli stati** la vista può richiedere a Prolog i successori immediati del passo visualizzato. Si usano le stesse regole di `azioni.pl`, senza ripetere la ricerca o modificare le statistiche. Le alternative sono mosse legali, anche se la ricerca aveva già incontrato lo stato risultante.

### Euristica

Solo A\* usa `h(n) = M + |T| + D`. I tre termini contano tipi distinti di azioni. Per calcolare `M` consideriamo ogni oggetto ancora da consegnare. Se è a terra, sommiamo la distanza dal robot all'oggetto e quella dall'oggetto al suo contenitore. Se è già a bordo, basta la distanza dal robot al contenitore. Prendiamo il massimo di queste distanze, oppure zero quando non rimangono oggetti. In questo modo evitiamo di contare più volte i tratti di percorso condivisi.

Ogni oggetto a terra richiede una raccolta, quindi `|T|` conta gli esemplari indipendentemente dal loro ingombro.

Per stimare i depositi `D`, si propone di contare per ogni tipo gli esemplari ancora da consegnare, a terra e a bordo, e dividere per il massimo trasportabile di quel tipo, arrotondando per eccesso. Si sommano i risultati perché ogni deposito serve un solo tipo. Ad esempio, due palloni da basket richiedono almeno due depositi anche se il primo è già a bordo.

Con movimenti cardinali di costo unitario e campo libero, la distanza minima tra due celle coincide con la distanza di Manhattan. In presenza della rete, Manhattan resta un limite inferiore. Le distanze reali precalcolate con una visita in ampiezza considerano le deviazioni imposte da B.

Con il solo vortex, alla partenza servono almeno due movimenti, una raccolta e un deposito. Si ottiene `h = 2 + 1 + 1 = 4`. Dopo la raccolta sono già state eseguite due azioni e restano almeno un movimento e un deposito. A\* calcola quindi `f = 2 + 2 = 4`.

## Casi da verificare

- **Percorso libero**. Su un campo 5 × 7 il robot può percorrere la prima riga da (1, 1) a (1, 7) in sei mosse, attraversando il contenitore del vortex in (1, 4) senza depositare.
- **3 × 3, quantità omessa**. Sul campo libero entra un solo oggetto. Una richiesta di due deve segnalare il massimo di uno.
- **4 × 6, sette oggetti**. La partenza è in (2, 3) e il contenitore della pallavolo in (2, 6). Ogni tipo compare una volta.
- **5 × 7, stessi pali**. Fra (2, 4) e (4, 4) il tennis blocca tre celle, la pallavolo due. Da (3, 5) a (3, 3) servono rispettivamente sei e due movimenti. Manhattan vale due in entrambi i casi.
- **10 × 20 e 20 × 10**. Nel primo campo la rete verticale è fra le colonne 10 e 11, con i pali nelle celle (2, 10) e (9, 10). Trasponendo il campo la rete è orizzontale fra le righe 10 e 11 e i pali occupano (10, 2) e (10, 9).
- **Palloni diversi**. Con una palla da pallavolo e una da basket a bordo, il deposito in (3, 7) su un campo 5 × 7 scarica solo quella da pallavolo.
- **5 × 7, due generazioni**. Le otto posizioni riservate rimangono identiche. Le posizioni degli oggetti possono cambiare.
- **Due oggetti con foro**. Su un campo 5 × 7 cerchio e cinesino hanno entrambi forma circolare. Il classificatore distingue il cerchio (`foro=grande`) dal cinesino (`foro=piccolo`). Con entrambi a bordo, il deposito in (5, 4) scarica solo il cerchio e quello in (5, 7) solo il cinesino.
- **Carico esatto**. Un pallone da basket, un cerchio e una pallina da tennis occupano 16 unità. Il robot può muoversi ma deve depositare prima della prossima raccolta.
- **Spazio insufficiente**. Dopo un pallone da basket e uno da calcio rimane una sola unità. Una pallina da tennis richiederebbe 17 unità totali, quindi la raccolta fallisce senza alterare lo stato.
- **Raccolta facoltativa**. Con il robot in (2, 4) e un vortex a terra nella stessa cella del campo libero 5 × 7, sia `nord` sia `raccogli` costano 1. Nel primo caso il vortex rimane a terra, nel secondo passa a bordo e il robot resta in (2, 4).
- **Deposito selettivo**. Con due palloni da calcio e un cinesino, il deposito in (1, 1) incrementa di due il contatore del calcio e lascia il cinesino a bordo. Il carico passa da 12 a 2 unità e il costo aumenta di 1.
- **Confronto tra strategie**. Sul caso del vortex BFS e A\* devono restituire un piano valido di costo 4. Su un campo senza oggetti devono restituire il piano vuoto, con costo e nodi espansi pari a zero.

## Limite di esplorazione

Prima di ogni ricerca `ricerca.pl` legge `ricerca.tempo_massimo_secondi` da [config.yaml](../config.yaml) nella radice del progetto. Il percorso sarà relativo alla posizione del modulo, così l’avvio da un’altra cartella userà la stessa configurazione. Se il file manca o il valore non è un intero positivo, il motore segnalerà l’errore prima di avviare una ricerca.

Il controllo del tempo sarà comune a `bfs.pl` e `astar.pl`. Ogni esecuzione avrà un nuovo timer, avviato dopo l’eventuale precalcolo delle distanze e prima di preparare la coda. Alla scadenza, il motore fermerà solo la ricerca in corso e restituirà `tempo_scaduto` con il limite applicato. L’esito `senza_soluzione` resta riservato all’esaurimento della coda.

**Prova di integrazione.** Con un limite di un secondo, forzare una ricerca a superarlo e verificare che la successiva abbia di nuovo un secondo intero. I piani già trovati devono restare disponibili per la riproduzione.

## Protocollo locale

[main.pl](main.pl) legge una richiesta JSON per riga in UTF-8. [protocollo.pl](protocollo.pl) converte e verifica campi e stati. Le quattro operazioni sono documentate nel [contratto JSON](../docs/designs/robot_raccolta.md#json-contract-and-classification-evidence-m2-m3). 

Una ricerca viene eseguita in un thread dedicato. Ogni 128 espansioni il motore aggiorna i contatori disponibili. Il thread principale attende il risultato e ogni 100 ms può pubblicare l'ultimo campione. Una ricerca breve può produrre direttamente il risultato. Il motore verifica il piano e allega tutti gli stati prima di inviarlo.
