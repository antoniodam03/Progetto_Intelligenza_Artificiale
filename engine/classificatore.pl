:- module(classificatore, [impara/2, classifica/3]).
:- use_module(dataset, [attributo/2]).
:- use_module(library(error), [must_be/2]).

% impara(+Esempi, -Regole)
% Il chiamante sceglie gli esempi di addestramento, anche nel Leave-One-Out.
impara(Esempi, Regole) :-
    must_be(list, Esempi),
    maplist(verifica_esempio, Esempi),
    findall(C, member(esempio(C, _), Esempi), Classi),
    sort(Classi, Distinte),
    maplist(impara_regola(Esempi), Distinte, Regole).

verifica_esempio(esempio(Classe, Proprieta)) :-
    must_be(atom, Classe),
    verifica_proprieta(Proprieta).

verifica_proprieta(Proprieta) :-
    must_be(list, Proprieta),
    findall(A, attributo(A, _), Attributi),
    (   ground(Proprieta),
        same_length(Attributi, Proprieta),
        forall(attributo(A, Ammessi),
               (memberchk(A=V, Proprieta), memberchk(V, Ammessi)))
    ->  true
    ;   throw(error(domain_error(proprieta_oggetto, Proprieta), _))
    ).

% La prima condizione valida segue l'ordine degli attributi nel dataset.
impara_regola(Esempi, Classe, regola(Classe, A=V)) :-
    (   attributo(A, Valori),
        member(V, Valori),
        forall(member(esempio(Classe, P), Esempi), memberchk(A=V, P)),
        \+ (member(esempio(Altra, Q), Esempi), Altra \== Classe, memberchk(A=V, Q))
    ->  true
    ;   throw(error(nessuna_regola(Classe), _))
    ).

% classifica(+Regole, +Proprieta, -Classi)
% Restituisce tutte le corrispondenze per rendere visibili le ambiguita.
classifica(Regole, Proprieta, Classi) :-
    verifica_proprieta(Proprieta),
    findall(C, (member(regola(C, Condizione), Regole),
                memberchk(Condizione, Proprieta)), Corrispondenze),
    sort(Corrispondenze, Classi).
