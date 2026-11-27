^r3/lib/rand.r3
^r3/lib/sdl2gfx.r3
^r3/util/varanim.r3
^r3/util/txfont.r3
 
#imgspr

#xp 40.0 #yp 100.0 | jugador
#vxp #vyp

#xs #ys				| bala

#xa 500.0 #ya 130.0	| enemigo

#xss #yss #nss		| explosion

:player
	yp vyp + 10.0 max sh 40 - fix. min 'yp !
	xp vxp + 40.0 max sw 400 - fix. min 'xp !
	xp int. yp int. 
	4.0 12 imgspr sspritez
	;

:explode
	xss 0? ( drop ; ) drop
	xss yss 
	4.0
	nss int. 6 +
	imgspr sspritez

	-1 'xss +!
	0.2 'nss +!
	nss 3.5 >? ( 0 'xss ! ) drop
	;

:+explode
	xa int. 10 - 'xss !
	ya int. 10 - 'yss !
	0 'nss !
	;

:newovni
	500.0 randmax 50.0 + 'ya !
	sw fix. 'xa ! ;

:hit??
	xa int. xs -
	ya int. ys - distfast
	20 >? ( drop ; ) drop
	0 'xs !
	+explode
	newovni
	;

:shoot
	xs 0? ( drop ; ) drop
	8 'xs +!
	xs sw >? ( 0 'xs ! drop ; ) drop
	$ffffff color
	xs ys 10 4 frect
	hit??
	;

:+shoot
	xs 1? ( drop ; ) drop
	yp int. 'ys !
	xp int. 30 + 'xs ! ;

:ovni | --
	3.0 randmax 1.5 - 'ya +!
	-2.0 'xa +!
	xa -10.0 <? ( newovni ) drop
	xa int. ya int. 
	4.0 
	2 msec 7 >> $3 and +
	imgspr sspritez ;

:info
	$ffff4c txrgb
	10 10 txat "Disparo" txprint
	790 10 txat yp xp "%a %a" txprintr
	;
	
:game
	timer.
	0 cls
	
	player
	shoot
	ovni
	explode
	info
	SDLredraw

	SDLkey
	>esc< =? ( exit )
	<up> =? ( -2.0 'vyp ! ) >up< =? ( 0 'vyp ! )
	<dn> =? ( 2.0 'vyp ! ) >dn< =? ( 0 'vyp ! )
	<le> =? ( -2.0 'vxp ! ) >le< =? ( 0 'vxp ! )
	<ri> =? ( 2.0 'vxp ! ) >ri< =? ( 0 'vxp ! )
	<spc> =? ( +shoot )
	drop
	;

:	
	"disparos" 800 600 SDLinit
	"media/ttf/VictorMono-Bold.ttf" 32 txload txfont		
	16 16 "media/img/manual.png" ssload 'imgspr !
	timer<
	'game SDLshow
	;
