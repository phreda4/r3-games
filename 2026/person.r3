|

^r3/lib/sdl2gfx.r3
^r3/util/varanim.r3
^r3/util/txfont.r3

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
	63 >> $1 and 1 xor ;
	
:correr | vel --
	xv =? ( drop ; )
	dup diraframe
	dup 9 * 9 15.0 aniInit 'anima !
	'direccion !
	'xv ! 
	1 'estado ! ;
	
:parar
	0 'xv !
	direccion 9 * 1 0 aniInit 'anima !
	0 'estado ! ;

:saltar
	yp 400.0 =? ( -8.0 'yv ! ) drop ;

:fisica
	xv 'xp +!
	yv 'yp +!	
	yp 
	400.0 >? ( drop 400.0 'yp ! ; )  | piso
	drop
	0.3 'yv +! ;

:jugador 
	'anima ani+timer! 
	xp int. yp int. 
	3.0 
	anima aniFrame 
	hojaspr sspritez
	fisica ;

:info
	$ffff4c txrgb
	10 10 txat "persona" txprint
	790 10 txat yp xp "%a %a" txprintr
	;
	
:jugar
	timer. 
	fondo jugador info
	SDLredraw
	SDLkey
	>esc< =? ( exit )
	<le> =? ( -1.0 correr ) >le< =? ( parar ) 
	<ri> =? ( 1.0 correr ) >ri< =? ( parar ) 
	<up> =? ( saltar ) 
	drop ;
	
:main
	"persona" 800 600 SDLinit
	"media/ttf/VictorMono-Bold.ttf" 32 txload txfont	
	16 32 "media/img/p2.png" ssload 'hojaspr !
	timer<
	parar
	'jugar SDLshow
	;	
	
: main ;