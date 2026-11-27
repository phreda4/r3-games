| Juego Sebastian
| PHREDA 2026
^r3/lib/sdl2gfx.r3
^r3/lib/rand.r3
^r3/util/varanim.r3
^r3/util/arr16.r3
^r3/rimm/rimmsdl.r3
^r3/rimm/rimmwid.r3
^r3/audio/gamesfx.r3

:infile "r3/mc/%s" sprint ;

#sprmc
#stategame

##sfx_fx1 [
	$300 0.0 0.0 0.0 1.0 0.0 0.0 0.0 0.0 0.0
	4 0.0000 0.1843 0.0000 0.2551 0.8390 0.5390 -0.1998 0.0000 0.0000 0.0000 0.0000 0.0000 0.7325 0.0000 1.0000 0.0000 0.0000 0.2894 0.0000 0.0000 0.5000
	0 ]	
	
##sfx_explo [
	$300 0.0 0.0 0.0 1.0 0.0 0.0 0.0 0.0 0.0
	3 0.0000 0.1319 0.5520 0.4058 0.3730 0.0000 0.1786 0.0000 0.0000 0.0000 0.0000 0.0000 0.5000 0.0000 0.7025 0.0000 0.0000 0.0000 0.0000 0.0000 0.5000
	0 ]	

##sfx_dead [
	$300 0.0 0.0 0.0 1.0 0.0 0.0 0.0 0.0 0.0
	15 0.0000 0.3921 0.0000 0.2086 0.3437 0.0000 -0.1620 0.0000 0.1064 0.1647 0.0000 0.0000 0.5000 0.0000 1.0000 0.0000 0.0000 0.0000 0.0000 0.0000 0.5000
	0 ]	

#iLead
#iTri
#iBass

:mksounds
	'sfx_fx1 sfxprepare
	'sfx_explo sfxprepare
	'sfx_dead sfxprepare

	0.005 0.12 0.55 0.06 packADSR 'oscSaw iosc 'iLead !
	0.01 0.10 0.65 0.08 packADSR 'oscTri iosc 'iTri !
	0.005 0.10 0.60 0.05 packADSR 'oscSqr iosc 'iBass ! 
	;

#mel0 -1
#mel1 -1
#mel2 -1

:mel0stop
	mel0 sfxtunestop
	mel1 sfxtunestop ;

:melody0
	mel0stop
	"<[a1 ~ e2 ~] [a1 ~ e2 ~] [g1 ~ d2 ~] [e1 ~ b1 ~]>"
	140 iTri 1 sfxtune
	0.8 0 sfxtunemix 
	'mel0 ! 
	
	"<[a1 ~ e2 a2] [g1 ~ d2 g2] [f1 ~ c2 f2] [e1 ~ b1 e2]>!2"
	140 iBass 1 sfxtune
	0.4 0 sfxtunemix 
	'mel1 ! 
	;

:mel1stop
	mel2 sfxtunestop ;

:melody1
	mel1stop
	"<[d2 ~ d3 ~ d2 ~ a1 ~] [a1 ~ a2 ~ a1 ~ d2 ~]>"
	280 iLead 0 sfxtune
	0.7 0 sfxtunemix 
	'mel2 ! ;
	

#level
#points
#lives
#timeini

#xp 400.0 #yp 500.0
#vx #vy

#ashoot 0 0
#aalien 0 0
#aashoot 0 0 
#afx 0 0 

:.exe 0 ncell+ ;
:.x 1 ncell+ ;
:.y 2 ncell+ ;
:.a 3 ncell+ ;

:.speed 4 ncell+ ;
:.place 5 ncell+ ;
:.angle	6 ncell+ ;
:.tint	7 ncell+ ;

|---- fx
:vfx | adr -- adr
	dup >a
	a> .x @ int. a> .y @ int. 
	a> .a dup ani+timer!
	@ aniFrame | frame
	a> .speed @ <? ( sprmc ssprite ; )
	3drop
	dup 'afx p.del
	;
	
:+fx | s a x y --
	'afx p! >a
	a> .y ! a> .x ! a> .a !
	a> .speed !
	;

|---- shoot
#hit

:alienhit? | adrialien -- adralien
	a> .x @ over .x @ -
	a> .y @ pick2 .y @ -
	distfast 16.0 >? ( drop ; ) drop
	dup 'hit !
	;

:alienexplode | ashoot aalien -- ashoot
	7 | end frame
	3 5 10.0 aniInit
	pick2 .x @ 
	pick3 .y @
	+fx
	'aalien p.del
	dup 'ashoot p.del 
	1 'points +!
	'sfx_explo sfxplay
	
	'aalien p.cnt 1? ( drop ; ) drop | no more alien
	4 'stategame ! | endlevel
	;
	
:vshoot | adr -- adr
	dup >a
	
	0 'hit !
	'alienhit? 'aalien p.mapv 
	hit 1? ( alienexplode ; ) drop
		
	a> .x @ int. a> .y @ int. 0 sprmc ssprite
	-4.0 a> .y +!
	a> .y @ -32.0 >? ( drop ; ) drop 
	dup 'ashoot p.del
	;
	
#timeshoot
	
:+shoot | x y --
	timeshoot +? ( drop ; ) drop
	xp yp 'ashoot p! >a
	a> .y ! a> .x !
	100 'timeshoot ! 
	'sfx_fx1 sfxplay
	;

:die
	stategame 2 >=? ( drop ; ) drop
	2 'stategame !
	
	7 | endframe
	3 5 10.0 aniInit
	xp yp +fx	
	
	400.0 'xp ! 500.0 'yp !
	0 'vx ! 0 'vy !

	'sfx_dead sfxplay
	;
	
|---- alien shoot
:vashoot | adr -- adr
	dup >a
	$ffffff color
	a> .x @ int. a> .y @ int. 2dup 3 + line
	2.0 a> .y +!
	
	a> .y @
	a> .x @ xp - over yp - 
	distfast 24.0 <? ( 2drop die ; ) drop
	int. sh <? ( drop ; ) drop 
	dup 'aashoot p.del
	;
	
:+ashoot | x y --
	'aashoot p! >a
	a> .y ! a> .x !
	;

|---- alien
:valien | adr -- adr
	dup >a
	
	a> .tint @ $ff000000 or sstint | color --- ; with alpha!! AARRGGBB
	a> .x @ int. a> .y @ int. a> .a @ 2 sprmc sspriter
	ssnotint 
	
	a> .exe @ ex
	
	a> .x @ xp - 
	a> .y @ yp - 
	distfast 28.0 <? ( drop die ; ) drop
	
	a> .y @ int. sh 32 + <? ( drop ; ) drop  | out screen
|	'gogrid a> .exe  ! |<---
	-32.0 a> .y !
	;
	
:+alien | x y r --
	'aalien p! >a
	a> 0 16 fill
	a> .a ! a> .y ! a> .x !
	0.04 a> .angle !
	;

:advangle | dx dy --
	atan2 0.25 -
	a> .a @ swap over - 
	$8000 + $ffff and $8000 - | centrar
	a> .angle @ *. +
	dup a> .a !
	0.25 - sincos 
	a> .speed @ swap over | y sp x sp
	*. a> .x +!
	*. a> .y +!
	;
	
#timeashoot 
	
:canshoot
	timeashoot +? ( drop ; ) drop
	40 randmax 1? ( drop ; ) drop
	a> .x @	a> .y @ +ashoot
	400 'timeashoot !
	;
	
	
#xgrid 128.0 #ygrid 64.0 #sgrid 32.0	

:placexy | -- x y 
	a> .place @
	dup $f and sgrid * xgrid +
	swap 4 >> $f and sgrid * ygrid +
	;
	
:gostay
	placexy 
	a> .y @ swap over - 0.045 *. + a> .y !
	a> .x @ swap over - 0.045 *. + a> .x !
	a> .a @ 
	$8000 + $ffff and $8000 - | centrar
	0.9 *. a> .a !
	;

:gogrid
	placexy
	a> .x @ rot -
	a> .y @ rot -
	2dup distfast 
	60.0 <? ( 3drop 'gostay a> .exe ! ; ) 
	drop
	advangle
	;
	
:goatack
	a> .x @ xp -
	a> .y @ yp -
	2dup distfast 1.0 <? ( 3drop ; ) drop
	advangle
	
	|a> .y @ yp 20.0 - -
	canshoot
	;
	
|-------------		
#orix 
#oriy 
#oricnt 
#orirow 
#oritint
:+alienori |
	orix oriy 0 +alien
	orirow a> .place !
	6.0 a> .speed ! | << level
	0.04 a> .angle !
	'gogrid a> .exe !
	oritint a> .tint !
	;
	
:oritick
	+alienori
	-1 'oricnt +!
	oricnt 0? ( drop ; ) drop
	1 'orirow +!
	'oritick 0.2 +vexe	
	;
	
|----- levels
| xini yini tint|cnt posgrid
#listentry0
400.0 32.0 $ffffff01 $72
-1

#listentry
400.0 -32.0 $ffffff09 $73
400.0 -32.0 $ffff0009 $63
-32.0 200.0 $ff00ff07 $54
832.0 200.0 $00ffff05 $45
400.0 -32.0 $00ff0003 $36
-1

#listentryfull
400.0 -32.0 $ff00000f $70
400.0 -32.0 $00ff000f $60
400.0 -32.0 $0000ff0f $50
400.0 -32.0 $ffff000f $40
400.0 -32.0 $ff00ff0f $30
400.0 -32.0 $00ffff0f $20
400.0 -32.0 $f0f00f0f $10
400.0 -32.0 $0ffff00f $0
-1

#entrynow  'listentry

#listlevel 'listentry 'listentryfull

:oleada
	entrynow
	@+ -1 =? ( 2drop 1 'stategame ! ; ) | << start grid
	'orix ! 
	@+ 'oriy ! 
	@+ dup $f and 'oricnt ! 
	8 >> 'oritint !
	@+ 'orirow !
	'entrynow !
	oritick
	'oleada oricnt 0.2 * 1.0 + +vexe
	;
	
:pulsegrid
	'sgrid 
	40.0 32.0 
	3 2.0 0.0 +vanim    | 'var fin ini ease dur. start --
	'sgrid 
	32.0 40.0
	3 2.0 2.0 +vanim    | 'var fin ini ease dur. start --	
	
	'xgrid 
	120.0 180.0 
	3 2.0 0.0 +vanim    | 'var fin ini ease dur. start --
	'xgrid 
	180.0 120.0
	3 2.0 2.0 +vanim    | 'var fin ini ease dur. start --	
	
	'pulsegrid 4.0 +vexe
	;
	
|---- player	
:player
	stategame 2 >=? ( drop ; ) drop
	
	xp int. yp int. 1 sprmc ssprite
	
	xp vx + 32.0 max 768.0 min 'xp !
	yp vy + 100.0 max 560.0 min 'yp !
	
	sdlkey
	<up> =? ( -2.0 'vy ! ) >up< =? ( 0 'vy ! )
	<dn> =? ( 2.0 'vy ! ) >dn< =? ( 0 'vy ! )
	<ri> =? ( 2.0 'vx ! ) >ri< =? ( 0 'vx ! )
	<le> =? ( -2.0 'vx ! ) >le< =? ( 0 'vx ! )
	<spc> =? ( +shoot )

	drop
	;

|---- game
#hiscorelimit $7fffffff00000000 | big number
#hiscore * 64
#lastp 

:savescore | --
	points 32 << msec timeini - 1000 / or  | pack score+time
	'hiscore 6 3 << + >a
	7 'lastp !
	( a@ over <? 
		a> 8 + ! -8 a+ 
		-1 'lastp +!
		) drop
	a> 8 + ! 	| a@ > score
	;
		
:newlevel
	'listlevel level 3 << + @ 'entrynow !
	oleada
	'pulsegrid 0.0 +vexe
	;
	
#timego

:stini
	;
	
:stplay
	timego +? ( drop ; ) drop
	'aalien dup p.cnt randmax 
	swap p.adr >a 
	
	a> .exe @ 'goatack =? ( drop ; ) drop | ?? search in grid? no change speed in attack
	
	0.9 2.0 randminmax a> .speed !
	0.09 a> .angle ! 
	'goatack a> .exe ! 
	300 'timego !
	;
	
:aliengogrid | adr -- adr
	'gogrid over .exe ! 
	0.04 over .angle ! 
	;

	
:stdie
	'aliengogrid 'aalien p.mapv
	3 'stategame !	
	-1 'lives +!
	lives 0? ( drop 'exit 2.0 +vexe ; ) drop
	mel0stop
	[ 1 'stategame ! melody1 'melody0 2.0 +vexe ; ] 2.0 +vexe
	;
	
:streset | new level
	;

:stnewlevel | new level
	1 'level +!
	vareset
	level 1 and 'level ! | *********
	newlevel	
	0 'stategame !
	;
	
	
#lstate stini stplay stdie streset stnewlevel

:hud
	$ffffff txrgb
	32 32 txat
	
	points "%d0 " txprint
|	stategame " (%d) " txprint 
|	oricnt " (%d) " txprint 
	
	lives 0 max ( 1? 1-
		sw over 52 * - 48 - 48
		1 sprmc ssprite
		) drop 
	;
	
:main
	vupdate
	sfxupdate
	$0f0f1f cls
	
	player
	'vshoot 'ashoot p.mapv
	'vashoot 'aashoot p.mapv
	'valien 'aalien p.mapv
	'vfx 'afx p.mapv
	
	hud
	
	sdlredraw
	
	'lstate stategame 3 << + @ ex
	
	sdlkey
	>esc< =? ( exit )
	drop
	
	| --- timers
	deltatime neg
	dup 'timeshoot +!
	dup 'timeashoot +!
	'timego +!
	;
	
:reset&play
	vareset
	
	'ashoot p.clear
	'aalien p.clear
	'aashoot p.clear
	'afx p.clear

	0 'points ! 3 'lives !
	400.0 'xp ! 500.0 'yp !
	0 'vx ! 0 'vy !
	msec 'timeini !
	
	0 'stategame !
	0 'level !
	newlevel	

	0 sdl_showcursor	
	
	'melody0 2.0 +vexe
	melody1
	'main sdlshow
	vareset
	mel0stop
	mel1stop
	
	savescore
	1 sdl_showcursor	
	;
	
	
#ccx 100
#ccy 50

:animac
	'ccy 
	0 -250
	24 1.0 0.0 +vanim    | 'var fin ini ease dur. start --
	'ccy 
	-250 0
	24 1.0 3.0 +vanim    | 'var fin ini ease dur. start --	
	'animac 4.0 +vexe
	;
	
:savehui
	'hiscore 48 "hiscore.dat" infile save ;
	
:loadhi
	'hiscore "hiscore.dat" infile load drop ;
	

:setcol
	lastp =? ( over 1.0 1.0 hsv2rgb ; ) 
	$ffffff ; 
	
:showscore
	'hiscore >a
	msec 7 <<
	0 ( 7 <? 
		setcol txrgb
		180 over 32 * 350 + txat
		da@+ da@+ pick2 1+ "%d. %d0 pnts - %d seg." txprint
		1+ ) 2drop ;
	
:menu
	vupdate
	sfxupdate
	0 cls

	$ffffff txrgb
600 200 ccx ccy
"Marcianos

Cumbieros"
	txText
	
	uiStart
	38 uiRowH
	5 11 uiGrid 
	stInfo
	2 4 uiAt [ reset&play animac ; ] "Play" uiRBtn
	stDang
	2 5 uiAt 'exit "Exit" uiRBtn
	uiEnd
	
	showscore
	
	sdlredraw
	sdlkey 
	>esc< =? ( exit )
	<f1> =? ( melody0 )
	<f2> =? ( melody1 )
	drop
	;
	
:
"mc"  800 600 sdlinit
"oldfix.ttf" infile 26 txload txfont

32 32 "mc.png" infile ssload 'sprmc !

64 vaini | max timeline

256 'ashoot p.ini
512 'aalien p.ini
512 'aashoot p.ini
512 'afx p.ini

sfxinit 
mksounds

loadhi
|reset&play
animac
'menu sdlShow
savehui
;