# Guía de Parámetros y Constantes de Física (Escala 50% - Sensible Soccer Style)

Especificaciones técnicas y constantes de simulación para motor 2.5D Pixel Art (Z-Up).

---

## 1. Escala y Dimensiones del Mundo

* **Referencia Base:** Pelota de `16x16 px` = $0.22{ m}$ (diámetro real).
* **Escala Espacial (1:1 real):** $1{ metro} \approx 72.7{ px}$.
* **Escala de Cancha (50% Sensible Soccer):** $1{ metro} \approx 36.35{ px}$ (El terreno se reduce a la mitad para favorecer la jugabilidad, mientras que los elementos mantendrán proporciones visuales claras).

### Tabla de Tamaños (Píxeles)

| Entidad | Dimensión Real | Tamaño (Píxeles) | Notas / Sprite |
| :--- | :--- | :--- | :--- |
| **Pelota** | $0.22{ m}$ | **$16 x 16{ px}$** | Sprite base de referencia |
| **Jugador (Sombra / Base)** | $0.60{ m}$ | **$22 x 12{ px}$** | Colisión circular en el piso |
| **Jugador (Alto Sprite)** | $1.80{ m}$ | **$65 x 65{ px}$** | Sprite del jugador ($180{ px}$ en $1:1 \rightarrow 65{ px}$ en $50\%$) |
| **Arco (Ancho $X$)** | $7.32{ m}$ | **$266{ px}$** | De $X = -133$ a $X = +133$ |
| **Arco (Alto $Z$)** | $2.44{ m}$ | **$88{ px}$** | Altura del travesaño en eje $Z$ |
| **Arco (Profundidad $Y$)** | $2.00{ m}$ | **$72{ px}$** | Profundidad de la red |
| **Área Chica** | $5.50 x 18.32{ m}$ | **$200 x 666{ px}$** | Profundidad $Y x$ Ancho $X$ |
| **Área Grande** | $16.50 x 40.32{ m}$ | **$600 x 1466{ px}$** | Profundidad $Y x$ Ancho $X$ |
| **Cancha Completa** | $105 x 68{ m}$ | **$3816 x 2470{ px}$** | Dimensiones totales del campo |

---

## 2. Velocidades de Entidades (60 FPS)

| Entidad / Acción | Vel. Real (${km/h}$) | Vel. Absoluta (${px/s}$) | Vel. por Frame (${px/frame}$) |
| :--- | :--- | :--- | :--- |
| **Trote de Jugador** | $12{ km/h}$ | $120{ px/s}$ | $2.0{ px/f}$ |
| **Pique / Sprint** | $30{ km/h}$ | $300{ px/s}$ | $5.0{ px/f}$ |
| **Arquero (Carrera Lateral)** | $18{ km/h}$ | $180{ px/s}$ | $3.0{ px/f}$ |
| **Arquero (Estirada / Vuelo)** | $35{ km/h}$ | $350{ px/s}$ | $5.8{ px/f}$ |
| **Pase Raso (Pelota)** | $45{ km/h}$ | $450{ px/s}$ | $7.5{ px/f}$ |
| **Remate Fuerte (Pelota)** | $110{ km/h}$ | $1100{ px/s}$ | $18.3{ px/f}$ |
| **Tiro Bombeado (Pelota)** | $80{ km/h}$ | $800{ px/s}$ | $13.3{ px/f}$ |

---

## 3. Configuración C99 (`physics_config.h`)

```c
#ifndef PHYSICS_CONFIG_H
#define PHYSICS_CONFIG_H

// --- ESCALA ESPACIAL ---
#define PIXEL_SCALE_50       36.35f   // 1 metro = 36.35 pixeles

// --- PROPIEDADES DE LA PELOTA ---
#define BALL_MASS            0.45f    // 0.45 kg
#define BALL_UI_RADIUS       32.0f    // Radio del selector UI para patear
#define BALL_PHYSICAL_RADIUS 8.0f     // Radio fisico real (16x16 px)

// --- GRAVEDAD Y FUERZAS ---
// Gravedad real: 9.81 m/s^2 * 36.35 px/m = ~356.5 px/s^2
#define GRAVITY_ACCEL       -356.5f   

// Fuerzas de Patada (Fuerza = Velocidad_Deseada * Masa)
#define FORCE_PASS           202.5f   // Genera ~450 px/s
#define FORCE_POWER_SHOT     495.0f   // Genera ~1100 px/s

// --- COEFICIENTES DE ARODINÁMICA Y SPIN ---
#define K_DRAG               0.0015f  // Resistencia del aire
#define K_MAGNUS             0.0008f  // Fuerza del Efecto Magnus (Comba)
#define K_SPIN_TORQUE        1.80f    // Transferencia de torque del botín al spin
#define BOUNCE_RESTITUTION   0.70f    // Restitución tras el pique en el piso

// --- DIMENSIONES DEL ARCO (EJE Y_GOL = 2470.0f) ---
#define GOAL_LINE_Y          2470.0f
#define GOAL_POST_LEFT_X    -133.0f
#define GOAL_POST_RIGHT_X    133.0f
#define GOAL_HEIGHT_Z        88.0f
#define GOAL_DEPTH_Y         72.0f
#define POST_RADIUS          4.0f     // 4px de grosor para los palos

#endif // PHYSICS_CONFIG_H


#include <stdio.h>
#include <math.h>

/* ============================================================================
   CONSTANTES CONFIGURABLES
   ============================================================================ */

// Parámetros de la Pelota y Física Global
#define BALL_MASS         0.45f    // Masa de la pelota en kg (estándar FIFA ~450g)
#define BALL_UI_RADIUS    32.0f    // Radio visual de la pelota en el selector (píxeles)
#define EFFECTIVE_MARGIN  0.85f    // Limite del radio eficaz (85% de 32px = 27.2px)
#define MIN_MISHIT_FORCE  0.20f    // Penalización mínima de fuerza por pifiada (20%)

// Constantes de Integración y Simulación
#define GRAVITY_STEP      -0.20f   // Caída de velocidad Z por paso (según tu r3forth)
#define K_DRAG            0.005f   // Resistencia del aire
#define K_MAGNUS          0.002f   // Fuerza de sustentación / comba
#define K_SPIN_TORQUE     2.50f    // Transferencia de torque del impacto al spin
#define BOUNCE_RESTITUTION 0.70f   // Conservación de velocidad tras el pique (70%)

/* ============================================================================
   ESTRUCTURAS Y VECTOR MATH 3D (Z-UP)
   ============================================================================ */

typedef struct {
    float x, y, z;
} Vec3;

typedef struct {
    Vec3 pos;   // Posición (x, y, z) - Z es la altura
    Vec3 vel;   // Velocidad (vx, vy, vz)
    Vec3 spin;  // Velocidad angular (spin_x, spin_y, spin_z)
    float mass; // Masa de la pelota
} Ball;

static inline Vec3 vec3_add(Vec3 a, Vec3 b) {
    return (Vec3){a.x + b.x, a.y + b.y, a.z + b.z};
}

static inline Vec3 vec3_scale(Vec3 v, float s) {
    return (Vec3){v.x * s, v.y * s, v.z * s};
}

static inline Vec3 vec3_cross(Vec3 a, Vec3 b) {
    return (Vec3){
        a.y * b.z - a.z * b.y,
        a.z * b.x - a.x * b.z,
        a.x * b.y - a.y * b.x
    };
}

static inline float vec3_len(Vec3 v) {
    return sqrtf(v.x * v.x + v.y * v.y + v.z * v.z);
}

/* ============================================================================
   LÓGICA DE FÍSICA Y PATADA
   ============================================================================ */

// Inicializa la patada recibiendo el vector de dirección y los deltas normalizados (-1 a 1)

void kick_ball_normalized(Ball *ball, Vec3 dir_norm, float force, float norm_dx, float norm_dy) {
    // 1. Asignar velocidad lineal inicial según fuerza y masa
    ball->vel = vec3_scale(dir_norm, force / ball->mass);

    // 2. Extraer dirección horizontal plana (XY) para orientar el spin
    float len_xy = sqrtf(dir_norm.x * dir_norm.x + dir_norm.y * dir_norm.y);
    float dir_x = 0.0f;
    float dir_y = 0.0f;

    if (len_xy > 0.0001f) {
        dir_x = dir_norm.x / len_xy;
        dir_y = dir_norm.y / len_xy;
    }

    // 3. Generar velocidad angular (Spin)
    // Impacto vertical (norm_dy):
    //   dy < 0 (Abajo)  -> Backspin  -> Magnus sube en +Z (flota/eleva)
    //   dy > 0 (Arriba) -> Topspin   -> Magnus baja en -Z (cae rápido/rasante)
    ball->spin.x = -norm_dy * dir_y * K_SPIN_TORQUE * force;
    ball->spin.y =  norm_dy * dir_x * K_SPIN_TORQUE * force;

    // Impacto horizontal (norm_dx):
    //   dx < 0 (Izquierda) -> Comba a la derecha
    //   dx > 0 (Derecha)   -> Comba a la izquierda
    ball->spin.z = -norm_dx * K_SPIN_TORQUE * force;
}

// ============================================================================
// CÁLCULO DE IMPULSO AL PATEAR (Ajustado para Z positivo hacia arriba)
// ============================================================================
// F_power : Fuerza del disparo (ej: FORCE_POWER_SHOT)
// dir_x, dir_y : Vector unitario de dirección en la cancha (cos, sin)
// hit_x, hit_z : Offsets de contacto en la pelota [-1.0f a 1.0f]

void apply_kick_force(Ball *ball, float F_power, float dir_x, float dir_y, float hit_x, float hit_z) {
    // 1. Inversión de Z: Pegar abajo (hit_z < 0) eleva la pelota (fz > 0)
    float z_factor = -hit_z; 
    
    // Clampeamos el factor vertical
    if (z_factor < -1.0f) z_factor = -1.0f;
    if (z_factor >  1.0f) z_factor =  1.0f;

    // Componente vertical directa
    float Fz = F_power * z_factor;

    // Magnitud restante de fuerza en el plano XY (Piso)
    // Para conservar la energía total: F_xy = F_power * sqrt(1 - z_factor^2)
    float horizontal_scale = sqrtf(1.0f - z_factor * z_factor);
    float F_xy = F_power * horizontal_scale;

    float Fx = F_xy * dir_x;
    float Fy = F_xy * dir_y;

    // 2. Transferencia a Velocidad Lineal (v = F / mass)
    ball->vel.vx += Fx / BALL_MASS;
    ball->vel.vy += Fy / BALL_MASS;
    ball->vel.vz += Fz / BALL_MASS; // Si hit_z era negativo, vz recibe impulso POSITIVO

    // 3. Generación de Spin por Torque
    // Hit_z < 0 genera Backspin (mantiene la pelota más tiempo volando por Magnus)
    // Hit_x determina el giro tangencial (Comba)
    
    // Perpendicular al avance para el Backspin/Topspin
    ball->spin.sx += (-dir_y) * (z_factor * K_SPIN_TORQUE);
    ball->spin.sy += ( dir_x) * (z_factor * K_SPIN_TORQUE);
    
    // Giro sobre su propio eje Z para la Comba (Sidespin)
    ball->spin.sz += (-hit_x) * K_SPIN_TORQUE;
}

// descomposicion
void update_ball_physics(Ball *ball, float dt) {
    const float K_DRAG_M   = K_DRAG / BALL_MASS;   
    const float K_MAGNUS_M = K_MAGNUS / BALL_MASS; 

    // 1. Magnitud Escalar de Velocidad al Inicio del Frame
    float v2 = ball->vel.vx * ball->vel.vx + 
               ball->vel.vy * ball->vel.vy + 
               ball->vel.vz * ball->vel.vz;

    if (v2 > 0.000001f) {
        float v_len = sqrtf(v2);
        
        // Factor de atenuación directa por Drag para este frame (1.0 - aten)
        float drag_step = 1.0f + (-K_DRAG_M * v_len * dt);

        // 2. Calcular Aceleraciones Puramente Angulares (Magnus) + Gravedad
        // Se usan las velocidades ORIGINALES del frame sin sobreescribir nada
        float ax_mag = (ball->spin.sz * ball->vel.vy - ball->spin.sy * ball->vel.vz) * K_MAGNUS_M;
        float ay_mag = (ball->spin.sx * ball->vel.vz - ball->spin.sz * ball->vel.vx) * K_MAGNUS_M;
        float az_mag = (ball->spin.sy * ball->vel.vx - ball->spin.sx * ball->vel.vy) * K_MAGNUS_M + GRAVITY_ACCEL;

        // 3. Recién ahora se sobreescriben las Velocidades de forma independiente
        ball->vel.vx = (ball->vel.vx * drag_step) + (ax_mag * dt);
        ball->vel.vy = (ball->vel.vy * drag_step) + (ay_mag * dt);
        ball->vel.vz = (ball->vel.vz * drag_step) + (az_mag * dt);
    }

    // 4. Integrar Posición (Piso/Mundo)
    ball->pos.x += ball->vel.vx * dt;
    ball->pos.y += ball->vel.vy * dt;
    ball->pos.z += ball->vel.vz * dt;

    // Decaimiento del Spin en el aire
    float spin_decay = 1.0f - 0.1f * dt;
    ball->spin.sx *= spin_decay;
    ball->spin.sy *= spin_decay;
    ball->spin.sz *= spin_decay;

    // 5. Colisión y Rebote en el Piso (Z = 0)
    if (ball->pos.z < 0.0f) {
        ball->pos.z = 0.0f; // Clampear a la superficie

        // Inversión vertical y restitución de energía
        ball->vel.vz *= -BOUNCE_RESTITUTION;
        ball->vel.vx *=  BOUNCE_RESTITUTION;
        ball->vel.vy *=  BOUNCE_RESTITUTION;

        // Fricción disipa el giro tras el pique
        ball->spin.sx *= 0.3f;
        ball->spin.sy *= 0.3f;
        ball->spin.sz *= 0.5f;
    }
}
/* ============================================================================
   EJEMPLO DE PRUEBA / MAIN
   ============================================================================ */

int main(void) {
    Ball ball = {
        .pos  = {0.0f, 0.0f, 0.0f},
        .vel  = {0.0f, 0.0f, 0.0f},
        .spin = {0.0f, 0.0f, 0.0f},
        .mass = BALL_MASS
    };

    // Tiro hacia adelante (+Y) ligeramente elevado (+Z)
    Vec3 dir = {0.0f, 0.9f, 0.3f};
    float len = vec3_len(dir);
    Vec3 dir_norm = vec3_scale(dir, 1.0f / len);

    // Impacto de UI: 15px a la derecha (dx), 20px abajo del centro (dy)
    // Debería generar comba a la izquierda y elevar el tiro (backspin)
    float dx_px = 15.0f;
    float dy_px = -20.0f;
    float force = 12.0f;

    kick_ball_from_ui(&ball, dir_norm, force, dx_px, dy_px);

    printf("--- INICIO DEL TIRO ---\n");
    printf("Velocidad Inicial: (%.2f, %.2f, %.2f)\n", ball.vel.x, ball.vel.y, ball.vel.z);
    printf("Spin Inicial:      (%.2f, %.2f, %.2f)\n\n", ball.spin.x, ball.spin.y, ball.spin.z);

    // Simular 60 pasos (~1 segundo a 60 FPS)
    float dt = 1.0f / 60.0f;
    for (int step = 1; step <= 60; step++) {
        update_ball_physics(&ball, dt);
        if (step % 10 == 0) {
            printf("Paso %2d | Pos: (X: %6.2f, Y: %6.2f, Z: %6.2f) | Vel Z: %6.2f\n",
                   step, ball.pos.x, ball.pos.y, ball.pos.z, ball.vel.vz);
        }
    }

    return 0;
}

void check_goal_collision(Ball *ball) {
    float post_r = POST_RADIUS + BALL_PHYSICAL_RADIUS; // Radio combinado de colisión
    float post_r_sq = post_r * post_r;

    // =========================================================================
    // 1. Detección y Rebote en los Palos (Cilindros Verticales en Z)
    // =========================================================================
    // Solo evalúa si la pelota está a una altura menor o igual al travesaño
    if (ball->pos.z <= GOAL_HEIGHT_Z + post_r) {
        float posts_x[2] = { GOAL_POST_LEFT_X, GOAL_POST_RIGHT_X };

        for (int i = 0; i < 2; i++) {
            float px = posts_x[i];
            float dx = ball->pos.x - px;
            float dy = ball->pos.y - GOAL_LINE_Y;
            float dist_sq = dx * dx + dy * dy;

            if (dist_sq < post_r_sq && dist_sq > 0.0001f) {
                float dist = sqrtf(dist_sq);
                float nx = dx / dist; // Normal de choque en X
                float ny = dy / dist; // Normal de choque en Y

                // Separar la pelota del palo para evitar que quede atascada
                ball->pos.x = px + nx * post_r;
                ball->pos.y = GOAL_LINE_Y + ny * post_r;

                // Reflejar la velocidad en el plano XY respecto a la normal del choque
                float dot = ball->vel.x * nx + ball->vel.y * ny;
                if (dot < 0.0f) { // Solo si va hacia adentro del palo
                    ball->vel.x = (ball->vel.x - 2.0f * dot * nx) * POST_RESTITUTION;
                    ball->vel.y = (ball->vel.y - 2.0f * dot * ny) * POST_RESTITUTION;
                }

                // El choque con el palo disipa casi todo el spin
                ball->spin = vec3_scale(ball->spin, 0.2f);
                return; // Procesa una colisión por frame
            }
        }
    }

    // =========================================================================
    // 2. Detección y Rebote en el Travesaño (Cilindro Horizontal en X)
    // =========================================================================
    // Evalúa si está dentro del ancho de la boca del arco
    if (ball->pos.x >= GOAL_POST_LEFT_X - post_r && ball->pos.x <= GOAL_POST_RIGHT_X + post_r) {
        float dy = ball->pos.y - GOAL_LINE_Y;
        float dz = ball->pos.z - GOAL_HEIGHT_Z;
        float dist_sq = dy * dy + dz * dz;

        if (dist_sq < post_r_sq && dist_sq > 0.0001f) {
            float dist = sqrtf(dist_sq);
            float ny = dy / dist; // Normal en Y
            float nz = dz / dist; // Normal en Z

            // Separación física
            ball->pos.y = GOAL_LINE_Y + ny * post_r;
            ball->pos.z = GOAL_HEIGHT_Z + nz * post_r;

            // Reflejar velocidad en el plano YZ
            float dot = ball->vel.y * ny + ball->vel.z * nz;
            if (dot < 0.0f) {
                ball->vel.y = (ball->vel.y - 2.0f * dot * ny) * POST_RESTITUTION;
                ball->vel.z = (ball->vel.z - 2.0f * dot * nz) * POST_RESTITUTION;
            }

            ball->spin = vec3_scale(ball->spin, 0.2f);
            return;
        }
    }

    // =========================================================================
    // 3. Área Interna del Gol y Atenuación por la Red
    // =========================================================================
    // Verifica si la pelota superó la línea de gol por dentro del marco
    int inside_x = (ball->pos.x > GOAL_POST_LEFT_X) && (ball->pos.x < GOAL_POST_RIGHT_X);
    int inside_z = (ball->pos.z >= 0.0f) && (ball->pos.z < GOAL_HEIGHT_Z);
    int past_line = (ball->pos.y > GOAL_LINE_Y);

    if (inside_x && inside_z && past_line) {
        // A. Fricción progresiva de la red en todo el volumen interno
        ball->vel = vec3_scale(ball->vel, NET_DRAG);
        ball->spin = vec3_scale(ball->spin, 0.1f);

        // B. Pared trasera de la red
        if (ball->pos.y >= GOAL_LINE_Y + GOAL_DEPTH_Y) {
            ball->pos.y = GOAL_LINE_Y + GOAL_DEPTH_Y;
            ball->vel.y *= -NET_RESTITUTION; // Rebote casi nulo
        }

        // C. Paredes laterales de la red (redes del costado)
        if (ball->pos.x <= GOAL_POST_LEFT_X + BALL_PHYSICAL_RADIUS) {
            ball->pos.x = GOAL_POST_LEFT_X + BALL_PHYSICAL_RADIUS;
            ball->vel.x *= -NET_RESTITUTION;
        } else if (ball->pos.x >= GOAL_POST_RIGHT_X - BALL_PHYSICAL_RADIUS) {
            ball->pos.x = GOAL_POST_RIGHT_X - BALL_PHYSICAL_RADIUS;
            ball->vel.x *= -NET_RESTITUTION;
        }

        // D. Techo de la red
        if (ball->pos.z >= GOAL_HEIGHT_Z - BALL_PHYSICAL_RADIUS) {
            ball->pos.z = GOAL_HEIGHT_Z - BALL_PHYSICAL_RADIUS;
            ball->vel.z *= -NET_RESTITUTION;
        }
    }
}

#include <math.h>

/* ============================================================================
   ESTRUCTURAS Y CONFIGURACIÓN DEL ARQUERO
   ============================================================================ */

typedef enum {
    KEEPER_IDLE,        // Esperando / Posicionándose
    KEEPER_MOVING,      // Corriendo lateralmente
    KEEPER_DIVING,      // En el aire (volando a atajar)
    KEEPER_RECOVERING   // En el suelo levantándose
} KeeperState;

typedef struct {
    Vec3 pos;             // Posición (X, Y, Z) - Usualmente Y = 445 (frente a la línea)
    Vec3 vel;             // Velocidad actual del arquero
    KeeperState state;    // Estado actual de la IA

    // Atributos Configurables (Nivel de Dificultad)
    float speed;          // Velocidad lateral al correr (px/s) [ej: 120.0f]
    float dive_speed;     // Velocidad de impulso en la estirada [ej: 250.0f]
    float dive_reach_x;   // Alcance máximo horizontal tirándose [ej: 40.0f]
    float dive_reach_z;   // Alcance máximo vertical tirándose [ej: 30.0f]
    float reaction_time;  // Retardo en reaccionar tras la patada (segundos) [ej: 0.15s]
    float error_margin;   // Margen de error en predicción (px) [ej: 0.0f a 15.0f]

    // Variables internas de decisión
    float reaction_timer;
    Vec3 target_pos;      // Posición objetivo proyectada donde atajaría
    int will_dive;        // 1 si requiere tirarse, 0 si llega caminando
} Goalkeeper;

/* ============================================================================
   PREDICCIÓN DE TRAYECTORIA DE LA PELOTA
   ============================================================================ */

// Simula la pelota en el futuro para saber dónde cruza Y = goal_y
int predict_ball_intersection(Ball ball_copy, float goal_y, float dt, Vec3 *out_target, float *out_time) {
    float t = 0.0f;
    const float MAX_SIM_TIME = 3.0f; // Máximo 3 segundos de simulación en el futuro

    while (t < MAX_SIM_TIME) {
        // Avanzar copia de física
        update_ball_physics(&ball_copy, dt);
        check_goal_collision(&ball_copy); // Opcional para desviaciones en palos
        t += dt;

        // Si la pelota cruzó la línea de gol
        if (ball_copy.pos.y >= goal_y) {
            *out_target = ball_copy.pos;
            *out_time = t;
            return 1; // Cruzó la línea
        }

        // Si la pelota se detuvo o va hacia atrás
        if (vec3_len(ball_copy.vel) < 0.1f || ball_copy.vel.y <= 0.0f) {
            break;
        }
    }

    return 0; // La pelota no llega al arco
}

/* ============================================================================
   LÓGICA Y ACTUALIZACIÓN DE IA DE ARQUERO
   ============================================================================ */

// Llamar inmediatamente cuando el jugador patea la pelota
void goalkeeper_on_kick(Goalkeeper *gk, Ball ball, float goal_y, float dt) {
    gk->reaction_timer = gk->reaction_time;
    gk->state = KEEPER_IDLE;

    Vec3 projected_target;
    float time_to_reach;

    // Proyectar dónde estará la pelota
    if (predict_ball_intersection(ball, goal_y, dt, &projected_target, &time_to_reach)) {
        
        // Agregar imperfección según el nivel de dificultad
        if (gk->error_margin > 0.0f) {
            float noise = ((float)(rand() % 200) - 100.0f) / 100.0f; // -1.0 a 1.0
            projected_target.x += noise * gk->error_margin;
        }

        gk->target_pos = projected_target;

        // Evaluar distancia desde el arquero hasta el punto de impacto
        float dist_x = fabsf(projected_target.x - gk->pos.x);
        float time_available = time_to_reach - gk->reaction_time;

        // ¿Llega caminando/corriendo?
        if (dist_x <= gk->speed * time_available) {
            gk->will_dive = 0;
        } else {
            gk->will_dive = 1; // Necesitará tirarse
        }
    } else {
        // El tiro no va al arco: mantener posición central
        gk->target_pos = (Vec3){0.0f, goal_y - 5.0f, 0.0f};
        gk->will_dive = 0;
    }
}

// Bucle principal del arquero (Llamar en el update de la escena)
void update_goalkeeper(Goalkeeper *gk, Ball *ball, float dt) {
    // 1. Manejo del tiempo de reacción
    if (gk->reaction_timer > 0.0f) {
        gk->reaction_timer -= dt;
        return; // Aún no reacciona
    }

    // 2. Máquina de Estados del Arquero
    switch (gk->state) {
        case KEEPER_IDLE:
        case KEEPER_MOVING: {
            float dx = gk->target_pos.x - gk->pos.x;

            if (gk->will_dive && fabsf(dx) > 10.0f) {
                // Iniciar tirada (estirada)
                gk->state = KEEPER_DIVING;
                float dir_x = (dx > 0.0f) ? 1.0f : -1.0f;
                float dz = (gk->target_pos.z > 10.0f) ? 1.0f : 0.2f; // Tirada alta o baja

                gk->vel.x = dir_x * gk->dive_speed;
                gk->vel.z = dz * (gk->dive_speed * 0.5f);
            } else if (fabsf(dx) > 2.0f) {
                // Correr lateralmente
                gk->state = KEEPER_MOVING;
                float dir_x = (dx > 0.0f) ? 1.0f : -1.0f;
                gk->pos.x += dir_x * gk->speed * dt;
            }
            break;
        }

        case KEEPER_DIVING: {
            // Mover en el aire con impulso
            gk->pos.x += gk->vel.x * dt;
            gk->pos.z += gk->vel.z * dt;

            // Gravedad ligera en la caída del vuelo
            gk->vel.z -= 9.8f * 20.0f * dt; 

            // Tocar suelo tras la tirada
            if (gk->pos.z <= 0.0f) {
                gk->pos.z = 0.0f;
                gk->vel = (Vec3){0.0f, 0.0f, 0.0f};
                gk->state = KEEPER_RECOVERING;
            }
            break;
        }

        case KEEPER_RECOVERING:
            // Tiempo de levantarse del suelo
            break;
    }

    // =========================================================================
    // 3. Colisión Física con la Pelota (Atajada)
    // =========================================================================
    float HANDS_RADIUS = (gk->state == KEEPER_DIVING) ? 18.0f : 10.0f; // Mayor rango si vuela
    
    float dx = ball->pos.x - gk->pos.x;
    float dy = ball->pos.y - gk->pos.y;
    float dz = ball->pos.z - gk->pos.z;
    float dist = sqrtf(dx * dx + dy * dy + dz * dz);

    if (dist < HANDS_RADIUS) {
        // Atajada: Desviar la pelota o frenarla
        ball->vel.x = dx * 10.0f; // Rebota hacia afuera según el impacto
        ball->vel.y = -fabsf(ball->vel.y) * 0.4f; // Sale rebotada hacia adelante de la cancha
        ball->vel.z = fabsf(dz) * 5.0f;
        ball->spin = vec3_scale(ball->spin, 0.1f);
    }
}

