^r3/lib/console.r3
^r3/lib/sdl2gfx.r3
^r3/lib/rand.r3
^r3/util/immi.r3
^r3/util/txfont.r3
^r3/util/varanim.r3
^r3/util/arr8.r3

#filepath "r3/2026/monofutbol/"
:infile 'filepath "%s%s" sprint ;

#imgspr
#imgcancha
#imgarco

#label * 64

#xview 0 #yview 0 #zview 2.0
#xviewd 0 #yviewd 0 #zviewd 2.0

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
|:.sx 24 + ; 
|:.sy 28 + ;
|:.sz 32 + ;
:.frame 36 + ;
:.vexe 44 + ;

#objpelota
#objplayer

|--------------------------- BALL
#selpelota

#xp #yp #zp
#vx #vy #vz
#sx #sy #sz

#px1 #py1
#px2 #py2
#hx #hy | hit

#KSPIN  40.0
#SPIN_DECAY 0.97
#KMAGNUS 0.001

#GRAVITY -0.2

#KDRAG   0.2
#BOUNCE_N -0.7
#BOUNCE_T 0.9

:dist
	dup * swap dup * + sqrt ;

:hitx
	'xp ! vx -0.8 *. 'vx ! ;

:hity
	'yp ! vy -0.8 *. 'vy ! ;

:dnorm
	- neg 27 /.
	-1.0 clampMin 1.0 clampMax ;

:calcdxdy
	xp yp toview
	py1 dnorm 'hy !
	px1 dnorm 'hx !
	hx dup *. hy dup *. + sqrt. 
	1.0 <=? ( drop ; ) 1.0 swap /.
	dup hx *. 'hx ! hy *. 'hy !
	;
	
:kickdxdy | -- 
	px1 px2 - 
	py1 py2 -
	2dup dist 0.05 * -rot
	dir2vec | pot dirx diry
	calcdxdy
	
	hx pick2 *. hy pick2 *. + 
	hy pick3 *. hx pick3 *. - 
	'hx ! 'hy !
	
	dup  hy *. KSPIN *. neg 'sx +!   | -diry*hy*K
	over hy *. KSPIN *. 'sy +!       |  dirx*hy*K
	hx neg KSPIN *. 'sz +!           | -hx*K
	pick2 
	*. 'vy +! 
	*. 'vx +!
	hy 8.0 *. -6.0 + 'vz +!
	;

	
:resetball
	0 'vx !  0 'vy !  0 'vz !
	0 'sx !  0 'sy !  0 'sz !
	0 'zp !
	;
	
:recalcv | vel -- vel
	0.0001 <? ( drop 1.0 0 0 GRAVITY ; ) 
	|1.0 swap sqrt. KDRAG *. -	| DRAG_STEP
	|0 max
	drop 0.98
	
    sz vy *. sy vz *. - KMAGNUS *. | ax
	sx vz *. sz vx *. - KMAGNUS *. | ay
	sy vx *. sx vy *. - KMAGNUS *. GRAVITY + | az
	;

:rebote- | xp -- ; ( -55..-50)
	-444.0 hity
	drop |*** calc angle
	vx neg 'vx !
	;
:rebote+ | xp --
	-444.0 hity
	drop |*** calc angle
	vx neg 'vx !
	;
:fondo
	"fuera!!" 'label strcpy
	xp 
	-55.0 <? ( drop ; )
	-50.0 <? ( rebote- ; )
	55.0 >? ( drop ; )
	50.0 >? ( rebote+ ; )
	drop
|	zp 
|	25.0 >? ( drop ; )
|   20.0 >? ( rebotez ; ) 
|	drop
	"gol ?" 'label strcpy
	;
	
:vball
	vx dup *.
	vy dup *. +
	vz dup *. +
	recalcv | drag ax ay az
	
	pick3 vz *. + 'vz !
	pick2 vy *. + 'vy !
	swap vx *. + 'vx !
	
	vx 'xp +!
	vy 'yp +!
	vz 'zp +!

	sx SPIN_DECAY *. 'sx !
	sy SPIN_DECAY *. 'sy !
	sz SPIN_DECAY *. 'sz !

	zp 
	-? ( 
		0 'zp !
		vx BOUNCE_T *. 'vx !
		vy BOUNCE_T *. 'vy !	
		vz BOUNCE_N *. 'vz !
		) 
	drop 
	
|---- limits	
	xp 
	-300.0 <? ( -300.0 hitx	) 
	300.0 >? ( 300.0 hitx )
	drop
	yp 	
	-500.0 <? ( -500.0 hity ) 
	500.0 >? ( 500.0 hity ) 
	drop

|---- ARCO

	yp 
	-444.0 <? ( fondo )
	drop 
	|55.0 
	|-55.0

	| to drawlist
	objpelota >a
	xp a> .x d! 
	yp a> .y d! 
	zp a> .z d! 
	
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
|	objpelota >a
|	a> .x d@ neg zview *. 'xviewd !
|	a> .y d@ neg zview *. 'yviewd !
	xp neg zview *. 'xviewd !
	yp neg zview *. 'yviewd !
	
	xview xviewd sw 2/ fix. + over - 0.04 *. + 'xview !
	yview yviewd sh 2/ fix. + over - 0.04 *. + 'yview !
	zview zviewd over - 0.04 *. + 'zview !
	
	;
	
:fullcam
	sw 2/ fix. 'xview !
	sh 2/ fix. 'yview !
	1.0 'zview !
	;


|---------------------------------
:vplayer
	a> .vx d@ a> .x d+!
	a> .vy d@ a> .y d+!

	a> .vz d@ 0.2 - a> .vz d!
	a> .z d@ a> .vz d@ + 
	-? ( 0 nip
		a> .vz d@ -0.7 *. a> .vz d!
		) a> .z d! 
	;

:vnpco
	objpelota >b
	a> .y d@ b> .y d@ -
	a> .x d@ b> .x d@ -
	atan2x
	sincos 
	-0.3 *.
	|a> .vy d@ 
	a> .y d+!
	
	-0.3 *.
	|a> .vx d@ 
	a> .x d+!

	a> .vz d@ 0.2 - a> .vz d!
	a> .z d@ a> .vz d@ + 
	-? ( 0 nip
		a> .vz d@ -0.7 *. a> .vz d!
		) a> .z d! 
	;

:vnpcc
	a> .vx d@ a> .x d+!
	a> .vy d@ a> .y d+!

	a> .vz d@ 0.2 - a> .vz d!
	a> .z d@ a> .vz d@ + 
	-? ( 0 nip
		a> .vz d@ -0.7 *. a> .vz d!
		) a> .z d! 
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
	'objs p8! dup >a 
	0 8 fill | dvc
	a> .vexe !
	a> .y d! a> .x d!
	a> .frame !
	
	'objs p8.cnt 1- dup
	'objs p8.adr .y d@ 
	lv.add | add to list view
	;

:+objmove | x y obj --
	'objs p8.adr >a
	a> .y d! a> .x d! 
	;
	
:+npcc | x y --
	1 -rot 'vnpcc +obj ;

:+npco | x y --
	14 -rot 'vnpco +obj ;


:+ball
	33 0 -32.0 'vball +obj ;


:+player
	8 0 0 'vplayer +obj ;
	
|------------- ONLY DRAW
:drawobjs | nro --
	dup 'objs p8.adr >a
	a> .x d@ 
	a> .y d@ 
	a> .z d@ 
	toviewz
	zview
	a> .frame @	|14 |ape aniFrame
	imgspr sspritez
	a> .y d@ 32 << or | repack listview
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
	'objs p8.adr >a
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

|--------------- doted line
#timedot
:settd 
	msec 7 << $ffff and	'timedot ! ;

:dotline | x1 y1 x2 y2 --
	pick2 - swap
	pick3 - swap  | x2 y2 dx dy
	over dup * over dup * +
	sqrt -rot atan2x swap
| continue...	
:dotlinex | x1 y1 ang len --
	3 >> >r
	sincos | x1 y1 dx dy 
	8 * swap 8 * 
	2swap
	fix. pick2 timedot *. + swap 
	fix. pick3 timedot *. + swap	| dx dy x1 y1
	r> ( 1? 1- >r
		1 pick2 int. pick2 int. fcircle 	
		pick2 + swap
		pick3 + swap
		r> )
	4drop 
	drop
	;

|::ar>xy | xc yc bangle r -- xc yc x y
:flecha | x1 y1 x2 y2 --
	2swap
	pick2 - swap
	pick3 - swap 	| x2 y2 dx dy
	swap atan2x			| x2 y2 angle
	dup >r 0.08 - 20 ar>xy
	2swap
	r> 0.08 + 20 ar>xy
	triangle
	;
	
	
|---------------------------
| angle radi
| index=nro obj 

#playmap * 1024

:drawline
	0? ( drop ; ) 
	over 'objs p8.adr 
	dup .x d@ swap .y d@ 
	toview
	rot dup 32 >> swap $ffff and  | x y pot ang
	dotlinex	
	;
	
:drawplaymap
	$ffffff color
	
	'playmap >a
	0 ( 11 <? 
		a@+ drawline
		1+ ) drop
		
	selpelota 2 nand? ( drop ; ) drop
	$ffffff color 
	px2 py2 px1 py1 
	2over 2over
	dotline
	flecha
	;
	
:calcmin
	dup >a
	a> .x d@ a> .y d@ toview
	sdly - dup * swap sdlx - dup * +
	sqrt 32 >? ( drop ; ) drop 
	2swap nip over swap 2swap 
	;
	
:getobj | -- obj
	-1
	'calcmin 'objs p8.mapv
	+? ( 'objs p8.nro )
	;

#objsel	-1
#shoot	
#inix #iniy
#delx #dely

#checky #checkx
:Ovr	
	sdlx sdly viewto 'checky ! 'checkx !
	
	xp yp toview
	sdly - swap sdlx - distfast
	32 <? ( drop selpelota 1 or 'selpelota ! ; ) drop
	selpelota 1 nand 'selpelota !	
	;
	
:Dwn
	getobj 'objsel !
	sdlx 'inix ! sdly 'iniy ! ;
	
:Sel
	sdlx 'delx ! sdly 'dely ! 
	objsel -? ( drop ; ) drop
	$ffffff color
	delx dely inix iniy dotline
	;

:Up
	objsel -? ( drop ; ) 
	
	selpelota 1 and? ( 
		inix 'px1 ! iniy 'py1 !
		delx 'px2 ! dely 'py2 !
		selpelota 2 or 'selpelota !
		2drop ; 
		) drop
	
	delx inix -
	dely iniy - 						| obj dx dy
	over dup * over dup * + sqrt -rot	| obj len dx dy
	atan2x 								| obj len ang
	32 << or
	swap 3 << 'playmap + !
	-1 'objsel !
	;
	
:movepl | vx vy --
	objplayer >a	
	a> .vy d!
	a> .vx d! ;
	
:hud
	$ffffff txrgb
	8 8 txat |"* PLAY *" txprint 
	'label txprint txcr
	
	checky checkx "chx:%f chy:%f" txprint txcr
	
	|objpelota >a 
	|a> .vz d@ a> .vy d@ a> .vx d@ "vx:%f vy:%f vz:%f" txprint txcr
	|a> .sz d@ a> .sy d@ a> .sx d@ "sx:%f sy:%f sz:%f" txprint txcr	
|	selpelota "%d" txprint txcr

	|----------- edit line
	selpelota 1 nand? ( drop ; ) drop
	$ffffff color
	|objpelota >a a> .x d@ a> .y d@ 
	32 xp yp toview circle
	;

:rungame
	selpelota 2 nand? ( drop ; ) drop
	resetball
	kickdxdy |kick
|	'playmap 0 11 fill
	0 'selpelota !
	;
	
|------------ PLAY
:play
	vupdate
	settd 
	0 cls	

	movecam
	escena
	'vexe 'objs p8.mapv 
	lv.shadow
	lv.redraw
	
	drawplaymap
	
	hud
	
	uiStart
	
	uiZoneW 
	'Ovr uiOvr
	'Dwn uiDwn
	'Sel uiSel
	'Up uiUp
	
	64 uiS
	32 16 uiPad
	'rungame "PLAY" uiRBtn
	
	uiEnd	
	
	sdlRedraw
	sdlkey
	>esc< =? ( exit )
	
	<up> =? ( 0 -1.0 movepl )
	<dn> =? ( 0 1.0 movepl )
	<le> =? ( -1.0 0 movepl )
	<ri> =? ( 1.0 0 movepl )
	>up< =? ( 0 0 movepl )
	>dn< =? ( 0 0 movepl )
	>le< =? ( 0 0 movepl )
	>ri< =? ( 0 0 movepl )
	
	<spc> =? ( rungame )
	
	<w> =? ( 0.1 'zviewd +! )
	<s> =? ( -0.1 'zviewd +! )
		
	drop
	;

|---------- LEVELS
#level * 1024

:resetmap
	fullcam
	resetball
	lv.clear
	'objs p8.clear
	+ball 0 'objs p8.adr 'objpelota ! | siempre pelota
	
	;

:savemap
	'level >b
	xview b!+
	yview b!+
	zview b!+
	'objs p8.cnt b!+
	0 ( 'objs p8.cnt <? 
		dup 'objs p8.adr dup 
		.x d@ db!+
		.y d@ db!+
		1+ ) drop ;
	
:loadmap
	resetmap
	'level >b
	b@+ 'xviewd !
	b@+ 'yviewd !
	b@+ 'zviewd !
	b@+
	
	0 ( over <? 
|		dup 'objs p8.adr >a
|		db@+ a> .x d!
|		db@+ a> .y d!
		1+ ) 2drop 
		
	0 'objs p8.adr >a
	a> .x d@ 'xp !
	a> .y d@ 'yp !
	0 'zp !
	;


|------------ EDIT
#selobj			
#x1 #y1	

:EdDwn	
	sdlx 'x1 ! sdly 'y1 !
	getobj
	+? ( dup 'selobj ! )
	'objsel ! ;

:EdSelMove
	sdlx x1 - fix. 'xview +! 
	sdly y1 - fix. 'yview +! 
	sdlx 'x1 ! sdly 'y1 !
	;
	
:EdSel
	objsel -? ( drop edSelMove ; )
	sdlx sdly viewto 
	rot +objmove
	;
	
:edUp
	-1 'objsel !
	;

	

:hudEdit
	$ffffff txrgb
	8 8 txat |"* EDIT *" txprint
|	zpe ype xpe "x:%a y:%a z:%a" txprint txcr
	'objs p8.cnt "%d" txprint txcr
	|objsel "     %d" txprint
	|zview "%a" txprint txcr
	;
	
:savelevel	
	savemap
	'level 1024 "level.map" infile save | fcn
	;
:loadlevel
	'level "level.map" infile load drop | fn -t
	loadmap
	;
	
:+opo
	14 0 0 'vnpco +obj ;
	
:+compa
	1 0 0 'vnpcc +obj ;
		
:selobjs		
	dup 'selobj ! ;
	
:objtipo
	a> .vexe @ 
	'vball =? ( "balon" nip ; )
	'vnpco =? ( "Oponente" nip ; )
	|'vnpco =? ( "balon" nip ; )
	"Compa" nip
	;
	
:objinfo
	selobj 'objs p8.adr >a
	objtipo uiLabelr
	a> .y d@ a> .x d@ "%a %a" sprint uiLabelr
	;
		
:edit
	vupdate
	0 cls	

	|movecam
	escena
	|'vexe 'objs p8.mapv 
	lv.redraw
	hudEdit
	
	uiStart
	uiZoneW 
	'EdDwn uiDwn
	'EdSel uiSel
	'EdUp uiUp
	
	0.2 %w uiE
	8 4 uiPad
	"* EDIT *" uiLabelC
	stSucc
	[ 'play sdlshow ; ] "PLAY" uiRBtn
	'savelevel "SAVE" uiRBtn
	stLink
	ui--
	'+opo "+ Opone" uiRBtn
	'+compa "+ Compa" uiRBtn
	ui--
	objinfo
	
	0.2 %w uiO
	stDark
	0 ( 'objs p8.cnt <?
		selobj =? ( stLigt )
		'selobjs over "%d:" sprint uiRBtn
		selobj =? ( stDark )
		1+ ) drop
	
	uiEnd	
	
	
	sdlRedraw
	sdlkey
	>esc< =? ( exit )

	<f1> =? ( 'play sdlshow )
	<f2> =? ( savelevel )
	<f3> =? ( loadlevel )
	<f4> =? ( resetmap )
	drop
	;


	
: 
	"monofutbol" 1024 600 SDLinit
	
	"media/ttf/VictorMono-Bold.ttf" 22 txload txfont
	
	"cancha.png" infile loadimg 'imgcancha ! | 645x942
	80 48 "arcos.png" infile ssload 'imgarco !
	32 32  "sprfutbol.png" infile ssload 'imgspr !
	
	64 vaini	
	64 'objs p8.ini
	
	resetmap
	'edit sdlshow
	
	|loadlevel
	|'play sdlshow
	

	;