| Juego 5to
| PHREDA 2026
^r3/lib/sdl2gfx.r3
^r3/lib/rand.r3
^r3/util/varanim.r3
^r3/util/ttfont.r3

:infile "r3/auraw/%s" sprint ;
:infilepng "r3/auraw/%s.png" sprint ;

#font

#imgfondo
#playersc 5
#playersn "roque" "tito" "melany" "nico" "anapoleon" 0 
#playerspr 0 0 0 0 0 0 0 

:npspr 3 << 'playerspr + @ ;

#np1 'playersn #p1 0
#seq1 
#p1pos
#j1spr
#puntos1

#np2 'playersn #p2 0
#seq2
#p2pos
#j2spr
#puntos2

#jugadanow


#score ( 
 0 1 2 
 2 0 1 
 1 2 0 
)

:check | n -- gano
	4 swap - 2 <<
	seq1 over >> $f and 1-
	seq2 rot >> $f and 1- 3 * or
	'score + c@
	;

|--------
:debug
	0 ( 5 <?
		dup 150 * 300 ttat
		dup check "%d |" ttprint
		1+ ) drop
	
	100 350 ttat puntos1 seq1 "%h %d" ttprint 
	100 400 ttat puntos2 seq2 "%h %d" ttprint 
	;

|-------- resultado
:result
	$FFC37F cls

	$0 ttcolor
	80 ttsize
	100 40 ttat
	600 50 "🥊 Resultado 🥊" ttboxcc
	100 120 ttat 

|	600 50 jugadanow 1+ "%d" sprint ttboxcc
	32 ttsize
	100 100 ttat puntos1 "%d" ttprint
	500 100 ttat puntos2 "%d" ttprint
	
	p1pos 64xyrz j1spr 
	p1 npspr 
	sspriterz
	
	p2pos 64xyrz j2spr 
	p2 npspr 
	sspriterz
	
	sdlredraw
	sdlkey
	>esc< =? ( exit )
	drop
	vupdate ;

#j1r #j2r

:resultados
	puntos1
	puntos2 <? ( drop 5 'j1r ! 4 'j2r ! ; ) | 4=gano
	puntos2 >? ( drop 4 'j1r ! 5 'j2r ! ; )
	drop 
	0 dup 'j1r ! 'j2r ! 	
	;
		
:animaresult
	vareset
	resultados
	
	'p1pos
	280 350 0 2.5 xyrz64 
	200 400 0 1.0 xyrz64 
	17 1.0 1.0
	+vboxanim | +vboxanim | 'var fin ini ease dur. start --

	'p2pos
	570 350 0 2.5 xyrz64
	600 400 0 1.0 xyrz64
	17 1.0 1.0
	+vboxanim | +vboxanim | 'var fin ini ease dur. start --

	[ j1r 'j1spr ! j2r 'j2spr ! ; ] 1.0 +vexe	
	[ j1r 'j1spr ! j2r 'j2spr ! ; ] 1.0 +vexe	
	
	'exit 4.0 +vexe
	;
	
|--------	
:framej | seq n -- 
	4 swap - 2 << >> $f and 1- ;
	
:playing
	$FFC37F cls

	sw 2/ sh 2/ 3.0 imgfondo spritez

	$0 ttcolor
	80 ttsize
	100 40 ttat
	600 50 "🥊 Combate 🥊" ttboxcc
	100 120 ttat 

	600 50 jugadanow 1+ "%d" sprint ttboxcc
	32 ttsize
	100 100 ttat puntos1 "%d" ttprint
	500 100 ttat puntos2 "%d" ttprint
	
	p1pos 64xyrz j1spr 
	p1 npspr 
	sspriterz
	
	p2pos 64xyrz j2spr 
	p2 npspr 
	sspriterz

|	32 ttsize
|	100 500 ttat 
|	600 100 "👊✋✌️" ttboxcc
	
	sdlredraw
	sdlkey
	>esc< =? ( exit )
	drop
	vupdate ;

:animation
	jugadanow 5 =? ( drop exit ; ) drop
	'p1pos
	300 350 0 4.0 xyrz64 
	200 400 0 1.0 xyrz64 
	17 1.0 1.0
	+vboxanim | +vboxanim | 'var fin ini ease dur. start --
	
	| 1.0->3.0 --frames
	[ seq1 jugadanow framej 1+ 'j1spr ! ; ] 2.0 +vexe
	[ 0 'j1spr ! ; ] 3.0 +vexe
	
	'p1pos
	200 400 0 1.0 xyrz64 
	300 350 0 4.0 xyrz64 
	17 1.0 3.0
	+vboxanim | +vboxanim | 'var fin ini ease dur. start --
		
	'p2pos
	550 350 0 4.0 xyrz64
	600 400 0 1.0 xyrz64
	17 1.0 3.0
	+vboxanim | +vboxanim | 'var fin ini ease dur. start --
	
	| 4.0->5.0 --frames
	[ seq2 jugadanow framej 1+ 'j2spr ! ; ] 4.0 +vexe
	[ 0 'j2spr ! ; ] 5.0 +vexe
	
	'p2pos
	600 400 0 1.0 xyrz64	
	550 350 0 4.0 xyrz64
	17 1.0 5.0
	+vboxanim | +vboxanim | 'var fin ini ease dur. start --

	[ | ...
		jugadanow check 1? ( 
			1 =? ( 1 'puntos1 +! ) 
			2 =? ( 1 'puntos2 +! ) 
			) drop
		1 'jugadanow +! 
		animation ; 
	] 6.0 +vexe
	;
		
|------------------ elegir	
#nowj
#nowp
#nows

:store
	nows 4 << or 'nows !
	1 'nowp +!
	;
	
:playerentry
	<1> =? ( 1 store )
	<2> =? ( 2 store )
	<3> =? ( 3 store )
	;
	
:cpuentry	
	3 randmax 1+ store
	;
	
:entrygame
	$FFC37F cls
	$ffffff ttcolor
	64 ttsize
	100 50 ttat
	600 50 "Movimientos" ttboxcc

	300 300 3.0 0 p1 npspr sspritez
	700 300 1.5 0 p2 npspr sspritez

	100 100 ttat
	600 50 nowj ttboxcc
	
	48 ttsize
	100 500 ttat nows "%h" ttprint 
	600 500 ttat nowp 1+ "%d" ttprint 

	sdlredraw
	sdlkey
	>esc< =? ( exit )
	|playerentry
	cpuentry
	drop	
	nowp 5 >=? ( exit ) drop
	;
	
:entrygamesilent
	( nowp 5 <? drop cpuentry ) drop ;
	
:play
	np1 'nowj ! 0 'nowp ! 0 'nows !
	|'entrygame sdlshow
	entrygamesilent
	nows 'seq1 !
	
	np2 'nowj ! 0 'nowp ! 0 'nows !
	|'entrygame sdlshow
	entrygamesilent
	nows 'seq2 !

	0 'puntos1 !
	
	0 'j1spr !
	200 400 0 1.0 xyrz64 'p1pos !

	1 'puntos2 !
	
	0 'j2spr !
	600 400 0 1.0 xyrz64 'p2pos !
	
	0 'jugadanow !
	vareset
	animation
	'playing sdlshow
	
	vareset
	animaresult
	'result sdlshow
	
	;	

|----------------------
:nxt1
	1 'p1 +!
	'playersn p1 n>>0
	dup c@ 0? ( nip 'p1 ! 'playersn dup ) drop
	'np1 ! ;
	
:nxt2	
	1 'p2 +!
	'playersn p2 n>>0
	dup c@ 0? ( nip 'p2 ! 'playersn dup ) drop
	'np2 ! ;

:choicelist | nro x --
	32 ttsize
	'playersn >a
	150 0 ( playersc <?
		pick3 =? ( 64 ttsize 1 ttstyle )
		pick2 pick2 ttat
		300 64 a> ttboxcc
		pick3 =? ( 32 ttsize 0 ttstyle )
		1+ swap 64 + swap 
		a> >>0 >a ) 
	4drop ;
	
:main
	$FFffff cls
	|sw 2/ sh 2/ 3.0 imgfondo spritez
	font ttfont!
	
	$0 ttcolor
	80 ttsize
	100 50 ttat
	600 50 "AuraWars" ttboxcc

	28 ttsize
	350 220 ttat 
	100 "vs" ttemitc
	
	200 500 1.0 0 p1 npspr sspritez
	600 500 1.0 0 p2 npspr sspritez

	p1 50 choicelist
	p2 450 choicelist

	32 ttsize
	200 100 ttat puntos1 "%d" ttprint
	600 100 ttat puntos2 "%d" ttprint

	sdlredraw
	sdlkey
	>esc< =? ( exit )
	<1> =? ( nxt1 )
	<2> =? ( nxt2 )
	<ret> =? ( play ) 
	drop
	;
	
:loadper
	ab[
	'playerspr >a
	'playersn
	playersc ( 1? 1- swap
		128 dup pick2 infilepng ssload a!+
		>>0	swap ) 2drop 
	]ba ;
	
|----------------- BOOT -----------------	
:
"Aura Wars"  800 600 sdlinit
"media/ttf/seguiemj.ttf" 32 TTF_OpenFont 'font !
"fondo" infilepng loadimg 'imgfondo !
time msec rerand	
loadper
64 vaini | max timeline
'main sdlshow
;
