/*
 * player_extended.c
 * 
 * Jugador controlado por bits (movimiento + salto + barrida + 2 patadas).
 * Extensiones:
 *   - Límites de campo
 *   - Pelota con física (golpeable)
 *   - Oponente simple (colisiones)
 *   - Animaciones (temporizador de patada)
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

/* Pelota */
#define BALL_RADIUS          0.11f
#define BALL_MASS            0.43f
#define BALL_RESTITUTION     0.65f
#define BALL_FRICTION        0.35f

/* Oponente (IA simple) */
#define OPPONENT_RADIUS      0.45f
#define OPPONENT_SPEED       2.0f   /* velocidad de movimiento aleatorio */

/* Campo */
#define FIELD_X_MIN         -15.0f
#define FIELD_X_MAX          15.0f
#define FIELD_Z_MIN         -20.0f
#define FIELD_Z_MAX          20.0f

/* Patadas (impulso a la pelota) */
#define KICK1_IMPULSE        12.0f   /* N·s → Δv ≈ 28 m/s para bola de 0.43 kg */
#define KICK2_IMPULSE         8.0f   /* pase corto */

/* Animación patada (duración en segundos) */
#define KICK_ANIM_DURATION    0.2f

/* ======================== TIPOS BÁSICOS ======================== */
typedef struct { float x, y, z; } Vec3;
typedef struct { float w, x, y, z; } Quat;

/* ======================== OPERACIONES VECTORIALES (inline) ======================== */
static Vec3 v3(float x, float y, float z) { Vec3 v = {x,y,z}; return v; }
static Vec3 v3_add(Vec3 a, Vec3 b) { return v3(a.x+b.x, a.y+b.y, a.z+b.z); }
static Vec3 v3_sub(Vec3 a, Vec3 b) { return v3(a.x-b.x, a.y-b.y, a.z-b.z); }
static Vec3 v3_scale(Vec3 v, float s) { return v3(v.x*s, v.y*s, v.z*s); }
static float v3_dot(Vec3 a, Vec3 b) { return a.x*b.x + a.y*b.y + a.z*b.z; }
static Vec3 v3_cross(Vec3 a, Vec3 b) { return v3(a.y*b.z - a.z*b.y, a.z*b.x - a.x*b.z, a.x*b.y - a.y*b.x); }
static float v3_len(Vec3 v) { return sqrtf(v.x*v.x + v.y*v.y + v.z*v.z); }
static Vec3 v3_normalize(Vec3 v) { float l = v3_len(v); return l>1e-8f ? v3_scale(v,1.0f/l) : v3(0,0,0); }

/* ======================== CUATERNIONES (solo rotación Y) ======================== */
static Quat quat_identity(void) { Quat q = {1,0,0,0}; return q; }
static Quat quat_from_yaw(float yaw) {
    float h = yaw * 0.5f;
    float s = sinf(h), c = cosf(h);
    Quat q = {c, 0, s, 0};
    return q;
}
static Vec3 quat_rotate_forward(Quat q) {
    /* Vector frente (0,0,1) rotado por cuaternión de yaw */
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
    float kick_anim_timer;   /* >0 mientras se muestra animación de patada */
    int  last_kick;          /* 1 o 2 para saber qué animación */
} Player;

typedef struct {
    Vec3 pos, vel;
} Ball;

typedef struct {
    Vec3 pos, vel;
    float yaw;
} Opponent;

/* ======================== INICIALIZACIÓN ======================== */
static void player_init(Player *p) {
    p->pos = v3(0, PLAYER_HEIGHT_STAND, 0);
    p->vel = v3(0,0,0);
    p->yaw = 0;
    p->rot = quat_from_yaw(0);
    p->is_on_ground = 1;
    p->is_sliding = 0;
    p->height = PLAYER_HEIGHT_STAND;
    p->kick_anim_timer = 0;
    p->last_kick = 0;
}

static void ball_init(Ball *b) {
    b->pos = v3(5, BALL_RADIUS, 2);
    b->vel = v3(0,0,0);
}

static void opponent_init(Opponent *o) {
    o->pos = v3(-4, PLAYER_HEIGHT_STAND, 3);
    o->vel = v3(0,0,0);
    o->yaw = 0;
}

/* ======================== COLISIÓN ESFERA-ESFERA (con rebote) ======================== */
static void resolve_sphere_collision(Vec3 *p1, Vec3 *v1, float r1, float m1,
                                     Vec3 *p2, Vec3 *v2, float r2, float m2,
                                     float restitution, float friction) {
    Vec3 delta = v3_sub(*p2, *p1);
    float dist = v3_len(delta);
    float min_dist = r1 + r2;
    if (dist < min_dist) {
        /* Separar */
        Vec3 dir = v3_scale(delta, 1.0f/dist);
        float overlap = min_dist - dist;
        *p1 = v3_sub(*p1, v3_scale(dir, overlap * (m2/(m1+m2))));
        *p2 = v3_add(*p2, v3_scale(dir, overlap * (m1/(m1+m2))));
        
        /* Velocidades relativas */
        Vec3 vrel = v3_sub(*v2, *v1);
        float vn = v3_dot(vrel, dir);
        if (vn < 0) {
            float e = restitution;
            float imp = (1+e) * vn / (1.0f/m1 + 1.0f/m2);
            *v1 = v3_add(*v1, v3_scale(dir,  imp / m1));
            *v2 = v3_sub(*v2, v3_scale(dir,  imp / m2));
        }
        /* Fricción tangencial simple */
        Vec3 vt = v3_sub(vrel, v3_scale(dir, vn));
        *v1 = v3_add(*v1, v3_scale(vt, friction));
        *v2 = v3_sub(*v2, v3_scale(vt, friction));
    }
}

/* ======================== ACTUALIZACIÓN DEL JUGADOR (con límites y animación) ======================== */
static void player_update(Player *p, int keys, float dt) {
    /* 1. Barrida */
    int sliding_now = (keys & (1<<7)) ? 1 : 0;
    if (sliding_now && !p->is_sliding && p->is_on_ground) {
        p->is_sliding = 1;
        p->height = PLAYER_HEIGHT_SLIDE;
        p->pos.y = p->height;
    } else if (!sliding_now && p->is_sliding) {
        p->is_sliding = 0;
        p->height = PLAYER_HEIGHT_STAND;
        p->pos.y = p->height;
    }
    
    /* 2. Rotación */
    if (keys & (1<<2)) p->yaw += TURN_SPEED * dt;   /* izquierda */
    if (keys & (1<<3)) p->yaw -= TURN_SPEED * dt;   /* derecha */
    p->rot = quat_from_yaw(p->yaw);
    
    /* 3. Movimiento */
    Vec3 forward = quat_rotate_forward(p->rot);
    Vec3 right = v3(-forward.z, 0, forward.x);
    float move_x = 0, move_z = 0;
    if (keys & (1<<0)) { move_x += forward.x; move_z += forward.z; }  /* adelante */
    if (keys & (1<<1)) { move_x -= forward.x; move_z -= forward.z; }  /* atrás */
    if (keys & (1<<3)) { move_x += right.x;   move_z += right.z;   }  /* derecha */
    if (keys & (1<<2)) { move_x -= right.x;   move_z -= right.z;   }  /* izquierda */
    if (move_x != 0 || move_z != 0) {
        float len = sqrtf(move_x*move_x + move_z*move_z);
        move_x /= len; move_z /= len;
    }
    float control = p->is_on_ground ? 1.0f : AIR_CONTROL;
    float acc = WALK_ACCEL * control;
    p->vel.x += move_x * acc * dt;
    p->vel.z += move_z * acc * dt;
    
    /* Fricción suelo */
    if (p->is_on_ground) {
        float fric = GROUND_FRICTION * dt;
        p->vel.x *= (1.0f - fric);
        p->vel.z *= (1.0f - fric);
        if (fabsf(p->vel.x) < 0.05f) p->vel.x = 0;
        if (fabsf(p->vel.z) < 0.05f) p->vel.z = 0;
    }
    
    /* 4. Salto */
    if ((keys & (1<<4)) && p->is_on_ground && !p->is_sliding) {
        p->vel.y = JUMP_IMPULSE;
        p->is_on_ground = 0;
    }
    
    /* 5. Gravedad */
    p->vel.y -= GRAVITY * dt;
    
    /* 6. Integrar posición */
    p->pos.x += p->vel.x * dt;
    p->pos.y += p->vel.y * dt;
    p->pos.z += p->vel.z * dt;
    
    /* 7. Suelo */
    float ground_y = 0;
    if (p->pos.y - p->height < ground_y) {
        p->pos.y = ground_y + p->height;
        p->vel.y = 0;
        p->is_on_ground = 1;
    } else {
        p->is_on_ground = 0;
    }
    
    /* 8. Límites del campo */
    if (p->pos.x - PLAYER_RADIUS < FIELD_X_MIN) p->pos.x = FIELD_X_MIN + PLAYER_RADIUS;
    if (p->pos.x + PLAYER_RADIUS > FIELD_X_MAX) p->pos.x = FIELD_X_MAX - PLAYER_RADIUS;
    if (p->pos.z - PLAYER_RADIUS < FIELD_Z_MIN) p->pos.z = FIELD_Z_MIN + PLAYER_RADIUS;
    if (p->pos.z + PLAYER_RADIUS > FIELD_Z_MAX) p->pos.z = FIELD_Z_MAX - PLAYER_RADIUS;
    
    /* 9. Animación de patada (temporizador) */
    if (p->kick_anim_timer > 0) {
        p->kick_anim_timer -= dt;
        if (p->kick_anim_timer < 0) p->kick_anim_timer = 0;
    }
}

/* ======================== PELOTA: actualización (gravedad, suelo, límites) ======================== */
static void ball_update(Ball *b, float dt) {
    /* Gravedad */
    b->vel.y -= GRAVITY * dt;
    /* Integrar */
    b->pos.x += b->vel.x * dt;
    b->pos.y += b->vel.y * dt;
    b->pos.z += b->vel.z * dt;
    /* Suelo */
    if (b->pos.y - BALL_RADIUS < 0) {
        b->pos.y = BALL_RADIUS;
        if (b->vel.y < 0) b->vel.y = -b->vel.y * BALL_RESTITUTION;
        /* Fricción en el suelo (simple) */
        b->vel.x *= (1.0f - BALL_FRICTION * dt);
        b->vel.z *= (1.0f - BALL_FRICTION * dt);
    }
    /* Límites del campo (rebota en las paredes) */
    if (b->pos.x - BALL_RADIUS < FIELD_X_MIN) { b->pos.x = FIELD_X_MIN + BALL_RADIUS; b->vel.x = -b->vel.x * BALL_RESTITUTION; }
    if (b->pos.x + BALL_RADIUS > FIELD_X_MAX) { b->pos.x = FIELD_X_MAX - BALL_RADIUS; b->vel.x = -b->vel.x * BALL_RESTITUTION; }
    if (b->pos.z - BALL_RADIUS < FIELD_Z_MIN) { b->pos.z = FIELD_Z_MIN + BALL_RADIUS; b->vel.z = -b->vel.z * BALL_RESTITUTION; }
    if (b->pos.z + BALL_RADIUS > FIELD_Z_MAX) { b->pos.z = FIELD_Z_MAX - BALL_RADIUS; b->vel.z = -b->vel.z * BALL_RESTITUTION; }
}

/* ======================== OPONENTE: IA simple + límites ======================== */
static void opponent_update(Opponent *o, float dt) {
    /* Movimiento aleatorio (simulado con seno del tiempo, para demostración) */
    static float t = 0;
    t += dt;
    float angle = t * 0.8f;
    o->vel.x = sinf(angle) * OPPONENT_SPEED;
    o->vel.z = cosf(angle*0.7f) * OPPONENT_SPEED;
    o->pos.x += o->vel.x * dt;
    o->pos.z += o->vel.z * dt;
    /* Límites */
    if (o->pos.x - OPPONENT_RADIUS < FIELD_X_MIN) o->pos.x = FIELD_X_MIN + OPPONENT_RADIUS;
    if (o->pos.x + OPPONENT_RADIUS > FIELD_X_MAX) o->pos.x = FIELD_X_MAX - OPPONENT_RADIUS;
    if (o->pos.z - OPPONENT_RADIUS < FIELD_Z_MIN) o->pos.z = FIELD_Z_MIN + OPPONENT_RADIUS;
    if (o->pos.z + OPPONENT_RADIUS > FIELD_Z_MAX) o->pos.z = FIELD_Z_MAX - OPPONENT_RADIUS;
    /* Rotación hacia donde se mueve */
    if (fabsf(o->vel.x) > 0.05f || fabsf(o->vel.z) > 0.05f) {
        o->yaw = atan2f(o->vel.x, o->vel.z);
    }
}

/* ======================== PATADA: aplicar impulso a la pelota ======================== */
static void player_kick(Player *p, Ball *ball, int kick_type, float dt) {
    /* Activación solo si el botón se presiona en este frame (debe manejarse externamente) */
    /* Aquí recibimos el tipo de patada y la aplicamos */
    float impulse = (kick_type == 1) ? KICK1_IMPULSE : KICK2_IMPULSE;
    
    /* Dirección de la patada: hacia adelante del jugador */
    Vec3 forward = quat_rotate_forward(p->rot);
    Vec3 J = v3_scale(forward, impulse);
    
    /* Aplicar a la pelota (impulso lineal) */
    ball->vel = v3_add(ball->vel, v3_scale(J, 1.0f / BALL_MASS));
    
    /* Animación */
    p->kick_anim_timer = KICK_ANIM_DURATION;
    p->last_kick = kick_type;
}

/* ======================== RENDER DATA ======================== */
typedef struct {
    Vec3 pos;
    Quat rot;
} RenderData;

static RenderData player_get_render_data(const Player *p) {
    RenderData rd = { p->pos, p->rot };
    return rd;
}

static RenderData ball_get_render_data(const Ball *b) {
    RenderData rd = { b->pos, quat_identity() };  /* la pelota no rota aquí, pero podría añadirse */
    return rd;
}

static RenderData opponent_get_render_data(const Opponent *o) {
    Quat rot = quat_from_yaw(o->yaw);
    RenderData rd = { o->pos, rot };
    return rd;
}

/* ======================== DEMO / SIMULACIÓN ======================== */
static void demo(void) {
    Player player;
    Ball ball;
    Opponent opponent;
    player_init(&player);
    ball_init(&ball);
    opponent_init(&opponent);
    
    printf("=== Prototipo con extensiones ===\n");
    printf("Simulación de 6 segundos:\n");
    printf("- Avanza, gira, salta, patada (tecla 5 = patada1) y barrida (tecla 7)\n\n");
    
    float dt = 1.0f / 60.0f;
    float t = 0.0f;
    int keys = 0;
    int last_kick_pressed = 0;  /* para detectar flanco */
    
    for (int step = 0; step < 360; step++) {
        t += dt;
        
        /* Secuencia de teclas (simulada) */
        if (t < 2.0f) keys = (1<<0);           /* adelante */
        else if (t < 3.0f) keys = (1<<3);      /* derecha */
        else if (t < 4.0f) keys = (1<<0);      /* adelante */
        else if (t < 4.2f) keys = (1<<0) | (1<<4);  /* salta */
        else if (t < 5.0f) keys = (1<<0);
        else if (t < 5.2f) keys = (1<<0) | (1<<5);  /* patada1 (KEY_KICK1 = bit5) */
        else if (t < 6.0f) keys = (1<<0) | (1<<7);  /* barrida (bit7) */
        else keys = 0;
        
        /* Detectar flanco de patada1 (bit5) y patada2 (bit6) */
        int kick1_now = (keys & (1<<5)) && !(last_kick_pressed & (1<<5));
        int kick2_now = (keys & (1<<6)) && !(last_kick_pressed & (1<<6));
        if (kick1_now) player_kick(&player, &ball, 1, dt);
        if (kick2_now) player_kick(&player, &ball, 2, dt);
        last_kick_pressed = keys;
        
        /* Actualizar todos los objetos */
        player_update(&player, keys, dt);
        ball_update(&ball, dt);
        opponent_update(&opponent, dt);
        
        /* Colisiones entre todos */
        resolve_sphere_collision(&player.pos, &player.vel, PLAYER_RADIUS, PLAYER_MASS,
                                 &ball.pos, &ball.vel, BALL_RADIUS, BALL_MASS,
                                 BALL_RESTITUTION, BALL_FRICTION);
        resolve_sphere_collision(&player.pos, &player.vel, PLAYER_RADIUS, PLAYER_MASS,
                                 &opponent.pos, &opponent.vel, OPPONENT_RADIUS, PLAYER_MASS,
                                 0.5f, 0.3f);
        resolve_sphere_collision(&opponent.pos, &opponent.vel, OPPONENT_RADIUS, PLAYER_MASS,
                                 &ball.pos, &ball.vel, BALL_RADIUS, BALL_MASS,
                                 BALL_RESTITUTION, BALL_FRICTION);
        
        /* Mostrar cada 1 segundo */
        if (step % 60 == 0) {
            printf("t=%.1f | Jugador: pos(%.2f,%.2f,%.2f) vel(%.2f,%.2f,%.2f) ground=%d slide=%d kick_anim=%.1f\n",
                   t, player.pos.x, player.pos.y, player.pos.z,
                   player.vel.x, player.vel.y, player.vel.z,
                   player.is_on_ground, player.is_sliding, player.kick_anim_timer);
            printf("        Pelota: pos(%.2f,%.2f,%.2f) vel(%.2f,%.2f,%.2f)\n",
                   ball.pos.x, ball.pos.y, ball.pos.z, ball.vel.x, ball.vel.y, ball.vel.z);
            printf("        Oponente: pos(%.2f,%.2f,%.2f)\n", opponent.pos.x, opponent.pos.y, opponent.pos.z);
        }
    }
}

int main(void) {
    demo();
    return 0;
}