:- module(bfs, [bfs/4]).
:- use_module(library(assoc)).
:- use_module(azioni).
:- use_module(ricerca).

bfs(S,I,Esito,Misure) :-
    esegui(S,I,avvia(S,I),Esito,Misure).

avvia(S,I,C,R) :-
    empty_assoc(V0), put_assoc(I,V0,nodo(0,inizio,nessuna,aperto),V),
    visita([I|Fine],Fine,S,V,C,R).

% FIFO con lista differenza. Ogni stato entra in coda una volta sola.
visita(Q,Fine,_,_,_,senza_soluzione) :- Q==Fine, !.
visita([X|Q],Fine,S,V,C,R) :-
    estratto(C),
    ( obiettivo(X) -> piano(X,V,R)
    ; espanso(C),
      get_assoc(X,V,nodo(G,_,_,_)), G1 is G+1,
      findall(A-Y,passo(S,X,A,Y),Figli),
      inserisci(Figli,X,G1,V,V1,Fine,Fine1,C),
      visita(Q,Fine1,S,V1,C,R)
    ).

inserisci([],_,_,V,V,F,F,_).
inserisci([A-Y|Ys],X,G,V0,V,F0,F,C) :-
    ( get_assoc(Y,V0,_) -> V1=V0, F1=F0
    ; scoperto(C),
      put_assoc(Y,V0,nodo(G,X,A,aperto),V1),
      F0=[Y|F1] ),
    inserisci(Ys,X,G,V1,V,F1,F,C).
