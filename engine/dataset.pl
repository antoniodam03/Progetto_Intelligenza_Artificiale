:- module(dataset, [attributo/2, esempio/2]).

% Dati di esempio per il campo sportivo simulato.
% attributo(Nome, ValoriAmmessi).
% Per cinesino e cerchio si considera la forma vista dall'alto.
% Il foro indica l'apertura centrale visibile. Si ignorano le valvole.
attributo(taglia,     [piccola, media, grande]).
attributo(forma,      [sferica, circolare, allungata]).
attributo(foro,       [assente, piccolo, grande]).
attributo(superficie, [a_poligoni, scanalata, a_fasce, in_feltro, liscia, ruvida]).

% esempio(Classe, ListaAttributi).
% I palloni di forma e taglia uguali si distinguono per la superficie.
esempio(calcio,    [taglia=media,   forma=sferica, foro=assente, superficie=a_poligoni]).
esempio(calcio,    [taglia=grande,  forma=sferica, foro=assente, superficie=a_poligoni]).
esempio(basket,    [taglia=media,   forma=sferica, foro=assente, superficie=scanalata]).
esempio(basket,    [taglia=grande,  forma=sferica, foro=assente, superficie=scanalata]).
esempio(pallavolo, [taglia=media,   forma=sferica, foro=assente, superficie=a_fasce]).
esempio(pallavolo, [taglia=grande,  forma=sferica, foro=assente, superficie=a_fasce]).
esempio(tennis,    [taglia=piccola, forma=sferica, foro=assente, superficie=in_feltro]).
esempio(tennis,    [taglia=media,   forma=sferica, foro=assente, superficie=in_feltro]).

% Un cinesino e un cerchio di taglia media differiscono solo per il foro.
esempio(cinesino,  [taglia=piccola, forma=circolare, foro=piccolo, superficie=liscia]).
esempio(cinesino,  [taglia=media,   forma=circolare, foro=piccolo, superficie=liscia]).
esempio(cerchio,   [taglia=media,   forma=circolare, foro=grande,  superficie=liscia]).
esempio(cerchio,   [taglia=grande,  forma=circolare, foro=grande,  superficie=liscia]).

% Due finiture diverse per il vortex.
esempio(vortex,    [taglia=media,   forma=allungata, foro=assente, superficie=liscia]).
esempio(vortex,    [taglia=media,   forma=allungata, foro=assente, superficie=ruvida]).
