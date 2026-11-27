| fisica pelota de futbol
| PHREDA 2026

|- exported
##ballxp ##ballyp ##ballzp
##ballvx ##ballvy ##ballvz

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

:dnorm
	- neg 27 /.
	-1.0 clampMin 1.0 clampMax ;

:calcdxdy | xv yv --
	|ballxp ballyp toview
	py1 dnorm 'hy !
	px1 dnorm 'hx !
	hx dup *. hy dup *. + sqrt. 
	1.0 <=? ( drop ; ) 1.0 swap /.
	dup hx *. 'hx ! hy *. 'hy !
	;

::kickline | x1 y1 x2 y2 --
	'py2 ! 'px2 !
	'py1 ! 'px1 !
	
::kickdxdy | -- 
	px1 px2 - 
	py1 py2 -
	2dup dist 0.05 * -rot 
	dir2vec | pot dirx diry
	
	px1 py1 	| center
	calcdxdy
	
	hx pick2 *. hy pick2 *. + 
	hy pick3 *. hx pick3 *. - 
	'hx ! 'hy !
:calcvelball	
	dup  hy *. KSPIN *. neg 'sx +!   | -diry*hy*K
	over hy *. KSPIN *. 'sy +!       |  dirx*hy*K
	hx neg KSPIN *. 'sz +!           | -hx*K
	pick2 
	*. 'ballvy +! 
	*. 'ballvx +!
	hy 8.0 *. -6.0 + 'ballvz +!
	;
	
::kickball | pot angle --
	sincos swap
	0 'hx ! 0 'hy !
	calcvelball
	;
	
::resetball
	0 'ballvx !  0 'ballvy !  0 'ballvz !
	0 'sx !  0 'sy !  0 'sz !
	0 'ballzp !
	;
	
:recalcv | vel -- vel
	0.0001 <? ( drop 1.0 0 0 GRAVITY ; ) 
	|1.0 swap sqrt. KDRAG *. -	| DRAG_STEP
	|0 max
	drop 0.98
	
    sz ballvy *. sy ballvz *. - KMAGNUS *. | ax
	sx ballvz *. sz ballvx *. - KMAGNUS *. | ay
	sy ballvx *. sx ballvy *. - KMAGNUS *. GRAVITY + | az
	;
	
::updateball
	ballvx dup *.
	ballvy dup *. +
	ballvz dup *. +
	recalcv | drag ax ay az
	
	pick3 ballvz *. + 'ballvz !
	pick2 ballvy *. + 'ballvy !
	swap ballvx *. + 'ballvx !
	
	ballvx 'ballxp +!
	ballvy 'ballyp +!
	ballvz 'ballzp +!

	sx SPIN_DECAY *. 'sx !
	sy SPIN_DECAY *. 'sy !
	sz SPIN_DECAY *. 'sz !

	ballzp 
	-? ( 
		0 'ballzp !
		ballvx BOUNCE_T *. 'ballvx !
		ballvy BOUNCE_T *. 'ballvy !	
		ballvz BOUNCE_N *. 'ballvz !
		) 
	drop 
	;

