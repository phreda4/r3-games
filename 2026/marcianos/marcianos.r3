| Juego 
| PHRDA 2026
^r3/lib/rand.r3
^r3/lib/sdl2gfx.r3
^r3/util/varanim.r3
^r3/util/arr16.r3
^r3/util/immi.r3

#imgspr
#imgfondo

#xfondo 400.0

#ajug
#xp 140.0 #yp 200.0
#vxp #vyp
#axp

#xs #ys
#xa 500.0 #ya 130.0

#aene

#afx 0 0 
#aobjs 0 0
#ashoot 0 0

:.exe 0 ncell+ ;
:.x 1 ncell+ ;
:.y 2 ncell+ ;
:.vx 3 ncell+ ;
:.vy 4 ncell+ ;
:.ani 5 ncell+ ;
:.end :.exe 6 ncell+ ; | union

|---- fx
:+fx | x y end ani vx vy --
	'afx p! >a
	a> .vy ! a> .vx !
	a> .ani ! a> .end !
	a> .y ! a> .x ! 
	;
	
:vfx | adr -- adr
	dup >a
	a> .vx @ a> .x +!
	a> .vy @ a> .y +!

	a> .x @ int. a> .y @ int. 
	4.0
	a> .ani dup ani+timer!
	@ aniFrame | frame
	a> .end @ <? ( imgspr sspritez ; )
	
	4drop
	dup 'afx p.del
	;

	
:+explosion | x y --
	16 
	11 6 15.0 aniInit 
	0 -1.8
	+fx ;
	
|-------- enemigos
:+obj | x y ani 'exe --
	'aobjs p! >a
	a> .exe !
	a> .ani ! 
	a> .y ! a> .x ! 
	;

:vobj | adr -- adr
	dup >a
	vxp neg a> .x +!
	a> .x @ int. a> .y @ int. 
	4.0
	a> .ani dup ani+timer!
	@ aniFrame | frame
	imgspr sspritez	
	a> .exe @ 0? ( drop ; ) ex ;
	
:+piedra	
	850.0 
	150.0 450.0 randminmax
	22 0 0.0 aniInit | ini cnt fps -- V
	0 +obj | x y ani vx vy 'exe --
	;

:+mancha
	850.0 
	150.0 450.0 randminmax
	20 0 0.0 aniInit | ini cnt fps -- V
	0 +obj | x y ani vx vy 'exe --
	;
	
#xdif	
:oleada
	vxp 'xdif +!
	xdif 200.0 <? ( drop ; ) drop
	50.0 randmax 'xdif !
	8 randmax 
	1 =? ( +mancha ) 
	2 =? ( +piedra )
	drop ;
	
:newovni
	500.0 randmax 50.0  + 'ya !
	sw fix. 'xa ! 
	;

:hit??
	xa int. xs -
	ya int. ys - distfast
	20  >? ( drop ; ) drop
	0 'xs !
	|+explode 
	xa ya +explosion
	newovni 
	;

|-------- disparos
:+shoot | x y --
	'ashoot p! >a
	a> .y ! a> .x ! 
	;

:vshoot | adr -- adr
	dup >a
	8.0 a> .x +!

	$ffffff color 
	a> .x @ int. a> .y @ int. 
	10 4 frect
	
	a> .x @ int. sw <? ( drop ; ) drop
	dup 'ashoot p.del
	;

:ovni | --
	'aene ani+timer! 
	
	3.0 randmax 1.5 - 'ya +!
	-2.0 'xa +!
	xa -10.0 <? ( newovni ) drop
	xa int. ya int.
	4.0
	aene aniFrame
	imgspr sspritez 
	;

|------ jugador
#plrot

:player
	'ajug ani+timer! 
	yp vyp + 'yp !
	
	xp int. yp int.
	plrot
	4.0 
	ajug aniFrame
	imgspr sspriterz 
	
	10 randmax 1? ( drop ; ) drop
	rand $300 and $100 - 'plrot !
	;

|--------- pantalla
:info 
	$ffff4c txrgb
	10 10 txat "disparo" txprint 
	790 10 txat yp xp "%a %a" txprintr
	;


:fondo
	xfondo int. 
	dup sh 2/ 4.0 imgfondo spritez
	800 + sh 2/ 4.0 imgfondo spritez
	
	vxp axp + 0.8 max 5.0 min 'vxp !
	xfondo vxp - -400.0 <? ( 800.0 + ) 'xfondo !
	;
	
	
:game 
	oleada
	vupdate
	$5a5a5a cls

	fondo	
	ovni 
	
	'vobj 'aobjs p.mapv
	'vshoot 'ashoot p.mapv
	'vfx 'afx p.mapv
	player 
	
	info
	
	sdlredraw
	sdlkey
	>esc< =? ( exit )
	<up> =? ( -2.0 'vyp ! ) >up< =? ( 0 'vyp ! )
	<dn> =? ( 2.0 'vyp ! )  >dn< =? ( 0 'vyp ! )
	<le> =? ( -0.1 'axp ! ) >le< =? ( 0 'axp ! )
	<ri> =? ( 0.1 'axp ! )  >ri< =? ( 0 'axp ! )
	<spc> =? ( xp yp +shoot )
|	<f1> =? ( +o )
	drop
	;

:
"marcianos" 800 600 sdlinit
"media/ttf/victormono-bold.ttf"
32 txload txfont
32 32 "r3/marcianos/carros.png" ssload 'imgspr !
"r3/marcianos/calle.png" loadimg 'imgfondo !
10 vaini
128 'afx p.ini
128 'aobjs p.ini
128 'ashoot p.ini

0 3 7.0 aniInit | ini cnt fps -- V
'ajug !

5 5 8.0 aniInit | ini cnt fps -- V
'aene !

'game sdlshow
;
