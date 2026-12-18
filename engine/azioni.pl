:- module(azioni, [passo/4, carico/3, obiettivo/1, capacita/1, ingombro/2,
                   stato_valido/2]).
:- use_module(mappa, [vicina/4, aperta/2]).
:- use_module(library(ordsets)).
:- use_module(library(lists)).
:- use_module(library(apply)).

capacita(16).

ingombro(calcio, 5).
ingombro(basket, 10).
ingombro(tennis, 2).
ingombro(pallavolo, 5).
ingombro(cinesino, 2).
ingombro(vortex, 5).
ingombro(cerchio, 4).

% Gli ID sono consecutivi a partire da 1 e la mappa li mantiene in ordine.
tipo(S, Id, Tipo) :-
    nth1(Id, S.oggetti, oggetto(Id,Tipo,_,_,_)).

peso(S, Id, Peso) :-
    tipo(S, Id, Tipo),
    ingombro(Tipo, Peso).

carico(S, stato(_,_,Bordo,_), Unita) :-
    maplist(peso(S), Bordo, Pesi),
    sum_list(Pesi, Unita).

obiettivo(stato(_,[],[],_)).

% passo(+Scenario, +StatoValido, ?Azione, -Successivo)
% Ogni soluzione costa una sola azione. Le mosse seguono l'ordine di vicina/4.
passo(S, stato(P,T,B,C), Direzione, stato(Q,T,B,C)) :-
    vicina(S, P, Direzione, Q).
passo(S, stato(P,T,B,C), raccogli, stato(P,T1,B1,C)) :-
    memberchk(oggetto(Id,Tipo,_,P,_), S.oggetti),
    selectchk(Id, T, T1),
    carico(S, stato(P,T,B,C), Usato),
    ingombro(Tipo, Peso),
    capacita(K),
    Usato + Peso =< K,
    ord_add_element(B, Id, B1).
passo(S, stato(P,T,B,C), deposita, stato(P,T,B1,C1)) :-
    memberchk(Tipo-P, S.cesti),
    partition(del_tipo(S,Tipo), B, Scaricati, B1),
    Scaricati = [_|_],
    length(Scaricati, N),
    ( selectchk(Tipo-Prima, C, Altri) -> Totale is Prima+N
    ; Altri=C, Totale=N ),
    ord_add_element(Altri, Tipo-Totale, C1).

del_tipo(S, Tipo, Id) :- tipo(S, Id, Tipo).

% Controllo per stati ricevuti dall'esterno e per i test. Evita di ricontare
% tutti gli oggetti per ogni movimento durante la ricerca.
stato_valido(S, Stato) :-
    ground(Stato),
    Stato = stato(P,T,B,C),
    aperta(S,P),
    is_ordset(T), is_ordset(B), ord_disjoint(T,B),
    ord_union(T,B,Presenti),
    findall(Id, member(oggetto(Id,_,_,_,_), S.oggetti), Tutti),
    ord_subset(Presenti,Tutti),
    ord_subtract(Tutti,Presenti,Consegnati),
    maplist(tipo(S), Consegnati, Tipi),
    msort(Tipi, Ordinati),
    clumped(Ordinati, C),
    carico(S, Stato, Usato),
    capacita(K), Usato =< K.
