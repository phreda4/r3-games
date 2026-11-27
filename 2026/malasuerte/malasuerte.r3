| Mala Suerte - Grisel

^r3/lib/sdl2gfx.r3
^r3/lib/rand.r3
^r3/util/varanim.r3
^r3/util/txfont.r3
^r3/util/arr8.r3
^r3/rimm/rimmsdl.r3
^r3/rimm/rimmwid.r3

#sscene
| sprite sheet
#ssobjs
#ssanim 
#sscursor

| strings
#strobjs
"llave oxidada"
"foto gato"
"linterna"
"Hueso"
"Collar gato"
"llave"
"" | ??
"tierra" | tierra

#msg1 * 64

:infile "r3/malasuerte/%s" sprint ;

|------- cursor
#cursorframe	
#prevxy
#zonemouse
#desx #desy
#gamestate 0

|-------- player	
#xp 512.0 #yp 450.0
#xv #yv

#faceto
#animag

#inventario
#cntinv 6

|--------- things in screen
#inzone -1

#lzone 0 0 
#lnpc 0 0 

| 0+ exec vector
:.x 8 + ;
:.y 12 + ;
:.r 16 + ;
:.z 20 + ;
:.a 56 + ; | animation

:.type 24 + ;
:.state 32 + ;
:.adr 40 + ;
:.ss 48 + ;

	
|------ zone	
:zonedraw | for cat position
	$ff00 color
	a> .z d@ int. a> .x d@ int. a> .y d@ int. circle
	
	a> .type d@ $f and 
	0 =? ( drop | circle zone
		a> .x d@ xp - a> .y d@ yp - distfast
		a> .z d@ >? ( drop ; ) drop
		a> 'inzone ! ; 	) 
	1 =? ( drop | X zone
		a> .x d@ xp - abs 
		a> .z d@ >? ( drop ; ) drop
		a> 'inzone ! ; ) 	
	drop
	;

:zonedrawm | for mouse position
	$ff00 color
	a> .z d@ int. a> .x d@ int. a> .y d@ int. circle
	
	a> .type d@ $f and 
	0 =? ( drop | circle zone
		a> .x d@ int. sdlx - a> .y d@ int. sdly - distfast
		a> .z d@ int. >? ( drop ; ) drop
		a> 'inzone ! ; 	) 
	1 =? ( drop | X zone
		a> .x d@ int. sdlx - abs 
		a> .z d@ int. >? ( drop ; ) drop
		a> 'inzone ! ; ) 	
	drop
	;

:+zone | 'adr estate type x y z r --
	'lzone p8! >a
	|'zonedraw a> !
	'zonedrawm a> !
	a> .r d! a> .z d! a> .y d! a> .x d!
	a> .type d! a> .state d!
	a> .adr ! ;

#innpc

|------- npc + item
:checkitem
	dup >a
	a> .x d@ int. sdlx - a> .y d@ int. sdly - distfast
	|a> .z d@ int. >? ( drop ; ) drop
	48 >? ( drop ; ) drop
	a> 'innpc ! ; | << initem
	
:npcdraw
	dup >a
	a> .x @ 64xyrz
	a> .a dup ani+timer! 
	@ aniFrame 
	ssanim sspriterz
|	touchd 32 >? ( drop ; ) drop
|	a> 'innpc ! 
	;

:+npc | 'adr state type pos --
	'lnpc p8! >a
	'npcdraw  a> !
	a> .x ! 
	0 a> .a !
	a> .type d! a> .state d!
	a> .adr ! ;	
	
|------ item	
:objdraw
	dup >a
	a> .x d@ int.
	a> .y d@ int.
	a> .z d@ | zoom
	a> .r d@ 
	ssobjs sspritez
	|touchd 32 >? ( drop ; ) drop
	|a> 'innpc !
	;	
	
:objnull
	;
	
:+obj | 'adr state type x y z a --
	'lnpc p8! >a
	'objdraw  a> !
	a> .r d! a> .z d! a> .y d! a> .x d!
	a> .type d! a> .state d!
	a> .adr ! ;		

	
|--------- scene
#scenenro 0
#roomline

#LEFTLIM 70.0
#RIGHTLIM 930.0

|.....................	
| PUERTAS
|$    RR ROOMDESTINO (FF = PARED)
|$  OO.. pBJETO PARA PASAR ( 0 = PASA SIEMPRE)
|$SS.... LABEL

|--- 200x100 pixeles
|   0-10-20-... | xpos fijo altura ( 0 minimo -- 100
| q q d | line room

|----------------------------------
#room0
( 0 0 5 5 5 5 5 5 5 5 5 5 5 5 15 15 5 0 0 0 ) 
[ | tipo+info estado x y z r 
$0000 $0 50.0 460.0 15.0 0  
$0000 $0 950.0 460.0 15.0 0 
-1
-1
]

|---------------------------------- | casa
#room1
( 10 10 25 25 25 25 25 25 25 25 25 25 25 25 25 25 25 25 25 25 ) 
[ | tipo+info estado x y z r
$00700 $1 50.0 460.0 20.0 2.0  
$00600 $1 950.0 460.0 20.0 2.0 
$10201 $0 775.0 370.0 20.0 0.0
-1
-1
]

|---------------------------------- | cocina (inicio)
#room2
( 5 5 10 10 10 10 10 10 10 10 10 10 10 10 20 20 10 5 5 5 ) 
[ | tipo+info estado x y z r
$00400 $0 50.0 460.0 20.0 0  
$20302 $0 950.0 460.0 20.0 0  	| solo pasa con item 2  
$10101 $0 775.0 385.0 20.0 0
-1 | end zones
$0100 $0 320.0 440.0 2.0 2  | linterna (2)
$0280 $0 200 450 0 1.0  | gota(02)
-1 | end thing+npc
]

|----------------------------------| habitacion
#room3
( 5 5 10 15 15 15 15 15 15 15 15 15 0 0 0 0 0 0 0 0 ) 
[ | tipo+info estado x y z r
$0200 $0 50.0 460.0 15.0 0  
-1 | end things
$0100 $0 540.0 360.0 2.0 1  | cuadro (1)
$0380 $0 800 400 0 2.0  | fuego(03)
-1 | end enemy
]

|----------------------------------|cocina
#room4
( 5 5 10 10 10 10 10 10 10 10 10 10 10 10 20 20 10 5 5 5 ) 
[ | tipo+info estado x y z r
$0500 $0 50.0 460.0 15.0 0  
$0200 $0 950.0 460.0 15.0 0 
-1 | end things
$0100 $0 220.0 450.0 2.0 0  | llave (0)

-1 | end enemy
]

|----------------------------------|sotano
#room5
( 0 0 5 5 5 5 5 5 5 5 5 5 5 5 15 15 5 0 0 0 ) 
| tipo+info estado x y z r
[ 
|$0500 $0 50.0 460.0 15.0 0  
$0400 $0 950.0 460.0 15.0 0 
-1 | end things
-1 | end enemy
]

|---------------------------------- | bosque	
#room6
( 25 25 25 25 25 25 25 25 25 25 25 25 25 10 10 10 0 0 0 0 ) 
| tipo+info estado x y z r
[ 
$0100 $1 50.0 460.0 15.0 0  
-1 | end things
$0100 $0 420.0 420.0 2.0 7  | tierra (7)
$0100 $0 540.0 425.0 2.0 7  | tierra (7)
$0100 $0 300.0 430.0 2.0 7  | tierra (7)
$0100 $0 210.0 400.0 2.0 7  | tierra (7)
$0180 $0 400 450 0 2.0  | enano(01)
-1 | end enemy
]

|---------------------------------- | patio perro
#room7
( 0 0 0 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 ) 
| tipo+info estado x y z r
[ 
$0800 $1 250.0 460.0 20.0 0  
$0100 $1 950.0 460.0 15.0 0 
-1 | end things
$0080 $0 700 450 0 2.0  | dog(00)
-1 | end enemy
]

|---------------------------------- | cucha
#room8
( 0 10 15 15 15 15 15 15 15 15 15 15 15 15 15 15 15 10 10 0 ) 
| tipo+info estado x y z r
[ 
|$0500 $0 50.0 460.0 15.0 0  
$0700 $0 950.0 460.0 15.0 0 
-1 | end things
-1 | end enemy
]
	
#rooml 'room0 'room1 'room2 'room3 'room4 'room5 'room6 'room7 'room8
	
|.....................	
| dog
:dogstay
	26 2 1.0 aniInit ;
:dogwalk | dir -- anim
	7 * 28 + 7 10.0 aniInit ;

:vdog
	dup @ >a | get param
	a> .x 
	840 450 0 2.0 xyrz64 
	560 450 0 2.0 xyrz64 
	15
	2.0 0.0 +vboxanim | 'var fin ini ease dur. start --
	a> [ dup @ dogstay swap .a ! ; ] 2.0 +vvexe 
	a> .x 
	560 450 0 2.0 xyrz64 	
	840 450 0 2.0 xyrz64 
	15
	2.0 3.0 +vboxanim | 'var fin ini ease dur. start --
	a> [ dup @ 1 dogwalk swap .a ! ; ] 3.0 +vvexe 
	a> [ dup @ dogstay swap .a ! ; ] 5.0 +vvexe 
	0 dogwalk a> .a !
	a> 'vdog 6.0 +vvexe	| v1 'exe1 3.0 --
	;

:enawalk | dir -- anim
	4 * 42 + 4 10.0 aniInit ;
:enadance
	58 4 5.0 aniInit ;

:venano
	dup @ >a | get param
	| --- ini
	0 enawalk a> .a !
	400 450 0 2.0 xyrz64 a> .x !
	| --- ani
	a> .x 
	400 250 0 2.0 xyrz64 
	over @ 
	15
	2.0 0.0 +vboxanim | 'var fin ini ease dur. start --
	
	a> .x 
	dup @ 
	400 250 0 2.0 xyrz64 
	15
	2.0 2.0 +vboxanim | 'var fin ini ease dur. start --
	
	a> 'venano 4.0 +vvexe	| v1 'exe1 3.0 --
	;
	
:gotaini
	64 1 0.0 aniInit ;
:gotacrash
	64 4 8.0 aniInit ;
:gotavoid
	80 0 0.0 aniInit ;

:vgota
	dup @ >a | get param
	| --- ini
	gotaini a> .a !
	600 150 0 1.0 xyrz64 a> .x ! |<< var??
	| --- ani
	a> .x 
	600 450 0 1.0 xyrz64  | << var??
	over @
	16 | ease
	1.0 0.0 +vboxanim | 'var fin ini ease dur. start --
	a> [ dup @ gotacrash swap .a ! ; ] 1.0 +vvexe 
	a> [ dup @ gotavoid swap .a ! ; ] 1.4 +vvexe | vacio
	a> 'vgota 3.0 +vvexe	| v1 'exe1 3.0 --
	;
	
:afuego
	68 6 9.0 aniInit ;
		
:vfuego
	dup @ >a | get param
	afuego a> .a !
	;
	
#listnpc 'vdog 'venano 'vgota 'vfuego	
	
:obj/thing
	$80 nand? ( 
		$10000 and? ( drop 5 2 << b+ ; ) | mark for take
		b> 4 - swap db@+ db@+ db@+ db@+ db@+ +obj ; 
		)
	b> 4 - over db@+   | 'adr type state 
	db@+ db@+ db@+ db@+ xyrz64  | pos
	+npc | 'adr state type pos --
	8 >> 3 << 'listnpc + @ 
	a> swap 0.0 +vvexe
	; 
	
	
:goroom | n -- ; load from array
	dup 'scenenro !
	vareset 		| reset animations
	'lzone p8.clear | clear zones
	'lnpc p8.clear 	| clear npc
	3 << 'rooml + @ 
	dup 'roomline ! 20 + >b
	( db@+ -1 <>? 
		b> 4 - swap db@+ db@+ db@+ db@+ db@+ +zone
		) drop
	( db@+ -1 <>?
		obj/thing
		) drop ;

	
|------- roomline
:y2room 480 swap 4 * - ;

:posline | -- pos dec
	xp int. 50 - 50 /mod ;

:roomlimity | -- ylimit
	posline 1.0 50 */ 
	swap roomline + 
	c@+ y2room
	swap c@ y2room | ylim ylim+1
	over - rot *. + 15 - fix.
	;

:poslinem | -- pos dec
	sdlx 50 - 50 /mod ;

:roomlimitym | -- ylimit
	poslinem 1.0 50 */ 
	swap roomline + 
	c@+ y2room
	swap c@ y2room | ylim ylim+1
	over - rot *. + 15 - fix.
	;

|..... drawzone
#zx #zy
:zxy | x y -- xr yr
	y2room swap	50 * 50 + swap ;
	
:linez | x y --
	2dup 
	zxy zx zy line
:opz | x y --
	zxy 'zy ! 'zx ! ;
:debugdrawzone
	$ffffff color
	roomline >a
	0 ca@+ opz
	1 ( 19 <? 
		dup ca@+ linez
		1+ ) drop ;
		
		
|..... drawzone		
:drawscene
	| draw back
	sw 2/ sh 2/
	4.5 scenenro sscene sspritez
	
	| draw & check items
	-1 'innpc !
	[ dup >a dup @ ex ; ] 'lnpc p8.mapv 
	;

|--------- move player
:catstay
	0 4 5.0 aniInit ;
	
:cataniwalk | dir(0/1) -- anim
	11 * 4 + 8 12.0 aniInit ;

:veldir | xv -- xv dir
	dup 63 >> 1 and ;
	
:walk | v --
	xv =? ( drop ; )
	veldir dup 'faceto !
	cataniwalk 'animag !
	'xv !
	;

:vwalk | v --
	xv 0? ( faceto cataniwalk 'animag ! ) drop |mmm
	'yv ! ;
	
:stay |
	0 'xv ! 0 'yv !
	catstay 'animag ! | ini cnt fps -- V
	;
	
|---------------- zone type
:gor | type+state -- ; go room+side change
	8 >> $ff and goroom
	xp
	500.0 <? ( RIGHTLIM 2.0 - 'xp ! )
	500.0 >? ( LEFTLIM 2.0 + 'xp ! )
	drop 
	;
	
:gord | type+state -- ; go room+down
	a> .r d@ 'yp +! 0 'yv ! 
	stay 
	8 >> $ff and goroom
	;
	
:gori | type+state -- ; go room with item
	dup 
	16 >> $ff and 1 swap << | nro item
	inventario nand? ( 2drop stay ; ) drop
	gor
	;
	
#zonetype 'gor 'gord 'gori	

		
:player
	xv 'xp +! yv 'yp +!
	
	'animag ani+timer!
	xp int. yp int.
	2.0 			| zoom
	animag aniFrame | frame
	ssanim sspritez
	
	desx -? ( drop ; ) 
	desy msec 4 << 8 ssobjs sspriter
	;

|----------------------
#xi
:drawitem | n bit -- n bit
	xi 48 2.0 pick4 ssobjs sspritez
	64 'xi +!
	;
	
:drawinv
	32 'xi ! 
	0 ( cntinv <?
		1 over << inventario and? ( drawitem )
		drop
		1+ ) drop ;
		
|---------------- dialog box
#tdlg 0
#tdlg> 'tdlg
#strd * 128
#strd> 'strd

#xd 150 #yd	-100

:showdialog
	$7f000000 colorA
	700 100 xd yd
	2over 2over 2swap 
	frect 'strd txText | w h x y "" --
	;

:endanidlg
	'yd -100 100 24 1.0 2.0 +vanim ;
	
:anidlg
	tdlg> c@+ 0? ( 2drop endanidlg ; ) 
	strd> c!+ 0 over c! 
	'strd> ! 'tdlg> !
	'anidlg 0.1 +vexe ;
	
:dialog! | "" --
	yd -100 <>? ( 2drop ; ) drop
	'tdlg ! tdlg 'tdlg> !
	'strd 'strd> ! 0 strd> c!
	'yd 100 -100 24 1.0 0.0 +vanim    | 'var fin ini ease dur. start --
	'anidlg 1.0 +vexe ;
		
|-------

:hud
	$ffffff txrgb
	88 8 txat
|	"Mala Suerte" txprint txcr
	inventario " %h " txprint	
	gamestate  " %h " txprint	
|	desy desx "[%d %d] " txprint
|	xp int. desx - yp int. desy - 
|	distfast 
|	"%d " txprint
|.... inventario
	drawinv	
	
|	'lnpc p8.cnt " %d " txprint	
|	innpc "(%d" txprint
	
|.... show item
|	objtouch -? ( drop ; ) .n @
	0 sh 32 - txat sw 'msg1 txemitc		
	;
	

:checkzone
	sdlxy prevxy =? ( drop ; ) 'prevxy !
	-1 'inzone !
	[ dup >a dup @ ex ; ] 'lzone p8.mapv
	
	-1 'innpc !
	'checkitem 'lnpc p8.mapv

	innpc +? ( drop 2 'cursorframe ! ; ) drop
	inzone +? ( drop 1 'cursorframe ! ; ) drop
	0 'cursorframe !
	;

:goplace | x y --
	'desy ! 'desx ! 
	3.0
	desx xp int. - |'xv !
	desy yp int. - |'yv !
	sdir2vec
	'yv !
	veldir dup 'faceto ! cataniwalk 'animag !
	'xv !
	;
	
:clickmouse	
	sdly fix.
	roomlimitym <? ( drop ; ) 
	|460.0 >? ( drop ; ) 
	drop
	sdlx sdly 
	458 min 
	|roomlimitym int. max 
	goplace
	1 'gamestate !
	|"CLICK" .PRINTLN
	;
	
:catcursor
	uiStart	
	0 0 sw sh uiZoneBox
	'checkzone uiOvr
	'clickmouse uiClk
	sdlx sdly cursorframe sscursor ssprite
	uiEnd	
	;
	
|--- estados
:wait
	;
	
:zonetouch
	-1 'inzone !
	[ dup >a dup @ ex ; ] 'lzone p8.mapv
	inzone -? ( drop ; )
	.adr @ @ dup $f and | value type
	3 << 'zonetype + @ ex ;


:itemtouch
	innpc -? ( drop 0 'msg1 c! ; )
	dup .adr @ dup @ $10000 or swap ! | remove
	'objnull over !
	.r d@ 
	dup 'strobjs swap n>>0 'msg1 strcpy
	1 swap << inventario or 'inventario ! | put in inventory
	;	
	
:towait
	0 'gamestate ! 
	-100 'desx ! 
	stay 
	zonetouch
	itemtouch
	;
	
:walk
	xp int. desx - 
	yp int. desy - distfast
	10 <? ( towait ) 
	drop
	;
	
:toacc
	;
:acc
	;
	
	
#lstate 'wait 'walk 'toacc 'acc

:juego
	gamestate 3 << 'lstate + @ ex
	vupdate
	
	0 cls
	drawscene
	player
	hud
	showdialog
	catcursor

	sdlredraw
	sdlkey
	>esc< =? ( exit )
|	<le> =? ( -3.0 walk ) >le< =? ( stay )
|	<ri> =? ( 3.0 walk ) >ri< =? ( stay )
|	<up> =? ( -1.0 vwalk ) >up< =? ( 0 'yv ! stay )
|	<dn> =? ( 1.0 vwalk ) >dn< =? ( 0 'yv ! stay )
	
|	<spc> =? ( doaccion )
	<f1> =? ( "hola" dialog! )
	<f2> =? ( "Chau !!" dialog! )
	|<f2> =? ( scenenro 1- 0 max dup 'scenenro ! goroom )
	|<f3> =? ( scenenro 1+ 8 min dup 'scenenro ! goroom )
	drop
	;
	
	
:resetgame
	-100 'desx !
	stay 2 goroom ;
	
:
"Mala Suerte" 1000 512 sdlinit
SDLblend
"media/ttf/VictorMono-Bold.ttf" 26 txload txfont
200 100 "mapa.png" infile ssload 'sscene !
32 32 "objetos.png" infile ssload 'ssobjs !
32 32 "sprites.png" infile ssload 'ssanim !
32 32 "cursor.png" infile ssload 'sscursor !
0 sdl_showcursor
128 vaini
64 'lzone p8.ini
64 'lnpc p8.ini
resetgame
'juego sdlshow
;

