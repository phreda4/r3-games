/*
 * fulbot.c  (versión corregida)
 *
 * Correcciones aplicadas:
 *   1. Bits de input separados: rotación (bit2/3) vs strafe (bit8/9)
 *   2. Guard contra dist==0 en resolve_sphere_collision
 *   3. player_kick verifica distancia antes de aplicar impulso
 *   4. Fricción tangencial clampada (cono de Coulomb)
 *   5. Variable 't' movida al struct Opponent (soporte multi-oponente)
 *   6. Velocidad zeroed al chocar con límites laterales
 *   7. OPPONENT_MASS definida independientemente
 *   8. dt eliminado de player_kick (no se usaba)
 *   9. Colisión jugador-pelota desactivada en el frame de patada
 *  10. Offset vertical para detección de patada (pie, no centro de masa)
 */

#include <stdio.h>
#include <math.h>
#include <string.h>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

/* ======================== CONSTANTES GLOBALES ======================== */

/* Jugador */
#define PLAYER_HEIGHT_STAND  1.70f
#define PLAYER_HEIGHT_SLIDE  0.90f
#define PLAYER_RADIUS        0.40f
#define PLAYER_MASS          75.0f
#define GRAVITY              9.81f
#define JUMP_IMPULSE         5.0f
#define WALK_ACCEL           12.0f
#define GROUND_FRICTION      8.0f
#define AIR_CONTROL          0.3f
#define TURN_SPEED           3.0f

/* Rango máximo de patada (desde el pie del jugador al centro de la pelota) */
#define KICK_RANGE           0.8f

/* Pelota */
#define BALL_RADIUS          0.11f
#define BALL_MASS            0.43f
#define BALL_RESTITUTION     0.65f
#define BALL_FRICTION        0.35f

/* Oponente (IA simple) */
#define OPPONENT_RADIUS      0.45f
#define OPPONENT_MASS        80.0f   /* FIX: masa propia, antes usaba PLAYER_MASS */
#define OPPONENT_SPEED       2.0f

/* Campo */
#define FIELD_X_MIN         -15.0f
#define FIELD_X_MAX          15.0f
#define FIELD_Z_MIN         -20.0f
#define FIELD_Z_MAX          20.0f

/* Patadas */
#define KICK1_IMPULSE        12.0f
#define KICK2_IMPULSE         8.0f
#define KICK_ANIM_DURATION    0.2f

/*
 * Mapa de bits de input (separados para evitar conflicto rotación/strafe):
 *
 *   bit 0  adelante
 *   bit 1  atrás
 *   bit 2  girar izquierda   ← FIX: solo rotación, ya no mueve lateral
 *   bit 3  girar derecha     ← FIX: ídem
 *   bit 4  salto
 *   bit 5  patada1
 *   bit 6  patada2
 *   bit 7  barrida
 *   bit 8  strafe izquierda  ← NUEVO: movimiento lateral independiente
 *   bit 9  strafe derecha    ← NUEVO
 */
#define KEY_FWD      (1<<0)
#define KEY_BACK     (1<<1)
#define KEY_TURN_L   (1<<2)
#define KEY_TURN_R   (1<<3)
#define KEY_JUMP     (1<<4)
#define KEY_KICK1    (1<<5)
#define KEY_KICK2    (1<<6)
#define KEY_SLIDE    (1<<7)
#define KEY_STRAFE_L (1<<8)
#define KEY_STRAFE_R (1<<9)

/* ======================== TIPOS BÁSICOS ======================== */
typedef struct { float x, y, z; } Vec3;
typedef struct { float w, x, y, z; } Quat;

/* ======================== OPERACIONES VECTORIALES ======================== */
static Vec3 v3(float x, float y, float z) { Vec3 v = {x,y,z}; return v; }
static Vec3 v3_add(Vec3 a, Vec3 b) { return v3(a.x+b.x, a.y+b.y, a.z+b.z); }
static Vec3 v3_sub(Vec3 a, Vec3 b) { return v3(a.x-b.x, a.y-b.y, a.z-b.z); }
static Vec3 v3_scale(Vec3 v, float s) { return v3(v.x*s, v.y*s, v.z*s); }
static float v3_dot(Vec3 a, Vec3 b) { return a.x*b.x + a.y*b.y + a.z*b.z; }
static float v3_len(Vec3 v) { return sqrtf(v.x*v.x + v.y*v.y + v.z*v.z); }
static Vec3 v3_normalize(Vec3 v) {
    float l = v3_len(v);
    return l > 1e-8f ? v3_scale(v, 1.0f/l) : v3(0,0,0);
}
static float v3_len_xz(Vec3 v) { return sqrtf(v.x*v.x + v.z*v.z); }

/* ======================== CUATERNIONES (rotación Y) ======================== */
static Quat quat_identity(void) { Quat q = {1,0,0,0}; return q; }

static Quat quat_from_yaw(float yaw) {
    float h = yaw * 0.5f;
    Quat q = { cosf(h), 0, sinf(h), 0 };
    return q;
}

static Vec3 quat_rotate_forward(Quat q) {
    float x = 2.0f * (q.x*q.z + q.w*q.y);
    float z = q.w*q.w - q.x*q.x - q.y*q.y + q.z*q.z;
    Vec3 f = {x, 0, z};
    float len = sqrtf(f.x*f.x + f.z*f.z);
    if (len > 1e-8f) { f.x /= len; f.z /= len; }
    return f;
}

/* ======================== ESTRUCTURAS PRINCIPALES ======================== */
typedef struct {
    Vec3 pos, vel;
    Quat rot;
    float yaw;
    int is_on_ground;
    int is_sliding;
    float height;
    float kick_anim_timer;
    int last_kick;
} Player;

typedef struct {
    Vec3 pos, vel;
} Ball;

typedef struct {
    Vec3  pos, vel;
    float yaw;
    float t;        /* FIX: antes era static en opponent_update → multi-oponente seguro */
} Opponent;

/* ======================== INICIALIZACIÓN ======================== */
static void player_init(Player *p) {
    p->pos            = v3(0, PLAYER_HEIGHT_STAND, 0);
    p->vel            = v3(0,0,0);
    p->yaw            = 0;
    p->rot            = quat_from_yaw(0);
    p->is_on_ground   = 1;
    p->is_sliding     = 0;
    p->height         = PLAYER_HEIGHT_STAND;
    p->kick_anim_timer = 0;
    p->last_kick      = 0;
}

static void ball_init(Ball *b) {
    b->pos = v3(5, BALL_RADIUS, 2);
    b->vel = v3(0,0,0);
}

static void opponent_init(Opponent *o) {
    o->pos = v3(-4, PLAYER_HEIGHT_STAND, 3);
    o->vel = v3(0,0,0);
    o->yaw = 0;
    o->t   = 0;     /* FIX: inicialización explícita */
}

/* ======================== COLISIÓN ESFERA-ESFERA ======================== */
/*
 * FIX 1: guard dist≈0 → evita división por cero.
 * FIX 2: fricción tangencial clampada al cono de Coulomb.
 */
static void resolve_sphere_collision(Vec3 *p1, Vec3 *v1, float r1, float m1,
                                     Vec3 *p2, Vec3 *v2, float r2, float m2,
                                     float restitution, float friction) {
    Vec3 delta = v3_sub(*p2, *p1);
    float dist = v3_len(delta);
    float min_dist = r1 + r2;

    if (dist >= min_dist) return;

    /* FIX: guard distancia nula → dirección arbitraria en lugar de NaN */
    Vec3 dir;
    if (dist < 1e-6f) {
        dir = v3(0, 1, 0);
        dist = 0;
    } else {
        dir = v3_scale(delta, 1.0f/dist);
    }

    /* Separar objetos */
    float overlap = min_dist - dist;
    float total_m = m1 + m2;
    *p1 = v3_sub(*p1, v3_scale(dir, overlap * (m2/total_m)));
    *p2 = v3_add(*p2, v3_scale(dir, overlap * (m1/total_m)));

    /* Impulso normal */
    Vec3 vrel = v3_sub(*v2, *v1);
    float vn = v3_dot(vrel, dir);
    if (vn >= 0) return;  /* ya se separan */

    float inv_m = 1.0f/m1 + 1.0f/m2;
    float imp_n = -(1.0f + restitution) * vn / inv_m;

    *v1 = v3_sub(*v1, v3_scale(dir, imp_n / m1));
    *v2 = v3_add(*v2, v3_scale(dir, imp_n / m2));

    /* FIX: fricción tangencial clampada (cono de Coulomb: |J_t| ≤ μ·|J_n|) */
    Vec3 vrel2  = v3_sub(*v2, *v1);          /* velocidad relativa post-normal */
    Vec3 vt_vec = v3_sub(vrel2, v3_scale(dir, v3_dot(vrel2, dir)));
    float vt    = v3_len(vt_vec);
    if (vt > 1e-8f) {
        float max_fric_imp = friction * imp_n;  /* límite de Coulomb */
        float fric_imp = fminf(vt / inv_m, max_fric_imp);
        Vec3 fric_dir  = v3_scale(vt_vec, -1.0f/vt);
        *v1 = v3_sub(*v1, v3_scale(fric_dir, fric_imp / m1));
        *v2 = v3_add(*v2, v3_scale(fric_dir, fric_imp / m2));
    }
}

/* ======================== ACTUALIZACIÓN DEL JUGADOR ======================== */
static void player_update(Player *p, int keys, float dt) {

    /* 1. Barrida */
    int sliding_now = (keys & KEY_SLIDE) ? 1 : 0;
    if (sliding_now && !p->is_sliding && p->is_on_ground) {
        p->is_sliding = 1;
        p->height = PLAYER_HEIGHT_SLIDE;
        p->pos.y  = p->height;
    } else if (!sliding_now && p->is_sliding) {
        p->is_sliding = 0;
        p->height = PLAYER_HEIGHT_STAND;
        p->pos.y  = p->height;
    }

    /* 2. Rotación (FIX: bits dedicados, sin conflicto con strafe) */
    if (keys & KEY_TURN_L) p->yaw += TURN_SPEED * dt;
    if (keys & KEY_TURN_R) p->yaw -= TURN_SPEED * dt;
    p->rot = quat_from_yaw(p->yaw);

    /* 3. Movimiento: adelante/atrás + strafe lateral (FIX: bits independientes) */
    Vec3 forward = quat_rotate_forward(p->rot);
    Vec3 right   = v3(-forward.z, 0, forward.x);

    float move_x = 0, move_z = 0;
    if (keys & KEY_FWD)     { move_x += forward.x; move_z += forward.z; }
    if (keys & KEY_BACK)    { move_x -= forward.x; move_z -= forward.z; }
    if (keys & KEY_STRAFE_R){ move_x += right.x;   move_z += right.z;   }
    if (keys & KEY_STRAFE_L){ move_x -= right.x;   move_z -= right.z;   }

    /* Normalizar dirección combinada */
    float len = sqrtf(move_x*move_x + move_z*move_z);
    if (len > 1e-8f) { move_x /= len; move_z /= len; }

    float control = p->is_on_ground ? 1.0f : AIR_CONTROL;
    p->vel.x += move_x * WALK_ACCEL * control * dt;
    p->vel.z += move_z * WALK_ACCEL * control * dt;

    /* Fricción de suelo */
    if (p->is_on_ground) {
        float fric = 1.0f - GROUND_FRICTION * dt;
        if (fric < 0) fric = 0;
        p->vel.x *= fric;
        p->vel.z *= fric;
        if (fabsf(p->vel.x) < 0.05f) p->vel.x = 0;
        if (fabsf(p->vel.z) < 0.05f) p->vel.z = 0;
    }

    /* 4. Salto */
    if ((keys & KEY_JUMP) && p->is_on_ground && !p->is_sliding) {
        p->vel.y      = JUMP_IMPULSE;
        p->is_on_ground = 0;
    }

    /* 5. Gravedad */
    p->vel.y -= GRAVITY * dt;

    /* 6. Integrar posición */
    p->pos.x += p->vel.x * dt;
    p->pos.y += p->vel.y * dt;
    p->pos.z += p->vel.z * dt;

    /* 7. Colisión con suelo */
    float ground_y = p->height;
    if (p->pos.y < ground_y) {
        p->pos.y      = ground_y;
        p->vel.y      = 0;
        p->is_on_ground = 1;
    } else if (p->vel.y < 0 && !p->is_on_ground) {
        /* sigue en el aire */
    }

    /* 8. FIX: límites del campo + zero velocidad al tocar pared */
    if (p->pos.x - PLAYER_RADIUS < FIELD_X_MIN) {
        p->pos.x = FIELD_X_MIN + PLAYER_RADIUS;
        if (p->vel.x < 0) p->vel.x = 0;
    }
    if (p->pos.x + PLAYER_RADIUS > FIELD_X_MAX) {
        p->pos.x = FIELD_X_MAX - PLAYER_RADIUS;
        if (p->vel.x > 0) p->vel.x = 0;
    }
    if (p->pos.z - PLAYER_RADIUS < FIELD_Z_MIN) {
        p->pos.z = FIELD_Z_MIN + PLAYER_RADIUS;
        if (p->vel.z < 0) p->vel.z = 0;
    }
    if (p->pos.z + PLAYER_RADIUS > FIELD_Z_MAX) {
        p->pos.z = FIELD_Z_MAX - PLAYER_RADIUS;
        if (p->vel.z > 0) p->vel.z = 0;
    }

    /* 9. Temporizador de animación de patada */
    if (p->kick_anim_timer > 0) {
        p->kick_anim_timer -= dt;
        if (p->kick_anim_timer < 0) p->kick_anim_timer = 0;
    }
}

/* ======================== PELOTA: actualización ======================== */
static void ball_update(Ball *b, float dt) {
    b->vel.y -= GRAVITY * dt;
    b->pos.x += b->vel.x * dt;
    b->pos.y += b->vel.y * dt;
    b->pos.z += b->vel.z * dt;

    /* Suelo */
    if (b->pos.y < BALL_RADIUS) {
        b->pos.y = BALL_RADIUS;
        if (b->vel.y < 0) b->vel.y = -b->vel.y * BALL_RESTITUTION;
        b->vel.x *= (1.0f - BALL_FRICTION * dt);
        b->vel.z *= (1.0f - BALL_FRICTION * dt);
    }

    /* Paredes con zero-vel al chocar */
    if (b->pos.x - BALL_RADIUS < FIELD_X_MIN) {
        b->pos.x = FIELD_X_MIN + BALL_RADIUS;
        if (b->vel.x < 0) b->vel.x = -b->vel.x * BALL_RESTITUTION;
    }
    if (b->pos.x + BALL_RADIUS > FIELD_X_MAX) {
        b->pos.x = FIELD_X_MAX - BALL_RADIUS;
        if (b->vel.x > 0) b->vel.x = -b->vel.x * BALL_RESTITUTION;
    }
    if (b->pos.z - BALL_RADIUS < FIELD_Z_MIN) {
        b->pos.z = FIELD_Z_MIN + BALL_RADIUS;
        if (b->vel.z < 0) b->vel.z = -b->vel.z * BALL_RESTITUTION;
    }
    if (b->pos.z + BALL_RADIUS > FIELD_Z_MAX) {
        b->pos.z = FIELD_Z_MAX - BALL_RADIUS;
        if (b->vel.z > 0) b->vel.z = -b->vel.z * BALL_RESTITUTION;
    }
}

/* ======================== OPONENTE: IA simple ======================== */
static void opponent_update(Opponent *o, float dt) {
    /* FIX: t es miembro del struct, no static → seguro con múltiples oponentes */
    o->t += dt;
    float angle = o->t * 0.8f;
    o->vel.x = sinf(angle) * OPPONENT_SPEED;
    o->vel.z = cosf(angle * 0.7f) * OPPONENT_SPEED;
    o->pos.x += o->vel.x * dt;
    o->pos.z += o->vel.z * dt;

    /* FIX: zero vel al tocar límites */
    if (o->pos.x - OPPONENT_RADIUS < FIELD_X_MIN) {
        o->pos.x = FIELD_X_MIN + OPPONENT_RADIUS;
        if (o->vel.x < 0) o->vel.x = 0;
    }
    if (o->pos.x + OPPONENT_RADIUS > FIELD_X_MAX) {
        o->pos.x = FIELD_X_MAX - OPPONENT_RADIUS;
        if (o->vel.x > 0) o->vel.x = 0;
    }
    if (o->pos.z - OPPONENT_RADIUS < FIELD_Z_MIN) {
        o->pos.z = FIELD_Z_MIN + OPPONENT_RADIUS;
        if (o->vel.z < 0) o->vel.z = 0;
    }
    if (o->pos.z + OPPONENT_RADIUS > FIELD_Z_MAX) {
        o->pos.z = FIELD_Z_MAX - OPPONENT_RADIUS;
        if (o->vel.z > 0) o->vel.z = 0;
    }

    if (fabsf(o->vel.x) > 0.05f || fabsf(o->vel.z) > 0.05f)
        o->yaw = atan2f(o->vel.x, o->vel.z);
}

/* ======================== PATADA ======================== */
/*
 * FIX: verifica distancia (desde el pie del jugador, no su centro de masa).
 * FIX: dt eliminado de la firma (no se usaba).
 * Retorna 1 si la patada conectó, 0 si estaba fuera de rango.
 */
static int player_kick(Player *p, Ball *ball, int kick_type) {
    /* Pie del jugador: pos.y - height */
    Vec3 foot = v3(p->pos.x, p->pos.y - p->height, p->pos.z);
    Vec3 diff  = v3_sub(ball->pos, foot);
    float dist = v3_len(diff);

    if (dist > KICK_RANGE + BALL_RADIUS) return 0;  /* fuera de alcance */

    float impulse = (kick_type == 1) ? KICK1_IMPULSE : KICK2_IMPULSE;

    /* Dirección: adelante del jugador con leve componente vertical */
    Vec3 forward = quat_rotate_forward(p->rot);
    Vec3 dir     = v3_normalize(v3(forward.x, 0.15f, forward.z));
    Vec3 J       = v3_scale(dir, impulse);

    ball->vel = v3_add(ball->vel, v3_scale(J, 1.0f / BALL_MASS));

    p->kick_anim_timer = KICK_ANIM_DURATION;
    p->last_kick       = kick_type;
    return 1;
}

/* ======================== RENDER DATA ======================== */
typedef struct { Vec3 pos; Quat rot; } RenderData;

static RenderData player_get_render_data(const Player *p) {
    RenderData rd = { p->pos, p->rot };
    return rd;
}
static RenderData ball_get_render_data(const Ball *b) {
    RenderData rd = { b->pos, quat_identity() };
    return rd;
}
static RenderData opponent_get_render_data(const Opponent *o) {
    RenderData rd = { o->pos, quat_from_yaw(o->yaw) };
    return rd;
}

/* ======================== DEMO / SIMULACIÓN ======================== */
static void demo(void) {
    Player   player;
    Ball     ball;
    Opponent opponent;

    player_init(&player);
    ball_init(&ball);
    opponent_init(&opponent);

    printf("=== fulbot.c (version corregida) ===\n");
    printf("Simulacion de 6 segundos a 60 Hz:\n\n");

    float dt   = 1.0f / 60.0f;
    float t    = 0.0f;
    int   keys = 0;
    int   last_kick_pressed = 0;

    for (int step = 0; step < 360; step++) {
        t += dt;

        /*
         * Secuencia de inputs simulada.
         * Ahora strafe usa KEY_STRAFE_R (bit8) sin conflicto con KEY_TURN_R (bit3).
         */
        if      (t < 1.0f) keys = KEY_FWD;
        else if (t < 2.0f) keys = KEY_FWD | KEY_TURN_R;
        else if (t < 3.0f) keys = KEY_FWD;
        else if (t < 3.5f) keys = KEY_FWD | KEY_STRAFE_R;   /* strafe puro */
        else if (t < 4.0f) keys = KEY_FWD;
        else if (t < 4.2f) keys = KEY_FWD | KEY_JUMP;
        else if (t < 5.0f) keys = KEY_FWD;
        else if (t < 5.2f) keys = KEY_FWD | KEY_KICK1;
        else if (t < 6.0f) keys = KEY_FWD | KEY_SLIDE;
        else               keys = 0;

        /* Detectar flanco de patada */
        int kick1_now = (keys & KEY_KICK1) && !(last_kick_pressed & KEY_KICK1);
        int kick2_now = (keys & KEY_KICK2) && !(last_kick_pressed & KEY_KICK2);
        int kicked = 0;
        if (kick1_now) kicked = player_kick(&player, &ball, 1);
        if (kick2_now) kicked = player_kick(&player, &ball, 2);
        last_kick_pressed = keys;

        /* Actualizar objetos */
        player_update(&player, keys, dt);
        ball_update(&ball, dt);
        opponent_update(&opponent, dt);

        /*
         * Colisiones:
         * FIX: colisión jugador-pelota omitida en el frame de patada
         *      (evita que resolve_sphere_collision contradiga el impulso de kick).
         */
        if (!kicked) {
            resolve_sphere_collision(
                &player.pos, &player.vel, PLAYER_RADIUS, PLAYER_MASS,
                &ball.pos,   &ball.vel,   BALL_RADIUS,   BALL_MASS,
                BALL_RESTITUTION, BALL_FRICTION);
        }
        resolve_sphere_collision(
            &player.pos,   &player.vel,   PLAYER_RADIUS,   PLAYER_MASS,
            &opponent.pos, &opponent.vel, OPPONENT_RADIUS, OPPONENT_MASS,  /* FIX: OPPONENT_MASS */
            0.5f, 0.3f);
        resolve_sphere_collision(
            &opponent.pos, &opponent.vel, OPPONENT_RADIUS, OPPONENT_MASS,
            &ball.pos,     &ball.vel,     BALL_RADIUS,     BALL_MASS,
            BALL_RESTITUTION, BALL_FRICTION);

        /* Log cada segundo */
        if (step % 60 == 0) {
            printf("t=%.1f | Jugador: pos(%.2f,%.2f,%.2f) vel(%.2f,%.2f,%.2f) gnd=%d sld=%d kanim=%.2f\n",
                   t,
                   player.pos.x, player.pos.y, player.pos.z,
                   player.vel.x, player.vel.y, player.vel.z,
                   player.is_on_ground, player.is_sliding, player.kick_anim_timer);
            printf("        Pelota:   pos(%.2f,%.2f,%.2f) vel(%.2f,%.2f,%.2f)\n",
                   ball.pos.x, ball.pos.y, ball.pos.z,
                   ball.vel.x, ball.vel.y, ball.vel.z);
            printf("        Oponente: pos(%.2f,%.2f,%.2f)\n",
                   opponent.pos.x, opponent.pos.y, opponent.pos.z);
        }
    }
}

int main(void) {
    demo();
    return 0;
}
