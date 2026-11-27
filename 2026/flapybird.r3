^r3/lib/sdl2gfx.r3
^r3/lib/rand.r3

#sprbird

#px 200.0 #py 10.0
#vx 0.0 #vy 0.0

:jugador
	px int. py int. 
	2.0 
	msec 8 >> 3 mod 
	sprbird sspritez

	py int. sh >? ( -10.0 'vy ! ) drop
	vy 'py +!
	0.1 'vy +! 
	;
	
#pxp1 400.0
#pyp1 300
#pxp2 800.0
#pyp2 300
	
:drawpipe | x y --
	over over 80 -
	2.0 3 sprbird sspritez
	
	over over 80 +
	2.0 3 sprbird sspritez

	over over 180 +
	2.0 4 sprbird sspritez
	
|	over 0 60 pick3 80 - sprpipe images
|	over 5 - over 80 - 70 40 sprpipe images
|	over 5 - over 80 + 70 40 sprpipe images
|	over over 120 + 60 sh over - sprpipe images
	2drop ;

:newpipe
	pxp2 'pxp1 ! pyp2 'pyp1 !
	800.0 'pxp2 ! 500 randmax 'pyp2 ! ;
	
:fondo	
	pxp2 int. pyp2 drawpipe 
	pxp1 int. pyp1 drawpipe 
	-2.4 'pxp1 +!
	-2.4 'pxp2 +!
	pxp1 -80.0 <? ( newpipe ) drop
	;
	
:juego
	0 cls
	fondo
	jugador
	SDLredraw
	
	SDLkey
	>esc< =? ( exit )
	<spc> =? ( -4.0 'vy ! )	
	drop
	;

: 
	"bird" 800 600 SDLinit

	24 20 "media/img/flappy.png" ssload 'sprbird !

	'juego SDLshow
	;
