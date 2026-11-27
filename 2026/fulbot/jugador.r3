| fulbot.r3
| Simulacion de jugador de futbol con pelota y oponente simple.
| Traduccion de fulbot.c (version corregida) a R3Forth.
|
| Convenciones de memoria:
|   Todos los structs son bloques de qwords (8 bytes cada campo).
|   Los punteros a struct se pasan en el stack y se acceden por offset.
|   Los vectores vec3 ocupan 3 qwords = 24 bytes.
|   Los angulos son en TURNS (0.0..1.0 = 0..360 grados), no radianes.
|
| Layout de structs:
|   Player  (11 campos x 8 = 88 bytes)
|     +0  pos.x  +8  pos.y  +16 pos.z
|     +24 vel.x  +32 vel.y  +40 vel.z
|     +48 yaw
|     +56 is_on_ground
|     +64 is_sliding
|     +72 height
|     +80 kick_anim_timer
|
|   Ball    (6 campos x 8 = 48 bytes)
|     +0  pos.x  +8  pos.y  +16 pos.z
|     +24 vel.x  +32 vel.y  +40 vel.z
|
|   Opponent (8 campos x 8 = 64 bytes)
|     +0  pos.x  +8  pos.y  +16 pos.z
|     +24 vel.x  +32 vel.y  +40 vel.z
|     +48 yaw
|     +56 t

^r3/lib/math.r3
^r3/lib/console.r3

| ======================== CONSTANTES ========================

| Jugador
#PLAYER_HEIGHT_STAND  1.70
#PLAYER_HEIGHT_SLIDE  0.90
#PLAYER_RADIUS        0.40
#PLAYER_MASS          75.0
#GRAVITY              9.81
#JUMP_IMPULSE         5.0
#WALK_ACCEL           12.0
#GROUND_FRICTION      8.0
#AIR_CONTROL          0.3
#TURN_SPEED           3.0    | turns / segundo
#KICK_RANGE           0.8

| Pelota
#BALL_RADIUS          0.11
#BALL_MASS            0.43
#BALL_RESTITUTION     0.65
#BALL_FRICTION        0.35

| Oponente
#OPPONENT_RADIUS      0.45
#OPPONENT_MASS        80.0
#OPPONENT_SPEED       2.0    | en unidades fijas por segundo

| Campo (en fixed-point)
#FIELD_X_MIN         -15.0
#FIELD_X_MAX          15.0
#FIELD_Z_MIN         -20.0
#FIELD_Z_MAX          20.0

| Patadas
#KICK1_IMPULSE        12.0
#KICK2_IMPULSE         8.0
#KICK_ANIM_DURATION    0.2

| Bits de input (igual que la version C corregida)
#KEY_FWD      1       | bit 0
#KEY_BACK     2       | bit 1
#KEY_TURN_L   4       | bit 2
#KEY_TURN_R   8       | bit 3
#KEY_JUMP     16      | bit 4
#KEY_KICK1    32      | bit 5
#KEY_KICK2    64      | bit 6
#KEY_SLIDE    128     | bit 7
#KEY_STRAFE_L 256     | bit 8
#KEY_STRAFE_R 512     | bit 9

| ======================== OFFSETS DE STRUCT ========================
| Accesores para Player (p = puntero base)

:p.px     ;               | p -- &pos.x
:p.py     8 + ;           | p -- &pos.y
:p.pz     16 + ;          | p -- &pos.z
:p.vx     24 + ;          | p -- &vel.x
:p.vy     32 + ;          | p -- &vel.y
:p.vz     40 + ;          | p -- &vel.z
:p.yaw    48 + ;          | p -- &yaw
:p.gnd    56 + ;          | p -- &is_on_ground
:p.sld    64 + ;          | p -- &is_sliding
:p.h      72 + ;          | p -- &height
:p.kanim  80 + ;          | p -- &kick_anim_timer

| Accesores para Ball (b = puntero base)
:b.px     ;               | b -- &pos.x
:b.py     8 + ;
:b.pz     16 + ;
:b.vx     24 + ;
:b.vy     32 + ;
:b.vz     40 + ;

| Accesores para Opponent (o = puntero base)
:o.px     ;
:o.py     8 + ;
:o.pz     16 + ;
:o.vx     24 + ;
:o.vy     32 + ;
:o.vz     40 + ;
:o.yaw    48 + ;
:o.t      56 + ;

| ======================== STRUCTS EN MEMORIA ========================

#player  * 88    | Player  = 11 qwords
#ball    * 48    | Ball    =  6 qwords
#opponent * 64   | Opponent = 8 qwords

| ======================== HELPERS DE ACCESO ========================
| Leer/escribir campo de struct: addr campo-offset -- value / value addr campo-offset

| helpers para pos/vel del jugador (shorthand)
:p@  | 'struct offset -- val  ;  @
:p!  | val 'struct offset --  ;  + ! ;

| ======================== INICIALIZACION ========================

:player_init | --
    PLAYER_HEIGHT_STAND 'player p.py !
    0.0 'player p.px !
    0.0 'player p.pz !
    0.0 'player p.vx !
    0.0 'player p.vy !
    0.0 'player p.vz !
    0.0 'player p.yaw !
    1   'player p.gnd !    | is_on_ground = 1
    0   'player p.sld !
    PLAYER_HEIGHT_STAND 'player p.h !
    0.0 'player p.kanim ! ;

:ball_init | --
    5.0  'ball b.px !
    BALL_RADIUS 'ball b.py !
    2.0  'ball b.pz !
    0.0  'ball b.vx !
    0.0  'ball b.vy !
    0.0  'ball b.vz ! ;

:opponent_init | --
    -4.0 'opponent o.px !
    PLAYER_HEIGHT_STAND 'opponent o.py !
    3.0  'opponent o.pz !
    0.0  'opponent o.vx !
    0.0  'opponent o.vy !
    0.0  'opponent o.vz !
    0.0  'opponent o.yaw !
    0.0  'opponent o.t ! ;

| ======================== MATH HELPERS ========================

| Longitud de vector 2D (x,z) en fixed-point
:v2len_xz | x z -- len
    dup *. swap dup *. + sqrt. ;

| Clamp de velocidad al tocar pared:
| si vel tiene el mismo signo que la direccion de penetracion, zeroearlo.
| usamos: si vel < 0 => clampeamos a 0 (venia empujando)
:vel_clamp_neg | val -- val|0
    dup -? ( drop 0 ) ;

:vel_clamp_pos | val -- val|0
    dup +? ( 0? ( ) drop 0 ) ;

| mejor directo en cada caso con -? y +?

| ======================== DIRECCION FORWARD DEL JUGADOR ========================
| Dado el yaw (en turns), calcula (sin, cos) que equivale al forward (x, z).
| En el C: forward.x = sin(yaw), forward.z = cos(yaw)
| En R3Forth: yaw sincos => sin cos (cos=TOS, sin=NOS)
| forward = (sin(yaw), cos(yaw)) en el plano XZ

| ( -- fwd_x fwd_z ) usando yaw del jugador global
:player_forward | -- fwd_x fwd_z
    'player p.yaw @ sincos ;   | -- sin cos   (sin=fwd_x, cos=fwd_z)

| right = (-fwd_z, fwd_x)
| ( fwd_x fwd_z -- right_x right_z )
:forward_to_right | fwd_x fwd_z -- right_x right_z
    swap neg swap ;            | -fwd_z fwd_x

| ======================== COLISION ESFERA-ESFERA ========================
|
| resolve_sphere_collision
| ( 'p1 'v1 r1 m1 'p2 'v2 r2 m2 restitution friction -- )
|
| Trabaja con punteros a vec3 de posicion y velocidad.
| Cada vec3 = 3 qwords: x=+0, y=+8, z=+16
|
| Variables temporales para la colision:

#coll_dx  0.0    | delta x
#coll_dy  0.0    | delta y
#coll_dz  0.0    | delta z
#coll_dist 0.0   | distancia
#coll_dirx 0.0
#coll_diry 0.0
#coll_dirz 0.0
#coll_overlap 0.0
#coll_vrelx 0.0
#coll_vrely 0.0
#coll_vrelz 0.0
#coll_vn    0.0
#coll_imp_n 0.0
#coll_vtx   0.0
#coll_vty   0.0
#coll_vtz   0.0
#coll_vt    0.0
#coll_fi    0.0  | fric_imp

| Punteros guardados para acceso en sub-palabras
#cp1 0  #cv1 0  #cr1 0.0  #cm1 0.0
#cp2 0  #cv2 0  #cr2 0.0  #cm2 0.0
#crest 0.0  #cfric 0.0

:resolve_sphere_collision
    | 'p1 'v1 r1 m1 'p2 'v2 r2 m2 restitution friction --
    'cfric !
    'crest !
    'cm2 !  'cr2 !  'cv2 !  'cp2 !
    'cm1 !  'cr1 !  'cv1 !  'cp1 !

    | delta = p2 - p1
    cp2 @    cp1 @    - 'coll_dx !
    cp2 8 +@ cp1 8 +@ - 'coll_dy !
    cp2 16 +@ cp1 16 +@ - 'coll_dz !

    | dist = len(delta)
    coll_dx dup *. coll_dy dup *. + coll_dz dup *. + sqrt. 'coll_dist !

    | min_dist = r1 + r2
    cr1 cr2 +

    | if dist >= min_dist => no colision
    coll_dist >=? ( drop ; )
    drop  | queda min_dist en stack, lo usamos para overlap

    | FIX: guard dist ≈ 0 => dir arbitraria (0,1,0)
    coll_dist 65536 <?  | 65536 = 1.0 en fixed-point = 1e-5 aprox con 16bits
    ( drop
        0.0 'coll_dirx !   1.0 'coll_diry !   0.0 'coll_dirz !
        0.0 'coll_dist !
    ; )
    drop
    | dir = delta / dist
    1.0 coll_dist /. >r
    coll_dx r@ *. 'coll_dirx !
    coll_dy r@ *. 'coll_diry !
    coll_dz r>  *. 'coll_dirz !

    | overlap = min_dist - dist  (min_dist ya fue calculado como r1+r2, lo recalculamos)
    cr1 cr2 + coll_dist - 'coll_overlap !

    | Separar: p1 -= dir * overlap * (m2/(m1+m2))
    |          p2 += dir * overlap * (m1/(m1+m2))
    cm1 cm2 + >r
    coll_overlap cm2 *. r@ /. >r    | factor1 = overlap * m2 / total
        cp1    coll_dirx r@ *. - swap !
        cp1 8 + @ coll_diry r@ *. - swap !
        cp1 16 + @ coll_dirz r> *. - swap !
    r>                               | total_m
    coll_overlap cm1 *. swap /. >r  | factor2 = overlap * m1 / total
        cp2    coll_dirx r@ *. + swap !
        cp2 8 + @ coll_diry r@ *. + swap !
        cp2 16 + @ coll_dirz r> *. + swap !

    | vrel = v2 - v1
    cv2 @    cv1 @    - 'coll_vrelx !
    cv2 8 +@ cv1 8 +@ - 'coll_vrely !
    cv2 16 +@ cv1 16 +@ - 'coll_vrelz !

    | vn = dot(vrel, dir)
    coll_vrelx coll_dirx *.
    coll_vrely coll_diry *. +
    coll_vrelz coll_dirz *. + 'coll_vn !

    | if vn >= 0 => ya se separan
    coll_vn +? ( 0? ( ; ) ; )

    | inv_m = 1/m1 + 1/m2
    1.0 cm1 /. 1.0 cm2 /. + >r

    | imp_n = -(1 + restitution) * vn / inv_m
    1.0 crest + coll_vn *. neg r> /. 'coll_imp_n !

    | v1 -= dir * imp_n / m1
    coll_imp_n cm1 /. >r
    cv1    coll_dirx r@ *. - swap !
    cv1 8 + @ coll_diry r@ *. - swap !
    cv1 16 + @ coll_dirz r> *. - swap !

    | v2 += dir * imp_n / m2
    coll_imp_n cm2 /. >r
    cv2    coll_dirx r@ *. + swap !
    cv2 8 + @ coll_diry r@ *. + swap !
    cv2 16 + @ coll_dirz r> *. + swap !

    | Friccion tangencial clampada al cono de Coulomb
    | vrel2 = v2 - v1  (post-normal)
    cv2 @    cv1 @    - 'coll_vrelx !
    cv2 8 +@ cv1 8 +@ - 'coll_vrely !
    cv2 16 +@ cv1 16 +@ - 'coll_vrelz !

    | vt_vec = vrel2 - dir * dot(vrel2, dir)
    coll_vrelx coll_dirx *.
    coll_vrely coll_diry *. +
    coll_vrelz coll_dirz *. + >r   | dot2

    coll_vrelx coll_dirx r@ *. - 'coll_vtx !
    coll_vrely coll_diry r@ *. - 'coll_vty !
    coll_vrelz coll_dirz r> *. - 'coll_vtz !

    | vt = len(vt_vec)
    coll_vtx dup *. coll_vty dup *. + coll_vtz dup *. + sqrt. 'coll_vt !

    | if vt < epsilon => sin friccion tangencial
    coll_vt 65536 <?  ( drop ; )  drop

    | max_fric_imp = friction * imp_n
    cfric coll_imp_n *. >r

    | fric_imp = min(vt / inv_m, max_fric_imp)
    | inv_m = 1/m1 + 1/m2
    1.0 cm1 /. 1.0 cm2 /. +
    coll_vt swap /. r> min 'coll_fi !

    | fric_dir = -vt_vec / vt
    1.0 coll_vt /. neg >r
    coll_vtx r@ *. 'coll_dirx !
    coll_vty r@ *. 'coll_diry !
    coll_vtz r>  *. 'coll_dirz !

    | v1 -= fric_dir * fi / m1
    coll_fi cm1 /. >r
    cv1    coll_dirx r@ *. - swap !
    cv1 8 + @ coll_diry r@ *. - swap !
    cv1 16 + @ coll_dirz r> *. - swap !

    | v2 += fric_dir * fi / m2
    coll_fi cm2 /. >r
    cv2    coll_dirx r@ *. + swap !
    cv2 8 + @ coll_diry r@ *. + swap !
    cv2 16 + @ coll_dirz r> *. + swap ! ;

| Shorthand: @+ con offset (lee qword en addr+offset)
| R3Forth: addr offset + @ 
| Usamos este patron directamente en el codigo, sin macro.

| ======================== ACTUALIZACION DEL JUGADOR ========================

:player_update | keys dt --
    >r  | R: dt    TOS: keys

    | --- 1. Barrida ---
    dup KEY_SLIDE and 1?
    ( | entrando en slide?
        'player p.sld @ 0?
        ( 'player p.gnd @ 1?
          ( 1 'player p.sld !
            PLAYER_HEIGHT_SLIDE 'player p.h !
            PLAYER_HEIGHT_SLIDE 'player p.py !
          )
        )
    ; )
    | sin slide: salir de slide?
    'player p.sld @ 1?
    ( 0 'player p.sld !
      PLAYER_HEIGHT_STAND 'player p.h !
      PLAYER_HEIGHT_STAND 'player p.py !
    )

    | --- 2. Rotacion ---
    | TURN_SPEED * dt en turns/segundo, ya es fixed-point directo
    r@ TURN_SPEED *. >r   | R: dt  R: turn_delta (TURN_SPEED*dt)

    over KEY_TURN_L and 1?
    ( 'player p.yaw @ r@ + 'player p.yaw ! )
    over KEY_TURN_R and 1?
    ( 'player p.yaw @ r@ - 'player p.yaw ! )

    r> drop  | descarta turn_delta
    | r@ sigue siendo dt

    | --- 3. Movimiento ---
    | forward = (sin(yaw), cos(yaw))  en turns
    player_forward  | -- fwd_x fwd_z
    'player p.yaw @
    forward_to_right  | -- fwd_x fwd_z right_x right_z
    | stack: fwd_x fwd_z right_x right_z

    | acumular move_x, move_z
    0.0 0.0  | move_x move_z

    | keys esta en stack debajo de todo, lo recuperamos con pick
    | stack: fwd_x fwd_z right_x right_z move_x move_z  keys(pick5)
    pick5  | keys

    dup KEY_FWD and 1?
    ( pick4 'player p.vx @ +  | move_x += fwd_x  -- pero son locales
      | En R3Forth no hay variables locales: usamos el stack.
      | Reordenamos: ( fwd_x fwd_z rx rz mx mz keys -- fwd_x fwd_z rx rz mx' mz' keys )
      | move_x += fwd_x: mx es pick2 arriba de keys
      | Este manejo es complejo en stack puro; usamos variables temporales.
    )
    drop

    | Uso de variables temporales para el vector de movimiento:
    #move_x 0.0
    #move_z 0.0
    #fwd_x  0.0
    #fwd_z  0.0
    #rgt_x  0.0
    #rgt_z  0.0

    | Esto no funciona bien con # dentro de una palabra (las vars son globales en R3Forth).
    | En R3Forth las variables #var son globales al archivo.
    | Las definimos fuera de la palabra.
    drop drop drop drop   | limpiar fwd y right del stack
    ;

| ======================== REDESIGN: variables globales de trabajo ========================
|
| En R3Forth no hay variables locales. Usamos globales de trabajo por funcion.
| Se nombran con prefijo del modulo para evitar colision.

| Variables de trabajo para player_update
#pu_keys   0
#pu_dt     0.0
#pu_mx     0.0    | move_x
#pu_mz     0.0    | move_z
#pu_fwdx   0.0
#pu_fwdz   0.0
#pu_rgtx   0.0
#pu_rgtz   0.0
#pu_len    0.0
#pu_ctrl   0.0
#pu_fric   0.0
#pu_turn   0.0

| Variables de trabajo para ball_update
#bu_dt     0.0

| Variables de trabajo para opponent_update
#ou_dt     0.0
#ou_angle  0.0
#ou_len    0.0

| ======================== PLAYER UPDATE (version correcta) ========================

:player_update | keys dt --
    'pu_dt !  'pu_keys !

    | --- 1. Barrida ---
    pu_keys KEY_SLIDE and 0?
    ( | quiere salir de slide
        'player p.sld @ 1?
        ( 0 'player p.sld !
          PLAYER_HEIGHT_STAND 'player p.h !
          PLAYER_HEIGHT_STAND 'player p.py !
        )
    ; )
    | quiere entrar en slide
    'player p.sld @ 0?
    ( 'player p.gnd @ 1?
      ( 1 'player p.sld !
        PLAYER_HEIGHT_SLIDE 'player p.h !
        PLAYER_HEIGHT_SLIDE 'player p.py !
      )
    )

    | --- 2. Rotacion (en turns) ---
    TURN_SPEED pu_dt *. 'pu_turn !
    pu_keys KEY_TURN_L and 1?
    ( pu_turn 'player p.yaw +! )
    pu_keys KEY_TURN_R and 1?
    ( pu_turn neg 'player p.yaw +! )

    | --- 3. Movimiento ---
    | forward = (sin(yaw), cos(yaw))
    'player p.yaw @ sincos   | -- sin cos   (sin=NOS=fwdx, cos=TOS=fwdz)
    'pu_fwdz !  'pu_fwdx !
    | right = (-fwdz, fwdx)
    pu_fwdz neg 'pu_rgtx !
    pu_fwdx     'pu_rgtz !

    0.0 'pu_mx !   0.0 'pu_mz !

    pu_keys KEY_FWD and 1?
    ( pu_fwdx 'pu_mx +!   pu_fwdz 'pu_mz +! )
    pu_keys KEY_BACK and 1?
    ( pu_fwdx neg 'pu_mx +!   pu_fwdz neg 'pu_mz +! )
    pu_keys KEY_STRAFE_R and 1?
    ( pu_rgtx 'pu_mx +!   pu_rgtz 'pu_mz +! )
    pu_keys KEY_STRAFE_L and 1?
    ( pu_rgtx neg 'pu_mx +!   pu_rgtz neg 'pu_mz +! )

    | Normalizar vector de movimiento
    pu_mx pu_mz v2len_xz 'pu_len !
    pu_len 65536 >?   | > 1e-5 (epsilon en fixed-point)
    ( 1.0 pu_len /. >r
      pu_mx r@ *. 'pu_mx !
      pu_mz r> *. 'pu_mz !
    )
    drop

    | control = is_on_ground ? 1.0 : AIR_CONTROL
    'player p.gnd @ 1?
    ( 1.0 'pu_ctrl ! )
    ( AIR_CONTROL 'pu_ctrl ! )

    | vel.x += move_x * WALK_ACCEL * control * dt
    pu_mx WALK_ACCEL *. pu_ctrl *. pu_dt *. 'player p.vx +!
    pu_mz WALK_ACCEL *. pu_ctrl *. pu_dt *. 'player p.vz +!

    | Friccion de suelo
    'player p.gnd @ 1?
    ( 1.0 GROUND_FRICTION pu_dt *. - 'pu_fric !
      pu_fric 0.0 max 'pu_fric !
      'player p.vx @ pu_fric *. 'player p.vx !
      'player p.vz @ pu_fric *. 'player p.vz !
      | Dead zone
      'player p.vx @ abs 3276 <?   | 3276 ~ 0.05 en fixed-point
      ( 0.0 'player p.vx ! )
      drop
      'player p.vz @ abs 3276 <?
      ( 0.0 'player p.vz ! )
      drop
    )

    | --- 4. Salto ---
    pu_keys KEY_JUMP and 1?
    ( 'player p.gnd @ 1?
      ( 'player p.sld @ 0?
        ( JUMP_IMPULSE 'player p.vy !
          0 'player p.gnd !
        )
      )
    )

    | --- 5. Gravedad ---
    GRAVITY pu_dt *. neg 'player p.vy +!

    | --- 6. Integrar posicion ---
    'player p.vx @ pu_dt *. 'player p.px +!
    'player p.vy @ pu_dt *. 'player p.py +!
    'player p.vz @ pu_dt *. 'player p.pz +!

    | --- 7. Colision con suelo ---
    'player p.py @  'player p.h @  <?    | pos.y < height ?
    ( 'player p.h @ 'player p.py !
      0.0 'player p.vy !
      1 'player p.gnd !
    ; )
    drop
    | sigue en el aire
    0 'player p.gnd !

    | --- 8. Limites del campo con zeroing de velocidad ---
    'player p.px @ PLAYER_RADIUS - FIELD_X_MIN <?
    ( FIELD_X_MIN PLAYER_RADIUS + 'player p.px !
      'player p.vx @ -? ( 0.0 'player p.vx ! )  drop
    )
    drop
    'player p.px @ PLAYER_RADIUS + FIELD_X_MAX >?
    ( FIELD_X_MAX PLAYER_RADIUS - 'player p.px !
      'player p.vx @ +? ( 0? ( ) 0.0 'player p.vx ! )  drop
    )
    drop
    'player p.pz @ PLAYER_RADIUS - FIELD_Z_MIN <?
    ( FIELD_Z_MIN PLAYER_RADIUS + 'player p.pz !
      'player p.vz @ -? ( 0.0 'player p.vz ! )  drop
    )
    drop
    'player p.pz @ PLAYER_RADIUS + FIELD_Z_MAX >?
    ( FIELD_Z_MAX PLAYER_RADIUS - 'player p.pz !
      'player p.vz @ +? ( 0? ( ) 0.0 'player p.vz ! )  drop
    )
    drop

    | --- 9. Timer de animacion de patada ---
    'player p.kanim @ 0.0 >?
    ( 'player p.kanim @ pu_dt - 0.0 max 'player p.kanim ! )
    drop ;

| ======================== BALL UPDATE ========================

:ball_update | dt --
    'bu_dt !

    | Gravedad
    GRAVITY bu_dt *. neg 'ball b.vy +!

    | Integrar
    'ball b.vx @ bu_dt *. 'ball b.px +!
    'ball b.vy @ bu_dt *. 'ball b.py +!
    'ball b.vz @ bu_dt *. 'ball b.pz +!

    | Suelo
    'ball b.py @ BALL_RADIUS <?
    ( BALL_RADIUS 'ball b.py !
      'ball b.vy @ -?
      ( 'ball b.vy @ neg BALL_RESTITUTION *. 'ball b.vy ! )
      drop
      | Friccion en suelo
      1.0 BALL_FRICTION bu_dt *. - >r
      'ball b.vx @ r@ *. 'ball b.vx !
      'ball b.vz @ r> *. 'ball b.vz !
    )
    drop

    | Paredes X (rebota con signo correcto)
    'ball b.px @ BALL_RADIUS - FIELD_X_MIN <?
    ( FIELD_X_MIN BALL_RADIUS + 'ball b.px !
      'ball b.vx @ -? ( 'ball b.vx @ neg BALL_RESTITUTION *. 'ball b.vx ! )  drop
    )
    drop
    'ball b.px @ BALL_RADIUS + FIELD_X_MAX >?
    ( FIELD_X_MAX BALL_RADIUS - 'ball b.px !
      'ball b.vx @ +? ( 0? ( ) 'ball b.vx @ neg BALL_RESTITUTION *. 'ball b.vx ! )  drop
    )
    drop

    | Paredes Z
    'ball b.pz @ BALL_RADIUS - FIELD_Z_MIN <?
    ( FIELD_Z_MIN BALL_RADIUS + 'ball b.pz !
      'ball b.vz @ -? ( 'ball b.vz @ neg BALL_RESTITUTION *. 'ball b.vz ! )  drop
    )
    drop
    'ball b.pz @ BALL_RADIUS + FIELD_Z_MAX >?
    ( FIELD_Z_MAX BALL_RADIUS - 'ball b.pz !
      'ball b.vz @ +? ( 0? ( ) 'ball b.vz @ neg BALL_RESTITUTION *. 'ball b.vz ! )  drop
    )
    drop ;

| ======================== OPPONENT UPDATE ========================
| Movimiento circular con sincos del tiempo interno.
| angle = t * 0.8  pero en turns: t * 0.8 / (2*pi) ~ t * 0.127
| Usamos 0.127 como factor de escala para turns.
| 0.8 / (2*pi) = 0.12732...  => usamos 0.1273

#OU_TURN_FACTOR  0.1273    | 0.8 / (2*pi) en turns

:opponent_update | dt --
    'ou_dt !

    | t += dt
    ou_dt 'opponent o.t +!

    | angle = t * TURN_FACTOR
    'opponent o.t @ OU_TURN_FACTOR *. 'ou_angle !

    | vel.x = sin(angle) * OPPONENT_SPEED
    | vel.z = cos(angle * 0.7) * OPPONENT_SPEED
    ou_angle sin OPPONENT_SPEED *. 'opponent o.vx !
    ou_angle 0.7 *. cos OPPONENT_SPEED *. 'opponent o.vz !

    | Integrar posicion (solo XZ, oponente no tiene fisica vertical aqui)
    'opponent o.vx @ ou_dt *. 'opponent o.px +!
    'opponent o.vz @ ou_dt *. 'opponent o.pz +!

    | Limites con zeroing de velocidad
    'opponent o.px @ OPPONENT_RADIUS - FIELD_X_MIN <?
    ( FIELD_X_MIN OPPONENT_RADIUS + 'opponent o.px !
      'opponent o.vx @ -? ( 0.0 'opponent o.vx ! )  drop
    )
    drop
    'opponent o.px @ OPPONENT_RADIUS + FIELD_X_MAX >?
    ( FIELD_X_MAX OPPONENT_RADIUS - 'opponent o.px !
      'opponent o.vx @ +? ( 0? ( ) 0.0 'opponent o.vx ! )  drop
    )
    drop
    'opponent o.pz @ OPPONENT_RADIUS - FIELD_Z_MIN <?
    ( FIELD_Z_MIN OPPONENT_RADIUS + 'opponent o.pz !
      'opponent o.vz @ -? ( 0.0 'opponent o.vz ! )  drop
    )
    drop
    'opponent o.pz @ OPPONENT_RADIUS + FIELD_Z_MAX >?
    ( FIELD_Z_MAX OPPONENT_RADIUS - 'opponent o.pz !
      'opponent o.vz @ +? ( 0? ( ) 0.0 'opponent o.vz ! )  drop
    )
    drop

    | Rotacion del oponente hacia donde se mueve: yaw = atan2(vx, vz)
    | atan2 en R3Forth: ( x y -- angle_turns )
    'opponent o.vx @ abs 3276 >?
    'opponent o.vz @ abs 3276 >? or
    ( 'opponent o.vx @ 'opponent o.vz @ atan2 'opponent o.yaw ! )
    drop ;

| ======================== PATADA ========================
| Retorna 1 si conecto, 0 si estaba fuera de rango.
| Variables de trabajo:

#pk_fx    0.0   | foot x
#pk_fz    0.0   | foot z
#pk_dx    0.0   | diff x
#pk_dy    0.0   | diff y
#pk_dz    0.0   | diff z
#pk_dist  0.0
#pk_imp   0.0
#pk_fwdx  0.0
#pk_fwdz  0.0
#pk_len   0.0
#pk_dirx  0.0
#pk_diry  0.0
#pk_dirz  0.0

:player_kick | kick_type -- hit(0/1)
    | Tipo de patada => impulso
    1 =?
    ( KICK1_IMPULSE ; )
    drop KICK2_IMPULSE
    'pk_imp !

    | Pie del jugador = pos.y - height
    'player p.px @        'pk_fx !
    'player p.py @ 'player p.h @ - >r   | foot_y en R
    'player p.pz @        'pk_fz !

    | diff = ball.pos - foot
    'ball b.px @ pk_fx - 'pk_dx !
    'ball b.py @ r@ -    'pk_dy !    | r@ = foot_y
    'ball b.pz @ pk_fz - 'pk_dz !
    r> drop

    | dist = len(diff)
    pk_dx dup *. pk_dy dup *. + pk_dz dup *. + sqrt. 'pk_dist !

    | if dist > KICK_RANGE + BALL_RADIUS => fuera de alcance
    pk_dist KICK_RANGE BALL_RADIUS + >?
    ( drop 0 ; )
    drop

    | Direccion: forward del jugador con leve componente vertical (0.15 turns equivalente)
    | En C: dir = normalize( (fwdx, 0.15, fwdz) )
    'player p.yaw @ sincos   | -- sin cos
    'pk_fwdz !  'pk_fwdx !
    | dir = (fwdx, 0.15, fwdz), normalizado
    pk_fwdx dup *. 0.15 dup *. + pk_fwdz dup *. + sqrt. 'pk_len !
    pk_len 65536 >?
    ( 1.0 pk_len /. >r
      pk_fwdx r@ *. 'pk_dirx !
      0.15    r@ *. 'pk_diry !
      pk_fwdz r> *. 'pk_dirz !
    ; )
    drop
    pk_fwdx 'pk_dirx !   0.15 'pk_diry !   pk_fwdz 'pk_dirz !

    | Aplicar impulso a la pelota: vel += dir * impulse / BALL_MASS
    pk_imp BALL_MASS /. >r
    pk_dirx r@ *. 'ball b.vx +!
    pk_diry r@ *. 'ball b.vy +!
    pk_dirz r> *. 'ball b.vz +!

    | Animacion
    KICK_ANIM_DURATION 'player p.kanim !

    1 ;  | conecto

| ======================== COLISIONES (wrappers simples) ========================
| Pasa punteros a los campos pos y vel de cada struct.

:collide_player_ball | --
    'player p.px  'player p.vx  PLAYER_RADIUS  PLAYER_MASS
    'ball   b.px  'ball   b.vx  BALL_RADIUS    BALL_MASS
    BALL_RESTITUTION  BALL_FRICTION
    resolve_sphere_collision ;

:collide_player_opponent | --
    'player   p.px  'player   p.vx  PLAYER_RADIUS   PLAYER_MASS
    'opponent o.px  'opponent o.vx  OPPONENT_RADIUS  OPPONENT_MASS
    0.5  0.3
    resolve_sphere_collision ;

:collide_opponent_ball | --
    'opponent o.px  'opponent o.vx  OPPONENT_RADIUS  OPPONENT_MASS
    'ball     b.px  'ball     b.vx  BALL_RADIUS      BALL_MASS
    BALL_RESTITUTION  BALL_FRICTION
    resolve_sphere_collision ;

| ======================== DEMO / SIMULACION ========================

#demo_t      0.0
#demo_keys   0
#demo_last   0
#demo_kicked 0
#demo_step   0
#DT          0.0   | dt fijo = 1/60 en fixed-point

| 1/60 en fixed-point = 65536/60 = 1092
#DT_VALUE 1092     | 1/60 como fixed-point 48.16

:demo_input | --
    | Secuencia de inputs simulada, igual que la version C
    demo_t 2.0 <?
    ( KEY_FWD 'demo_keys ! ; )
    drop
    demo_t 3.0 <?
    ( KEY_FWD KEY_TURN_R or 'demo_keys ! ; )
    drop
    demo_t 3.5 <?
    ( KEY_FWD 'demo_keys ! ; )
    drop
    demo_t 4.0 <?
    ( KEY_FWD KEY_STRAFE_R or 'demo_keys ! ; )
    drop
    demo_t 4.2 <?
    ( KEY_FWD 'demo_keys ! ; )
    drop
    demo_t 4.4 <?
    ( KEY_FWD KEY_JUMP or 'demo_keys ! ; )
    drop
    demo_t 5.0 <?
    ( KEY_FWD 'demo_keys ! ; )
    drop
    demo_t 5.2 <?
    ( KEY_FWD KEY_KICK1 or 'demo_keys ! ; )
    drop
    demo_t 6.0 <?
    ( KEY_FWD KEY_SLIDE or 'demo_keys ! ; )
    drop
    0 'demo_keys ! ;

:demo_step_run | --
    | Tiempo
    DT_VALUE 'demo_t +!

    | Input
    demo_input

    | Detectar flanco de patada
    0 'demo_kicked !
    demo_keys KEY_KICK1 and 1?
    ( demo_last KEY_KICK1 and 0?
      ( 1 player_kick 'demo_kicked ! )
    )
    demo_keys KEY_KICK2 and 1?
    ( demo_last KEY_KICK2 and 0?
      ( 2 player_kick demo_kicked or 'demo_kicked ! )
    )
    demo_keys 'demo_last !

    | Actualizar objetos
    demo_keys DT_VALUE player_update
    DT_VALUE ball_update
    DT_VALUE opponent_update

    | Colisiones (sin player-ball si pateo este frame)
    demo_kicked 0?
    ( collide_player_ball )
    drop
    collide_player_opponent
    collide_opponent_ball ;

:demo_print | --
    | Imprime estado cada 60 pasos
    demo_step 60 mod 0?
    ( demo_t int.
      'player p.px @ int.  'player p.py @ int.  'player p.pz @ int.
      'player p.vx @ int.  'player p.vy @ int.  'player p.vz @ int.
      'player p.gnd @  'player p.sld @
      "t=%d | Jugador pos(%d,%d,%d) vel(%d,%d,%d) gnd=%d sld=%d" .print
      'ball b.px @ int.  'ball b.py @ int.  'ball b.pz @ int.
      "  Pelota pos(%d,%d,%d)" .print
      'opponent o.px @ int.  'opponent o.pz @ int.
      "  Oponente pos(%d,_,%d)" .println
    )
    drop ;

: | palabra principal (entry point)
    "=== fulbot.r3 (version R3Forth) ===" .println
    "Simulacion 6 segundos a 60 Hz" .println

    player_init
    ball_init
    opponent_init

    0.0 'demo_t !
    0 'demo_keys !
    0 'demo_last !
    0 'demo_step !

    360 ( 1? 1-
        demo_step_run
        demo_print
        1 'demo_step +!
    ) drop

    "=== Fin ===" .println ;
