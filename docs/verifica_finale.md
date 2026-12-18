# Fase 8 · Verifica funzionale

18 dicembre 2026 · SWI-Prolog 10.0.2, Python 3.14 e Tk 9.1 su macOS. Questa verifica riguarda la versione provata con il [file di configurazione](../config.yaml) del progetto. Le osservazioni della revisione indipendente sono distinte dai risultati dei test.

## Riscontro con la proposta

| [Proposta originale](../main.pdf), pagina 1 | Comportamento verificato |
| --- | --- |
| §1.1 Ambiente e obiettivo | Campo rettangolare completamente visibile. Prolog pianifica prima della riproduzione. Capacità 16. Il costo comprende movimenti, raccolte e depositi. |
| §1.2 Stato e azioni | Scenario fisso e stato dinamico separati. La ricerca passa gli stati come termini Prolog. Le statistiche di avanzamento usano code locali alla richiesta. Si controllano raggiungibilità, consegne e carico. |
| §1.2 Oggetti | Il dataset contiene sette tipi sportivi. Le reti costituiscono gli ostacoli. Le casacche citate a titolo di esempio non sono presenti. Il generatore estrae solo esempi noti. Un dato incoerente viene rifiutato, mentre la proposta suggeriva di ignorare gli oggetti sconosciuti. |
| §1.3 Algoritmi | La scelta concordata comprende BFS e A* in file separati. IDDFS e IDA* della proposta non sono implementati. Le due distanze di A* producono tre configurazioni di confronto complessive. |
| §1.3 Valutazione | L’euristica usa M, raccolte residue e depositi minimi. La tabella riporta costo, espansioni e millisecondi di ricerca e precalcolo. Il pannello riporta anche stati distinti e pendenti. |

Presentare esplicitamente le variazioni di ambito. Il riscontro documenta le scelte del progetto e non certifica l’approvazione del docente.

## Risultati ripetibili

La suite Prolog ha superato 75 casi. Include 14 esclusioni singole e 21 ricerche con verifica di ogni transizione. I 13 test Python verificano anche comunicazione, timeout, limiti, lettore lento, interruzione, recupero e risposte malformate. La prova desktop ha completato la consegna di tre oggetti con costo 24 per tutti i metodi, carico finale zero e inventario vuoto.

| Campo fisso 5 × 7 | Costo comune | Espansi BFS | A* Manhattan | A* reale |
| --- | ---: | ---: | ---: | ---: |
| Vuoto | 0 | 0 | 0 | 0 |
| Vortex | 4 | 34 | 4 | 4 |
| Tre oggetti | 18 | 773 | 132 | 132 |
| Tennis, tre | 24 | 738 | 238 | 198 |
| Pallavolo, tre | 21 | 774 | 173 | 167 |
| Tennis, cinque | 43 | 5.580 | 2.520 | 2.226 |
| Sette oggetti | 43 | 59.784 | 40.047 | 40.047 |

Per isolare l’effetto della rete confrontare le due righe con rete e tre oggetti. Il caso libero ha una diversa posizione iniziale del robot e del basket.

**Meno espansioni possono richiedere più tempo.** In una singola esecuzione locale del caso a sette oggetti BFS ha richiesto 1.402 ms, A* Manhattan 1.710 ms e A* reale 1.783 ms più 3 ms di precalcolo. Il calcolo della stima e la gestione della coda hanno un costo. I tempi dipendono dalla macchina e dal carico di lavoro. Una singola prova non determina una classifica generale.

## Prove supplementari

Con il client Python si sono confrontate le tre ricerche su ciascuno dei seguenti campi. I costi coincidono all’interno di ogni prova. Le disposizioni casuali cambiano alla rigenerazione.

| Dimensioni | Oggetti | Rete | Costo osservato |
| --- | ---: | --- | ---: |
| 3 × 3 | 0 | Assente | 0 |
| 5 × 5 | 3 | Pallavolo | 23 |
| 20 × 5 | 3 | Tennis | 25 |
| 5 × 20 | 3 | Pallavolo | 44 |
| 30 × 30 | 1 | Tennis | 62 |

I limiti di 900 celle, 100.000 stati e 100.000 voci di distanza sono soglie sperimentali. Non garantiscono una memoria massima in byte. Il limite di 15 secondi si applica alla singola ricerca. Sono esclusi preparazione delle distanze, verifica, trasferimento e riproduzione.

## Ripetere le verifiche

Per ripetere i test automatici, ricopia prima la cartella `tests` da `Archivio_agenti_Progetto_IA` sulla Scrivania nella radice del progetto. Per la normale dimostrazione questa operazione è superflua.

Dalla radice del progetto, con i valori YAML distribuiti e il disco T7 montato, eseguire i comandi seguenti. L’ultimo apre e chiude una finestra.

```sh
export PATH="/Volumes/T7/Applicazioni/SWI-Prolog.app/Contents/MacOS:$PATH"
swipl -q -f none -s tests/test_engine.pl -g run_tests -t halt
/opt/homebrew/bin/python3.14 -B -m unittest discover -s tests -v
/opt/homebrew/bin/python3.14 -B -m tests.prova_finestra
```

## Correzioni dopo la revisione Goldfish

- Il client verifica i campi ammessi per ciascun risultato. La finestra decide come mostrarlo usando l’operazione della richiesta originale. Un piano con un campo aggiuntivo ambiguo viene rifiutato.
- Prima di sostituire lo scenario, il client verifica anche origine, ingombro e quattro proprietà di ciascun oggetto. I test delle risposte verificano la conservazione di revisione, campo e piano e il riavvio successivo.
- La seconda apertura di **Confronta** mette in pausa anche con tutti i risultati già disponibili. Nella nuova prova desktop il passo è rimasto fermo a velocità 4× per 400 ms. Alla ripresa sono stati consegnati tutti e tre gli oggetti. Le tre ricerche hanno trovato un costo di 22 sul nuovo campo casuale.

Dopo le correzioni sono passati 75 casi Prolog, 13 test Python e la prova desktop separata.
