| persona

^r3/lib/sdl2gfx.r3
^r3/util/txfont.r3
^r3/util/varanim.r3

#hojaspr * 1024
#hojafra * 1024

#nrospr 0
#cntspr 17
#zoom 0.8

#anima					| animacion

#xp 400.0 #yp 400.0		| posicion
#xv #yv					| velocidad


:jugador 
	'anima ani+timer! 
	xp int. yp int. 
	zoom
	anima aniFrame 
	'hojaspr nrospr 3 << + @ 
	sspritez
	0.6 'xp +!
	xp int. sw >? ( 0 'xp ! ) drop
	0.05 'zoom +!
	zoom 20.0 >? ( 0.8 'zoom ! ) drop
	;

:animf
	0
	'hojafra nrospr 3 << + @
	7.0 aniInit | ini cnt fps -- V
	'anima ! 
	100.0 'xp !
	;
	
	
:next
	nrospr 1+
	cntspr >? ( 0 nip )
	'nrospr ! animf ;
:prev
	nrospr 1-
	0 <? ( cntspr nip )
	'nrospr ! animf ;
	
:info
	$ffff4c txrgb
	10 10 txat "Dibujos" txprint
	 
	'hojafra nrospr 3 << + @ nrospr " %d [%d]" txprint
	790 10 txat nrospr "%d" txprintr
	;

:fondo
	$FF77CF cls
	$0 color
	100 100 100 fcircle
	
	|0 400 800 200 frect
	;
	
:jugar
	vupdate
	fondo 
	|jugador 
	
	|info
	SDLredraw
	SDLkey
	>esc< =? ( exit )
	<ri> =? ( next ) 
	<le> =? ( prev )
	drop ;
	
:loadspr
	'hojaspr >a
	'hojafra >b
	1 ( cntspr 1+ <=? 
		32 dup pick2 "r3/alfrio/data/%d.png" sprint 
		ssload sscnt b!+ a!+ 
		1+ ) drop ;
		
:main
	"animal" 800 600 SDLinit
	"media/ttf/VictorMono-Bold.ttf" 32 txload txfont	
	64 vaini
	
	loadspr
	animf
	
	'jugar SDLshow
	;	
	
: main ;