^r3/lib/rand.r3
^r3/lib/sdl2gfx.r3
^r3/util/varanim.r3
^r3/util/txfont.r3

:juego
	vupdate
	$5a5a5a sdlcls

	sdlredraw
	sdlkey
	>esc< =? ( exit )
	drop
	;
	
:
"futbolazo" 1000 600 sdlinit
"media/ttf/victormono-bold.ttf"
32 txload txfont

10 vaini
'juego sdlshow
;