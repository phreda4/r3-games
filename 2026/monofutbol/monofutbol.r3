^r3/lib/console.r3
^r3/lib/sdl2gfx.r3
^r3/lib/rand.r3
^r3/util/immi.r3
^r3/util/txfont.r3
^r3/util/varanim.r3
^r3/util/arr16.r3

^./pelota.r3

#filepath "r3/2026/monofutbol/"
:infile 'filepath "%s%s" sprint ;

#imgspr
#imgcancha
#imgarco

#label * 64

#xview 0 #yview 0 #zview 0.0
#xviewd 0 #yviewd 0 #zviewd 1.0

:toview | x y -- sx sy
	swap zview *. xview + int.
	swap zview *. yview + int. ;

:viewto | sx sy -- x y
	swap fix. zview /. xview - 
	swap fix. zview /. yview - ;
	
:toviewz | x y z -- x y
	rot zview *. xview + int.
	rot zview *. rot 2/ - yview + int. ;

|--------------------------- array OBJS
#objs 0 0 
#listy * 8192
#listy> 'listy

:.x ;
:.y 4 + ;
:.z 8 + ;
:.vx 12 + ;
:.vy 16 + ;
:.vz 20 + ;

:.vexe 24 + ; 

:.frame 32 + ;

:.state 40 + ;
:.angle 44 + ;
:.speed 48 + ;

:.xc 56 + ;		| xy reference
:.yc 60 + ;
:.energy 64 + ;    | energy for run/kick
:.energymax 65 + ; | max energy
:.aten		66 + ; | attention


#njugador 6
#objpelota

|--------------------------- BALL
:hitx
	'ballxp ! ballvx -0.8 *. 'ballvx ! ;

:hity
	'ballyp ! ballvy -0.8 *. 'ballvy ! ;

:rebote- | ballxp -- ; ( -55..-50)
	-444.0 hity
	drop |*** calc angle
	ballvx neg 'ballvx !
	;
	
:rebote+ | ballxp --
	-444.0 hity
	drop |*** calc angle
	ballvx neg 'ballvx !
	;
:fondo
	"fuera!!" 'label strcpy
	ballxp 
	-55.0 <? ( drop ; )
	-50.0 <? ( rebote- ; )
	55.0 >? ( drop ; )
	50.0 >? ( rebote+ ; )
	drop
|	ballzp 
|	25.0 >? ( drop ; )
|   20.0 >? ( rebotez ; ) 
|	drop
	"gol ?" 'label strcpy
	;

:vball
	updateball
	
|---- limits	
	ballxp 
	-300.0 <? ( -300.0 hitx	) 
	300.0 >? ( 300.0 hitx )
	drop
	ballyp 	
	-500.0 <? ( -500.0 hity ) 
	500.0 >? ( 500.0 hity ) 
	drop

|---- ARCO
	ballyp 
	-444.0 <? ( fondo )
	drop 
	
	| to drawlist
	objpelota >a
	ballxp a> .x d! ballyp a> .y d! ballzp a> .z d! 
	;

:kick
	|100 100 140 110 
	400 randmax 400 randmax 400 randmax 400 randmax
	kickline
	;
	
|--------------------------- VIEW
	
:escena
	xview int. yview int.
	zview imgcancha spritez
	
	0 -480.0 toview
	zview 1.5 *. 1 imgarco sspritez
	0 436.0 toview
	zview 1.5 *. 0 imgarco sspritez
	;
	
:movecam
	| --- ball pos > center camera
|	ballxp neg zview *. 'xviewd !
|	ballyp neg zview *. 'yviewd !
	
	| --- player pos > center camera
	njugador 'objs p.adr 
	dup .x d@ neg zview *. 'xviewd !
	.y d@ neg zview *. 'yviewd !
	
	xview xviewd sw 2/ fix. + over - 0.04 *. + 'xview !
	yview yviewd sh 2/ fix. + over - 0.04 *. + 'yview !
	zview zviewd over - 0.04 *. + 'zview !	
	;
	
:fullcam
	sw 2/ fix. 'xview !
	sh 2/ fix. 'yview !
	4.0 'zview !
	;

|------ Jugadores

:advangle | dx dy --
	atan2 0.25 -
	a> .angle d@ swap over - 
	$8000 + $ffff and $8000 - | centrar
	0.4 *. + 
	dup a> .angle d!
	0.25 - 
	sincos 
	a> .speed d@ swap over | y sp x sp
	*. a> .vx d!
	*. a> .vy d!
	;

:kicknear
	a> .x d@ ballxp -
	a> .y d@ ballyp -
	distfast 20.0 >? ( drop ; ) 
	0.05 0.2 randminmax *.
	a> .angle d@ 0.25 - kickball
	;

:kickfar
	a> .x d@ ballxp -
	a> .y d@ ballyp -
	distfast 20.0 >? ( drop ; ) 
	0.3 0.6 randminmax *.
	a> .angle d@ 0.25 - kickball
	;
	
:moveplayer
	a> .vx d@ a> .x d+!
	a> .vy d@ a> .y d+!
	a> .vz d@ 0.2 - a> .vz d!
	a> .z d@ a> .vz d@ + 
	-? ( 0 nip
		a> .vz d@ -0.7 *. a> .vz d!
		) a> .z d!  ;

:kick
	2 randmax 0? ( drop kicknear ; ) drop kickfar ;

:iacompa
	$f randmax 0? (
		a> .x d@ ballxp -
		a> .y d@ ballyp -
		advangle
		|2drop
		) drop
	;
	
	
|---- adversario	
:vnpco
	iacompa
	moveplayer
	kick
	;

:iaarco
	moveplayer
	kick
	;
:iadefensa
	vnpco
	;
:iaataque
	vnpco
	;
:iacenter
	vnpco
	;

|---- companiero	
:vnpcc
	a> 'objs p.nro njugador <>? ( iacompa ) drop
	moveplayer
	kicknear
	;
	
:iaarcoc
	moveplayer
	kicknear
	;
:iadefensac
	vnpcc
	;
:iaataquec
	vnpcc
	;
:iacenterc
	vnpcc
	;
	
#jmin
#dmin	
#xmin #ymin

:checkmin | n -- n
	dup 'objs p.adr >a
	a> .x d@ xmin -
	a> .y d@ ymin -
	distfast 
	dmin >? ( drop ; ) 
	'dmin !
	dup 'jmin !
	;
	
:searchnear	
	njugador 'objs p.adr >a
	a> .x d@ 'xmin !
	a> .y d@ 'ymin !
	10000.0 'dmin !
	1 ( 7 <?
		njugador <>? ( checkmin )
		1+ ) drop
	;
	
:stop | n --
	'objs p.adr >a
	0 a> .vx d!
	0 a> .vy d!
	;

|--- colision entre jugadores	
:checkchoque | i j -- i j
	over 'objs p.adr >a
	dup 'objs p.adr >b
	a> .x d@ b> .x d@ -
	a> .y d@ b> .y d@ -
	distfast 24.0 >? ( drop ; ) drop | chocaron
	
	a> .x d@ b> .x d@ - 2 >>
	dup a> .x d+! 
	neg b> .x d+!

	a> .y d@ b> .y d@ - 2 >>
	dup a> .y d+! 
	neg b> .y d+!
	;
	
:choque
	1 ( 12 <? 
		dup 1+ ( 13 <? 
			checkchoque
			1+ ) drop
		1+ ) drop ;
		
:change
	searchnear
	njugador 'objs p.adr >a
	jmin 'objs p.adr >b
	a> .vx dup d@ b> .vx d! 0 swap d!
	a> .vy dup d@ b> .vy d! 0 swap d!
|	njugador stop
	jmin 'njugador !
	;
	
:vexe | adr -- adr
	dup >a dup .vexe @ ex ;

|--------------------------- list view
:lv.clear
	'listy 'listy> ! ;
	
:lv.add | nro y --
	32 << or listy> !+ 'listy> ! ;
	
|--------------------------- OBJS in screen
:+obj | f x y 'acc --
	ab[
	'objs p! dup >a 
	0 16 fill | dvc
	a> .vexe !
	a> .y d! a> .x d!
	a> .frame d!
	0 a> .state d! | clear state
	
	|1.0 
	|0.8 1.0 randminmax
	0.5
	a> .speed d!
	
	'objs p.cnt 1- dup
	'objs p.adr .y d@ 
	lv.add | add to list view
	]ba
	;
	
|------------- ONLY DRAW
:drawball | nro --
	dup 'objs p.adr >a
	a> .x d@ 
	a> .y d@ 
	a> .z d@ 
	toviewz
	ballvx ballvy -  | rotation
	zview
	33 imgspr sspriterz
	
	a> .y d@ 32 << or | repack listview
	;

:framevel
	a> .speed d@ 0? ( drop ; ) drop
	msec 7 >> $3 and + ;

#arrayanim (
2 3 2 4 		| dn
11 12 11 13		| le
5 6 5 7			| up
8 9 8 10 )		| ri
	
:frameanim
	a> .angle d@ 0.275 -
	14 >> $3 and 2 << 'arrayanim + 
	framevel c@ 
	a> .frame d@ +
	;
	
:drawobjs | nro --
	0? ( drawball ; ) 
	dup 'objs p.adr >a
	
	njugador =? ( 
		$ffffff color
		20
		a> .x d@
		a> .y d@ toview
		circle
		)

	a> .x d@ 
	a> .y d@ 
	a> .z d@ 
	toviewz
	zview frameanim imgspr sspritez
	a> .y d@ 32 << or | repack listview

	$ffffff txrgb
	a> .x d@ a> .y d@ toview 20 + txat
	a> .state d@ "%h" txprint
	
	;
	
:swaplist | adr+ vad -- adr+ vad
	over @	| adr+ vad vad+
	swap pick2 !
	over 8 - !
	dup ;
	
:lv.resort
	'listy ( listy> 8 - <?
		@+ over @ >? ( swaplist )
		drop ) drop ;
	
:lv.redraw
	lv.resort
	'listy ( listy> <?
		dup @ $ffff and 
		drawobjs
		swap !+
		) drop ;

:framesombra
	0? ( 36 ; ) 32 ; 
	
:drawshadow | nro --
	framesombra >r
	'objs p.adr >a
	a> .x d@ 
	a> .y d@ 3.0 +
	toview
	zview r>
	imgspr sspritez	
	;

:lv.shadow
	$7fffffff sstint
	'listy ( listy> <?
		@+ $ffff and drawshadow
		) drop
	$ffffffff sstint ;


|--------------------	
:hud
	$ffffff txrgb
	8 8 txat |"* PLAY *" txprint 
	'label txprint txcr
	
	njugador 'objs p.adr >a
	a> .vz d@ a> .vy d@ a> .vx d@ "vx:%f vy:%f vz:%f" txprint txcr
	a> .angle d@ 
	a> .speed d@ "speed:%f angle:%f " txprint 
	njugador "%d" txprint 
	txcr
	|objpelota >a 
	|a> .vz d@ a> .vy d@ a> .vx d@ "vx:%f vy:%f vz:%f" txprint txcr
	|a> .sz d@ a> .sy d@ a> .sx d@ "sx:%f sy:%f sz:%f" txprint txcr	
	;

:moveply | vy --
	njugador 'objs p.adr >a
	dup a> .vy d! a> .vx d@ swap 
	2dup distfast dup a> .speed d!
	0? ( 3drop ; ) drop
	atan2 0.25 + a> .angle d!
	;

:moveplx | vx --
	njugador 'objs p.adr >a
	dup a> .vx d! a> .vy d@
	2dup distfast dup a> .speed d!
	0? ( 3drop ; ) drop
	atan2 0.25 + a> .angle d!
	;
	
|------------ PLAY
:play
	vupdate

	0 cls	

	movecam
	escena
	
	'vexe 'objs p.mapv 
	|njugador 'objs p.adr >a moveplayer | only move
	
	choque
	lv.shadow
	lv.redraw
	
	hud
	
	sdlRedraw
	sdlkey
	>esc< =? ( exit )
		
	<up> =? ( -1.0 moveply )
	<dn> =? ( 1.0 moveply )
	<le> =? ( -1.0 moveplx )
	<ri> =? ( 1.0 moveplx )
	>up< =? ( 0 moveply )
	>dn< =? ( 0 moveply )
	>le< =? ( 0 moveplx )
	>ri< =? ( 0 moveplx )
	
	<spc> =? ( kick )
	<ctrl> =? ( change ) 
	
	<w> =? ( 0.1 'zviewd +! )
	<s> =? ( -0.1 'zviewd +! )
		
	drop
	;

|------- positions
#posic | dx dy type
 0.0 0.9 0
-0.4 0.5 1
 0.4 0.5 1
-0.2 0.2 2
 0.2 0.2 2
 0.0 0.1 3

| arq,def,atack,center?
#listopo 'iaarco 'iadefensa 'iaataque 'iacenter

#listcom 'iaarcoc 'iadefensac 'iaataquec 'iacenterc

:tofieldu | x y -- x y
	450 * swap 400 * swap ;
	
:tofieldd
	-450 * swap -400 * swap ;

:resetmap
	fullcam
	resetball
	lv.clear
	'objs p.clear
	
	33 0 -32.0 'vball +obj
	0 'objs p.adr 'objpelota ! | siempre pelota

	'posic >a
	0 ( 6 <?
		0 a@+ a@+ tofieldu 
		a@+ $3 and 3 << 'listcom + @ 
		+obj 
		
		1+ ) drop

	'posic >a
	0 ( 6 <?
		13 a@+ a@+ tofieldd 
		a@+ $3 and 3 << 'listopo + @
		 +obj 
		
		1+ ) drop
		
	6 'njugador !
	;

|--------------------- BOOT	
: 
	"monofutbol" 1024 600 SDLinit
	"media/ttf/VictorMono-Bold.ttf" 22 txload txfont
	"cancha.png" infile loadimg 'imgcancha ! | 645x942
	80 48 "arcos.png" infile ssload 'imgarco !
	32 32  "sprfutbol.png" infile ssload 'imgspr !
	
	64 vaini	
	64 'objs p.ini
	
	resetmap
	'play sdlshow
	

	;