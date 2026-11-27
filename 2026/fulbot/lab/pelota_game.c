/*
 * pelota_game.c — física de pelota para juego, C99
 *
 * APROXIMACIONES vs. el modelo físico correcto:
 *
 *  1. Drag:    vel *= (1 - drag*dt)  en lugar de integrar la fuerza.
 *              Equivalente para dt pequeño; evita el accel intermedio.
 *
 *  2. Rebote:  vel.y *= -restitution
 *              vel.xz *= (1 - friction)
 *              Sin impulso de Coulomb, sin factor 2m/7. Simple y estable.
 *
 *  3. Rotación: euler += omega * dt  — sin cuaterniones en la física.
 *              Solo se convierte al renderizar (euler → quat, una vez/frame).
 *
 *  4. Efecto:  Fuerza de Magnus  F = magnus * (omega × vel)
 *              Hace que la pelota curve cuando tiene spin lateral.
 *              Sin esto, KICK_CURVE no curvaría la trayectoria.
 *
 * Lo que se pierde: la transferencia exacta de spin↔velocidad al rebotar.
 * Lo que importa para un juego: rebote, curva, spin visual. Todo presente.
 */

#include <stdio.h>
#include <math.h>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

/* ─── Constantes ────────────────────────────────────── */
#define MASS        0.43f
#define RADIUS      0.11f
#define INERTIA     (0.4f * MASS * RADIUS * RADIUS)
#define GRAVITY     9.81f
#define DRAG_LIN    0.025f   /* resistencia del aire (lineal)      */
#define DRAG_ROT    0.03f    /* amortiguación del spin             */
#define MAGNUS_K    0.00028f /* fuerza de efecto: F = k*(omega×vel)*/

/* ─── Tipos ─────────────────────────────────────────── */
typedef struct { float x, y, z; }    Vec3;
typedef struct { float w, x, y, z; } Quat;

/* ─── Estado ────────────────────────────────────────── */
typedef struct {
    Vec3 pos;
    Vec3 vel;
    Vec3 euler;   /* orientación en radianes — solo se usa para render */
    Vec3 omega;   /* velocidad angular (rad/s)                         */
} Ball;

/* ─── Superficie ────────────────────────────────────── */
typedef struct { float restitution, friction; } Surface;
static const Surface GRASS  = {0.65f, 0.35f};
static const Surface CEMENT = {0.80f, 0.20f};
static const Surface MUD    = {0.40f, 0.55f};

static void ball_init(Ball *b) {
    b->pos   = (Vec3){0.f, RADIUS, 0.f};
    b->vel   = (Vec3){0.f, 0.f,   0.f};
    b->euler = (Vec3){0.f, 0.f,   0.f};
    b->omega = (Vec3){0.f, 0.f,   0.f};
}

/* ─── Patada ─────────────────────────────────────────── */
typedef struct { Vec3 dir; float impulso; Vec3 hit_offset; } Kick;

static void ball_kick(Ball *b, Kick k) {
    float len = sqrtf(k.dir.x*k.dir.x + k.dir.y*k.dir.y + k.dir.z*k.dir.z);
    if (len < 1e-8f) len = 1.f;
    float inv_m = 1.f / MASS,  inv_I = 1.f / INERTIA;
    float Jx = k.dir.x/len * k.impulso;
    float Jy = k.dir.y/len * k.impulso;
    float Jz = k.dir.z/len * k.impulso;
    b->vel.x += Jx * inv_m;
    b->vel.y += Jy * inv_m;
    b->vel.z += Jz * inv_m;
    /* torque = hit_offset × J → omega */
    b->omega.x += (k.hit_offset.y*Jz - k.hit_offset.z*Jy) * inv_I;
    b->omega.y += (k.hit_offset.z*Jx - k.hit_offset.x*Jz) * inv_I;
    b->omega.z += (k.hit_offset.x*Jy - k.hit_offset.y*Jx) * inv_I;
}

/* ─── Actualización (un paso) ───────────────────────────
 *
 *  Todo el modelo cabe en ~20 líneas.
 * ─────────────────────────────────────────────────────── */
static void ball_update(Ball *b, const Surface *s, float dt) {

    /* 1. Drag lineal (aproximación: multiplicar en vez de integrar) */
    float d = 1.f - DRAG_LIN * dt;
    b->vel.x *= d;
    b->vel.y  = b->vel.y * d - GRAVITY * dt;
    b->vel.z *= d;

    /* 2. Magnus — hace curvar la pelota con spin lateral
     *    F = MAGNUS_K * (omega × vel)   → aceleración sobre vel
     *    sin Magnus, KICK_CURVE es igual que KICK_STRAIGHT */
    float mk = MAGNUS_K * dt;
    b->vel.x += (b->omega.y*b->vel.z - b->omega.z*b->vel.y) * mk;
    b->vel.y += (b->omega.z*b->vel.x - b->omega.x*b->vel.z) * mk;
    b->vel.z += (b->omega.x*b->vel.y - b->omega.y*b->vel.x) * mk;

    /* 3. Integrar posición */
    b->pos.x += b->vel.x * dt;
    b->pos.y += b->vel.y * dt;
    b->pos.z += b->vel.z * dt;

    /* 4. Spin visual — euler += omega * dt, omega se amortigua */
    float sd = 1.f - DRAG_ROT * dt;
    b->omega.x *= sd;  b->omega.y *= sd;  b->omega.z *= sd;
    b->euler.x += b->omega.x * dt;
    b->euler.y += b->omega.y * dt;
    b->euler.z += b->omega.z * dt;

    /* 5. Rebote — sin modelo de impulsos, sin factor 2m/7
     *    Solo restitución + fricción horizontal directa */
    if (b->pos.y - RADIUS < 0.f) {
        b->pos.y = RADIUS;
        if (b->vel.y < 0.f) {
            b->vel.y  = -b->vel.y * s->restitution;
            float hf = 1.f - s->friction;
            b->vel.x *= hf;
            b->vel.z *= hf;
        }
        if (fabsf(b->vel.y) < 0.05f) b->vel.y = 0.f;
    }
}

/* ─── Render: euler → quat (solo al renderizar) ─────── */
static Quat euler_to_quat(Vec3 e) {
    float cr=cosf(e.x*.5f), sr=sinf(e.x*.5f);
    float cp=cosf(e.y*.5f), sp=sinf(e.y*.5f);
    float cy=cosf(e.z*.5f), sy=sinf(e.z*.5f);
    return (Quat){
        cr*cp*cy+sr*sp*sy,
        sr*cp*cy-cr*sp*sy,
        cr*sp*cy+sr*cp*sy,
        cr*cp*sy-sr*sp*cy
    };
}

/* Para motores que piden matriz 4x4 column-major */
static void euler_to_matrix(Vec3 e, float m[16]) {
    Quat q = euler_to_quat(e);
    float xx=q.x*q.x,yy=q.y*q.y,zz=q.z*q.z;
    float xy=q.x*q.y,xz=q.x*q.z,yz=q.y*q.z;
    float wx=q.w*q.x,wy=q.w*q.y,wz=q.w*q.z;
    m[ 0]=1-2*(yy+zz); m[ 1]=2*(xy+wz);   m[ 2]=2*(xz-wy);   m[ 3]=0;
    m[ 4]=2*(xy-wz);   m[ 5]=1-2*(xx+zz); m[ 6]=2*(yz+wx);   m[ 7]=0;
    m[ 8]=2*(xz+wy);   m[ 9]=2*(yz-wx);   m[10]=1-2*(xx+yy); m[11]=0;
    m[12]=0;            m[13]=0;            m[14]=0;            m[15]=1;
}

/* ─── Patadas predefinidas ──────────────────────────── */
static const Kick KICK_STRAIGHT    = {{1,0.40f,0}, 13.0f, {0,0,0}};
static const Kick KICK_CURVE_RIGHT = {{1,0.35f,0}, 10.0f, {0,0,-0.07f}};
static const Kick KICK_CURVE_LEFT  = {{1,0.35f,0}, 10.0f, {0,0, 0.07f}};
static const Kick KICK_LOB         = {{0.65f,0.76f,0}, 8.0f, {0,-0.07f,0}};
static const Kick KICK_PASS        = {{1,0.08f,0},  3.5f, {0,0,0}};
static const Kick KICK_VOLLEY      = {{1,0.15f,0.3f},14.f, {0,0.03f,-0.05f}};

/* ─── Simulación ────────────────────────────────────── */
static float v3len(Vec3 v){ return sqrtf(v.x*v.x+v.y*v.y+v.z*v.z); }

static void simulate(const char *name, Kick kick, const Surface *surf) {
    Ball b; ball_init(&b); ball_kick(&b, kick);

    printf("\n╔══════════════════════════════════════════╗\n");
    printf("║  %-40s║\n", name);
    printf("╚══════════════════════════════════════════╝\n");

    const float dt = 1.f/120.f;
    float t = 0.f, prev_vy = b.vel.y, peak_h = 0.f;
    int bounces = 0, steps = 0, pcnt = 0;

    while (t < 10.f && (v3len(b.vel) > 0.05f || b.pos.y > RADIUS+0.01f)) {
        ball_update(&b, surf, dt);
        t += dt; steps++; pcnt++;
        if (b.pos.y > peak_h) peak_h = b.pos.y;

        if (prev_vy < 0.f && b.vel.y >= 0.f && b.pos.y < RADIUS+0.05f) {
            bounces++;
            printf("  rebote #%d  t=%.2fs  pos=(%.1f, %.2f, %.1f)"
                   "  |v|=%.1f  omega.z=%.1f\n",
                   bounces, t, b.pos.x, b.pos.y, b.pos.z,
                   v3len(b.vel), b.omega.z);
        }
        prev_vy = b.vel.y;
        if (pcnt >= (int)(0.5f/dt)) {
            printf("  t=%4.1fs  pos=(%6.1f,%5.1f,%6.1f)  vel=(%5.1f,%4.1f,%4.1f)\n",
                   t, b.pos.x, b.pos.y, b.pos.z, b.vel.x, b.vel.y, b.vel.z);
            pcnt = 0;
        }
    }
    printf("  → Dist X: %.1f m  |  Altura máx: %.1f m  |  Rebotes: %d\n",
           b.pos.x, peak_h, bounces);
}

int main(void) {
    printf("╔══════════════════════════════════════════════╗\n");
    printf("║  Física de pelota para juego (simplificada)  ║\n");
    printf("╚══════════════════════════════════════════════╝\n");

    /* Demostrar que euler→quat funciona para render */
    {
        Ball demo; ball_init(&demo);
        ball_kick(&demo, KICK_CURVE_RIGHT);
        for (int i = 0; i < 60; i++) ball_update(&demo, &GRASS, 1.f/120.f);
        Quat q = euler_to_quat(demo.euler);
        printf("\nRender tras 0.5s (KICK_CURVE_RIGHT en césped):\n");
        printf("  euler : roll=%.1f° pitch=%.1f° yaw=%.1f°\n",
               demo.euler.x*180.f/(float)M_PI,
               demo.euler.y*180.f/(float)M_PI,
               demo.euler.z*180.f/(float)M_PI);
        printf("  quat  : w=%.4f x=%.4f y=%.4f z=%.4f\n\n",
               q.w, q.x, q.y, q.z);
    }

    simulate("TIRO RECTO      (césped)",      KICK_STRAIGHT,    &GRASS);
    simulate("EFECTO DERECHA  (césped)",      KICK_CURVE_RIGHT, &GRASS);
    simulate("EFECTO IZQUIERDA (cemento)",    KICK_CURVE_LEFT,  &CEMENT);
    simulate("GLOBO / LOB     (barro)",       KICK_LOB,         &MUD);
    simulate("PASE CORTO      (césped)",      KICK_PASS,        &GRASS);
    simulate("VOLEA CON EFECTO (cemento)",    KICK_VOLLEY,      &CEMENT);
    return 0;
}
