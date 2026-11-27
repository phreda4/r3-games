

^r3/lib/sdl2gfx.r3
^r3/util/varanim.r3
^r3/util/txfont.r3
^./map.r3

:fondo
	$323262 cls
	$326232 color
	0 400 800 200 frect
	;
	
#hojaspr	| spritesheet

#anima					| animacion
#xp 100.0 #yp 400.0		| posicion
#xv #yv					| velocidad

#estado
#direccion

:diraframe | vel -- dir
	63 >> $1 and ;
	
:correr | vel --
	xv =? ( drop ; )
:correrpiso	
	dup diraframe
	dup 5 * 4 7.0 aniInit 'anima !
	'direccion !
	'xv ! 
	1 'estado ! ;
	
:parar
	0 'xv !
	direccion 5 * 1 0.0 aniInit 'anima !
	0 'estado ! ;

:saltar
	yp 400.0 =? ( -8.0 'yv ! direccion 5 * 4 + 1 0.0 aniInit 'anima ! ) drop ;

:fisica
	xv 'xp +!
	yv 'yp +!	
	yp 
	400.0 =? ( drop ; )
	400.0 <? ( drop 0.3 'yv +! ; ) 
	drop
	400.0 'yp ! 0 'yv !
	
	direccion 5 * 1 0.0 aniInit 'anima !
	xv 0? ( drop ; ) 
	correrpiso
	;  | piso
	
:jugador 
	'anima ani+timer! 
	|xp int. 
	sw 2/
	yp int. 
	anima aniFrame 
	hojaspr ssprite
	fisica ;

#xvp #yvp

:dfondo
	xp int. sw 2/ - 'xvp !
	yp int. sh 2/ - 'yvp !
	
	18 11
	xvp 6 >> yvp 6 >>
	xvp $3f and neg 
	yvp $3f and neg	
	$3f $3f
	'mapa tiledraws ;
	
:info
	$ffff4c txrgb
	10 10 txat "man" txprint
	790 10 txat yp xp "%a %a" txprintr
	|790 30 txat direccion estado "e:%d d:%d" txprintr
	;
	
:jugar
	timer. 
	fondo 
	dfondo
	jugador info
	SDLredraw
	SDLkey
	>esc< =? ( exit )
	<le> =? ( -2.0 correr ) >le< =? ( parar ) 
	<ri> =? ( 2.0 correr ) >ri< =? ( parar ) 
	<up> =? ( saltar ) 
	drop ;
	
#filepath "r3/2026/man/"
:infile 'filepath "%s%s" sprint ;
|:infile ;
	
:main
	"man" 800 600 SDLinit
	"media/ttf/VictorMono-Bold.ttf" 32 txload txfont	
	128 130	"ssman.png" infile ssload 'hojaspr !
	32 32  "image.png" infile tsload 'mapa !
	timer<
	parar
	'jugar SDLshow
	;	
	
: main ;