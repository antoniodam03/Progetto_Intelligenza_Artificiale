# Robot raccoglitore · Guida per la dimostrazione

## Una prova di tre minuti

1. **Prepara il campo.** Collega il T7 e apri [Avvia.command](../Avvia.command). Scegli 5 righe, 7 colonne e 3 oggetti. Premi **Genera campo**, poi seleziona la rete da tennis. Con soli tre oggetti la ricerca è adatta a una dimostrazione breve.
2. **Spiega una decisione.** Clicca su un oggetto. Prolog sceglie la prima proprietà comune a tutti gli esempi della sua classe e assente nelle altre. Per mostrare il vortex anche quando manca sul campo, clicca il suo nome nella legenda. Il pannello indica `forma=allungata` e il cesto (1, 4).
3. **Mostra il cambio di stato.** Scegli BFS, premi **Avvia**, poi **Pausa**. Attiva **Spazio degli stati**. Con **Avanti** e **Indietro** attraversa una raccolta. La posizione resta uguale, l’ID passa da terra a bordo e il carico cambia. La freccia indica la prossima azione del piano. Le altre sono alternative legali.
4. **Confronta.** Premi **Confronta** senza rigenerare il campo. Leggi il costo, poi le espansioni e i tempi. Per A* con distanze reali somma ricerca e precalcolo. Se il piano era in pausa, chiudi la tabella e premi **Riprendi**.
5. **Concludi.** Nell’ultimo stato non rimane nulla né sul campo né a bordo. La somma dei contatori dei sette cesti coincide con il numero iniziale di oggetti.

La generazione è casuale. Per mostrare i risultati dei casi fissi consulta la tabella nella [verifica finale](verifica_finale.md).

## Domande da preparare

**Perché serve lo stato completo?** La stessa cella può essere visitata prima e dopo una raccolta. Usare soltanto la posizione eliminerebbe soluzioni valide. L’ordine crescente degli ID permette di confrontare carichi equivalenti.

**Che cosa minimizziamo?** Ogni spostamento, raccolta o deposito costa uno. Depositare tutti gli oggetti compatibili nello stesso cesto costa una sola azione. BFS visita gli stati per numero crescente di azioni. La prima soluzione estratta è quindi minima.

**Come funziona A*?** Ordina gli stati per `g + h`. Il valore g conta le azioni già svolte. La stima `h = M + |T| + D` somma tre limiti inferiori su categorie diverse di azioni.

- M è il più lungo tra i tragitti ancora necessari per un singolo oggetto, passando dall’oggetto se è a terra e terminando al suo cesto. Usare il massimo evita di sommare tratti condivisi.
- |T| conta le raccolte ancora necessarie.
- D conta i depositi minimi per tipo. Con due palloni da basket da 10 unità e capacità 16 servono almeno due depositi, anche se il primo pallone è già a bordo.

La distanza Manhattan ignora le reti. Il precalcolo usa una visita in ampiezza della griglia e considera le celle bloccate. Entrambe le stime restano ottimistiche. A* conserva il costo migliore e può riaprire uno stato. La visita geometrica non è un terzo pianificatore.

**Quanto vale il 14/14?** Si esclude un esempio, si riapprende sui 13 restanti e si ripete per ogni riga. Sono dati sintetici con proprietà distintive. Il risultato dipende anche dall’ordine degli attributi e non dimostra accuratezza su immagini reali.

**Che cosa significa timeout?** La ricerca ha esaurito il tempo concesso. Non stabilisce se esista una soluzione. Solo l’esaurimento della coda senza un piano giustifica tale conclusione.
