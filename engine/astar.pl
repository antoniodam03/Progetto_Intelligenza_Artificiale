:- module(astar, [astar/5]).
:- use_module(library(assoc)).
:- use_module(library(heaps)).
:- use_module(azioni).
:- use_module(ricerca).
:- use_module(euristica).

% Con reale includiamo la preparazione nelle misure, fuori dal timer.
astar(S,I,reale,Esito,Misure) :- !,
    controlla_inizio(S,I),
    statistics(walltime,[Inizio,_]),
    catch(prepara(S,reale,T), limite_distanze(Max), T=limite_distanze(Max)),
    statistics(walltime,[Fine,_]),
    Tempo is Fine-Inizio,
    ( T=limite_distanze(_) ->
        Esito=T,
        Misure=misure{espansi:0,distinti:0,pendenti:0,ricerca_ms:0,precalcolo_ms:Tempo}
    ; esegui(S,I,avvia(S,I,T),Esito,M),
      Misure=M.put(precalcolo_ms,Tempo) ).
astar(S,I,Metodo,Esito,Misure) :-
    ( Metodo==manhattan -> true ; Metodo=reale(_) ),
    esegui(S,I,avvia(S,I,Metodo),Esito,Misure).

avvia(S,I,M,C,R) :-
    stima(S,M,I,H),
    empty_assoc(V0), put_assoc(I,V0,nodo(0,inizio,nessuna,aperto),V),
    singleton_heap(Q,H-0,I-0),
    visita(Q,V,1,S,M,C,R).

visita(Q,V,Seq,S,M,C,R) :-
    ( get_from_heap(Q,_,X-G,Q1) ->
        get_assoc(X,V,nodo(Best,Padre,Azione,Stato)),
        ( (G =\= Best ; Stato==chiuso) -> visita(Q1,V,Seq,S,M,C,R)
        ; estratto(C),
          ( obiettivo(X) -> piano(X,V,R)
          ; espanso(C),
            put_assoc(X,V,nodo(G,Padre,Azione,chiuso),V1),
            findall(A-Y,passo(S,X,A,Y),Figli), G1 is G+1,
            foldl(inserisci(S,M,C,X,G1),Figli,coda(Q1,V1,Seq),coda(Q2,V2,Seq2)),
            visita(Q2,V2,Seq2,S,M,C,R) ) )
    ; R=senza_soluzione ).

% La sequenza risolve i pareggi. Le voci superate si scartano all'estrazione.
inserisci(S,M,C,X,G,A-Y,coda(Q,V,N),Out) :-
    ( get_assoc(Y,V,nodo(Precedente,_,_,Stato)) ->
        ( G >= Precedente -> Out=coda(Q,V,N)
        ; ( Stato==chiuso -> riaperto(C) ; true ),
          accoda(S,M,X,G,A,Y,Q,V,N,Out) )
    ; scoperto(C), accoda(S,M,X,G,A,Y,Q,V,N,Out) ).

accoda(S,M,X,G,A,Y,Q,V,N,coda(Q1,V1,N1)) :-
    stima(S,M,Y,H), F is G+H,
    add_to_heap(Q,F-N,Y-G,Q1), N1 is N+1,
    put_assoc(Y,V,nodo(G,X,A,aperto),V1).
