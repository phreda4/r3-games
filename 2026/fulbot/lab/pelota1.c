/*
 * pelota_fisica_juego.c
 * 
 * - Física simplificada para juegos (sin bucle interno).
 * - Rotación con cuaterniones (dibujado realista).
 * - Rodadura: la pelota gira al rodar sobre el suelo.
 * - Efecto Magnus (curva) simplificado: la rotación desvía la trayectoria en el aire.
 */

#include <stdio.h>
#include <math.h>

#define MASS        0.43f
#define RADIUS      0.11f
#define GRAVITY     9.81f
#define DRAG_LIN    0.025f
#define DRAG_ROT    0.02f
#define MAGNUS      0.05f       // intensidad del efecto curva

typedef struct { float x, y, z; } Vec3;
typedef struct { float w, x, y, z; } Quat;

typedef struct {
    float restitution;      // rebote vertical
    float ground_friction;  // pérdida de velocidad horizontal al tocar suelo
} Surface;

static const Surface SURFACE_GRASS  = {0.65f, 0.20f};
static const Surface SURFACE_CEMENT = {0.80f, 0.10f};
static const Surface SURFACE_MUD    = {0.40f, 0.40f};

typedef struct {
    Vec3 pos;      // posición
    Vec3 vel;      // velocidad lineal
    Quat rot;      // orientación (para dibujar)
    Vec3 omega;    // velocidad angular (rad/s)
} Ball;

static void ball_init(Ball *b) {
    b->pos = (Vec3){0.f, RADIUS, 0.f};
    b->vel = (Vec3){0.f, 0.f, 0.f};
    b->rot = (Quat){1.f, 0.f, 0.f, 0.f};
    b->omega = (Vec3){0.f, 0.f, 0.f};
}

static void quat_normalize(Quat *q) {
    float inv = 1.f / sqrtf(q->w*q->w + q->x*q->x + q->y*q->y + q->z*q->z);
    q->w *= inv; q->x *= inv; q->y *= inv; q->z *= inv;
}

static void quat_integrate(Quat *q, Vec3 omega, float dt) {
    float h = 0.5f * dt;
    float dw = -(omega.x*q->x + omega.y*q->y + omega.z*q->z);
    float dx =  (omega.x*q->w + omega.z*q->y - omega.y*q->z);
    float dy =  (omega.y*q->w + omega.x*q->z - omega.z*q->x);
    float dz =  (omega.z*q->w + omega.y*q->x - omega.x*q->y);
    q->w += h * dw;
    q->x += h * dx;
    q->y += h * dy;
    q->z += h * dz;
    quat_normalize(q);
}

typedef struct { Vec3 dir; float impulse; Vec3 spin; } Kick;  // spin inicial (rad/s)

static void ball_kick(Ball *b, Kick k) {
    float len = sqrtf(k.dir.x*k.dir.x + k.dir.y*k.dir.y + k.dir.z*k.dir.z);
    if (len < 1e-8f) len = 1.f;
    float Jx = k.dir.x/len * k.impulse;
    float Jy = k.dir.y/len * k.impulse;
    float Jz = k.dir.z/len * k.impulse;
    float inv_m = 1.f / MASS;
    b->vel.x += Jx * inv_m;
    b->vel.y += Jy * inv_m;
    b->vel.z += Jz * inv_m;
    b->omega.x += k.spin.x;
    b->omega.y += k.spin.y;
    b->omega.z += k.spin.z;
}

/* Efecto Magnus: aceleración lateral debida al giro (solo en el aire) */
static void apply_magnus(Ball *b, float dt) {
    if (b->pos.y - RADIUS < 0.02f) return;  // en el suelo no hay efecto significativo
    
    Vec3 cross;
    cross.x = b->omega.y * b->vel.z - b->omega.z * b->vel.y;
    cross.y = b->omega.z * b->vel.x - b->omega.x * b->vel.z;
    cross.z = b->omega.x * b->vel.y - b->omega.y * b->vel.x;
    
    b->vel.x += MAGNUS * cross.x * dt;
    b->vel.y += MAGNUS * cross.y * dt;
    b->vel.z += MAGNUS * cross.z * dt;
}

/* Actualización de la rodadura: cuando está en contacto con el suelo,
   la velocidad angular se ajusta para que ruede sin deslizar (simplificado) */
static void update_rolling(Ball *b, float dt) {
    if (b->pos.y - RADIUS < 0.02f) {
        float new_omega_x = -b->vel.z / RADIUS;
        float new_omega_z =  b->vel.x / RADIUS;
        float alpha = 0.9f;   // inercia rotacional
        b->omega.x = alpha * b->omega.x + (1-alpha) * new_omega_x;
        b->omega.z = alpha * b->omega.z + (1-alpha) * new_omega_z;
        b->omega.y *= (1.f - DRAG_ROT * dt);
    }
}

static void handle_ground_collision(Ball *b, const Surface *surf, float ground_y) {
    if (b->pos.y - RADIUS >= ground_y) return;
    b->pos.y = ground_y + RADIUS;
    if (b->vel.y < 0.f) {
        b->vel.y = -b->vel.y * surf->restitution;
        b->vel.x *= (1.f - surf->ground_friction);
        b->vel.z *= (1.f - surf->ground_friction);
    }
    if (fabsf(b->vel.y) < 0.2f) b->vel.y = 0.f;
}

/* ACTUALIZACIÓN DE UN SOLO PASO (sin bucle interno) */
static void ball_update_step(Ball *b, const Surface *surf, float ground_y, float dt) {
    apply_magnus(b, dt);
    
    b->vel.x += -b->vel.x * DRAG_LIN * dt;
    b->vel.y += (-GRAVITY - b->vel.y * DRAG_LIN) * dt;
    b->vel.z += -b->vel.z * DRAG_LIN * dt;
    
    b->pos.x += b->vel.x * dt;
    b->pos.y += b->vel.y * dt;
    b->pos.z += b->vel.z * dt;
    
    b->omega.x -= b->omega.x * DRAG_ROT * dt;
    b->omega.y -= b->omega.y * DRAG_ROT * dt;
    b->omega.z -= b->omega.z * DRAG_ROT * dt;
    
    update_rolling(b, dt);
    quat_integrate(&b->rot, b->omega, dt);
    handle_ground_collision(b, surf, ground_y);
}

/* Ejemplo de uso en un bucle de juego (simulado) */
static void simulate_game_loop(const char *name, Kick kick, const Surface *surf, float duration) {
    Ball b;
    ball_init(&b);
    ball_kick(&b, kick);
    
    printf("\n=== %s ===\n", name);
    printf("Superficie: rest=%.2f  fric=%.2f\n", surf->restitution, surf->ground_friction);
    printf("Spin inicial: (%.2f, %.2f, %.2f) rad/s\n", kick.spin.x, kick.spin.y, kick.spin.z);
    
    const float dt = 1.0f / 60.0f;
    float t = 0.0f;
    int steps = 0;
    
    while (t < duration && (fabsf(b.vel.x) > 0.05f || fabsf(b.vel.z) > 0.05f || b.pos.y > RADIUS + 0.01f)) {
        ball_update_step(&b, surf, 0.0f, dt);
        t += dt;
        steps++;
        
        if (steps % 30 == 0) {  // cada ~0.5 seg
            printf("t=%.2f  pos=(%.2f,%.2f,%.2f)  vel=(%.2f,%.2f,%.2f)  spinY=%.2f\n",
                   t, b.pos.x, b.pos.y, b.pos.z, b.vel.x, b.vel.y, b.vel.z, b.omega.y);
        }
    }
    printf("Resultado: distancia X = %.2f m,  desviación Z = %.2f m\n", b.pos.x, b.pos.z);
}

int main(void) {
    Kick kick_straight     = {{1,0.4f,0}, 13.0f, {0,0,0}};
    Kick kick_curve_right  = {{1,0.35f,0}, 12.0f, {0, 15.0f, 0}};
    Kick kick_curve_left   = {{1,0.35f,0}, 12.0f, {0,-15.0f, 0}};
    Kick kick_lob          = {{0.65f,0.76f,0}, 8.0f, {0, 10.0f, 0}};
    
    simulate_game_loop("Tiro recto (césped)", kick_straight, &SURFACE_GRASS, 3.0f);
    simulate_game_loop("Curva derecha (cemento)", kick_curve_right, &SURFACE_CEMENT, 3.0f);
    simulate_game_loop("Curva izquierda (cemento)", kick_curve_left, &SURFACE_CEMENT, 3.0f);
    simulate_game_loop("Globo con efecto (barro)", kick_lob, &SURFACE_MUD, 4.0f);
    
    return 0;
}