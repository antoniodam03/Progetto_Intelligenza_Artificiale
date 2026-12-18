:- module(euristica, [prepara/3, stima/4]).
:- use_module(library(assoc)).
:- use_module(azioni).
:- use_module(mappa, [distanze/3]).
:- use_module(ricerca, [limiti/1]).

prepara(_,manhattan,manhattan).
prepara(S,reale,reale(Tabelle)) :-
    limiti(L),
    findall(P,(member(oggetto(_,T,_,O,_),S.oggetti),
               memberchk(T-B,S.cesti), (P=O ; P=B)),Fonti),
    sort(Fonti,Uniche), length(Uniche,N),
    Max=L.massimo_distanze,
    ( N*S.righe*S.colonne > Max -> throw(limite_distanze(Max)) ; true ),
    empty_assoc(Vuota), foldl(tabella(S),Uniche,Vuota,Tabelle).

tabella(S,P,T0,T) :-
    distanze(S,P,D), put_assoc(P,T0,D,T).

% Grafo non orientato: la destinazione è sempre un oggetto o un cesto.
distanza(manhattan,pos(I,J),pos(X,Y),D) :- D is abs(I-X)+abs(J-Y).
distanza(reale(T),P,Q,D) :- get_assoc(Q,T,M), get_assoc(P,M,D).

stima(S,Metodo,stato(P,Terra,Bordo,_),H) :-
    maplist(tragitto(S,Metodo,P,terra),Terra,TipiT,DT),
    maplist(tragitto(S,Metodo,P,bordo),Bordo,TipiB,DB),
    append(DT,DB,Tratti), max_list([0|Tratti],M),
    append(TipiT,TipiB,Tipi), msort(Tipi,Ordinati), clumped(Ordinati,Gruppi),
    maplist(depositi,Gruppi,Minimi), sum_list(Minimi,D),
    length(Terra,N), H is M+N+D.

tragitto(S,Metodo,P,Dove,Id,T,D) :-
    nth1(Id,S.oggetti,oggetto(Id,T,_,O,_)),
    memberchk(T-B,S.cesti),
    ( Dove==terra ->
        distanza(Metodo,P,O,D1), distanza(Metodo,O,B,D2), D is D1+D2
    ; distanza(Metodo,P,B,D) ).

depositi(T-N,D) :-
    capacita(K), ingombro(T,Peso), Max is K//Peso,
    D is (N+Max-1)//Max.
