#include <stdio.h>
#include <stdbool.h>
#include <string.h>

#define MAX_SCENES    16
#define MAX_ENTITIES  32
#define MAX_CHOICES   4
#define MAX_TEXT_LEN  128

// --- TIPOS DE ENTIDADES ---
typedef enum {
    ENT_DECORATION, // No interactuable
    ENT_DOOR,       // Cambia de escena
    ENT_NPC,        // Lanza un diálogo
    ENT_ITEM        // Se puede recoger / cambia un estado
} EntityType;

// --- ESTRUCTURA DE ENTIDADES (Objetos, NPCs, Puertas) ---
typedef struct {
    char name[32];
    EntityType type;
    int x;              // Posición X en la escena (coordenada del mundo)
    int width;
    int sprite_id;
    bool active;        // Si está oculto o desactivado (ej: objeto ya tomado)
    
    // Datos de interacción
    int target_scene;   // Para tipo ENT_DOOR
    int target_dialog;  // Para tipo ENT_NPC
    int state_trigger;  // Qué flag del mundo altera o comprueba (ID de flag)
    int state_value;    // Qué valor le asigna o requiere
} Entity;

// --- ESTRUCTURA DE ESCENAS ---
typedef struct {
    char name[64];
    int background_id;
    int width;          // Ancho real de la imagen de fondo (para scroll)
    
    // Conexiones por bordes (-1 si está bloqueado)
    int exit_left_scene;
    int exit_right_scene;
    
    // Entidades dentro de esta escena (Índices al array global de entidades)
    int entity_ids[8];
    int entity_count;
} Scene;

// --- SISTEMA DE DIÁLOGOS (Estilo secuencia lineal) ---
typedef struct {
    char speaker[16];
    char text[MAX_TEXT_LEN];
    int next_node;       // Siguiente nodo de texto (-1 si termina)
    int state_mod_flag;  // Modifica un estado al hablar (-1 si ninguno)
    int state_mod_val;
} DialogNode;

// --- ESTADO GLOBAL DEL JUEGO (En memoria viva) ---
typedef struct {
    int current_scene;
    int player_x;
    int player_speed;
    int screen_width;
    int camera_x;        // Determinado por el scroll
    
    // Base de datos de la historia activa
    Scene scenes[MAX_SCENES];
    Entity entities[MAX_ENTITIES];
    DialogNode dialogs[64];
    
    // Flags de estado del mundo (Simple array de enteros clave-valor por índice)
    int world_flags[32]; 
    
    // Control del bucle interno
    bool is_in_dialog;
    int current_dialog_node;
} GameState;

// --- FUNCIONES CORE DEL MOTOR ---

void update_camera(GameState *game) {
    // Centrar cámara en el jugador con límites del ancho de la escena
    game->camera_x = game->player_x - (game->screen_width / 2);
    if (game->camera_x < 0) game->camera_x = 0;
    int max_scroll = game->scenes[game->current_scene].width - game->screen_width;
    if (game->camera_x > max_scroll) game->camera_x = max_scroll;
}

void interact(GameState *game) {
    Scene *curr_room = &game->scenes[game->current_scene];
    
    // Buscar si el jugador colisiona con alguna entidad activa usando Barra de Espacio
    for (int i = 0; i < curr_room->entity_count; i++) {
        Entity *ent = &game->entities[curr_room->entity_ids[i]];
        if (!ent->active) continue;
        
        // Verificación de colisión simple en 1D (X) entre jugador y entidad
        if (game->player_x >= ent->x && game->player_x <= (ent->x + ent->width)) {
            
            switch (ent->type) {
                case ENT_DOOR:
                    game->current_scene = ent->target_scene;
                    game->player_x = 50; // Posición inicial por defecto al entrar
                    printf("[Motor] Cambiando a escena: %s\n", game->scenes[game->current_scene].name);
                    break;
                    
                case ENT_NPC:
                    game->is_in_dialog = true;
                    game->current_dialog_node = ent->target_dialog;
                    break;
                    
                case ENT_ITEM:
                    printf("[Motor] Has interactuado con objeto: %s\n", ent->name);
                    if (ent->state_trigger >= 0) {
                        game->world_flags[ent->state_trigger] = ent->state_value;
                    }
                    ent->active = false; // Desparece del mundo al tomarlo
                    break;
                    
                default:
                    break;
            }
            return; // Detiene tras la primera interacción válida
        }
    }
}

void process_input(GameState *game, int key, bool is_pressed) {
    if (game->is_in_dialog) {
        if (is_pressed && key == ' ') { // Espacio pasa el texto del diálogo
            DialogNode *node = &game->dialogs[game->current_dialog_node];
            
            // Aplicar efectos secundarios del diálogo si existen
            if (node->state_mod_flag >= 0) {
                game->world_flags[node->state_mod_flag] = node->state_mod_val;
            }
            
            if (node->next_node == -1) {
                game->is_in_dialog = false; // Fin de la conversación
                printf("[Diálogo] --- Fin de la conversación ---\n");
            } else {
                game->current_dialog_node = node->next_node;
            }
        }
        return; // Bloquea el movimiento si se está hablando
    }

    // Control de movimiento y bordes
    Scene *curr_room = &game->scenes[game->current_scene];
    if (is_pressed) {
        if (key == 'L') { // Flecha Izquierda simulada
            game->player_x -= game->player_speed;
            if (game->player_x < 0) {
                if (curr_room->exit_left_scene >= 0) {
                    game->current_scene = curr_room->exit_left_scene;
                    game->player_x = game->scenes[game->current_scene].width - 60; // Aparece al final derecho
                } else {
                    game->player_x = 0; // Pared invisible
                }
            }
        } 
        else if (key == 'R') { // Flecha Derecha simulada
            game->player_x += game->player_speed;
            if (game->player_x > curr_room->width) {
                if (curr_room->exit_right_scene >= 0) {
                    game->current_scene = curr_room->exit_right_scene;
                    game->player_x = 10; // Aparece al inicio izquierdo
                } else {
                    game->player_x = curr_room->width;
                }
            }
        } 
        else if (key == ' ') { // Barra Espacio
            interact(game);
        }
    }
    update_camera(game);
}

void render_frame_debug(GameState *game) {
    if (game->is_in_dialog) {
        DialogNode *node = &game->dialogs[game->current_dialog_node];
        printf("\n========================================\n");
        printf("%s: \"%s\" [Espacio para continuar]\n", node->speaker, node->text);
        printf("========================================\n");
    } else {
        Scene *curr = &game->scenes[game->current_scene];
        printf("\n--- ESCENA: %s (CamX: %d) ---\n", curr->name, game->camera_x);
        printf("Jugador en X: %d. En pantalla: %d\n", game->player_x, game->player_x - game->camera_x);
        
        printf("Entidades visibles: ");
        for (int i = 0; i < curr->entity_count; i++) {
            Entity *ent = &game->entities[curr->entity_ids[i]];
            if (ent->active) {
                printf("[%s en X:%d] ", ent->name, ent->x);
            }
        }
        printf("\n----------------------------------------\n");
    }
}

int main() {
    GameState game = {0};
    game.screen_width = 320; // Pantalla retro clásica tipo NES/DOS
    game.player_x = 40;
    game.player_speed = 15;
    game.current_scene = 0;  // Empieza en la Plaza (Escena 0)
    
    // --- FLAG IDS ---
    int FLAG_TIENE_COLGANTE = 0;
    int FLAG_MERCADER_CONTENTO = 1;

    // ==========================================
    // CONFIGURACIÓN DE DATA (La Historia)
    // ==========================================

    // Escena 0: Plaza (Imagen ancha de 640px, genera Scroll)
    strcpy(game.scenes[0].name, "Plaza del Mercado");
    game.scenes[0].width = 640; 
    game.scenes[0].exit_left_scene = -1;
    game.scenes[0].exit_right_scene = 1; // Lleva al Bosque si caminas todo a la derecha
    game.scenes[0].entity_count = 1;
    game.scenes[0].entity_ids[0] = 0;    // Contiene la puerta a la taberna

    // Escena 1: Bosque (Imagen de 320px, fija en pantalla)
    strcpy(game.scenes[1].name, "Sendero del Bosque");
    game.scenes[1].width = 320;
    game.scenes[1].exit_left_scene = 0;  // Volver a la plaza caminando a la izquierda
    game.scenes[1].exit_right_scene = -1;
    game.scenes[1].entity_count = 1;
    game.scenes[1].entity_ids[0] = 1;    // Contiene el colgante tirado

    // Escena 2: Taberna (Escena pequeña interior)
    strcpy(game.scenes[2].name, "Interior de la Taberna");
    game.scenes[2].width = 320;
    game.scenes[2].exit_left_scene = -1;
    game.scenes[2].exit_right_scene = -1;
    game.scenes[2].entity_count = 2;
    game.scenes[2].entity_ids[0] = 2;    // El Mercader NPC
    game.scenes[2].entity_ids[1] = 3;    // Puerta de salida a la plaza

    // --- ENTIDADES ---
    // Entidad 0: Puerta en la Plaza hacia la Taberna
    strcpy(game.entities[0].name, "Puerta Taberna");
    game.entities[0].type = ENT_DOOR;
    game.entities[0].x = 200;
    game.entities[0].width = 30;
    game.entities[0].target_scene = 2;   // Te manda a la Escena 2
    game.entities[0].active = true;

    // Entidad 1: Objeto Colgante en el Bosque
    strcpy(game.entities[1].name, "Colgante de Plata");
    game.entities[1].type = ENT_ITEM;
    game.entities[1].x = 150;
    game.entities[1].width = 15;
    game.entities[1].state_trigger = FLAG_TIENE_COLGANTE;
    game.entities[1].state_value = 1;    // Activa FLAG_TIENE_COLGANTE = 1
    game.entities[1].active = true;

    // Entidad 2: El Mercader NPC en la Taberna
    strcpy(game.entities[2].name, "Mercader");
    game.entities[2].type = ENT_NPC;
    game.entities[2].x = 180;
    game.entities[2].width = 40;
    game.entities[2].target_dialog = 0;  // Arranca en el Nodo de Diálogo 0
    game.entities[2].active = true;

    // Entidad 3: Puerta dentro de la Taberna para salir a la Plaza
    strcpy(game.entities[3].name, "Salida");
    game.entities[3].type = ENT_DOOR;
    game.entities[3].x = 20;
    game.entities[3].width = 30;
    game.entities[3].target_scene = 0;   // Regresa a la Plaza (Escena 0)
    game.entities[3].active = true;

    // --- NODOS DE DIÁLOGO ---
    // Nodo 0 (Inicio)
    strcpy(game.dialogs[0].speaker, "Mercader");
    strcpy(game.dialogs[0].text, "Hola forastero. Si encuentras mi colgante te dare una recompensa.");
    game.dialogs[0].next_node = 1;
    game.dialogs[0].state_mod_flag = -1;

    // Nodo 1 (Enlaza directo con el control de estado dinámico)
    strcpy(game.dialogs[1].speaker, "Jugador");
    strcpy(game.dialogs[1].text, "Buscare por los alrededores.");
    game.dialogs[1].next_node = -1; // Fin por defecto si no se cumple lo de abajo
    game.dialogs[1].state_mod_flag = -1;

    // Nodo 2 (Rama alternativa si ya tienes el colgante. Lo forzamos por código al hablar)
    strcpy(game.dialogs[2].speaker, "Jugador");
    strcpy(game.dialogs[2].text, "Toma, encontre tu amuleto perdido en el bosque.");
    game.dialogs[2].next_node = 3;
    game.dialogs[2].state_mod_flag = -1;

    // Nodo 3
    strcpy(game.dialogs[3].speaker, "Mercader");
    strcpy(game.dialogs[3].text, "¡Grandioso! Muchas gracias, toma unas monedas.");
    game.dialogs[3].next_node = -1;
    game.dialogs[3].state_mod_flag = FLAG_MERCADER_CONTENTO;
    game.dialogs[3].state_mod_val = 1; // Cambiamos el estado final del juego


    // ==========================================
    // SIMULACIÓN DE GAME LOOP (Salida Consola)
    // ==========================================
    printf("--- SIMULADOR DE MOTOR GRÁFICO 1D ---\n");
    update_camera(&game);
    render_frame_debug(&game);

    // Simulamos inputs del jugador
    printf("\n[Input] Jugador camina a la derecha...\n");
    process_input(&game, 'R', true);
    render_frame_debug(&game);

    printf("\n[Input] Jugador camina interactúa con la puerta de la taberna (X:200)...\n");
    game.player_x = 210; // Forzamos posición sobre la puerta
    process_input(&game, ' ', true); // Presiona Espacio
    render_frame_debug(&game);

    printf("\n[Input] Jugador habla con el Mercader en la Taberna...\n");
    game.player_x = 190; // Forzamos posición frente al NPC
    
    // Inyección dinámica de rama basada en variables antes de ejecutar
    if (game.world_flags[FLAG_TIENE_COLGANTE] == 1) {
        game.entities[2].target_dialog = 2; // Salta directo a la solución
    }
    
    process_input(&game, ' ', true); // Lanza diálogo
    render_frame_debug(&game);

    process_input(&game, ' ', true); // Siguiente línea de diálogo (Termina conversación)
    render_frame_debug(&game);

    return 0;
}