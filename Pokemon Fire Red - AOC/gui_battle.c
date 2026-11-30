#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <time.h>

#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"

#include "gui_battle.h"
#include "types.h"

#define WINDOW_WIDTH  800
#define WINDOW_HEIGHT 600

#define MAP_COLS 20
#define MAP_ROWS 15
#define TILE_SIZE 40

// Modos globais da aplicação
typedef enum {
    APP_MODE_TITLE = 0,
    APP_MODE_CHARACTER_SELECT,
    APP_MODE_STARTER_SELECT,
    APP_MODE_OVERWORLD,
    APP_MODE_BATTLE
} AppMode;

// Gênero do Protagonista (Bruno / Bianca)
typedef enum {
    GENDER_MALE = 0,
    GENDER_FEMALE = 1
} PlayerGender;

// IDs dos 6 mapas oficiais do mundo
typedef enum {
    MAP_VILA = 0,
    MAP_CASA,
    MAP_LABORATORIO,
    MAP_BOSQUE,
    MAP_CIDADE,
    MAP_GINASIO,
    MAP_QUARTO,
    MAP_CAVERNA,
    MAP_LOLOCENTER,
    MAP_LOLOSTORE,
    MAP_COUNT
} OverworldMapId;

// Direção do jogador no mapa
typedef enum {
    DIR_DOWN = 0,
    DIR_UP = 1,
    DIR_LEFT = 2,
    DIR_RIGHT = 3
} PlayerDir;

// Sub-estados do modo Overworld
typedef enum {
    OVW_SUB_NONE = 0,
    OVW_SUB_DIALOG,
    OVW_SUB_POKECENTER,
    OVW_SUB_START_MENU,
    OVW_SUB_TEAM_MENU,
    OVW_SUB_CARE_MENU,
    OVW_SUB_BAG_MENU,
    OVW_SUB_SAVE_MENU,
    OVW_SUB_PROFILE_MENU,
    OVW_SUB_EXIT_CONFIRM
} OverworldSubState;

typedef struct {
    int hunger;     // 0..100 (Alimentacao)
    int hygiene;    // 0..100 (Higiene / Escovacao)
    int affection;  // 0..100 (Carinho / Felicidade)
} CareStats;

// Estados da Interface de Batalha (Design Oficial AOC)
typedef enum {
    GUI_STATE_INTRO,
    GUI_STATE_MAIN_MENU,
    GUI_STATE_MOVE_SELECT,
    GUI_STATE_BAG_MENU,
    GUI_STATE_TEAM_MENU,
    GUI_STATE_MESSAGE,
    GUI_STATE_BATTLE_OVER
} GuiBattleState;

// Tipos de Efeitos Visuais de Golpe
typedef enum {
    FX_NONE = 0,
    FX_FIRE,
    FX_BRASA,
    FX_CHURRASCADA,
    FX_WATER,
    FX_GRASS,
    FX_ELECTRIC,
    FX_PHYSICAL
} EffectType;

// Fases da Animação de Captura Futurista (Cápsula)
typedef enum {
    CAP_PHASE_NONE = 0,
    CAP_PHASE_THROW,               // 1. Arremesso em arco da cápsula até o centro da arena
    CAP_PHASE_BEAM_EXTEND,         // 2. Caixa abre e dispara feixe azul cobrindo o Pokémon
    CAP_PHASE_SILHOUETTE_DISSOLVE, // 3. Pokémon em silhueta preta que se desfaz aos poucos no feixe
    CAP_PHASE_BEAM_RETRACT,        // 4. Feixe azul volta para dentro da caixa
    CAP_PHASE_CLOSE,               // 5. Caixa se fecha com pulso de luz e trava
    CAP_PHASE_WOBBLE,              // 6. Caixa balança no chão da arena em suspense
    CAP_PHASE_SUCCESS,             // 7a. Sucesso: estrelas douradas e vitória
    CAP_PHASE_FAIL_RED_BEAM,       // 7b. Falha: feixe e cristal da caixa ficam vermelhos e piscam
    CAP_PHASE_FAIL_SHATTER         // 7c. Falha: feixe estilhaça em pedaços vermelhos e Pokémon volta
} CapturePhase;

// Estrutura para estilhaços do feixe de captura
typedef struct {
    float x, y;
    float vx, vy;
    float rot;
    float vrot;
    int size;
    int shape;
} CaptureShard;

#define MAX_FX_FRAMES 8

// Estrutura de Animação de Efeito
typedef struct {
    HBITMAP frames[MAX_FX_FRAMES];
    int frame_w[MAX_FX_FRAMES];
    int frame_h[MAX_FX_FRAMES];
    int num_frames;
} EffectAnim;

// Identificadores dos efeitos sonoros (SFX) pré-carregados em memória PCM (waveOut)
typedef enum {
    SFX_NONE = 0,
    SFX_CLICK,
    SFX_HIT_NORMAL,
    SFX_HIT_CRIT,
    SFX_HIT_WEAK,
    SFX_HIT_SUPER,
    SFX_DOOR,
    SFX_STEP_L,
    SFX_STEP_R,
    SFX_COUNT
} SfxId;

// Identificadores das trilhas musicais em loop (MCI winmm)
typedef enum {
    BGM_NONE = 0,
    BGM_TITLE,
    BGM_OVERWORLD,
    BGM_BATTLE
} BgmId;

// Evento de Mensagem / Ação no combate estritamente sequencial
typedef struct {
    char text[128];
    int shake_target;     // 1: Oponente, 2: Jogador, 0: Nenhum
    int update_hp_target; // 1: Oponente, 2: Jogador, 0: Nenhum
    int new_hp;           // HP resultante aplicado exatamente quando a mensagem se torna ativa
    EffectType effect;    // Efeito visual associado a esta ação
    int effect_target;    // 1: Oponente, 2: Jogador
    int sfx_id;           // Efeito sonoro sincronizado com a mensagem (SfxId)
} BattleMessage;

#define MAX_MESSAGES 16
#define VILA_DOOR_FRAMES 6

typedef enum {
    DOOR_PHASE_NONE = 0,
    DOOR_PHASE_OPENING,
    DOOR_PHASE_WALK_IN,
    DOOR_PHASE_FADE_OUT,
    DOOR_PHASE_EXIT_WALK_OUT,
    DOOR_PHASE_EXIT_CLOSING
} VilaDoorPhase;

typedef enum {
    LAB_INTRO_NONE = 0,
    LAB_INTRO_WAIT_FADE,
    LAB_INTRO_EXCLAMATION,
    LAB_INTRO_WALK_TO_PROF,
    LAB_INTRO_CHATTING
} LabIntroPhase;

// Contexto Global do Jogo e Batalha
typedef struct {
    AppMode app_mode;
    int game_started;           // 1 se o jogador já iniciou uma aventura

    // Estado do Overworld (Mapa / Cidade)
    OverworldMapId current_map;
    int player_tx;
    int player_ty;
    PlayerDir player_dir;
    OverworldSubState ovw_sub;
    char ovw_dialog[256];
    int ovw_pending_battle;     // 0: nenhuma, 1: selvagem, 2: encontro fixo, 3: discipulo 1, 4: discipulo 2, 5: lider ginasio, 6: mentor, 7: giralolo armario

    // Progresso da campanha no Overworld
    int fixed_bosque_done;
    int gym_trainer1_done;
    int gym_trainer2_done;
    int gym_leader_defeated;
    int has_earth_badge;
    int giralolo_done;
    int active_battle_tag;      // Identifica qual treinador/evento iniciou a batalha

    // Tempo de Jogo e Salvamento
    time_t session_start_time;
    unsigned long total_play_time_seconds;
    int save_success_flag;

    // Texturas do Overworld
    HBITMAP map_bitmaps[MAP_COUNT];
    int map_w[MAP_COUNT], map_h[MAP_COUNT];

    // Sprites e Objetos do Bosque Selvagem (MAP_BOSQUE)
    HBITMAP bosque_tree_hbm;
    int bosque_tree_w, bosque_tree_h;
    HBITMAP bosque_border_trees_hbm;
    int bosque_border_trees_w, bosque_border_trees_h;
    HBITMAP bosque_rock_hbm;
    int bosque_rock_w, bosque_rock_h;
    HBITMAP bosque_water_rock_hbm;
    int bosque_water_rock_w, bosque_water_rock_h;
    HBITMAP bosque_log_hbm;
    int bosque_log_w, bosque_log_h;
    HBITMAP bosque_fence_hbm;
    int bosque_fence_w, bosque_fence_h;
    HBITMAP bosque_pier_hbm;
    int bosque_pier_w, bosque_pier_h;

    // Gramas Altas Animadas (4 patches, 4 frames pelo vento)
    HBITMAP bosque_grass_patch_hbm[4][4];
    int bosque_grass_patch_w[4], bosque_grass_patch_h[4];

    // Dinâmica de Imersão na Grama Alta (Foreground, Grama Amassada e Splash de Folhas)
    HBITMAP bosque_grass_fg_hbm[4];
    int bosque_grass_fg_w, bosque_grass_fg_h;
    HBITMAP bosque_grass_stepped_hbm[4];
    int bosque_grass_stepped_w, bosque_grass_stepped_h;
    HBITMAP bosque_grass_rustle_hbm[4];
    int bosque_grass_rustle_w, bosque_grass_rustle_h;

    // Efeito Ambiental de Vento e Folhas Voando
    HBITMAP bosque_wind_leaf_hbm[4];
    int bosque_wind_leaf_w, bosque_wind_leaf_h;

    // Superfícies de Água Animadas (2 lagos, 4 frames pelo vento)
    HBITMAP bosque_water_lake1_hbm[4];
    int bosque_water_lake1_w, bosque_water_lake1_h;
    HBITMAP bosque_water_lake2_hbm[4];
    int bosque_water_lake2_w, bosque_water_lake2_h;

    // Sprites e Objetos da Vila Inicial (MAP_VILA)
    HBITMAP vila_house_hbm;
    int vila_house_w, vila_house_h;
    HBITMAP vila_lab_hbm;
    int vila_lab_w, vila_lab_h;
    HBITMAP vila_pier_hbm;
    int vila_pier_w, vila_pier_h;
    HBITMAP vila_border_trees_hbm;
    int vila_border_trees_w, vila_border_trees_h;
    HBITMAP vila_water_lake_hbm[4];
    int vila_water_lake_w[4], vila_water_lake_h[4];

    // Animações de Porta da Vila Inicial (6 frames suaves)
    HBITMAP vila_house_door_hbm[VILA_DOOR_FRAMES];
    int vila_house_door_w[VILA_DOOR_FRAMES], vila_house_door_h[VILA_DOOR_FRAMES];
    HBITMAP vila_lab_door_hbm[VILA_DOOR_FRAMES];
    int vila_lab_door_w[VILA_DOOR_FRAMES], vila_lab_door_h[VILA_DOOR_FRAMES];
    int vila_door_anim_active;  // 0: inativo, 1: porta da casa, 2: portas do laboratório
    VilaDoorPhase vila_door_phase;
    int vila_door_frame;        // 0..5
    int vila_door_timer;        // contador de frames da etapa da porta
    int vila_door_walk_frame;   // 0..18 passo animado entrando/saindo pela porta
    int vila_door_fade_alpha;   // 0..255 fade-out ao entrar no prédio
    int overworld_fade_in_alpha;// 255..0 fade-in ao entrar em um novo mapa
    int player_render_alpha;    // opacidade do sprite do jogador durante entrada/saída pela porta
    int vila_door_entry_tx;     // coluna tx usada ao iniciar entrada/saída
    int vila_door_target_map;   // MAP_CASA ou MAP_LABORATORIO

    // Novo Laboratório do Prof. Carvalho (Cutscene, Chat, Y-Sorting e Cápsula Vazia)
    HBITMAP lab_prof_hbm;
    int lab_prof_w, lab_prof_h;
    HBITMAP lab_prof_portrait_hbm;
    int lab_prof_portrait_w, lab_prof_portrait_h;
    HBITMAP lab_tree_hbm;
    int lab_tree_w, lab_tree_h;
    HBITMAP lab_capsule_empty_hbm[3];
    int lab_capsule_empty_w[3], lab_capsule_empty_h[3];
    HBITMAP starter_bg_hbm[3];
    int starter_bg_w[3], starter_bg_h[3];

    int lab_prof_chat_done;
    int lab_chosen_starter;         // -1: nenhum, 0: Bearso (Planta), 1: Lavitite (Fogo), 2: Tubarina (Agua)
    LabIntroPhase lab_intro_phase;
    int lab_intro_timer;
    int lab_intro_walk_steps_left;

    int starter_inspect_idx;        // 0: Planta/Bearso, 1: Fogo/Lavitite, 2: Agua/Tubarina
    int starter_btn_cursor;         // 0: Escolher, 1: Voltar a Bancada

    char ovw_dialog_queue[8][256];
    int ovw_dialog_speaker[8];      // 0: padrao, 1: Prof. Carvalho, 2: Protagonista (Bruno/Bianca), 3: Mae
    int ovw_dialog_queue_count;
    int ovw_dialog_queue_idx;
    int ovw_dialog_on_complete;     // 1: conclui chat inicial do laboratorio

    // Casa (2 Andares), Escadas, Mae NPC e Caverna Secreta do Giralolo
    HBITMAP casa_mae_hbm;
    int casa_mae_w, casa_mae_h;
    HBITMAP casa_mae_portrait_hbm;
    int casa_mae_portrait_w, casa_mae_portrait_h;
    HBITMAP casa_tree_large_hbm;
    int casa_tree_large_w, casa_tree_large_h;
    HBITMAP casa_floor_lamp_hbm;
    int casa_floor_lamp_w, casa_floor_lamp_h;
    HBITMAP quarto_wardrobe_portal_hbm;
    int quarto_wardrobe_portal_w, quarto_wardrobe_portal_h;
    HBITMAP caverna_giralolo_hbm;
    int caverna_giralolo_w, caverna_giralolo_h;
    HBITMAP cave_wardrobe_hbm;
    int cave_wardrobe_w, cave_wardrobe_h;
    // Cidade do Ginasio: portas animadas (Lolo Store & Lolo Center) + fonte central animada (8 frames)
    #define CIDADE_FOUNTAIN_FRAMES 8
    HBITMAP cidade_store_door_hbm[VILA_DOOR_FRAMES];
    int cidade_store_door_w[VILA_DOOR_FRAMES], cidade_store_door_h[VILA_DOOR_FRAMES];
    HBITMAP cidade_center_door_hbm[VILA_DOOR_FRAMES];
    int cidade_center_door_w[VILA_DOOR_FRAMES], cidade_center_door_h[VILA_DOOR_FRAMES];
    HBITMAP cidade_fountain_hbm[CIDADE_FOUNTAIN_FRAMES];
    int cidade_fountain_w[CIDADE_FOUNTAIN_FRAMES], cidade_fountain_h[CIDADE_FOUNTAIN_FRAMES];
    // NPCs do Ginasio de Terra (Lider + 2 Discipulos + retratos)
    HBITMAP gym_leader_hbm;
    int gym_leader_w, gym_leader_h;
    HBITMAP gym_disciple_east_hbm;
    int gym_disciple_east_w, gym_disciple_east_h;
    HBITMAP gym_disciple_west_hbm;
    int gym_disciple_west_w, gym_disciple_west_h;
    HBITMAP gym_leader_portrait_hbm;
    int gym_leader_portrait_w, gym_leader_portrait_h;
    HBITMAP gym_disciple_portrait_hbm;
    int gym_disciple_portrait_w, gym_disciple_portrait_h;
    // Menu de aprender golpes (Giralolo): 0 fechado, 1 escolhendo slot, 2 escolhendo golpe
    int learn_stage;
    int learn_mon_idx;
    int learn_slot_cursor;
    int learn_move_cursor;
    char learn_msg[96];

    // Sistema Cuidar (estilo Pou: alimentar, escovar e dar carinho nos Lolomons)
    CareStats care_stats[MAX_TEAM];
    int care_mon_idx;
    int care_cursor;       // 0: ALIMENTAR, 1: ESCOVAR, 2: CARINHO, 3: VOLTAR
    int care_anim_type;    // 0: nenhuma, 1: comida, 2: escova, 3: carinho
    int care_anim_timer;   // contagem regressiva de animacao (~38 frames)
    int care_step_accum;   // contador de passos para decaimento leve
    char care_feedback[128];

    int stair_exit_steps_left;      // Passos automaticos ao sair de uma escada
    PlayerDir stair_exit_dir;       // Direcao em que o personagem esta andando ao sair da escada

    // Seleção de Personagem e Animação de Caminhada Dinâmica
    PlayerGender player_gender; // GENDER_MALE (0) ou GENDER_FEMALE (1)
    int player_walk_frame;      // 0: parado, 1: pé esquerdo, 2: pé direito
    int char_select_cursor;     // 0: Bruno (M), 1: Bianca (F)

    // Movimentação Fluida entre Tiles estilo Fire Red / Emerald
    int player_moving;          // 1 se estiver no meio do deslocamento entre tiles, 0 se parado
    float player_screen_x;      // Posição X exata em pixels na tela (para interpolação suave)
    float player_screen_y;      // Posição Y exata em pixels na tela (para interpolação suave)
    int player_start_tx;        // Tile de origem X
    int player_start_ty;        // Tile de origem Y
    int player_target_tx;       // Tile de destino X
    int player_target_ty;       // Tile de destino Y
    int move_step_frame;        // Frame atual do passo (0 até max_step_frames)
    int max_step_frames;        // Duração total do passo (10 frames andando, 5 correndo)
    int walk_anim_cycle;        // Alterna entre 0 (perna esquerda) e 1 (perna direita)
    int is_running;             // 1 se estiver correndo com tênis de corrida (Shift/X)
    float cam_x;                // Câmera do mundo X (em pixels para interpolação suave)
    float cam_y;                // Câmera do mundo Y (em pixels para interpolação suave)

    // Sprites de Parado (Idle) dos Protagonistas [Gênero 0..1][Direção 0..3]
    HBITMAP player_idle_sprites[2][4];
    int player_idle_w[2][4], player_idle_h[2][4];

    // Sprites de Caminhada dos Protagonistas [Gênero 0..1][Direção 0..3][Frame 0..7]
    // Toggle para testar os sprites atualizados em assets/sprites/sprites atualizados/
    // Alterar para 0 e recompilar reverte para os sprites legados assets/sprites/player_*.png
    // (Set to 0 and recompile to cleanly revert to legacy assets/sprites/player_*.png sprites)
    #define USE_UPDATED_PLAYER_SPRITES 1
    #define PLAYER_WALK_FRAMES 8
    #define PLAYER_RUN_FRAMES  8
    HBITMAP player_walk_sprites[2][4][PLAYER_WALK_FRAMES];
    int player_walk_w[2][4][PLAYER_WALK_FRAMES], player_walk_h[2][4][PLAYER_WALK_FRAMES];

    // Sprites de Corrida dos Protagonistas [Gênero 0..1][Direção 0..3][Frame 0..7]
    HBITMAP player_run_sprites[2][4][PLAYER_RUN_FRAMES];
    int player_run_w[2][4][PLAYER_RUN_FRAMES], player_run_h[2][4][PLAYER_RUN_FRAMES];

    // Retratos de Apresentação dos Protagonistas [Gênero 0..1]
    HBITMAP portrait_gender[2];
    int portrait_w[2], portrait_h[2];

    // Sprites frontais das criaturas (para Tela Inicial, Seleção de Inicial e Loja/Equipe)
    HBITMAP front_sprites[16];
    int front_w[16], front_h[16];

    Pokemon player;
    Pokemon enemy;
    Pokemon enemy_queue[2];
    int enemy_queue_count;

    PlayerState player_state;
    int is_wild;          // 1: Selvagem (capturável e fugível), 0: Treinador
    int captured;
    int fled;

    // Valores animados de HP
    float player_display_hp;
    float enemy_display_hp;

    // Animação de impacto (shake / flicker)
    int shake_timer;
    int shake_target;

    // Animações de Golpes
    EffectAnim fx_fire;
    EffectAnim fx_brasa;
    EffectAnim fx_brasa_rev;
    EffectAnim fx_churrascada;
    EffectAnim fx_churrascada_rev;
    EffectAnim fx_water;
    EffectAnim fx_grass;
    EffectAnim fx_electric;
    EffectAnim fx_physical;

    // Estado da animação ativa em tempo real
    int anim_active;
    EffectType anim_effect;
    int anim_target;      // 1: Oponente, 2: Jogador
    int anim_frame;
    int anim_tick;
    int anim_total_frames;

    // Texturas
    HBITMAP bg_bitmap;
    int bg_w, bg_h;
    BattleBackground bg_type;

    HBITMAP player_sprite;
    int player_sprite_w, player_sprite_h;
    HBITMAP enemy_sprite;
    int enemy_sprite_w, enemy_sprite_h;

    // Ícones de inventário/equipe das criaturas (1..11)
    HBITMAP icon_sprites[16];
    int icon_w[16], icon_h[16];

    // HUD inferior oficial
    HBITMAP ui_bar_bitmap;
    int ui_bar_w, ui_bar_h;

    // Fila de Mensagens de Diálogo
    BattleMessage messages[MAX_MESSAGES];
    int message_count;
    int current_message_idx;

    GuiBattleState state;
    int mouse_x;
    int mouse_y;
    int mouse_clicked;
    int mouse_active;           // 1 se o mouse foi movido/clicado recentemente; 0 quando o teclado assume o controle ou o mouse sai da janela
    int mouse_tracking;         // 1 se o rastreamento TrackMouseEvent de saída está ativo

    int hovered_move_idx;
    int hovered_bag_idx;
    int hovered_team_idx;

    int exit_target_mode;       // 1: Menu Principal (APP_MODE_TITLE), 2: Fechar Jogo
    int release_confirm_idx;    // -1: nenhum, 0..5: índice do mon a liberar, -2: aviso último mon
    char release_msg[128];      // Feedback ao libertar criatura

    // Cursores de Navegação por Botões (GBA Style - 100% jogável sem mouse)
    int title_cursor;           // 0: Continuar/Iniciar, 1: Novo Jogo, 2: Sair
    int start_menu_cursor;      // 0: POKEMONS, 1: BOLSA, 2: SALVAR, 3: PERFIL, 4: MENU PRINCIPAL, 5: FECHAR, 6: VOLTAR
    int pokecenter_cursor;      // 0: Curar, 1: Pokébola, 2: Poção, 3: Revive, 4: Sair
    int team_menu_cursor;       // 0..5: cards de pokémon, 6: [VOLTAR AO MENU]
    int team_lib_focus;         // 0: foco no card, 1: foco no botão [LIBERAR]
    int release_modal_cursor;   // 0: [SIM, LIBERTAR], 1: [CANCELAR]
    int bag_ovw_cursor;         // 0: Pokébola, 1: Poção, 2: Revive, 3: [VOLTAR AO MENU]
    int save_cursor;            // 0: [SALVAR JOGO], 1: [VOLTAR]
    int exit_cursor;            // 0: [SALVAR E SAIR], 1: [SAIR SEM SALVAR], 2: [CANCELAR]
    int battle_menu_cursor;     // 0: LUTAR, 1: MOCHILA, 2: POKÉMON, 3: FUGIR

    // Transições de Batalha (Retro Shutter GBA Entrada e Saída)
    int battle_over_timer;       // Contador de frames no estado de fim de batalha
    int map_transition_active;   // 1 se transição em andamento
    int map_transition_frame;    // 0..20 frames
    int map_transition_dir;      // 1: fechando persianas (mapa/batalha -> preto), -1: abrindo persianas (preto -> cena)
    int battle_transition_pending; // 1 se transição para batalha em andamento
    Pokemon pending_enemy1;
    Pokemon pending_enemy2;
    int pending_has_enemy2;
    BattleBackground pending_bg;
    int pending_is_wild;
    int pending_battle_tag;

    // Sistema de Captura com Cápsula Futurista
    int capture_active;          // 1 se animação de captura em andamento
    CapturePhase capture_phase;
    int capture_timer;           // Contador de frames na fase atual
    int capture_wobble_count;    // Balanços executados (0..3)
    int capture_will_succeed;    // 1 se captura confirmada, 0 se falhará
    int capture_fail_reaction;   // 0: Irritado (ataca), 1: Com Medo (foge), 2: Normal
    int capture_enemy_hidden;    // 1 se pokémon está contido dentro da caixa

    HBITMAP capture_sprites[5];
    int capture_w[5];
    int capture_h[5];

    // Silhuetas e estilhaços da cápsula
    HBITMAP enemy_silhouette_black;
    HBITMAP enemy_silhouette_cyan;
    HBITMAP enemy_silhouette_red;
    CaptureShard capture_shards[36];
    int capture_shard_count;

    // Fontes dimensionadas sem cortes
    HFONT font_title;
    HFONT font_dialog;
    HFONT font_move_name;
    HFONT font_pokemon_name;
    HFONT font_info;
    HFONT font_small_pixel;
    HFONT font_tiny_pixel;
    int font_loaded;

    // Nova capa oficial da Tela de Título (800x600) e aviso de save inexistente
    HBITMAP title_cover_hbm;
    int title_cover_w, title_cover_h;
    int title_notice_timer;
    char title_notice[96];

    // Trilha sonora atual em loop (MCI)
    BgmId current_bgm;

    int frame_count;
} BattleContext;

static BattleContext g_ctx;
static HWND g_hwnd = NULL;

// Resolve caminho relativo ao diretório do executável (garante 1 único savegame.bin e assets consistentes)
static void get_exe_rel_path(const char* rel, char* out, size_t out_sz) {
    char exe_path[MAX_PATH];
    DWORD len = GetModuleFileNameA(NULL, exe_path, MAX_PATH);
    if (len > 0 && len < MAX_PATH) {
        char* slash = strrchr(exe_path, '\\');
        if (!slash) slash = strrchr(exe_path, '/');
        if (slash) *(slash + 1) = '\0';
        snprintf(out, out_sz, "%s%s", exe_path, rel);
    } else {
        snprintf(out, out_sz, "%s", rel);
    }
}

// =========================================================================
// MOTOR DE ÁUDIO NATIVO WIN32 (-lwinmm):
// - SFX: Mixer PCM polifônico persistente via waveOutOpen (~11ms latência)
// - BGM: Trilhas em loop via mciSendStringA (WAV/MP3 simultâneo aos SFX)
// =========================================================================
#define AUDIO_SR         44100
#define AUDIO_BUF_FRAMES 512
#define AUDIO_NUM_BUFS   3
#define AUDIO_MAX_VOICES 8

typedef struct {
    const int16_t* data;
    int len;
    int pos;
    int active;
} SfxVoice;

static int16_t*         g_sfx_pcm[SFX_COUNT];
static int              g_sfx_len[SFX_COUNT];
static SfxVoice         g_sfx_voices[AUDIO_MAX_VOICES];
static HWAVEOUT         g_hwo = NULL;
static WAVEHDR          g_whdr[AUDIO_NUM_BUFS];
static int16_t          g_mix_buf[AUDIO_NUM_BUFS][AUDIO_BUF_FRAMES];
static HANDLE           g_audio_event = NULL;
static HANDLE           g_audio_thread = NULL;
static CRITICAL_SECTION g_audio_cs;
static volatile int     g_audio_running = 0;

static int load_wav_pcm_mono16(const char* rel_path, int16_t** out_pcm, int* out_len) {
    *out_pcm = NULL;
    *out_len = 0;
    char full[MAX_PATH];
    get_exe_rel_path(rel_path, full, sizeof(full));
    FILE* f = fopen(full, "rb");
    if (!f) f = fopen(rel_path, "rb");
    if (!f) return 0;

    if (fseek(f, 0, SEEK_END) != 0) { fclose(f); return 0; }
    long sz = ftell(f);
    if (sz <= 44) { fclose(f); return 0; }
    rewind(f);

    unsigned char* raw = (unsigned char*)malloc((size_t)sz);
    if (!raw) { fclose(f); return 0; }
    if (fread(raw, 1, (size_t)sz, f) != (size_t)sz) { free(raw); fclose(f); return 0; }
    fclose(f);

    if (memcmp(raw, "RIFF", 4) != 0 || memcmp(raw + 8, "WAVE", 4) != 0) { free(raw); return 0; }

    long pos = 12;
    while (pos + 8 <= sz) {
        uint32_t csz = (uint32_t)raw[pos + 4] | ((uint32_t)raw[pos + 5] << 8) |
                       ((uint32_t)raw[pos + 6] << 16) | ((uint32_t)raw[pos + 7] << 24);
        if (memcmp(raw + pos, "data", 4) == 0 && pos + 8 + (long)csz <= sz) {
            int samples = (int)(csz / 2);
            int16_t* pcm = (int16_t*)malloc((size_t)samples * sizeof(int16_t));
            if (!pcm) { free(raw); return 0; }
            memcpy(pcm, raw + pos + 8, (size_t)samples * sizeof(int16_t));
            *out_pcm = pcm;
            *out_len = samples;
            free(raw);
            return 1;
        }
        pos += 8 + (long)csz + (csz & 1);
    }
    free(raw);
    return 0;
}

static void fill_mix_buffer(int16_t* dst) {
    EnterCriticalSection(&g_audio_cs);
    for (int i = 0; i < AUDIO_BUF_FRAMES; i++) {
        int acc = 0;
        for (int v = 0; v < AUDIO_MAX_VOICES; v++) {
            if (g_sfx_voices[v].active) {
                acc += g_sfx_voices[v].data[g_sfx_voices[v].pos++];
                if (g_sfx_voices[v].pos >= g_sfx_voices[v].len) {
                    g_sfx_voices[v].active = 0;
                }
            }
        }
        if (acc > 32767) acc = 32767;
        else if (acc < -32768) acc = -32768;
        dst[i] = (int16_t)acc;
    }
    LeaveCriticalSection(&g_audio_cs);
}

static DWORD WINAPI audio_mixer_thread(LPVOID param) {
    (void)param;
    while (g_audio_running) {
        WaitForSingleObject(g_audio_event, 20);
        if (!g_audio_running) break;
        for (int i = 0; i < AUDIO_NUM_BUFS; i++) {
            if (g_whdr[i].dwFlags & WHDR_DONE) {
                fill_mix_buffer(g_mix_buf[i]);
                waveOutWrite(g_hwo, &g_whdr[i], sizeof(WAVEHDR));
            }
        }
    }
    return 0;
}

static void audio_engine_init(void) {
    InitializeCriticalSection(&g_audio_cs);
    memset(g_sfx_voices, 0, sizeof(g_sfx_voices));

    load_wav_pcm_mono16("assets/audio/sfx_click.wav",      &g_sfx_pcm[SFX_CLICK],      &g_sfx_len[SFX_CLICK]);
    load_wav_pcm_mono16("assets/audio/sfx_hit_normal.wav", &g_sfx_pcm[SFX_HIT_NORMAL], &g_sfx_len[SFX_HIT_NORMAL]);
    load_wav_pcm_mono16("assets/audio/sfx_hit_crit.wav",   &g_sfx_pcm[SFX_HIT_CRIT],   &g_sfx_len[SFX_HIT_CRIT]);
    load_wav_pcm_mono16("assets/audio/sfx_hit_weak.wav",   &g_sfx_pcm[SFX_HIT_WEAK],   &g_sfx_len[SFX_HIT_WEAK]);
    load_wav_pcm_mono16("assets/audio/sfx_hit_super.wav",  &g_sfx_pcm[SFX_HIT_SUPER],  &g_sfx_len[SFX_HIT_SUPER]);
    load_wav_pcm_mono16("assets/audio/sfx_door.wav",       &g_sfx_pcm[SFX_DOOR],       &g_sfx_len[SFX_DOOR]);
    load_wav_pcm_mono16("assets/audio/sfx_step_l.wav",     &g_sfx_pcm[SFX_STEP_L],     &g_sfx_len[SFX_STEP_L]);
    load_wav_pcm_mono16("assets/audio/sfx_step_r.wav",     &g_sfx_pcm[SFX_STEP_R],     &g_sfx_len[SFX_STEP_R]);

    WAVEFORMATEX wfx;
    memset(&wfx, 0, sizeof(wfx));
    wfx.wFormatTag = WAVE_FORMAT_PCM;
    wfx.nChannels = 1;
    wfx.nSamplesPerSec = AUDIO_SR;
    wfx.wBitsPerSample = 16;
    wfx.nBlockAlign = 2;
    wfx.nAvgBytesPerSec = AUDIO_SR * 2;

    g_audio_event = CreateEventA(NULL, FALSE, FALSE, NULL);
    if (waveOutOpen(&g_hwo, WAVE_MAPPER, &wfx, (DWORD_PTR)g_audio_event, 0, CALLBACK_EVENT) == MMSYSERR_NOERROR) {
        g_audio_running = 1;
        for (int i = 0; i < AUDIO_NUM_BUFS; i++) {
            memset(g_mix_buf[i], 0, sizeof(g_mix_buf[i]));
            memset(&g_whdr[i], 0, sizeof(WAVEHDR));
            g_whdr[i].lpData = (LPSTR)g_mix_buf[i];
            g_whdr[i].dwBufferLength = AUDIO_BUF_FRAMES * sizeof(int16_t);
            waveOutPrepareHeader(g_hwo, &g_whdr[i], sizeof(WAVEHDR));
            waveOutWrite(g_hwo, &g_whdr[i], sizeof(WAVEHDR));
        }
        g_audio_thread = CreateThread(NULL, 0, audio_mixer_thread, NULL, 0, NULL);
    }
}

static void bgm_stop(void) {
    mciSendStringA("stop bgm_cur", NULL, 0, NULL);
    mciSendStringA("close bgm_cur", NULL, 0, NULL);
    g_ctx.current_bgm = BGM_NONE;
}

static void bgm_play(BgmId id) {
    if (g_ctx.current_bgm == id) return;
    bgm_stop();
    if (id == BGM_NONE) return;

    const char* rel = NULL;
    int vol = 620;
    if (id == BGM_TITLE)          { rel = "assets\\audio\\bgm_title.wav";     vol = 640; }
    else if (id == BGM_OVERWORLD) { rel = "assets\\audio\\bgm_overworld.wav"; vol = 700; }
    else if (id == BGM_BATTLE)    { rel = "assets\\audio\\bgm_battle.mp3";    vol = 480; }
    if (!rel) return;

    char full[MAX_PATH];
    get_exe_rel_path(rel, full, sizeof(full));
    char cmd[MAX_PATH + 96];
    snprintf(cmd, sizeof(cmd), "open \"%s\" type mpegvideo alias bgm_cur", full);
    if (mciSendStringA(cmd, NULL, 0, NULL) != 0) {
        snprintf(cmd, sizeof(cmd), "open \"%s\" type mpegvideo alias bgm_cur", rel);
        if (mciSendStringA(cmd, NULL, 0, NULL) != 0) return;
    }
    snprintf(cmd, sizeof(cmd), "setaudio bgm_cur volume to %d", vol);
    mciSendStringA(cmd, NULL, 0, NULL);
    mciSendStringA("play bgm_cur repeat", NULL, 0, NULL);
    g_ctx.current_bgm = id;
}

static void update_bgm_for_current_mode(void) {
    BgmId want = BGM_OVERWORLD;
    if (g_ctx.app_mode == APP_MODE_BATTLE) {
        want = BGM_BATTLE;
    } else if (g_ctx.app_mode == APP_MODE_TITLE || g_ctx.app_mode == APP_MODE_CHARACTER_SELECT) {
        want = BGM_TITLE;
    } else {
        want = BGM_OVERWORLD;
    }
    if (want != g_ctx.current_bgm) {
        bgm_play(want);
    }
}

static void audio_engine_shutdown(void) {
    bgm_stop();
    if (g_audio_running) {
        g_audio_running = 0;
        if (g_audio_event) SetEvent(g_audio_event);
        if (g_audio_thread) {
            WaitForSingleObject(g_audio_thread, 500);
            CloseHandle(g_audio_thread);
            g_audio_thread = NULL;
        }
    }
    if (g_hwo) {
        waveOutReset(g_hwo);
        for (int i = 0; i < AUDIO_NUM_BUFS; i++) {
            waveOutUnprepareHeader(g_hwo, &g_whdr[i], sizeof(WAVEHDR));
        }
        waveOutClose(g_hwo);
        g_hwo = NULL;
    }
    if (g_audio_event) {
        CloseHandle(g_audio_event);
        g_audio_event = NULL;
    }
    DeleteCriticalSection(&g_audio_cs);
    for (int i = 1; i < SFX_COUNT; i++) {
        if (g_sfx_pcm[i]) {
            free(g_sfx_pcm[i]);
            g_sfx_pcm[i] = NULL;
            g_sfx_len[i] = 0;
        }
    }
}

// Dispara um efeito sonoro no mixer waveOut com latência ~11ms sem cortar a música de fundo
static void play_sfx(SfxId id) {
    if (id <= SFX_NONE || id >= SFX_COUNT) return;
    if (!g_sfx_pcm[id] || g_sfx_len[id] <= 0 || !g_audio_running) return;
    EnterCriticalSection(&g_audio_cs);
    int slot = -1;
    for (int v = 0; v < AUDIO_MAX_VOICES; v++) {
        if (!g_sfx_voices[v].active) { slot = v; break; }
    }
    if (slot < 0) slot = 0; // Rouba voz mais antiga se saturar 8 simultâneos
    g_sfx_voices[slot].data = g_sfx_pcm[id];
    g_sfx_voices[slot].len = g_sfx_len[id];
    g_sfx_voices[slot].pos = 0;
    g_sfx_voices[slot].active = 1;
    LeaveCriticalSection(&g_audio_cs);
}

// Mapeamento e detecção de botões oficiais estilo Game Boy Advance (GBA)
static int is_gba_up(WPARAM k)     { return (k == VK_UP || k == 'W' || k == 'w'); }
static int is_gba_down(WPARAM k)   { return (k == VK_DOWN || k == 'S' || k == 's'); }
static int is_gba_left(WPARAM k)   { return (k == VK_LEFT || k == 'A' || k == 'a'); }
static int is_gba_right(WPARAM k)  { return (k == VK_RIGHT || k == 'D' || k == 'd'); }
static int is_gba_btn_a(WPARAM k)  { return (k == 'Z' || k == 'z' || k == 'J' || k == 'j' || k == VK_SPACE || k == VK_RETURN); }
static int is_gba_btn_b(WPARAM k)  { return (k == 'X' || k == 'x' || k == 'K' || k == 'k' || k == VK_ESCAPE || k == VK_BACK); }
static int is_gba_start(WPARAM k)  { return (k == VK_RETURN || k == 'M' || k == 'm'); }
static int is_gba_select(WPARAM k) { return (k == VK_TAB || k == VK_SHIFT || k == 'L' || k == 'l'); }

static void sync_player_screen_pos(void);

// Retorna o tipo de efeito visual para cada golpe
static EffectType get_move_effect_type(const Move* m) {
    if (!m) return FX_PHYSICAL;
    if (m->type == TYPE_FOGO) {
        if (m->id == 6 || strstr(m->name, "Brasa") || strstr(m->name, "brasa")) {
            return FX_BRASA;
        } else if (m->id == 5 || strstr(m->name, "Churrascada") || strstr(m->name, "churrascada")) {
            return FX_CHURRASCADA;
        } else if (m->power >= 7) {
            return FX_CHURRASCADA;
        } else {
            return FX_BRASA;
        }
    }
    switch (m->type) {
        case TYPE_AGUA:     return FX_WATER;
        case TYPE_PLANTA:   return FX_GRASS;
        case TYPE_ELETRICO: return FX_ELECTRIC;
        case TYPE_TERRA:    return FX_PHYSICAL;
        case TYPE_NORMAL:
        default:            return FX_PHYSICAL;
    }
}

// Carrega imagem (PNG/JPG) e converte para HBITMAP 32-bit com Alpha pré-multiplicado
static HBITMAP load_png_to_hbitmap(HDC hdc, const char* filepath, int* out_w, int* out_h) {
    int w = 0, h = 0, comp = 0;
    unsigned char* data = stbi_load(filepath, &w, &h, &comp, 4);
    if (!data) {
        printf("Aviso: Nao foi possivel abrir imagem %s\n", filepath);
        return NULL;
    }

    BITMAPINFO bmi = {0};
    bmi.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bmi.bmiHeader.biWidth = w;
    bmi.bmiHeader.biHeight = -h; // Top-down
    bmi.bmiHeader.biPlanes = 1;
    bmi.bmiHeader.biBitCount = 32;
    bmi.bmiHeader.biCompression = BI_RGB;

    void* pvBits = NULL;
    HBITMAP hbm = CreateDIBSection(hdc, &bmi, DIB_RGB_COLORS, &pvBits, NULL, 0);
    if (hbm && pvBits) {
        unsigned char* dest = (unsigned char*)pvBits;
        for (int i = 0; i < w * h; i++) {
            unsigned char r = data[i * 4 + 0];
            unsigned char g = data[i * 4 + 1];
            unsigned char b = data[i * 4 + 2];
            unsigned char a = data[i * 4 + 3];

            // Formato BGRA premultiplied para AlphaBlend
            dest[i * 4 + 0] = (unsigned char)((b * a) / 255);
            dest[i * 4 + 1] = (unsigned char)((g * a) / 255);
            dest[i * 4 + 2] = (unsigned char)((r * a) / 255);
            dest[i * 4 + 3] = a;
        }
    }

    stbi_image_free(data);
    *out_w = w;
    *out_h = h;
    return hbm;
}

static void draw_alpha_bitmap_rect(HDC hdcDest, int destX, int destY, int destW, int destH,
                                   HBITMAP hbmSrc, int srcX, int srcY, int srcW, int srcH) {
    if (!hbmSrc || destW <= 0 || destH <= 0 || srcW <= 0 || srcH <= 0) return;

    if (destX < 0) {
        int clip = -destX;
        if (clip >= destW) return;
        int srcClip = (int)((long long)clip * srcW / destW);
        srcX += srcClip;
        srcW -= srcClip;
        destW -= clip;
        destX = 0;
    }
    if (destY < 0) {
        int clip = -destY;
        if (clip >= destH) return;
        int srcClip = (int)((long long)clip * srcH / destH);
        srcY += srcClip;
        srcH -= srcClip;
        destH -= clip;
        destY = 0;
    }
    if (destW <= 0 || destH <= 0 || srcW <= 0 || srcH <= 0) return;

    HDC hdcMem = CreateCompatibleDC(hdcDest);
    HGDIOBJ oldBmp = SelectObject(hdcMem, hbmSrc);

    BLENDFUNCTION bf;
    bf.BlendOp = AC_SRC_OVER;
    bf.BlendFlags = 0;
    bf.SourceConstantAlpha = 255;
    bf.AlphaFormat = AC_SRC_ALPHA;

    AlphaBlend(hdcDest, destX, destY, destW, destH, hdcMem, srcX, srcY, srcW, srcH, bf);

    SelectObject(hdcMem, oldBmp);
    DeleteDC(hdcMem);
}

static void draw_alpha_bitmap(HDC hdcDest, int destX, int destY, int destW, int destH, 
                              HBITMAP hbmSrc, int srcW, int srcH) {
    draw_alpha_bitmap_rect(hdcDest, destX, destY, destW, destH, hbmSrc, 0, 0, srcW, srcH);
}

// Renderiza bitmap 32-bit com controle fino de opacidade global
static void draw_alpha_bitmap_with_opacity(HDC hdcDest, int destX, int destY, int destW, int destH, 
                                          HBITMAP hbmSrc, int srcW, int srcH, int alpha) {
    if (!hbmSrc || alpha <= 0 || destW <= 0 || destH <= 0 || srcW <= 0 || srcH <= 0) return;
    if (alpha > 255) alpha = 255;

    int srcX = 0;
    int srcY = 0;

    if (destX < 0) {
        int clip = -destX;
        if (clip >= destW) return;
        int srcClip = (int)((long long)clip * srcW / destW);
        srcX += srcClip;
        srcW -= srcClip;
        destW -= clip;
        destX = 0;
    }
    if (destY < 0) {
        int clip = -destY;
        if (clip >= destH) return;
        int srcClip = (int)((long long)clip * srcH / destH);
        srcY += srcClip;
        srcH -= srcClip;
        destH -= clip;
        destY = 0;
    }
    if (destW <= 0 || destH <= 0 || srcW <= 0 || srcH <= 0) return;

    HDC hdcMem = CreateCompatibleDC(hdcDest);
    HGDIOBJ oldBmp = SelectObject(hdcMem, hbmSrc);

    BLENDFUNCTION bf;
    bf.BlendOp = AC_SRC_OVER;
    bf.BlendFlags = 0;
    bf.SourceConstantAlpha = (BYTE)alpha;
    bf.AlphaFormat = AC_SRC_ALPHA;

    AlphaBlend(hdcDest, destX, destY, destW, destH, hdcMem, srcX, srcY, srcW, srcH, bf);

    SelectObject(hdcMem, oldBmp);
    DeleteDC(hdcMem);
}

// Cria um DIB 32-bit com silhueta colorida pré-multiplicada para AlphaBlend de alta performance
static HBITMAP create_tinted_silhouette_hbitmap(HDC hdc, HBITMAP hbmSrc, int w, int h, COLORREF color) {
    if (!hbmSrc || w <= 0 || h <= 0) return NULL;
    DIBSECTION ds;
    memset(&ds, 0, sizeof(ds));
    if (GetObject(hbmSrc, sizeof(DIBSECTION), &ds) != sizeof(DIBSECTION) || !ds.dsBm.bmBits) {
        return NULL;
    }

    BITMAPINFO bmi;
    memset(&bmi, 0, sizeof(bmi));
    bmi.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bmi.bmiHeader.biWidth = w;
    bmi.bmiHeader.biHeight = -h; // Top-down
    bmi.bmiHeader.biPlanes = 1;
    bmi.bmiHeader.biBitCount = 32;
    bmi.bmiHeader.biCompression = BI_RGB;

    void* destBits = NULL;
    HBITMAP hbmDest = CreateDIBSection(hdc, &bmi, DIB_RGB_COLORS, &destBits, NULL, 0);
    if (!hbmDest || !destBits) return NULL;

    const unsigned char* src = (const unsigned char*)ds.dsBm.bmBits;
    unsigned char* dest = (unsigned char*)destBits;
    unsigned char r_col = GetRValue(color);
    unsigned char g_col = GetGValue(color);
    unsigned char b_col = GetBValue(color);

    for (int i = 0; i < w * h; i++) {
        unsigned char a = src[i * 4 + 3];
        dest[i * 4 + 0] = (unsigned char)((b_col * a) / 255);
        dest[i * 4 + 1] = (unsigned char)((g_col * a) / 255);
        dest[i * 4 + 2] = (unsigned char)((r_col * a) / 255);
        dest[i * 4 + 3] = a;
    }
    return hbmDest;
}

// Carrega sequência de frames de um efeito
static void load_effect_anim(HDC hdc, EffectAnim* anim, const char* prefix, int num_frames) {
    anim->num_frames = num_frames;
    for (int i = 0; i < num_frames; i++) {
        char path[128];
        snprintf(path, sizeof(path), "assets/effects/%s_%d.png", prefix, i);
        anim->frames[i] = load_png_to_hbitmap(hdc, path, &anim->frame_w[i], &anim->frame_h[i]);
    }
}

static void free_effect_anim(EffectAnim* anim) {
    for (int i = 0; i < anim->num_frames; i++) {
        if (anim->frames[i]) {
            DeleteObject(anim->frames[i]);
            anim->frames[i] = NULL;
        }
    }
}

// Enfileira mensagens sequenciais na fila de diálogo
static void enqueue_message_fx(const char* text, int shake_target, int update_hp_target, int new_hp, 
                               EffectType effect, int effect_target) {
    if (g_ctx.message_count < MAX_MESSAGES) {
        BattleMessage* m = &g_ctx.messages[g_ctx.message_count++];
        strncpy(m->text, text, sizeof(m->text) - 1);
        m->text[sizeof(m->text) - 1] = '\0';
        m->shake_target = shake_target;
        m->update_hp_target = update_hp_target;
        m->new_hp = new_hp;
        m->effect = effect;
        m->effect_target = effect_target;
        m->sfx_id = SFX_NONE;
    }
}

static void enqueue_message_sfx(const char* text, int shake_target, int update_hp_target, int new_hp, SfxId sfx_id) {
    enqueue_message_fx(text, shake_target, update_hp_target, new_hp, FX_NONE, 0);
    if (g_ctx.message_count > 0) {
        g_ctx.messages[g_ctx.message_count - 1].sfx_id = (int)sfx_id;
    }
}

static void enqueue_message(const char* text, int shake_target, int update_hp_target, int new_hp) {
    enqueue_message_fx(text, shake_target, update_hp_target, new_hp, FX_NONE, 0);
}

// Aplica os efeitos associados à mensagem no momento exato em que ela passa a ser exibida
static void apply_message_effects(const BattleMessage* m) {
    if (!m) return;

    if (m->sfx_id != SFX_NONE) {
        play_sfx((SfxId)m->sfx_id);
    }

    if (m->effect != FX_NONE) {
        g_ctx.anim_active = 1;
        g_ctx.anim_effect = m->effect;
        g_ctx.anim_target = m->effect_target;
        g_ctx.anim_frame = 0;
        g_ctx.anim_tick = 0;

        switch (m->effect) {
            case FX_BRASA:
                g_ctx.anim_total_frames = (g_ctx.fx_brasa.num_frames > 0) ? g_ctx.fx_brasa.num_frames : 6;
                break;
            case FX_CHURRASCADA:
                g_ctx.anim_total_frames = 15; // 15 frames para o fluxo contínuo estilo lança-chamas
                break;
            case FX_FIRE:
                g_ctx.anim_total_frames = (g_ctx.fx_brasa.num_frames > 0) ? g_ctx.fx_brasa.num_frames : 6;
                break;
            case FX_WATER:    g_ctx.anim_total_frames = g_ctx.fx_water.num_frames; break;
            case FX_GRASS:    g_ctx.anim_total_frames = g_ctx.fx_grass.num_frames; break;
            case FX_ELECTRIC: g_ctx.anim_total_frames = g_ctx.fx_electric.num_frames; break;
            case FX_PHYSICAL: g_ctx.anim_total_frames = g_ctx.fx_physical.num_frames; break;
            default:          g_ctx.anim_total_frames = 0; break;
        }
    }

    if (m->shake_target > 0) {
        g_ctx.shake_timer = 20;
        g_ctx.shake_target = m->shake_target;
    }

    if (m->update_hp_target == 1) {
        g_ctx.enemy.current_hp = m->new_hp;
    } else if (m->update_hp_target == 2) {
        g_ctx.player.current_hp = m->new_hp;
    }
}

// Restaura 100% de HP e PP de toda a equipe do jogador
static void heal_player_team(PlayerState* ps) {
    if (!ps) return;
    for (int i = 0; i < ps->team_count; i++) {
        ps->team[i].current_hp = ps->team[i].max_hp;
        ps->team[i].battle_agility = ps->team[i].agility;
        for (int m = 0; m < ps->team[i].num_moves; m++) {
            ps->team[i].moves[m].current_pp = ps->team[i].moves[m].max_pp;
        }
    }
}

// Avança a fila de mensagens
static void advance_message(void) {
    if (g_ctx.anim_active) {
        g_ctx.anim_active = 0;
        g_ctx.anim_frame = 0;
        g_ctx.anim_tick = 0;
    }

    if (fabs(g_ctx.enemy_display_hp - (float)g_ctx.enemy.current_hp) > 0.8f) {
        g_ctx.enemy_display_hp = (float)g_ctx.enemy.current_hp;
        return;
    }
    if (fabs(g_ctx.player_display_hp - (float)g_ctx.player.current_hp) > 0.8f) {
        g_ctx.player_display_hp = (float)g_ctx.player.current_hp;
        return;
    }

    // Sincroniza a criatura ativa no time
    g_ctx.player_state.team[g_ctx.player_state.active_idx] = g_ctx.player;

    g_ctx.current_message_idx++;
    if (g_ctx.current_message_idx >= g_ctx.message_count) {
        g_ctx.message_count = 0;
        g_ctx.current_message_idx = 0;

        if (g_ctx.captured || g_ctx.fled) {
            g_ctx.state = GUI_STATE_BATTLE_OVER;
            g_ctx.battle_over_timer = 0;
            g_ctx.map_transition_active = 0;
            g_ctx.map_transition_frame = 0;
            g_ctx.map_transition_dir = 1;
            return;
        }

        if (is_fainted(&g_ctx.enemy)) {
            if (g_ctx.enemy_queue_count > 0) {
                g_ctx.enemy = g_ctx.enemy_queue[0];
                for (int k = 0; k < g_ctx.enemy_queue_count - 1; k++) {
                    g_ctx.enemy_queue[k] = g_ctx.enemy_queue[k + 1];
                }
                g_ctx.enemy_queue_count--;
                g_ctx.enemy.battle_agility = g_ctx.enemy.agility;
                g_ctx.enemy_display_hp = (float)g_ctx.enemy.current_hp;

                HDC hdcWin = GetDC(g_hwnd);
                if (g_ctx.enemy_sprite) DeleteObject(g_ctx.enemy_sprite);
                char path_buf[128];
                snprintf(path_buf, sizeof(path_buf), "assets/sprites/front_%d.png", g_ctx.enemy.sprite_id > 0 ? g_ctx.enemy.sprite_id : 1);
                g_ctx.enemy_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.enemy_sprite_w, &g_ctx.enemy_sprite_h);
                ReleaseDC(g_hwnd, hdcWin);

                char msg_buf[128];
                snprintf(msg_buf, sizeof(msg_buf), "O treinador enviou %s!", g_ctx.enemy.name);
                enqueue_message(msg_buf, 0, 0, 0);
                g_ctx.state = GUI_STATE_MESSAGE;
                apply_message_effects(&g_ctx.messages[0]);
                return;
            }
            g_ctx.state = GUI_STATE_BATTLE_OVER;
            g_ctx.battle_over_timer = 0;
            g_ctx.map_transition_active = 0;
            g_ctx.map_transition_frame = 0;
            g_ctx.map_transition_dir = 1;
            return;
        }

        if (is_fainted(&g_ctx.player)) {
            int next_alive = -1;
            for (int i = 0; i < g_ctx.player_state.team_count; i++) {
                if (!is_fainted(&g_ctx.player_state.team[i])) {
                    next_alive = i;
                    break;
                }
            }
            if (next_alive >= 0) {
                g_ctx.player_state.active_idx = next_alive;
                g_ctx.player = g_ctx.player_state.team[next_alive];
                g_ctx.player.battle_agility = g_ctx.player.agility;
                g_ctx.player_display_hp = (float)g_ctx.player.current_hp;

                HDC hdcWin = GetDC(g_hwnd);
                if (g_ctx.player_sprite) DeleteObject(g_ctx.player_sprite);
                char path_buf[128];
                snprintf(path_buf, sizeof(path_buf), "assets/sprites/back_%d.png", g_ctx.player.sprite_id > 0 ? g_ctx.player.sprite_id : 1);
                g_ctx.player_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.player_sprite_w, &g_ctx.player_sprite_h);
                ReleaseDC(g_hwnd, hdcWin);

                char msg_buf[128];
                snprintf(msg_buf, sizeof(msg_buf), "Vai, %s!", g_ctx.player.name);
                enqueue_message(msg_buf, 0, 0, 0);
                g_ctx.state = GUI_STATE_MESSAGE;
                apply_message_effects(&g_ctx.messages[0]);
                return;
            }
            g_ctx.state = GUI_STATE_BATTLE_OVER;
            g_ctx.battle_over_timer = 0;
            g_ctx.map_transition_active = 0;
            g_ctx.map_transition_frame = 0;
            g_ctx.map_transition_dir = 1;
            return;
        }

        g_ctx.state = GUI_STATE_MAIN_MENU;
    } else {
        apply_message_effects(&g_ctx.messages[g_ctx.current_message_idx]);
    }
}

// Turno de contra-ataque do oponente (usado após troca ou falha de captura)
static void process_enemy_turn(void) {
    if (is_fainted(&g_ctx.enemy) || is_fainted(&g_ctx.player)) return;

    // IA do oponente: prioriza os 3 primeiros golpes se desbloqueados e com PP; caso contrário usa o 4º (Esforço)
    int valid_moves[MAX_MOVES];
    int valid_count = 0;
    for (int k = 0; k < g_ctx.enemy.num_moves - 1; k++) {
        if (can_use_move(&g_ctx.enemy.moves[k], g_ctx.enemy.level)) {
            valid_moves[valid_count++] = k;
        }
    }

    int e_move_idx = 3; // 4º golpe padrão: Esforço
    if (valid_count > 0) {
        e_move_idx = valid_moves[rand() % valid_count];
    }

    Move e_move = g_ctx.enemy.moves[e_move_idx];
    consume_move_pp(&g_ctx.enemy.moves[e_move_idx]);

    EffectType fx = get_move_effect_type(&e_move);
    char msg_buf[128];
    snprintf(msg_buf, sizeof(msg_buf), "%s usou %s!", g_ctx.enemy.name, e_move.name);
    enqueue_message_fx(msg_buf, 0, 0, 0, fx, 2);

    if (e_move.effect == EFFECT_BOOST_AGILITY_SELF) {
        g_ctx.enemy.battle_agility += 3;
        snprintf(msg_buf, sizeof(msg_buf), "A agilidade de %s subiu!", g_ctx.enemy.name);
        enqueue_message(msg_buf, 0, 0, 0);
        return;
    } else if (e_move.effect == EFFECT_DROP_AGILITY_TARGET) {
        g_ctx.player.battle_agility -= 3;
        if (g_ctx.player.battle_agility < 1) g_ctx.player.battle_agility = 1;
        snprintf(msg_buf, sizeof(msg_buf), "A agilidade de %s caiu!", g_ctx.player.name);
        enqueue_message(msg_buf, 0, 0, 0);
        return;
    }

    int crit = 0, shift = 0;
    int dmg = calculate_damage_aoc(&g_ctx.enemy, &g_ctx.player, &e_move, &crit, &shift);

    int new_hp = g_ctx.player.current_hp - dmg;
    if (new_hp < 0) new_hp = 0;

    snprintf(msg_buf, sizeof(msg_buf), "%s sofreu %d de dano!", g_ctx.player.name, dmg);
    SfxId hit_sfx = crit ? SFX_HIT_CRIT : (shift < 0 ? SFX_HIT_WEAK : (shift > 0 ? SFX_HIT_SUPER : SFX_HIT_NORMAL));
    enqueue_message_sfx(msg_buf, 2, 2, new_hp, hit_sfx);

    if (crit) enqueue_message("Acerto critico! (Shift << 1)", 0, 0, 0);
    if (shift > 0) enqueue_message("Foi super efetivo!", 0, 0, 0);
    else if (shift < 0) enqueue_message("Nao foi muito efetivo...", 0, 0, 0);

    if (new_hp <= 0) {
        snprintf(msg_buf, sizeof(msg_buf), "%s desmaiou!", g_ctx.player.name);
        enqueue_message(msg_buf, 0, 0, 0);
    }
}

// Troca a criatura ativa do jogador
static void switch_player_active_pokemon(int new_team_idx) {
    if (new_team_idx < 0 || new_team_idx >= g_ctx.player_state.team_count) return;
    if (new_team_idx == g_ctx.player_state.active_idx) return;
    play_sfx(SFX_CLICK);

    if (is_fainted(&g_ctx.player_state.team[new_team_idx])) {
        enqueue_message("Essa criatura esta desmaiada!", 0, 0, 0);
        g_ctx.state = GUI_STATE_MESSAGE;
        return;
    }

    g_ctx.message_count = 0;
    g_ctx.current_message_idx = 0;

    // Salva a criatura atual no time
    g_ctx.player_state.team[g_ctx.player_state.active_idx] = g_ctx.player;

    char old_name[32];
    strncpy(old_name, g_ctx.player.name, sizeof(old_name));

    // Ativa a nova
    g_ctx.player_state.active_idx = new_team_idx;
    g_ctx.player = g_ctx.player_state.team[new_team_idx];
    g_ctx.player.battle_agility = g_ctx.player.agility;
    g_ctx.player_display_hp = (float)g_ctx.player.current_hp;

    // Recarrega sprite do jogador
    HDC hdcWin = GetDC(g_hwnd);
    if (g_ctx.player_sprite) DeleteObject(g_ctx.player_sprite);
    char path_buf[128];
    snprintf(path_buf, sizeof(path_buf), "assets/sprites/back_%d.png", g_ctx.player.sprite_id > 0 ? g_ctx.player.sprite_id : 1);
    g_ctx.player_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.player_sprite_w, &g_ctx.player_sprite_h);
    ReleaseDC(g_hwnd, hdcWin);

    char msg_buf[128];
    snprintf(msg_buf, sizeof(msg_buf), "Volte, %s!", old_name);
    enqueue_message(msg_buf, 0, 0, 0);
    snprintf(msg_buf, sizeof(msg_buf), "Vai, %s!", g_ctx.player.name);
    enqueue_message(msg_buf, 0, 0, 0);

    // Contra-ataque livre do oponente na troca
    process_enemy_turn();

    g_ctx.state = GUI_STATE_MESSAGE;
    if (g_ctx.message_count > 0) {
        apply_message_effects(&g_ctx.messages[0]);
    }
}

// Processamento sequencial do turno oficial AOC
static void process_turn(int player_move_idx) {
    g_ctx.message_count = 0;
    g_ctx.current_message_idx = 0;
    g_ctx.state = GUI_STATE_MESSAGE;

    Move p_move;
    if (player_move_idx >= 0 && player_move_idx < g_ctx.player.num_moves && can_use_move(&g_ctx.player.moves[player_move_idx], g_ctx.player.level)) {
        p_move = g_ctx.player.moves[player_move_idx];
        consume_move_pp(&g_ctx.player.moves[player_move_idx]);
    } else {
        p_move = get_struggle_move(); // 4º golpe padrão: Esforço (PP infinito)
    }

    // IA do oponente: prioriza os 3 primeiros golpes se disponíveis; senão usa o 4º (Esforço)
    int valid_moves[MAX_MOVES];
    int valid_count = 0;
    for (int k = 0; k < g_ctx.enemy.num_moves - 1; k++) {
        if (can_use_move(&g_ctx.enemy.moves[k], g_ctx.enemy.level)) {
            valid_moves[valid_count++] = k;
        }
    }

    int e_move_idx = 3; // 4º golpe padrão: Esforço
    if (valid_count > 0) {
        e_move_idx = valid_moves[rand() % valid_count];
    }

    Move e_move = g_ctx.enemy.moves[e_move_idx];
    consume_move_pp(&g_ctx.enemy.moves[e_move_idx]);

    // Ordem de Agilidade: se empate, jogador ataca primeiro (regra do grupo)
    int player_first = (g_ctx.player.battle_agility >= g_ctx.enemy.battle_agility);

    int sim_player_hp = g_ctx.player.current_hp;
    int sim_enemy_hp  = g_ctx.enemy.current_hp;

    for (int step = 0; step < 2; step++) {
        int is_player_turn = (step == 0) ? player_first : !player_first;
        Pokemon* attacker  = is_player_turn ? &g_ctx.player : &g_ctx.enemy;
        Pokemon* defender  = is_player_turn ? &g_ctx.enemy : &g_ctx.player;
        int* def_sim_hp    = is_player_turn ? &sim_enemy_hp : &sim_player_hp;
        Move* move         = is_player_turn ? &p_move : &e_move;
        int def_target     = is_player_turn ? 1 : 2;

        if (is_player_turn ? (sim_player_hp <= 0) : (sim_enemy_hp <= 0)) {
            break;
        }

        EffectType fx = get_move_effect_type(move);
        char msg_buf[128];
        snprintf(msg_buf, sizeof(msg_buf), "%s usou %s!", attacker->name, move->name);
        enqueue_message_fx(msg_buf, 0, 0, 0, fx, def_target);

        // Golpes de Agilidade
        if (move->effect == EFFECT_BOOST_AGILITY_SELF) {
            attacker->battle_agility += 3;
            snprintf(msg_buf, sizeof(msg_buf), "A agilidade de %s subiu!", attacker->name);
            enqueue_message(msg_buf, 0, 0, 0);
            continue;
        } else if (move->effect == EFFECT_DROP_AGILITY_TARGET) {
            defender->battle_agility -= 3;
            if (defender->battle_agility < 1) defender->battle_agility = 1;
            snprintf(msg_buf, sizeof(msg_buf), "A agilidade de %s caiu!", defender->name);
            enqueue_message(msg_buf, 0, 0, 0);
            continue;
        }

        // Dano AOC com shift
        int crit = 0;
        int shift = 0;
        int dmg = calculate_damage_aoc(attacker, defender, move, &crit, &shift);

        *def_sim_hp -= dmg;
        if (*def_sim_hp < 0) *def_sim_hp = 0;

        snprintf(msg_buf, sizeof(msg_buf), "%s sofreu %d de dano!", defender->name, dmg);
        SfxId hit_sfx = crit ? SFX_HIT_CRIT : (shift < 0 ? SFX_HIT_WEAK : (shift > 0 ? SFX_HIT_SUPER : SFX_HIT_NORMAL));
        enqueue_message_sfx(msg_buf, def_target, def_target, *def_sim_hp, hit_sfx);

        if (crit) {
            enqueue_message("Acerto critico! (Shift << 1)", 0, 0, 0);
        }
        if (shift > 0) {
            enqueue_message("Foi super efetivo!", 0, 0, 0);
        } else if (shift < 0) {
            enqueue_message("Nao foi muito efetivo...", 0, 0, 0);
        }

        if (*def_sim_hp <= 0) {
            snprintf(msg_buf, sizeof(msg_buf), "%s desmaiou!", defender->name);
            enqueue_message(msg_buf, 0, 0, 0);

            if (is_player_turn) {
                int xp = 5 * defender->level;
                snprintf(msg_buf, sizeof(msg_buf), "%s ganhou %d de EXP!", attacker->name, xp);
                enqueue_message(msg_buf, 0, 0, 0);
                if (add_xp(attacker, xp)) {
                    snprintf(msg_buf, sizeof(msg_buf), "Subiu para o Nivel %d!", attacker->level);
                    enqueue_message(msg_buf, 0, 0, 0);
                    enqueue_message("+4 HP, +1 ATQ, +1 DEF, +1 AGI!", 0, 0, 0);
                    if (attacker->level == 7) {
                        enqueue_message("Aprendeu golpe de Poder 7!", 0, 0, 0);
                    }
                }
            }
            break;
        }
    }

    if (g_ctx.message_count > 0) {
        apply_message_effects(&g_ctx.messages[0]);
    }
}

// Desenha a sombra de contato
static void draw_contact_shadow(HDC hdc, int cx, int cy, int rx, int ry, BYTE alpha) {
    int sw = rx * 2 + 4;
    int sh = ry * 2 + 4;

    HDC hdcMem = CreateCompatibleDC(hdc);
    BITMAPINFO bmi = {0};
    bmi.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bmi.bmiHeader.biWidth = sw;
    bmi.bmiHeader.biHeight = -sh;
    bmi.bmiHeader.biPlanes = 1;
    bmi.bmiHeader.biBitCount = 32;
    bmi.bmiHeader.biCompression = BI_RGB;

    void* pBits = NULL;
    HBITMAP hbm = CreateDIBSection(hdcMem, &bmi, DIB_RGB_COLORS, &pBits, NULL, 0);
    SelectObject(hdcMem, hbm);

    HBRUSH blackBrush = CreateSolidBrush(RGB(15, 18, 25));
    HBRUSH oldBrush = (HBRUSH)SelectObject(hdcMem, blackBrush);
    HPEN nullPen = (HPEN)GetStockObject(NULL_PEN);
    HPEN oldPen = (HPEN)SelectObject(hdcMem, nullPen);

    Ellipse(hdcMem, 2, 2, sw - 2, sh - 2);

    SelectObject(hdcMem, oldBrush);
    SelectObject(hdcMem, oldPen);
    DeleteObject(blackBrush);

    unsigned char* px = (unsigned char*)pBits;
    for (int i = 0; i < sw * sh; i++) {
        if (px[i * 4 + 0] != 0 || px[i * 4 + 1] != 0 || px[i * 4 + 2] != 0) {
            px[i * 4 + 0] = 0;
            px[i * 4 + 1] = 0;
            px[i * 4 + 2] = 0;
            px[i * 4 + 3] = 255;
        }
    }

    BLENDFUNCTION bf;
    bf.BlendOp = AC_SRC_OVER;
    bf.BlendFlags = 0;
    bf.SourceConstantAlpha = alpha;
    bf.AlphaFormat = AC_SRC_ALPHA;

    AlphaBlend(hdc, cx - rx - 2, cy - ry - 2, sw, sh, hdcMem, 0, 0, sw, sh, bf);

    DeleteObject(hbm);
    DeleteDC(hdcMem);
}

static void draw_hp_badge(HDC hdc, int x, int y) {
    HBRUSH bgBrush = CreateSolidBrush(RGB(48, 52, 60));
    SelectObject(hdc, bgBrush);
    HPEN nullPen = (HPEN)GetStockObject(NULL_PEN);
    SelectObject(hdc, nullPen);
    RoundRect(hdc, x, y, x + 28, y + 14, 4, 4);
    DeleteObject(bgBrush);

    SelectObject(hdc, g_ctx.font_tiny_pixel);
    SetBkMode(hdc, TRANSPARENT);
    SetTextColor(hdc, RGB(255, 204, 0)); // Amarelo clássico
    TextOutA(hdc, x + 5, y + 2, "HP", 2);
}

static void draw_gba_hp_bar(HDC hdc, int x, int y, int w, int h, float current_hp, int max_hp) {
    if (current_hp < 0) current_hp = 0;
    if (max_hp <= 0) max_hp = 1;
    float ratio = current_hp / (float)max_hp;
    if (ratio > 1.0f) ratio = 1.0f;

    HBRUSH slotBrush = CreateSolidBrush(RGB(65, 70, 78));
    SelectObject(hdc, slotBrush);
    SelectObject(hdc, GetStockObject(NULL_PEN));
    RoundRect(hdc, x, y, x + w, y + h, 6, 6);
    DeleteObject(slotBrush);

    int fill_w = (int)((w - 4) * ratio);
    if (fill_w < 0) fill_w = 0;

    COLORREF bar_color;
    if (ratio > 0.5f) {
        bar_color = RGB(112, 248, 168); // Verde GBA
    } else if (ratio > 0.2f) {
        bar_color = RGB(248, 224, 56);  // Amarelo
    } else {
        bar_color = RGB(248, 88, 56);   // Vermelho
    }

    if (fill_w > 0) {
        HBRUSH fillBrush = CreateSolidBrush(bar_color);
        SelectObject(hdc, fillBrush);
        RoundRect(hdc, x + 2, y + 2, x + 2 + fill_w, y + h - 2, 4, 4);
        DeleteObject(fillBrush);
    }
}

static void draw_exp_bar(HDC hdc, int x, int y, int w, int h, int current_exp, int max_exp) {
    float ratio = (max_exp > 0) ? ((float)current_exp / (float)max_exp) : 0.0f;
    if (ratio > 1.0f) ratio = 1.0f;

    HBRUSH slotBrush = CreateSolidBrush(RGB(60, 65, 75));
    SelectObject(hdc, slotBrush);
    SelectObject(hdc, GetStockObject(NULL_PEN));
    RoundRect(hdc, x, y, x + w, y + h, 2, 2);
    DeleteObject(slotBrush);

    int fill_w = (int)((w - 2) * ratio);
    if (fill_w > 0) {
        HBRUSH expBrush = CreateSolidBrush(RGB(64, 184, 248)); // Azul EXP
        SelectObject(hdc, expBrush);
        RoundRect(hdc, x + 1, y + 1, x + 1 + fill_w, y + h - 1, 2, 2);
        DeleteObject(expBrush);
    }
}

static void draw_gender_symbol(HDC hdc, int x, int y, char gender) {
    SelectObject(hdc, g_ctx.font_small_pixel);
    SetBkMode(hdc, TRANSPARENT);
    if (gender == 'M') {
        SetTextColor(hdc, RGB(48, 120, 240));
        TextOutA(hdc, x, y, "M", 1);
    } else if (gender == 'F') {
        SetTextColor(hdc, RGB(240, 72, 144));
        TextOutA(hdc, x, y, "F", 1);
    }
}

// Desenha a caixa de status (HUD) da criatura com suporte a tipo duplo
static void draw_status_hud(HDC hdc, const Pokemon* p, float display_hp, int x, int y, int is_player) {
    int w = 270;
    int h = is_player ? 84 : 64;

    HBRUSH borderBrush = CreateSolidBrush(RGB(42, 45, 52));
    SelectObject(hdc, borderBrush);
    RoundRect(hdc, x, y, x + w, y + h, 10, 10);
    DeleteObject(borderBrush);

    HBRUSH bgBrush = CreateSolidBrush(RGB(232, 232, 220));
    SelectObject(hdc, bgBrush);
    RoundRect(hdc, x + 3, y + 3, x + w - 3, y + h - 3, 6, 6);
    DeleteObject(bgBrush);

    SetBkMode(hdc, TRANSPARENT);

    // Nome em maiúsculas
    char upper_name[32];
    strncpy(upper_name, p->name, sizeof(upper_name) - 1);
    upper_name[sizeof(upper_name) - 1] = '\0';
    for (int i = 0; upper_name[i]; i++) {
        if (upper_name[i] >= 'a' && upper_name[i] <= 'z') upper_name[i] -= 32;
    }

    SelectObject(hdc, g_ctx.font_pokemon_name);
    SetTextColor(hdc, RGB(200, 200, 190));
    TextOutA(hdc, x + 15, y + 12, upper_name, (int)strlen(upper_name));
    SetTextColor(hdc, RGB(32, 32, 32));
    TextOutA(hdc, x + 14, y + 11, upper_name, (int)strlen(upper_name));

    SIZE name_sz;
    GetTextExtentPoint32A(hdc, upper_name, (int)strlen(upper_name), &name_sz);
    draw_gender_symbol(hdc, x + 18 + name_sz.cx, y + 11, p->gender);

    // Badge do Tipo
    unsigned long col1 = get_type_color(p->type1);
    COLORREF c1 = RGB((col1 >> 16) & 0xFF, (col1 >> 8) & 0xFF, col1 & 0xFF);
    HBRUSH tBg1 = CreateSolidBrush(c1);
    SelectObject(hdc, tBg1);
    RoundRect(hdc, x + 125, y + 10, x + 185, y + 25, 4, 4);
    DeleteObject(tBg1);

    SelectObject(hdc, g_ctx.font_tiny_pixel);
    SetTextColor(hdc, RGB(255, 255, 255));
    RECT rt1 = { x + 125, y + 10, x + 185, y + 25 };
    DrawTextA(hdc, get_type_name(p->type1), -1, &rt1, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    if (p->type2 != TYPE_NONE && p->type2 != p->type1) {
        unsigned long col2 = get_type_color(p->type2);
        COLORREF c2 = RGB((col2 >> 16) & 0xFF, (col2 >> 8) & 0xFF, col2 & 0xFF);
        HBRUSH tBg2 = CreateSolidBrush(c2);
        SelectObject(hdc, tBg2);
        RoundRect(hdc, x + 188, y + 10, x + 235, y + 25, 4, 4);
        DeleteObject(tBg2);
        RECT rt2 = { x + 188, y + 10, x + 235, y + 25 };
        DrawTextA(hdc, get_type_name(p->type2), -1, &rt2, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
    }

    // Nível
    char lvl_num[16];
    snprintf(lvl_num, sizeof(lvl_num), "%d", p->level);
    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(90, 95, 105));
    TextOutA(hdc, x + w - 55, y + 13, "L", 1);
    SetTextColor(hdc, RGB(32, 32, 32));
    TextOutA(hdc, x + w - 40, y + 13, lvl_num, (int)strlen(lvl_num));

    // Barra de Vida
    int hp_bar_x = x + 50;
    int hp_bar_y = y + 34;
    int hp_bar_w = w - 64;

    draw_hp_badge(hdc, x + 16, hp_bar_y);
    draw_gba_hp_bar(hdc, hp_bar_x, hp_bar_y, hp_bar_w, 14, display_hp, p->max_hp);

    if (is_player) {
        char hp_num[32];
        snprintf(hp_num, sizeof(hp_num), "%d/ %d", (int)display_hp, p->max_hp);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(200, 200, 190));
        TextOutA(hdc, x + w - 91, y + 53, hp_num, (int)strlen(hp_num));
        SetTextColor(hdc, RGB(44, 48, 56));
        TextOutA(hdc, x + w - 92, y + 52, hp_num, (int)strlen(hp_num));

        int exp_x = x + 50;
        int exp_y = y + 70;
        int exp_w = w - 64;
        draw_exp_bar(hdc, exp_x, exp_y, exp_w, 6, p->current_exp, p->max_exp);
    }
}

// Renderiza mensagem de diálogo na caixa bege inferior com quebra automática perfeita
static void draw_dialog_message(HDC hdc, const char* msg) {
    if (!msg) return;

    SelectObject(hdc, g_ctx.font_dialog);
    SetBkMode(hdc, TRANSPARENT);

    // Delimitação da caixa interna de texto (lado esquerdo do HUD)
    RECT rShadow = { 54, 466, 380, 560 };
    RECT rText   = { 53, 465, 379, 559 };

    // Sombra de texto suave
    SetTextColor(hdc, RGB(200, 200, 190));
    DrawTextA(hdc, msg, -1, &rShadow, DT_WORDBREAK | DT_LEFT | DT_NOPREFIX);

    // Texto principal com contraste nítido
    SetTextColor(hdc, RGB(32, 32, 32));
    DrawTextA(hdc, msg, -1, &rText, DT_WORDBREAK | DT_LEFT | DT_NOPREFIX);

    // Triângulo indicador de avanço piscante no canto inferior direito da caixa
    if ((g_ctx.frame_count % 30) < 18) {
        POINT pts[3] = { { 360, 544 }, { 374, 544 }, { 367, 553 } };
        HBRUSH triBrush = CreateSolidBrush(RGB(220, 40, 40));
        SelectObject(hdc, triBrush);
        SelectObject(hdc, GetStockObject(NULL_PEN));
        Polygon(hdc, pts, 3);
        DeleteObject(triBrush);
    }
}

// Transição de Persianas / Shutter estilo GBA Pokémon entre Batalha e Mapa
static void render_shutter_transition(HDC hdc, float progress) {
    if (progress <= 0.001f) return;
    if (progress >= 0.999f) {
        RECT rScreen = { 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT };
        HBRUSH bBlack = CreateSolidBrush(RGB(10, 12, 18));
        FillRect(hdc, &rScreen, bBlack);
        DeleteObject(bBlack);
        return;
    }

    // 12 Persianas horizontais estilo GBA Pokémon (cada uma com 50px de altura)
    // Faixas pares deslizam da ESQUERDA -> DIREITA
    // Faixas ímpares deslizam da DIREITA -> ESQUERDA
    HBRUSH bBlack = CreateSolidBrush(RGB(12, 15, 22));
    HBRUSH bEdge = CreateSolidBrush(RGB(245, 180, 50)); // Dourado Pokémon na ponta da persiana

    int num_bands = 12;
    int band_h = WINDOW_HEIGHT / num_bands; // 50px

    for (int b = 0; b < num_bands; b++) {
        int y1 = b * band_h;
        int y2 = y1 + band_h;

        if (b % 2 == 0) {
            // Da esquerda para a direita
            int w = (int)(WINDOW_WIDTH * progress);
            if (w > 0) {
                if (w > 4) {
                    RECT rBody = { 0, y1, w - 4, y2 };
                    FillRect(hdc, &rBody, bBlack);
                }
                RECT rLine = { (w > 4) ? (w - 4) : 0, y1, w, y2 };
                FillRect(hdc, &rLine, bEdge);
            }
        } else {
            // Da direita para a esquerda
            int x = WINDOW_WIDTH - (int)(WINDOW_WIDTH * progress);
            if (x < WINDOW_WIDTH) {
                if (x + 4 < WINDOW_WIDTH) {
                    RECT rBody = { x + 4, y1, WINDOW_WIDTH, y2 };
                    FillRect(hdc, &rBody, bBlack);
                }
                RECT rLine = { x, y1, (x + 4 < WINDOW_WIDTH) ? (x + 4) : WINDOW_WIDTH, y2 };
                FillRect(hdc, &rLine, bEdge);
            }
        }
    }

    DeleteObject(bBlack);
    DeleteObject(bEdge);
}

static void draw_hud_button_hover(HDC hdc, int x, int y, int w, int h) {
    HPEN hPen = CreatePen(PS_SOLID, 2, RGB(255, 255, 230));
    SelectObject(hdc, hPen);
    SelectObject(hdc, GetStockObject(NULL_BRUSH));
    RoundRect(hdc, x + 1, y + 1, x + w - 1, y + h - 1, 10, 10);
    DeleteObject(hPen);

    POINT pts[3] = {
        { x + 10, y + (h / 2) - 6 },
        { x + 18, y + (h / 2) },
        { x + 10, y + (h / 2) + 6 }
    };
    HBRUSH triBrush = CreateSolidBrush(RGB(255, 255, 255));
    SelectObject(hdc, triBrush);
    SelectObject(hdc, GetStockObject(NULL_PEN));
    Polygon(hdc, pts, 3);
    DeleteObject(triBrush);
}

// Renderiza o golpe Churrascada como um fluxo contínuo e torrencial (estilo lança-chamas)
static void render_churrascada_flamethrower(HDC hdc, int origin_cx, int origin_cy, int target_cx, int target_cy, EffectAnim* cAnim) {
    if (!cAnim || cAnim->num_frames < 7) return;

    int frame = g_ctx.anim_frame;
    if (frame < 0 || frame >= 15) return;

    float dx = (float)(target_cx - origin_cx);
    float dy = (float)(target_cy - origin_cy);
    float dist = sqrtf(dx * dx + dy * dy);
    if (dist < 1.0f) return;

    float ux = dx / dist;
    float uy = dy / dist;

    // Cálculo das extremidades t_start e t_end do jato de fogo:
    // Fase 1 (Frames 0 a 3): Ignição e extensão rápida do jato até o alvo
    // Fase 2 (Frames 4 a 9): Torrente contínua e sustentada conectando atacante e alvo
    // Fase 3 (Frames 10 a 14): O atacante para de soprar; o jato se desprende da boca e viaja até o alvo
    float t_start = 0.0f;
    float t_end = 1.0f;

    if (frame == 0)       { t_start = 0.0f;  t_end = 0.28f; }
    else if (frame == 1)  { t_start = 0.0f;  t_end = 0.58f; }
    else if (frame == 2)  { t_start = 0.0f;  t_end = 0.88f; }
    else if (frame <= 9)  { t_start = 0.0f;  t_end = 1.0f; }  // Sustentado: contínuo da boca ao alvo!
    else if (frame == 10) { t_start = 0.25f; t_end = 1.0f; } // O atacante parou de soprar: descolando da boca
    else if (frame == 11) { t_start = 0.55f; t_end = 1.0f; } // Metade do caminho
    else if (frame == 12) { t_start = 0.80f; t_end = 1.0f; } // Chegando ao fim no alvo
    else                  { t_start = 1.0f;  t_end = 1.0f; } // Fumaça e brasas residuais

    // 1. Núcleo incandescente e rastro de calor
    if (t_end > t_start + 0.05f) {
        int p1x = (int)(origin_cx + t_start * dx);
        int p1y = (int)(origin_cy + t_start * dy);
        int p2x = (int)(origin_cx + t_end * dx);
        int p2y = (int)(origin_cy + t_end * dy);

        // Brilho externo de calor ardente
        HPEN glowPen = CreatePen(PS_SOLID, 20, RGB(255, 95, 10));
        HPEN oldPen = (HPEN)SelectObject(hdc, glowPen);
        MoveToEx(hdc, p1x, p1y, NULL);
        LineTo(hdc, p2x, p2y);
        SelectObject(hdc, oldPen);
        DeleteObject(glowPen);

        // Núcleo incandescente branco/amarelado
        HPEN corePen = CreatePen(PS_SOLID, 8, RGB(255, 240, 100));
        oldPen = (HPEN)SelectObject(hdc, corePen);
        MoveToEx(hdc, p1x, p1y, NULL);
        LineTo(hdc, p2x, p2y);
        SelectObject(hdc, oldPen);
        DeleteObject(corePen);

        // Brasas e fagulhas ardentes ao redor do fluxo contínuo
        for (int e = 0; e < 6; e++) {
            float et = t_start + ((float)((e * 37 + frame * 19) % 100) / 100.0f) * (t_end - t_start);
            if (et >= t_start && et <= t_end) {
                int epx = (int)(origin_cx + et * dx) + ((e % 2 == 0) ? -7 : 7);
                int epy = (int)(origin_cy + et * dy) + ((e % 3 == 0) ? 6 : -6);
                HBRUSH eb = CreateSolidBrush(RGB(255, 230, 70));
                HBRUSH oldB = (HBRUSH)SelectObject(hdc, eb);
                HPEN nullP = (HPEN)SelectObject(hdc, GetStockObject(NULL_PEN));
                Ellipse(hdc, epx - 3, epy - 3, epx + 3, epy + 3);
                SelectObject(hdc, nullP);
                SelectObject(hdc, oldB);
                DeleteObject(eb);
            }
        }
    }

    // 2. Labaredas contínuas sobrepostas ao longo da coluna de fogo
    float stepDist = 46.0f;
    float streamLen = (t_end - t_start) * dist;
    int numPuffs = (int)(streamLen / stepDist) + 1;
    if (numPuffs > 8) numPuffs = 8;

    for (int p = 0; p <= numPuffs; p++) {
        float curD = t_start * dist + (float)p * stepDist;
        if (curD > t_end * dist) break;
        float t = curD / dist;
        if (t > 0.90f) continue; // Perto do alvo é desenhada a detonação de impacto

        int px = (int)(origin_cx + t * dx);
        int py = (int)(origin_cy + t * dy);

        // Ondulação turbulenta de calor
        float wave = sinf((float)p * 1.7f + (float)frame * 1.4f) * 6.0f;
        px += (int)(-uy * wave);
        py += (int)(ux * wave);

        // Seleção de quadro: na saída usa frame 1; ao longo do jato usa frame 2
        int sIdx = (t < 0.28f) ? 1 : 2;
        float pScale = 0.85f + t * 0.50f;

        HBITMAP hbm = cAnim->frames[sIdx];
        int fw = cAnim->frame_w[sIdx];
        int fh = cAnim->frame_h[sIdx];
        if (hbm && fw > 0 && fh > 0) {
            int dw = (int)(fw * pScale);
            int dh = (int)(fh * pScale);
            draw_alpha_bitmap(hdc, px - (dw / 2), py - (dh / 2), dw, dh, hbm, fw, fh);
        }
    }

    // 3. Efeito de Impacto e Detonação Contínua no Alvo
    if (t_end >= 0.85f) {
        int impIdx = 3;
        if (frame >= 4 && frame <= 9) {
            impIdx = ((frame % 2) == 0) ? 4 : 3; // Coroa de fogo rugindo alternando com nova
        } else if (frame == 10 || frame == 11) {
            impIdx = 4; // Fogo ainda queimando intensamente no alvo
        } else if (frame == 12) {
            impIdx = 5; // Nuvem de explosão e fumaça
        } else if (frame >= 13) {
            impIdx = 6; // Fumaça e anéis de choque dissipando
        }

        float impScale = (impIdx == 4) ? 1.65f : 1.45f;
        HBITMAP impHbm = cAnim->frames[impIdx];
        int ifw = cAnim->frame_w[impIdx];
        int ifh = cAnim->frame_h[impIdx];

        if (impHbm && ifw > 0 && ifh > 0) {
            int idw = (int)(ifw * impScale);
            int idh = (int)(ifh * impScale);
            draw_alpha_bitmap(hdc, target_cx - (idw / 2), target_cy - (idh / 2), idw, idh, impHbm, ifw, ifh);
        }

        // Clarão e chispas radiais ao redor do alvo
        if (frame >= 3 && frame <= 11) {
            int glow_r = (frame <= 6) ? 58 : 72;
            HPEN glowPen = CreatePen(PS_SOLID, 2, RGB(255, 210, 40));
            HPEN oldPen = (HPEN)SelectObject(hdc, glowPen);
            HBRUSH nullBr = (HBRUSH)SelectObject(hdc, GetStockObject(NULL_BRUSH));
            Ellipse(hdc, target_cx - glow_r, target_cy - glow_r, target_cx + glow_r, target_cy + glow_r);
            SelectObject(hdc, nullBr);
            SelectObject(hdc, oldPen);
            DeleteObject(glowPen);

            // Chispas expandindo
            for (int a = 0; a < 8; a++) {
                float ang = (float)a * 0.785398f + ((float)frame * 0.25f);
                int sDist = (frame % 2 == 0) ? 55 : 68;
                int sx = target_cx + (int)(cosf(ang) * (float)sDist);
                int sy = target_cy + (int)(sinf(ang) * (float)sDist);
                HBRUSH cBr = CreateSolidBrush(RGB(255, 235, 80));
                HBRUSH oldB = (HBRUSH)SelectObject(hdc, cBr);
                HPEN nullP = (HPEN)SelectObject(hdc, GetStockObject(NULL_PEN));
                Ellipse(hdc, sx - 3, sy - 3, sx + 3, sy + 3);
                SelectObject(hdc, nullP);
                SelectObject(hdc, oldB);
                DeleteObject(cBr);
            }
        }
    }
}

// Renderiza a animação de ataque ativa com trajetória real do atacante até o alvo
static void render_attack_effect(HDC hdc) {
    if (!g_ctx.anim_active) return;

    // Coordenadas centrais do Oponente e do Jogador na arena
    int enemy_x = 510, enemy_y = 22;
    if (g_ctx.bg_type == BG_FIELD)       { enemy_x = 444; enemy_y = 63; }
    else if (g_ctx.bg_type == BG_FOREST) { enemy_x = 468; enemy_y = 60; }
    else if (g_ctx.bg_type == BG_GYM)    { enemy_x = 495; enemy_y = 12; }
    int enemy_cx = enemy_x + 90;
    int enemy_cy = enemy_y + 90;

    int player_x = 130, player_y = 160;
    if (g_ctx.bg_type == BG_FIELD)       { player_x = 158; player_y = 152; }
    else if (g_ctx.bg_type == BG_FOREST) { player_x = 180; player_y = 152; }
    else if (g_ctx.bg_type == BG_GYM)    { player_x = 130; player_y = 150; }
    int player_cx = player_x + 105;
    int player_cy = player_y + 105;

    int origin_cx, origin_cy;
    int target_cx, target_cy;

    if (g_ctx.anim_target == 1) { // Jogador ataca o Oponente
        origin_cx = player_cx + 40;
        origin_cy = player_cy - 25;
        target_cx = enemy_cx;
        target_cy = enemy_cy;
    } else { // Oponente ataca o Jogador
        origin_cx = enemy_cx - 40;
        origin_cy = enemy_cy + 25;
        target_cx = player_cx;
        target_cy = player_cy;
    }

    // 1. Golpe Churrascada Especializado: Fluxo Contínuo estilo Lança-Chamas
    if (g_ctx.anim_effect == FX_CHURRASCADA) {
        EffectAnim* cAnim = (g_ctx.anim_target == 1) ? &g_ctx.fx_churrascada : &g_ctx.fx_churrascada_rev;
        render_churrascada_flamethrower(hdc, origin_cx, origin_cy, target_cx, target_cy, cAnim);
        return;
    }

    EffectAnim* anim = NULL;
    int is_fire_projectile = 0; // 1: Brasa / FX_FIRE

    // Seleção de animação especializada por golpe
    if (g_ctx.anim_effect == FX_BRASA || g_ctx.anim_effect == FX_FIRE) {
        anim = (g_ctx.anim_target == 1) ? &g_ctx.fx_brasa : &g_ctx.fx_brasa_rev;
        is_fire_projectile = 1;
    } else {
        switch (g_ctx.anim_effect) {
            case FX_WATER:    anim = &g_ctx.fx_water; break;
            case FX_GRASS:    anim = &g_ctx.fx_grass; break;
            case FX_ELECTRIC: anim = &g_ctx.fx_electric; break;
            case FX_PHYSICAL: anim = &g_ctx.fx_physical; break;
            default: return;
        }
    }

    if (!anim || g_ctx.anim_frame < 0 || g_ctx.anim_frame >= anim->num_frames) return;

    HBITMAP hbm = anim->frames[g_ctx.anim_frame];
    int fw = anim->frame_w[g_ctx.anim_frame];
    int fh = anim->frame_h[g_ctx.anim_frame];
    if (!hbm || fw <= 0 || fh <= 0) return;

    // Trajetória do projétil de fogo (sai do pokémon e vai na direção do adversário)
    int cur_cx = target_cx;
    int cur_cy = target_cy;

    if (is_fire_projectile > 0) {
        float t = 1.0f;
        // Frames 0, 1, 2 representam a viagem balística; a partir do frame 3 ocorre o impacto / explosão
        if (g_ctx.anim_frame == 0) {
            t = 0.15f;
        } else if (g_ctx.anim_frame == 1) {
            t = 0.52f;
        } else if (g_ctx.anim_frame == 2) {
            t = 0.88f;
        } else {
            t = 1.0f;
        }

        cur_cx = (int)(origin_cx + t * (target_cx - origin_cx));
        cur_cy = (int)(origin_cy + t * (target_cy - origin_cy));

        // Melhoria Visual: Cauda de fagulhas e brasas ardentes durante o voo do projétil
        if (g_ctx.anim_frame <= 2) {
            float dx = (float)(target_cx - origin_cx);
            float dy = (float)(target_cy - origin_cy);
            float dlen = sqrtf(dx * dx + dy * dy);
            if (dlen > 1.0f) {
                float ndx = dx / dlen;
                float ndy = dy / dlen;
                int num_sparks = (is_fire_projectile == 2) ? 6 : 4;
                for (int s = 1; s <= num_sparks; s++) {
                    int spx = cur_cx - (int)(ndx * (s * 14)) + ((s % 2 == 0) ? -4 : 5);
                    int spy = cur_cy - (int)(ndy * (s * 14)) + ((s % 2 == 0) ? 4 : -4);
                    int srad = (s <= 2) ? 4 : (s <= 4 ? 3 : 2);
                    COLORREF sCol = (s <= 2) ? RGB(255, 245, 120) : (s <= 4 ? RGB(255, 130, 20) : RGB(230, 50, 10));
                    HBRUSH spBrush = CreateSolidBrush(sCol);
                    SelectObject(hdc, spBrush);
                    SelectObject(hdc, GetStockObject(NULL_PEN));
                    Ellipse(hdc, spx - srad, spy - srad, spx + srad, spy + srad);
                    DeleteObject(spBrush);
                }
            }
        }
        // Melhoria Visual: Efeito de clarão de impacto e detonação nas labaredas (frames 3 e 4)
        else if (g_ctx.anim_frame == 3 || g_ctx.anim_frame == 4) {
            int glow_radius = (is_fire_projectile == 2) ? (g_ctx.anim_frame == 3 ? 56 : 72)
                                                        : (g_ctx.anim_frame == 3 ? 38 : 48);
            HPEN glowPen = CreatePen(PS_SOLID, (is_fire_projectile == 2) ? 3 : 2, RGB(255, 210, 50));
            SelectObject(hdc, glowPen);
            SelectObject(hdc, GetStockObject(NULL_BRUSH));
            Ellipse(hdc, target_cx - glow_radius, target_cy - glow_radius,
                         target_cx + glow_radius, target_cy + glow_radius);
            DeleteObject(glowPen);

            // Chispas radiais incandescentes expandindo
            if (is_fire_projectile == 2) {
                for (int a = 0; a < 8; a++) {
                    float ang = a * 0.785398f + (g_ctx.anim_frame * 0.2f);
                    int dist = (g_ctx.anim_frame == 3) ? 46 : 68;
                    int sx = target_cx + (int)(cosf(ang) * dist);
                    int sy = target_cy + (int)(sinf(ang) * dist);
                    HBRUSH cBr = CreateSolidBrush(RGB(255, 235, 80));
                    SelectObject(hdc, cBr);
                    SelectObject(hdc, GetStockObject(NULL_PEN));
                    Ellipse(hdc, sx - 3, sy - 3, sx + 3, sy + 3);
                    DeleteObject(cBr);
                }
            }
        }
    }

    float scale = (is_fire_projectile == 2) ? 1.50f : 1.35f;
    int draw_w = (int)(fw * scale);
    int draw_h = (int)(fh * scale);
    int draw_x = cur_cx - (draw_w / 2);
    int draw_y = cur_cy - (draw_h / 2);

    draw_alpha_bitmap(hdc, draw_x, draw_y, draw_w, draw_h, hbm, fw, fh);
}

// Renderiza os efeitos visuais da animação de captura da cápsula futurista
static void render_capture_effect(HDC hdc) {
    if (!g_ctx.capture_active) return;

    // Coordenadas centrais reais do Oponente de acordo com o cenário
    int enemy_x = 510, enemy_y = 22;
    if (g_ctx.bg_type == BG_FIELD)       { enemy_x = 444; enemy_y = 63; }
    else if (g_ctx.bg_type == BG_FOREST) { enemy_x = 468; enemy_y = 60; }
    else if (g_ctx.bg_type == BG_GYM)    { enemy_x = 495; enemy_y = 12; }
    int enemy_w = 180, enemy_h = 180;
    int enemy_cx = enemy_x + (enemy_w / 2);
    int enemy_cy = enemy_y + (enemy_h / 2);

    int origin_x = 150;
    int origin_y = 310;
    // Posição centralizada e mais à direita no centro da arena
    int target_x = 440;
    int target_y = 270;
    int emitter_x = target_x;
    int emitter_y = target_y - 12;

    switch (g_ctx.capture_phase) {
        case CAP_PHASE_THROW: {
            float t = (float)g_ctx.capture_timer / 24.0f;
            if (t > 1.0f) t = 1.0f;

            float cur_x = origin_x + (target_x - origin_x) * t;
            float arc_h = 85.0f;
            float cur_y = origin_y + (target_y - origin_y) * t - arc_h * sinf(t * 3.14159265f);
            float cur_ground_y = origin_y + (target_y - origin_y) * t;

            draw_contact_shadow(hdc, (int)cur_x, (int)cur_ground_y + 14, 18, 6, 85);

            for (int k = 1; k <= 3; k++) {
                float trail_t = t - (k * 0.05f);
                if (trail_t > 0.0f) {
                    float tx = origin_x + (target_x - origin_x) * trail_t;
                    float ty = origin_y + (target_y - origin_y) * trail_t - arc_h * sinf(trail_t * 3.14159265f);
                    HBRUSH tBr = CreateSolidBrush(RGB(60, 200, 255));
                    SelectObject(hdc, tBr);
                    SelectObject(hdc, GetStockObject(NULL_PEN));
                    int r_spark = 4 - k;
                    if (r_spark < 1) r_spark = 1;
                    Ellipse(hdc, (int)tx - r_spark, (int)ty - r_spark, (int)tx + r_spark, (int)ty + r_spark);
                    DeleteObject(tBr);
                }
            }

            int box_size = 52;
            if (g_ctx.capture_sprites[0]) {
                draw_alpha_bitmap(hdc, (int)cur_x - (box_size / 2), (int)cur_y - (box_size / 2),
                                  box_size, box_size, g_ctx.capture_sprites[0],
                                  g_ctx.capture_w[0], g_ctx.capture_h[0]);
            }
            break;
        }

        case CAP_PHASE_BEAM_EXTEND: {
            draw_contact_shadow(hdc, target_x, target_y + 16, 22, 7, 120);

            int box_size = 52;
            if (g_ctx.capture_sprites[1]) {
                draw_alpha_bitmap(hdc, target_x - (box_size / 2), target_y - (box_size / 2),
                                  box_size, box_size, g_ctx.capture_sprites[1],
                                  g_ctx.capture_w[1], g_ctx.capture_h[1]);
            }

            float p = (float)g_ctx.capture_timer / 18.0f;
            if (p > 1.0f) p = 1.0f;
            int tip_x = emitter_x + (int)((enemy_cx - emitter_x) * p);
            int tip_y = emitter_y + (int)((enemy_cy - emitter_y) * p);

            // Feixe azul em camadas
            HPEN pBlueWide = CreatePen(PS_SOLID, 14, RGB(25, 120, 230));
            HGDIOBJ oldP = SelectObject(hdc, pBlueWide);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, tip_x, tip_y);
            DeleteObject(pBlueWide);

            HPEN pCyanMid = CreatePen(PS_SOLID, 7, RGB(70, 215, 255));
            SelectObject(hdc, pCyanMid);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, tip_x, tip_y);
            DeleteObject(pCyanMid);

            HPEN pWhiteCore = CreatePen(PS_SOLID, 3, RGB(240, 255, 255));
            SelectObject(hdc, pWhiteCore);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, tip_x, tip_y);
            SelectObject(hdc, oldP);
            DeleteObject(pWhiteCore);

            // Cristal da caixa brilhando azul
            HBRUSH cBr = CreateSolidBrush(RGB(110, 235, 255));
            SelectObject(hdc, cBr);
            SelectObject(hdc, GetStockObject(NULL_PEN));
            Ellipse(hdc, emitter_x - 8, emitter_y - 4, emitter_x + 8, emitter_y + 4);
            DeleteObject(cBr);

            // Ondas de energia percorrendo o feixe
            for (int sp = 0; sp < 4; sp++) {
                float flow_t = fmodf((g_ctx.capture_timer * 0.12f + sp * 0.25f), 1.0f);
                if (flow_t <= p) {
                    int px = emitter_x + (int)((enemy_cx - emitter_x) * flow_t);
                    int py = emitter_y + (int)((enemy_cy - emitter_y) * flow_t);
                    HBRUSH bDot = CreateSolidBrush(RGB(210, 250, 255));
                    SelectObject(hdc, bDot);
                    SelectObject(hdc, GetStockObject(NULL_PEN));
                    Ellipse(hdc, px - 3, py - 3, px + 4, py + 4);
                    DeleteObject(bDot);
                }
            }

            // Quando atinge o Pokémon, a cúpula de energia azul começa a envolver o corpo
            if (p >= 0.6f) {
                float dome_t = (p - 0.6f) / 0.4f;
                int dome_r = (int)(92 * dome_t);
                HPEN hDome = CreatePen(PS_SOLID, 3, RGB(70, 220, 255));
                SelectObject(hdc, hDome);
                SelectObject(hdc, GetStockObject(NULL_BRUSH));
                Ellipse(hdc, enemy_cx - dome_r, enemy_cy - dome_r, enemy_cx + dome_r, enemy_cy + dome_r);
                DeleteObject(hDome);
            }
            break;
        }

        case CAP_PHASE_SILHOUETTE_DISSOLVE: {
            draw_contact_shadow(hdc, target_x, target_y + 16, 22, 7, 120);

            int box_size = 52;
            if (g_ctx.capture_sprites[1]) {
                draw_alpha_bitmap(hdc, target_x - (box_size / 2), target_y - (box_size / 2),
                                  box_size, box_size, g_ctx.capture_sprites[1],
                                  g_ctx.capture_w[1], g_ctx.capture_h[1]);
            }

            // Feixe azul contínuo e pulsante conectando a caixa ao Pokémon
            HPEN pBlueWide = CreatePen(PS_SOLID, 12, RGB(25, 120, 230));
            HGDIOBJ oldP = SelectObject(hdc, pBlueWide);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, enemy_cx, enemy_cy);
            DeleteObject(pBlueWide);

            HPEN pCyanMid = CreatePen(PS_SOLID, 6, RGB(70, 215, 255));
            SelectObject(hdc, pCyanMid);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, enemy_cx, enemy_cy);
            DeleteObject(pCyanMid);

            HPEN pWhiteCore = CreatePen(PS_SOLID, 2, RGB(240, 255, 255));
            SelectObject(hdc, pWhiteCore);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, enemy_cx, enemy_cy);
            SelectObject(hdc, oldP);
            DeleteObject(pWhiteCore);

            // Cristal emissor brilhando
            HBRUSH cBr = CreateSolidBrush(RGB(140, 240, 255));
            SelectObject(hdc, cBr);
            SelectObject(hdc, GetStockObject(NULL_PEN));
            Ellipse(hdc, emitter_x - 9, emitter_y - 5, emitter_x + 9, emitter_y + 5);
            DeleteObject(cBr);

            // Cúpula esférica de energia azul envolvendo todo o Pokémon
            int r_pulse = 90 + (int)(sinf(g_ctx.capture_timer * 0.4f) * 6);
            HPEN hDome1 = CreatePen(PS_SOLID, 3, RGB(50, 180, 255));
            SelectObject(hdc, hDome1);
            SelectObject(hdc, GetStockObject(NULL_BRUSH));
            Ellipse(hdc, enemy_cx - r_pulse, enemy_cy - r_pulse, enemy_cx + r_pulse, enemy_cy + r_pulse);
            DeleteObject(hDome1);

            int r_pulse2 = 82 + (int)(cosf(g_ctx.capture_timer * 0.35f) * 4);
            HPEN hDome2 = CreatePen(PS_SOLID, 2, RGB(140, 240, 255));
            SelectObject(hdc, hDome2);
            SelectObject(hdc, GetStockObject(NULL_BRUSH));
            Ellipse(hdc, enemy_cx - r_pulse2, enemy_cy - r_pulse2, enemy_cx + r_pulse2, enemy_cy + r_pulse2);
            DeleteObject(hDome2);

            // Progresso do desfazimento / dissolução
            float diss = (float)g_ctx.capture_timer / 34.0f;
            if (diss > 1.0f) diss = 1.0f;
            int alpha = (int)(255 * (1.0f - diss * 0.90f));
            if (alpha < 0) alpha = 0;

            // 1. Contorno ciano brilhante ao redor da silhueta
            int rim_alpha = (int)(150 * (1.0f - diss * 0.85f));
            if (g_ctx.enemy_silhouette_cyan && rim_alpha > 5) {
                draw_alpha_bitmap_with_opacity(hdc, enemy_x - 2, enemy_y, enemy_w, enemy_h,
                                               g_ctx.enemy_silhouette_cyan, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h, rim_alpha);
                draw_alpha_bitmap_with_opacity(hdc, enemy_x + 2, enemy_y, enemy_w, enemy_h,
                                               g_ctx.enemy_silhouette_cyan, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h, rim_alpha);
                draw_alpha_bitmap_with_opacity(hdc, enemy_x, enemy_y - 2, enemy_w, enemy_h,
                                               g_ctx.enemy_silhouette_cyan, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h, rim_alpha);
                draw_alpha_bitmap_with_opacity(hdc, enemy_x, enemy_y + 2, enemy_w, enemy_h,
                                               g_ctx.enemy_silhouette_cyan, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h, rim_alpha);
            }

            // 2. Silhueta preta nítida do Pokémon
            if (g_ctx.enemy_silhouette_black && alpha > 5) {
                draw_alpha_bitmap_with_opacity(hdc, enemy_x, enemy_y, enemy_w, enemy_h,
                                               g_ctx.enemy_silhouette_black, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h, alpha);
            }

            // 3. Linhas de varredura digital azul cortando a silhueta
            for (int sl = 0; sl < 3; sl++) {
                int sly = enemy_y + 15 + (int)((g_ctx.capture_timer * 9 + sl * 45) % (enemy_h - 30));
                HPEN hScan = CreatePen(PS_SOLID, 2, RGB(130, 235, 255));
                SelectObject(hdc, hScan);
                MoveToEx(hdc, enemy_x + 20, sly, NULL);
                LineTo(hdc, enemy_x + enemy_w - 20, sly);
                DeleteObject(hScan);
            }

            // 4. Partículas e faíscas azuis se desfazendo do corpo e subindo em direção ao feixe
            for (int sp = 0; sp < 28; sp++) {
                float seed_x = (float)((sp * 47 + 19) % (enemy_w - 30)) + 15;
                float seed_y = (float)((sp * 61 + 11) % (enemy_h - 30)) + 15;
                float p_age = fmodf((float)g_ctx.capture_timer * 0.05f + (float)sp * 0.07f, 1.0f);
                int px = enemy_x + (int)seed_x + (int)(sinf(p_age * 6.28f + sp) * 9.0f);
                int py = enemy_y + (int)seed_y - (int)(p_age * 60.0f);

                COLORREF pCol = (sp % 3 == 0) ? RGB(230, 255, 255) : RGB(70, 220, 255);
                HBRUSH pBr = CreateSolidBrush(pCol);
                SelectObject(hdc, pBr);
                SelectObject(hdc, GetStockObject(NULL_PEN));
                int sz = (sp % 4 == 0) ? 3 : 2;
                Ellipse(hdc, px - sz, py - sz, px + sz, py + sz);
                DeleteObject(pBr);
            }

            // Partículas viajando ao longo do feixe em direção à caixa
            for (int fl = 0; fl < 6; fl++) {
                float flow_t = fmodf((g_ctx.capture_timer * 0.07f + fl * 0.16f), 1.0f);
                int px = enemy_cx + (int)((emitter_x - enemy_cx) * flow_t);
                int py = enemy_cy + (int)((emitter_y - enemy_cy) * flow_t);
                HBRUSH bDot = CreateSolidBrush(RGB(180, 245, 255));
                SelectObject(hdc, bDot);
                SelectObject(hdc, GetStockObject(NULL_PEN));
                Ellipse(hdc, px - 3, py - 3, px + 3, py + 3);
                DeleteObject(bDot);
            }
            break;
        }

        case CAP_PHASE_BEAM_RETRACT: {
            draw_contact_shadow(hdc, target_x, target_y + 16, 22, 7, 120);

            int box_size = 52;
            if (g_ctx.capture_sprites[1]) {
                draw_alpha_bitmap(hdc, target_x - (box_size / 2), target_y - (box_size / 2),
                                  box_size, box_size, g_ctx.capture_sprites[1],
                                  g_ctx.capture_w[1], g_ctx.capture_h[1]);
            }

            float p_retract = (float)g_ctx.capture_timer / 18.0f;
            if (p_retract > 1.0f) p_retract = 1.0f;

            int far_x = enemy_cx + (int)((emitter_x - enemy_cx) * p_retract);
            int far_y = enemy_cy + (int)((emitter_y - enemy_cy) * p_retract);

            // Feixe azul encolhendo em direção à caixa
            HPEN pBlueWide = CreatePen(PS_SOLID, 10, RGB(25, 120, 230));
            HGDIOBJ oldP = SelectObject(hdc, pBlueWide);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, far_x, far_y);
            DeleteObject(pBlueWide);

            HPEN pCyanMid = CreatePen(PS_SOLID, 5, RGB(70, 215, 255));
            SelectObject(hdc, pCyanMid);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, far_x, far_y);
            DeleteObject(pCyanMid);

            HPEN pWhiteCore = CreatePen(PS_SOLID, 2, RGB(240, 255, 255));
            SelectObject(hdc, pWhiteCore);
            MoveToEx(hdc, emitter_x, emitter_y, NULL);
            LineTo(hdc, far_x, far_y);
            SelectObject(hdc, oldP);
            DeleteObject(pWhiteCore);

            // Vórtice de sucção no cristal da caixa
            int r_vortex = 14 - (int)(p_retract * 8);
            if (r_vortex < 4) r_vortex = 4;
            HPEN hVort = CreatePen(PS_SOLID, 2, RGB(120, 240, 255));
            SelectObject(hdc, hVort);
            SelectObject(hdc, GetStockObject(NULL_BRUSH));
            Ellipse(hdc, emitter_x - r_vortex, emitter_y - (r_vortex / 2),
                         emitter_x + r_vortex, emitter_y + (r_vortex / 2));
            DeleteObject(hVort);

            // Partículas sendo sugadas para dentro da caixa
            for (int fl = 0; fl < 5; fl++) {
                float flow_t = fmodf((g_ctx.capture_timer * 0.12f + fl * 0.20f), 1.0f);
                int px = far_x + (int)((emitter_x - far_x) * flow_t);
                int py = far_y + (int)((emitter_y - far_y) * flow_t);
                HBRUSH bDot = CreateSolidBrush(RGB(190, 250, 255));
                SelectObject(hdc, bDot);
                SelectObject(hdc, GetStockObject(NULL_PEN));
                Ellipse(hdc, px - 2, py - 2, px + 3, py + 3);
                DeleteObject(bDot);
            }
            break;
        }

        case CAP_PHASE_CLOSE: {
            draw_contact_shadow(hdc, target_x, target_y + 16, 22, 7, 120);

            int box_size = 52;
            if (g_ctx.capture_sprites[0]) {
                draw_alpha_bitmap(hdc, target_x - (box_size / 2), target_y - (box_size / 2),
                                  box_size, box_size, g_ctx.capture_sprites[0],
                                  g_ctx.capture_w[0], g_ctx.capture_h[0]);
            }

            int r_pulse = g_ctx.capture_timer * 5;
            HPEN pPulse = CreatePen(PS_SOLID, 2, RGB(80, 220, 255));
            SelectObject(hdc, pPulse);
            SelectObject(hdc, GetStockObject(NULL_BRUSH));
            Ellipse(hdc, target_x - r_pulse, target_y - (r_pulse / 2),
                         target_x + r_pulse, target_y + (r_pulse / 2));
            DeleteObject(pPulse);
            break;
        }

        case CAP_PHASE_WOBBLE: {
            draw_contact_shadow(hdc, target_x, target_y + 16, 22, 7, 120);

            int sub = g_ctx.capture_timer % 24;
            HBITMAP hbm = g_ctx.capture_sprites[0];
            int fw = g_ctx.capture_w[0];
            int fh = g_ctx.capture_h[0];

            if (sub < 6) {
                hbm = g_ctx.capture_sprites[2];
                fw = g_ctx.capture_w[2];
                fh = g_ctx.capture_h[2];
            } else if (sub >= 12 && sub < 18) {
                hbm = g_ctx.capture_sprites[3];
                fw = g_ctx.capture_w[3];
                fh = g_ctx.capture_h[3];
            }

            int box_size = 52;
            if (hbm) {
                draw_alpha_bitmap(hdc, target_x - (box_size / 2), target_y - (box_size / 2),
                                  box_size, box_size, hbm, fw, fh);
            }

            // Pulso suave no cristal da caixa
            int glow_r = 4 + (int)(sinf(g_ctx.capture_timer * 0.25f) * 2.0f);
            HBRUSH gBr = CreateSolidBrush(RGB(90, 220, 255));
            SelectObject(hdc, gBr);
            SelectObject(hdc, GetStockObject(NULL_PEN));
            Ellipse(hdc, target_x - glow_r, target_y - glow_r, target_x + glow_r, target_y + glow_r);
            DeleteObject(gBr);

            if (sub == 0 || sub == 12) {
                HPEN hCl = CreatePen(PS_SOLID, 1, RGB(180, 220, 255));
                SelectObject(hdc, hCl);
                SelectObject(hdc, GetStockObject(NULL_BRUSH));
                Ellipse(hdc, target_x - 28, target_y + 6, target_x + 28, target_y + 24);
                DeleteObject(hCl);
            }
            break;
        }

        case CAP_PHASE_SUCCESS: {
            draw_contact_shadow(hdc, target_x, target_y + 16, 22, 7, 120);

            int box_size = 52;
            if (g_ctx.capture_sprites[4]) {
                draw_alpha_bitmap(hdc, target_x - (box_size / 2), target_y - (box_size / 2),
                                  box_size, box_size, g_ctx.capture_sprites[4],
                                  g_ctx.capture_w[4], g_ctx.capture_h[4]);
            }

            for (int s = 0; s < 8; s++) {
                float ang = s * 0.785398f + (g_ctx.capture_timer * 0.08f);
                float dist = 22.0f + (g_ctx.capture_timer * 1.6f);
                int sx = target_x + (int)(cosf(ang) * dist);
                int sy = target_y + (int)(sinf(ang) * (dist * 0.7f));

                COLORREF col = (s % 2 == 0) ? RGB(255, 220, 50) : RGB(80, 235, 255);
                HBRUSH sBr = CreateSolidBrush(col);
                SelectObject(hdc, sBr);
                SelectObject(hdc, GetStockObject(NULL_PEN));
                int sz = (s % 2 == 0) ? 4 : 3;
                Ellipse(hdc, sx - sz, sy - sz, sx + sz, sy + sz);
                DeleteObject(sBr);
            }
            break;
        }

        case CAP_PHASE_FAIL_RED_BEAM: {
            // Tremor violento na caixa
            int jx = (rand() % 9) - 4;
            int jy = (rand() % 5) - 2;

            draw_contact_shadow(hdc, target_x, target_y + 16, 22, 7, 120);

            int box_size = 52;
            if (g_ctx.capture_sprites[1]) {
                draw_alpha_bitmap(hdc, target_x + jx - (box_size / 2), target_y + jy - (box_size / 2),
                                  box_size, box_size, g_ctx.capture_sprites[1],
                                  g_ctx.capture_w[1], g_ctx.capture_h[1]);
            }

            int box_emitter_x = emitter_x + jx;
            int box_emitter_y = emitter_y + jy;

            // Feixe e cristal piscando intensamente em vermelho
            int blink = (g_ctx.capture_timer % 4 < 2);
            COLORREF redCore = blink ? RGB(255, 240, 240) : RGB(255, 30, 40);
            COLORREF redMid  = blink ? RGB(255, 70, 80)   : RGB(220, 20, 30);
            COLORREF redGlow = RGB(170, 0, 15);

            // Feixe vermelho disparando de volta para a posição do Pokémon
            float p = g_ctx.capture_timer < 6 ? ((float)g_ctx.capture_timer / 6.0f) : 1.0f;
            int cur_tip_x = box_emitter_x + (int)((enemy_cx - box_emitter_x) * p);
            int cur_tip_y = box_emitter_y + (int)((enemy_cy - box_emitter_y) * p);

            HPEN pRedWide = CreatePen(PS_SOLID, 14, redGlow);
            HGDIOBJ oldP = SelectObject(hdc, pRedWide);
            MoveToEx(hdc, box_emitter_x, box_emitter_y, NULL);
            LineTo(hdc, cur_tip_x, cur_tip_y);
            DeleteObject(pRedWide);

            HPEN pRedMid = CreatePen(PS_SOLID, 7, redMid);
            SelectObject(hdc, pRedMid);
            MoveToEx(hdc, box_emitter_x, box_emitter_y, NULL);
            LineTo(hdc, cur_tip_x, cur_tip_y);
            DeleteObject(pRedMid);

            HPEN pRedCore = CreatePen(PS_SOLID, 3, redCore);
            SelectObject(hdc, pRedCore);
            MoveToEx(hdc, box_emitter_x, box_emitter_y, NULL);
            LineTo(hdc, cur_tip_x, cur_tip_y);
            SelectObject(hdc, oldP);
            DeleteObject(pRedCore);

            // Cristal da caixa brilhando intensamente em vermelho e piscando
            HBRUSH rBr = CreateSolidBrush(redCore);
            SelectObject(hdc, rBr);
            SelectObject(hdc, GetStockObject(NULL_PEN));
            Ellipse(hdc, box_emitter_x - 10, box_emitter_y - 6, box_emitter_x + 10, box_emitter_y + 6);
            DeleteObject(rBr);

            // Anéis de alarme vermelho saindo da caixa
            int r_alarm = 10 + (g_ctx.capture_timer % 6) * 4;
            HPEN pAlarm = CreatePen(PS_SOLID, 2, RGB(255, 40, 40));
            SelectObject(hdc, pAlarm);
            SelectObject(hdc, GetStockObject(NULL_BRUSH));
            Ellipse(hdc, box_emitter_x - r_alarm, box_emitter_y - (r_alarm / 2),
                         box_emitter_x + r_alarm, box_emitter_y + (r_alarm / 2));
            DeleteObject(pAlarm);

            // Faíscas e descargas elétricas vermelhas ao longo do feixe
            for (int sp = 0; sp < 8; sp++) {
                float ft = (float)(rand() % 100) / 100.0f;
                if (ft <= p) {
                    int sx = box_emitter_x + (int)((cur_tip_x - box_emitter_x) * ft) + ((rand() % 16) - 8);
                    int sy = box_emitter_y + (int)((cur_tip_y - box_emitter_y) * ft) + ((rand() % 16) - 8);
                    HBRUSH sBr = CreateSolidBrush(RGB(255, 120, 100));
                    SelectObject(hdc, sBr);
                    SelectObject(hdc, GetStockObject(NULL_PEN));
                    Ellipse(hdc, sx - 3, sy - 3, sx + 3, sy + 3);
                    DeleteObject(sBr);
                }
            }
            break;
        }

        case CAP_PHASE_FAIL_SHATTER: {
            draw_contact_shadow(hdc, target_x, target_y + 16, 22, 7, 120);

            // Caixa aberta descarregada
            int box_size = 52;
            if (g_ctx.capture_sprites[1]) {
                draw_alpha_bitmap(hdc, target_x - (box_size / 2), target_y - (box_size / 2),
                                  box_size, box_size, g_ctx.capture_sprites[1],
                                  g_ctx.capture_w[1], g_ctx.capture_h[1]);
            }

            // Fumaça/faíscas fracas saindo da caixa
            for (int sm = 0; sm < 3; sm++) {
                int smx = emitter_x + (sm * 6 - 6);
                int smy = emitter_y - g_ctx.capture_timer - (sm * 4);
                HBRUSH smBr = CreateSolidBrush(RGB(90, 95, 105));
                SelectObject(hdc, smBr);
                SelectObject(hdc, GetStockObject(NULL_PEN));
                Ellipse(hdc, smx - 4, smy - 3, smx + 4, smy + 3);
                DeleteObject(smBr);
            }

            // Estilhaços do feixe voando em vermelho por toda a trajetória
            for (int i = 0; i < g_ctx.capture_shard_count; i++) {
                g_ctx.capture_shards[i].x += g_ctx.capture_shards[i].vx;
                g_ctx.capture_shards[i].y += g_ctx.capture_shards[i].vy;
                g_ctx.capture_shards[i].vy += 0.22f; // Gravidade
                g_ctx.capture_shards[i].vx *= 0.96f; // Atrito
                g_ctx.capture_shards[i].rot += g_ctx.capture_shards[i].vrot;

                float rad = g_ctx.capture_shards[i].rot * 0.01745329f;
                int sz = g_ctx.capture_shards[i].size;
                float cos_r = cosf(rad);
                float sin_r = sinf(rad);

                POINT pts[3];
                pts[0].x = (LONG)(g_ctx.capture_shards[i].x - sz * cos_r);
                pts[0].y = (LONG)(g_ctx.capture_shards[i].y - sz * sin_r);
                pts[1].x = (LONG)(g_ctx.capture_shards[i].x + (sz * 1.5f) * cos_r - (sz * 0.5f) * sin_r);
                pts[1].y = (LONG)(g_ctx.capture_shards[i].y + (sz * 1.5f) * sin_r + (sz * 0.5f) * cos_r);
                pts[2].x = (LONG)(g_ctx.capture_shards[i].x - (sz * 0.5f) * sin_r);
                pts[2].y = (LONG)(g_ctx.capture_shards[i].y + (sz * 0.5f) * cos_r);

                COLORREF shCol = (i % 3 == 0) ? RGB(255, 60, 70) :
                                 (i % 3 == 1) ? RGB(255, 130, 40) : RGB(220, 20, 40);
                HBRUSH shBr = CreateSolidBrush(shCol);
                HPEN shPen = CreatePen(PS_SOLID, 1, RGB(255, 230, 200));
                SelectObject(hdc, shBr);
                SelectObject(hdc, shPen);
                Polygon(hdc, pts, 3);
                DeleteObject(shBr);
                DeleteObject(shPen);

                // Rastro de faísca
                if (i % 2 == 0) {
                    HBRUSH trBr = CreateSolidBrush(RGB(255, 100, 50));
                    SelectObject(hdc, trBr);
                    SelectObject(hdc, GetStockObject(NULL_PEN));
                    int tx = (int)(g_ctx.capture_shards[i].x - g_ctx.capture_shards[i].vx);
                    int ty = (int)(g_ctx.capture_shards[i].y - g_ctx.capture_shards[i].vy);
                    Ellipse(hdc, tx - 2, ty - 2, tx + 2, ty + 2);
                    DeleteObject(trBr);
                }
            }

            // O Pokémon adversário volta para a batalha na sua posição original!
            if (g_ctx.capture_timer < 14) {
                // Silhueta vermelha envolta em energia de reconstituição
                if (g_ctx.enemy_silhouette_red) {
                    draw_alpha_bitmap_with_opacity(hdc, enemy_x, enemy_y, enemy_w, enemy_h,
                                                   g_ctx.enemy_silhouette_red, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h, 235);
                }
                // Arcos elétricos vermelhos estalando em volta do corpo
                for (int arc = 0; arc < 4; arc++) {
                    int ax1 = enemy_x + (rand() % enemy_w);
                    int ay1 = enemy_y + (rand() % enemy_h);
                    int ax2 = ax1 + ((rand() % 30) - 15);
                    int ay2 = ay1 + ((rand() % 30) - 15);
                    HPEN pArc = CreatePen(PS_SOLID, 2, RGB(255, 120, 100));
                    SelectObject(hdc, pArc);
                    MoveToEx(hdc, ax1, ay1, NULL);
                    LineTo(hdc, ax2, ay2);
                    DeleteObject(pArc);
                }
            } else if (g_ctx.capture_timer < 23) {
                // Transição: sprite normal com silhueta vermelha desvanecendo (efeito flash)
                if (g_ctx.enemy_sprite) {
                    draw_alpha_bitmap(hdc, enemy_x, enemy_y, enemy_w, enemy_h,
                                      g_ctx.enemy_sprite, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h);
                }
                int fade_red = (23 - g_ctx.capture_timer) * 25;
                if (g_ctx.enemy_silhouette_red && fade_red > 0) {
                    draw_alpha_bitmap_with_opacity(hdc, enemy_x, enemy_y, enemy_w, enemy_h,
                                                   g_ctx.enemy_silhouette_red, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h, fade_red);
                }
            } else {
                // Totalmente recomposto e pronto na arena
                if (g_ctx.enemy_sprite) {
                    draw_alpha_bitmap(hdc, enemy_x, enemy_y, enemy_w, enemy_h,
                                      g_ctx.enemy_sprite, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h);
                }
            }
            break;
        }

        default:
            break;
    }
}

// Inicia a sequência de animação de captura com a cápsula futurista
static void start_capture_sequence(void) {
    g_ctx.capture_active = 1;
    g_ctx.capture_phase = CAP_PHASE_THROW;
    g_ctx.capture_timer = 0;
    g_ctx.capture_wobble_count = 0;
    g_ctx.capture_enemy_hidden = 0;
    g_ctx.capture_shard_count = 0;

    // Regra oficial de captura: (HP_atual * 4) < HP_max
    g_ctx.capture_will_succeed = can_capture_wild(&g_ctx.enemy);

    // Reação se a captura falhar:
    // 0: Irritado (50%) -> contra-ataca furiosamente
    // 1: Com Medo (25%) -> foge da batalha e encerra
    // 2: Normal / Determinado (25%) -> assume postura de guarda
    int r = rand() % 100;
    if (r < 50) {
        g_ctx.capture_fail_reaction = 0;
    } else if (r < 75) {
        g_ctx.capture_fail_reaction = 1;
    } else {
        g_ctx.capture_fail_reaction = 2;
    }

    // Gera silhuetas pré-renderizadas de alta performance
    if (g_ctx.enemy_silhouette_black) { DeleteObject(g_ctx.enemy_silhouette_black); g_ctx.enemy_silhouette_black = NULL; }
    if (g_ctx.enemy_silhouette_cyan)  { DeleteObject(g_ctx.enemy_silhouette_cyan);  g_ctx.enemy_silhouette_cyan = NULL; }
    if (g_ctx.enemy_silhouette_red)   { DeleteObject(g_ctx.enemy_silhouette_red);   g_ctx.enemy_silhouette_red = NULL; }

    if (g_ctx.enemy_sprite) {
        HDC hdcWin = GetDC(g_hwnd);
        g_ctx.enemy_silhouette_black = create_tinted_silhouette_hbitmap(hdcWin, g_ctx.enemy_sprite,
                                                                        g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h,
                                                                        RGB(0, 0, 0));
        g_ctx.enemy_silhouette_cyan  = create_tinted_silhouette_hbitmap(hdcWin, g_ctx.enemy_sprite,
                                                                        g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h,
                                                                        RGB(70, 220, 255));
        g_ctx.enemy_silhouette_red   = create_tinted_silhouette_hbitmap(hdcWin, g_ctx.enemy_sprite,
                                                                        g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h,
                                                                        RGB(255, 30, 40));
        ReleaseDC(g_hwnd, hdcWin);
    }

    g_ctx.state = GUI_STATE_MAIN_MENU;
}

// Atualização de frames da animação de captura
static void update_capture_animation(void) {
    if (!g_ctx.capture_active) return;

    g_ctx.capture_timer++;

    switch (g_ctx.capture_phase) {
        case CAP_PHASE_THROW:
            if (g_ctx.capture_timer >= 24) {
                g_ctx.capture_phase = CAP_PHASE_BEAM_EXTEND;
                g_ctx.capture_timer = 0;
            }
            break;

        case CAP_PHASE_BEAM_EXTEND:
            if (g_ctx.capture_timer >= 18) {
                g_ctx.capture_phase = CAP_PHASE_SILHOUETTE_DISSOLVE;
                g_ctx.capture_timer = 0;
            }
            break;

        case CAP_PHASE_SILHOUETTE_DISSOLVE:
            if (g_ctx.capture_timer >= 34) {
                g_ctx.capture_enemy_hidden = 1;
                g_ctx.capture_phase = CAP_PHASE_BEAM_RETRACT;
                g_ctx.capture_timer = 0;
            }
            break;

        case CAP_PHASE_BEAM_RETRACT:
            if (g_ctx.capture_timer >= 18) {
                g_ctx.capture_phase = CAP_PHASE_CLOSE;
                g_ctx.capture_timer = 0;
            }
            break;

        case CAP_PHASE_CLOSE:
            if (g_ctx.capture_timer >= 14) {
                g_ctx.capture_phase = CAP_PHASE_WOBBLE;
                g_ctx.capture_timer = 0;
                g_ctx.capture_wobble_count = 0;
            }
            break;

        case CAP_PHASE_WOBBLE: {
            int cycle = g_ctx.capture_timer / 24;
            int max_wobbles = g_ctx.capture_will_succeed ? 3 : 2;
            if (cycle >= max_wobbles) {
                if (g_ctx.capture_will_succeed) {
                    g_ctx.capture_phase = CAP_PHASE_SUCCESS;
                    g_ctx.capture_timer = 0;
                } else {
                    g_ctx.capture_phase = CAP_PHASE_FAIL_RED_BEAM;
                    g_ctx.capture_timer = 0;
                }
            }
            break;
        }

        case CAP_PHASE_SUCCESS:
            if (g_ctx.capture_timer >= 38) {
                g_ctx.capture_active = 0;
                g_ctx.capture_phase = CAP_PHASE_NONE;
                g_ctx.capture_enemy_hidden = 1;

                int added = 0;
                if (g_ctx.player_state.team_count < MAX_TEAM) {
                    int new_idx = g_ctx.player_state.team_count++;
                    g_ctx.player_state.team[new_idx] = g_ctx.enemy;
                    g_ctx.care_stats[new_idx].hunger = 65;
                    g_ctx.care_stats[new_idx].hygiene = 65;
                    g_ctx.care_stats[new_idx].affection = 65;
                    added = 1;
                }

                g_ctx.captured = 1;
                g_ctx.message_count = 0;
                g_ctx.current_message_idx = 0;
                char buf[128];
                snprintf(buf, sizeof(buf), "PARABENS!\nVoce capturou o %s!", g_ctx.enemy.name);
                enqueue_message(buf, 0, 0, 0);
                if (added) {
                    snprintf(buf, sizeof(buf), "%s foi adicionado\na sua equipe!", g_ctx.enemy.name);
                    enqueue_message(buf, 0, 0, 0);
                } else {
                    enqueue_message("Sua equipe esta cheia (6/6)!\nEnviado para o PC do Lab!", 0, 0, 0);
                }

                g_ctx.state = GUI_STATE_MESSAGE;
                if (g_ctx.message_count > 0) apply_message_effects(&g_ctx.messages[0]);
            }
            break;

        case CAP_PHASE_FAIL_RED_BEAM:
            if (g_ctx.capture_timer >= 22) {
                g_ctx.capture_phase = CAP_PHASE_FAIL_SHATTER;
                g_ctx.capture_timer = 0;

                int origin_x = 440;
                int origin_y = 270 - 12;
                int enemy_x = 510, enemy_y = 22;
                if (g_ctx.bg_type == BG_FIELD)       { enemy_x = 444; enemy_y = 63; }
                else if (g_ctx.bg_type == BG_FOREST) { enemy_x = 468; enemy_y = 60; }
                else if (g_ctx.bg_type == BG_GYM)    { enemy_x = 495; enemy_y = 12; }
                int enemy_cx = enemy_x + 90;
                int enemy_cy = enemy_y + 90;

                g_ctx.capture_shard_count = 32;
                float dx = (float)(enemy_cx - origin_x);
                float dy = (float)(enemy_cy - origin_y);
                float len = sqrtf(dx * dx + dy * dy);
                if (len < 1.0f) len = 1.0f;
                float nx = -dy / len;
                float ny = dx / len;

                for (int i = 0; i < 32; i++) {
                    float t = (float)i / 31.0f;
                    g_ctx.capture_shards[i].x = origin_x + dx * t;
                    g_ctx.capture_shards[i].y = origin_y + dy * t;
                    float side = (i % 2 == 0) ? 1.0f : -1.0f;
                    float spd = 3.5f + (float)(rand() % 40) / 7.0f;
                    g_ctx.capture_shards[i].vx = nx * side * spd + ((rand() % 20) - 10) * 0.2f;
                    g_ctx.capture_shards[i].vy = ny * side * spd + ((rand() % 20) - 10) * 0.2f - 1.2f;
                    g_ctx.capture_shards[i].rot = (float)(rand() % 360);
                    g_ctx.capture_shards[i].vrot = ((float)(rand() % 30) - 15.0f) * 0.15f;
                    g_ctx.capture_shards[i].size = 4 + (rand() % 6);
                    g_ctx.capture_shards[i].shape = rand() % 3;
                }
            }
            break;

        case CAP_PHASE_FAIL_SHATTER:
            if (g_ctx.capture_timer >= 32) {
                g_ctx.capture_active = 0;
                g_ctx.capture_phase = CAP_PHASE_NONE;
                g_ctx.capture_enemy_hidden = 0;

                g_ctx.message_count = 0;
                g_ctx.current_message_idx = 0;
                char buf[128];
                snprintf(buf, sizeof(buf), "A capsula sobrecarregou!\nO feixe quebrou em estilhacos!");
                enqueue_message(buf, 0, 0, 0);

                if (g_ctx.capture_fail_reaction == 0) {
                    snprintf(buf, sizeof(buf), "%s ficou irritado\ne contra-atacou furiosamente!", g_ctx.enemy.name);
                    enqueue_message(buf, 0, 0, 0);
                    process_enemy_turn();
                } else if (g_ctx.capture_fail_reaction == 1) {
                    snprintf(buf, sizeof(buf), "%s ficou assustado\ne fugiu da batalha!", g_ctx.enemy.name);
                    enqueue_message(buf, 0, 0, 0);
                    g_ctx.fled = 1;
                } else {
                    snprintf(buf, sizeof(buf), "%s assumiu postura\ndefensiva de combate!", g_ctx.enemy.name);
                    enqueue_message(buf, 0, 0, 0);
                }

                g_ctx.state = GUI_STATE_MESSAGE;
                if (g_ctx.message_count > 0) apply_message_effects(&g_ctx.messages[0]);
            }
            break;

        default:
            break;
    }
}

// Execução unificada de ações da batalha (acionadas tanto por Botões GBA quanto por Clique)
static void execute_battle_menu_action(void) {
    play_sfx(SFX_CLICK);
    if (g_ctx.battle_menu_cursor == 0) {
        g_ctx.state = GUI_STATE_MOVE_SELECT;
        g_ctx.hovered_move_idx = 0;
    } else if (g_ctx.battle_menu_cursor == 1) {
        g_ctx.state = GUI_STATE_BAG_MENU;
        g_ctx.hovered_bag_idx = 0;
    } else if (g_ctx.battle_menu_cursor == 2) {
        g_ctx.state = GUI_STATE_TEAM_MENU;
        g_ctx.hovered_team_idx = 0;
    } else if (g_ctx.battle_menu_cursor == 3) {
        if (g_ctx.is_wild) {
            g_ctx.fled = 1;
            g_ctx.message_count = 0;
            g_ctx.current_message_idx = 0;
            enqueue_message("Voce fugiu em seguranca\nda batalha!", 0, 0, 0);
            g_ctx.state = GUI_STATE_MESSAGE;
            apply_message_effects(&g_ctx.messages[0]);
        } else {
            g_ctx.message_count = 0;
            g_ctx.current_message_idx = 0;
            enqueue_message("Nao e possivel fugir\nde um duelo de treinador!", 0, 0, 0);
            g_ctx.state = GUI_STATE_MESSAGE;
            apply_message_effects(&g_ctx.messages[0]);
        }
    }
}

static void execute_battle_move_action(int idx) {
    if (idx == 4) {
        play_sfx(SFX_CLICK);
        g_ctx.state = GUI_STATE_MAIN_MENU;
    } else if (idx >= 0 && idx < g_ctx.player.num_moves) {
        Move* m = &g_ctx.player.moves[idx];
        if (can_use_move(m, g_ctx.player.level)) {
            play_sfx(SFX_CLICK);
            process_turn(idx);
        }
    }
}

static void execute_battle_bag_action(int idx) {
    play_sfx(SFX_CLICK);
    if (idx == 3) {
        g_ctx.state = GUI_STATE_MAIN_MENU;
        return;
    }
    if (idx == ITEM_POKEBOLA) {
        Item* itm = &g_ctx.player_state.bag[ITEM_POKEBOLA];
        if (itm->count <= 0) {
            g_ctx.message_count = 0;
            g_ctx.current_message_idx = 0;
            enqueue_message("Voce nao possui mais\nCapsulas AOC na bolsa!", 0, 0, 0);
            g_ctx.state = GUI_STATE_MESSAGE;
            apply_message_effects(&g_ctx.messages[0]);
        } else if (!g_ctx.is_wild) {
            g_ctx.message_count = 0;
            g_ctx.current_message_idx = 0;
            enqueue_message("O treinador bloqueou\na sua Capsula AOC!", 0, 0, 0);
            enqueue_message("Nao seja um ladrao!\nNao roube Lolomons!", 0, 0, 0);
            g_ctx.state = GUI_STATE_MESSAGE;
            apply_message_effects(&g_ctx.messages[0]);
        } else {
            itm->count--;
            start_capture_sequence();
        }
    } else if (idx == ITEM_POCAO) {
        Item* itm = &g_ctx.player_state.bag[ITEM_POCAO];
        if (itm->count <= 0) {
            g_ctx.message_count = 0;
            g_ctx.current_message_idx = 0;
            enqueue_message("Voce nao possui mais\nPocoes na bolsa!", 0, 0, 0);
            g_ctx.state = GUI_STATE_MESSAGE;
            apply_message_effects(&g_ctx.messages[0]);
        } else if (g_ctx.player.current_hp >= g_ctx.player.max_hp) {
            g_ctx.message_count = 0;
            g_ctx.current_message_idx = 0;
            enqueue_message("O HP do seu Lolomon\nja esta cheio!", 0, 0, 0);
            g_ctx.state = GUI_STATE_MESSAGE;
            apply_message_effects(&g_ctx.messages[0]);
        } else {
            itm->count--;
            int healed = use_potion(&g_ctx.player);
            g_ctx.player_display_hp = (float)g_ctx.player.current_hp;
            g_ctx.message_count = 0;
            g_ctx.current_message_idx = 0;
            char msg_buf[128];
            snprintf(msg_buf, sizeof(msg_buf), "Usou Pocao! Recuperou\n%d de HP!", healed);
            enqueue_message(msg_buf, 0, 0, 0);
            process_enemy_turn();
            g_ctx.state = GUI_STATE_MESSAGE;
            if (g_ctx.message_count > 0) apply_message_effects(&g_ctx.messages[0]);
        }
    } else if (idx == ITEM_REVIVE) {
        Item* itm = &g_ctx.player_state.bag[ITEM_REVIVE];
        if (itm->count <= 0) {
            g_ctx.message_count = 0;
            g_ctx.current_message_idx = 0;
            enqueue_message("Voce nao possui\nRevives na bolsa!", 0, 0, 0);
            g_ctx.state = GUI_STATE_MESSAGE;
            apply_message_effects(&g_ctx.messages[0]);
        } else {
            int fainted_idx = -1;
            for (int k = 0; k < g_ctx.player_state.team_count; k++) {
                if (is_fainted(&g_ctx.player_state.team[k])) {
                    fainted_idx = k;
                    break;
                }
            }
            if (fainted_idx < 0) {
                g_ctx.message_count = 0;
                g_ctx.current_message_idx = 0;
                enqueue_message("Nenhum Lolomon da equipe\nesta desmaiado!", 0, 0, 0);
                g_ctx.state = GUI_STATE_MESSAGE;
                apply_message_effects(&g_ctx.messages[0]);
            } else {
                itm->count--;
                use_revive(&g_ctx.player_state.team[fainted_idx]);
                g_ctx.message_count = 0;
                g_ctx.current_message_idx = 0;
                char msg_buf[128];
                snprintf(msg_buf, sizeof(msg_buf), "%s reviveu com\nmetade do HP!", g_ctx.player_state.team[fainted_idx].name);
                enqueue_message(msg_buf, 0, 0, 0);
                process_enemy_turn();
                g_ctx.state = GUI_STATE_MESSAGE;
                if (g_ctx.message_count > 0) apply_message_effects(&g_ctx.messages[0]);
            }
        }
    }
}

static void finish_battle_and_exit(void) {
    g_ctx.player_state.team[g_ctx.player_state.active_idx] = g_ctx.player;
    int all_dead = 1;
    for (int k = 0; k < g_ctx.player_state.team_count; k++) {
        if (!is_fainted(&g_ctx.player_state.team[k])) {
            all_dead = 0;
            break;
        }
    }
    g_ctx.app_mode = APP_MODE_OVERWORLD;
    // Decaimento leve dos medidores de cuidado apos batalha (nunca pune nem zera abaixo de 15)
    for (int ci = 0; ci < g_ctx.player_state.team_count && ci < MAX_TEAM; ci++) {
        g_ctx.care_stats[ci].hunger -= 4;
        if (g_ctx.care_stats[ci].hunger < 15) g_ctx.care_stats[ci].hunger = 15;
        g_ctx.care_stats[ci].hygiene -= 3;
        if (g_ctx.care_stats[ci].hygiene < 15) g_ctx.care_stats[ci].hygiene = 15;
        g_ctx.care_stats[ci].affection -= 2;
        if (g_ctx.care_stats[ci].affection < 15) g_ctx.care_stats[ci].affection = 15;
    }
    if (all_dead) {
        heal_player_team(&g_ctx.player_state);
        g_ctx.player_state.active_idx = 0;
        if (g_ctx.player_state.team_count > 0) {
            g_ctx.player = g_ctx.player_state.team[0];
        }
        g_ctx.current_map = MAP_QUARTO;
        g_ctx.player_tx = 15;
        g_ctx.player_ty = 7;
        g_ctx.player_dir = DIR_LEFT;
        g_ctx.stair_exit_steps_left = 0;
        g_ctx.overworld_fade_in_alpha = 220;
        snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                 "Que susto! Seus Lolomons desmaiaram, mas eu te trouxe para descansar no seu quarto e restaurei 100%% de HP e PP!");
        g_ctx.ovw_dialog_queue_count = 1;
        g_ctx.ovw_dialog_queue_idx = 0;
        g_ctx.ovw_dialog_speaker[0] = 3;
        g_ctx.ovw_dialog_on_complete = 0;
        g_ctx.ovw_sub = OVW_SUB_DIALOG;
    } else if (g_ctx.captured || is_fainted(&g_ctx.enemy)) {
        if (g_ctx.active_battle_tag == 7) {
            if (g_ctx.captured) {
                g_ctx.giralolo_done = 1;
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "INCRIVEL! O lendario mestre Giralolo reconheceu sua forca e se juntou a sua equipe!");
            } else {
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "Giralolo dissipou sua ilusao na nevoa da caverna! Volte quando quiser tentar captura-lo novamente.");
            }
            g_ctx.ovw_dialog_queue_count = 0;
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (g_ctx.active_battle_tag == 2) {
            g_ctx.fixed_bosque_done = 1;
            g_ctx.player_state.credits += 60;
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "TREINADOR DO CAMPO: Bela batalha! Tome +60 Creditos pela vitoria! Siga para o NORTE rumo a Cidade Principal!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (g_ctx.active_battle_tag == 3) {
            g_ctx.gym_trainer1_done = 1;
            g_ctx.player_state.credits += 80;
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "DISCIPULO 1: Voce e muito forte! Receba +80 Creditos pela vitoria!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (g_ctx.active_battle_tag == 4) {
            g_ctx.gym_trainer2_done = 1;
            g_ctx.player_state.credits += 80;
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "DISCIPULO 2: Impressionante! +80 Creditos! O Lider aguarda no altar ao norte!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (g_ctx.active_battle_tag == 5) {
            g_ctx.gym_leader_defeated = 1;
            g_ctx.has_earth_badge = 1;
            g_ctx.player_state.credits += 250;
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "LIDER DO GINASIO: Incrivel! Voce venceu Rocky e Richterino! Receba a INSIGNIA DA TERRA e +250 Creditos!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (g_ctx.active_battle_tag == 6) {
            g_ctx.player_state.credits += 60;
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "MENTOR DA CIDADE: Otimo treino! Tome +60 Creditos para comprar itens na Lolostore!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else {
            g_ctx.ovw_sub = OVW_SUB_NONE;
        }
    } else {
        g_ctx.ovw_sub = OVW_SUB_NONE;
    }
    g_ctx.active_battle_tag = 0;
    sync_player_screen_pos();
}

// Renderiza toda a cena da batalha
static void render_scene(HDC hdc) {
    // 1. Fundo do Cenário
    if (g_ctx.bg_bitmap) {
        HDC hdcMemBg = CreateCompatibleDC(hdc);
        HGDIOBJ oldBmpBg = SelectObject(hdcMemBg, g_ctx.bg_bitmap);
        SetStretchBltMode(hdc, COLORONCOLOR);
        StretchBlt(hdc, 0, 0, WINDOW_WIDTH, 420, hdcMemBg, 0, 0, g_ctx.bg_w, g_ctx.bg_h, SRCCOPY);
        SelectObject(hdcMemBg, oldBmpBg);
        DeleteDC(hdcMemBg);
    } else {
        RECT skyRect = { 0, 0, WINDOW_WIDTH, 420 };
        HBRUSH skyBrush = CreateSolidBrush(RGB(175, 215, 245));
        FillRect(hdc, &skyRect, skyBrush);
        DeleteObject(skyBrush);
    }

    // 2. Coordenadas das plataformas
    int enemy_x = 510;
    int enemy_y = 22;
    int enemy_w = 180;
    int enemy_h = 180;
    int enemy_shadow_x = 600;
    int enemy_shadow_y = 190;
    int enemy_shadow_rx = 60;
    int enemy_shadow_ry = 14;

    int player_x = 130;
    int player_y = 160;
    int player_w = 210;
    int player_h = 210;
    int player_shadow_x = 235;
    int player_shadow_y = 360;
    int player_shadow_rx = 75;
    int player_shadow_ry = 18;

    if (g_ctx.bg_type == BG_FIELD) {
        enemy_x = 444;
        enemy_y = 63;
        enemy_shadow_x = 534;
        enemy_shadow_y = 227;

        player_x = 158;
        player_y = 152;
        player_shadow_x = 263;
        player_shadow_y = 345;
    } else if (g_ctx.bg_type == BG_FOREST) {
        enemy_x = 468;
        enemy_y = 60;
        enemy_shadow_x = 558;
        enemy_shadow_y = 225;

        player_x = 180;
        player_y = 152;
        player_shadow_x = 285;
        player_shadow_y = 345;
    } else if (g_ctx.bg_type == BG_GYM) {
        enemy_x = 495;
        enemy_y = 12;
        enemy_shadow_x = 585;
        enemy_shadow_y = 172;
        enemy_shadow_rx = 62;
        enemy_shadow_ry = 15;

        player_x = 130;
        player_y = 150;
        player_shadow_x = 235;
        player_shadow_y = 350;
        player_shadow_rx = 75;
        player_shadow_ry = 18;
    }

    // Efeitos de impacto (Shake & Flicker)
    int enemy_shake_x = 0;
    int player_shake_x = 0;
    int enemy_visible = 1;
    int player_visible = 1;

    if (g_ctx.shake_timer > 0) {
        int offset = ((g_ctx.shake_timer % 4) < 2) ? 8 : -8;
        if (g_ctx.shake_target == 1) {
            enemy_shake_x = offset;
            enemy_visible = ((g_ctx.shake_timer % 4) != 0);
        } else if (g_ctx.shake_target == 2) {
            player_shake_x = offset;
            player_visible = ((g_ctx.shake_timer % 4) != 0);
        }
    }

    // 3. Sombras de contato
    if (!is_fainted(&g_ctx.enemy)) {
        draw_contact_shadow(hdc, enemy_shadow_x + enemy_shake_x, enemy_shadow_y, 
                            enemy_shadow_rx, enemy_shadow_ry, 120);
    }
    if (!is_fainted(&g_ctx.player)) {
        draw_contact_shadow(hdc, player_shadow_x + player_shake_x, player_shadow_y, 
                            player_shadow_rx, player_shadow_ry, 130);
    }

    // 4. Sprites
    if (enemy_visible && !is_fainted(&g_ctx.enemy) && !g_ctx.capture_enemy_hidden) {
        if (!g_ctx.capture_active || 
            (g_ctx.capture_phase != CAP_PHASE_SILHOUETTE_DISSOLVE && 
             g_ctx.capture_phase != CAP_PHASE_FAIL_SHATTER)) {
            draw_alpha_bitmap(hdc, enemy_x + enemy_shake_x, enemy_y, enemy_w, enemy_h, 
                              g_ctx.enemy_sprite, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h);
        }
    }

    if (player_visible && !is_fainted(&g_ctx.player)) {
        draw_alpha_bitmap(hdc, player_x + player_shake_x, player_y, player_w, player_h, 
                          g_ctx.player_sprite, g_ctx.player_sprite_w, g_ctx.player_sprite_h);
    }

    // 5. Animações de golpe ativas
    render_attack_effect(hdc);
    if (g_ctx.capture_active) {
        render_capture_effect(hdc);
    }

    // 6. Caixas de Status (HUD)
    draw_status_hud(hdc, &g_ctx.enemy, g_ctx.enemy_display_hp, 35, 30, 0);
    draw_status_hud(hdc, &g_ctx.player, g_ctx.player_display_hp, 470, 318, 1);

    // 7. HUD Inferior (y = 420 a 600)
    int bar_y = 420;
    int bar_h = 180;

    if (g_ctx.ui_bar_bitmap) {
        HDC hdcMemBar = CreateCompatibleDC(hdc);
        HGDIOBJ oldBmpBar = SelectObject(hdcMemBar, g_ctx.ui_bar_bitmap);
        SetStretchBltMode(hdc, COLORONCOLOR);
        StretchBlt(hdc, 0, bar_y, WINDOW_WIDTH, bar_h, hdcMemBar, 0, 0, g_ctx.ui_bar_w, g_ctx.ui_bar_h, SRCCOPY);
        SelectObject(hdcMemBar, oldBmpBar);
        DeleteDC(hdcMemBar);
    } else {
        RECT r = { 0, bar_y, WINDOW_WIDTH, WINDOW_HEIGHT };
        HBRUSH b = CreateSolidBrush(RGB(30, 32, 40));
        FillRect(hdc, &r, b);
        DeleteObject(b);
    }

    // Coordenadas dos 4 botões oficiais
    int btn_lutar_x = 422, btn_lutar_y = 445, btn_lutar_w = 168, btn_lutar_h = 60;
    int btn_mochila_x = 605, btn_mochila_y = 445, btn_mochila_w = 164, btn_mochila_h = 60;
    int btn_poke_x = 422, btn_poke_y = 514, btn_poke_w = 168, btn_poke_h = 61;
    int btn_fugir_x = 605, btn_fugir_y = 514, btn_fugir_w = 164, btn_fugir_h = 61;

    // 8. Lógica e Renderização por Estado
    if (g_ctx.capture_active) {
        SetBkMode(hdc, TRANSPARENT);

        const char* cap_title = "CAPSULA DE CAPTURA";
        const char* cap_sub = "...";

        switch (g_ctx.capture_phase) {
            case CAP_PHASE_THROW:
                cap_sub = "Lancando capsula\nno centro da arena...";
                break;
            case CAP_PHASE_BEAM_EXTEND:
                cap_sub = "Disparando feixe de energia\nazul sobre o alvo!";
                break;
            case CAP_PHASE_SILHOUETTE_DISSOLVE:
                cap_sub = "Feixe azul cobre o Lolomon!\nDesfazendo materia...";
                break;
            case CAP_PHASE_BEAM_RETRACT:
                cap_sub = "Puxando energia do feixe\nde volta para a capsula!";
                break;
            case CAP_PHASE_CLOSE:
                cap_sub = "Capsula selada!\nIniciando confinamento...";
                break;
            case CAP_PHASE_WOBBLE: {
                int dots = (g_ctx.capture_timer / 8) % 4;
                if (dots == 0) cap_sub = "Sincronizando capsula\nVerificando integridade.";
                else if (dots == 1) cap_sub = "Sincronizando capsula\nVerificando integridade..";
                else if (dots == 2) cap_sub = "Sincronizando capsula\nVerificando integridade...";
                else cap_sub = "Sincronizando capsula\nVerificando integridade....";
                break;
            }
            case CAP_PHASE_SUCCESS:
                cap_title = "CAPTURADO!";
                cap_sub = "Dispositivo travado!\nLolomon contido com sucesso!";
                break;
            case CAP_PHASE_FAIL_RED_BEAM:
                cap_title = "ALERTA DE FALHA!";
                cap_sub = "Feixe e cristal vermelhos!\nSobrecarga critica iminente!";
                break;
            case CAP_PHASE_FAIL_SHATTER:
                cap_title = "FEIXE ESTILHACADO!";
                cap_sub = "O feixe quebrou em pedacos!\nO Lolomon se libertou!";
                break;
            default:
                break;
        }

        // Título estilizado dentro da caixa de diálogo
        RECT rTitleShadow = { 54, 468, 380, 498 };
        RECT rTitle       = { 53, 467, 379, 497 };

        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(200, 200, 190));
        DrawTextA(hdc, cap_title, -1, &rTitleShadow, DT_LEFT | DT_TOP | DT_SINGLELINE);

        COLORREF titleColor = (g_ctx.capture_phase == CAP_PHASE_FAIL_RED_BEAM || g_ctx.capture_phase == CAP_PHASE_FAIL_SHATTER) ? RGB(220, 30, 30) :
                              (g_ctx.capture_phase == CAP_PHASE_SUCCESS) ? RGB(25, 140, 60) : RGB(32, 32, 32);
        SetTextColor(hdc, titleColor);
        DrawTextA(hdc, cap_title, -1, &rTitle, DT_LEFT | DT_TOP | DT_SINGLELINE);

        // Subtítulo descritivo com quebra automática perfeitamente contido na caixa bege
        RECT rSubShadow = { 54, 503, 360, 559 };
        RECT rSub       = { 53, 502, 359, 558 };

        SelectObject(hdc, g_ctx.font_info);
        SetTextColor(hdc, RGB(210, 210, 200));
        DrawTextA(hdc, cap_sub, -1, &rSubShadow, DT_LEFT | DT_TOP | DT_WORDBREAK);

        COLORREF subColor = (g_ctx.capture_phase == CAP_PHASE_FAIL_RED_BEAM || g_ctx.capture_phase == CAP_PHASE_FAIL_SHATTER) ? RGB(190, 20, 20) :
                            (g_ctx.capture_phase == CAP_PHASE_SUCCESS) ? RGB(20, 120, 50) : RGB(40, 60, 90);
        SetTextColor(hdc, subColor);
        DrawTextA(hdc, cap_sub, -1, &rSub, DT_LEFT | DT_TOP | DT_WORDBREAK);

        // Indicador de pulso de captura posicionado com segurança dentro da caixa bege (canto inferior direito)
        if ((g_ctx.frame_count % 20) < 12) {
            COLORREF dotColor = (g_ctx.capture_phase == CAP_PHASE_FAIL_RED_BEAM || g_ctx.capture_phase == CAP_PHASE_FAIL_SHATTER) ? RGB(230, 40, 40) :
                                (g_ctx.capture_phase == CAP_PHASE_SUCCESS) ? RGB(40, 180, 80) : RGB(45, 180, 240);
            HBRUSH dotB = CreateSolidBrush(dotColor);
            SelectObject(hdc, dotB);
            SelectObject(hdc, GetStockObject(NULL_PEN));
            Ellipse(hdc, 362, 538, 374, 550);
            DeleteObject(dotB);
        }
    } else if (g_ctx.state == GUI_STATE_INTRO) {
        char p1[64], p2[64];
        snprintf(p1, sizeof(p1), "Um %s", g_ctx.enemy.name);
        snprintf(p2, sizeof(p2), g_ctx.is_wild ? "selvagem apareceu!" : "do treinador surgiu!");
        for (int i = 0; p1[i]; i++) {
            if (p1[i] >= 'a' && p1[i] <= 'z') p1[i] -= 32;
        }

        SelectObject(hdc, g_ctx.font_dialog);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(200, 200, 190));
        TextOutA(hdc, 56, 477, p1, (int)strlen(p1));
        TextOutA(hdc, 56, 511, p2, (int)strlen(p2));

        SetTextColor(hdc, RGB(32, 32, 32));
        TextOutA(hdc, 55, 476, p1, (int)strlen(p1));
        TextOutA(hdc, 55, 510, p2, (int)strlen(p2));

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(120, 120, 120));
        TextOutA(hdc, 55, 540, "[ Pressione A / Z / ESPACO ]", 28);

        if ((g_ctx.frame_count % 30) < 18) {
            POINT pts[3] = { { 350, 546 }, { 364, 546 }, { 357, 555 } };
            HBRUSH triBrush = CreateSolidBrush(RGB(220, 40, 40));
            SelectObject(hdc, triBrush);
            SelectObject(hdc, GetStockObject(NULL_PEN));
            Polygon(hdc, pts, 3);
            DeleteObject(triBrush);
        }

        if (g_ctx.mouse_clicked) {
            g_ctx.state = GUI_STATE_MAIN_MENU;
            g_ctx.battle_menu_cursor = 0;
        }
    } else if (g_ctx.state == GUI_STATE_MAIN_MENU) {
        char line1[64];
        char upper_pname[32];
        strncpy(upper_pname, g_ctx.player.name, sizeof(upper_pname) - 1);
        upper_pname[sizeof(upper_pname) - 1] = '\0';
        for (int i = 0; upper_pname[i]; i++) {
            if (upper_pname[i] >= 'a' && upper_pname[i] <= 'z') upper_pname[i] -= 32;
        }
        snprintf(line1, sizeof(line1), "O que %s", upper_pname);

        SelectObject(hdc, g_ctx.font_dialog);
        SetBkMode(hdc, TRANSPARENT);

        SetTextColor(hdc, RGB(200, 200, 190));
        TextOutA(hdc, 56, 481, line1, (int)strlen(line1));
        TextOutA(hdc, 56, 516, "vai fazer?", 10);

        SetTextColor(hdc, RGB(32, 32, 32));
        TextOutA(hdc, 55, 480, line1, (int)strlen(line1));
        TextOutA(hdc, 55, 515, "vai fazer?", 10);

        int h_lutar = (g_ctx.mouse_x >= btn_lutar_x && g_ctx.mouse_x <= btn_lutar_x + btn_lutar_w &&
                       g_ctx.mouse_y >= btn_lutar_y && g_ctx.mouse_y <= btn_lutar_y + btn_lutar_h);
        int h_mochila = (g_ctx.mouse_x >= btn_mochila_x && g_ctx.mouse_x <= btn_mochila_x + btn_mochila_w &&
                         g_ctx.mouse_y >= btn_mochila_y && g_ctx.mouse_y <= btn_mochila_y + btn_mochila_h);
        int h_poke = (g_ctx.mouse_x >= btn_poke_x && g_ctx.mouse_x <= btn_poke_x + btn_poke_w &&
                      g_ctx.mouse_y >= btn_poke_y && g_ctx.mouse_y <= btn_poke_y + btn_poke_h);
        int h_fugir = (g_ctx.mouse_x >= btn_fugir_x && g_ctx.mouse_x <= btn_fugir_x + btn_fugir_w &&
                       g_ctx.mouse_y >= btn_fugir_y && g_ctx.mouse_y <= btn_fugir_y + btn_fugir_h);

        if (g_ctx.mouse_active) {
            if (h_lutar)   g_ctx.battle_menu_cursor = 0;
            if (h_mochila) g_ctx.battle_menu_cursor = 1;
            if (h_poke)    g_ctx.battle_menu_cursor = 2;
            if (h_fugir)   g_ctx.battle_menu_cursor = 3;
        }

        if (g_ctx.battle_menu_cursor == 0) draw_hud_button_hover(hdc, btn_lutar_x, btn_lutar_y, btn_lutar_w, btn_lutar_h);
        if (g_ctx.battle_menu_cursor == 1) draw_hud_button_hover(hdc, btn_mochila_x, btn_mochila_y, btn_mochila_w, btn_mochila_h);
        if (g_ctx.battle_menu_cursor == 2) draw_hud_button_hover(hdc, btn_poke_x, btn_poke_y, btn_poke_w, btn_poke_h);
        if (g_ctx.battle_menu_cursor == 3) draw_hud_button_hover(hdc, btn_fugir_x, btn_fugir_y, btn_fugir_w, btn_fugir_h);

        if (g_ctx.mouse_clicked) {
            if (h_lutar)   { g_ctx.battle_menu_cursor = 0; execute_battle_menu_action(); g_ctx.mouse_clicked = 0; }
            else if (h_mochila) { g_ctx.battle_menu_cursor = 1; execute_battle_menu_action(); g_ctx.mouse_clicked = 0; }
            else if (h_poke)    { g_ctx.battle_menu_cursor = 2; execute_battle_menu_action(); g_ctx.mouse_clicked = 0; }
            else if (h_fugir)   { g_ctx.battle_menu_cursor = 3; execute_battle_menu_action(); g_ctx.mouse_clicked = 0; }
            else { g_ctx.mouse_clicked = 0; }
        }
    } else if (g_ctx.state == GUI_STATE_MOVE_SELECT) {
        // Grade 2x2 com os 4 golpes da criatura com caixas expandidas e seguras (172px de largura)
        int mv_x[4] = { 36, 216, 36, 216 };
        int mv_y[4] = { 454, 454, 514, 514 };
        int mv_w = 172;
        int mv_h = 50;

        for (int i = 0; i < g_ctx.player.num_moves; i++) {
            Move* m = &g_ctx.player.moves[i];
            int unlocked = is_move_unlocked(m, g_ctx.player.level);
            int usable = can_use_move(m, g_ctx.player.level);

            int hover = (g_ctx.mouse_x >= mv_x[i] && g_ctx.mouse_x <= mv_x[i] + mv_w &&
                         g_ctx.mouse_y >= mv_y[i] && g_ctx.mouse_y <= mv_y[i] + mv_h);

            if (hover && unlocked && g_ctx.mouse_active) {
                g_ctx.hovered_move_idx = i;
            }
            int is_active = (g_ctx.hovered_move_idx == i);

            COLORREF btn_bg = !unlocked ? RGB(215, 215, 215) : (is_active ? RGB(255, 255, 240) : RGB(244, 244, 236));
            HBRUSH mBg = CreateSolidBrush(btn_bg);
            HPEN mPen = CreatePen(PS_SOLID, is_active ? 3 : 2, !unlocked ? RGB(160, 160, 160) : (is_active ? RGB(220, 60, 40) : RGB(140, 140, 130)));
            SelectObject(hdc, mBg); SelectObject(hdc, mPen);
            RoundRect(hdc, mv_x[i], mv_y[i], mv_x[i] + mv_w, mv_y[i] + mv_h, 8, 8);
            DeleteObject(mBg); DeleteObject(mPen);

            SetBkMode(hdc, TRANSPARENT);

            // Ajusta a fonte dinamicamente para nomes longos como "Choque do Trovao" nunca vazarem da caixa
            HFONT name_font = (strlen(m->name) >= 14) ? g_ctx.font_info : g_ctx.font_move_name;

            if (!unlocked) {
                SelectObject(hdc, name_font);
                SetTextColor(hdc, RGB(120, 120, 120));
                RECT rLName = { mv_x[i] + 10, mv_y[i] + 6, mv_x[i] + mv_w - 6, mv_y[i] + 28 };
                DrawTextA(hdc, m->name, -1, &rLName, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

                SelectObject(hdc, g_ctx.font_small_pixel);
                SetTextColor(hdc, RGB(180, 50, 50));
                RECT rLock = { mv_x[i] + 10, mv_y[i] + 28, mv_x[i] + mv_w - 6, mv_y[i] + 46 };
                DrawTextA(hdc, "[BLOQUEADO-LV 7]", -1, &rLock, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
            } else {
                if (is_active) {
                    SelectObject(hdc, g_ctx.font_move_name);
                    SetTextColor(hdc, RGB(220, 40, 40));
                    RECT rArrow = { mv_x[i] + 4, mv_y[i] + 6, mv_x[i] + 16, mv_y[i] + 28 };
                    DrawTextA(hdc, ">", 1, &rArrow, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
                }

                SelectObject(hdc, name_font);
                SetTextColor(hdc, usable ? RGB(32, 32, 32) : RGB(140, 140, 140));
                RECT rName = { mv_x[i] + (is_active ? 16 : 10), mv_y[i] + 6, mv_x[i] + mv_w - 6, mv_y[i] + 28 };
                DrawTextA(hdc, m->name, -1, &rName, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

                char pp_str[24];
                if (m->infinite_pp) {
                    snprintf(pp_str, sizeof(pp_str), "PP INFINITO");
                } else {
                    snprintf(pp_str, sizeof(pp_str), "PP %d/%d", m->current_pp, m->max_pp);
                }

                SelectObject(hdc, g_ctx.font_small_pixel);
                SetTextColor(hdc, m->infinite_pp ? RGB(30, 130, 60) : RGB(90, 95, 105));
                RECT rPP = { mv_x[i] + (is_active ? 16 : 10), mv_y[i] + 28, mv_x[i] + mv_w - 6, mv_y[i] + 46 };
                DrawTextA(hdc, pp_str, -1, &rPP, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

                if (hover && g_ctx.mouse_clicked) {
                    execute_battle_move_action(i);
                    g_ctx.mouse_clicked = 0;
                }
            }
        }

        // Painel Direito: Exibição detalhada de Tipo, Poder e Descrição
        int panel_x = 408;
        int panel_y = 432;
        int panel_w = 376;
        int panel_h = 152;

        HBRUSH pBg = CreateSolidBrush(RGB(24, 34, 52));
        HPEN pPen = CreatePen(PS_SOLID, 2, RGB(224, 144, 40));
        SelectObject(hdc, pBg); SelectObject(hdc, pPen);
        RoundRect(hdc, panel_x, panel_y, panel_x + panel_w, panel_y + panel_h, 10, 10);
        DeleteObject(pBg); DeleteObject(pPen);

        if (g_ctx.hovered_move_idx >= 0 && g_ctx.hovered_move_idx < g_ctx.player.num_moves) {
            Move* sel = &g_ctx.player.moves[g_ctx.hovered_move_idx];

            unsigned long type_hex = get_type_color(sel->type);
            COLORREF t_col = RGB((type_hex >> 16) & 0xFF, (type_hex >> 8) & 0xFF, type_hex & 0xFF);

            HBRUSH tBg = CreateSolidBrush(t_col);
            HPEN tPen = CreatePen(PS_SOLID, 1, RGB(255, 255, 255));
            SelectObject(hdc, tBg); SelectObject(hdc, tPen);
            RoundRect(hdc, panel_x + 18, panel_y + 14, panel_x + 130, panel_y + 38, 6, 6);
            DeleteObject(tBg); DeleteObject(tPen);

            SelectObject(hdc, g_ctx.font_info);
            SetBkMode(hdc, TRANSPARENT);
            SetTextColor(hdc, RGB(255, 255, 255));
            RECT rT = { panel_x + 18, panel_y + 14, panel_x + 130, panel_y + 38 };
            DrawTextA(hdc, get_type_name(sel->type), -1, &rT, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            char info_pp[32], info_pow[48];
            if (sel->infinite_pp) {
                snprintf(info_pp, sizeof(info_pp), "PP: INF");
            } else {
                snprintf(info_pp, sizeof(info_pp), "PP: %d/%d", sel->current_pp, sel->max_pp);
            }

            if (sel->power > 0) {
                snprintf(info_pow, sizeof(info_pow), "PODER: %d", sel->power);
            } else {
                snprintf(info_pow, sizeof(info_pow), "STATUS / AGI");
            }

            SelectObject(hdc, g_ctx.font_info);
            SetTextColor(hdc, RGB(255, 230, 80));
            RECT rPPInfo = { panel_x + 138, panel_y + 14, panel_x + 242, panel_y + 38 };
            DrawTextA(hdc, info_pp, -1, &rPPInfo, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
            SetTextColor(hdc, RGB(230, 235, 245));
            RECT rPowInfo = { panel_x + 236, panel_y + 14, panel_x + panel_w - 16, panel_y + 38 };
            DrawTextA(hdc, info_pow, -1, &rPowInfo, DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(180, 200, 220));
            RECT rDesc = { panel_x + 20, panel_y + 48, panel_x + panel_w - 20, panel_y + 92 };
            DrawTextA(hdc, sel->description, -1, &rDesc, DT_WORDBREAK | DT_LEFT);
        }

        // Botão [ VOLTAR ]
        int back_x = panel_x + 98, back_y = panel_y + 102, back_w = 180, back_h = 38;
        int h_back = (g_ctx.mouse_x >= back_x && g_ctx.mouse_x <= back_x + back_w &&
                      g_ctx.mouse_y >= back_y && g_ctx.mouse_y <= back_y + back_h);
        if (h_back && g_ctx.mouse_active) g_ctx.hovered_move_idx = 4;
        int is_back = (g_ctx.hovered_move_idx == 4);

        HBRUSH bBg = CreateSolidBrush(is_back ? RGB(70, 85, 110) : RGB(48, 60, 82));
        HPEN bPen = CreatePen(PS_SOLID, is_back ? 3 : 2, is_back ? RGB(255, 240, 120) : RGB(100, 115, 135));
        SelectObject(hdc, bBg); SelectObject(hdc, bPen);
        RoundRect(hdc, back_x, back_y, back_x + back_w, back_y + back_h, 8, 8);
        DeleteObject(bBg); DeleteObject(bPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rB = { back_x, back_y, back_x + back_w, back_y + back_h };
        DrawTextA(hdc, is_back ? "> VOLTAR [B] <" : "VOLTAR [B]", -1, &rB, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (h_back && g_ctx.mouse_clicked) {
            execute_battle_move_action(4);
            g_ctx.mouse_clicked = 0;
        }
    } else if (g_ctx.state == GUI_STATE_BAG_MENU) {
        // Menu de Itens (itens.csv): Pokébola, Poção, Revive
        int itm_y[3] = { 446, 488, 530 };
        int itm_x = 44;
        int itm_w = 328;
        int itm_h = 36;

        for (int i = 0; i < ITEM_TOTAL_TYPES; i++) {
            Item* itm = &g_ctx.player_state.bag[i];
            int mouse_hover = (g_ctx.mouse_x >= itm_x && g_ctx.mouse_x <= itm_x + itm_w &&
                               g_ctx.mouse_y >= itm_y[i] && g_ctx.mouse_y <= itm_y[i] + itm_h);

            if (mouse_hover && g_ctx.mouse_active) g_ctx.hovered_bag_idx = i;
            int is_focused = (g_ctx.hovered_bag_idx == i);

            COLORREF bg_col = is_focused ? RGB(255, 255, 240) : RGB(244, 244, 236);
            HBRUSH mBg = CreateSolidBrush(bg_col);
            HPEN mPen = CreatePen(PS_SOLID, 2, is_focused ? RGB(220, 60, 40) : RGB(140, 140, 130));
            SelectObject(hdc, mBg); SelectObject(hdc, mPen);
            RoundRect(hdc, itm_x, itm_y[i], itm_x + itm_w, itm_y[i] + itm_h, 6, 6);
            DeleteObject(mBg); DeleteObject(mPen);

            SetBkMode(hdc, TRANSPARENT);
            SelectObject(hdc, g_ctx.font_dialog);

            if (is_focused) {
                SetTextColor(hdc, RGB(220, 40, 40));
                TextOutA(hdc, itm_x + 6, itm_y[i] + 8, ">", 1);
            }

            SetTextColor(hdc, (itm->count > 0) ? RGB(32, 32, 32) : RGB(150, 150, 150));
            TextOutA(hdc, itm_x + 22, itm_y[i] + 8, itm->name, (int)strlen(itm->name));

            char qtd_buf[16];
            snprintf(qtd_buf, sizeof(qtd_buf), "x%d", itm->count);
            TextOutA(hdc, itm_x + itm_w - 55, itm_y[i] + 8, qtd_buf, (int)strlen(qtd_buf));

            if (mouse_hover && g_ctx.mouse_clicked) {
                execute_battle_bag_action(i);
                g_ctx.mouse_clicked = 0;
            }
        }

        // Painel Direito: Descrição do item e [VOLTAR]
        int panel_x = 408, panel_y = 432, panel_w = 376, panel_h = 152;
        HBRUSH pBg = CreateSolidBrush(RGB(24, 34, 52));
        HPEN pPen = CreatePen(PS_SOLID, 2, RGB(224, 144, 40));
        SelectObject(hdc, pBg); SelectObject(hdc, pPen);
        RoundRect(hdc, panel_x, panel_y, panel_x + panel_w, panel_y + panel_h, 10, 10);
        DeleteObject(pBg); DeleteObject(pPen);

        if (g_ctx.hovered_bag_idx >= 0 && g_ctx.hovered_bag_idx < ITEM_TOTAL_TYPES) {
            Item* itm = &g_ctx.player_state.bag[g_ctx.hovered_bag_idx];
            SelectObject(hdc, g_ctx.font_title);
            SetBkMode(hdc, TRANSPARENT);
            SetTextColor(hdc, RGB(255, 230, 80));
            TextOutA(hdc, panel_x + 20, panel_y + 16, itm->name, (int)strlen(itm->name));

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(220, 225, 235));
            RECT rDesc = { panel_x + 20, panel_y + 48, panel_x + panel_w - 20, panel_y + 90 };
            DrawTextA(hdc, itm->description, -1, &rDesc, DT_WORDBREAK | DT_LEFT);

            char price_buf[64];
            snprintf(price_buf, sizeof(price_buf), "Preco: %d Cr. | Saldo: %d Cr.", itm->price, g_ctx.player_state.credits);
            SetTextColor(hdc, RGB(180, 200, 220));
            TextOutA(hdc, panel_x + 20, panel_y + 74, price_buf, (int)strlen(price_buf));
        }

        // Botão [VOLTAR]
        int back_x = panel_x + 98, back_y = panel_y + 102, back_w = 180, back_h = 38;
        int mouse_back = (g_ctx.mouse_x >= back_x && g_ctx.mouse_x <= back_x + back_w &&
                          g_ctx.mouse_y >= back_y && g_ctx.mouse_y <= back_y + back_h);
        if (mouse_back && g_ctx.mouse_active) g_ctx.hovered_bag_idx = 3;
        int is_back = (g_ctx.hovered_bag_idx == 3);

        HBRUSH bBg = CreateSolidBrush(is_back ? RGB(70, 85, 110) : RGB(48, 60, 82));
        HPEN bPen = CreatePen(PS_SOLID, 2, is_back ? RGB(255, 240, 120) : RGB(100, 115, 135));
        SelectObject(hdc, bBg); SelectObject(hdc, bPen);
        RoundRect(hdc, back_x, back_y, back_x + back_w, back_y + back_h, 8, 8);
        DeleteObject(bBg); DeleteObject(bPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rB = { back_x, back_y, back_x + back_w, back_y + back_h };
        DrawTextA(hdc, is_back ? "> VOLTAR [B] <" : "VOLTAR [B]", -1, &rB, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (mouse_back && g_ctx.mouse_clicked) {
            execute_battle_bag_action(3);
            g_ctx.mouse_clicked = 0;
        }
    } else if (g_ctx.state == GUI_STATE_TEAM_MENU) {
        // Exibição da equipe (até 6 criaturas)
        int t_w = 170;
        int t_h = 46;
        int t_x[6] = { 30, 208, 30, 208, 30, 208 };
        int t_y[6] = { 436, 436, 484, 484, 532, 532 };

        for (int i = 0; i < g_ctx.player_state.team_count; i++) {
            Pokemon* tp = &g_ctx.player_state.team[i];
            int is_active = (i == g_ctx.player_state.active_idx);
            int fainted = is_fainted(tp);

            int mouse_hover = (g_ctx.mouse_x >= t_x[i] && g_ctx.mouse_x <= t_x[i] + t_w &&
                               g_ctx.mouse_y >= t_y[i] && g_ctx.mouse_y <= t_y[i] + t_h);

            if (mouse_hover && g_ctx.mouse_active) g_ctx.hovered_team_idx = i;
            int is_focused = (g_ctx.hovered_team_idx == i);

            COLORREF bg_col = is_active ? RGB(230, 245, 230) : (is_focused ? RGB(255, 255, 240) : RGB(244, 244, 236));
            HBRUSH mBg = CreateSolidBrush(bg_col);
            HPEN mPen = CreatePen(PS_SOLID, 2, is_active ? RGB(40, 180, 60) : (is_focused ? RGB(220, 60, 40) : RGB(140, 140, 130)));
            SelectObject(hdc, mBg); SelectObject(hdc, mPen);
            RoundRect(hdc, t_x[i], t_y[i], t_x[i] + t_w, t_y[i] + t_h, 6, 6);
            DeleteObject(mBg); DeleteObject(mPen);

            int sid = (tp->sprite_id >= 1 && tp->sprite_id <= 11) ? tp->sprite_id : 1;
            if (g_ctx.icon_sprites[sid]) {
                draw_alpha_bitmap(hdc, t_x[i] + 3, t_y[i] + 4, 38, 38,
                                  g_ctx.icon_sprites[sid], g_ctx.icon_w[sid], g_ctx.icon_h[sid]);
            }

            SetBkMode(hdc, TRANSPARENT);
            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(32, 32, 32));
            TextOutA(hdc, t_x[i] + 44, t_y[i] + 4, tp->name, (int)strlen(tp->name));

            char lvl_buf[16];
            snprintf(lvl_buf, sizeof(lvl_buf), "Lv.%d", tp->level);
            SetTextColor(hdc, RGB(100, 100, 100));
            TextOutA(hdc, t_x[i] + t_w - 42, t_y[i] + 4, lvl_buf, (int)strlen(lvl_buf));

            char hp_str[32];
            snprintf(hp_str, sizeof(hp_str), "HP: %d/%d", tp->current_hp, tp->max_hp);
            SetTextColor(hdc, fainted ? RGB(200, 40, 40) : RGB(40, 120, 40));
            TextOutA(hdc, t_x[i] + 44, t_y[i] + 18, hp_str, (int)strlen(hp_str));

            if (is_active) {
                SetTextColor(hdc, RGB(30, 140, 40));
                TextOutA(hdc, t_x[i] + 44, t_y[i] + 30, "[EM CAMPO]", 10);
            } else if (fainted) {
                SetTextColor(hdc, RGB(220, 30, 30));
                TextOutA(hdc, t_x[i] + 44, t_y[i] + 30, "[DESMAIADO]", 11);
            }

            if (mouse_hover && g_ctx.mouse_clicked && !is_active && !fainted) {
                switch_player_active_pokemon(i);
                g_ctx.mouse_clicked = 0;
            }
        }

        // Painel Direito
        int panel_x = 408, panel_y = 432, panel_w = 376, panel_h = 152;
        HBRUSH pBg = CreateSolidBrush(RGB(24, 34, 52));
        HPEN pPen = CreatePen(PS_SOLID, 2, RGB(224, 144, 40));
        SelectObject(hdc, pBg); SelectObject(hdc, pPen);
        RoundRect(hdc, panel_x, panel_y, panel_x + panel_w, panel_y + panel_h, 10, 10);
        DeleteObject(pBg); DeleteObject(pPen);

        SelectObject(hdc, g_ctx.font_title);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 230, 80));
        TextOutA(hdc, panel_x + 20, panel_y + 16, "EQUIPE DE COMBATE", 17);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(220, 225, 235));
        RECT rTeam = { panel_x + 20, panel_y + 46, panel_x + panel_w - 20, panel_y + 90 };
        DrawTextA(hdc, "Selecione uma criatura saudavel para trocar em combate (o oponente tera direito a 1 acao na troca).", -1, &rTeam, DT_WORDBREAK | DT_LEFT);

        // Botão [VOLTAR]
        int back_x = panel_x + 98, back_y = panel_y + 102, back_w = 180, back_h = 38;
        int mouse_back = (g_ctx.mouse_x >= back_x && g_ctx.mouse_x <= back_x + back_w &&
                          g_ctx.mouse_y >= back_y && g_ctx.mouse_y <= back_y + back_h);
        if (mouse_back && g_ctx.mouse_active) g_ctx.hovered_team_idx = g_ctx.player_state.team_count;
        int is_back = (g_ctx.hovered_team_idx == g_ctx.player_state.team_count);

        HBRUSH bBg = CreateSolidBrush(is_back ? RGB(70, 85, 110) : RGB(48, 60, 82));
        HPEN bPen = CreatePen(PS_SOLID, 2, is_back ? RGB(255, 240, 120) : RGB(100, 115, 135));
        SelectObject(hdc, bBg); SelectObject(hdc, bPen);
        RoundRect(hdc, back_x, back_y, back_x + back_w, back_y + back_h, 8, 8);
        DeleteObject(bBg); DeleteObject(bPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rB = { back_x, back_y, back_x + back_w, back_y + back_h };
        DrawTextA(hdc, is_back ? "> VOLTAR [B] <" : "VOLTAR [B]", -1, &rB, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (mouse_back && g_ctx.mouse_clicked) {
            play_sfx(SFX_CLICK);
            g_ctx.state = GUI_STATE_MAIN_MENU;
            g_ctx.mouse_clicked = 0;
        }
    } else if (g_ctx.state == GUI_STATE_MESSAGE) {
        if (g_ctx.current_message_idx < g_ctx.message_count) {
            draw_dialog_message(hdc, g_ctx.messages[g_ctx.current_message_idx].text);
        }

        if (g_ctx.mouse_clicked) {
            advance_message();
            g_ctx.mouse_clicked = 0;
        }
    } else if (g_ctx.state == GUI_STATE_BATTLE_OVER) {
        SetBkMode(hdc, TRANSPARENT);

        RECT rTitleShadow = { 54, 468, 380, 498 };
        RECT rTitle       = { 53, 467, 379, 497 };
        RECT rSubShadow   = { 54, 504, 380, 558 };
        RECT rSub         = { 53, 503, 379, 557 };

        if (g_ctx.captured) {
            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(180, 240, 200));
            DrawTextA(hdc, "CAPTURADO!", -1, &rTitleShadow, DT_LEFT | DT_TOP | DT_SINGLELINE);
            SetTextColor(hdc, RGB(20, 150, 80));
            DrawTextA(hdc, "CAPTURADO!", -1, &rTitle, DT_LEFT | DT_TOP | DT_SINGLELINE);

            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(200, 200, 190));
            DrawTextA(hdc, "Lolomon capturado\ncom sucesso!", -1, &rSubShadow, DT_LEFT | DT_TOP);
            SetTextColor(hdc, RGB(32, 32, 32));
            DrawTextA(hdc, "Lolomon capturado\ncom sucesso!", -1, &rSub, DT_LEFT | DT_TOP);
        } else if (g_ctx.fled) {
            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(190, 210, 240));
            DrawTextA(hdc, "FUGA!", -1, &rTitleShadow, DT_LEFT | DT_TOP | DT_SINGLELINE);
            SetTextColor(hdc, RGB(40, 100, 180));
            DrawTextA(hdc, "FUGA!", -1, &rTitle, DT_LEFT | DT_TOP | DT_SINGLELINE);

            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(200, 200, 190));
            DrawTextA(hdc, "Voce escapou\nem seguranca!", -1, &rSubShadow, DT_LEFT | DT_TOP);
            SetTextColor(hdc, RGB(32, 32, 32));
            DrawTextA(hdc, "Voce escapou\nem seguranca!", -1, &rSub, DT_LEFT | DT_TOP);
        } else if (is_fainted(&g_ctx.enemy)) {
            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(180, 220, 180));
            DrawTextA(hdc, "VITORIA!", -1, &rTitleShadow, DT_LEFT | DT_TOP | DT_SINGLELINE);
            SetTextColor(hdc, RGB(30, 140, 60));
            DrawTextA(hdc, "VITORIA!", -1, &rTitle, DT_LEFT | DT_TOP | DT_SINGLELINE);

            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(200, 200, 190));
            DrawTextA(hdc, "O oponente\nfoi derrotado!", -1, &rSubShadow, DT_LEFT | DT_TOP);
            SetTextColor(hdc, RGB(32, 32, 32));
            DrawTextA(hdc, "O oponente\nfoi derrotado!", -1, &rSub, DT_LEFT | DT_TOP);
        } else {
            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(240, 180, 180));
            DrawTextA(hdc, "DERROTA!", -1, &rTitleShadow, DT_LEFT | DT_TOP | DT_SINGLELINE);
            SetTextColor(hdc, RGB(200, 40, 40));
            DrawTextA(hdc, "DERROTA!", -1, &rTitle, DT_LEFT | DT_TOP | DT_SINGLELINE);

            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(200, 200, 190));
            DrawTextA(hdc, "Seus Lolomons desmaiaram,\nvoltando para o quarto!", -1, &rSubShadow, DT_LEFT | DT_TOP);
            SetTextColor(hdc, RGB(32, 32, 32));
            DrawTextA(hdc, "Seus Lolomons desmaiaram,\nvoltando para o quarto!", -1, &rSub, DT_LEFT | DT_TOP);
        }

        if (g_ctx.mouse_clicked) {
            if (!g_ctx.map_transition_active) {
                g_ctx.map_transition_active = 1;
                g_ctx.map_transition_frame = 0;
                g_ctx.map_transition_dir = 1;
            }
            g_ctx.mouse_clicked = 0;
        }
    }
}

// ============================================================================
// SISTEMA DE MUNDO ABERTO (OVERWORLD 2D) E TELA INICIAL
// ============================================================================

static const char* get_map_title(OverworldMapId map_id) {
    switch (map_id) {
        case MAP_VILA:        return "VILA INICIAL";
        case MAP_CASA:        return "CASA DA MAE - SALA";
        case MAP_QUARTO:      return "MEU QUARTO (2o ANDAR)";
        case MAP_LABORATORIO: return "LABORATORIO DO PROF. CARVALHO";
        case MAP_BOSQUE:      return "BOSQUE SELVAGEM";
        case MAP_CIDADE:      return "CIDADE DO GINASIO";
        case MAP_GINASIO:     return "GINASIO OFICIAL DE TERRA";
        case MAP_LOLOCENTER:  return "LOLO CENTER - CURA 24H";
        case MAP_LOLOSTORE:   return "LOLO STORE - LOJA DE ITENS";
        case MAP_CAVERNA:     return "CAVERNA SECRETA DO GIRALOLO";
        default:              return "MAPA";
    }
}

// Executa a inicialização de combate e carrega recursos na transição (quando a tela estiver preta)
static void execute_start_overworld_battle(Pokemon enemy1, const Pokemon* enemy2_opt, BattleBackground bg_type, int is_wild, int battle_tag) {
    // Seleciona a primeira criatura saudável da equipe caso a ativa esteja desmaiada
    if (is_fainted(&g_ctx.player_state.team[g_ctx.player_state.active_idx])) {
        for (int i = 0; i < g_ctx.player_state.team_count; i++) {
            if (!is_fainted(&g_ctx.player_state.team[i])) {
                g_ctx.player_state.active_idx = i;
                break;
            }
        }
    }

    g_ctx.player = g_ctx.player_state.team[g_ctx.player_state.active_idx];
    g_ctx.enemy = enemy1;
    g_ctx.enemy_queue_count = 0;
    if (enemy2_opt) {
        g_ctx.enemy_queue[0] = *enemy2_opt;
        g_ctx.enemy_queue_count = 1;
    }

    g_ctx.is_wild = is_wild;
    g_ctx.captured = 0;
    g_ctx.fled = 0;
    g_ctx.active_battle_tag = battle_tag;

    g_ctx.player.battle_agility = g_ctx.player.agility;
    g_ctx.enemy.battle_agility = g_ctx.enemy.agility;

    g_ctx.player_display_hp = (float)g_ctx.player.current_hp;
    g_ctx.enemy_display_hp = (float)g_ctx.enemy.current_hp;
    g_ctx.bg_type = bg_type;
    g_ctx.state = GUI_STATE_INTRO;
    g_ctx.hovered_move_idx = 0;
    g_ctx.message_count = 0;
    g_ctx.current_message_idx = 0;
    g_ctx.anim_active = 0;
    g_ctx.shake_timer = 0;
    g_ctx.battle_over_timer = 0;
    g_ctx.capture_active = 0;
    g_ctx.capture_phase = CAP_PHASE_NONE;
    g_ctx.capture_timer = 0;
    g_ctx.capture_enemy_hidden = 0;
    if (g_ctx.enemy_silhouette_black) { DeleteObject(g_ctx.enemy_silhouette_black); g_ctx.enemy_silhouette_black = NULL; }
    if (g_ctx.enemy_silhouette_cyan)  { DeleteObject(g_ctx.enemy_silhouette_cyan);  g_ctx.enemy_silhouette_cyan = NULL; }
    if (g_ctx.enemy_silhouette_red)   { DeleteObject(g_ctx.enemy_silhouette_red);   g_ctx.enemy_silhouette_red = NULL; }
    g_ctx.capture_shard_count = 0;

    // Transição de abertura das persianas sobre a arena de batalha (preto -> batalha)
    g_ctx.map_transition_active = 1;
    g_ctx.map_transition_frame = 20;
    g_ctx.map_transition_dir = -1;

    const char* bg_path = "assets/backgrounds/field.png";
    switch (bg_type) {
        case BG_LAKE:     bg_path = "assets/backgrounds/lake.jpg"; break;
        case BG_FOREST:   bg_path = "assets/backgrounds/forest.jpg"; break;
        case BG_MOUNTAIN: bg_path = "assets/backgrounds/mountain.jpg"; break;
        case BG_CAVE:     bg_path = "assets/backgrounds/cave.jpg"; break;
        case BG_GYM:      bg_path = "assets/backgrounds/gym.jpg"; break;
        case BG_FIELD:
        default:          bg_path = "assets/backgrounds/field.png"; break;
    }

    HDC hdcWin = GetDC(g_hwnd);
    if (g_ctx.bg_bitmap) DeleteObject(g_ctx.bg_bitmap);
    g_ctx.bg_bitmap = load_png_to_hbitmap(hdcWin, bg_path, &g_ctx.bg_w, &g_ctx.bg_h);

    if (g_ctx.player_sprite) DeleteObject(g_ctx.player_sprite);
    char path_buf[128];
    snprintf(path_buf, sizeof(path_buf), "assets/sprites/back_%d.png", g_ctx.player.sprite_id > 0 ? g_ctx.player.sprite_id : 1);
    g_ctx.player_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.player_sprite_w, &g_ctx.player_sprite_h);

    if (g_ctx.enemy_sprite) DeleteObject(g_ctx.enemy_sprite);
    snprintf(path_buf, sizeof(path_buf), "assets/sprites/front_%d.png", g_ctx.enemy.sprite_id > 0 ? g_ctx.enemy.sprite_id : 1);
    g_ctx.enemy_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.enemy_sprite_w, &g_ctx.enemy_sprite_h);
    ReleaseDC(g_hwnd, hdcWin);

    g_ctx.app_mode = APP_MODE_BATTLE;
}

// Inicia uma batalha a partir do Overworld disparando a animação de entrada (persianas fechando)
static void start_overworld_battle(Pokemon enemy1, const Pokemon* enemy2_opt, BattleBackground bg_type, int is_wild, int battle_tag) {
    g_ctx.ovw_sub = OVW_SUB_NONE;
    g_ctx.ovw_pending_battle = 0;
    g_ctx.battle_transition_pending = 1;
    g_ctx.pending_enemy1 = enemy1;
    if (enemy2_opt) {
        g_ctx.pending_enemy2 = *enemy2_opt;
        g_ctx.pending_has_enemy2 = 1;
    } else {
        g_ctx.pending_has_enemy2 = 0;
    }
    g_ctx.pending_bg = bg_type;
    g_ctx.pending_is_wild = is_wild;
    g_ctx.pending_battle_tag = battle_tag;

    g_ctx.map_transition_active = 1;
    g_ctx.map_transition_frame = 0;
    g_ctx.map_transition_dir = 1; // 1: fechando persianas no mapa (mapa -> preto)
}

// Sorteia criatura selvagem nos matos altos (Bosque)
// Balanceamento oficial:
// - Comuns: Rabito (35%) e Trincaço (35%) -> 70% de aparições no mato!
// - Demais criaturas do mato: Sparkie (10%), Rosaldo (10%) e Nimbus (10%)
// - Giralolo (6): fora dos matos (Pokémon raro reservado para o futuro).
static int roll_wild_grass_pokemon(void) {
    // Tabela ponderada de 20 posições (cada posição = 5%):
    // 7x Rabito (35%)
    // 7x Trincaço (35%)
    // 2x Sparkie (10%)
    // 2x Rosaldo (10%)
    // 2x Nimbus (10%)
    static const int wild_table[20] = {
        4,  4,  4,  4,  4,  4,  4,  // Rabito (35%)
        5,  5,  5,  5,  5,  5,  5,  // Trincaço (35%)
        11, 11,                     // Sparkie (10%)
        7,  7,                      // Rosaldo (10%)
        8,  8                       // Nimbus (10%)
    };
    return wild_table[rand() % 20];
}

// Dispara uma batalha pendente após o jogador ler a mensagem de diálogo no mapa
static void launch_pending_overworld_battle(int pending_type) {
    g_ctx.ovw_pending_battle = 0;
    g_ctx.ovw_sub = OVW_SUB_NONE;

    if (pending_type == 1) {
        // Criatura selvagem do mato alto do bosque
        int wild_id = roll_wild_grass_pokemon();
        int lvl = 5 + (rand() % 2);
        Pokemon wild_mon = create_creature_by_id(wild_id, lvl);
        start_overworld_battle(wild_mon, NULL, BG_FOREST, 1, 1);
    } else if (pending_type == 2) {
        // Treinador do Campo no Bosque (Rosaldo ou Nimbus Nv 5 - Duelo de Treinador)
        int pick = (rand() % 2 == 0) ? 7 : 8;
        Pokemon trainer_mon = create_creature_by_id(pick, 5);
        start_overworld_battle(trainer_mon, NULL, BG_FOREST, 0, 2);
    } else if (pending_type == 3) {
        // Discípulo 1 do Ginásio: Rocky Nv 6
        Pokemon e1 = create_rocky(6);
        start_overworld_battle(e1, NULL, BG_GYM, 0, 3);
    } else if (pending_type == 4) {
        // Discípulo 2 do Ginásio: Rocky Nv 7
        Pokemon e1 = create_rocky(7);
        start_overworld_battle(e1, NULL, BG_GYM, 0, 4);
    } else if (pending_type == 5) {
        // Líder do Ginásio de Terra: Rocky Nv 8 + Richterino Nv 9
        Pokemon e1 = create_rocky(8);
        Pokemon e2 = create_richterino(9);
        start_overworld_battle(e1, &e2, BG_GYM, 0, 5);
    } else if (pending_type == 6) {
        // Mentor da Cidade: Lavitite ou Tubarina Nv 6
        int pick = (rand() % 2 == 0) ? 2 : 3;
        Pokemon e1 = create_creature_by_id(pick, 6);
        BattleBackground bg = (pick == 2) ? BG_MOUNTAIN : BG_LAKE;
        start_overworld_battle(e1, NULL, bg, 0, 6);
    } else if (pending_type == 7) {
        // Chefe Secreto da Caverna pos-Ginasio: Giralolo Nv 13 (Lolomon mais forte do jogo!)
        Pokemon giralolo = create_giralolo(13);
        start_overworld_battle(giralolo, NULL, BG_CAVE, 1, 7);
    }
}

// Verifica se um tile (tx, ty) no Bosque é grama alta
static int is_tall_grass_tile(OverworldMapId map_id, int tx, int ty) {
    if (map_id != MAP_BOSQUE) return 0;
    // Os 4 gramados do novo Bosque (mapa 24x32 tiles)
    if (tx >= 11 && tx <= 12 && ty >= 5  && ty <= 6)  return 1; // Gramado norte (perto da trilha)
    if (tx >= 7  && tx <= 9  && ty >= 13 && ty <= 15) return 1; // Gramado oeste (abaixo do lago)
    if (tx >= 16 && tx <= 19 && ty >= 18 && ty <= 19) return 1; // Gramado leste
    if (tx >= 14 && tx <= 19 && ty >= 24 && ty <= 25) return 1; // Gramado sul (grande)
    return 0;
}

// Obtém o número de colunas do mapa atual (Vila Inicial 32 colunas, Bosque/Caverna 24 colunas)
static int get_map_cols(OverworldMapId map_id) {
    if (map_id == MAP_VILA) return 32;
    if (map_id == MAP_BOSQUE || map_id == MAP_CAVERNA) return 24;
    return MAP_COLS;
}

// Obtém o número de linhas do mapa atual (Vila Inicial 24 linhas, Bosque/Caverna 32 linhas)
static int get_map_rows(OverworldMapId map_id) {
    if (map_id == MAP_VILA) return 24;
    if (map_id == MAP_BOSQUE || map_id == MAP_CAVERNA) return 32;
    return MAP_ROWS;
}

// Grade de colisão da Caverna Secreta do Giralolo (24 colunas x 32 linhas):
// '#' bloqueado, '.' livre, 'W' armario de entrada/saida, 'G' Giralolo no platô superior
static const char CAVERNA_GRID[32][25] = {
    "########################", // 00
    "########################", // 01
    "########################", // 02
    "############...#########", // 03
    "###########...G...######", // 04
    "############........####", // 05
    "#############...##..####", // 06
    "##################..####", // 07
    "##################..####", // 08
    "##################..####", // 09
    "##############......####", // 10
    "##############..########", // 11
    "#############...########", // 12
    "############...#########", // 13
    "############..##########", // 14
    "##########....##########", // 15
    "#######.....############", // 16
    "######..################", // 17
    "######..################", // 18
    "######.........#########", // 19
    "#######.........########", // 20
    "##############......####", // 21
    "##################..####", // 22
    "##################....##", // 23
    "###################...##", // 24
    "####################..##", // 25
    "#############.........##", // 26
    "############...#########", // 27
    "############WWW#########", // 28
    "############WWW#########", // 29
    "############WWW#########", // 30
    "########################" // 31
};

// Grade de colisão do Bosque (24 colunas x 32 linhas): '#' bloqueado, '.' livre, 'g' mato alto (livre)
static const char BOSQUE_GRID[32][25] = {
    "###########..###########", // 00
    "###########..###########", // 01
    "#########.......#.....##", // 02
    "###########...........##", // 03
    "#############..#########", // 04
    "###########gg.........##", // 05
    "###########gg.......####", // 06
    "##################..####", // 07
    "###########.....##....##", // 08
    "############....##....##", // 09
    "############........####", // 10
    "#########...........####", // 11
    "############........####", // 12
    "####...ggg.......##.####", // 13
    "#######ggg.......##...##", // 14
    "#######ggg.....###....##", // 15
    "######.........##...####", // 16
    "##.##........###########", // 17
    "#####........##.gggg####", // 18
    "######..........gggg####", // 19
    "######..............####", // 20
    "###....##...##........##", // 21
    "##.....##...##........##", // 22
    "####....#...######....##", // 23
    "##############gggggg..##", // 24
    "###########...gggggg..##", // 25
    "###########...........##", // 26
    "###########....##...####", // 27
    "###########....##...####", // 28
    "############...##...####", // 29
    "####.########..#########", // 30
    "#############..#########"  // 31
};

// Obtém a largura total do mundo em pixels para o mapa
static int get_map_world_w(OverworldMapId map_id) {
    return get_map_cols(map_id) * TILE_SIZE;
}

// Obtém a altura total do mundo em pixels para o mapa
static int get_map_world_h(OverworldMapId map_id) {
    return get_map_rows(map_id) * TILE_SIZE;
}

// Atualiza a posição da câmera para acompanhar o jogador suavemente com margem de segurança no topo
static void update_camera(void) {
    int world_w = get_map_world_w(g_ctx.current_map);
    int world_h = get_map_world_h(g_ctx.current_map);

    // Margem superior dinâmica para acomodar a cabeça do personagem (altura 68px)
    // na linha 0 sem que destY fique negativo em draw_alpha_bitmap.
    // O topo do sprite fica em player_screen_y - cam_y - 8.
    // Quando ty = 0, player_screen_y = -16px. Com min_cy = -32.0f, draw_y >= 8px sempre.
    float min_cy = -32.0f;

    if (world_w > WINDOW_WIDTH || world_h > WINDOW_HEIGHT) {
        float max_cx = (float)(world_w - WINDOW_WIDTH);
        float max_cy = (float)(world_h - WINDOW_HEIGHT);
        // Centraliza a visão no jogador com rolagem contínua e suave
        float target_cx = g_ctx.player_screen_x + 20.0f - ((float)WINDOW_WIDTH / 2.0f);
        float target_cy = g_ctx.player_screen_y + 30.0f - ((float)WINDOW_HEIGHT / 2.0f);
        if (target_cx < 0.0f) target_cx = 0.0f;
        if (target_cx > max_cx) target_cx = max_cx;
        if (target_cy < min_cy) target_cy = min_cy;
        if (target_cy > max_cy) target_cy = max_cy;
        g_ctx.cam_x = target_cx;
        g_ctx.cam_y = target_cy;
    } else {
        g_ctx.cam_x = 0.0f;
        // Para mapas que cabem na tela (600px de altura), caso o jogador suba para a linha 0,
        // ajusta a câmera suavemente até min_cy para que a cabeça nunca seja fatiada
        if (g_ctx.player_screen_y < 16.0f) {
            float offset = g_ctx.player_screen_y - 16.0f;
            if (offset < min_cy) offset = min_cy;
            g_ctx.cam_y = offset;
        } else {
            g_ctx.cam_y = 0.0f;
        }
    }

    // Margem superior dinâmica absoluta: garante que draw_y seja sempre >= 8px
    // em qualquer mapa.
    // draw_y = player_screen_y - cam_y - 8
    // Para que draw_y >= 8, cam_y deve ser <= player_screen_y - 16
    float max_allowed_cam_y = g_ctx.player_screen_y - 16.0f;
    if (g_ctx.cam_y > max_allowed_cam_y) {
        g_ctx.cam_y = max_allowed_cam_y;
    }
}

// Verifica colisão de tiles para cada um dos 6 mapas oficiais
static int is_tile_walkable(OverworldMapId map_id, int tx, int ty) {
    int max_cols = get_map_cols(map_id);
    int max_rows = get_map_rows(map_id);
    if (tx < 0 || tx >= max_cols || ty < 0 || ty >= max_rows) return 0;

    switch (map_id) {
        case MAP_VILA:
            // 1. Estrada do NORTE (rua de cima): tiles tx 15 e 16 levam ao Bosque Viridian
            // Permite caminhar até a linha 0 de forma natural e sem cortes
            if (ty <= 1) {
                return (tx == 15 || tx == 16);
            }

            // 2. Bordas da Floresta (Laterais esquerda e direita)
            if (tx <= 2)  return 0; // Floresta densa a oeste
            if (tx >= 29) return 0; // Floresta densa a leste

            // 3. Vegetação e árvores no quadrante norte
            // Arbusto ao lado da Casa da Mãe:
            if (tx == 3 && (ty == 7 || ty == 8)) return 0;
            // Árvore entre a Casa da Mãe e a Estrada Central:
            if (tx >= 12 && tx <= 14 && ty >= 5 && ty <= 8) return 0;
            // Árvore e arbustos acima e à esquerda do Laboratório:
            if (tx == 18 && (ty == 3 || ty == 4)) return 0;
            if (tx == 19 && ty >= 3 && ty <= 8) return 0;

            // 4. Casa da Mãe (tx 5..11, ty 4..8) - porta (tx=8, ty=8) acionada pela sequência de abertura a partir de ty=9
            if (tx >= 5 && tx <= 11 && ty >= 4 && ty <= 8) {
                return 0;
            }
            // Cercas da Casa da Mãe na linha 9 (tx 5..7 e tx 9..11)
            // tx == 8 é a passagem aberta do portão para a estrada
            if (ty == 9 && ((tx >= 5 && tx <= 7) || (tx >= 9 && tx <= 11))) {
                return 0;
            }

            // 5. Laboratório do Prof. Carvalho (tx 20..28, ty 3..8) - portas (tx=24..25, ty=8) acionadas a partir de ty=9
            if (tx >= 20 && tx <= 28 && ty >= 3 && ty <= 8) {
                return 0;
            }
            // Cercas do Laboratório na linha 9 (tx 20..23 e tx 26..28)
            // tx == 24 e 25 é o caminho aberto e direto até as portas de vidro!
            if (ty == 9 && ((tx >= 20 && tx <= 23) || (tx >= 26 && tx <= 28))) {
                return 0;
            }

            // NOTA: As linhas 10 e 11 são a grande estrada horizontal livre!
            // Conecta a Casa da Mãe, a Estrada do Norte e o Laboratório sem nenhuma barreira invisível.

            // 6. Área do Lago, Píer e Floresta Sul (ty >= 12)
            // Na linha 12: margem de grama do lago e entrada do píer
            if (ty == 12) {
                if (tx <= 3 || tx >= 28) return 0; // Árvores laterais
                if (tx == 14 || tx == 17) return 0; // Postes de iluminação nas laterais da entrada do píer
                return 1; // Gramado da margem e entrada do píer (tx 15 e 16)
            }

            // Da linha 13 em diante (ty >= 13):
            // O píer de madeira é estritamente nas colunas 15 e 16, seguro do início ao fim (ty 13 até 15)
            if ((tx == 15 || tx == 16) && (ty >= 13 && ty <= 15)) {
                return 1; // Deque de madeira do píer sobre a água
            }

            // TODO o restante a partir da linha 13 é BLOQUEADO:
            // - Água do lago (impede andar sobre a água)
            // - Postes e laterais do píer (colunas 14 e 17)
            // - Rochas grandes e arbustos nas margens
            // - Floresta densa ao redor e ao sul do lago (impede andar em volta do lago e em cima das árvores)
            if (ty >= 13) {
                return 0;
            }

            return 1;

        case MAP_CASA:
            if (tx <= 0 || tx >= 19 || ty <= 3) return 0; // Paredes externas e topo
            if (ty >= 13) return ((tx == 9 || tx == 10) && ty == 13); // Porta dupla de vidro + tapete WELCOME
            // Escada (tx=1..2): degraus em ty=5..6 e abertura em ty=7 (tapetinho); corrimao direito (tx=3, ty=4..7) bloqueado!
            if (tx <= 2 && ty == 4) return 0;
            if (tx == 3 && ty >= 4 && ty <= 7) return 0; // Corrimao e poste da escada
            if (tx >= 3 && ty == 4 && tx != 8 && tx != 9) return 0; // Estante, TV, planta, cozinha, geladeira
            if ((tx == 6 || tx == 7) && ty == 7) return 0; // Mesinha de centro (tapete vermelho)
            if (tx >= 5 && tx <= 8 && ty == 8) return 0;   // Sofa azul
            if (tx == 10 && ty == 9) return 0;             // Base da luminaria de chao
            if (tx == 11 && ty == 6) return 0;             // NPC Mae na sala
            if (tx >= 13 && tx <= 16 && ty >= 8 && ty <= 10) return 0; // Mesa de jantar e 4 cadeiras
            if ((tx == 1 || tx == 18) && ty == 12) return 0; // Vasos de arvore grandes nos cantos inferiores
            return 1;

        case MAP_QUARTO:
            if (tx <= 0 || tx >= 19 || ty <= 3 || ty >= 14) return 0; // Paredes externas do 2o andar
            // Escada de descida (topo aberto em ty=4 -> degrau ty=5 dispara descida; corrimao dir. e grade inf. bloqueados!)
            if (tx == 3 && (ty >= 5 && ty <= 7)) return 0; // Corrimao lateral direito da escada
            if ((tx == 1 || tx == 2) && (ty == 6 || ty == 7)) return 0; // Grade/balaustre frontal inferior
            // Mobilia da parede superior (tx=4..4 fica aberto para acesso a escada!)
            if (tx >= 5 && tx <= 18 && ty == 4) return 0; // Estante, TV, guarda-roupa, planta e criadinho-mudo
            if (tx >= 16 && ty >= 4 && ty <= 7) return 0;  // Cama azul com estrelas
            if (tx >= 7 && tx <= 10 && ty == 7) return 0;  // Pufs rosa e azul sobre tapete oval
            if (tx >= 17 && ty >= 8 && ty <= 9) return 0;  // Bau vermelho
            if (tx == 16 && ty == 9) return 0;             // Bola de futebol
            if (tx >= 1 && tx <= 6 && ty >= 11) return 0;  // Tapete azul inferior: PC, aquario e lixeira
            if ((tx == 7 || tx == 8) && ty >= 12) return 0;// Plantinha pequena ao lado do aquario
            if (tx >= 17 && ty >= 13) return 0;            // Base do vaso de arvore grande (copa em ty=12 com Y-sorting)
            return 1;

        case MAP_LABORATORIO:
            if (tx <= 0 || tx >= 19 || ty <= 3) return 0; // Paredes e moldura superior
            if (ty >= 13) return ((tx == 9 || tx == 10) && ty == 13); // Porta dupla de vidro + tapete WELCOME
            if (tx >= 1 && tx <= 4 && ty == 4) return 0;   // Estantes superiores esquerdas
            if (tx >= 7 && tx <= 12 && (ty == 4 || ty == 5)) return 0; // Bancada das capsulas (PLANTA | FOGO | AGUA)
            if (tx >= 14 && tx <= 18 && ty == 4) return 0; // Servidor, computador principal e bebedouro
            if (tx >= 1 && tx <= 4 && (ty >= 7 && ty <= 9)) return 0;  // Bancada lateral esquerda + microscopio
            if ((tx == 2 || tx == 3) && ty == 10) return 0;            // Banco giratorio esquerdo
            if (tx >= 15 && tx <= 18 && (ty >= 7 && ty <= 9)) return 0;// Bancada lateral direita + microscopio
            if (tx == 17 && ty == 10) return 0;                        // Banco giratorio direito
            if (tx >= 1 && tx <= 2 && ty >= 11) return 0;              // Tubo biologico verde gigante
            if (tx == 3 && ty == 12) return 0;                         // Lixeira ao lado do tubo verde
            if ((tx == 5 || tx == 6) && ty == 12) return 0;            // Base do vaso de planta esquerdo
            if ((tx == 13 || tx == 14) && ty == 12) return 0;          // Base do vaso de planta direito
            if ((tx == 17 || tx == 18) && ty >= 11) return 0;          // Maquina de bebidas
            if ((tx == 9 || tx == 10) && ty == 9) return 0;            // Prof. Carvalho centralizado em frente a escolha
            return 1;

        case MAP_BOSQUE:
            // Colisão guiada pela grade BOSQUE_GRID (lago, penhascos, árvores, pedras, toras e cercas bloqueados)
            return BOSQUE_GRID[ty][tx] != '#';

        case MAP_CAVERNA:
            return (CAVERNA_GRID[ty][tx] != '#' && CAVERNA_GRID[ty][tx] != 'W' &&
                    !(CAVERNA_GRID[ty][tx] == 'G' && !g_ctx.giralolo_done));

        case MAP_CIDADE:
            if (tx <= 0 || tx >= 19 || ty <= 2) return 0; // Arvores de borda e topo
            if (ty >= 13 && !(tx == 9 || tx == 10)) return 0; // Arvores inferiores (saida sul em 9..10)
            if (tx <= 4 && ty <= 4) return 0;  // Arvores canto superior esquerdo
            if (tx >= 15 && ty <= 4) return 0; // Arvores canto superior direito
            // Ginasio de Terra (centro superior: arco aberto em 9,4 e 10,4, sem animacao de porta)
            if (tx >= 5 && tx <= 14 && ty >= 1 && ty <= 4) {
                return ((tx == 9 || tx == 10) && ty == 4);
            }
            // Lolo Store (esquerda: porta azul em 2,8 abre via animacao ao andar UP de 2,9)
            if (tx >= 1 && tx <= 5 && ty >= 6 && ty <= 8) return 0;
            // Lolo Center (direita: porta rosa em 17,8 abre via animacao ao andar UP de 17,9)
            if (tx >= 14 && tx <= 18 && ty >= 6 && ty <= 8) return 0;
            // Fonte Central animada na praca de areia
            if ((tx == 9 || tx == 10) && (ty == 8 || ty == 9)) return 0;
            // Arbustos e pedras decorativas
            if (tx == 4 && ty == 10) return 0;
            if (tx == 1 && ty == 12) return 0;
            if (tx == 18 && (ty == 11 || ty == 12)) return 0;
            return 1;

        case MAP_GINASIO:
            if (tx <= 0 || tx >= 19 || ty <= 3) return 0; // Paredes de tijolo
            if (ty >= 14) return ((tx == 9 || tx == 10) && ty == 14); // Porta dupla de saida
            if (tx >= 7 && tx <= 12 && ty <= 5) return 0; // Altar/Trono do Lider do Ginasio
            if ((tx == 5 || tx == 14) && (ty == 4 || ty == 5)) return 0; // Braseiros de fogo
            if ((tx == 3 || tx == 16) && (ty == 5 || ty == 6 || ty == 9 || ty == 10)) return 0; // 4 Pilares
            if ((tx == 8 || tx == 11) && (ty == 12 || ty == 13)) return 0; // 2 Obeliscos da entrada
            if ((tx <= 2 || tx >= 17) && ty == 4) return 0; // Pedras/balde superiores
            if (tx == 1 && (ty == 8 || ty == 10 || ty == 13)) return 0;
            if (tx >= 17 && (ty == 8 || ty == 9 || ty == 13)) return 0;
            if (tx == 6 && ty == 8) return 0;   // Discipulo 1
            if (tx == 13 && ty == 10) return 0; // Discipulo 2
            return 1;

        case MAP_LOLOCENTER:
            if (tx <= 0 || tx >= 19 || ty <= 3) return 0; // Paredes externas e moldura
            if (ty >= 14) return ((tx == 9 || tx == 10) && ty == 14); // Porta dupla de saida
            if (tx >= 6 && tx <= 13 && (ty == 4 || ty == 5)) return 0; // Balcao principal de cura (+)
            if (tx <= 4 && ty == 4) return 0; // Estante, bebedouro e planta esquerda
            if (tx >= 15 && tx <= 18 && ty >= 4 && ty <= 6) return 0; // Mesas de computadores direita
            if (tx >= 2 && tx <= 5 && ty >= 7 && ty <= 10) return 0; // Sofas rosas e mesinha de centro
            if (tx >= 14 && tx <= 16 && ty >= 8 && ty <= 11) return 0; // Bancos de espera
            if (tx >= 17 && tx <= 18 && ty >= 7 && ty <= 9) return 0; // Maquina de suco
            if ((tx == 1 || tx == 18) && ty >= 12) return 0; // Vasos de arvore grandes
            if ((tx == 8 || tx == 11) && ty == 13) return 0; // Plantinhas da entrada
            return 1;

        case MAP_LOLOSTORE:
            if (tx <= 0 || tx >= 19 || ty <= 3) return 0; // Paredes externas e prateleiras de fundo
            if (ty >= 14) return ((tx == 9 || tx == 10) && ty == 14); // Porta dupla de saida
            if (tx >= 1 && tx <= 5 && (ty == 5 || ty == 6)) return 0; // Balcao azul da loja ($5)
            if (tx >= 7 && tx <= 9 && (ty == 6 || ty == 7 || ty == 9 || ty == 10)) return 0; // Prateleiras esq. (corredor livre em tx=6)
            if (tx >= 12 && tx <= 16 && (ty == 6 || ty == 7 || ty == 9 || ty == 10)) return 0; // Prateleiras dir.
            if (tx == 1 && ty >= 7 && ty <= 9) return 0; // Vaso de arvore esquerdo
            if (tx >= 1 && tx <= 4 && ty >= 11 && ty <= 13) return 0; // Caixas com gatinho e barril
            if (tx == 18 && (ty == 5 || ty == 6 || ty >= 11)) return 0; // Plantas direitas
            if (tx == 12 && ty == 13) return 0; // Cestinha vermelha
            return 1;

        default:
            return 1;
    }
}

// Sincroniza as coordenadas da tela em pixels com o tile atual
static void sync_player_screen_pos(void) {
    g_ctx.player_screen_x = (float)(g_ctx.player_tx * TILE_SIZE);
    g_ctx.player_screen_y = (float)(g_ctx.player_ty * TILE_SIZE - 16);
    g_ctx.player_moving = 0;
    g_ctx.move_step_frame = 0;
    update_camera();
}

static int start_player_step(int dx, int dy, PlayerDir new_dir);
static void check_continuous_input(void);

// Inicia a coreografia autêntica da porta: abre primeiro, depois o personagem entra
static void start_vila_door_entry(int door_type, OverworldMapId target_map, int entry_tx) {
    if (g_ctx.vila_door_anim_active != 0) return;
    play_sfx(SFX_DOOR);
    g_ctx.vila_door_anim_active = door_type; // 1 = Casa, 2 = Laboratorio
    g_ctx.vila_door_phase = DOOR_PHASE_OPENING;
    g_ctx.vila_door_frame = 0;
    g_ctx.vila_door_timer = 0;
    g_ctx.vila_door_walk_frame = 0;
    g_ctx.vila_door_fade_alpha = 0;
    g_ctx.vila_door_entry_tx = entry_tx;
    g_ctx.vila_door_target_map = target_map;
    g_ctx.player_tx = entry_tx;
    g_ctx.player_ty = 9;
    g_ctx.player_dir = DIR_UP;
    g_ctx.player_moving = 0;
    g_ctx.is_running = 0;
    g_ctx.player_walk_frame = 0;
    g_ctx.player_render_alpha = 255;
    sync_player_screen_pos();
}

// Verifica transições de mapa, portas, encontros na grama e treinadores ao pousar em um tile
// Retorna 1 se um evento/transição foi disparado (bloqueando encadeamento imediato de passos)
static int check_overworld_tile_triggers(void) {
    int ntx = g_ctx.player_tx;
    int nty = g_ctx.player_ty;

    if (g_ctx.current_map == MAP_VILA) {
        if (nty <= 1 && (ntx == 15 || ntx == 16)) {
            // Estrada do NORTE (rua de cima) para o Bosque!
            if (g_ctx.player_state.team_count == 0) {
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "PROF. CARVALHO: Espere! E muito perigoso entrar na grama alta sem um Lolomon! Va ao Laboratorio ao lado e escolha seu primeiro parceiro!");
                g_ctx.ovw_sub = OVW_SUB_DIALOG;
                g_ctx.player_ty = 2;
                sync_player_screen_pos();
                return 1;
            }
            g_ctx.current_map = MAP_BOSQUE;
            // Entra no Bosque pela trilha do sul (portão entre as cercas), virado para o norte
            g_ctx.player_tx = (ntx == 15) ? 13 : 14;
            g_ctx.player_ty = 29;
            g_ctx.player_dir = DIR_UP;
            sync_player_screen_pos();
            return 1;
        }
    } else if (g_ctx.current_map == MAP_CASA) {
        if ((ntx == 1 || ntx == 2) && nty == 5) {
            // Sobe a escada da Sala -> 2o andar (Quarto) e caminha 2 passos para cima automaticamente
            g_ctx.current_map = MAP_QUARTO;
            g_ctx.player_tx = ntx;
            g_ctx.player_ty = 6;
            g_ctx.player_dir = DIR_UP;
            sync_player_screen_pos();
            g_ctx.stair_exit_dir = DIR_UP;
            g_ctx.stair_exit_steps_left = 2;
            g_ctx.overworld_fade_in_alpha = 255;
            return 1;
        } else if (nty == 13 && (ntx == 9 || ntx == 10)) {
            // Saindo da Casa da Mãe -> surge no vão aberto (ty=8), dá 1 passo para fora e a porta fecha atrás!
            play_sfx(SFX_DOOR);
            g_ctx.current_map = MAP_VILA;
            g_ctx.player_tx = 8;
            g_ctx.player_ty = 8;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            g_ctx.vila_door_anim_active = 1;
            g_ctx.vila_door_phase = DOOR_PHASE_EXIT_WALK_OUT;
            g_ctx.vila_door_frame = VILA_DOOR_FRAMES - 1;
            g_ctx.vila_door_timer = 0;
            g_ctx.vila_door_walk_frame = 0;
            g_ctx.vila_door_fade_alpha = 0;
            g_ctx.vila_door_entry_tx = 8;
            g_ctx.player_moving = 1;
            g_ctx.is_running = 0;
            g_ctx.player_walk_frame = 0;
            g_ctx.player_render_alpha = 80;
            g_ctx.overworld_fade_in_alpha = 220;
            return 1;
        }
    } else if (g_ctx.current_map == MAP_QUARTO) {
        if ((ntx == 1 || ntx == 2) && nty == 5) {
            // Desce a escada do Quarto -> 1o andar (Sala) e desce automaticamente ate o chao
            g_ctx.current_map = MAP_CASA;
            g_ctx.player_tx = ntx;
            g_ctx.player_ty = 5;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            g_ctx.stair_exit_dir = DIR_DOWN;
            g_ctx.stair_exit_steps_left = 3;
            g_ctx.overworld_fade_in_alpha = 255;
            return 1;
        }
    } else if (g_ctx.current_map == MAP_CAVERNA) {
        if (CAVERNA_GRID[nty][ntx] == 'W') {
            // Retorna pelo portal azul da Caverna de volta para o Quarto
            g_ctx.current_map = MAP_QUARTO;
            g_ctx.player_tx = 11;
            g_ctx.player_ty = 5;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            g_ctx.stair_exit_steps_left = 0;
            g_ctx.overworld_fade_in_alpha = 255;
            return 1;
        }
    } else if (g_ctx.current_map == MAP_LABORATORIO) {
        if (nty == 13 && (ntx == 9 || ntx == 10)) {
            // Saindo do Laboratório -> surge no vão central das portas abertas, sai e fecha suavemente!
            play_sfx(SFX_DOOR);
            g_ctx.current_map = MAP_VILA;
            g_ctx.player_tx = 24;
            g_ctx.player_ty = 8;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            g_ctx.player_screen_x = 981.0f;
            update_camera();
            g_ctx.vila_door_anim_active = 2;
            g_ctx.vila_door_phase = DOOR_PHASE_EXIT_WALK_OUT;
            g_ctx.vila_door_frame = VILA_DOOR_FRAMES - 1;
            g_ctx.vila_door_timer = 0;
            g_ctx.vila_door_walk_frame = 0;
            g_ctx.vila_door_fade_alpha = 0;
            g_ctx.vila_door_entry_tx = 24;
            g_ctx.player_moving = 1;
            g_ctx.is_running = 0;
            g_ctx.player_walk_frame = 0;
            g_ctx.player_render_alpha = 80;
            g_ctx.overworld_fade_in_alpha = 220;
            return 1;
        }
    } else if (g_ctx.current_map == MAP_BOSQUE) {
        if (nty <= 1 && (ntx == 11 || ntx == 12)) {
            // Trilha do norte do Bosque -> Cidade Principal
            g_ctx.current_map = MAP_CIDADE;
            g_ctx.player_tx = (ntx == 11) ? 9 : 10;
            g_ctx.player_ty = 13;
            g_ctx.player_dir = DIR_UP;
            sync_player_screen_pos();
            return 1;
        } else if (nty >= 30 && (ntx == 13 || ntx == 14)) {
            // Saindo do Bosque pelo Sul -> entra na Vila Inicial pelo Norte (estrada de cima)
            g_ctx.current_map = MAP_VILA;
            g_ctx.player_tx = (ntx == 13) ? 15 : 16;
            g_ctx.player_ty = 2;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            return 1;
        }

        // Encontros Selvagens nos Gramados do Bosque (25% de chance por passo)
        if (is_tall_grass_tile(MAP_BOSQUE, ntx, nty)) {
            if (g_ctx.player_state.team_count == 0) {
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "PROF. CARVALHO: E perigoso ficar na grama alta sem um Lolomon! Va ao Laboratorio!");
                g_ctx.ovw_sub = OVW_SUB_DIALOG;
                return 1;
            }
            if ((rand() % 4) == 0) {
                int wild_id = roll_wild_grass_pokemon();
                int lvl = 5 + (rand() % 2);
                Pokemon wild_mon = create_creature_by_id(wild_id, lvl);
                start_overworld_battle(wild_mon, NULL, BG_FOREST, 1, 1);
                return 1;
            }
        }
    } else if (g_ctx.current_map == MAP_CIDADE) {
        if (nty == 4 && (ntx == 9 || ntx == 10)) {
            // Entrada direta no Ginasio de Terra (sem animacao de porta)
            play_sfx(SFX_DOOR);
            g_ctx.current_map = MAP_GINASIO;
            g_ctx.player_tx = ntx;
            g_ctx.player_ty = 12;
            g_ctx.player_dir = DIR_UP;
            sync_player_screen_pos();
            g_ctx.overworld_fade_in_alpha = 220;
            return 1;
        } else if (nty == 14 && (ntx == 9 || ntx == 10)) {
            g_ctx.current_map = MAP_BOSQUE;
            g_ctx.player_tx = (ntx == 9) ? 11 : 12;
            g_ctx.player_ty = 2;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            return 1;
        }
    } else if (g_ctx.current_map == MAP_GINASIO) {
        if (nty == 14 && (ntx == 9 || ntx == 10)) {
            // Saida direta do Ginasio de Terra para a Cidade (sem animacao de porta)
            play_sfx(SFX_DOOR);
            g_ctx.current_map = MAP_CIDADE;
            g_ctx.player_tx = ntx;
            g_ctx.player_ty = 5;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            g_ctx.overworld_fade_in_alpha = 220;
            return 1;
        }
    } else if (g_ctx.current_map == MAP_LOLOSTORE) {
        if (nty == 14 && (ntx == 9 || ntx == 10)) {
            // Saindo da Lolo Store -> surge no vao aberto (2,8), sai para (2,9) e porta azul fecha atras!
            play_sfx(SFX_DOOR);
            g_ctx.current_map = MAP_CIDADE;
            g_ctx.player_tx = 2;
            g_ctx.player_ty = 8;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            g_ctx.vila_door_anim_active = 3;
            g_ctx.vila_door_phase = DOOR_PHASE_EXIT_WALK_OUT;
            g_ctx.vila_door_frame = VILA_DOOR_FRAMES - 1;
            g_ctx.vila_door_timer = 0;
            g_ctx.vila_door_walk_frame = 0;
            g_ctx.vila_door_fade_alpha = 0;
            g_ctx.vila_door_entry_tx = 2;
            g_ctx.player_moving = 1;
            g_ctx.is_running = 0;
            g_ctx.player_walk_frame = 0;
            g_ctx.player_render_alpha = 80;
            g_ctx.overworld_fade_in_alpha = 220;
            return 1;
        }
    } else if (g_ctx.current_map == MAP_LOLOCENTER) {
        if (nty == 14 && (ntx == 9 || ntx == 10)) {
            // Saindo do Lolo Center -> surge no vao aberto (17,8), sai para (17,9) e porta rosa fecha atras!
            play_sfx(SFX_DOOR);
            g_ctx.current_map = MAP_CIDADE;
            g_ctx.player_tx = 17;
            g_ctx.player_ty = 8;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            g_ctx.vila_door_anim_active = 4;
            g_ctx.vila_door_phase = DOOR_PHASE_EXIT_WALK_OUT;
            g_ctx.vila_door_frame = VILA_DOOR_FRAMES - 1;
            g_ctx.vila_door_timer = 0;
            g_ctx.vila_door_walk_frame = 0;
            g_ctx.vila_door_fade_alpha = 0;
            g_ctx.vila_door_entry_tx = 17;
            g_ctx.player_moving = 1;
            g_ctx.is_running = 0;
            g_ctx.player_walk_frame = 0;
            g_ctx.player_render_alpha = 80;
            g_ctx.overworld_fade_in_alpha = 220;
            return 1;
        }
    }

    return 0;
}

static int is_lab_cutscene_locking_input(void) {
    return (g_ctx.app_mode == APP_MODE_OVERWORLD &&
            ((g_ctx.current_map == MAP_LABORATORIO &&
              (g_ctx.lab_intro_phase == LAB_INTRO_WAIT_FADE ||
               g_ctx.lab_intro_phase == LAB_INTRO_EXCLAMATION ||
               g_ctx.lab_intro_phase == LAB_INTRO_WALK_TO_PROF)) ||
             g_ctx.stair_exit_steps_left > 0));
}

static void start_lab_intro_chat(void) {
    const char* p_name = (g_ctx.player_gender == GENDER_MALE) ? "Bruno" : "Bianca";
    memset(g_ctx.ovw_dialog_speaker, 0, sizeof(g_ctx.ovw_dialog_speaker));

    snprintf(g_ctx.ovw_dialog_queue[0], sizeof(g_ctx.ovw_dialog_queue[0]),
             "Ola, %s! Que alegria receber voce no meu Laboratorio! Hoje finalmente comeca a sua jornada pelo mundo dos Lolomons!",
             p_name);
    g_ctx.ovw_dialog_speaker[0] = 1;

    snprintf(g_ctx.ovw_dialog_queue[1], sizeof(g_ctx.ovw_dialog_queue[1]),
             "Oi, Prof. Carvalho! Eu esperei muito por esse dia! Quais Lolomons o senhor trouxe para a escolha?");
    g_ctx.ovw_dialog_speaker[1] = 2;

    snprintf(g_ctx.ovw_dialog_queue[2], sizeof(g_ctx.ovw_dialog_queue[2]),
             "Logo atras de mim estao tres especies raras em estase: PLANTA (esquerda), FOGO (centro) e AGUA (direita).");
    g_ctx.ovw_dialog_speaker[2] = 1;

    snprintf(g_ctx.ovw_dialog_queue[3], sizeof(g_ctx.ovw_dialog_queue[3]),
             "Incrivel! Posso passar ai pelo lado e observar cada capsula de perto antes de decidir qual levar?");
    g_ctx.ovw_dialog_speaker[3] = 2;

    snprintf(g_ctx.ovw_dialog_queue[4], sizeof(g_ctx.ovw_dialog_queue[4]),
             "Claro! Contorne aqui, chegue em PLANTA, FOGO ou AGUA na bancada e aperte [ESPACO/ENTER] para analisar um por um!");
    g_ctx.ovw_dialog_speaker[4] = 1;

    g_ctx.ovw_dialog_queue_count = 5;
    g_ctx.ovw_dialog_queue_idx = 0;
    g_ctx.ovw_dialog_on_complete = 1;
    g_ctx.ovw_pending_battle = 0;
    snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog), "%s", g_ctx.ovw_dialog_queue[0]);
    g_ctx.ovw_sub = OVW_SUB_DIALOG;
}

// Inicia um passo suave de 1 tile na direção (dx, dy)
static int start_player_step(int dx, int dy, PlayerDir new_dir) {
    if (g_ctx.ovw_sub != OVW_SUB_NONE || g_ctx.map_transition_active || g_ctx.battle_transition_pending) return 0;
    if (g_ctx.vila_door_anim_active > 0 || g_ctx.overworld_fade_in_alpha > 120) return 0;
    if (is_lab_cutscene_locking_input()) return 0;
    if (g_ctx.player_moving) return 0;

    g_ctx.player_dir = new_dir;

    // Na Vila Inicial, tentar caminhar PARA CIMA na frente de uma porta abre a porta primeiro antes de entrar
    if (g_ctx.current_map == MAP_VILA && dy == -1 && g_ctx.player_ty == 9) {
        if (g_ctx.player_tx == 8) {
            start_vila_door_entry(1, MAP_CASA, 8);
            return 1;
        }
        if (g_ctx.player_tx == 24 || g_ctx.player_tx == 25) {
            start_vila_door_entry(2, MAP_LABORATORIO, g_ctx.player_tx);
            return 1;
        }
    }
    // Na Cidade do Ginasio, Lolo Store (2,8) e Lolo Center (17,8) abrem a porta animada antes de entrar (Ginasio entra direto sem animacao)
    if (g_ctx.current_map == MAP_CIDADE && dy == -1 && g_ctx.player_ty == 9) {
        if (g_ctx.player_tx == 2) {
            start_vila_door_entry(3, MAP_LOLOSTORE, 2);
            return 1;
        }
        if (g_ctx.player_tx == 17) {
            start_vila_door_entry(4, MAP_LOLOCENTER, 17);
            return 1;
        }
    }

    // No Quarto apos derrotar o Ginasio, caminhar PARA CIMA no guarda-roupa aberto atravessa o portal para a Caverna do Giralolo
    if (g_ctx.current_map == MAP_QUARTO && g_ctx.gym_leader_defeated &&
        dy == -1 && g_ctx.player_ty == 5 && (g_ctx.player_tx == 11 || g_ctx.player_tx == 12)) {
        play_sfx(SFX_DOOR);
        g_ctx.current_map = MAP_CAVERNA;
        g_ctx.player_tx = 13;
        g_ctx.player_ty = 27;
        g_ctx.player_dir = DIR_UP;
        sync_player_screen_pos();
        g_ctx.stair_exit_steps_left = 0;
        g_ctx.overworld_fade_in_alpha = 255;
        return 1;
    }

    // Na Caverna, caminhar PARA BAIXO em direcao ao armario (parte inferior) leva de volta ao Quarto
    if (g_ctx.current_map == MAP_CAVERNA && dy == 1 &&
        g_ctx.player_ty == 27 && g_ctx.player_tx >= 12 && g_ctx.player_tx <= 14) {
        play_sfx(SFX_DOOR);
        g_ctx.current_map = MAP_QUARTO;
        g_ctx.player_tx = 11;
        g_ctx.player_ty = 5;
        g_ctx.player_dir = DIR_DOWN;
        sync_player_screen_pos();
        g_ctx.stair_exit_steps_left = 0;
        g_ctx.overworld_fade_in_alpha = 255;
        return 1;
    }

    int ntx = g_ctx.player_tx + dx;
    int nty = g_ctx.player_ty + dy;

    if (!is_tile_walkable(g_ctx.current_map, ntx, nty)) {
        // Colisão com obstáculo: apenas vira para a direção mantendo pose estática
        g_ctx.player_walk_frame = 0;
        return 0;
    }

    // Inicia movimento suave entre tiles + passo leve alternado (pé esquerdo / direito)
    g_ctx.player_moving = 1;
    play_sfx((g_ctx.walk_anim_cycle & 1) ? SFX_STEP_R : SFX_STEP_L);
    g_ctx.player_start_tx = g_ctx.player_tx;
    g_ctx.player_start_ty = g_ctx.player_ty;
    g_ctx.player_target_tx = ntx;
    g_ctx.player_target_ty = nty;
    g_ctx.move_step_frame = 0;

    // Detecta corrida: Shift, X, ou K pressionados
    int running = (GetAsyncKeyState(VK_SHIFT) & 0x8000) ||
                  (GetAsyncKeyState('X') & 0x8000) ||
                  (GetAsyncKeyState('K') & 0x8000);
    g_ctx.is_running = running ? 1 : 0;

    // Locomoção humana bilateral autêntica com ciclo de 8 poses:
    // Caminhada: 20 frames por tile (2.0 pixels/frame exatos -> 2 passadas naturais de 20px por tile)
    // Corrida: 10 frames por tile (4.0 pixels/frame exatos -> passada atlética veloz com fases aéreas)
    g_ctx.max_step_frames = g_ctx.is_running ? 10 : 20;

    // Inicia no início do ciclo (Pose 0)
    g_ctx.player_walk_frame = 0;

    return 1;
}

// Verifica se alguma tecla de movimento está sendo mantida pressionada para encadear passos
static void check_continuous_input(void) {
    if (g_ctx.ovw_sub != OVW_SUB_NONE || g_ctx.map_transition_active || g_ctx.battle_transition_pending) return;
    if (g_ctx.vila_door_anim_active > 0 || g_ctx.overworld_fade_in_alpha > 120) return;
    if (is_lab_cutscene_locking_input()) return;
    if (g_ctx.player_moving) return;

    if ((GetAsyncKeyState(VK_UP) & 0x8000) || (GetAsyncKeyState('W') & 0x8000)) {
        start_player_step(0, -1, DIR_UP);
    } else if ((GetAsyncKeyState(VK_DOWN) & 0x8000) || (GetAsyncKeyState('S') & 0x8000)) {
        start_player_step(0, 1, DIR_DOWN);
    } else if ((GetAsyncKeyState(VK_LEFT) & 0x8000) || (GetAsyncKeyState('A') & 0x8000)) {
        start_player_step(-1, 0, DIR_LEFT);
    } else if ((GetAsyncKeyState(VK_RIGHT) & 0x8000) || (GetAsyncKeyState('D') & 0x8000)) {
        start_player_step(1, 0, DIR_RIGHT);
    }
}

// Atualiza a interpolação suave da caminhada/corrida a cada frame do loop principal (~60 FPS)
static void update_overworld_movement(void) {
    // Fade-in suave ao chegar em um mapa interno ou retornar à Vila
    if (g_ctx.overworld_fade_in_alpha > 0) {
        g_ctx.overworld_fade_in_alpha -= 22;
        if (g_ctx.overworld_fade_in_alpha < 0) g_ctx.overworld_fade_in_alpha = 0;
    }

    // Coreografia completa das portas (Vila Inicial + Lolo Store e Lolo Center na Cidade)
    if ((g_ctx.current_map == MAP_VILA || g_ctx.current_map == MAP_CIDADE) && g_ctx.vila_door_anim_active > 0) {
        if (g_ctx.vila_door_phase == DOOR_PHASE_OPENING) {
            // Fase 1: Jogador parado fora em ty=9 enquanto a porta abre suavemente (0 -> 5)
            g_ctx.player_moving = 0;
            g_ctx.player_walk_frame = 0;
            g_ctx.player_render_alpha = 255;
            g_ctx.vila_door_timer++;
            if (g_ctx.vila_door_frame < VILA_DOOR_FRAMES - 1) {
                if (g_ctx.vila_door_timer >= 3) {
                    g_ctx.vila_door_timer = 0;
                    g_ctx.vila_door_frame++;
                }
            } else if (g_ctx.vila_door_timer >= 4) {
                // Porta totalmente aberta! Agora o jogador dá o passo para dentro
                g_ctx.vila_door_phase = DOOR_PHASE_WALK_IN;
                g_ctx.vila_door_timer = 0;
                g_ctx.vila_door_walk_frame = 0;
                g_ctx.player_moving = 1;
            }
        } else if (g_ctx.vila_door_phase == DOOR_PHASE_WALK_IN) {
            // Fase 2: Porta permanece aberta (frame 5) e jogador caminha suavemente para o vão interno
            g_ctx.vila_door_frame = VILA_DOOR_FRAMES - 1;
            g_ctx.vila_door_walk_frame++;
            float t = (float)g_ctx.vila_door_walk_frame / 18.0f;
            if (t > 1.0f) t = 1.0f;

            float start_x = (float)(g_ctx.vila_door_entry_tx * TILE_SIZE);
            float target_x = (g_ctx.vila_door_anim_active == 2) ? 981.0f : start_x;
            float t_center = (t < 0.7f) ? (t / 0.7f) : 1.0f;
            float start_y = (float)(9 * TILE_SIZE - 16); // 344
            float target_y = (g_ctx.vila_door_anim_active == 2) ? 302.0f : 305.0f;

            g_ctx.player_screen_x = start_x + (target_x - start_x) * t_center;
            g_ctx.player_screen_y = start_y + (target_y - start_y) * t;
            update_camera();

            int anim_f = (int)(t * 8.0f);
            if (anim_f < 0) anim_f = 0;
            if (anim_f > 7) anim_f = 7;
            g_ctx.player_walk_frame = anim_f;

            if (t > 0.45f) {
                float ft = (t - 0.45f) / 0.55f;
                int a = 255 - (int)(225.0f * ft);
                if (a < 30) a = 30;
                g_ctx.player_render_alpha = a;
            } else {
                g_ctx.player_render_alpha = 255;
            }

            if (g_ctx.vila_door_walk_frame >= 18) {
                g_ctx.player_moving = 0;
                g_ctx.player_walk_frame = 0;
                g_ctx.player_render_alpha = 0;
                g_ctx.vila_door_phase = DOOR_PHASE_FADE_OUT;
                g_ctx.vila_door_fade_alpha = 0;
            }
        } else if (g_ctx.vila_door_phase == DOOR_PHASE_FADE_OUT) {
            // Fase 3: Escurecimento suave para preto e entrada no mapa interno
            g_ctx.player_render_alpha = 0;
            g_ctx.vila_door_fade_alpha += 26;
            if (g_ctx.vila_door_fade_alpha >= 255) {
                int target = g_ctx.vila_door_target_map;
                g_ctx.vila_door_anim_active = 0;
                g_ctx.vila_door_phase = DOOR_PHASE_NONE;
                g_ctx.vila_door_frame = 0;
                g_ctx.vila_door_timer = 0;
                g_ctx.vila_door_walk_frame = 0;
                g_ctx.vila_door_fade_alpha = 0;
                g_ctx.player_render_alpha = 255;
                g_ctx.overworld_fade_in_alpha = 255;
                if (target == MAP_CASA) {
                    g_ctx.current_map = MAP_CASA;
                    g_ctx.player_tx = 9;
                    g_ctx.player_ty = 12;
                    g_ctx.player_dir = DIR_UP;
                    sync_player_screen_pos();
                } else if (target == MAP_LABORATORIO) {
                    g_ctx.current_map = MAP_LABORATORIO;
                    g_ctx.player_tx = 9;
                    g_ctx.player_ty = 12;
                    g_ctx.player_dir = DIR_UP;
                    sync_player_screen_pos();
                    g_ctx.ovw_dialog_queue_count = 0;
                    g_ctx.ovw_dialog_queue_idx = 0;
                    g_ctx.ovw_dialog_on_complete = 0;
                    memset(g_ctx.ovw_dialog_speaker, 0, sizeof(g_ctx.ovw_dialog_speaker));
                    g_ctx.ovw_sub = OVW_SUB_NONE;
                    if (g_ctx.player_state.team_count == 0 && !g_ctx.lab_prof_chat_done) {
                        g_ctx.lab_intro_phase = LAB_INTRO_WAIT_FADE;
                        g_ctx.lab_intro_timer = 0;
                        g_ctx.lab_intro_walk_steps_left = 0;
                    } else {
                        g_ctx.lab_intro_phase = LAB_INTRO_NONE;
                    }
                } else if (target == MAP_LOLOSTORE) {
                    g_ctx.current_map = MAP_LOLOSTORE;
                    g_ctx.player_tx = 9;
                    g_ctx.player_ty = 12;
                    g_ctx.player_dir = DIR_UP;
                    sync_player_screen_pos();
                } else if (target == MAP_LOLOCENTER) {
                    g_ctx.current_map = MAP_LOLOCENTER;
                    g_ctx.player_tx = 9;
                    g_ctx.player_ty = 12;
                    g_ctx.player_dir = DIR_UP;
                    sync_player_screen_pos();
                }
            }
        } else if (g_ctx.vila_door_phase == DOOR_PHASE_EXIT_WALK_OUT) {
            // Fase 4 (Saída): Porta já aberta, jogador dá 1 passo para fora (ty=8 -> ty=9)
            g_ctx.vila_door_frame = VILA_DOOR_FRAMES - 1;
            g_ctx.vila_door_walk_frame++;
            float t = (float)g_ctx.vila_door_walk_frame / 18.0f;
            if (t > 1.0f) t = 1.0f;

            float start_x = (g_ctx.vila_door_anim_active == 2) ? 981.0f : (float)(g_ctx.vila_door_entry_tx * TILE_SIZE);
            float target_x = (float)(g_ctx.vila_door_entry_tx * TILE_SIZE);
            float start_y = (g_ctx.vila_door_anim_active == 2) ? 302.0f : 305.0f;
            float target_y = (float)(9 * TILE_SIZE - 16); // 344

            g_ctx.player_screen_x = start_x + (target_x - start_x) * t;
            g_ctx.player_screen_y = start_y + (target_y - start_y) * t;
            update_camera();

            int anim_f = (int)(t * 8.0f);
            if (anim_f < 0) anim_f = 0;
            if (anim_f > 7) anim_f = 7;
            g_ctx.player_walk_frame = anim_f;

            if (t < 0.45f) {
                g_ctx.player_render_alpha = 80 + (int)((175.0f * t) / 0.45f);
            } else {
                g_ctx.player_render_alpha = 255;
            }

            if (g_ctx.vila_door_walk_frame >= 18) {
                g_ctx.player_tx = g_ctx.vila_door_entry_tx;
                g_ctx.player_ty = 9;
                g_ctx.player_dir = DIR_DOWN;
                sync_player_screen_pos();
                g_ctx.player_moving = 0;
                g_ctx.player_walk_frame = 0;
                g_ctx.player_render_alpha = 255;
                g_ctx.vila_door_phase = DOOR_PHASE_EXIT_CLOSING;
                g_ctx.vila_door_timer = 0;
            }
        } else if (g_ctx.vila_door_phase == DOOR_PHASE_EXIT_CLOSING) {
            // Fase 5 (Saída): Porta fecha suavemente atrás do jogador (5 -> 0)
            g_ctx.player_moving = 0;
            g_ctx.player_walk_frame = 0;
            g_ctx.player_render_alpha = 255;
            g_ctx.vila_door_timer++;
            if (g_ctx.vila_door_timer >= 3) {
                g_ctx.vila_door_timer = 0;
                g_ctx.vila_door_frame--;
                if (g_ctx.vila_door_frame <= 0) {
                    g_ctx.vila_door_anim_active = 0;
                    g_ctx.vila_door_phase = DOOR_PHASE_NONE;
                    g_ctx.vila_door_frame = 0;
                }
            }
        }
        return;
    }

    // Cutscene inicial automática no Laboratório: (!) no Prof. Carvalho -> caminha até ele -> chat
    if (g_ctx.current_map == MAP_LABORATORIO &&
        (g_ctx.lab_intro_phase == LAB_INTRO_WAIT_FADE ||
         g_ctx.lab_intro_phase == LAB_INTRO_EXCLAMATION ||
         g_ctx.lab_intro_phase == LAB_INTRO_WALK_TO_PROF)) {
        if (g_ctx.lab_intro_phase == LAB_INTRO_WAIT_FADE) {
            g_ctx.player_moving = 0;
            g_ctx.player_walk_frame = 0;
            if (g_ctx.overworld_fade_in_alpha <= 60) {
                g_ctx.lab_intro_phase = LAB_INTRO_EXCLAMATION;
                g_ctx.lab_intro_timer = 0;
            }
        } else if (g_ctx.lab_intro_phase == LAB_INTRO_EXCLAMATION) {
            g_ctx.player_moving = 0;
            g_ctx.player_walk_frame = 0;
            g_ctx.lab_intro_timer++;
            if (g_ctx.lab_intro_timer >= 34) {
                g_ctx.lab_intro_phase = LAB_INTRO_WALK_TO_PROF;
                g_ctx.lab_intro_walk_steps_left = 2;
                g_ctx.player_moving = 1;
                g_ctx.player_dir = DIR_UP;
                g_ctx.is_running = 0;
                g_ctx.player_start_tx = g_ctx.player_tx;
                g_ctx.player_start_ty = g_ctx.player_ty;
                g_ctx.player_target_tx = g_ctx.player_tx;
                g_ctx.player_target_ty = g_ctx.player_ty - 1;
                g_ctx.move_step_frame = 0;
                g_ctx.max_step_frames = 14;
                g_ctx.player_walk_frame = 0;
            }
        } else if (g_ctx.lab_intro_phase == LAB_INTRO_WALK_TO_PROF) {
            g_ctx.move_step_frame++;
            float t = (float)g_ctx.move_step_frame / (float)g_ctx.max_step_frames;
            if (t > 1.0f) t = 1.0f;

            float start_px = (float)(g_ctx.player_start_tx * TILE_SIZE);
            float start_py = (float)(g_ctx.player_start_ty * TILE_SIZE - 16);
            float target_px = (float)(g_ctx.player_target_tx * TILE_SIZE);
            float target_py = (float)(g_ctx.player_target_ty * TILE_SIZE - 16);
            g_ctx.player_screen_x = start_px + (target_px - start_px) * t;
            g_ctx.player_screen_y = start_py + (target_py - start_py) * t;
            update_camera();

            int anim_f = (int)(t * 8.0f);
            if (anim_f < 0) anim_f = 0;
            if (anim_f > 7) anim_f = 7;
            g_ctx.player_walk_frame = anim_f;

            if (g_ctx.move_step_frame >= g_ctx.max_step_frames) {
                g_ctx.player_tx = g_ctx.player_target_tx;
                g_ctx.player_ty = g_ctx.player_target_ty;
                sync_player_screen_pos();
                g_ctx.walk_anim_cycle++;
                g_ctx.lab_intro_walk_steps_left--;
                if (g_ctx.lab_intro_walk_steps_left > 0) {
                    g_ctx.player_moving = 1;
                    g_ctx.player_start_tx = g_ctx.player_tx;
                    g_ctx.player_start_ty = g_ctx.player_ty;
                    g_ctx.player_target_tx = g_ctx.player_tx;
                    g_ctx.player_target_ty = g_ctx.player_ty - 1;
                    g_ctx.move_step_frame = 0;
                    g_ctx.player_walk_frame = 0;
                } else {
                    g_ctx.player_moving = 0;
                    g_ctx.player_walk_frame = 0;
                    g_ctx.player_dir = DIR_UP;
                    g_ctx.lab_intro_phase = LAB_INTRO_CHATTING;
                    start_lab_intro_chat();
                }
            }
        }
        return;
    }

    // Animacao automatica ao sair da escada: caminha suavemente na direcao em que o jogador esta indo
    if ((g_ctx.current_map == MAP_CASA || g_ctx.current_map == MAP_QUARTO) &&
        g_ctx.stair_exit_steps_left > 0) {
        if (g_ctx.overworld_fade_in_alpha > 100) {
            g_ctx.player_moving = 0;
            g_ctx.player_walk_frame = 0;
            return;
        }
        if (!g_ctx.player_moving) {
            int sdy = (g_ctx.stair_exit_dir == DIR_DOWN) ? 1 : -1;
            g_ctx.player_moving = 1;
            g_ctx.player_dir = g_ctx.stair_exit_dir;
            g_ctx.is_running = 0;
            g_ctx.player_start_tx = g_ctx.player_tx;
            g_ctx.player_start_ty = g_ctx.player_ty;
            g_ctx.player_target_tx = g_ctx.player_tx;
            g_ctx.player_target_ty = g_ctx.player_ty + sdy;
            g_ctx.move_step_frame = 0;
            g_ctx.max_step_frames = 14;
            g_ctx.player_walk_frame = 0;
        } else {
            g_ctx.move_step_frame++;
            float t = (float)g_ctx.move_step_frame / (float)g_ctx.max_step_frames;
            if (t > 1.0f) t = 1.0f;

            float start_px = (float)(g_ctx.player_start_tx * TILE_SIZE);
            float start_py = (float)(g_ctx.player_start_ty * TILE_SIZE - 16);
            float target_px = (float)(g_ctx.player_target_tx * TILE_SIZE);
            float target_py = (float)(g_ctx.player_target_ty * TILE_SIZE - 16);
            g_ctx.player_screen_x = start_px + (target_px - start_px) * t;
            g_ctx.player_screen_y = start_py + (target_py - start_py) * t;
            update_camera();

            int anim_f = (int)(t * 8.0f);
            if (anim_f < 0) anim_f = 0;
            if (anim_f > 7) anim_f = 7;
            g_ctx.player_walk_frame = anim_f;

            if (g_ctx.move_step_frame >= g_ctx.max_step_frames) {
                g_ctx.player_tx = g_ctx.player_target_tx;
                g_ctx.player_ty = g_ctx.player_target_ty;
                sync_player_screen_pos();
                g_ctx.walk_anim_cycle++;
                g_ctx.stair_exit_steps_left--;
                if (g_ctx.stair_exit_steps_left > 0) {
                    int sdy = (g_ctx.stair_exit_dir == DIR_DOWN) ? 1 : -1;
                    g_ctx.player_moving = 1;
                    g_ctx.player_start_tx = g_ctx.player_tx;
                    g_ctx.player_start_ty = g_ctx.player_ty;
                    g_ctx.player_target_tx = g_ctx.player_tx;
                    g_ctx.player_target_ty = g_ctx.player_ty + sdy;
                    g_ctx.move_step_frame = 0;
                    g_ctx.player_walk_frame = 0;
                } else {
                    g_ctx.player_moving = 0;
                    g_ctx.player_walk_frame = 0;
                }
            }
        }
        return;
    }

    if (g_ctx.ovw_sub != OVW_SUB_NONE || g_ctx.map_transition_active || g_ctx.battle_transition_pending) {
        if (g_ctx.player_moving) {
            sync_player_screen_pos();
            g_ctx.player_walk_frame = 0;
        }
        return;
    }

    if (g_ctx.player_moving) {
        g_ctx.move_step_frame++;
        float t = (float)g_ctx.move_step_frame / (float)g_ctx.max_step_frames;
        if (t > 1.0f) t = 1.0f;

        float start_px = (float)(g_ctx.player_start_tx * TILE_SIZE);
        float start_py = (float)(g_ctx.player_start_ty * TILE_SIZE - 16);
        float target_px = (float)(g_ctx.player_target_tx * TILE_SIZE);
        float target_py = (float)(g_ctx.player_target_ty * TILE_SIZE - 16);

        g_ctx.player_screen_x = start_px + (target_px - start_px) * t;
        g_ctx.player_screen_y = start_py + (target_py - start_py) * t;
        update_camera();

        // Ciclo biomecânico contínuo e dinâmico de 8 frames (0..7) durante a passada:
        // Ambos os pés e braços alternam dinamicamente a cada passo (passada esquerda -> passada direita)
        int anim_f = (int)(t * 8.0f);
        if (anim_f < 0) anim_f = 0;
        if (anim_f > 7) anim_f = 7;
        g_ctx.player_walk_frame = anim_f;

        if (g_ctx.move_step_frame >= g_ctx.max_step_frames) {
            // Pouso final no centro do tile de destino
            g_ctx.player_tx = g_ctx.player_target_tx;
            g_ctx.player_ty = g_ctx.player_target_ty;
            sync_player_screen_pos();
            g_ctx.walk_anim_cycle++; // Alterna perna na passada seguinte
            g_ctx.care_step_accum++;
            if (g_ctx.care_step_accum >= 12) {
                g_ctx.care_step_accum = 0;
                for (int ci = 0; ci < g_ctx.player_state.team_count && ci < MAX_TEAM; ci++) {
                    if (g_ctx.care_stats[ci].hunger > 15)    g_ctx.care_stats[ci].hunger--;
                    if (g_ctx.care_stats[ci].hygiene > 15)   g_ctx.care_stats[ci].hygiene--;
                    if (g_ctx.care_stats[ci].affection > 15) g_ctx.care_stats[ci].affection--;
                }
            }
            g_ctx.player_walk_frame = 0;
            g_ctx.player_moving = 0;

            int triggered = check_overworld_tile_triggers();
            if (triggered) {
                return;
            }

            // Encadeamento contínuo se a tecla continuar pressionada
            check_continuous_input();
        }
    } else {
        // Quando parado, verifica se alguma tecla começou a ser pressionada
        check_continuous_input();
    }
}

// Move o jogador em 1 tile (acionado por evento de tecla ou clique)
static void move_overworld_player(int dx, int dy, PlayerDir new_dir) {
    if (!g_ctx.player_moving) {
        start_player_step(dx, dy, new_dir);
    }
}

// Interação com o tile à frente (ou adjacente) usando ESPAÇO / ENTER / E
static void trigger_overworld_interaction(void) {
    if (g_ctx.map_transition_active || g_ctx.player_moving || g_ctx.vila_door_anim_active > 0 || g_ctx.overworld_fade_in_alpha > 120) return;
    if (is_lab_cutscene_locking_input()) return;
    if (g_ctx.ovw_sub == OVW_SUB_DIALOG) {
        if (g_ctx.ovw_dialog_queue_count > 0 && (g_ctx.ovw_dialog_queue_idx + 1) < g_ctx.ovw_dialog_queue_count) {
            g_ctx.ovw_dialog_queue_idx++;
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog), "%s",
                     g_ctx.ovw_dialog_queue[g_ctx.ovw_dialog_queue_idx]);
            return;
        }
        int on_done = g_ctx.ovw_dialog_on_complete;
        g_ctx.ovw_dialog_queue_count = 0;
        g_ctx.ovw_dialog_queue_idx = 0;
        g_ctx.ovw_dialog_on_complete = 0;
        memset(g_ctx.ovw_dialog_speaker, 0, sizeof(g_ctx.ovw_dialog_speaker));
        if (on_done == 1) {
            g_ctx.lab_prof_chat_done = 1;
            g_ctx.lab_intro_phase = LAB_INTRO_NONE;
        }
        if (g_ctx.ovw_pending_battle > 0) {
            launch_pending_overworld_battle(g_ctx.ovw_pending_battle);
        } else {
            g_ctx.ovw_sub = OVW_SUB_NONE;
        }
        return;
    }
    if (g_ctx.ovw_sub != OVW_SUB_NONE) return;

    int ftx = g_ctx.player_tx;
    int fty = g_ctx.player_ty;
    if (g_ctx.player_dir == DIR_UP)    fty--;
    if (g_ctx.player_dir == DIR_DOWN)  fty++;
    if (g_ctx.player_dir == DIR_LEFT)  ftx--;
    if (g_ctx.player_dir == DIR_RIGHT) ftx++;

    if (g_ctx.current_map == MAP_VILA) {
        if (ftx == 8 && (fty == 7 || fty == 8) && g_ctx.player_ty == 9) {
            // Entrar na Casa da Mãe ao interagir com a porta (abre primeiro, depois entra)
            start_vila_door_entry(1, MAP_CASA, 8);
            return;
        } else if ((ftx == 24 || ftx == 25) && (fty == 7 || fty == 8) && g_ctx.player_ty == 9) {
            // Entrar no Laboratório ao interagir com as portas de vidro (abre primeiro, depois entra)
            start_vila_door_entry(2, MAP_LABORATORIO, g_ctx.player_tx);
            return;
        } else if ((ftx == 7 || ftx == 8) && fty == 9) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "PLACA: Casa da Mae - Entre pela porta para descansar e recuperar o HP e PP do seu time!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if ((ftx == 22 || ftx == 23) && fty == 9) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "PLACA: Laboratorio Lolomon do Prof. Carvalho - Pesquisa dos 11 Lolomons Oficiais AOC.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (abs(g_ctx.player_tx - 17) + abs(g_ctx.player_ty - 10) <= 1) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "MORADOR: Siga pela estrada ao NORTE para entrar no Bosque! La voce encontra criaturas selvagens e chega na Cidade!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if ((g_ctx.player_ty == 12 && fty >= 13 && ftx >= 4 && ftx <= 27) ||
                   (g_ctx.player_ty >= 12 && g_ctx.player_ty <= 15 && (g_ctx.player_tx == 15 || g_ctx.player_tx == 16) &&
                    (fty >= 16 || ftx <= 14 || ftx >= 17))) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "LAGO DA VILA: As aguas calmas e cristalinas refletem o ceu azul. Pequenas criaturas aquaticas descansam sobre as vitorias-regias.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx == 21 && (fty == 7 || fty == 8)) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "JANELA DO LABORATORIO: Da para ver os computadores e instrumentos de analise do Prof. Carvalho!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx == 26 && (fty == 7 || fty == 8)) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "JANELA DO LABORATORIO: Diversas pocoes, antidotos e livros de biologia estao organizados nas prateleiras.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        }
    } else if (g_ctx.current_map == MAP_CASA) {
        if (abs(g_ctx.player_tx - 11) + abs(g_ctx.player_ty - 6) <= 1) {
            if (g_ctx.player_state.team_count > 0) {
                heal_player_team(&g_ctx.player_state);
                g_ctx.player = g_ctx.player_state.team[g_ctx.player_state.active_idx];
                if (g_ctx.gym_leader_defeated) {
                    const char* champ_phrase = (g_ctx.player_gender == GENDER_FEMALE) ? "da minha campea" : "do meu campeao";
                    snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                             "Que orgulho %s do Ginasio de Terra! Todos os seus Lolomons foram restaurados a 100%% de HP e PP! Alias... ouvi uma ventania estranha vindo do guarda-roupa la em cima!",
                             champ_phrase);
                } else {
                    snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                             "Descanse um pouco, meu amor! Pronto: todos os seus Lolomons estao com 100%% de HP e PP restaurados!");
                }
            } else {
                const char* p_name = (g_ctx.player_gender == GENDER_MALE) ? "Bruno" : "Bianca";
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "Boa sorte no Laboratorio do Prof. Carvalho, %s! Ele fica logo a direita aqui na Vila e esta com os tres primeiros Lolomons te esperando!",
                         p_name);
            }
            g_ctx.ovw_dialog_queue_count = 1;
            g_ctx.ovw_dialog_queue_idx = 0;
            g_ctx.ovw_dialog_speaker[0] = 3;
            g_ctx.ovw_dialog_on_complete = 0;
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 5 && ftx <= 7 && fty == 4) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "TV DA SALA: Passa um documentario sobre mestres Lolomon na televisao! Hora de construir sua propria lenda!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if ((ftx == 3 || ftx == 4) && fty == 4) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "ESTANTE DA SALA: Albuns de fotos da familia e enciclopedias ilustradas dos Lolomons da regiao.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 11 && ftx <= 16 && fty == 4) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "COZINHA: O cheirinho da comida caseira da sua mae deixa qualquer treinador pronto para outra!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if ((ftx == 17 || ftx == 18) && fty == 4) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "GELADEIRA: Sucos naturais, frutas frescas e agua gelada para voce e seus Lolomons.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if ((ftx >= 5 && ftx <= 8 && (fty == 7 || fty == 8)) || (ftx == 10 && fty == 9)) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "SALA DE ESTAR: O sofa azul e o tapete deixam a casa super aconchegante.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 13 && ftx <= 16 && fty >= 8 && fty <= 10) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "MESA DE JANTAR: Uma refeicao fresquinha acabou de ser preparada aqui!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        }
    } else if (g_ctx.current_map == MAP_QUARTO) {
        if ((ftx == 11 || ftx == 12) && fty == 4) {
            if (g_ctx.gym_leader_defeated) {
                // Entra pelo portal aberto no guarda-roupa rumo a Caverna Secreta do Giralolo
                g_ctx.current_map = MAP_CAVERNA;
                g_ctx.player_tx = 13;
                g_ctx.player_ty = 27;
                g_ctx.player_dir = DIR_UP;
                sync_player_screen_pos();
                g_ctx.stair_exit_steps_left = 0;
                g_ctx.overworld_fade_in_alpha = 255;
            } else {
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "GUARDA-ROUPA MISTERIOSO: As portas estao seladas por uma estranha energia... Derrote o Lider do Ginasio de Terra primeiro para desvendar esse segredo!");
                g_ctx.ovw_sub = OVW_SUB_DIALOG;
            }
        } else if (ftx >= 16 && ftx <= 18 && fty >= 4 && fty <= 7) {
            if (g_ctx.player_state.team_count > 0) {
                heal_player_team(&g_ctx.player_state);
                g_ctx.player = g_ctx.player_state.team[g_ctx.player_state.active_idx];
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "SUA CAMA: Voce tirou um cochilo revigorante! Todos os seus Lolomons recuperaram 100%% de HP e PP!");
            } else {
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "SUA CAMA: Lencois estrelados bem arrumados. Desca as escadas a esquerda para explorar a Vila e visitar o Laboratorio!");
            }
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 1 && ftx <= 3 && fty >= 11) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "PC DO QUARTO: Projeto Lolomon - AOC rodando firme! Salve seu progresso pelo MENU [ENTER] sempre que quiser.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 4 && ftx <= 6 && fty >= 11) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "AQUARIO: Peixinhos coloridos nadam em paz iluminando o canto do quarto.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 7 && ftx <= 10 && (fty == 4 || fty == 7)) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "CANTINHO GAMER: TV, pufs confortaveis e dois controles prontos para jogar com os amigos!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if ((ftx == 5 || ftx == 6) && fty == 4) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "ESTANTE DE LIVROS: Colecao de manuais sobre Lolomons selvagens e taticas de batalha.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 16 && ftx <= 18 && (fty == 8 || fty == 9)) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "BAU E BOLA DE FUTEBOL: Lembrancas e equipamentos esportivos organizados ao lado da cama.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        }
    } else if (g_ctx.current_map == MAP_CAVERNA) {
        int in_cav_bounds = (ftx >= 0 && ftx < 24 && fty >= 0 && fty < 32);
        if (!g_ctx.giralolo_done &&
            ((in_cav_bounds && CAVERNA_GRID[fty][ftx] == 'G') || (abs(g_ctx.player_tx - 14) + abs(g_ctx.player_ty - 4) <= 1))) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "GIRALOLO! O lendario sabio mistico da Caverna dos Cristais despertou com poder maximo (Nivel 13)! Prepare suas Capsulas AOC para captura-lo!");
            g_ctx.ovw_pending_battle = 7;
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (in_cav_bounds && CAVERNA_GRID[fty][ftx] == 'W') {
            g_ctx.current_map = MAP_QUARTO;
            g_ctx.player_tx = 11;
            g_ctx.player_ty = 5;
            g_ctx.player_dir = DIR_DOWN;
            sync_player_screen_pos();
            g_ctx.stair_exit_steps_left = 0;
            g_ctx.overworld_fade_in_alpha = 255;
        }
    } else if (g_ctx.current_map == MAP_LABORATORIO) {
        int is_starter_table =
            (fty == 5 && ftx >= 7 && ftx <= 12) ||
            (ftx == 7 && (fty == 4 || fty == 5) && g_ctx.player_dir == DIR_RIGHT) ||
            (ftx == 12 && (fty == 4 || fty == 5) && g_ctx.player_dir == DIR_LEFT);

        if (is_starter_table) {
            int cap_idx = (ftx <= 8) ? 0 : (ftx <= 10 ? 1 : 2);
            const char* cap_labels[3] = { "PLANTA", "FOGO", "AGUA" };
            const char* mon_names[3]  = { "Bearso", "Lavitite", "Tubarina" };
            if (g_ctx.player_state.team_count == 0) {
                if (!g_ctx.lab_prof_chat_done) {
                    snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                             "Venha conversar comigo aqui na frente antes de abrir as capsulas da bancada!");
                    g_ctx.ovw_dialog_queue_count = 1;
                    g_ctx.ovw_dialog_queue_idx = 0;
                    g_ctx.ovw_dialog_speaker[0] = 1;
                    g_ctx.ovw_dialog_on_complete = 0;
                    g_ctx.ovw_sub = OVW_SUB_DIALOG;
                } else {
                    g_ctx.starter_inspect_idx = cap_idx;
                    g_ctx.starter_btn_cursor = 0;
                    g_ctx.app_mode = APP_MODE_STARTER_SELECT;
                }
            } else {
                if (cap_idx == g_ctx.lab_chosen_starter) {
                    snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                             "CAPSULA %s (VAZIA): %s ja esta na sua equipe pronto para a aventura!",
                             cap_labels[cap_idx], mon_names[cap_idx]);
                } else {
                    snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                             "CAPSULA %s: %s continua em estase, reservado para futuros pesquisadores.",
                             cap_labels[cap_idx], mon_names[cap_idx]);
                }
                g_ctx.ovw_sub = OVW_SUB_DIALOG;
            }
            return;
        }

        if ((ftx == 9 || ftx == 10) && fty == 9) {
            if (g_ctx.player_state.team_count == 0 && !g_ctx.lab_prof_chat_done) {
                start_lab_intro_chat();
                return;
            } else if (g_ctx.player_state.team_count == 0) {
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "Contorne aqui pelo lado e va ate a bancada! PLANTA (esquerda), FOGO (centro) ou AGUA (direita). Analise cada um com calma!");
            } else {
                snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                         "Cuide muito bem do seu parceiro! Capsulas AOC capturam sem falha quando HP_atual * 4 < HP_max! No Bosque ao norte ha Lolomons selvagens!");
            }
            g_ctx.ovw_dialog_queue_count = 1;
            g_ctx.ovw_dialog_queue_idx = 0;
            g_ctx.ovw_dialog_speaker[0] = 1;
            g_ctx.ovw_dialog_on_complete = 0;
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 1 && ftx <= 4 && fty == 4) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "ESTANTE DE PESQUISA: Livros de anatomia Lolomon, ecologia do Bosque e registros sobre o Ginasio de Terra.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 14 && ftx <= 17 && fty == 4) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "TERMINAL DO LAB: Graficos de bioestase em tempo real. As tres capsulas iniciais operam com 100%% de estabilidade!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx == 18 && fty == 4) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "BEBEDOURO: Agua mineral geladinha para os pesquisadores da UNIFESP.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx <= 2 && fty >= 11) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "TANQUE BIO-NUTRITIVO: Solucao regeneradora onde as amostras de DNA do laboratorio sao preservadas.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 17 && fty >= 11) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "MAQUINA DE BEBIDAS: Refrescos e energeticos gelados! (Use o Lolocenter & Lolostore da Cidade para itens de batalha.)");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (((ftx == 5 && (fty == 9 || fty == 10)) || (g_ctx.player_tx == 5 && (g_ctx.player_ty == 9 || g_ctx.player_ty == 10)))) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "PRANCHETA DE NOTAS: 'Lembrete - Planta vence Agua e Terra; Fogo vence Planta; Agua vence Fogo e Terra.'");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (((ftx >= 1 && ftx <= 4) || (ftx >= 15 && ftx <= 18)) && (fty >= 7 && fty <= 9)) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "BANCADA DE ANALISE: Microscopios, pipetas e reagentes organizados para estudos geneticos.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        }
    } else if (g_ctx.current_map == MAP_CIDADE) {
        if (g_ctx.player_tx == 2 && g_ctx.player_ty == 9 && ftx == 2 && fty == 8) {
            start_vila_door_entry(3, MAP_LOLOSTORE, 2);
            return;
        } else if (g_ctx.player_tx == 17 && g_ctx.player_ty == 9 && ftx == 17 && fty == 8) {
            start_vila_door_entry(4, MAP_LOLOCENTER, 17);
            return;
        } else if ((ftx == 9 || ftx == 10) && (fty == 8 || fty == 9)) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "FONTE CENTRAL: Aguas cristalinas jorram sem parar no coracao da Cidade do Ginasio!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (fty == 4 && ftx >= 6 && ftx <= 13 && ftx != 9 && ftx != 10) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "GINASIO DE TERRA: Entre pelo arco de pedra central para desafiar os discipulos e o Lider da Terra!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        }
    } else if (g_ctx.current_map == MAP_GINASIO) {
        if (abs(g_ctx.player_tx - 6) + abs(g_ctx.player_ty - 8) <= 1) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "Ninguem passa pelo Ginasio de Terra sem enfrentar meu Rocky (Nivel 6)!");
            g_ctx.ovw_dialog_queue_count = 1;
            g_ctx.ovw_dialog_queue_idx = 0;
            g_ctx.ovw_dialog_speaker[0] = 5;
            g_ctx.ovw_dialog_on_complete = 0;
            g_ctx.ovw_pending_battle = 3;
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (abs(g_ctx.player_tx - 13) + abs(g_ctx.player_ty - 10) <= 1) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "Sinta o peso da terra! Vamos batalhar com meu Rocky (Nivel 7)!");
            g_ctx.ovw_dialog_queue_count = 1;
            g_ctx.ovw_dialog_queue_idx = 0;
            g_ctx.ovw_dialog_speaker[0] = 5;
            g_ctx.ovw_dialog_on_complete = 0;
            g_ctx.ovw_pending_battle = 4;
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (g_ctx.player_ty <= 6 && g_ctx.player_tx >= 8 && g_ctx.player_tx <= 11) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "Eu sou o Mestre da Terra! Enfrente minha dupla suprema: Rocky (Nv.8) e Richterino (Nv.9)!");
            g_ctx.ovw_dialog_queue_count = 1;
            g_ctx.ovw_dialog_queue_idx = 0;
            g_ctx.ovw_dialog_speaker[0] = 4;
            g_ctx.ovw_dialog_on_complete = 0;
            g_ctx.ovw_pending_battle = 5;
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        }
    } else if (g_ctx.current_map == MAP_LOLOCENTER) {
        if ((fty == 5 && ftx >= 6 && ftx <= 13) || (g_ctx.player_ty == 6 && g_ctx.player_tx >= 8 && g_ctx.player_tx <= 11)) {
            heal_player_team(&g_ctx.player_state);
            if (g_ctx.player_state.team_count > 0) {
                g_ctx.player = g_ctx.player_state.team[g_ctx.player_state.active_idx];
            }
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "LOLO CENTER (CURA 24H): Bem-vindo! Seus Lolomons descansaram e estao com 100%% de HP e PP restaurados gratuitamente!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 2 && ftx <= 5 && fty >= 7 && fty <= 10) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "AREA DE DESCANSO: Um gatinho laranja cochila no sofa rosa enquanto os Lolomons recuperam as energias.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 15 && ftx <= 18 && fty >= 4 && fty <= 6) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "TERMINAIS MEDICOS: Monitoramento 24h de saude e vitalidade para todos os Lolomons da regiao.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 17 && ftx <= 18 && fty >= 7 && fty <= 9) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "MAQUINA DE SUCO: Bebidas geladinhas! Para comprar Capsulas AOC, Pocoes e Revives, visite a Lolo Store a esquerda da praca.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        }
    } else if (g_ctx.current_map == MAP_LOLOSTORE) {
        if ((fty == 6 && ftx >= 1 && ftx <= 5) ||
            (ftx == 5 && (fty == 5 || fty == 6)) ||
            (fty == 3 && ftx >= 8 && ftx <= 16) ||
            (ftx >= 7 && ftx <= 9 && (fty == 6 || fty == 7 || fty == 9 || fty == 10)) ||
            (ftx >= 12 && ftx <= 16 && (fty == 6 || fty == 7 || fty == 9 || fty == 10))) {
            g_ctx.pokecenter_cursor = 0;
            g_ctx.ovw_sub = OVW_SUB_POKECENTER;
        } else if (ftx >= 1 && ftx <= 4 && fty >= 11 && fty <= 13) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "ESTOQUE DA LOJA: O gatinho preto mascote da Lolo Store vigia atentamente as caixas de suprimentos!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        } else if (ftx >= 16 && ftx <= 18 && fty == 3) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "GELADEIRA: Sucos e energeticos gelados! Fale no balcao azul ou nas prateleiras para comprar itens de batalha.");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
        }
    }
}

// Estrutura binária oficial para salvar e carregar o jogo em C padrão
#pragma pack(push, 1)
typedef struct {
    char magic[4]; // "AOCP"
    int version;   // 1
    unsigned long total_play_time_seconds;
    int current_map;
    int player_tx;
    int player_ty;
    int player_dir;
    int fixed_bosque_done;
    int gym_trainer1_done;
    int gym_trainer2_done;
    int gym_leader_defeated;
    int has_earth_badge;
    int credits;
    int team_count;
    int active_idx;
    Pokemon team[4];
    Item bag[3];
} SaveGameDataV1;

typedef struct {
    char magic[4]; // "AOCP"
    int version;   // 2
    unsigned long total_play_time_seconds;
    int current_map;
    int player_tx;
    int player_ty;
    int player_dir;
    int fixed_bosque_done;
    int gym_trainer1_done;
    int gym_trainer2_done;
    int gym_leader_defeated;
    int has_earth_badge;
    PlayerState player_state;
} SaveGameDataV2;

typedef struct {
    char magic[4]; // "AOCP"
    int version;   // 3
    unsigned long total_play_time_seconds;
    int current_map;
    int player_tx;
    int player_ty;
    int player_dir;
    int fixed_bosque_done;
    int gym_trainer1_done;
    int gym_trainer2_done;
    int gym_leader_defeated;
    int has_earth_badge;
    PlayerState player_state;
    int player_gender; // 0: Bruno, 1: Bianca
} SaveGameDataV3;

typedef struct {
    char magic[4]; // "AOCP"
    int version;   // 4
    unsigned long total_play_time_seconds;
    int current_map;
    int player_tx;
    int player_ty;
    int player_dir;
    int fixed_bosque_done;
    int gym_trainer1_done;
    int gym_trainer2_done;
    int gym_leader_defeated;
    int has_earth_badge;
    PlayerState player_state;
    int player_gender; // 0: Bruno, 1: Bianca
    int giralolo_done;
} SaveGameDataV4;

typedef struct {
    char magic[4]; // "AOCP"
    int version;   // 5
    unsigned long total_play_time_seconds;
    int current_map;
    int player_tx;
    int player_ty;
    int player_dir;
    int fixed_bosque_done;
    int gym_trainer1_done;
    int gym_trainer2_done;
    int gym_leader_defeated;
    int has_earth_badge;
    PlayerState player_state;
    int player_gender; // 0: Bruno, 1: Bianca
    int giralolo_done;
    CareStats care_stats[MAX_TEAM];
} SaveGameData;
#pragma pack(pop)

static void init_default_care_stats(void) {
    for (int i = 0; i < MAX_TEAM; i++) {
        g_ctx.care_stats[i].hunger = 65;
        g_ctx.care_stats[i].hygiene = 65;
        g_ctx.care_stats[i].affection = 65;
    }
    g_ctx.care_mon_idx = 0;
    g_ctx.care_cursor = 0;
    g_ctx.care_anim_type = 0;
    g_ctx.care_anim_timer = 0;
    g_ctx.care_step_accum = 0;
    g_ctx.care_feedback[0] = '\0';
}

static unsigned long get_total_play_seconds(void) {
    time_t now = time(NULL);
    unsigned long elapsed = 0;
    if (g_ctx.session_start_time > 0 && now > g_ctx.session_start_time) {
        elapsed = (unsigned long)(now - g_ctx.session_start_time);
    }
    return g_ctx.total_play_time_seconds + elapsed;
}

static void format_play_time(char* out_buf, size_t buf_size) {
    unsigned long total_sec = get_total_play_seconds();
    int h = (int)(total_sec / 3600);
    int m = (int)((total_sec % 3600) / 60);
    int s = (int)(total_sec % 60);
    snprintf(out_buf, buf_size, "%02dh %02dm %02ds", h, m, s);
}

static void resolve_save_path(const char* filename, char* out, size_t out_sz) {
    if (filename && (strchr(filename, '\\') || strchr(filename, '/') || strchr(filename, ':'))) {
        snprintf(out, out_sz, "%s", filename);
    } else {
        get_exe_rel_path(filename ? filename : "savegame.bin", out, out_sz);
    }
}

static int does_save_file_exist(const char* filename) {
    char full[MAX_PATH];
    resolve_save_path(filename, full, sizeof(full));
    FILE* f = fopen(full, "rb");
    if (!f) return 0;
    char magic[4];
    size_t r = fread(magic, 1, 4, f);
    fclose(f);
    return (r == 4 && memcmp(magic, "AOCP", 4) == 0);
}

static int save_game_to_file(const char* filename) {
    char full[MAX_PATH];
    char tmp[MAX_PATH + 8];
    resolve_save_path(filename, full, sizeof(full));
    snprintf(tmp, sizeof(tmp), "%s.tmp", full);

    // Garante sincronia do Lolomon ativo antes de gravar o slot único
    if (g_ctx.player_state.team_count > 0 &&
        g_ctx.player_state.active_idx >= 0 &&
        g_ctx.player_state.active_idx < g_ctx.player_state.team_count) {
        g_ctx.player_state.team[g_ctx.player_state.active_idx] = g_ctx.player;
    }

    SaveGameData data;
    memset(&data, 0, sizeof(data));
    memcpy(data.magic, "AOCP", 4);
    data.version = 5;
    data.total_play_time_seconds = get_total_play_seconds();
    data.current_map = (int)g_ctx.current_map;
    data.player_tx = g_ctx.player_tx;
    data.player_ty = g_ctx.player_ty;
    data.player_dir = (int)g_ctx.player_dir;
    data.fixed_bosque_done = g_ctx.fixed_bosque_done;
    data.gym_trainer1_done = g_ctx.gym_trainer1_done;
    data.gym_trainer2_done = g_ctx.gym_trainer2_done;
    data.gym_leader_defeated = g_ctx.gym_leader_defeated;
    data.has_earth_badge = g_ctx.has_earth_badge;
    data.player_state = g_ctx.player_state;
    data.player_gender = (int)g_ctx.player_gender;
    data.giralolo_done = g_ctx.giralolo_done;
    for (int ci = 0; ci < MAX_TEAM; ci++) {
        data.care_stats[ci] = g_ctx.care_stats[ci];
    }

    // Escrita atômica: grava em .tmp e substitui o único savegame.bin (evita corrupção ou trava do OneDrive)
    FILE* f = fopen(tmp, "wb");
    int ok = 0;
    if (f) {
        size_t written = fwrite(&data, sizeof(data), 1, f);
        fflush(f);
        fclose(f);
        if (written == 1) {
            if (MoveFileExA(tmp, full, MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)) {
                ok = 1;
            } else {
                DeleteFileA(tmp);
            }
        } else {
            DeleteFileA(tmp);
        }
    }
    if (!ok) {
        // Fallback direto em caso de restrição de rename no sistema de arquivos
        FILE* f2 = fopen(full, "wb");
        if (f2) {
            size_t written = fwrite(&data, sizeof(data), 1, f2);
            fflush(f2);
            fclose(f2);
            ok = (written == 1);
        }
    }

    if (ok) {
        g_ctx.total_play_time_seconds = data.total_play_time_seconds;
        g_ctx.session_start_time = time(NULL);
        return 1;
    }
    return 0;
}

static int load_game_from_file(const char* filename) {
    char full[MAX_PATH];
    resolve_save_path(filename, full, sizeof(full));
    FILE* f = fopen(full, "rb");
    if (!f) return 0;

    fseek(f, 0, SEEK_END);
    long fsize = ftell(f);
    fseek(f, 0, SEEK_SET);

    SaveGameData data;
    memset(&data, 0, sizeof(data));
    int migrated_save = 0;

    if (fsize == (long)sizeof(SaveGameDataV1)) {
        SaveGameDataV1 v1;
        size_t r = fread(&v1, sizeof(v1), 1, f);
        fclose(f);
        if (r != 1 || memcmp(v1.magic, "AOCP", 4) != 0) return 0;

        data.version = 4;
        data.total_play_time_seconds = v1.total_play_time_seconds;
        data.current_map = v1.current_map;
        data.player_tx = v1.player_tx;
        data.player_ty = v1.player_ty;
        data.player_dir = v1.player_dir;
        data.fixed_bosque_done = v1.fixed_bosque_done;
        data.gym_trainer1_done = v1.gym_trainer1_done;
        data.gym_trainer2_done = v1.gym_trainer2_done;
        data.gym_leader_defeated = v1.gym_leader_defeated;
        data.has_earth_badge = v1.has_earth_badge;
        data.player_gender = 0;

        data.player_state.credits = v1.credits;
        data.player_state.team_count = v1.team_count;
        data.player_state.active_idx = v1.active_idx;
        for (int i = 0; i < v1.team_count && i < 4; i++) {
            data.player_state.team[i] = v1.team[i];
        }
        for (int i = 0; i < 3; i++) {
            data.player_state.bag[i] = v1.bag[i];
        }
        data.giralolo_done = 0;
        migrated_save = 1;
    } else if (fsize == (long)sizeof(SaveGameDataV2)) {
        SaveGameDataV2 v2;
        size_t r = fread(&v2, sizeof(v2), 1, f);
        fclose(f);
        if (r != 1 || memcmp(v2.magic, "AOCP", 4) != 0) return 0;

        data.version = 4;
        data.total_play_time_seconds = v2.total_play_time_seconds;
        data.current_map = v2.current_map;
        data.player_tx = v2.player_tx;
        data.player_ty = v2.player_ty;
        data.player_dir = v2.player_dir;
        data.fixed_bosque_done = v2.fixed_bosque_done;
        data.gym_trainer1_done = v2.gym_trainer1_done;
        data.gym_trainer2_done = v2.gym_trainer2_done;
        data.gym_leader_defeated = v2.gym_leader_defeated;
        data.has_earth_badge = v2.has_earth_badge;
        data.player_state = v2.player_state;
        data.player_gender = 0;
        data.giralolo_done = 0;
        migrated_save = 1;
    } else if (fsize == (long)sizeof(SaveGameDataV3)) {
        SaveGameDataV3 v3;
        size_t r = fread(&v3, sizeof(v3), 1, f);
        fclose(f);
        if (r != 1 || memcmp(v3.magic, "AOCP", 4) != 0) return 0;

        data.version = 4;
        data.total_play_time_seconds = v3.total_play_time_seconds;
        data.current_map = v3.current_map;
        data.player_tx = v3.player_tx;
        data.player_ty = v3.player_ty;
        data.player_dir = v3.player_dir;
        data.fixed_bosque_done = v3.fixed_bosque_done;
        data.gym_trainer1_done = v3.gym_trainer1_done;
        data.gym_trainer2_done = v3.gym_trainer2_done;
        data.gym_leader_defeated = v3.gym_leader_defeated;
        data.has_earth_badge = v3.has_earth_badge;
        data.player_state = v3.player_state;
        data.player_gender = v3.player_gender;
        data.giralolo_done = 0;
        for (int ci = 0; ci < MAX_TEAM; ci++) {
            data.care_stats[ci].hunger = 65;
            data.care_stats[ci].hygiene = 65;
            data.care_stats[ci].affection = 65;
        }
        migrated_save = 1;
    } else if (fsize == (long)sizeof(SaveGameDataV4)) {
        SaveGameDataV4 v4;
        size_t r = fread(&v4, sizeof(v4), 1, f);
        fclose(f);
        if (r != 1 || memcmp(v4.magic, "AOCP", 4) != 0) return 0;

        data.version = 5;
        data.total_play_time_seconds = v4.total_play_time_seconds;
        data.current_map = v4.current_map;
        data.player_tx = v4.player_tx;
        data.player_ty = v4.player_ty;
        data.player_dir = v4.player_dir;
        data.fixed_bosque_done = v4.fixed_bosque_done;
        data.gym_trainer1_done = v4.gym_trainer1_done;
        data.gym_trainer2_done = v4.gym_trainer2_done;
        data.gym_leader_defeated = v4.gym_leader_defeated;
        data.has_earth_badge = v4.has_earth_badge;
        data.player_state = v4.player_state;
        data.player_gender = v4.player_gender;
        data.giralolo_done = v4.giralolo_done;
        for (int ci = 0; ci < MAX_TEAM; ci++) {
            data.care_stats[ci].hunger = 65;
            data.care_stats[ci].hygiene = 65;
            data.care_stats[ci].affection = 65;
        }
        migrated_save = 1;
    } else if (fsize == (long)sizeof(SaveGameData)) {
        size_t r = fread(&data, sizeof(data), 1, f);
        fclose(f);
        if (r != 1 || memcmp(data.magic, "AOCP", 4) != 0) return 0;
    } else {
        fclose(f);
        return 0;
    }

    g_ctx.total_play_time_seconds = data.total_play_time_seconds;
    g_ctx.session_start_time = time(NULL);
    g_ctx.current_map = (OverworldMapId)data.current_map;
    g_ctx.player_tx = data.player_tx;
    g_ctx.player_ty = data.player_ty;
    g_ctx.player_dir = (PlayerDir)data.player_dir;
    g_ctx.fixed_bosque_done = data.fixed_bosque_done;
    g_ctx.gym_trainer1_done = data.gym_trainer1_done;
    g_ctx.gym_trainer2_done = data.gym_trainer2_done;
    g_ctx.gym_leader_defeated = data.gym_leader_defeated;
    g_ctx.has_earth_badge = data.has_earth_badge;
    g_ctx.player_state = data.player_state;
    // Atualiza nome legado da Capsula AOC em saves antigos (V1/V2/V3)
    if (strcmp(g_ctx.player_state.bag[ITEM_POKEBOLA].name, "Capsula AOC") != 0) {
        strncpy(g_ctx.player_state.bag[ITEM_POKEBOLA].name, "Capsula AOC",
                sizeof(g_ctx.player_state.bag[ITEM_POKEBOLA].name) - 1);
        g_ctx.player_state.bag[ITEM_POKEBOLA].name[sizeof(g_ctx.player_state.bag[ITEM_POKEBOLA].name) - 1] = '\0';
        migrated_save = 1;
    }
    g_ctx.player_gender = (PlayerGender)data.player_gender;
    g_ctx.giralolo_done = data.giralolo_done;
    init_default_care_stats();
    for (int ci = 0; ci < MAX_TEAM; ci++) {
        if (data.care_stats[ci].hunger > 0 || data.care_stats[ci].hygiene > 0 || data.care_stats[ci].affection > 0) {
            g_ctx.care_stats[ci] = data.care_stats[ci];
        }
    }
    g_ctx.stair_exit_steps_left = 0;

    if (migrated_save) {
        save_game_to_file(filename);
    }

    g_ctx.lab_intro_phase = LAB_INTRO_NONE;
    g_ctx.lab_intro_timer = 0;
    g_ctx.lab_intro_walk_steps_left = 0;
    g_ctx.ovw_dialog_queue_count = 0;
    g_ctx.ovw_dialog_queue_idx = 0;
    g_ctx.ovw_dialog_on_complete = 0;
    memset(g_ctx.ovw_dialog_speaker, 0, sizeof(g_ctx.ovw_dialog_speaker));
    g_ctx.lab_chosen_starter = -1;

    if (g_ctx.player_state.team_count > 0) {
        g_ctx.lab_prof_chat_done = 1;
        for (int ti = 0; ti < g_ctx.player_state.team_count; ti++) {
            int sid = g_ctx.player_state.team[ti].id;
            if (sid >= 1 && sid <= 3) {
                g_ctx.lab_chosen_starter = sid - 1;
                break;
            }
        }
        if (g_ctx.player_state.active_idx < 0 || g_ctx.player_state.active_idx >= g_ctx.player_state.team_count) {
            g_ctx.player_state.active_idx = 0;
        }
        g_ctx.player = g_ctx.player_state.team[g_ctx.player_state.active_idx];
    } else {
        g_ctx.lab_prof_chat_done = 0;
    }

    g_ctx.game_started = 1;
    g_ctx.app_mode = APP_MODE_OVERWORLD;
    g_ctx.ovw_sub = OVW_SUB_NONE;
    g_ctx.learn_stage = 0;
    sync_player_screen_pos();
    return 1;
}

// Funções de execução unificadas (acionadas tanto por botões GBA quanto por clique)
static void execute_character_select_action(int gender) {
    play_sfx(SFX_CLICK);
    if (gender < 0 || gender > 1) gender = 0;
    g_ctx.player_gender = (PlayerGender)gender;

    init_player_state(&g_ctx.player_state);
    g_ctx.player_state.team_count = 0; // Comeca sem Lolomon! Devera escolher no Laboratorio

    // Comeca no Quarto (2o andar da Casa do Jogador)
    g_ctx.current_map = MAP_QUARTO;
    g_ctx.player_tx = 15;
    g_ctx.player_ty = 7;
    g_ctx.player_dir = DIR_LEFT;
    sync_player_screen_pos();
    g_ctx.player_walk_frame = 0;

    g_ctx.fixed_bosque_done = 0;
    g_ctx.gym_trainer1_done = 0;
    g_ctx.gym_trainer2_done = 0;
    g_ctx.gym_leader_defeated = 0;
    g_ctx.has_earth_badge = 0;
    g_ctx.giralolo_done = 0;
    g_ctx.learn_stage = 0;
    g_ctx.stair_exit_steps_left = 0;
    g_ctx.lab_prof_chat_done = 0;
    g_ctx.lab_chosen_starter = -1;
    g_ctx.lab_intro_phase = LAB_INTRO_NONE;
    g_ctx.lab_intro_timer = 0;
    g_ctx.lab_intro_walk_steps_left = 0;
    g_ctx.ovw_dialog_queue_count = 1;
    g_ctx.ovw_dialog_queue_idx = 0;
    g_ctx.ovw_dialog_on_complete = 0;
    memset(g_ctx.ovw_dialog_speaker, 0, sizeof(g_ctx.ovw_dialog_speaker));
    g_ctx.ovw_dialog_speaker[0] = 3;
    g_ctx.session_start_time = time(NULL);
    g_ctx.total_play_time_seconds = 0;
    g_ctx.game_started = 1;

    const char* p_name = (gender == GENDER_MALE) ? "Bruno" : "Bianca";
    snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
             "Bom dia, %s! Desca as escadas para a sala e va ate o Laboratorio do Prof. Carvalho ao lado para escolher seu primeiro Lolomon!",
             p_name);
    g_ctx.ovw_pending_battle = 0;
    init_default_care_stats();
    g_ctx.ovw_sub = OVW_SUB_DIALOG;
    g_ctx.app_mode = APP_MODE_OVERWORLD;
}

static void execute_title_screen_action(void) {
    play_sfx(SFX_CLICK);
    if (g_ctx.title_cursor == 0) {
        // 0: NOVO JOGO -> inicia nova jornada (sobrescreverá o único savegame.bin ao salvar)
        g_ctx.title_notice_timer = 0;
        g_ctx.char_select_cursor = 0;
        g_ctx.app_mode = APP_MODE_CHARACTER_SELECT;
    } else if (g_ctx.title_cursor == 1) {
        // 1: CARREGAR JOGO -> carrega o único arquivo savegame.bin ou avisa se não existir
        if (does_save_file_exist("savegame.bin") && load_game_from_file("savegame.bin")) {
            g_ctx.title_notice_timer = 0;
        } else {
            snprintf(g_ctx.title_notice, sizeof(g_ctx.title_notice), "Nenhum jogo salvo encontrado!");
            g_ctx.title_notice_timer = 150;
        }
    } else if (g_ctx.title_cursor == 2) {
        // 2: SAIR DO JOGO
        DestroyWindow(g_hwnd);
    }
}

static void execute_starter_select_action(int idx) {
    play_sfx(SFX_CLICK);
    Pokemon starters[3] = {
        create_bearso(5),
        create_lavitite(5),
        create_tubarina(5)
    };
    if (idx < 0 || idx >= 3) return;
    Pokemon p = starters[idx];

    g_ctx.player_state.team[0] = p;
    g_ctx.player_state.team_count = 1;
    g_ctx.player_state.active_idx = 0;
    g_ctx.player = p;
    g_ctx.care_stats[0].hunger = 65;
    g_ctx.care_stats[0].hygiene = 65;
    g_ctx.care_stats[0].affection = 65;

    g_ctx.lab_chosen_starter = idx;
    g_ctx.lab_prof_chat_done = 1;
    g_ctx.lab_intro_phase = LAB_INTRO_NONE;

    // Mantem o jogador exatamente em frente a capsula que acabou de abrir (agora vazia!)
    g_ctx.current_map = MAP_LABORATORIO;
    if (g_ctx.player_ty == 6) {
        g_ctx.player_dir = DIR_UP;
    } else if (g_ctx.player_tx == 6) {
        g_ctx.player_dir = DIR_RIGHT;
    } else if (g_ctx.player_tx == 13) {
        g_ctx.player_dir = DIR_LEFT;
    } else {
        g_ctx.player_tx = (idx == 0) ? 7 : (idx == 1 ? 9 : 11);
        g_ctx.player_ty = 6;
        g_ctx.player_dir = DIR_UP;
    }
    sync_player_screen_pos();

    const char* p_name = (g_ctx.player_gender == GENDER_MALE) ? "Bruno" : "Bianca";
    snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
             "Excelente escolha, %s! %s agora e seu parceiro oficial de jornada! O mundo e o Bosque la fora esperam por voces!",
             p_name, p.name);
    g_ctx.ovw_dialog_queue_count = 1;
    g_ctx.ovw_dialog_queue_idx = 0;
    g_ctx.ovw_dialog_speaker[0] = 1;
    g_ctx.ovw_dialog_on_complete = 0;
    g_ctx.ovw_pending_battle = 0;
    g_ctx.ovw_sub = OVW_SUB_DIALOG;
    g_ctx.app_mode = APP_MODE_OVERWORLD;
}

static void execute_care_action(int idx) {
    play_sfx(SFX_CLICK);
    if (idx == 3) {
        g_ctx.care_anim_type = 0;
        g_ctx.care_anim_timer = 0;
        g_ctx.ovw_sub = OVW_SUB_START_MENU;
        return;
    }
    if (g_ctx.player_state.team_count <= 0) return;
    if (g_ctx.care_mon_idx < 0 || g_ctx.care_mon_idx >= g_ctx.player_state.team_count) {
        g_ctx.care_mon_idx = 0;
    }
    Pokemon* mon = &g_ctx.player_state.team[g_ctx.care_mon_idx];
    CareStats* cs = &g_ctx.care_stats[g_ctx.care_mon_idx];

    if (idx == 0) { // ALIMENTAR
        cs->hunger += 25;
        if (cs->hunger > 100) cs->hunger = 100;
        g_ctx.care_anim_type = 1;
        g_ctx.care_anim_timer = 38;
        snprintf(g_ctx.care_feedback, sizeof(g_ctx.care_feedback),
                 "%s devorou o petisco com muita alegria!", mon->name);
    } else if (idx == 1) { // ESCOVAR
        cs->hygiene += 25;
        if (cs->hygiene > 100) cs->hygiene = 100;
        g_ctx.care_anim_type = 2;
        g_ctx.care_anim_timer = 38;
        snprintf(g_ctx.care_feedback, sizeof(g_ctx.care_feedback),
                 "%s ficou brilhando e super cheiroso!", mon->name);
    } else if (idx == 2) { // CARINHO
        cs->affection += 25;
        if (cs->affection > 100) cs->affection = 100;
        g_ctx.care_anim_type = 3;
        g_ctx.care_anim_timer = 38;
        snprintf(g_ctx.care_feedback, sizeof(g_ctx.care_feedback),
                 "%s adorou o carinho e deu um pulinho feliz!", mon->name);
    }
}

static void execute_start_menu_action(int idx) {
    play_sfx(SFX_CLICK);
    if (idx == 0) {
        if (g_ctx.player_state.team_count == 0) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "Voce ainda nao possui nenhum Lolomon na equipe! Visite o Laboratorio do Prof. Carvalho!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
            return;
        }
        g_ctx.ovw_sub = OVW_SUB_TEAM_MENU;
        g_ctx.team_menu_cursor = 0;
        g_ctx.team_lib_focus = 0;
        g_ctx.release_confirm_idx = -1;
        g_ctx.release_msg[0] = '\0';
        g_ctx.learn_stage = 0;
    } else if (idx == 1) {
        if (g_ctx.player_state.team_count == 0) {
            snprintf(g_ctx.ovw_dialog, sizeof(g_ctx.ovw_dialog),
                     "Voce ainda nao possui nenhum Lolomon para cuidar! Escolha o primeiro no Laboratorio!");
            g_ctx.ovw_sub = OVW_SUB_DIALOG;
            return;
        }
        g_ctx.care_mon_idx = g_ctx.player_state.active_idx;
        if (g_ctx.care_mon_idx < 0 || g_ctx.care_mon_idx >= g_ctx.player_state.team_count) {
            g_ctx.care_mon_idx = 0;
        }
        g_ctx.care_cursor = 0;
        g_ctx.care_anim_type = 0;
        g_ctx.care_anim_timer = 0;
        snprintf(g_ctx.care_feedback, sizeof(g_ctx.care_feedback),
                 "Escolha Alimentar, Escovar ou Carinho (ou clique no Lolomon)!");
        g_ctx.ovw_sub = OVW_SUB_CARE_MENU;
    } else if (idx == 2) {
        g_ctx.ovw_sub = OVW_SUB_BAG_MENU;
        g_ctx.bag_ovw_cursor = 0;
    } else if (idx == 3) {
        g_ctx.ovw_sub = OVW_SUB_SAVE_MENU;
        g_ctx.save_cursor = 0;
        g_ctx.save_success_flag = 0;
    } else if (idx == 4) {
        g_ctx.ovw_sub = OVW_SUB_PROFILE_MENU;
    } else if (idx == 5) {
        g_ctx.exit_target_mode = 1; // Voltar ao Menu Principal (Title)
        g_ctx.exit_cursor = 0;
        g_ctx.ovw_sub = OVW_SUB_EXIT_CONFIRM;
    } else if (idx == 6) {
        g_ctx.exit_target_mode = 2; // Fechar o Jogo
        g_ctx.exit_cursor = 0;
        g_ctx.ovw_sub = OVW_SUB_EXIT_CONFIRM;
    } else if (idx == 7) {
        g_ctx.ovw_sub = OVW_SUB_NONE;
    }
}

static void execute_pokecenter_action(int idx) {
    play_sfx(SFX_CLICK);
    // Lolo Store: exclusivamente compra de itens (cura acontece apenas no Lolo Center!)
    if (idx >= 0 && idx <= 2) {
        Item* itm = &g_ctx.player_state.bag[idx];
        if (g_ctx.player_state.credits >= itm->price) {
            g_ctx.player_state.credits -= itm->price;
            itm->count++;
        }
    } else if (idx == 3) {
        g_ctx.ovw_sub = OVW_SUB_NONE;
    }
}

static void execute_release_pokemon(int target) {
    if (target < 0 || target >= g_ctx.player_state.team_count) return;
    play_sfx(SFX_CLICK);
    char rName[32];
    strncpy(rName, g_ctx.player_state.team[target].name, sizeof(rName) - 1);
    rName[sizeof(rName) - 1] = '\0';
    for (int k = target; k < g_ctx.player_state.team_count - 1; k++) {
        g_ctx.player_state.team[k] = g_ctx.player_state.team[k + 1];
        g_ctx.care_stats[k] = g_ctx.care_stats[k + 1];
    }
    g_ctx.player_state.team_count--;
    if (g_ctx.player_state.team_count < MAX_TEAM) {
        g_ctx.care_stats[g_ctx.player_state.team_count].hunger = 65;
        g_ctx.care_stats[g_ctx.player_state.team_count].hygiene = 65;
        g_ctx.care_stats[g_ctx.player_state.team_count].affection = 65;
    }
    if (g_ctx.player_state.active_idx == target) {
        g_ctx.player_state.active_idx = 0;
    } else if (g_ctx.player_state.active_idx > target) {
        g_ctx.player_state.active_idx--;
    }
    g_ctx.player = g_ctx.player_state.team[g_ctx.player_state.active_idx];
    snprintf(g_ctx.release_msg, sizeof(g_ctx.release_msg), "Sucesso! %s foi libertado na natureza.", rName);
    g_ctx.release_confirm_idx = -1;
    if (g_ctx.team_menu_cursor >= g_ctx.player_state.team_count) {
        g_ctx.team_menu_cursor = g_ctx.player_state.team_count;
        g_ctx.team_lib_focus = 0;
    }
}

static void execute_exit_confirm_action(int idx) {
    play_sfx(SFX_CLICK);
    if (idx == 0) { // SALVAR E SAIR
        save_game_to_file("savegame.bin");
        if (g_ctx.exit_target_mode == 1) {
            g_ctx.ovw_sub = OVW_SUB_NONE;
            g_ctx.title_cursor = 0;
            g_ctx.app_mode = APP_MODE_TITLE;
        } else {
            DestroyWindow(g_hwnd);
        }
    } else if (idx == 1) { // SAIR SEM SALVAR
        if (g_ctx.exit_target_mode == 1) {
            g_ctx.ovw_sub = OVW_SUB_NONE;
            g_ctx.title_cursor = 0;
            g_ctx.app_mode = APP_MODE_TITLE;
        } else {
            DestroyWindow(g_hwnd);
        }
    } else if (idx == 2) { // CANCELAR
        g_ctx.ovw_sub = OVW_SUB_START_MENU;
    }
}

static void execute_bag_ovw_action(int idx) {
    play_sfx(SFX_CLICK);
    if (idx == 0) { // Poção
        Item* itm = &g_ctx.player_state.bag[ITEM_POCAO];
        Pokemon* active_p = &g_ctx.player_state.team[g_ctx.player_state.active_idx];
        if (itm->count > 0 && !is_fainted(active_p) && active_p->current_hp < active_p->max_hp) {
            itm->count--;
            use_potion(active_p);
            g_ctx.player = *active_p;
        }
    } else if (idx == 2) { // Revive
        Item* itm = &g_ctx.player_state.bag[ITEM_REVIVE];
        if (itm->count > 0) {
            for (int k = 0; k < g_ctx.player_state.team_count; k++) {
                if (is_fainted(&g_ctx.player_state.team[k])) {
                    itm->count--;
                    use_revive(&g_ctx.player_state.team[k]);
                    if (k == g_ctx.player_state.active_idx) {
                        g_ctx.player = g_ctx.player_state.team[k];
                    }
                    break;
                }
            }
        }
    } else if (idx == 3) { // Voltar ao Menu
        g_ctx.ovw_sub = OVW_SUB_START_MENU;
    }
}

static void execute_save_menu_action(int idx) {
    play_sfx(SFX_CLICK);
    if (idx == 0) { // Salvar (sobrescreve o único slot savegame.bin)
        g_ctx.save_success_flag = save_game_to_file("savegame.bin") ? 1 : -1;
    } else if (idx == 1) { // Voltar
        g_ctx.ovw_sub = OVW_SUB_START_MENU;
    }
}

// Renderiza a Nova Capa Oficial do Jogo (com botões rúnicos interativos: NOVO JOGO / CARREGAR JOGO / SAIR DO JOGO)
static void render_title_screen(HDC hdc) {
    if (g_ctx.title_cover_hbm) {
        HDC hdcMemCov = CreateCompatibleDC(hdc);
        HGDIOBJ oldBmpCov = SelectObject(hdcMemCov, g_ctx.title_cover_hbm);
        SetStretchBltMode(hdc, COLORONCOLOR);
        StretchBlt(hdc, 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT,
                   hdcMemCov, 0, 0, g_ctx.title_cover_w, g_ctx.title_cover_h, SRCCOPY);
        SelectObject(hdcMemCov, oldBmpCov);
        DeleteDC(hdcMemCov);
    } else {
        RECT r = { 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT };
        HBRUSH b = CreateSolidBrush(RGB(14, 18, 28));
        FillRect(hdc, &r, b);
        DeleteObject(b);
    }

    // Hitboxes exatos alinhados às 3 opções desenhadas na placa rúnica (800x600)
    // 0: NOVO JOGO (y=493..515), 1: CARREGAR JOGO (y=516..538), 2: SAIR DO JOGO (y=539..561)
    const int bx = 308, bw = 186;
    const int row_y0[3] = { 493, 516, 539 };
    const int row_h = 22;
    const int row_cy[3] = { 504, 527, 550 };

    for (int i = 0; i < 3; i++) {
        int hover = (g_ctx.mouse_x >= bx && g_ctx.mouse_x <= bx + bw &&
                     g_ctx.mouse_y >= row_y0[i] && g_ctx.mouse_y <= row_y0[i] + row_h);
        if (hover && g_ctx.mouse_active) g_ctx.title_cursor = i;
        int is_focused = (g_ctx.title_cursor == i);

        if (is_focused) {
            // Sutil linha luminosa ciano sob a opção ativa + cursor triangular animado estilo cristal
            HPEN hlPen = CreatePen(PS_SOLID, 1, RGB(95, 225, 255));
            HGDIOBJ oldP = SelectObject(hdc, hlPen);
            MoveToEx(hdc, 333, row_y0[i] + row_h - 2, NULL);
            LineTo(hdc, 480, row_y0[i] + row_h - 2);
            SelectObject(hdc, oldP);
            DeleteObject(hlPen);

            int pulse = ((g_ctx.frame_count / 14) % 2 == 0) ? 0 : 2;
            int tx = 319 + pulse;
            int cy = row_cy[i];
            POINT tri[3] = {
                { tx,     cy - 6 },
                { tx + 9, cy     },
                { tx,     cy + 6 }
            };
            HBRUSH triBr = CreateSolidBrush(RGB(115, 238, 255));
            HPEN triPen = CreatePen(PS_SOLID, 1, RGB(225, 252, 255));
            HGDIOBJ oB = SelectObject(hdc, triBr);
            HGDIOBJ oP = SelectObject(hdc, triPen);
            Polygon(hdc, tri, 3);
            SelectObject(hdc, oB);
            SelectObject(hdc, oP);
            DeleteObject(triBr);
            DeleteObject(triPen);
        }

        if (hover && g_ctx.mouse_clicked) {
            g_ctx.title_cursor = i;
            execute_title_screen_action();
            g_ctx.mouse_clicked = 0;
        }
    }

    // Aviso discreto caso clique em CARREGAR JOGO sem existir savegame.bin
    if (g_ctx.title_notice_timer > 0) {
        g_ctx.title_notice_timer--;
        int nx = 240, ny = 569, nw = 320, nh = 24;
        HBRUSH nBg = CreateSolidBrush(RGB(22, 28, 44));
        HPEN nPen = CreatePen(PS_SOLID, 2, RGB(240, 110, 95));
        HGDIOBJ oB = SelectObject(hdc, nBg);
        HGDIOBJ oP = SelectObject(hdc, nPen);
        RoundRect(hdc, nx, ny, nx + nw, ny + nh, 8, 8);
        SelectObject(hdc, oB);
        SelectObject(hdc, oP);
        DeleteObject(nBg);
        DeleteObject(nPen);

        SetBkMode(hdc, TRANSPARENT);
        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(255, 210, 195));
        RECT rNot = { nx, ny, nx + nw, ny + nh };
        DrawTextA(hdc, g_ctx.title_notice, -1, &rNot, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
    }
}

// Renderiza a Tela de Escolha do Protagonista (Bruno / Bianca)
static void render_character_select(HDC hdc) {
    RECT rBg = { 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT };
    HBRUSH bgBrush = CreateSolidBrush(RGB(18, 26, 38));
    FillRect(hdc, &rBg, bgBrush);
    DeleteObject(bgBrush);

    SetBkMode(hdc, TRANSPARENT);
    SelectObject(hdc, g_ctx.font_title);
    SetTextColor(hdc, RGB(255, 220, 60));
    RECT rTitle = { 0, 20, WINDOW_WIDTH, 56 };
    DrawTextA(hdc, "ESCOLHA SEU PROTAGONISTA", -1, &rTitle, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(190, 215, 240));
    RECT rSub = { 0, 56, WINDOW_WIDTH, 82 };
    DrawTextA(hdc, "Selecione o estudante da UNIFESP que ira viver esta jornada no mundo de Lolomon (AOC):", -1, &rSub, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    int cx[2] = { 65, 425 };
    int cy = 90, cw = 310, ch = 430;

    const char* names[2] = { "BRUNO", "BIANCA" };
    const char* titles[2] = { "Estudante Masculino (UNIFESP)", "Estudante Feminina (UNIFESP)" };
    const char* descs[2] = {
        "Focado, estrategista e destemido.\nPronto para explorar a Vila, cruzar o Bosque e vencer o Ginasio!",
        "Curiosa, dedicada e cheia de energia.\nApaixonada pela natureza e pronta para pesquisar e vencer batalhas!"
    };

    for (int i = 0; i < 2; i++) {
        int hover = (g_ctx.mouse_x >= cx[i] && g_ctx.mouse_x <= cx[i] + cw &&
                     g_ctx.mouse_y >= cy && g_ctx.mouse_y <= cy + ch);
        if (hover && g_ctx.mouse_active) g_ctx.char_select_cursor = i;
        int is_focused = (g_ctx.char_select_cursor == i);

        // Fundo do Card
        HBRUSH cBg = CreateSolidBrush(is_focused ? RGB(32, 48, 70) : RGB(24, 34, 50));
        HPEN cPen = CreatePen(PS_SOLID, is_focused ? 3 : 2, is_focused ? RGB(255, 230, 80) : RGB(65, 90, 125));
        SelectObject(hdc, cBg); SelectObject(hdc, cPen);
        RoundRect(hdc, cx[i], cy, cx[i] + cw, cy + ch, 14, 14);
        DeleteObject(cBg); DeleteObject(cPen);

        // Cabeçalho do Card
        SelectObject(hdc, g_ctx.font_title);
        SetTextColor(hdc, is_focused ? RGB(255, 240, 120) : RGB(255, 255, 255));
        RECT rName = { cx[i], cy + 12, cx[i] + cw, cy + 38 };
        DrawTextA(hdc, names[i], -1, &rName, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, is_focused ? RGB(140, 230, 160) : RGB(140, 185, 210));
        RECT rTag = { cx[i], cy + 38, cx[i] + cw, cy + 56 };
        DrawTextA(hdc, titles[i], -1, &rTag, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        // Retrato grande do protagonista com proporção anatômica preservada (184x316)
        if (g_ctx.portrait_gender[i]) {
            int port_h = 170;
            int port_w = (g_ctx.portrait_h[i] > 0) ? (int)((float)port_h * ((float)g_ctx.portrait_w[i] / (float)g_ctx.portrait_h[i]) + 0.5f) : 100;
            int port_x = cx[i] + (cw - port_w) / 2;
            int port_y = cy + 58;
            draw_contact_shadow(hdc, port_x + port_w / 2, port_y + port_h - 4, port_w / 2 - 6, 8, 90);
            draw_alpha_bitmap(hdc, port_x, port_y, port_w, port_h,
                              g_ctx.portrait_gender[i], g_ctx.portrait_w[i], g_ctx.portrait_h[i]);
        }

        // Preview animado do sprite andando no mapa (ciclo completo de 8 poses)
        int sp_x = cx[i] + 24;
        int sp_y = cy + 242;
        int walk_frame = (g_ctx.frame_count / 6) % PLAYER_WALK_FRAMES;
        HBITMAP hPrev = g_ctx.player_walk_sprites[i][DIR_DOWN][walk_frame];
        if (hPrev) {
            int pw = g_ctx.player_walk_w[i][DIR_DOWN][walk_frame];
            int ph = g_ctx.player_walk_h[i][DIR_DOWN][walk_frame];
            int prev_h = 68;
            int prev_w = (ph > 0) ? (int)((float)prev_h * ((float)pw / (float)ph) + 0.5f) : 40;
            int prev_x = sp_x + (40 - prev_w) / 2;
            int prev_y = sp_y + 60 - prev_h;
            draw_contact_shadow(hdc, sp_x + 20, sp_y + 55, 18, 6, 110);
            draw_alpha_bitmap(hdc, prev_x, prev_y, prev_w, prev_h, hPrev, pw, ph);
        }

        // Texto explicativo ao lado do sprite
        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(200, 220, 240));
        RECT rDesc = { cx[i] + 74, cy + 242, cx[i] + cw - 16, cy + 348 };
        DrawTextA(hdc, descs[i], -1, &rDesc, DT_LEFT | DT_WORDBREAK);

        // Botão de Seleção
        int btn_y = cy + 360;
        HBRUSH bBg = CreateSolidBrush(is_focused ? RGB(45, 185, 80) : RGB(32, 130, 58));
        HPEN bPen = CreatePen(PS_SOLID, 2, RGB(255, 255, 255));
        SelectObject(hdc, bBg); SelectObject(hdc, bPen);
        RoundRect(hdc, cx[i] + 25, btn_y, cx[i] + cw - 25, btn_y + 44, 8, 8);
        DeleteObject(bBg); DeleteObject(bPen);

        SelectObject(hdc, g_ctx.font_info);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rChoose = { cx[i] + 25, btn_y, cx[i] + cw - 25, btn_y + 44 };
        char choose_str[64];
        snprintf(choose_str, sizeof(choose_str), is_focused ? "> ESCOLHER %s [A] <" : "ESCOLHER %s", names[i]);
        DrawTextA(hdc, choose_str, -1, &rChoose, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (hover && g_ctx.mouse_clicked) {
            g_ctx.char_select_cursor = i;
            execute_character_select_action(i);
            g_ctx.mouse_clicked = 0;
        }
    }

    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(210, 225, 240));
    RECT rFoot = { 0, 545, WINDOW_WIDTH, 575 };
    DrawTextA(hdc, "Navegue com [ESQUERDA / DIREITA] | Pressione [A / ESPACO / ENTER] para escolher | [B / ESC] Voltar",
              -1, &rFoot, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
}

static void draw_stat_bar_row(HDC hdc, const char* label, int value, int max_val, int x, int y, COLORREF fill_col) {
    SetBkMode(hdc, TRANSPARENT);
    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(185, 205, 225));
    RECT rLbl = { x, y, x + 46, y + 18 };
    DrawTextA(hdc, label, -1, &rLbl, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

    int bx = x + 48;
    int bw = 248;
    int bh = 14;
    int by = y + 2;

    HPEN slotPen = CreatePen(PS_SOLID, 1, RGB(46, 62, 82));
    HBRUSH slotBg = CreateSolidBrush(RGB(14, 22, 32));
    HGDIOBJ oldP = SelectObject(hdc, slotPen);
    HGDIOBJ oldB = SelectObject(hdc, slotBg);
    RoundRect(hdc, bx, by, bx + bw, by + bh, 6, 6);
    SelectObject(hdc, oldP);
    SelectObject(hdc, oldB);
    DeleteObject(slotPen);
    DeleteObject(slotBg);

    float ratio = (max_val > 0) ? ((float)value / (float)max_val) : 0.0f;
    if (ratio > 1.0f) ratio = 1.0f;
    if (ratio < 0.05f) ratio = 0.05f;
    int fw = (int)((bw - 4) * ratio);
    if (fw < 6) fw = 6;

    HPEN nullPen = (HPEN)GetStockObject(NULL_PEN);
    HBRUSH fillBg = CreateSolidBrush(fill_col);
    oldP = SelectObject(hdc, nullPen);
    oldB = SelectObject(hdc, fillBg);
    RoundRect(hdc, bx + 2, by + 2, bx + 2 + fw, by + bh - 2, 4, 4);
    SelectObject(hdc, oldP);
    SelectObject(hdc, oldB);
    DeleteObject(fillBg);

    char val_str[16];
    snprintf(val_str, sizeof(val_str), "%d", value);
    SetTextColor(hdc, RGB(245, 250, 255));
    RECT rVal = { bx + bw + 6, y, x + 350, y + 18 };
    DrawTextA(hdc, val_str, -1, &rVal, DT_RIGHT | DT_VCENTER | DT_SINGLELINE);
}

// Renderiza a Tela de Inspecao Individual da Capsula do Pokemon Inicial (Laboratorio)
static void render_starter_select(HDC hdc) {
    int idx = g_ctx.starter_inspect_idx;
    if (idx < 0 || idx > 2) idx = 0;

    Pokemon starters[3] = {
        create_bearso(5),
        create_lavitite(5),
        create_tubarina(5)
    };
    Pokemon* p = &starters[idx];

    const COLORREF accent_cols[3] = {
        RGB(72, 235, 130),  // Planta
        RGB(255, 135, 45),  // Fogo
        RGB(65, 215, 255)   // Agua
    };
    const COLORREF dark_fills[3] = {
        RGB(18, 86, 48),
        RGB(115, 42, 18),
        RGB(18, 78, 122)
    };
    const char* cap_headers[3] = {
        "CAPSULA #01  //  PLANTA",
        "CAPSULA #02  //  FOGO",
        "CAPSULA #03  //  AGUA"
    };
    const char* roles[3] = {
        "Tanque Botanico  |  Alta Defesa e HP",
        "Atacante Piroclastico  |  Alto Ataque",
        "Versatil Hidrodinamica  |  Equilibrada"
    };
    const char* strong_vs[3] = { "AGUA / TERRA", "PLANTA", "FOGO / TERRA" };
    const char* weak_vs[3]   = { "FOGO", "AGUA / TERRA", "PLANTA / ELETR." };
    const char* prof_tips[3] = {
        "Bearso resiste bem golpes e tem grande vantagem contra o Ginasio de Terra!",
        "Lavitite possui o maior Ataque inicial. Otima forca ofensiva para o Bosque!",
        "Tubarina equilibra ataque e defesa, vencendo o Ginasio de Terra com folga!"
    };

    COLORREF accent = accent_cols[idx];

    // 1. Fundo tematico de laboratorio elaborado gerado por StarterUIAgent
    if (g_ctx.starter_bg_hbm[idx]) {
        draw_alpha_bitmap(hdc, 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT,
                          g_ctx.starter_bg_hbm[idx], g_ctx.starter_bg_w[idx], g_ctx.starter_bg_h[idx]);
    } else {
        RECT rBg = { 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT };
        HBRUSH bgBrush = CreateSolidBrush(dark_fills[idx]);
        FillRect(hdc, &rBg, bgBrush);
        DeleteObject(bgBrush);
    }

    // 2. Particulas elementais sutis animadas e anel pulsante sobre o palco esquerdo
    for (int pt = 0; pt < 12; pt++) {
        int px = 48 + ((pt * 29 + g_ctx.frame_count / ((pt % 2) + 2)) % 290);
        int py = 368 - ((g_ctx.frame_count * (1 + (pt % 2)) + pt * 31) % 275);
        int pr = 2 + (pt % 2);
        COLORREF pcol = (idx == 0) ? RGB(130, 255, 165) : (idx == 1 ? RGB(255, 190, 80) : RGB(145, 240, 255));
        HBRUSH ptBrush = CreateSolidBrush(pcol);
        HGDIOBJ oldB = SelectObject(hdc, ptBrush);
        HGDIOBJ oldP = SelectObject(hdc, GetStockObject(NULL_PEN));
        Ellipse(hdc, px - pr, py - pr, px + pr, py + pr);
        SelectObject(hdc, oldB);
        SelectObject(hdc, oldP);
        DeleteObject(ptBrush);
    }

    // 3. Cabecalho superior na placa chanfrada (96, 7, 608, 49)
    SetBkMode(hdc, TRANSPARENT);
    SelectObject(hdc, g_ctx.font_title);
    SetTextColor(hdc, RGB(248, 252, 255));
    RECT rHdr = { 96, 10, 704, 52 };
    DrawTextA(hdc, cap_headers[idx], -1, &rHdr, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    // 4. Palco esquerdo: sombra no pedestal + sprite oficial com flutuacao suave
    int float_dy = (int)(sin((double)g_ctx.frame_count * 0.085) * 4.5);
    draw_contact_shadow(hdc, 195, 344, 56, 12, 110);
    if (g_ctx.front_sprites[p->sprite_id]) {
        draw_alpha_bitmap(hdc, 99, 144 + float_dy, 192, 192,
                          g_ctx.front_sprites[p->sprite_id],
                          g_ctx.front_w[p->sprite_id], g_ctx.front_h[p->sprite_id]);
    }

    // Zona inferior do pedestal: Nome, Selo de Tipo e Nivel 5 (34..356, 408..490)
    char upper_name[32];
    snprintf(upper_name, sizeof(upper_name), "%s", p->name);
    for (int c = 0; upper_name[c]; c++) {
        if (upper_name[c] >= 'a' && upper_name[c] <= 'z') upper_name[c] -= 32;
    }

    SelectObject(hdc, g_ctx.font_title);
    SetTextColor(hdc, RGB(255, 255, 255));
    RECT rPName = { 34, 412, 356, 444 };
    DrawTextA(hdc, upper_name, -1, &rPName, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    unsigned long t_hex = get_type_color(p->type1);
    COLORREF t_col = RGB((t_hex >> 16) & 0xFF, (t_hex >> 8) & 0xFF, t_hex & 0xFF);
    HBRUSH typeBrush = CreateSolidBrush(t_col);
    HPEN typePen = CreatePen(PS_SOLID, 1, RGB(245, 250, 255));
    HGDIOBJ oldB = SelectObject(hdc, typeBrush);
    HGDIOBJ oldP = SelectObject(hdc, typePen);
    RoundRect(hdc, 72, 450, 186, 476, 8, 8);
    SelectObject(hdc, oldB);
    SelectObject(hdc, oldP);
    DeleteObject(typeBrush);
    DeleteObject(typePen);

    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(255, 255, 255));
    RECT rType = { 72, 450, 186, 476 };
    DrawTextA(hdc, get_type_name(p->type1), -1, &rType, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    HBRUSH lvBrush = CreateSolidBrush(RGB(22, 34, 52));
    HPEN lvPen = CreatePen(PS_SOLID, 1, accent);
    oldB = SelectObject(hdc, lvBrush);
    oldP = SelectObject(hdc, lvPen);
    RoundRect(hdc, 198, 450, 316, 476, 8, 8);
    SelectObject(hdc, oldB);
    SelectObject(hdc, oldP);
    DeleteObject(lvBrush);
    DeleteObject(lvPen);

    SetTextColor(hdc, RGB(255, 230, 110));
    RECT rLv = { 198, 450, 316, 476 };
    DrawTextA(hdc, "NIVEL 5", -1, &rLv, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    // 5. Painel direito de Dossie (398..756, 94..480)
    SelectObject(hdc, g_ctx.font_info);
    SetTextColor(hdc, accent);
    RECT rDossie = { 400, 96, 592, 116 };
    DrawTextA(hdc, "DOSSIE DO ESPECIME", -1, &rDossie, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

    char num_tag[24];
    snprintf(num_tag, sizeof(num_tag), "#00%d // INICIAL", idx + 1);
    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(180, 200, 220));
    RECT rNum = { 596, 96, 752, 116 };
    DrawTextA(hdc, num_tag, -1, &rNum, DT_RIGHT | DT_VCENTER | DT_SINGLELINE);

    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(220, 234, 248));
    RECT rRole = { 400, 120, 752, 138 };
    DrawTextA(hdc, roles[idx], -1, &rRole, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

    // Barras visuais dos 4 atributos
    draw_stat_bar_row(hdc, "HP",  p->max_hp, 46, 400, 148, RGB(88, 230, 132));
    draw_stat_bar_row(hdc, "ATQ", p->attack, 13, 400, 174, RGB(255, 124, 68));
    draw_stat_bar_row(hdc, "DEF", p->defense,13, 400, 200, RGB(92, 178, 255));
    draw_stat_bar_row(hdc, "AGI", p->agility,13, 400, 226, RGB(248, 212, 72));

    // Cartoes dos 2 golpes iniciais
    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(165, 190, 215));
    RECT rMvHdr = { 400, 250, 752, 266 };
    DrawTextA(hdc, "GOLPES INICIAIS:", -1, &rMvHdr, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

    for (int m = 0; m < 2; m++) {
        int mx = (m == 0) ? 400 : 580;
        int my = 268;
        int mw = 172;
        int mh = 58;
        Move* mv = &p->moves[m];
        unsigned long m_hex = get_type_color(mv->type);
        COLORREF m_col = RGB((m_hex >> 16) & 0xFF, (m_hex >> 8) & 0xFF, m_hex & 0xFF);

        HBRUSH mCard = CreateSolidBrush(RGB(18, 28, 42));
        HPEN mPen = CreatePen(PS_SOLID, 1, m_col);
        oldB = SelectObject(hdc, mCard);
        oldP = SelectObject(hdc, mPen);
        RoundRect(hdc, mx, my, mx + mw, my + mh, 8, 8);
        SelectObject(hdc, oldB);
        SelectObject(hdc, oldP);
        DeleteObject(mCard);
        DeleteObject(mPen);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(248, 252, 255));
        RECT rMName = { mx + 8, my + 6, mx + mw - 8, my + 26 };
        DrawTextA(hdc, mv->name, -1, &rMName, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

        HBRUSH mtBg = CreateSolidBrush(m_col);
        oldB = SelectObject(hdc, mtBg);
        oldP = SelectObject(hdc, GetStockObject(NULL_PEN));
        RoundRect(hdc, mx + 8, my + 31, mx + 70, my + 50, 5, 5);
        SelectObject(hdc, oldB);
        SelectObject(hdc, oldP);
        DeleteObject(mtBg);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rMType = { mx + 8, my + 31, mx + 70, my + 50 };
        DrawTextA(hdc, get_type_name(mv->type), -1, &rMType, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        char mstats[32];
        snprintf(mstats, sizeof(mstats), "P:%d PP:%d", mv->power, mv->max_pp);
        SetTextColor(hdc, RGB(215, 228, 240));
        RECT rMSt = { mx + 74, my + 31, mx + mw - 6, my + 50 };
        DrawTextA(hdc, mstats, -1, &rMSt, DT_RIGHT | DT_VCENTER | DT_SINGLELINE);
    }

    // Golpe desbloqueavel no nivel 7
    char lv7_buf[72];
    snprintf(lv7_buf, sizeof(lv7_buf), "Nv.7 desbloqueia: %s (Poder %d)", p->moves[2].name, p->moves[2].power);
    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, accent);
    RECT rLv7 = { 400, 329, 752, 348 };
    DrawTextA(hdc, lv7_buf, -1, &rLv7, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

    // Faixa de Vantagens / Cuidado
    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(120, 245, 165));
    RECT rStrLbl = { 400, 353, 460, 373 };
    DrawTextA(hdc, "FORTE:", -1, &rStrLbl, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    HBRUSH strBg = CreateSolidBrush(RGB(22, 82, 52));
    HPEN strPen = CreatePen(PS_SOLID, 1, RGB(80, 220, 130));
    oldB = SelectObject(hdc, strBg); oldP = SelectObject(hdc, strPen);
    RoundRect(hdc, 462, 353, 662, 373, 6, 6);
    SelectObject(hdc, oldB); SelectObject(hdc, oldP);
    DeleteObject(strBg); DeleteObject(strPen);
    SetTextColor(hdc, RGB(230, 255, 238));
    RECT rStrVal = { 462, 353, 662, 373 };
    DrawTextA(hdc, strong_vs[idx], -1, &rStrVal, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    SetTextColor(hdc, RGB(255, 150, 120));
    RECT rWkLbl = { 400, 377, 460, 397 };
    DrawTextA(hdc, "FRACO:", -1, &rWkLbl, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    HBRUSH wkBg = CreateSolidBrush(RGB(88, 32, 36));
    HPEN wkPen = CreatePen(PS_SOLID, 1, RGB(235, 105, 105));
    oldB = SelectObject(hdc, wkBg); oldP = SelectObject(hdc, wkPen);
    RoundRect(hdc, 462, 377, 662, 397, 6, 6);
    SelectObject(hdc, oldB); SelectObject(hdc, oldP);
    DeleteObject(wkBg); DeleteObject(wkPen);
    SetTextColor(hdc, RGB(255, 228, 228));
    RECT rWkVal = { 462, 377, 662, 397 };
    DrawTextA(hdc, weak_vs[idx], -1, &rWkVal, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    // Quadro de Dica do Prof. Carvalho com retrato
    HBRUSH tipBg = CreateSolidBrush(RGB(14, 22, 34));
    HPEN tipPen = CreatePen(PS_SOLID, 1, RGB(58, 86, 118));
    oldB = SelectObject(hdc, tipBg); oldP = SelectObject(hdc, tipPen);
    RoundRect(hdc, 400, 405, 752, 482, 10, 10);
    SelectObject(hdc, oldB); SelectObject(hdc, oldP);
    DeleteObject(tipBg); DeleteObject(tipPen);

    if (g_ctx.lab_prof_portrait_hbm) {
        draw_alpha_bitmap(hdc, 408, 414, 58, 58,
                          g_ctx.lab_prof_portrait_hbm, g_ctx.lab_prof_portrait_w, g_ctx.lab_prof_portrait_h);
    }
    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(255, 215, 95));
    RECT rTipHdr = { 474, 410, 744, 426 };
    DrawTextA(hdc, "ANALISE DO PROF. CARVALHO:", -1, &rTipHdr, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

    SetTextColor(hdc, RGB(220, 232, 245));
    RECT rTipBody = { 474, 428, 744, 478 };
    DrawTextA(hdc, prof_tips[idx], -1, &rTipBody, DT_LEFT | DT_WORDBREAK);

    // 6. Botoes inferiores na baia de dock (y = 523..566)
    int bx0 = 76, bw0 = 382, by0 = 523, bh0 = 43;
    int bx1 = 478, bw1 = 246, by1 = 523, bh1 = 43;

    int hov0 = (g_ctx.mouse_active && g_ctx.mouse_x >= bx0 && g_ctx.mouse_x <= bx0 + bw0 &&
                g_ctx.mouse_y >= by0 && g_ctx.mouse_y <= by0 + bh0);
    int hov1 = (g_ctx.mouse_active && g_ctx.mouse_x >= bx1 && g_ctx.mouse_x <= bx1 + bw1 &&
                g_ctx.mouse_y >= by1 && g_ctx.mouse_y <= by1 + bh1);
    if (hov0) g_ctx.starter_btn_cursor = 0;
    else if (hov1) g_ctx.starter_btn_cursor = 1;

    int foc0 = (g_ctx.starter_btn_cursor == 0);
    int foc1 = (g_ctx.starter_btn_cursor == 1);

    // Botao 0: ESCOLHER <POKEMON>
    COLORREF cBtnFill0 = (idx == 0) ? RGB(34, 148, 78) : (idx == 1 ? RGB(192, 74, 28) : RGB(28, 128, 188));
    if (foc0) {
        cBtnFill0 = (idx == 0) ? RGB(44, 178, 94) : (idx == 1 ? RGB(222, 92, 36) : RGB(36, 154, 222));
    }
    HBRUSH b0 = CreateSolidBrush(cBtnFill0);
    HPEN p0 = CreatePen(PS_SOLID, foc0 ? 3 : 1, foc0 ? RGB(255, 230, 90) : accent);
    oldB = SelectObject(hdc, b0); oldP = SelectObject(hdc, p0);
    RoundRect(hdc, bx0, by0, bx0 + bw0, by0 + bh0, 10, 10);
    SelectObject(hdc, oldB); SelectObject(hdc, oldP);
    DeleteObject(b0); DeleteObject(p0);

    char btn0_lbl[64];
    snprintf(btn0_lbl, sizeof(btn0_lbl), foc0 ? "> ESCOLHER %s [A] <" : "ESCOLHER %s [A]", upper_name);
    SelectObject(hdc, g_ctx.font_info);
    SetTextColor(hdc, RGB(255, 255, 255));
    RECT rB0 = { bx0, by0, bx0 + bw0, by0 + bh0 };
    DrawTextA(hdc, btn0_lbl, -1, &rB0, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    // Botao 1: VOLTAR A BANCADA
    HBRUSH b1 = CreateSolidBrush(foc1 ? RGB(56, 74, 98) : RGB(28, 38, 54));
    HPEN p1 = CreatePen(PS_SOLID, foc1 ? 3 : 1, foc1 ? RGB(255, 230, 90) : RGB(95, 118, 145));
    oldB = SelectObject(hdc, b1); oldP = SelectObject(hdc, p1);
    RoundRect(hdc, bx1, by1, bx1 + bw1, by1 + bh1, 10, 10);
    SelectObject(hdc, oldB); SelectObject(hdc, oldP);
    DeleteObject(b1); DeleteObject(p1);

    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, foc1 ? RGB(255, 255, 255) : RGB(205, 218, 235));
    RECT rB1 = { bx1, by1, bx1 + bw1, by1 + bh1 };
    DrawTextA(hdc, foc1 ? "> VOLTAR [B] <" : "VOLTAR [B]", -1, &rB1, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    if (hov0 && g_ctx.mouse_clicked) {
        g_ctx.starter_btn_cursor = 0;
        execute_starter_select_action(idx);
        g_ctx.mouse_clicked = 0;
    } else if (hov1 && g_ctx.mouse_clicked) {
        play_sfx(SFX_CLICK);
        g_ctx.starter_btn_cursor = 1;
        g_ctx.app_mode = APP_MODE_OVERWORLD;
        g_ctx.ovw_sub = OVW_SUB_NONE;
        g_ctx.mouse_clicked = 0;
    }

    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(170, 192, 215));
    RECT rFoot = { 0, 574, WINDOW_WIDTH, 595 };
    DrawTextA(hdc, "[ESQ/DIR] Alternar  |  [A/ESPACO/ENTER] Confirmar  |  [B/ESC] Voltar a Bancada",
              -1, &rFoot, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
}

typedef struct {
    int world_x;
    int world_y;
} BosqueTreePos;

static const BosqueTreePos BOSQUE_INTERIOR_TREES[] = {
    { 352,  104 },  // Norte - esquerda do mato alto 1 (topo)
    { 352,  204 },  // Norte - esquerda do mato alto 1 (base)
    { 800,  208 },  // Nordeste - abaixo do barranco superior
    { 644,  276 },  // Nordeste - curva interna da trilha
    { 228,  304 },  // Ilha do Lago Norte (árvore esquerda)
    { 400,  340 },  // Norte - abaixo do mato alto 1
    { 296,  376 },  // Ilha do Lago Norte (árvore direita)
    { 808,  404 },  // Leste - acima do tronco caído
    { 660,  508 },  // Centro-Leste (árvore superior)
    { 596,  576 },  // Centro-Leste (árvore inferior)
    { 784,  612 },  // Leste - abaixo do tronco caído
    { 516,  644 },  // Centro - curva da trilha
    { 280,  836 },  // Centro-Oeste - acima do barranco sul (esquerda)
    { 456,  832 },  // Centro-Oeste - acima do barranco sul (direita)
    { 360,  980 },  // Sul - ao lado da cachoeira/lago sul
    { 604, 1088 },  // Sudeste - abaixo do mato alto 4 (esquerda)
    { 804, 1096 }   // Sudeste - abaixo do mato alto 4 (direita)
};
#define BOSQUE_INTERIOR_TREES_COUNT (sizeof(BOSQUE_INTERIOR_TREES) / sizeof(BOSQUE_INTERIOR_TREES[0]))

typedef struct {
    int world_x;
    int world_y;
} VilaTreePos;

static const VilaTreePos VILA_INTERIOR_TREES[] = {
    { 100, 230 }, // Arbusto/Árvore lateral da Casa (tx 3, ty 8, base y=340)
    { 480, 160 }, // Árvore entre Casa e Estrada - Topo (tx 13, ty 6, base y=270)
    { 520, 220 }, // Árvore entre Casa e Estrada - Base (tx 14, ty 8, base y=330)
    { 720,  80 }, // Bosquete à esquerda do Laboratório 1 (tx 19, ty 4, base y=190)
    { 720, 170 }, // Bosquete à esquerda do Laboratório 2 (tx 19, ty 7, base y=280)
    { 720, 240 }  // Bosquete à esquerda do Laboratório 3 (tx 19, ty 8, base y=350)
};
#define VILA_INTERIOR_TREES_COUNT (sizeof(VILA_INTERIOR_TREES) / sizeof(VILA_INTERIOR_TREES[0]))

// Desenha um rastro translúcido sutil de brisa (vento) usando AlphaBlend 32bpp sem obstruir a gameplay
static void draw_subtle_wind_streak(HDC hdc, int x, int y, int w, int h, unsigned char max_alpha) {
    if (w <= 0 || h <= 0) return;
    if (x + w < 0 || x >= WINDOW_WIDTH || y + h < 0 || y >= WINDOW_HEIGHT) return;

    BITMAPINFO bmi;
    ZeroMemory(&bmi, sizeof(bmi));
    bmi.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bmi.bmiHeader.biWidth = w;
    bmi.bmiHeader.biHeight = -h;
    bmi.bmiHeader.biPlanes = 1;
    bmi.bmiHeader.biBitCount = 32;
    bmi.bmiHeader.biCompression = BI_RGB;

    void* pvBits = NULL;
    HDC hdcMem = CreateCompatibleDC(hdc);
    HBITMAP hbm = CreateDIBSection(hdcMem, &bmi, DIB_RGB_COLORS, &pvBits, NULL, 0);
    if (hbm && pvBits) {
        unsigned int* px = (unsigned int*)pvBits;
        float half_w = (float)w * 0.5f;
        for (int py = 0; py < h; py++) {
            // Deslocamento diagonal suave de brisa
            int row_shift = (h - 1 - py) * 3;
            for (int ix = 0; ix < w; ix++) {
                float dist = (float)(ix - row_shift) - half_w;
                if (dist < 0.0f) dist = -dist;
                float norm = 1.0f - (dist / half_w);
                if (norm > 0.0f) {
                    unsigned int a = (unsigned int)((float)max_alpha * norm * norm);
                    if (a > 255) a = 255;
                    // Cor branco-esverdeada suave pré-multiplicada (R=220, G=255, B=230)
                    unsigned int r = (220 * a) / 255;
                    unsigned int g = (255 * a) / 255;
                    unsigned int b = (230 * a) / 255;
                    px[py * w + ix] = (a << 24) | (r << 16) | (g << 8) | b;
                } else {
                    px[py * w + ix] = 0;
                }
            }
        }
        HGDIOBJ old = SelectObject(hdcMem, hbm);
        BLENDFUNCTION bf = { AC_SRC_OVER, 0, 255, AC_SRC_ALPHA };
        AlphaBlend(hdc, x, y, w, h, hdcMem, 0, 0, w, h, bf);
        SelectObject(hdcMem, old);
        DeleteObject(hbm);
    }
    DeleteDC(hdcMem);
}

// Desenha cortina preta translúcida para transições suaves de entrada/saída em edifícios
static void draw_screen_fade_overlay(HDC hdc, int alpha) {
    if (alpha <= 0) return;
    if (alpha > 255) alpha = 255;

    HDC hdcMem = CreateCompatibleDC(hdc);
    BITMAPINFO bmi = {0};
    bmi.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bmi.bmiHeader.biWidth = 1;
    bmi.bmiHeader.biHeight = -1;
    bmi.bmiHeader.biPlanes = 1;
    bmi.bmiHeader.biBitCount = 32;
    bmi.bmiHeader.biCompression = BI_RGB;

    void* pBits = NULL;
    HBITMAP hbm = CreateDIBSection(hdcMem, &bmi, DIB_RGB_COLORS, &pBits, NULL, 0);
    if (hbm && pBits) {
        ((unsigned int*)pBits)[0] = 0x00000000;
        HGDIOBJ old = SelectObject(hdcMem, hbm);
        BLENDFUNCTION bf = { AC_SRC_OVER, 0, (BYTE)alpha, 0 };
        AlphaBlend(hdc, 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT, hdcMem, 0, 0, 1, 1, bf);
        SelectObject(hdcMem, old);
        DeleteObject(hbm);
    }
    DeleteDC(hdcMem);
}

// Desenha o Sprite do Jogador com interpolação suave em pixels (player_screen_x, player_screen_y), bobbing e câmera
static void draw_player_sprite(HDC hdc) {
    int render_alpha = (g_ctx.vila_door_anim_active > 0) ? g_ctx.player_render_alpha : 255;
    if (render_alpha <= 0) return;

    int px = (int)(g_ctx.player_screen_x - g_ctx.cam_x);
    int base_py = (int)(g_ctx.player_screen_y - g_ctx.cam_y);
    int py = base_py;
    int g = (g_ctx.player_gender == GENDER_FEMALE) ? 1 : 0;
    int d = (int)g_ctx.player_dir;
    if (d < 0 || d > 3) d = 0;
    int f = g_ctx.player_walk_frame;
    if (f < 0 || f >= PLAYER_WALK_FRAMES) f = 0;

    HBITMAP hPlayer = NULL;
    int sp_w = 0, sp_h = 0;

    if (g_ctx.player_moving) {
        // Se estiver correndo e em movimento, utiliza o ciclo de 8 poses de corrida
        if (g_ctx.is_running) {
            hPlayer = g_ctx.player_run_sprites[g][d][f];
            sp_w = g_ctx.player_run_w[g][d][f];
            sp_h = g_ctx.player_run_h[g][d][f];
        }
        if (!hPlayer) {
            hPlayer = g_ctx.player_walk_sprites[g][d][f];
            sp_w = g_ctx.player_walk_w[g][d][f];
            sp_h = g_ctx.player_walk_h[g][d][f];
        }
    } else {
        // Personagem parado: exibe o sprite de repouso (idle) autêntico da direção (pés juntos no chão)
        hPlayer = g_ctx.player_idle_sprites[g][d];
        sp_w = g_ctx.player_idle_w[g][d];
        sp_h = g_ctx.player_idle_h[g][d];
        if (!hPlayer) {
            hPlayer = g_ctx.player_walk_sprites[g][d][0];
            sp_w = g_ctx.player_walk_w[g][d][0];
            sp_h = g_ctx.player_walk_h[g][d][0];
        }
    }
    if (hPlayer) {
        // Escala proporcional perfeita: 184x316 mapeado para largura 40px e altura 68px (sem distorcao)
        int draw_h = 68;
        int draw_w = (sp_h > 0) ? (int)((float)draw_h * ((float)sp_w / (float)sp_h) + 0.5f) : 40;
        int draw_x = px + (TILE_SIZE - draw_w) / 2;
        int draw_y = py + 55 - draw_h;
#if USE_UPDATED_PLAYER_SPRITES
        if (!g_ctx.player_moving && g_ctx.player_dir == DIR_DOWN) {
            draw_y += 1;
        }
#endif
        if (draw_y < 0) draw_y = 0; // Garantia absoluta contra fatiamento no topo da cabeça
        if (render_alpha < 255) {
            BYTE shadow_a = (BYTE)((110 * render_alpha) / 255);
            if (shadow_a > 4) draw_contact_shadow(hdc, px + 20, base_py + 54, 18, 6, shadow_a);
            draw_alpha_bitmap_with_opacity(hdc, draw_x, draw_y, draw_w, draw_h, hPlayer, sp_w, sp_h, render_alpha);
        } else {
            draw_contact_shadow(hdc, px + 20, base_py + 54, 18, 6, 110);
            draw_alpha_bitmap(hdc, draw_x, draw_y, draw_w, draw_h, hPlayer, sp_w, sp_h);
        }
    }
}

// Renderiza o Mapa 2D (Overworld), Jogador, Barra Superior e Modais (Centro Pokémon / Equipe / Diálogo)
// ---------------------------------------------------------------------------
// Menu de Aprender Golpes (exclusivo do Giralolo): troca qualquer um dos 3 golpes por qualquer golpe do jogo
// ---------------------------------------------------------------------------
#define LEARN_POOL_SIZE 15
static const int LEARN_POOL[LEARN_POOL_SIZE] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16 };

static int find_giralolo_in_team(void) {
    for (int i = 0; i < g_ctx.player_state.team_count; i++) {
        if (g_ctx.player_state.team[i].id == 6) return i;
    }
    return -1;
}

static void open_learn_menu(void) {
    int gi = find_giralolo_in_team();
    if (gi < 0) return;
    play_sfx(SFX_CLICK);
    g_ctx.learn_mon_idx = gi;
    g_ctx.learn_stage = 1;
    g_ctx.learn_slot_cursor = 0;
    g_ctx.learn_move_cursor = 0;
    g_ctx.learn_msg[0] = '\0';
}

static void execute_learn_move(void) {
    if (g_ctx.learn_mon_idx < 0 || g_ctx.learn_mon_idx >= g_ctx.player_state.team_count) return;
    play_sfx(SFX_CLICK);
    Pokemon* mon = &g_ctx.player_state.team[g_ctx.learn_mon_idx];
    int slot = g_ctx.learn_slot_cursor;
    if (slot < 0 || slot > 2) return;
    int mid = LEARN_POOL[g_ctx.learn_move_cursor];
    for (int k = 0; k < mon->num_moves; k++) {
        if (mon->moves[k].id == mid) {
            snprintf(g_ctx.learn_msg, sizeof(g_ctx.learn_msg), "%s ja conhece esse golpe!", mon->name);
            return;
        }
    }
    mon->moves[slot] = get_move_by_id(mid);
    snprintf(g_ctx.learn_msg, sizeof(g_ctx.learn_msg), "%s aprendeu %s!", mon->name, mon->moves[slot].name);
    if (g_ctx.learn_mon_idx == g_ctx.player_state.active_idx) {
        g_ctx.player = g_ctx.player_state.team[g_ctx.player_state.active_idx];
    }
    g_ctx.learn_stage = 1;
}

static void learn_menu_handle_key(WPARAM k) {
    if (g_ctx.learn_stage == 1) {
        if (is_gba_left(k)) g_ctx.learn_slot_cursor = (g_ctx.learn_slot_cursor + 2) % 3;
        else if (is_gba_right(k)) g_ctx.learn_slot_cursor = (g_ctx.learn_slot_cursor + 1) % 3;
        else if (is_gba_btn_a(k)) { play_sfx(SFX_CLICK); g_ctx.learn_stage = 2; g_ctx.learn_msg[0] = '\0'; }
        else if (is_gba_btn_b(k) || is_gba_start(k)) { play_sfx(SFX_CLICK); g_ctx.learn_stage = 0; }
    } else if (g_ctx.learn_stage == 2) {
        int col = g_ctx.learn_move_cursor / 8;
        int row = g_ctx.learn_move_cursor % 8;
        int rows = (col == 0) ? 8 : (LEARN_POOL_SIZE - 8);
        if (is_gba_up(k)) { row = (row + rows - 1) % rows; }
        else if (is_gba_down(k)) { row = (row + 1) % rows; }
        else if (is_gba_left(k) || is_gba_right(k)) {
            col = 1 - col;
            rows = (col == 0) ? 8 : (LEARN_POOL_SIZE - 8);
            if (row >= rows) row = rows - 1;
        } else if (is_gba_btn_a(k)) { execute_learn_move(); return; }
        else if (is_gba_btn_b(k) || is_gba_start(k)) { play_sfx(SFX_CLICK); g_ctx.learn_stage = 1; return; }
        g_ctx.learn_move_cursor = col * 8 + row;
        g_ctx.learn_msg[0] = '\0';
    }
}

static void render_learn_move_modal(HDC hdc) {
    if (g_ctx.learn_stage <= 0 || g_ctx.learn_mon_idx < 0 || g_ctx.learn_mon_idx >= g_ctx.player_state.team_count) return;
    Pokemon* mon = &g_ctx.player_state.team[g_ctx.learn_mon_idx];
    int bx = 50, by = 30, bw = 700, bh = 540;

    HBRUSH bBg = CreateSolidBrush(RGB(16, 20, 38));
    HPEN bPen = CreatePen(PS_SOLID, 3, RGB(176, 96, 232));
    HGDIOBJ oB = SelectObject(hdc, bBg), oP = SelectObject(hdc, bPen);
    RoundRect(hdc, bx, by, bx + bw, by + bh, 14, 14);
    SelectObject(hdc, oB); SelectObject(hdc, oP);
    DeleteObject(bBg); DeleteObject(bPen);

    SetBkMode(hdc, TRANSPARENT);
    SelectObject(hdc, g_ctx.font_title);
    SetTextColor(hdc, RGB(225, 170, 255));
    char title[96];
    snprintf(title, sizeof(title), "APRENDER GOLPE - %s", mon->name);
    RECT rT = { bx, by + 8, bx + bw, by + 38 };
    DrawTextA(hdc, title, -1, &rT, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, RGB(190, 215, 240));
    RECT rL1 = { bx + 20, by + 46, bx + bw - 20, by + 64 };
    DrawTextA(hdc, "1. Golpe a SUBSTITUIR:", -1, &rL1, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

    // Slots dos 3 golpes atuais
    for (int i = 0; i < 3; i++) {
        int sx = bx + 20 + i * 223, sy = by + 66, sw = 211, sh = 52;
        int hov = (g_ctx.mouse_active && g_ctx.mouse_x >= sx && g_ctx.mouse_x <= sx + sw &&
                   g_ctx.mouse_y >= sy && g_ctx.mouse_y <= sy + sh);
        if (hov && g_ctx.learn_stage == 1) g_ctx.learn_slot_cursor = i;
        int sel = (g_ctx.learn_slot_cursor == i);
        Move* mv = &mon->moves[i];
        unsigned long th = get_type_color(mv->type);
        COLORREF tcol = RGB((th >> 16) & 0xFF, (th >> 8) & 0xFF, th & 0xFF);
        HBRUSH sBg = CreateSolidBrush(sel ? RGB(52, 44, 86) : RGB(30, 36, 60));
        HPEN sPen = CreatePen(PS_SOLID, sel ? 3 : 2, (sel && g_ctx.learn_stage == 1) ? RGB(255, 240, 120) : (sel ? RGB(176, 96, 232) : tcol));
        oB = SelectObject(hdc, sBg); oP = SelectObject(hdc, sPen);
        RoundRect(hdc, sx, sy, sx + sw, sy + sh, 8, 8);
        SelectObject(hdc, oB); SelectObject(hdc, oP);
        DeleteObject(sBg); DeleteObject(sPen);
        HFONT slot_font = (strlen(mv->name) >= 15) ? g_ctx.font_small_pixel
                        : ((strlen(mv->name) >= 12) ? g_ctx.font_info : g_ctx.font_dialog);
        SelectObject(hdc, slot_font);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rN = { sx + 8, sy + 4, sx + sw - 6, sy + 26 };
        DrawTextA(hdc, mv->name, -1, &rN, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, tcol);
        char info[64];
        snprintf(info, sizeof(info), "%s  P:%d  PP:%d", get_type_name(mv->type), mv->power, mv->max_pp);
        RECT rI = { sx + 8, sy + 28, sx + sw - 6, sy + 48 };
        DrawTextA(hdc, info, -1, &rI, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
        if (hov && g_ctx.mouse_clicked && g_ctx.learn_stage == 1) {
            play_sfx(SFX_CLICK);
            g_ctx.learn_stage = 2; g_ctx.learn_msg[0] = '\0'; g_ctx.mouse_clicked = 0;
        }
    }

    SelectObject(hdc, g_ctx.font_small_pixel);
    SetTextColor(hdc, g_ctx.learn_stage == 2 ? RGB(255, 240, 120) : RGB(120, 140, 170));
    RECT rL2 = { bx + 20, by + 124, bx + bw - 20, by + 142 };
    DrawTextA(hdc, "2. NOVO golpe (qualquer golpe do jogo):", -1, &rL2, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

    // Grade de 15 golpes (2 colunas)
    for (int n = 0; n < LEARN_POOL_SIZE; n++) {
        int col = n / 8, row = n % 8;
        int cx = bx + 20 + col * 340, cy = by + 146 + row * 38, cw = 330, ch = 34;
        Move mv = get_move_by_id(LEARN_POOL[n]);
        int hov = (g_ctx.mouse_active && g_ctx.learn_stage == 2 && g_ctx.mouse_x >= cx && g_ctx.mouse_x <= cx + cw &&
                   g_ctx.mouse_y >= cy && g_ctx.mouse_y <= cy + ch);
        if (hov) g_ctx.learn_move_cursor = n;
        int sel = (g_ctx.learn_move_cursor == n) && g_ctx.learn_stage == 2;
        int known = 0;
        for (int k = 0; k < mon->num_moves; k++) if (mon->moves[k].id == mv.id) known = 1;
        unsigned long th = get_type_color(mv.type);
        COLORREF tcol = RGB((th >> 16) & 0xFF, (th >> 8) & 0xFF, th & 0xFF);
        HBRUSH cBg = CreateSolidBrush(sel ? RGB(60, 52, 96) : (known ? RGB(26, 44, 40) : RGB(28, 34, 56)));
        HPEN cPen = CreatePen(PS_SOLID, sel ? 3 : 1, sel ? RGB(255, 240, 120) : tcol);
        oB = SelectObject(hdc, cBg); oP = SelectObject(hdc, cPen);
        RoundRect(hdc, cx, cy, cx + cw, cy + ch, 6, 6);
        SelectObject(hdc, oB); SelectObject(hdc, oP);
        DeleteObject(cBg); DeleteObject(cPen);
        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, known ? RGB(130, 200, 150) : RGB(255, 255, 255));
        RECT rA = { cx + 8, cy, cx + 190, cy + ch };
        DrawTextA(hdc, mv.name, -1, &rA, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
        char info[48];
        snprintf(info, sizeof(info), "%s P:%d", get_type_name(mv.type), mv.power);
        SetTextColor(hdc, tcol);
        RECT rB2 = { cx + 150, cy, cx + cw - 8, cy + ch };
        DrawTextA(hdc, info, -1, &rB2, DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
        if (hov && g_ctx.mouse_clicked) {
            g_ctx.learn_move_cursor = n;
            execute_learn_move();
            g_ctx.mouse_clicked = 0;
        }
    }

    // Descricao do golpe em foco (alinhada exatamente a Coluna 1: x = bx+360 .. bx+690)
    if (g_ctx.learn_stage == 2) {
        Move fm = get_move_by_id(LEARN_POOL[g_ctx.learn_move_cursor]);
        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(210, 225, 245));
        RECT rD = { bx + 360, by + 146 + 7 * 38, bx + bw - 10, by + 146 + 7 * 38 + 38 };
        DrawTextA(hdc, fm.description, -1, &rD, DT_LEFT | DT_WORDBREAK | DT_NOPREFIX);
    }

    // Mensagem / dicas
    SelectObject(hdc, g_ctx.font_small_pixel);
    RECT rM = { bx + 20, by + bh - 40, bx + bw - 150, by + bh - 14 };
    if (g_ctx.learn_msg[0] != '\0') {
        SetTextColor(hdc, RGB(110, 245, 150));
        DrawTextA(hdc, g_ctx.learn_msg, -1, &rM, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
    } else {
        SetTextColor(hdc, RGB(150, 170, 200));
        DrawTextA(hdc, g_ctx.learn_stage == 1 ? "[Setas] Escolher slot  [A] Confirmar  [B] Fechar"
                                              : "[Setas] Escolher golpe  [A] Aprender  [B] Voltar",
                  -1, &rM, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
    }

    // Botao VOLTAR
    int vx = bx + bw - 130, vy = by + bh - 42, vw = 110, vh = 30;
    int hv = (g_ctx.mouse_active && g_ctx.mouse_x >= vx && g_ctx.mouse_x <= vx + vw &&
              g_ctx.mouse_y >= vy && g_ctx.mouse_y <= vy + vh);
    HBRUSH vBg = CreateSolidBrush(hv ? RGB(195, 60, 50) : RGB(145, 40, 35));
    HPEN vPen = CreatePen(PS_SOLID, 2, RGB(255, 255, 255));
    oB = SelectObject(hdc, vBg); oP = SelectObject(hdc, vPen);
    RoundRect(hdc, vx, vy, vx + vw, vy + vh, 8, 8);
    SelectObject(hdc, oB); SelectObject(hdc, oP);
    DeleteObject(vBg); DeleteObject(vPen);
    SetTextColor(hdc, RGB(255, 255, 255));
    RECT rV = { vx, vy, vx + vw, vy + vh };
    DrawTextA(hdc, "VOLTAR [B]", -1, &rV, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
    if (hv && g_ctx.mouse_clicked) {
        play_sfx(SFX_CLICK);
        g_ctx.learn_stage = (g_ctx.learn_stage == 2) ? 1 : 0;
        g_ctx.mouse_clicked = 0;
    }
}
static void render_overworld_scene(HDC hdc) {
    // 0. Limpa a tela com fundo escuro elegante para que margens de câmera suave e headroom fiquem perfeitas
    RECT rBg = { 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT };
    HBRUSH bgBrush = CreateSolidBrush(RGB(15, 20, 30));
    FillRect(hdc, &rBg, bgBrush);
    DeleteObject(bgBrush);

    // 1. Desenha o mapa atual (com suporte a câmera de rolagem quando o mapa for maior que a tela)
    HBITMAP hMap = g_ctx.map_bitmaps[g_ctx.current_map];
    if (hMap) {
        int world_w = get_map_world_w(g_ctx.current_map);
        int world_h = get_map_world_h(g_ctx.current_map);
        HDC hdcMemMap = CreateCompatibleDC(hdc);
        HGDIOBJ oldBmp = SelectObject(hdcMemMap, hMap);
        SetStretchBltMode(hdc, COLORONCOLOR);
        StretchBlt(hdc, -(int)g_ctx.cam_x, -(int)g_ctx.cam_y, world_w, world_h,
                   hdcMemMap, 0, 0, g_ctx.map_w[g_ctx.current_map], g_ctx.map_h[g_ctx.current_map], SRCCOPY);
        if (g_ctx.cam_y < 0.0f) {
            // Extende suavemente a borda superior do mapa (árvores/cenário) para preencher a margem do topo
            int top_gap = -(int)g_ctx.cam_y;
            StretchBlt(hdc, -(int)g_ctx.cam_x, 0, world_w, top_gap,
                       hdcMemMap, 0, 0, g_ctx.map_w[g_ctx.current_map], 2, SRCCOPY);
        }
        SelectObject(hdcMemMap, oldBmp);
        DeleteDC(hdcMemMap);
    }

    // 2. Camadas dinâmicas do Bosque Selvagem (Água animada, Grama ondulante, Obstáculos e Y-Sorting)
    if (g_ctx.current_map == MAP_BOSQUE) {
        int cam_ix = (int)g_ctx.cam_x;
        int cam_iy = (int)g_ctx.cam_y;

        // Camada A: Água animada com reflexos e ondulação pelo vento
        int water_f = (g_ctx.frame_count / 15) % 4;
        if (g_ctx.bosque_water_lake1_hbm[water_f]) {
            draw_alpha_bitmap(hdc, 80 - cam_ix, 80 - cam_iy, 320, 480,
                              g_ctx.bosque_water_lake1_hbm[water_f],
                              g_ctx.bosque_water_lake1_w, g_ctx.bosque_water_lake1_h);
        }
        if (g_ctx.bosque_water_lake2_hbm[water_f]) {
            draw_alpha_bitmap(hdc, 80 - cam_ix, 960 - cam_iy, 360, 280,
                              g_ctx.bosque_water_lake2_hbm[water_f],
                              g_ctx.bosque_water_lake2_w, g_ctx.bosque_water_lake2_h);
        }

        // Camada B.1: Grama alta animada ondulando suavemente com o vento
        int grass_f = (g_ctx.frame_count / 12) % 4;
        const int patch_coords[4][2] = {
            { 440, 200 }, // Patch 1 (Norte)
            { 280, 520 }, // Patch 2 (Oeste)
            { 640, 720 }, // Patch 3 (Leste)
            { 560, 960 }  // Patch 4 (Sul)
        };
        for (int p = 0; p < 4; p++) {
            if (g_ctx.bosque_grass_patch_hbm[p][grass_f]) {
                draw_alpha_bitmap(hdc, patch_coords[p][0] - cam_ix, patch_coords[p][1] - cam_iy,
                                  g_ctx.bosque_grass_patch_w[p], g_ctx.bosque_grass_patch_h[p],
                                  g_ctx.bosque_grass_patch_hbm[p][grass_f],
                                  g_ctx.bosque_grass_patch_w[p], g_ctx.bosque_grass_patch_h[p]);
            }
        }

        // Camada B.2: Grama alta aberta/amassada nos tiles onde o jogador está pisando
        if (g_ctx.bosque_grass_stepped_hbm[grass_f]) {
            if (g_ctx.player_moving) {
                float step_prog = (g_ctx.max_step_frames > 0)
                    ? ((float)g_ctx.move_step_frame / (float)g_ctx.max_step_frames) : 0.0f;
                if (step_prog < 0.75f && is_tall_grass_tile(MAP_BOSQUE, g_ctx.player_start_tx, g_ctx.player_start_ty)) {
                    draw_alpha_bitmap(hdc,
                        g_ctx.player_start_tx * TILE_SIZE - cam_ix,
                        g_ctx.player_start_ty * TILE_SIZE - cam_iy,
                        40, 40, g_ctx.bosque_grass_stepped_hbm[grass_f],
                        g_ctx.bosque_grass_stepped_w, g_ctx.bosque_grass_stepped_h);
                }
                if (step_prog >= 0.25f && is_tall_grass_tile(MAP_BOSQUE, g_ctx.player_target_tx, g_ctx.player_target_ty)) {
                    draw_alpha_bitmap(hdc,
                        g_ctx.player_target_tx * TILE_SIZE - cam_ix,
                        g_ctx.player_target_ty * TILE_SIZE - cam_iy,
                        40, 40, g_ctx.bosque_grass_stepped_hbm[grass_f],
                        g_ctx.bosque_grass_stepped_w, g_ctx.bosque_grass_stepped_h);
                }
            } else if (is_tall_grass_tile(MAP_BOSQUE, g_ctx.player_tx, g_ctx.player_ty)) {
                draw_alpha_bitmap(hdc,
                    g_ctx.player_tx * TILE_SIZE - cam_ix,
                    g_ctx.player_ty * TILE_SIZE - cam_iy,
                    40, 40, g_ctx.bosque_grass_stepped_hbm[grass_f],
                    g_ctx.bosque_grass_stepped_w, g_ctx.bosque_grass_stepped_h);
            }
        }

        // Camada C: Obstáculos do chão (Píer do Lago Norte, Pedra na Água, Pedra Terrestre, Tronco caído e Cercados)
        if (g_ctx.bosque_pier_hbm) {
            draw_alpha_bitmap(hdc, 76 - cam_ix, 246 - cam_iy, 80, 96,
                              g_ctx.bosque_pier_hbm, g_ctx.bosque_pier_w, g_ctx.bosque_pier_h);
        }
        if (g_ctx.bosque_water_rock_hbm) {
            draw_alpha_bitmap(hdc, 124 - cam_ix, 1112 - cam_iy, 48, 48,
                              g_ctx.bosque_water_rock_hbm, g_ctx.bosque_water_rock_w, g_ctx.bosque_water_rock_h);
        } else if (g_ctx.bosque_rock_hbm) {
            draw_alpha_bitmap(hdc, 124 - cam_ix, 1112 - cam_iy, 48, 48,
                              g_ctx.bosque_rock_hbm, g_ctx.bosque_rock_w, g_ctx.bosque_rock_h);
        }
        if (g_ctx.bosque_rock_hbm) {
            draw_alpha_bitmap(hdc, 806 - cam_ix, 776 - cam_iy, 48, 48,
                              g_ctx.bosque_rock_hbm, g_ctx.bosque_rock_w, g_ctx.bosque_rock_h);
        }
        if (g_ctx.bosque_log_hbm) {
            draw_alpha_bitmap(hdc, 796 - cam_ix, 514 - cam_iy, 80, 42,
                              g_ctx.bosque_log_hbm, g_ctx.bosque_log_w, g_ctx.bosque_log_h);
        }
        if (g_ctx.bosque_fence_hbm) {
            draw_alpha_bitmap(hdc, 432 - cam_ix, 1200 - cam_iy, 80, 40,
                              g_ctx.bosque_fence_hbm, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
            draw_alpha_bitmap(hdc, 564 - cam_ix, 1200 - cam_iy, 80, 40,
                              g_ctx.bosque_fence_hbm, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
        }

        // Camada D: Bordas da Floresta, Y-Sorting de Árvores Internas, Jogador e Imersão na Grama Alta
        if (g_ctx.bosque_border_trees_hbm) {
            draw_alpha_bitmap(hdc, -cam_ix, -cam_iy, 960, 1280,
                              g_ctx.bosque_border_trees_hbm,
                              g_ctx.bosque_border_trees_w, g_ctx.bosque_border_trees_h);
        }

        // Base de contato dos pés do jogador no mundo
        int player_base_world_y = (int)g_ctx.player_screen_y + 54;

        // 1. Árvores cujo tronco fica no fundo (atrás do jogador)
        if (g_ctx.bosque_tree_hbm) {
            for (size_t t = 0; t < BOSQUE_INTERIOR_TREES_COUNT; t++) {
                int tree_base_y = BOSQUE_INTERIOR_TREES[t].world_y + 110;
                if (tree_base_y <= player_base_world_y) {
                    draw_alpha_bitmap(hdc, BOSQUE_INTERIOR_TREES[t].world_x - cam_ix,
                                      BOSQUE_INTERIOR_TREES[t].world_y - cam_iy,
                                      80, 120, g_ctx.bosque_tree_hbm,
                                      g_ctx.bosque_tree_w, g_ctx.bosque_tree_h);
                }
            }
        }

        // 2. Renderiza o Jogador
        draw_player_sprite(hdc);

        // 2.5. Dinâmica de Imersão na Grama Alta (cobre metade inferior das pernas + splash de folhas ao caminhar)
        if (g_ctx.bosque_grass_fg_hbm[grass_f]) {
            if (g_ctx.player_moving) {
                float step_prog = (g_ctx.max_step_frames > 0)
                    ? ((float)g_ctx.move_step_frame / (float)g_ctx.max_step_frames) : 0.0f;
                int in_start_grass  = is_tall_grass_tile(MAP_BOSQUE, g_ctx.player_start_tx, g_ctx.player_start_ty);
                int in_target_grass = is_tall_grass_tile(MAP_BOSQUE, g_ctx.player_target_tx, g_ctx.player_target_ty);

                int draw_start_fg = 0;
                int draw_target_fg = 0;
                if (in_start_grass) {
                    if (g_ctx.player_dir == DIR_DOWN)    draw_start_fg = (step_prog < 0.45f);
                    else if (g_ctx.player_dir == DIR_UP) draw_start_fg = (step_prog < 0.75f);
                    else                                 draw_start_fg = (step_prog < 0.85f);
                }
                if (in_target_grass) {
                    if (g_ctx.player_dir == DIR_DOWN)    draw_target_fg = (step_prog >= 0.15f);
                    else if (g_ctx.player_dir == DIR_UP) draw_target_fg = (step_prog >= 0.35f);
                    else                                 draw_target_fg = (step_prog >= 0.15f);
                }

                if (draw_start_fg) {
                    draw_alpha_bitmap(hdc,
                        g_ctx.player_start_tx * TILE_SIZE - cam_ix,
                        g_ctx.player_start_ty * TILE_SIZE - cam_iy,
                        40, 40, g_ctx.bosque_grass_fg_hbm[grass_f],
                        g_ctx.bosque_grass_fg_w, g_ctx.bosque_grass_fg_h);
                }
                if (draw_target_fg) {
                    draw_alpha_bitmap(hdc,
                        g_ctx.player_target_tx * TILE_SIZE - cam_ix,
                        g_ctx.player_target_ty * TILE_SIZE - cam_iy,
                        40, 40, g_ctx.bosque_grass_fg_hbm[grass_f],
                        g_ctx.bosque_grass_fg_w, g_ctx.bosque_grass_fg_h);
                }

                // Splash dinâmico de folhas saltando ao redor dos pés durante a passada na grama
                if (in_start_grass || in_target_grass) {
                    int rustle_f = (int)(step_prog * 4.0f);
                    if (rustle_f < 0) rustle_f = 0;
                    if (rustle_f > 3) rustle_f = 3;
                    if (g_ctx.bosque_grass_rustle_hbm[rustle_f]) {
                        int r_dx = (int)(g_ctx.player_screen_x - g_ctx.cam_x) - 4;
                        int r_dy = (int)(g_ctx.player_screen_y - g_ctx.cam_y) + 18;
                        draw_alpha_bitmap(hdc, r_dx, r_dy, 48, 48,
                                          g_ctx.bosque_grass_rustle_hbm[rustle_f],
                                          g_ctx.bosque_grass_rustle_w, g_ctx.bosque_grass_rustle_h);
                    }
                }
            } else if (is_tall_grass_tile(MAP_BOSQUE, g_ctx.player_tx, g_ctx.player_ty)) {
                draw_alpha_bitmap(hdc,
                    g_ctx.player_tx * TILE_SIZE - cam_ix,
                    g_ctx.player_ty * TILE_SIZE - cam_iy,
                    40, 40, g_ctx.bosque_grass_fg_hbm[grass_f],
                    g_ctx.bosque_grass_fg_w, g_ctx.bosque_grass_fg_h);
            }
        }

        // 3. Árvores cujo tronco fica na frente (a copa cobre o jogador!)
        if (g_ctx.bosque_tree_hbm) {
            for (size_t t = 0; t < BOSQUE_INTERIOR_TREES_COUNT; t++) {
                int tree_base_y = BOSQUE_INTERIOR_TREES[t].world_y + 110;
                if (tree_base_y > player_base_world_y) {
                    draw_alpha_bitmap(hdc, BOSQUE_INTERIOR_TREES[t].world_x - cam_ix,
                                      BOSQUE_INTERIOR_TREES[t].world_y - cam_iy,
                                      80, 120, g_ctx.bosque_tree_hbm,
                                      g_ctx.bosque_tree_w, g_ctx.bosque_tree_h);
                }
            }
        }

        // Camada E: Efeito Ambiental Sutil de Vento e Folhas Voando pelo Bosque (não atrapalha a gameplay)
        for (int w = 0; w < 5; w++) {
            int period = 980;
            int speed = 3 + (w % 2);
            int wx = ((g_ctx.frame_count * speed + w * 215) % period) - 120;
            int wy = ((w * 118 + (g_ctx.frame_count / 3) + (int)(cam_iy * 0.25f)) % 560) + 16;
            int ww = 72 + (w % 3) * 18;
            draw_subtle_wind_streak(hdc, wx, wy, ww, 3, 30);
        }
        for (int lf = 0; lf < 6; lf++) {
            int leaf_f = ((g_ctx.frame_count / 10) + lf) % 4;
            if (g_ctx.bosque_wind_leaf_hbm[leaf_f]) {
                int period_x = 920;
                int lx = ((g_ctx.frame_count * (2 + (lf % 2)) + lf * 165) % period_x) - 60;
                int wave_y = ((g_ctx.frame_count / 8 + lf * 3) % 8) - 4;
                int ly = ((lf * 96 + (g_ctx.frame_count / 2) - (int)(cam_iy * 0.35f) + 1200) % 580) + wave_y;
                draw_alpha_bitmap(hdc, lx, ly, 16, 16,
                                  g_ctx.bosque_wind_leaf_hbm[leaf_f],
                                  g_ctx.bosque_wind_leaf_w, g_ctx.bosque_wind_leaf_h);
            }
        }
    } else if (g_ctx.current_map == MAP_VILA) {
        int cam_ix = (int)g_ctx.cam_x;
        int cam_iy = (int)g_ctx.cam_y;

        // 1. O Terreno Base já foi desenhado pelo Bloco 1 (cenario_vila.png via StretchBlt)

        // 2. Lago Sul: Água translúcida animada com ondas, reflexos, espuma e vitórias-régias
        int water_f = (g_ctx.frame_count / 15) % 4;
        if (g_ctx.vila_water_lake_hbm[water_f]) {
            draw_alpha_bitmap(hdc, 260 - cam_ix, 500 - cam_iy, 840, 380,
                              g_ctx.vila_water_lake_hbm[water_f],
                              g_ctx.vila_water_lake_w[water_f], g_ctx.vila_water_lake_h[water_f]);
        }

        // 3. Píer de Madeira sobre a água: postes laterais e deque alinhado à estrada central (x=609..690)
        if (g_ctx.vila_pier_hbm) {
            draw_alpha_bitmap(hdc, 567 - cam_ix, 450 - cam_iy, 166, 298,
                              g_ctx.vila_pier_hbm, g_ctx.vila_pier_w, g_ctx.vila_pier_h);
        }

        // 4. Casa da Mãe (282x200 px) com porta perfeitamente alinhada à estrada esquerda (x=315..358)
        if (g_ctx.vila_house_hbm) {
            draw_alpha_bitmap(hdc, 198 - cam_ix, 160 - cam_iy, 282, 200,
                              g_ctx.vila_house_hbm, g_ctx.vila_house_w, g_ctx.vila_house_h);
        }

        // 5. Laboratório do Prof. Carvalho (412x219 px) com portas alinhadas à estrada direita (x=974..1029)
        if (g_ctx.vila_lab_hbm) {
            draw_alpha_bitmap(hdc, 784 - cam_ix, 142 - cam_iy, 412, 219,
                              g_ctx.vila_lab_hbm, g_ctx.vila_lab_w, g_ctx.vila_lab_h);
        }

        // 5a. Porta Animada na fachada (Z-Order corrigido: desenhada ANTES do jogador para que ele entre pelo vão aberto!)
        if (g_ctx.vila_door_anim_active == 1) {
            // Porta da Casa da Mãe em (198 + 118, 160 + 133) = (316, 293)
            int df = g_ctx.vila_door_frame;
            if (df >= 0 && df < VILA_DOOR_FRAMES && g_ctx.vila_house_door_hbm[df]) {
                draw_alpha_bitmap(hdc, 316 - cam_ix, 293 - cam_iy, 40, 65,
                                  g_ctx.vila_house_door_hbm[df],
                                  g_ctx.vila_house_door_w[df], g_ctx.vila_house_door_h[df]);
            }
        } else if (g_ctx.vila_door_anim_active == 2) {
            // Portas do Laboratório em (784 + 177, 142 + 147) = (961, 289)
            int df = g_ctx.vila_door_frame;
            if (df >= 0 && df < VILA_DOOR_FRAMES && g_ctx.vila_lab_door_hbm[df]) {
                draw_alpha_bitmap(hdc, 961 - cam_ix, 289 - cam_iy, 80, 71,
                                  g_ctx.vila_lab_door_hbm[df],
                                  g_ctx.vila_lab_door_w[df], g_ctx.vila_lab_door_h[df]);
            }
        }

        // 5b. Cercas de Madeira nas Linhas de Propriedade da Casa e do Laboratório (ty = 9, y = 360)
        HBITMAP hFence = g_ctx.bosque_fence_hbm;
        if (hFence) {
            // Cercas da Casa da Mãe (Passagem aberta em tx=8, x=320..360)
            draw_alpha_bitmap(hdc, 200 - cam_ix, 360 - cam_iy, 80, 40, hFence, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
            draw_alpha_bitmap(hdc, 240 - cam_ix, 360 - cam_iy, 80, 40, hFence, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
            draw_alpha_bitmap(hdc, 360 - cam_ix, 360 - cam_iy, 80, 40, hFence, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
            draw_alpha_bitmap(hdc, 400 - cam_ix, 360 - cam_iy, 80, 40, hFence, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);

            // Cercas do Laboratório (Passagem aberta em tx=24..25, x=960..1040)
            draw_alpha_bitmap(hdc, 840 - cam_ix, 360 - cam_iy, 80, 40, hFence, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
            draw_alpha_bitmap(hdc, 880 - cam_ix, 360 - cam_iy, 80, 40, hFence, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
            draw_alpha_bitmap(hdc, 1040 - cam_ix, 360 - cam_iy, 80, 40, hFence, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
            draw_alpha_bitmap(hdc, 1080 - cam_ix, 360 - cam_iy, 80, 40, hFence, g_ctx.bosque_fence_w, g_ctx.bosque_fence_h);
        }

        // 6. Overlay das Árvores de Borda Perimétrica (1280x960 px)
        if (g_ctx.vila_border_trees_hbm) {
            draw_alpha_bitmap(hdc, -cam_ix, -cam_iy, 1280, 960,
                              g_ctx.vila_border_trees_hbm,
                              g_ctx.vila_border_trees_w, g_ctx.vila_border_trees_h);
        }

        // Base de contato dos pés do jogador no mundo
        int player_base_world_y = (int)g_ctx.player_screen_y + 54;

        // 7. Y-Sorting Fase 1: Árvores Internas cujo tronco fica atrás do jogador (tree_base_y <= player_base_world_y)
        HBITMAP hTree = g_ctx.bosque_tree_hbm;
        int tree_w = g_ctx.bosque_tree_w;
        int tree_h = g_ctx.bosque_tree_h;
        if (hTree) {
            for (size_t t = 0; t < VILA_INTERIOR_TREES_COUNT; t++) {
                int tree_base_y = VILA_INTERIOR_TREES[t].world_y + 110;
                if (tree_base_y <= player_base_world_y) {
                    draw_alpha_bitmap(hdc, VILA_INTERIOR_TREES[t].world_x - cam_ix,
                                      VILA_INTERIOR_TREES[t].world_y - cam_iy,
                                      80, 120, hTree, tree_w, tree_h);
                }
            }
        }

        // 8. Renderiza o Jogador
        draw_player_sprite(hdc);

        // 9. Y-Sorting Fase 2: Árvores Internas cujo tronco fica na frente do jogador (a copa cobre o jogador!)
        if (hTree) {
            for (size_t t = 0; t < VILA_INTERIOR_TREES_COUNT; t++) {
                int tree_base_y = VILA_INTERIOR_TREES[t].world_y + 110;
                if (tree_base_y > player_base_world_y) {
                    draw_alpha_bitmap(hdc, VILA_INTERIOR_TREES[t].world_x - cam_ix,
                                      VILA_INTERIOR_TREES[t].world_y - cam_iy,
                                      80, 120, hTree, tree_w, tree_h);
                }
            }
        }
    } else if (g_ctx.current_map == MAP_LABORATORIO) {
        int cam_ix = (int)g_ctx.cam_x;
        int cam_iy = (int)g_ctx.cam_y;

        // 1. Overlay de Capsula Vazia (apenas para o Pokémon que foi escolhido!)
        if (g_ctx.lab_chosen_starter >= 0 && g_ctx.lab_chosen_starter <= 2) {
            int cs = g_ctx.lab_chosen_starter;
            const int cap_rects[3][4] = {
                { 295, 123, 56, 72 }, // PLANTA (Bearso)
                { 375, 123, 56, 72 }, // FOGO (Lavitite)
                { 454, 123, 57, 72 }  // AGUA (Tubarina)
            };
            if (g_ctx.lab_capsule_empty_hbm[cs]) {
                draw_alpha_bitmap(hdc,
                                  cap_rects[cs][0] - cam_ix, cap_rects[cs][1] - cam_iy,
                                  cap_rects[cs][2], cap_rects[cs][3],
                                  g_ctx.lab_capsule_empty_hbm[cs],
                                  g_ctx.lab_capsule_empty_w[cs], g_ctx.lab_capsule_empty_h[cs]);
            }
        }

        // 2. Y-Sorting dinamico entre Prof. Carvalho, os 2 vasos de arvore e o Protagonista
        int player_base_world_y = (int)g_ctx.player_screen_y + 54;
        int prof_base_y = 394;
        int prof_h = 86;
        int prof_w = (g_ctx.lab_prof_h > 0)
            ? (int)((float)prof_h * ((float)g_ctx.lab_prof_w / (float)g_ctx.lab_prof_h) + 0.5f) : 33;
        int prof_dx = 400 - (prof_w / 2);
        int prof_dy = prof_base_y - prof_h;

        int tree_base_y = 550;

        // Passagem 1: entidades atras do jogador (base_y <= player_base_world_y)
        if (g_ctx.lab_prof_hbm && prof_base_y <= player_base_world_y) {
            draw_contact_shadow(hdc, 400 - cam_ix, prof_base_y - cam_iy, 17, 5, 110);
            draw_alpha_bitmap(hdc, prof_dx - cam_ix, prof_dy - cam_iy, prof_w, prof_h,
                              g_ctx.lab_prof_hbm, g_ctx.lab_prof_w, g_ctx.lab_prof_h);
        }
        if (g_ctx.lab_tree_hbm && tree_base_y <= player_base_world_y) {
            draw_alpha_bitmap(hdc, 212 - cam_ix, 439 - cam_iy, 61, 117,
                              g_ctx.lab_tree_hbm, g_ctx.lab_tree_w, g_ctx.lab_tree_h);
            draw_alpha_bitmap(hdc, 525 - cam_ix, 439 - cam_iy, 63, 117,
                              g_ctx.lab_tree_hbm, g_ctx.lab_tree_w, g_ctx.lab_tree_h);
        }

        // Jogador
        draw_player_sprite(hdc);

        // Passagem 2: entidades na frente do jogador (base_y > player_base_world_y)
        if (g_ctx.lab_prof_hbm && prof_base_y > player_base_world_y) {
            draw_contact_shadow(hdc, 400 - cam_ix, prof_base_y - cam_iy, 17, 5, 110);
            draw_alpha_bitmap(hdc, prof_dx - cam_ix, prof_dy - cam_iy, prof_w, prof_h,
                              g_ctx.lab_prof_hbm, g_ctx.lab_prof_w, g_ctx.lab_prof_h);
        }
        if (g_ctx.lab_tree_hbm && tree_base_y > player_base_world_y) {
            draw_alpha_bitmap(hdc, 212 - cam_ix, 439 - cam_iy, 61, 117,
                              g_ctx.lab_tree_hbm, g_ctx.lab_tree_w, g_ctx.lab_tree_h);
            draw_alpha_bitmap(hdc, 525 - cam_ix, 439 - cam_iy, 63, 117,
                              g_ctx.lab_tree_hbm, g_ctx.lab_tree_w, g_ctx.lab_tree_h);
        }

        // 3. Icone "!" na cabeca do Prof. Carvalho ao entrar no Laboratorio
        int show_excl = (g_ctx.lab_intro_phase == LAB_INTRO_EXCLAMATION) ||
                        (g_ctx.player_state.team_count == 0 && !g_ctx.lab_prof_chat_done &&
                         g_ctx.lab_intro_phase == LAB_INTRO_NONE);
        if (show_excl) {
            int bounce = 0;
            if (g_ctx.lab_intro_phase == LAB_INTRO_EXCLAMATION && g_ctx.lab_intro_timer < 12) {
                bounce = (int)(sin((double)g_ctx.lab_intro_timer * (3.14159 / 12.0)) * 7.0);
            } else {
                bounce = (int)(sin((double)g_ctx.frame_count * 0.14) * 2.5);
            }
            int bx = 400 - cam_ix;
            int by = prof_dy - 26 - bounce - cam_iy;
            if (by < 14) by = 14;

            HBRUSH bubBg = CreateSolidBrush(RGB(255, 252, 240));
            HPEN bubPen = CreatePen(PS_SOLID, 2, RGB(28, 34, 48));
            HGDIOBJ oldB = SelectObject(hdc, bubBg);
            HGDIOBJ oldP = SelectObject(hdc, bubPen);
            RoundRect(hdc, bx - 13, by - 14, bx + 13, by + 12, 8, 8);
            POINT tri[3] = { { bx - 5, by + 11 }, { bx + 5, by + 11 }, { bx, by + 18 } };
            Polygon(hdc, tri, 3);
            SelectObject(hdc, oldB);
            SelectObject(hdc, oldP);
            DeleteObject(bubBg);
            DeleteObject(bubPen);

            SetBkMode(hdc, TRANSPARENT);
            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(215, 32, 42));
            RECT rEx = { bx - 12, by - 14, bx + 12, by + 12 };
            DrawTextA(hdc, "!", -1, &rEx, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
        }
    } else if (g_ctx.current_map == MAP_CASA) {
        int cam_ix = (int)g_ctx.cam_x;
        int cam_iy = (int)g_ctx.cam_y;
        int player_base_world_y = (int)g_ctx.player_screen_y + 54;

        // Passagem 1: entidades atras do jogador (Mae y=274, Luminaria y=374, Arvores y=548)
        if (g_ctx.casa_mae_hbm && 274 <= player_base_world_y) {
            draw_contact_shadow(hdc, 460 - cam_ix, 274 - cam_iy, 15, 5, 110);
            draw_alpha_bitmap(hdc, 445 - cam_ix, 198 - cam_iy, 31, 76,
                              g_ctx.casa_mae_hbm, g_ctx.casa_mae_w, g_ctx.casa_mae_h);
        }
        if (g_ctx.casa_floor_lamp_hbm && 374 <= player_base_world_y) {
            draw_alpha_bitmap(hdc, 398 - cam_ix, 289 - cam_iy, 30, 90,
                              g_ctx.casa_floor_lamp_hbm, g_ctx.casa_floor_lamp_w, g_ctx.casa_floor_lamp_h);
        }
        if (g_ctx.casa_tree_large_hbm && 548 <= player_base_world_y) {
            draw_alpha_bitmap(hdc, 34 - cam_ix, 435 - cam_iy, 64, 118,
                              g_ctx.casa_tree_large_hbm, g_ctx.casa_tree_large_w, g_ctx.casa_tree_large_h);
            draw_alpha_bitmap(hdc, 701 - cam_ix, 435 - cam_iy, 64, 118,
                              g_ctx.casa_tree_large_hbm, g_ctx.casa_tree_large_w, g_ctx.casa_tree_large_h);
        }

        draw_player_sprite(hdc);

        // Passagem 2: entidades na frente do jogador
        if (g_ctx.casa_mae_hbm && 274 > player_base_world_y) {
            draw_contact_shadow(hdc, 460 - cam_ix, 274 - cam_iy, 15, 5, 110);
            draw_alpha_bitmap(hdc, 445 - cam_ix, 198 - cam_iy, 31, 76,
                              g_ctx.casa_mae_hbm, g_ctx.casa_mae_w, g_ctx.casa_mae_h);
        }
        if (g_ctx.casa_floor_lamp_hbm && 374 > player_base_world_y) {
            draw_alpha_bitmap(hdc, 398 - cam_ix, 289 - cam_iy, 30, 90,
                              g_ctx.casa_floor_lamp_hbm, g_ctx.casa_floor_lamp_w, g_ctx.casa_floor_lamp_h);
        }
        if (g_ctx.casa_tree_large_hbm && 548 > player_base_world_y) {
            draw_alpha_bitmap(hdc, 34 - cam_ix, 435 - cam_iy, 64, 118,
                              g_ctx.casa_tree_large_hbm, g_ctx.casa_tree_large_w, g_ctx.casa_tree_large_h);
            draw_alpha_bitmap(hdc, 701 - cam_ix, 435 - cam_iy, 64, 118,
                              g_ctx.casa_tree_large_hbm, g_ctx.casa_tree_large_w, g_ctx.casa_tree_large_h);
        }
    } else if (g_ctx.current_map == MAP_QUARTO) {
        int cam_ix = (int)g_ctx.cam_x;
        int cam_iy = (int)g_ctx.cam_y;
        int player_base_world_y = (int)g_ctx.player_screen_y + 54;

        // Easter Egg pos-Ginasio: guarda-roupa aberto revelando portal dimensional
        if (g_ctx.gym_leader_defeated && g_ctx.quarto_wardrobe_portal_hbm) {
            draw_alpha_bitmap(hdc, 409 - cam_ix, 61 - cam_iy, 138, 140,
                              g_ctx.quarto_wardrobe_portal_hbm,
                              g_ctx.quarto_wardrobe_portal_w, g_ctx.quarto_wardrobe_portal_h);
            // Particulas cintilantes discretas sobre o vortice
            for (int sp = 0; sp < 4; sp++) {
                double ang = (double)g_ctx.frame_count * 0.09 + sp * 1.57;
                int sx = 478 - cam_ix + (int)(cos(ang) * 18.0);
                int sy = 140 - cam_iy + (int)(sin(ang) * 26.0);
                HBRUSH spBr = CreateSolidBrush((sp % 2 == 0) ? RGB(150, 245, 255) : RGB(215, 160, 255));
                HGDIOBJ oldB = SelectObject(hdc, spBr);
                HGDIOBJ oldP = SelectObject(hdc, GetStockObject(NULL_PEN));
                Ellipse(hdc, sx - 2, sy - 2, sx + 3, sy + 3);
                SelectObject(hdc, oldB); SelectObject(hdc, oldP);
                DeleteObject(spBr);
            }
        }

        if (g_ctx.casa_tree_large_hbm && 548 <= player_base_world_y) {
            draw_alpha_bitmap(hdc, 701 - cam_ix, 435 - cam_iy, 64, 118,
                              g_ctx.casa_tree_large_hbm, g_ctx.casa_tree_large_w, g_ctx.casa_tree_large_h);
        }

        draw_player_sprite(hdc);

        if (g_ctx.casa_tree_large_hbm && 548 > player_base_world_y) {
            draw_alpha_bitmap(hdc, 701 - cam_ix, 435 - cam_iy, 64, 118,
                              g_ctx.casa_tree_large_hbm, g_ctx.casa_tree_large_w, g_ctx.casa_tree_large_h);
        }
    } else if (g_ctx.current_map == MAP_CAVERNA) {
        int cam_ix = (int)g_ctx.cam_x;
        int cam_iy = (int)g_ctx.cam_y;
        int player_base_world_y = (int)g_ctx.player_screen_y + 54;
        int gira_base_y = 198;
        int hover = (int)(sin((double)g_ctx.frame_count * 0.11) * 3.0);
        int show_gira = (!g_ctx.giralolo_done && g_ctx.caverna_giralolo_hbm);

        // Giralolo meditando levitando no platô (sprite 72x90 centrado no tile 14,4)
        if (show_gira && gira_base_y <= player_base_world_y) {
            draw_alpha_bitmap(hdc, 544 - cam_ix, 108 + hover - cam_iy, 72, 90,
                              g_ctx.caverna_giralolo_hbm,
                              g_ctx.caverna_giralolo_w, g_ctx.caverna_giralolo_h);
        }

        draw_player_sprite(hdc);

        if (show_gira && gira_base_y > player_base_world_y) {
            draw_alpha_bitmap(hdc, 544 - cam_ix, 108 + hover - cam_iy, 72, 90,
                              g_ctx.caverna_giralolo_hbm,
                              g_ctx.caverna_giralolo_w, g_ctx.caverna_giralolo_h);
        }

        // Armario de entrada/saída na parte inferior (desenhado à frente do jogador, brilho sobre o vórtice)
        if (g_ctx.cave_wardrobe_hbm) {
            draw_alpha_bitmap(hdc, 475 - cam_ix, 1089 - cam_iy, 130, 151,
                              g_ctx.cave_wardrobe_hbm,
                              g_ctx.cave_wardrobe_w, g_ctx.cave_wardrobe_h);
        }
    } else if (g_ctx.current_map == MAP_CIDADE) {
        int cam_ix = (int)g_ctx.cam_x;
        int cam_iy = (int)g_ctx.cam_y;
        int player_base_world_y = (int)g_ctx.player_screen_y + 54;
        int ff = (g_ctx.frame_count / 6) % CIDADE_FOUNTAIN_FRAMES;
        int fountain_base_y = 398;

        // Portas animadas da Lolo Store (3) e do Lolo Center (4) desenhadas ANTES do jogador
        if (g_ctx.vila_door_anim_active == 3) {
            int df = g_ctx.vila_door_frame;
            if (df >= 0 && df < VILA_DOOR_FRAMES && g_ctx.cidade_store_door_hbm[df]) {
                draw_alpha_bitmap(hdc, 80 - cam_ix, 303 - cam_iy, 40, 57,
                                  g_ctx.cidade_store_door_hbm[df],
                                  g_ctx.cidade_store_door_w[df], g_ctx.cidade_store_door_h[df]);
            }
        } else if (g_ctx.vila_door_anim_active == 4) {
            int df = g_ctx.vila_door_frame;
            if (df >= 0 && df < VILA_DOOR_FRAMES && g_ctx.cidade_center_door_hbm[df]) {
                draw_alpha_bitmap(hdc, 680 - cam_ix, 303 - cam_iy, 40, 57,
                                  g_ctx.cidade_center_door_hbm[df],
                                  g_ctx.cidade_center_door_w[df], g_ctx.cidade_center_door_h[df]);
            }
        }

        // Fonte central animada (Y-sorting com o jogador)
        if (g_ctx.cidade_fountain_hbm[ff] && fountain_base_y <= player_base_world_y) {
            draw_alpha_bitmap(hdc, 340 - cam_ix, 290 - cam_iy, 120, 110,
                              g_ctx.cidade_fountain_hbm[ff],
                              g_ctx.cidade_fountain_w[ff], g_ctx.cidade_fountain_h[ff]);
        }

        draw_player_sprite(hdc);

        if (g_ctx.cidade_fountain_hbm[ff] && fountain_base_y > player_base_world_y) {
            draw_alpha_bitmap(hdc, 340 - cam_ix, 290 - cam_iy, 120, 110,
                              g_ctx.cidade_fountain_hbm[ff],
                              g_ctx.cidade_fountain_w[ff], g_ctx.cidade_fountain_h[ff]);
        }
    } else if (g_ctx.current_map == MAP_GINASIO) {
        int cam_ix = (int)g_ctx.cam_x;
        int cam_iy = (int)g_ctx.cam_y;
        int player_base_world_y = (int)g_ctx.player_screen_y + 54;
        int lead_base_y = 232, disc1_base_y = 356, disc2_base_y = 436;
        int lw = g_ctx.gym_leader_w > 0 ? g_ctx.gym_leader_w : 54;
        int lh = g_ctx.gym_leader_h > 0 ? g_ctx.gym_leader_h : 88;
        int dw1 = g_ctx.gym_disciple_east_w > 0 ? g_ctx.gym_disciple_east_w : 31;
        int dh1 = g_ctx.gym_disciple_east_h > 0 ? g_ctx.gym_disciple_east_h : 78;
        int dw2 = g_ctx.gym_disciple_west_w > 0 ? g_ctx.gym_disciple_west_w : 31;
        int dh2 = g_ctx.gym_disciple_west_h > 0 ? g_ctx.gym_disciple_west_h : 78;

        // Passagem 1: NPCs atras do jogador
        if (g_ctx.gym_leader_hbm && lead_base_y <= player_base_world_y) {
            draw_contact_shadow(hdc, 400 - cam_ix, lead_base_y - cam_iy, 24, 6, 115);
            draw_alpha_bitmap(hdc, 400 - lw / 2 - cam_ix, lead_base_y - lh - cam_iy, lw, lh,
                              g_ctx.gym_leader_hbm, g_ctx.gym_leader_w, g_ctx.gym_leader_h);
        }
        if (g_ctx.gym_disciple_east_hbm && disc1_base_y <= player_base_world_y) {
            draw_contact_shadow(hdc, 260 - cam_ix, disc1_base_y - cam_iy, 15, 5, 110);
            draw_alpha_bitmap(hdc, 260 - dw1 / 2 - cam_ix, disc1_base_y - dh1 - cam_iy, dw1, dh1,
                              g_ctx.gym_disciple_east_hbm, g_ctx.gym_disciple_east_w, g_ctx.gym_disciple_east_h);
        }
        if (g_ctx.gym_disciple_west_hbm && disc2_base_y <= player_base_world_y) {
            draw_contact_shadow(hdc, 540 - cam_ix, disc2_base_y - cam_iy, 15, 5, 110);
            draw_alpha_bitmap(hdc, 540 - dw2 / 2 - cam_ix, disc2_base_y - dh2 - cam_iy, dw2, dh2,
                              g_ctx.gym_disciple_west_hbm, g_ctx.gym_disciple_west_w, g_ctx.gym_disciple_west_h);
        }

        draw_player_sprite(hdc);

        // Passagem 2: NPCs na frente do jogador
        if (g_ctx.gym_leader_hbm && lead_base_y > player_base_world_y) {
            draw_contact_shadow(hdc, 400 - cam_ix, lead_base_y - cam_iy, 24, 6, 115);
            draw_alpha_bitmap(hdc, 400 - lw / 2 - cam_ix, lead_base_y - lh - cam_iy, lw, lh,
                              g_ctx.gym_leader_hbm, g_ctx.gym_leader_w, g_ctx.gym_leader_h);
        }
        if (g_ctx.gym_disciple_east_hbm && disc1_base_y > player_base_world_y) {
            draw_contact_shadow(hdc, 260 - cam_ix, disc1_base_y - cam_iy, 15, 5, 110);
            draw_alpha_bitmap(hdc, 260 - dw1 / 2 - cam_ix, disc1_base_y - dh1 - cam_iy, dw1, dh1,
                              g_ctx.gym_disciple_east_hbm, g_ctx.gym_disciple_east_w, g_ctx.gym_disciple_east_h);
        }
        if (g_ctx.gym_disciple_west_hbm && disc2_base_y > player_base_world_y) {
            draw_contact_shadow(hdc, 540 - cam_ix, disc2_base_y - cam_iy, 15, 5, 110);
            draw_alpha_bitmap(hdc, 540 - dw2 / 2 - cam_ix, disc2_base_y - dh2 - cam_iy, dw2, dh2,
                              g_ctx.gym_disciple_west_hbm, g_ctx.gym_disciple_west_w, g_ctx.gym_disciple_west_h);
        }
    } else {
        // Demais mapas: renderiza o jogador normalmente
        draw_player_sprite(hdc);
    }

    // 3. Botao Flutuante de START / MENU (Discreto e limpo, sem barra superior cobrindo o mapa)
    if (g_ctx.ovw_sub == OVW_SUB_NONE && !is_lab_cutscene_locking_input()) {
        int btn_start_x = 665, btn_start_y = 12, btn_start_w = 120, btn_start_h = 32;
        int h_s = (g_ctx.mouse_active && g_ctx.mouse_x >= btn_start_x && g_ctx.mouse_x <= btn_start_x + btn_start_w &&
                   g_ctx.mouse_y >= btn_start_y && g_ctx.mouse_y <= btn_start_y + btn_start_h);

        HBRUSH sBg = CreateSolidBrush(h_s ? RGB(55, 115, 185) : RGB(22, 32, 48));
        HPEN sPen = CreatePen(PS_SOLID, 2, h_s ? RGB(255, 240, 120) : RGB(224, 160, 40));
        HGDIOBJ oldSB = SelectObject(hdc, sBg);
        HGDIOBJ oldSP = SelectObject(hdc, sPen);
        RoundRect(hdc, btn_start_x, btn_start_y, btn_start_x + btn_start_w, btn_start_y + btn_start_h, 8, 8);
        SelectObject(hdc, oldSB);
        SelectObject(hdc, oldSP);
        DeleteObject(sBg); DeleteObject(sPen);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rS = { btn_start_x, btn_start_y, btn_start_x + btn_start_w, btn_start_y + btn_start_h };
        DrawTextA(hdc, "MENU [ENTER]", -1, &rS, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (h_s && g_ctx.mouse_clicked) {
            play_sfx(SFX_CLICK);
            g_ctx.ovw_sub = OVW_SUB_START_MENU;
            g_ctx.mouse_clicked = 0;
        }
    }

    // 4. Sub-Estado: Caixa de Diálogo GBA na parte inferior
    if (g_ctx.ovw_sub == OVW_SUB_DIALOG) {
        int speaker = (g_ctx.ovw_dialog_queue_count > 0 && g_ctx.ovw_dialog_queue_idx < g_ctx.ovw_dialog_queue_count)
            ? g_ctx.ovw_dialog_speaker[g_ctx.ovw_dialog_queue_idx] : 0;

        HBRUSH dOuter = CreateSolidBrush(RGB(36, 42, 56));
        HPEN dPen = CreatePen(PS_SOLID, 3, RGB(224, 154, 40));
        HGDIOBJ oldB = SelectObject(hdc, dOuter);
        HGDIOBJ oldP = SelectObject(hdc, dPen);
        RoundRect(hdc, 30, 455, 770, 585, 12, 12);
        SelectObject(hdc, oldB);
        SelectObject(hdc, oldP);
        DeleteObject(dOuter);
        DeleteObject(dPen);

        HBRUSH dInner = CreateSolidBrush(RGB(244, 242, 230));
        oldB = SelectObject(hdc, dInner);
        oldP = SelectObject(hdc, GetStockObject(NULL_PEN));
        RoundRect(hdc, 40, 465, 760, 575, 8, 8);
        SelectObject(hdc, oldB);
        SelectObject(hdc, oldP);
        DeleteObject(dInner);

        int text_left = 56;
        if (speaker >= 1 && speaker <= 5) {
            const char* spk_name = (speaker == 1) ? "PROF. CARVALHO"
                : ((speaker == 3) ? "MAE"
                : ((speaker == 4) ? "LIDER DA TERRA"
                : ((speaker == 5) ? "DISCIPULO"
                : ((g_ctx.player_gender == GENDER_MALE) ? "BRUNO" : "BIANCA"))));
            COLORREF spk_bg = (speaker == 1) ? RGB(196, 126, 26)
                : ((speaker == 3) ? RGB(196, 86, 112)
                : ((speaker == 4) ? RGB(142, 84, 38)
                : ((speaker == 5) ? RGB(166, 108, 48)
                : ((g_ctx.player_gender == GENDER_MALE) ? RGB(36, 126, 72) : RGB(44, 118, 178)))));

            HBRUSH spBg = CreateSolidBrush(spk_bg);
            HPEN spPen = CreatePen(PS_SOLID, 2, RGB(255, 240, 170));
            oldB = SelectObject(hdc, spBg); oldP = SelectObject(hdc, spPen);
            RoundRect(hdc, 44, 436, 236, 462, 8, 8);
            SelectObject(hdc, oldB); SelectObject(hdc, oldP);
            DeleteObject(spBg); DeleteObject(spPen);

            SetBkMode(hdc, TRANSPARENT);
            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(255, 255, 255));
            RECT rSpk = { 44, 436, 236, 462 };
            DrawTextA(hdc, spk_name, -1, &rSpk, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            // Retrato emoldurado a esquerda da caixa de dialogo (50, 476, 82x82)
            HBRUSH portBg = CreateSolidBrush(RGB(20, 32, 50));
            HPEN portPen = CreatePen(PS_SOLID, 2, spk_bg);
            oldB = SelectObject(hdc, portBg); oldP = SelectObject(hdc, portPen);
            RoundRect(hdc, 50, 474, 134, 558, 10, 10);
            SelectObject(hdc, oldB); SelectObject(hdc, oldP);
            DeleteObject(portBg); DeleteObject(portPen);

            if (speaker == 1 && g_ctx.lab_prof_portrait_hbm) {
                draw_alpha_bitmap(hdc, 53, 477, 78, 78,
                                  g_ctx.lab_prof_portrait_hbm,
                                  g_ctx.lab_prof_portrait_w, g_ctx.lab_prof_portrait_h);
            } else if (speaker == 3 && g_ctx.casa_mae_portrait_hbm) {
                draw_alpha_bitmap(hdc, 53, 477, 78, 78,
                                  g_ctx.casa_mae_portrait_hbm,
                                  g_ctx.casa_mae_portrait_w, g_ctx.casa_mae_portrait_h);
            } else if (speaker == 4 && g_ctx.gym_leader_portrait_hbm) {
                draw_alpha_bitmap(hdc, 53, 477, 78, 78,
                                  g_ctx.gym_leader_portrait_hbm,
                                  g_ctx.gym_leader_portrait_w, g_ctx.gym_leader_portrait_h);
            } else if (speaker == 5 && g_ctx.gym_disciple_portrait_hbm) {
                draw_alpha_bitmap(hdc, 53, 477, 78, 78,
                                  g_ctx.gym_disciple_portrait_hbm,
                                  g_ctx.gym_disciple_portrait_w, g_ctx.gym_disciple_portrait_h);
            } else if (speaker == 2 && g_ctx.portrait_gender[g_ctx.player_gender]) {
                int pw = g_ctx.portrait_w[g_ctx.player_gender];
                int ph = g_ctx.portrait_h[g_ctx.player_gender];
                int crop_sz = (pw > 0) ? ((pw * 140) / 184) : 140;
                int crop_x  = (pw > crop_sz) ? ((pw - crop_sz) / 2) : 0;
                int crop_y  = (ph > crop_sz) ? ((ph * 10) / 316) : 0;
                if (crop_sz <= 0 || crop_x + crop_sz > pw || crop_y + crop_sz > ph) {
                    crop_x = 0;
                    crop_y = 0;
                    crop_sz = (pw > 0 && pw < ph) ? pw : ph;
                }
                draw_alpha_bitmap_rect(hdc, 55, 479, 74, 74,
                                       g_ctx.portrait_gender[g_ctx.player_gender],
                                       crop_x, crop_y, crop_sz, crop_sz);
            }
            text_left = 148;
        }

        SelectObject(hdc, g_ctx.font_info);
        SetTextColor(hdc, RGB(32, 32, 32));
        RECT rDlg = { text_left, 476, 744, 548 };
        DrawTextA(hdc, g_ctx.ovw_dialog, -1, &rDlg, DT_WORDBREAK | DT_LEFT | DT_NOPREFIX);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(180, 45, 40));
        const char* prompt = (g_ctx.ovw_pending_battle > 0)
            ? "[ Pressione ESPACO/ENTER ou Clique para INICIAR BATALHA! ]"
            : "[ Pressione ESPACO/ENTER ou Clique para continuar ]";
        TextOutA(hdc, text_left, 552, prompt, (int)strlen(prompt));

        if (g_ctx.ovw_dialog_queue_count > 1) {
            char pg_buf[16];
            snprintf(pg_buf, sizeof(pg_buf), "%d/%d",
                     g_ctx.ovw_dialog_queue_idx + 1, g_ctx.ovw_dialog_queue_count);
            SetTextColor(hdc, RGB(70, 82, 102));
            RECT rPg = { 690, 550, 748, 568 };
            DrawTextA(hdc, pg_buf, -1, &rPg, DT_RIGHT | DT_VCENTER | DT_SINGLELINE);
        }

        if (g_ctx.mouse_clicked) {
            trigger_overworld_interaction();
            g_ctx.mouse_clicked = 0;
        }
    }
    // 5. Sub-Estado: Lolo Store (Loja de Itens exclusiva — cura acontece no Lolo Center)
    else if (g_ctx.ovw_sub == OVW_SUB_POKECENTER) {
        HBRUSH pBg = CreateSolidBrush(RGB(22, 32, 48));
        HPEN pPen = CreatePen(PS_SOLID, 3, RGB(240, 175, 45));
        SelectObject(hdc, pBg); SelectObject(hdc, pPen);
        RoundRect(hdc, 75, 115, 725, 490, 14, 14);
        DeleteObject(pBg); DeleteObject(pPen);

        SelectObject(hdc, g_ctx.font_title);
        SetTextColor(hdc, RGB(255, 225, 75));
        RECT rHdr = { 75, 130, 725, 165 };
        DrawTextA(hdc, "LOLOSTORE OFICIAL - ITENS DE BATALHA", -1, &rHdr, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

        char cred_str[64];
        snprintf(cred_str, sizeof(cred_str), "Seus Creditos: %d Cr.", g_ctx.player_state.credits);
        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(130, 240, 160));
        RECT rCred = { 75, 168, 725, 196 };
        DrawTextA(hdc, cred_str, -1, &rCred, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

        const char* shop_btns[4] = {
            "COMPRAR CAPSULA AOC (30 Cr.) - Captura se HP*4 < HP_max",
            "COMPRAR POCAO (50 Cr.) - Cura 40% do HP",
            "COMPRAR REVIVE (150 Cr.) - Revive com 50% do HP",
            "SAIR DA LOLOSTORE"
        };

        int sbx = 95, sbw = 610, sbh = 50;
        int sby[4] = { 212, 274, 336, 412 };

        for (int i = 0; i < 4; i++) {
            int hover = (g_ctx.mouse_x >= sbx && g_ctx.mouse_x <= sbx + sbw &&
                         g_ctx.mouse_y >= sby[i] && g_ctx.mouse_y <= sby[i] + sbh);
            if (hover && g_ctx.mouse_active) g_ctx.pokecenter_cursor = i;
            int is_focused = (g_ctx.pokecenter_cursor == i);

            COLORREF col = (i == 3) ? (is_focused ? RGB(190, 55, 45) : RGB(145, 40, 35))
                                    : (is_focused ? RGB(55, 95, 155) : RGB(38, 68, 115));

            HBRUSH bBrush = CreateSolidBrush(col);
            HPEN bPen = CreatePen(PS_SOLID, 2, is_focused ? RGB(255, 235, 100) : RGB(180, 195, 215));
            SelectObject(hdc, bBrush); SelectObject(hdc, bPen);
            RoundRect(hdc, sbx, sby[i], sbx + sbw, sby[i] + sbh, 8, 8);
            DeleteObject(bBrush); DeleteObject(bPen);

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(255, 255, 255));
            RECT rB = { sbx + 14, sby[i], sbx + sbw - 14, sby[i] + sbh };
            char shop_text[128];
            snprintf(shop_text, sizeof(shop_text), is_focused ? "> %s" : "%s", shop_btns[i]);
            DrawTextA(hdc, shop_text, -1, &rB, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

            if (i >= 0 && i <= 2) {
                char own_str[32];
                snprintf(own_str, sizeof(own_str), "Mochila: x%d", g_ctx.player_state.bag[i].count);
                SetTextColor(hdc, RGB(255, 230, 110));
                DrawTextA(hdc, own_str, -1, &rB, DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
            }

            if (hover && g_ctx.mouse_clicked) {
                g_ctx.pokecenter_cursor = i;
                execute_pokecenter_action(i);
                g_ctx.mouse_clicked = 0;
            }
        }
    }
    // 6. Sub-Estado: Menu de Start (Menu Vertical Classico Estilo Fire Red / GBA - 8 Opcoes)
    else if (g_ctx.ovw_sub == OVW_SUB_START_MENU) {
        int mx = 515, my = 20, mw = 260, mh = 456;
        HBRUSH mBg = CreateSolidBrush(RGB(20, 28, 44));
        HPEN mPen = CreatePen(PS_SOLID, 3, RGB(240, 165, 40));
        SelectObject(hdc, mBg); SelectObject(hdc, mPen);
        RoundRect(hdc, mx, my, mx + mw, my + mh, 12, 12);
        DeleteObject(mBg); DeleteObject(mPen);

        // Header do Menu
        HBRUSH hBg = CreateSolidBrush(RGB(32, 46, 70));
        SelectObject(hdc, hBg);
        RoundRect(hdc, mx + 8, my + 8, mx + mw - 8, my + 44, 8, 8);
        DeleteObject(hBg);

        SelectObject(hdc, g_ctx.font_title);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 225, 75));
        RECT rMTitle = { mx, my + 8, mx + mw, my + 44 };
        DrawTextA(hdc, "MENU DE START", -1, &rMTitle, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        const char* menu_opts[8] = {
            "LOLOMONS",
            "CUIDAR",
            "BOLSA",
            "SALVAR O JOGO",
            "PERFIL",
            "MENU PRINCIPAL",
            "FECHAR O JOGO",
            "VOLTAR AO MAPA"
        };

        for (int i = 0; i < 8; i++) {
            int bx = mx + 12;
            int by = my + 50 + i * 48;
            int bw = mw - 24;
            int bh = 40;

            int hover = (g_ctx.mouse_x >= bx && g_ctx.mouse_x <= bx + bw &&
                         g_ctx.mouse_y >= by && g_ctx.mouse_y <= by + bh);
            if (hover && g_ctx.mouse_active) g_ctx.start_menu_cursor = i;
            int is_focused = (g_ctx.start_menu_cursor == i);

            COLORREF normCol = (i == 1) ? RGB(92, 42, 74) :
                               (i == 5) ? RGB(32, 54, 78) :
                               (i == 6) ? RGB(62, 32, 32) :
                               (i == 7) ? RGB(38, 45, 56) : RGB(30, 42, 64);
            COLORREF hovCol  = (i == 1) ? RGB(195, 78, 128) :
                               (i == 5) ? RGB(55, 110, 175) :
                               (i == 6) ? RGB(175, 48, 42) :
                               (i == 7) ? RGB(65, 80, 100) : RGB(55, 115, 185);

            HBRUSH itmBg = CreateSolidBrush(is_focused ? hovCol : normCol);
            HPEN itmPen = CreatePen(PS_SOLID, 2, is_focused ? RGB(255, 240, 120) : RGB(90, 115, 145));
            SelectObject(hdc, itmBg); SelectObject(hdc, itmPen);
            RoundRect(hdc, bx, by, bx + bw, by + bh, 8, 8);
            DeleteObject(itmBg); DeleteObject(itmPen);

            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, is_focused ? RGB(255, 255, 255) : RGB(225, 235, 245));
            char opt_text[64];
            snprintf(opt_text, sizeof(opt_text), is_focused ? "> %s <" : "%s", menu_opts[i]);
            RECT rOpt = { bx, by, bx + bw, by + bh };
            DrawTextA(hdc, opt_text, -1, &rOpt, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            if (hover && g_ctx.mouse_clicked) {
                g_ctx.start_menu_cursor = i;
                execute_start_menu_action(i);
                g_ctx.mouse_clicked = 0;
            }
        }
    }
    // 6b. Sub-Estado: Sistema CUIDAR (estilo Pou — alimentar, escovar e dar carinho)
    else if (g_ctx.ovw_sub == OVW_SUB_CARE_MENU) {
        if (g_ctx.player_state.team_count <= 0) {
            g_ctx.ovw_sub = OVW_SUB_START_MENU;
        } else {
            if (g_ctx.care_mon_idx < 0 || g_ctx.care_mon_idx >= g_ctx.player_state.team_count) {
                g_ctx.care_mon_idx = 0;
            }
            if (g_ctx.care_anim_timer > 0) {
                g_ctx.care_anim_timer--;
                if (g_ctx.care_anim_timer == 0) g_ctx.care_anim_type = 0;
            }

            Pokemon* cm = &g_ctx.player_state.team[g_ctx.care_mon_idx];
            CareStats* cs = &g_ctx.care_stats[g_ctx.care_mon_idx];
            int avg_mood = (cs->hunger + cs->hygiene + cs->affection) / 3;
            const char* mood_label = (avg_mood >= 85) ? "RADIANTE!"
                                   : (avg_mood >= 60) ? "FELIZ"
                                   : (avg_mood >= 35) ? "TRANQUILO" : "CARENTE";
            COLORREF mood_col = (avg_mood >= 85) ? RGB(255, 215, 70)
                              : (avg_mood >= 60) ? RGB(100, 235, 140)
                              : (avg_mood >= 35) ? RGB(130, 200, 255) : RGB(255, 130, 145);

            int px = 40, py = 20, pw = 720, ph = 560;
            HBRUSH pBg = CreateSolidBrush(RGB(22, 30, 48));
            HPEN pPen = CreatePen(PS_SOLID, 3, RGB(235, 118, 162));
            HGDIOBJ oB = SelectObject(hdc, pBg), oP = SelectObject(hdc, pPen);
            RoundRect(hdc, px, py, px + pw, py + ph, 16, 16);
            SelectObject(hdc, oB); SelectObject(hdc, oP);
            DeleteObject(pBg); DeleteObject(pPen);

            SetBkMode(hdc, TRANSPARENT);
            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(255, 195, 220));
            RECT rHdr = { px, py + 10, px + pw, py + 40 };
            DrawTextA(hdc, "CUIDAR DO LOLOMON", -1, &rHdr, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

            // Seletor de Lolomon da equipe (< NOME >)
            int sel_y = py + 46, sel_h = 34;
            int prev_x = px + 140, next_x = px + pw - 190, arr_w = 50;
            int h_prev = (g_ctx.player_state.team_count > 1 && g_ctx.mouse_active &&
                          g_ctx.mouse_x >= prev_x && g_ctx.mouse_x <= prev_x + arr_w &&
                          g_ctx.mouse_y >= sel_y && g_ctx.mouse_y <= sel_y + sel_h);
            int h_next = (g_ctx.player_state.team_count > 1 && g_ctx.mouse_active &&
                          g_ctx.mouse_x >= next_x && g_ctx.mouse_x <= next_x + arr_w &&
                          g_ctx.mouse_y >= sel_y && g_ctx.mouse_y <= sel_y + sel_h);

            if (g_ctx.player_state.team_count > 1) {
                HBRUSH ab1 = CreateSolidBrush(h_prev ? RGB(85, 125, 190) : RGB(40, 56, 84));
                HBRUSH ab2 = CreateSolidBrush(h_next ? RGB(85, 125, 190) : RGB(40, 56, 84));
                HPEN ap = CreatePen(PS_SOLID, 2, RGB(180, 200, 230));
                oB = SelectObject(hdc, ab1); oP = SelectObject(hdc, ap);
                RoundRect(hdc, prev_x, sel_y, prev_x + arr_w, sel_y + sel_h, 8, 8);
                SelectObject(hdc, ab2);
                RoundRect(hdc, next_x, sel_y, next_x + arr_w, sel_y + sel_h, 8, 8);
                SelectObject(hdc, oB); SelectObject(hdc, oP);
                DeleteObject(ab1); DeleteObject(ab2); DeleteObject(ap);

                SelectObject(hdc, g_ctx.font_dialog);
                SetTextColor(hdc, RGB(255, 255, 255));
                RECT rP = { prev_x, sel_y, prev_x + arr_w, sel_y + sel_h };
                RECT rN = { next_x, sel_y, next_x + arr_w, sel_y + sel_h };
                DrawTextA(hdc, "<", -1, &rP, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
                DrawTextA(hdc, ">", -1, &rN, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

                if (h_prev && g_ctx.mouse_clicked) {
                    play_sfx(SFX_CLICK);
                    g_ctx.care_mon_idx = (g_ctx.care_mon_idx + g_ctx.player_state.team_count - 1) % g_ctx.player_state.team_count;
                    g_ctx.care_anim_type = 0; g_ctx.care_anim_timer = 0;
                    g_ctx.mouse_clicked = 0;
                } else if (h_next && g_ctx.mouse_clicked) {
                    play_sfx(SFX_CLICK);
                    g_ctx.care_mon_idx = (g_ctx.care_mon_idx + 1) % g_ctx.player_state.team_count;
                    g_ctx.care_anim_type = 0; g_ctx.care_anim_timer = 0;
                    g_ctx.mouse_clicked = 0;
                }
            }

            char mon_hdr[96];
            snprintf(mon_hdr, sizeof(mon_hdr), "%s (Lv.%d)  [%d/%d]",
                     cm->name, cm->level, g_ctx.care_mon_idx + 1, g_ctx.player_state.team_count);
            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(255, 240, 150));
            RECT rMon = { prev_x + arr_w + 8, sel_y, next_x - 8, sel_y + sel_h };
            DrawTextA(hdc, mon_hdr, -1, &rMon, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

            // Palco aconchegante a esquerda com o Lolomon
            int stx = px + 26, sty = py + 94, stw = 320, sth = 304;
            HBRUSH skyBr = CreateSolidBrush(RGB(44, 72, 112));
            HPEN stPen = CreatePen(PS_SOLID, 2, RGB(120, 155, 200));
            oB = SelectObject(hdc, skyBr); oP = SelectObject(hdc, stPen);
            RoundRect(hdc, stx, sty, stx + stw, sty + sth, 14, 14);
            SelectObject(hdc, oB); SelectObject(hdc, oP);
            DeleteObject(skyBr); DeleteObject(stPen);

            // Chao/almofada verde suave dentro do palco
            HBRUSH flBr = CreateSolidBrush(RGB(68, 128, 92));
            oB = SelectObject(hdc, flBr); oP = SelectObject(hdc, GetStockObject(NULL_PEN));
            RoundRect(hdc, stx + 6, sty + 204, stx + stw - 6, sty + sth - 6, 10, 10);
            HBRUSH shBr = CreateSolidBrush(RGB(42, 82, 58));
            SelectObject(hdc, shBr);
            Ellipse(hdc, stx + 86, sty + 236, stx + 234, sty + 268);
            SelectObject(hdc, oB); SelectObject(hdc, oP);
            DeleteObject(flBr); DeleteObject(shBr);

            // Sprite grande do Lolomon com respiracao + pulinho feliz durante a animacao
            int sid = (cm->sprite_id >= 1 && cm->sprite_id <= 11) ? cm->sprite_id : 1;
            int idle_bob = (int)(sin((double)g_ctx.frame_count * 0.10) * 3.0);
            int happy_jump = 0;
            if (g_ctx.care_anim_timer > 0) {
                double p = (double)(38 - g_ctx.care_anim_timer) / 38.0;
                happy_jump = (int)(fabs(sin(p * 3.14159 * 2.0)) * 16.0);
            }
            int spr_x = stx + (stw - 176) / 2;
            int spr_y = sty + 78 + idle_bob - happy_jump;
            if (g_ctx.front_sprites[sid]) {
                draw_alpha_bitmap(hdc, spr_x, spr_y, 176, 176,
                                  g_ctx.front_sprites[sid], g_ctx.front_w[sid], g_ctx.front_h[sid]);
            }

            // Clique direto no Lolomon no palco faz carinho!
            int h_stage = (g_ctx.mouse_active && g_ctx.mouse_x >= stx + 40 && g_ctx.mouse_x <= stx + stw - 40 &&
                           g_ctx.mouse_y >= sty + 40 && g_ctx.mouse_y <= sty + sth - 20);
            if (h_stage && g_ctx.mouse_clicked) {
                g_ctx.care_cursor = 2;
                execute_care_action(2);
                g_ctx.mouse_clicked = 0;
            }

            // Animacoes GDI das 3 acoes (1: Comida, 2: Escova, 3: Carinho)
            if (g_ctx.care_anim_timer > 0) {
                double p = (double)(38 - g_ctx.care_anim_timer) / 38.0;
                if (g_ctx.care_anim_type == 1) {
                    // Frutinha voando em arco ate o Lolomon + migalhas douradas
                    if (p < 0.65) {
                        double t = p / 0.65;
                        int fx = stx + 28 + (int)(t * 126.0);
                        int fy = sty + 220 - (int)(sin(t * 3.14159) * 110.0) - (int)(t * 45.0);
                        HBRUSH fBr = CreateSolidBrush(RGB(235, 68, 72));
                        HPEN fPen = CreatePen(PS_SOLID, 2, RGB(120, 20, 25));
                        oB = SelectObject(hdc, fBr); oP = SelectObject(hdc, fPen);
                        Ellipse(hdc, fx - 14, fy - 14, fx + 14, fy + 14);
                        HBRUSH lfBr = CreateSolidBrush(RGB(90, 220, 95));
                        SelectObject(hdc, lfBr);
                        Ellipse(hdc, fx - 2, fy - 20, fx + 12, fy - 10);
                        SelectObject(hdc, oB); SelectObject(hdc, oP);
                        DeleteObject(fBr); DeleteObject(fPen); DeleteObject(lfBr);
                    } else {
                        double t = (p - 0.65) / 0.35;
                        HBRUSH crBr = CreateSolidBrush(RGB(255, 220, 90));
                        oB = SelectObject(hdc, crBr); oP = SelectObject(hdc, GetStockObject(NULL_PEN));
                        for (int k = 0; k < 6; k++) {
                            double ang = k * 1.047 + 0.3;
                            int cx = stx + stw / 2 + (int)(cos(ang) * (18.0 + t * 44.0));
                            int cy = sty + 150 + (int)(sin(ang) * (14.0 + t * 34.0));
                            Ellipse(hdc, cx - 4, cy - 4, cx + 5, cy + 5);
                        }
                        SelectObject(hdc, oB); SelectObject(hdc, oP);
                        DeleteObject(crBr);
                    }
                } else if (g_ctx.care_anim_type == 2) {
                    // Escovinha passando de um lado para o outro + estrelinhas brilhantes
                    int bx = stx + stw / 2 + (int)(sin(p * 3.14159 * 4.0) * 58.0);
                    int by = sty + 112 + (int)(cos(p * 3.14159 * 2.0) * 16.0);
                    HBRUSH wBr = CreateSolidBrush(RGB(190, 128, 66));
                    HBRUSH cBr = CreateSolidBrush(RGB(235, 240, 250));
                    HPEN bPen = CreatePen(PS_SOLID, 2, RGB(60, 36, 18));
                    oB = SelectObject(hdc, wBr); oP = SelectObject(hdc, bPen);
                    RoundRect(hdc, bx - 22, by - 10, bx + 22, by + 4, 6, 6);
                    SelectObject(hdc, cBr);
                    Rectangle(hdc, bx - 18, by + 3, bx + 18, by + 13);
                    SelectObject(hdc, oB); SelectObject(hdc, oP);
                    DeleteObject(wBr); DeleteObject(cBr); DeleteObject(bPen);

                    // Estrelinhas ciano/brancas
                    HBRUSH spBr = CreateSolidBrush(RGB(165, 245, 255));
                    oB = SelectObject(hdc, spBr); oP = SelectObject(hdc, GetStockObject(NULL_PEN));
                    for (int k = 0; k < 6; k++) {
                        int sx = stx + 70 + ((k * 43 + g_ctx.frame_count * 3) % 180);
                        int sy = sty + 75 + ((k * 57) % 130) - (int)(p * 18.0);
                        Rectangle(hdc, sx - 5, sy - 1, sx + 6, sy + 2);
                        Rectangle(hdc, sx - 1, sy - 5, sx + 2, sy + 6);
                    }
                    SelectObject(hdc, oB); SelectObject(hdc, oP);
                    DeleteObject(spBr);
                } else if (g_ctx.care_anim_type == 3) {
                    // Coracoes flutuando para cima
                    HBRUSH hBr = CreateSolidBrush(RGB(255, 92, 145));
                    HPEN hPen = CreatePen(PS_SOLID, 1, RGB(155, 25, 68));
                    oB = SelectObject(hdc, hBr); oP = SelectObject(hdc, hPen);
                    for (int k = 0; k < 5; k++) {
                        int hx = stx + 85 + k * 38 + (int)(sin(p * 6.0 + k) * 10.0);
                        int hy = sty + 175 - (int)(p * 115.0) - (k % 2) * 22;
                        Ellipse(hdc, hx - 9, hy - 8, hx + 1, hy + 2);
                        Ellipse(hdc, hx - 1, hy - 8, hx + 9, hy + 2);
                        POINT htri[3] = { { hx - 9, hy - 1 }, { hx + 9, hy - 1 }, { hx, hy + 10 } };
                        Polygon(hdc, htri, 3);
                    }
                    SelectObject(hdc, oB); SelectObject(hdc, oP);
                    DeleteObject(hBr); DeleteObject(hPen);
                }
            }

            // Painel direito: Humor + 3 Barras (Alimentacao, Higiene, Carinho)
            int rx = stx + stw + 22, ry = sty, rw = px + pw - 26 - rx;
            HBRUSH rpBg = CreateSolidBrush(RGB(28, 40, 64));
            HPEN rpPen = CreatePen(PS_SOLID, 2, RGB(95, 125, 165));
            oB = SelectObject(hdc, rpBg); oP = SelectObject(hdc, rpPen);
            RoundRect(hdc, rx, ry, rx + rw, ry + sth, 14, 14);
            SelectObject(hdc, oB); SelectObject(hdc, oP);
            DeleteObject(rpBg); DeleteObject(rpPen);

            // Badge de Humor
            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(185, 210, 235));
            RECT rML = { rx + 16, ry + 16, rx + rw - 16, ry + 34 };
            DrawTextA(hdc, "HUMOR ATUAL:", -1, &rML, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, mood_col);
            RECT rMV = { rx + 16, ry + 34, rx + rw - 16, ry + 64 };
            DrawTextA(hdc, mood_label, -1, &rMV, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

            const char* bar_names[3] = { "ALIMENTACAO", "HIGIENE", "CARINHO" };
            int bar_vals[3] = { cs->hunger, cs->hygiene, cs->affection };
            COLORREF bar_cols[3] = { RGB(240, 150, 52), RGB(75, 200, 240), RGB(242, 96, 148) };

            for (int b = 0; b < 3; b++) {
                int by = ry + 84 + b * 70;
                SelectObject(hdc, g_ctx.font_small_pixel);
                SetTextColor(hdc, RGB(235, 242, 255));
                RECT rBN = { rx + 16, by, rx + rw - 80, by + 20 };
                DrawTextA(hdc, bar_names[b], -1, &rBN, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

                char pct[16];
                snprintf(pct, sizeof(pct), "%d%%", bar_vals[b]);
                SetTextColor(hdc, bar_cols[b]);
                RECT rBP = { rx + rw - 76, by, rx + rw - 16, by + 20 };
                DrawTextA(hdc, pct, -1, &rBP, DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

                int bx0 = rx + 16, bw_full = rw - 32, bh_bar = 22;
                HBRUSH trBg = CreateSolidBrush(RGB(16, 22, 36));
                HPEN trPen = CreatePen(PS_SOLID, 2, RGB(70, 92, 125));
                oB = SelectObject(hdc, trBg); oP = SelectObject(hdc, trPen);
                RoundRect(hdc, bx0, by + 24, bx0 + bw_full, by + 24 + bh_bar, 8, 8);
                SelectObject(hdc, oB); SelectObject(hdc, oP);
                DeleteObject(trBg); DeleteObject(trPen);

                int fill_w = (bw_full - 4) * bar_vals[b] / 100;
                if (fill_w > 0) {
                    HBRUSH flB = CreateSolidBrush(bar_cols[b]);
                    oB = SelectObject(hdc, flB); oP = SelectObject(hdc, GetStockObject(NULL_PEN));
                    RoundRect(hdc, bx0 + 2, by + 26, bx0 + 2 + fill_w, by + 22 + bh_bar, 6, 6);
                    SelectObject(hdc, oB); SelectObject(hdc, oP);
                    DeleteObject(flB);
                }
            }

            // Caixa de reacao textual
            int fbx = px + 26, fby = sty + sth + 14, fbw = pw - 52, fbh = 44;
            HBRUSH fbBg = CreateSolidBrush(RGB(244, 242, 230));
            HPEN fbPen = CreatePen(PS_SOLID, 2, RGB(224, 154, 40));
            oB = SelectObject(hdc, fbBg); oP = SelectObject(hdc, fbPen);
            RoundRect(hdc, fbx, fby, fbx + fbw, fby + fbh, 10, 10);
            SelectObject(hdc, oB); SelectObject(hdc, oP);
            DeleteObject(fbBg); DeleteObject(fbPen);

            SelectObject(hdc, g_ctx.font_info);
            SetTextColor(hdc, RGB(32, 36, 48));
            RECT rFb = { fbx + 14, fby, fbx + fbw - 14, fby + fbh };
            DrawTextA(hdc, g_ctx.care_feedback, -1, &rFb, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

            // 4 Botoes de acao no rodape
            const char* care_btns[4] = { "ALIMENTAR", "ESCOVAR", "CARINHO", "VOLTAR [B]" };
            COLORREF cNorm[4] = { RGB(180, 102, 34), RGB(40, 128, 170), RGB(186, 64, 114), RGB(130, 42, 42) };
            COLORREF cHov[4]  = { RGB(230, 140, 48), RGB(62, 175, 224), RGB(235, 88, 145), RGB(185, 58, 52) };
            int cby = fby + fbh + 14, cbh = 48, cgap = 12;
            int cbw = (fbw - cgap * 3) / 4;

            for (int i = 0; i < 4; i++) {
                int cbx = fbx + i * (cbw + cgap);
                int hov = (g_ctx.mouse_active && g_ctx.mouse_x >= cbx && g_ctx.mouse_x <= cbx + cbw &&
                           g_ctx.mouse_y >= cby && g_ctx.mouse_y <= cby + cbh);
                if (hov) g_ctx.care_cursor = i;
                int foc = (g_ctx.care_cursor == i);

                HBRUSH bBr = CreateSolidBrush(foc ? cHov[i] : cNorm[i]);
                HPEN bPn = CreatePen(PS_SOLID, foc ? 3 : 2, foc ? RGB(255, 245, 130) : RGB(215, 225, 240));
                oB = SelectObject(hdc, bBr); oP = SelectObject(hdc, bPn);
                RoundRect(hdc, cbx, cby, cbx + cbw, cby + cbh, 10, 10);
                SelectObject(hdc, oB); SelectObject(hdc, oP);
                DeleteObject(bBr); DeleteObject(bPn);

                SelectObject(hdc, g_ctx.font_small_pixel);
                SetTextColor(hdc, RGB(255, 255, 255));
                RECT rCB = { cbx + 4, cby, cbx + cbw - 4, cby + cbh };
                DrawTextA(hdc, care_btns[i], -1, &rCB, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);

                if (hov && g_ctx.mouse_clicked) {
                    g_ctx.care_cursor = i;
                    execute_care_action(i);
                    g_ctx.mouse_clicked = 0;
                }
            }

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(165, 185, 215));
            RECT rHint = { px, py + ph - 24, px + pw, py + ph - 6 };
            DrawTextA(hdc, "[Esq/Dir] Acao | [Cima/Baixo] Trocar Lolomon | [Espaco/Enter] Usar | [B/Esc] Voltar",
                      -1, &rHint, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
        }
    }
    // 7. Sub-Estado: Menu de POKEMONS (Equipe Completa de até 6 criaturas e opção de Liberar)
    else if (g_ctx.ovw_sub == OVW_SUB_TEAM_MENU) {
        int px = 40, py = 15, pw = 720, ph = 570;
        HBRUSH pBg = CreateSolidBrush(RGB(20, 28, 44));
        HPEN pPen = CreatePen(PS_SOLID, 3, RGB(240, 165, 40));
        SelectObject(hdc, pBg); SelectObject(hdc, pPen);
        RoundRect(hdc, px, py, px + pw, py + ph, 14, 14);
        DeleteObject(pBg); DeleteObject(pPen);

        SelectObject(hdc, g_ctx.font_title);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 225, 75));
        char hdr_title[64];
        snprintf(hdr_title, sizeof(hdr_title), "SUA EQUIPE LOLOMON (%d / 6)", g_ctx.player_state.team_count);
        RECT rHdr = { px, py + 8, px + pw, py + 36 };
        DrawTextA(hdc, hdr_title, -1, &rHdr, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(190, 215, 240));
        RECT rSub = { px, py + 36, px + pw, py + 54 };
        DrawTextA(hdc, "[A/ESPACO] Tornar LIDER | [SELECT/SETAS ESQ/DIR] Focar [LIBERAR] | [B/ESC] Voltar", -1, &rSub, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (g_ctx.release_msg[0] != '\0') {
            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(110, 245, 150));
            RECT rRel = { px + 30, py + 52, px + pw - 30, py + 70 };
            DrawTextA(hdc, g_ctx.release_msg, -1, &rRel, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
        }

        int start_y = (g_ctx.release_msg[0] != '\0') ? (py + 70) : (py + 56);
        int card_h = (g_ctx.player_state.team_count > 5) ? 64 : 68;
        int card_gap = (g_ctx.player_state.team_count > 5) ? 6 : 8;

        for (int i = 0; i < g_ctx.player_state.team_count; i++) {
            Pokemon* tp = &g_ctx.player_state.team[i];
            int rx = px + 20, ry = start_y + i * (card_h + card_gap), rw = pw - 40, rh = card_h;
            int is_lead = (i == g_ctx.player_state.active_idx);
            int is_card_hover = (g_ctx.mouse_x >= rx && g_ctx.mouse_x <= rx + rw &&
                                 g_ctx.mouse_y >= ry && g_ctx.mouse_y <= ry + rh);

            // Botão [ LIBERAR ]
            int lx = rx + rw - 110, ly = ry + (rh - 34) / 2, lw = 95, lh = 34;
            int h_lib = (g_ctx.mouse_x >= lx && g_ctx.mouse_x <= lx + lw &&
                         g_ctx.mouse_y >= ly && g_ctx.mouse_y <= ly + lh);

            if (is_card_hover && g_ctx.mouse_active && g_ctx.learn_stage == 0 && g_ctx.release_confirm_idx == -1) {
                g_ctx.team_menu_cursor = i;
                g_ctx.team_lib_focus = h_lib ? 1 : 0;
            }

            int is_curr_item = (g_ctx.team_menu_cursor == i);
            int is_card_focused = is_curr_item && (g_ctx.team_lib_focus == 0);
            int is_lib_focused = is_curr_item && (g_ctx.team_lib_focus == 1);

            HBRUSH cBg = CreateSolidBrush(is_lead ? RGB(32, 70, 48) : (is_card_focused ? RGB(45, 65, 95) : RGB(28, 40, 62)));
            HPEN cPen = CreatePen(PS_SOLID, 2, is_lead ? RGB(80, 230, 110) : (is_card_focused ? RGB(255, 240, 120) : RGB(90, 115, 145)));
            SelectObject(hdc, cBg); SelectObject(hdc, cPen);
            RoundRect(hdc, rx, ry, rx + rw, ry + rh, 10, 10);
            DeleteObject(cBg); DeleteObject(cPen);

            int sid = (tp->sprite_id >= 1 && tp->sprite_id <= 11) ? tp->sprite_id : 1;
            if (g_ctx.icon_sprites[sid]) {
                draw_alpha_bitmap(hdc, rx + 8, ry + (rh - 52) / 2, 52, 52,
                                  g_ctx.icon_sprites[sid], g_ctx.icon_w[sid], g_ctx.icon_h[sid]);
            }

            char line1[128], line2[128], line3[128];
            snprintf(line1, sizeof(line1), "%s (Lv.%d)%s | HP: %d/%d | EXP: %d/%d",
                     tp->name, tp->level, is_lead ? " [LIDER]" : "",
                     tp->current_hp, tp->max_hp, tp->current_exp, tp->max_exp);
            snprintf(line2, sizeof(line2), "Tipo: %s%s%s | ATQ:%d DEF:%d AGI:%d",
                     get_type_name(tp->type1),
                     tp->type2 != TYPE_NONE ? "/" : "",
                     tp->type2 != TYPE_NONE ? get_type_name(tp->type2) : "",
                     tp->attack, tp->defense, tp->agility);
            snprintf(line3, sizeof(line3), "Golpes: %s (%d), %s (%d), %s (%d)",
                     tp->moves[0].name, tp->moves[0].current_pp,
                     tp->moves[1].name, tp->moves[1].current_pp,
                     tp->moves[2].name, tp->moves[2].current_pp);

            SelectObject(hdc, g_ctx.font_info);
            SetTextColor(hdc, RGB(255, 255, 255));
            RECT rLine1 = { rx + 68, ry + 5, lx - 8, ry + 24 };
            DrawTextA(hdc, line1, -1, &rLine1, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS | DT_NOPREFIX);

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(255, 220, 80));
            RECT rLine2 = { rx + 68, ry + 25, lx - 8, ry + 42 };
            DrawTextA(hdc, line2, -1, &rLine2, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS | DT_NOPREFIX);

            SelectObject(hdc, g_ctx.font_tiny_pixel);
            SetTextColor(hdc, RGB(190, 210, 235));
            RECT rLine3 = { rx + 68, ry + 43, lx - 8, ry + 61 };
            DrawTextA(hdc, line3, -1, &rLine3, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS | DT_NOPREFIX);

            // Desenha Botão [ LIBERAR ]
            HBRUSH libBg = CreateSolidBrush(is_lib_focused ? RGB(220, 50, 45) : RGB(160, 38, 35));
            HPEN libPen = CreatePen(PS_SOLID, 2, is_lib_focused ? RGB(255, 240, 120) : RGB(230, 230, 230));
            SelectObject(hdc, libBg); SelectObject(hdc, libPen);
            RoundRect(hdc, lx, ly, lx + lw, ly + lh, 6, 6);
            DeleteObject(libBg); DeleteObject(libPen);
            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(255, 255, 255));
            RECT rLib = { lx, ly, lx + lw, ly + lh };
            DrawTextA(hdc, is_lib_focused ? "> LIBERAR <" : "LIBERAR", -1, &rLib, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            if (is_card_hover && g_ctx.mouse_clicked && g_ctx.release_confirm_idx == -1 && g_ctx.learn_stage == 0) {
                play_sfx(SFX_CLICK);
                if (h_lib) {
                    if (g_ctx.player_state.team_count <= 1) {
                        g_ctx.release_confirm_idx = -2; // Aviso de último mon
                    } else {
                        g_ctx.release_confirm_idx = i;  // Confirmação de release
                        g_ctx.release_modal_cursor = 0;
                    }
                } else if (!is_fainted(tp)) {
                    g_ctx.player_state.active_idx = i;
                    g_ctx.player = g_ctx.player_state.team[i];
                }
                g_ctx.mouse_clicked = 0;
            }
        }

        // Botão [ VOLTAR AO MENU ]
        int bcx = px + (pw - 320) / 2, bcy = py + ph - 46, bcw = 320, bch = 36;
        int hc = (g_ctx.mouse_active && g_ctx.mouse_x >= bcx && g_ctx.mouse_x <= bcx + bcw && g_ctx.mouse_y >= bcy && g_ctx.mouse_y <= bcy + bch);
        if (hc && g_ctx.mouse_active && g_ctx.learn_stage == 0 && g_ctx.release_confirm_idx == -1) {
            g_ctx.team_menu_cursor = g_ctx.player_state.team_count;
            g_ctx.team_lib_focus = 0;
        }
        int is_back_focused = (g_ctx.team_menu_cursor == g_ctx.player_state.team_count);

        HBRUSH bc = CreateSolidBrush(is_back_focused ? RGB(195, 60, 50) : RGB(145, 40, 35));
        HPEN bcPen = CreatePen(PS_SOLID, 2, is_back_focused ? RGB(255, 240, 120) : RGB(255, 255, 255));
        SelectObject(hdc, bc); SelectObject(hdc, bcPen);
        RoundRect(hdc, bcx, bcy, bcx + bcw, bcy + bch, 8, 8);
        DeleteObject(bc); DeleteObject(bcPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rc = { bcx, bcy, bcx + bcw, bcy + bch };
        DrawTextA(hdc, is_back_focused ? "> VOLTAR AO MENU [B] <" : "VOLTAR AO MENU [B]", -1, &rc, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (hc && g_ctx.mouse_clicked && g_ctx.release_confirm_idx == -1 && g_ctx.learn_stage == 0) {
            play_sfx(SFX_CLICK);
            g_ctx.team_menu_cursor = g_ctx.player_state.team_count;
            g_ctx.ovw_sub = OVW_SUB_START_MENU;
            g_ctx.mouse_clicked = 0;
        }

        // Botao [APRENDER] do Giralolo + modal de aprender golpes
        if (find_giralolo_in_team() >= 0) {
            int ax = px + pw - 170, ay = py + 8, aw = 150, ah = 26;
            int ha = (g_ctx.mouse_active && g_ctx.mouse_x >= ax && g_ctx.mouse_x <= ax + aw &&
                      g_ctx.mouse_y >= ay && g_ctx.mouse_y <= ay + ah);
            HBRUSH aBg = CreateSolidBrush(ha ? RGB(140, 80, 210) : RGB(96, 52, 150));
            HPEN aPen = CreatePen(PS_SOLID, 2, ha ? RGB(255, 240, 120) : RGB(225, 170, 255));
            HGDIOBJ oAB = SelectObject(hdc, aBg), oAP = SelectObject(hdc, aPen);
            RoundRect(hdc, ax, ay, ax + aw, ay + ah, 8, 8);
            SelectObject(hdc, oAB); SelectObject(hdc, oAP);
            DeleteObject(aBg); DeleteObject(aPen);
            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(255, 255, 255));
            RECT rAp = { ax, ay, ax + aw, ay + ah };
            DrawTextA(hdc, "GOLPES [G]", -1, &rAp, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
            if (ha && g_ctx.mouse_clicked && g_ctx.learn_stage == 0 && g_ctx.release_confirm_idx == -1) {
                open_learn_menu();
                g_ctx.mouse_clicked = 0;
            }
        }
        render_learn_move_modal(hdc);
        if (g_ctx.release_confirm_idx >= 0 && g_ctx.release_confirm_idx < g_ctx.player_state.team_count) {
            int cx = px + (pw - 500) / 2, cy = py + 140, cw = 500, ch = 250;
            HBRUSH cBox = CreateSolidBrush(RGB(18, 24, 38));
            HPEN cPen = CreatePen(PS_SOLID, 3, RGB(240, 160, 40));
            SelectObject(hdc, cBox); SelectObject(hdc, cPen);
            RoundRect(hdc, cx, cy, cx + cw, cy + ch, 14, 14);
            DeleteObject(cBox); DeleteObject(cPen);

            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(255, 220, 75));
            RECT rCTitle = { cx, cy + 14, cx + cw, cy + 44 };
            DrawTextA(hdc, "LIBERTAR LOLOMON?", -1, &rCTitle, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            Pokemon* rp = &g_ctx.player_state.team[g_ctx.release_confirm_idx];
            char q1[128];
            snprintf(q1, sizeof(q1), "Deseja realmente libertar %s (Nv.%d)?", rp->name, rp->level);

            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(255, 255, 255));
            RECT rQ1 = { cx + 20, cy + 54, cx + cw - 20, cy + 84 };
            DrawTextA(hdc, q1, -1, &rQ1, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(210, 220, 235));
            RECT rQ2 = { cx + 20, cy + 88, cx + cw - 20, cy + 124 };
            DrawTextA(hdc, "Ele voltara para o seu habitat natural e saira permanentemente da equipe.", -1, &rQ2, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            int b1x = cx + 35, b1y = cy + 160, b1w = 195, b1h = 44;
            int b2x = cx + cw - 230;
            int h1 = (g_ctx.mouse_x >= b1x && g_ctx.mouse_x <= b1x + b1w && g_ctx.mouse_y >= b1y && g_ctx.mouse_y <= b1y + b1h);
            int h2 = (g_ctx.mouse_x >= b2x && g_ctx.mouse_x <= b2x + b1w && g_ctx.mouse_y >= b1y && g_ctx.mouse_y <= b1y + b1h);
            if (h1 && g_ctx.mouse_active) g_ctx.release_modal_cursor = 0;
            if (h2 && g_ctx.mouse_active) g_ctx.release_modal_cursor = 1;
            int b1_focused = (g_ctx.release_modal_cursor == 0);
            int b2_focused = (g_ctx.release_modal_cursor == 1);

            HBRUSH b1 = CreateSolidBrush(b1_focused ? RGB(215, 55, 45) : RGB(165, 40, 35));
            HPEN p1 = CreatePen(PS_SOLID, 2, b1_focused ? RGB(255, 240, 120) : RGB(255, 255, 255));
            SelectObject(hdc, b1); SelectObject(hdc, p1);
            RoundRect(hdc, b1x, b1y, b1x + b1w, b1y + b1h, 8, 8);
            DeleteObject(b1); DeleteObject(p1);
            RECT rB1 = { b1x, b1y, b1x + b1w, b1y + b1h };
            SelectObject(hdc, g_ctx.font_dialog); SetTextColor(hdc, RGB(255, 255, 255));
            DrawTextA(hdc, b1_focused ? "> SIM, LIBERTAR <" : "SIM, LIBERTAR", -1, &rB1, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            HBRUSH b2 = CreateSolidBrush(b2_focused ? RGB(65, 95, 140) : RGB(45, 68, 105));
            HPEN p2 = CreatePen(PS_SOLID, 2, b2_focused ? RGB(255, 240, 120) : RGB(255, 255, 255));
            SelectObject(hdc, b2); SelectObject(hdc, p2);
            RoundRect(hdc, b2x, b1y, b2x + b1w, b1y + b1h, 8, 8);
            DeleteObject(b2); DeleteObject(p2);
            RECT rB2 = { b2x, b1y, b2x + b1w, b1y + b1h };
            DrawTextA(hdc, b2_focused ? "> CANCELAR <" : "CANCELAR", -1, &rB2, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            if (h1 && g_ctx.mouse_clicked) {
                g_ctx.release_modal_cursor = 0;
                execute_release_pokemon(g_ctx.release_confirm_idx);
                g_ctx.mouse_clicked = 0;
            }
            if (h2 && g_ctx.mouse_clicked) {
                play_sfx(SFX_CLICK);
                g_ctx.release_modal_cursor = 1;
                g_ctx.release_confirm_idx = -1;
                g_ctx.mouse_clicked = 0;
            }
        }
        // Modal de Aviso: Não pode libertar o último Lolomon
        else if (g_ctx.release_confirm_idx == -2) {
            int cx = px + (pw - 560) / 2, cy = py + 150, cw = 560, ch = 220;
            HBRUSH cBox = CreateSolidBrush(RGB(18, 24, 38));
            HPEN cPen = CreatePen(PS_SOLID, 3, RGB(220, 50, 45));
            SelectObject(hdc, cBox); SelectObject(hdc, cPen);
            RoundRect(hdc, cx, cy, cx + cw, cy + ch, 14, 14);
            DeleteObject(cBox); DeleteObject(cPen);

            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(255, 90, 80));
            RECT rCTitle = { cx, cy + 16, cx + cw, cy + 46 };
            DrawTextA(hdc, "NAO E POSSIVEL LIBERTAR", -1, &rCTitle, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(255, 255, 255));
            RECT rMsg1 = { cx + 20, cy + 56, cx + cw - 20, cy + 86 };
            DrawTextA(hdc, "Voce nao pode libertar seu unico Lolomon!", -1, &rMsg1, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(210, 220, 235));
            RECT rMsg2 = { cx + 20, cy + 88, cx + cw - 20, cy + 124 };
            DrawTextA(hdc, "Sua equipe precisa de pelo menos 1 Lolomon para continuar!", -1, &rMsg2, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            int okx = cx + (cw - 160) / 2, oky = cy + 144, okw = 160, okh = 44;
            int h_ok = (g_ctx.mouse_active && g_ctx.mouse_x >= okx && g_ctx.mouse_x <= okx + okw && g_ctx.mouse_y >= oky && g_ctx.mouse_y <= oky + okh);
            HBRUSH bOk = CreateSolidBrush(h_ok ? RGB(55, 120, 185) : RGB(38, 88, 140));
            HPEN pOk = CreatePen(PS_SOLID, 2, RGB(255, 240, 120));
            SelectObject(hdc, bOk); SelectObject(hdc, pOk);
            RoundRect(hdc, okx, oky, okx + okw, oky + okh, 8, 8);
            DeleteObject(bOk); DeleteObject(pOk);
            RECT rOk = { okx, oky, okx + okw, oky + okh };
            SelectObject(hdc, g_ctx.font_dialog); SetTextColor(hdc, RGB(255, 255, 255));
            DrawTextA(hdc, "> ENTENDIDO [A] <", -1, &rOk, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

            if (h_ok && g_ctx.mouse_clicked) {
                play_sfx(SFX_CLICK);
                g_ctx.release_confirm_idx = -1;
                g_ctx.mouse_clicked = 0;
            }
        }
    }
    // 8. Sub-Estado: Menu de BOLSA (Inventário de Itens)
    else if (g_ctx.ovw_sub == OVW_SUB_BAG_MENU) {
        int px = 80, py = 45, pw = 640, ph = 510;
        HBRUSH pBg = CreateSolidBrush(RGB(20, 28, 44));
        HPEN pPen = CreatePen(PS_SOLID, 3, RGB(240, 165, 40));
        SelectObject(hdc, pBg); SelectObject(hdc, pPen);
        RoundRect(hdc, px, py, px + pw, py + ph, 14, 14);
        DeleteObject(pBg); DeleteObject(pPen);

        SelectObject(hdc, g_ctx.font_title);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 225, 75));
        RECT rHdr = { px, py + 14, px + pw, py + 48 };
        DrawTextA(hdc, "BOLSA DE ITENS", -1, &rHdr, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        char cred_str[64];
        snprintf(cred_str, sizeof(cred_str), "Saldo Disponivel: %d Creditos", g_ctx.player_state.credits);
        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(180, 230, 180));
        RECT rCred = { px, py + 48, px + pw, py + 72 };
        DrawTextA(hdc, cred_str, -1, &rCred, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        // 3 Itens principais da Bolsa
        for (int i = 0; i < ITEM_TOTAL_TYPES; i++) {
            Item* itm = &g_ctx.player_state.bag[i];
            int ix = px + 30, iy = py + 80 + i * 92, iw = pw - 60, ih = 80;
            int h_card = (g_ctx.mouse_x >= ix && g_ctx.mouse_x <= ix + iw && g_ctx.mouse_y >= iy && g_ctx.mouse_y <= iy + ih);
            if (h_card && g_ctx.mouse_active) g_ctx.bag_ovw_cursor = i;

            int is_focused = (g_ctx.bag_ovw_cursor == i);
            HBRUSH itmBg = CreateSolidBrush(is_focused ? RGB(36, 52, 80) : RGB(28, 40, 62));
            HPEN itmPen = CreatePen(PS_SOLID, is_focused ? 3 : 2, is_focused ? RGB(255, 220, 60) : RGB(90, 115, 145));
            SelectObject(hdc, itmBg); SelectObject(hdc, itmPen);
            RoundRect(hdc, ix, iy, ix + iw, iy + ih, 8, 8);
            DeleteObject(itmBg); DeleteObject(itmPen);

            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, is_focused ? RGB(255, 245, 130) : RGB(255, 235, 100));
            char name_buf[64];
            if (is_focused) {
                snprintf(name_buf, sizeof(name_buf), "> %s", itm->name);
            } else {
                snprintf(name_buf, sizeof(name_buf), "%s", itm->name);
            }
            TextOutA(hdc, ix + 16, iy + 10, name_buf, (int)strlen(name_buf));

            char qtd_buf[32];
            snprintf(qtd_buf, sizeof(qtd_buf), "Quantidade: x%d", itm->count);
            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, itm->count > 0 ? RGB(255, 255, 255) : RGB(160, 160, 160));
            TextOutA(hdc, ix + 240, iy + 12, qtd_buf, (int)strlen(qtd_buf));

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(190, 210, 235));
            RECT rDesc = { ix + 16, iy + 40, ix + iw - 160, iy + 74 };
            DrawTextA(hdc, itm->description, -1, &rDesc, DT_WORDBREAK | DT_LEFT);

            // Botão Usar (para Poção e Revive fora da batalha)
            if (i == ITEM_POCAO || i == ITEM_REVIVE) {
                int ux = ix + iw - 145, uy = iy + 20, uw = 130, uh = 38;
                int h_u = (g_ctx.mouse_x >= ux && g_ctx.mouse_x <= ux + uw && g_ctx.mouse_y >= uy && g_ctx.mouse_y <= uy + uh);
                if (h_u && g_ctx.mouse_active) g_ctx.bag_ovw_cursor = i;
                int can_use = (itm->count > 0);

                HBRUSH uBg = CreateSolidBrush(can_use ? ((is_focused || h_u) ? RGB(55, 175, 90) : RGB(35, 125, 60)) : RGB(60, 70, 80));
                HPEN uPen = CreatePen(PS_SOLID, is_focused ? 2 : 1, is_focused ? RGB(255, 255, 255) : (can_use ? RGB(200, 200, 200) : RGB(100, 100, 100)));
                SelectObject(hdc, uBg); SelectObject(hdc, uPen);
                RoundRect(hdc, ux, uy, ux + uw, uy + uh, 6, 6);
                DeleteObject(uBg); DeleteObject(uPen);

                SelectObject(hdc, g_ctx.font_dialog);
                SetTextColor(hdc, can_use ? RGB(255, 255, 255) : RGB(140, 140, 140));
                RECT rU = { ux, uy, ux + uw, uy + uh };
                const char* uLabel = (i == ITEM_POCAO) ? (is_focused ? "> USAR [A] <" : "USAR (HP)")
                                                       : (is_focused ? "> USAR [A] <" : "USAR (REV)");
                DrawTextA(hdc, uLabel, -1, &rU, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

                if (h_u && g_ctx.mouse_clicked && can_use) {
                    execute_bag_ovw_action(i);
                    g_ctx.mouse_clicked = 0;
                }
            } else if (i == ITEM_POKEBOLA) {
                int ux = ix + iw - 145, uy = iy + 20, uw = 130, uh = 38;
                HBRUSH uBg = CreateSolidBrush(RGB(50, 58, 70));
                HPEN uPen = CreatePen(PS_SOLID, 1, RGB(90, 100, 115));
                SelectObject(hdc, uBg); SelectObject(hdc, uPen);
                RoundRect(hdc, ux, uy, ux + uw, uy + uh, 6, 6);
                DeleteObject(uBg); DeleteObject(uPen);

                SelectObject(hdc, g_ctx.font_small_pixel);
                SetTextColor(hdc, RGB(140, 150, 165));
                RECT rU = { ux, uy, ux + uw, uy + uh };
                DrawTextA(hdc, "EM BATALHA", -1, &rU, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
            }
        }

        // Botão [ VOLTAR AO MENU ]
        int bcx = px + (pw - 240) / 2, bcy = py + ph - 52, bcw = 240, bch = 40;
        int hc = (g_ctx.mouse_active && g_ctx.mouse_x >= bcx && g_ctx.mouse_x <= bcx + bcw && g_ctx.mouse_y >= bcy && g_ctx.mouse_y <= bcy + bch);
        if (hc && g_ctx.mouse_active) g_ctx.bag_ovw_cursor = 3;
        int is_btn_sel = (g_ctx.bag_ovw_cursor == 3);

        HBRUSH bc = CreateSolidBrush(is_btn_sel ? RGB(205, 65, 55) : RGB(145, 40, 35));
        HPEN bcPen = CreatePen(PS_SOLID, is_btn_sel ? 3 : 2, is_btn_sel ? RGB(255, 230, 80) : RGB(255, 255, 255));
        SelectObject(hdc, bc); SelectObject(hdc, bcPen);
        RoundRect(hdc, bcx, bcy, bcx + bcw, bcy + bch, 8, 8);
        DeleteObject(bc); DeleteObject(bcPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rc = { bcx, bcy, bcx + bcw, bcy + bch };
        DrawTextA(hdc, is_btn_sel ? "> VOLTAR AO MENU [B] <" : "VOLTAR AO MENU [B]", -1, &rc, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (hc && g_ctx.mouse_clicked) {
            g_ctx.bag_ovw_cursor = 3;
            execute_bag_ovw_action(3);
            g_ctx.mouse_clicked = 0;
        }
    }
    // 9. Sub-Estado: Menu de SALVAR O JOGO
    else if (g_ctx.ovw_sub == OVW_SUB_SAVE_MENU) {
        int sx = 80, sy = 75, sw = 640, sh = 440;
        HBRUSH sBg = CreateSolidBrush(RGB(20, 28, 44));
        HPEN sPen = CreatePen(PS_SOLID, 3, RGB(240, 165, 40));
        SelectObject(hdc, sBg); SelectObject(hdc, sPen);
        RoundRect(hdc, sx, sy, sx + sw, sy + sh, 14, 14);
        DeleteObject(sBg); DeleteObject(sPen);

        SelectObject(hdc, g_ctx.font_title);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 225, 75));
        RECT rHdr = { sx, sy + 16, sx + sw, sy + 50 };
        DrawTextA(hdc, "SALVAR O PROGRESSO", -1, &rHdr, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        char time_str[64];
        format_play_time(time_str, sizeof(time_str));

        const char* p_name = (g_ctx.player_gender == GENDER_FEMALE) ? "BIANCA" : "BRUNO";
        char p_line[128];
        snprintf(p_line, sizeof(p_line), "Treinador: %s (ID #20261)", p_name);
        char l_line[128];
        snprintf(l_line, sizeof(l_line), "Localizacao: %s", get_map_title(g_ctx.current_map));
        char b_line[128];
        snprintf(b_line, sizeof(b_line), "Insignias de Ginasio: %s", g_ctx.has_earth_badge ? "1 / 8 (Insignia da Terra)" : "0 / 8");
        char t_line[128];
        snprintf(t_line, sizeof(t_line), "Tempo Total de Jogo: %s", time_str);
        char q_line[128];
        snprintf(q_line, sizeof(q_line), "Equipe: %d Lolomon(s) | Saldo: %d Cr.", g_ctx.player_state.team_count, g_ctx.player_state.credits);

        int ty = sy + 68;
        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(255, 255, 255));
        TextOutA(hdc, sx + 32, ty, p_line, (int)strlen(p_line));
        TextOutA(hdc, sx + 32, ty + 34, l_line, (int)strlen(l_line));
        TextOutA(hdc, sx + 32, ty + 68, b_line, (int)strlen(b_line));

        SetTextColor(hdc, RGB(255, 220, 80));
        TextOutA(hdc, sx + 32, ty + 102, t_line, (int)strlen(t_line));
        SetTextColor(hdc, RGB(180, 220, 250));
        TextOutA(hdc, sx + 32, ty + 136, q_line, (int)strlen(q_line));

        // Box de confirmação
        int cx = sx + 30, cy = ty + 180, cw = sw - 60, ch = 54;
        HBRUSH cBox = CreateSolidBrush(g_ctx.save_success_flag > 0 ? RGB(30, 85, 50)
                                     : (g_ctx.save_success_flag < 0 ? RGB(105, 32, 32) : RGB(32, 46, 68)));
        HPEN cPen = CreatePen(PS_SOLID, 2, g_ctx.save_success_flag > 0 ? RGB(80, 240, 120)
                                         : (g_ctx.save_success_flag < 0 ? RGB(240, 90, 80) : RGB(100, 125, 155)));
        SelectObject(hdc, cBox); SelectObject(hdc, cPen);
        RoundRect(hdc, cx, cy, cx + cw, cy + ch, 8, 8);
        DeleteObject(cBox); DeleteObject(cPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, g_ctx.save_success_flag != 0 ? RGB(255, 255, 255) : RGB(200, 220, 240));
        RECT rMsg = { cx, cy, cx + cw, cy + ch };
        const char* msg = (g_ctx.save_success_flag > 0) ? "Jogo salvo (slot unico) em savegame.bin!"
                        : (g_ctx.save_success_flag < 0) ? "Erro ao gravar savegame.bin!"
                                                        : "Deseja sobrescrever o save atual?";
        DrawTextA(hdc, msg, -1, &rMsg, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        // Botões [ SALVAR ] e [ VOLTAR ]
        int bx1 = sx + 40, by1 = sy + sh - 64, bw1 = 195, bh1 = 44;
        int bx2 = sx + sw - 235;
        int h1 = (g_ctx.mouse_x >= bx1 && g_ctx.mouse_x <= bx1 + bw1 && g_ctx.mouse_y >= by1 && g_ctx.mouse_y <= by1 + bh1);
        int h2 = (g_ctx.mouse_x >= bx2 && g_ctx.mouse_x <= bx2 + bw1 && g_ctx.mouse_y >= by1 && g_ctx.mouse_y <= by1 + bh1);
        if (h1 && g_ctx.mouse_active) g_ctx.save_cursor = 0;
        if (h2 && g_ctx.mouse_active) g_ctx.save_cursor = 1;

        int sel1 = (g_ctx.save_cursor == 0);
        int sel2 = (g_ctx.save_cursor == 1);

        HBRUSH b1 = CreateSolidBrush(sel1 ? RGB(45, 175, 85) : RGB(30, 135, 60));
        HPEN p1 = CreatePen(PS_SOLID, sel1 ? 3 : 2, sel1 ? RGB(255, 230, 80) : RGB(255, 255, 255));
        SelectObject(hdc, b1); SelectObject(hdc, p1);
        RoundRect(hdc, bx1, by1, bx1 + bw1, by1 + bh1, 8, 8);
        DeleteObject(b1); DeleteObject(p1);
        RECT rB1 = { bx1, by1, bx1 + bw1, by1 + bh1 };
        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(255, 255, 255));
        DrawTextA(hdc, sel1 ? "> SALVAR [A] <" : "SALVAR JOGO", -1, &rB1, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        HBRUSH b2 = CreateSolidBrush(sel2 ? RGB(180, 55, 45) : RGB(135, 40, 35));
        HPEN p2 = CreatePen(PS_SOLID, sel2 ? 3 : 2, sel2 ? RGB(255, 230, 80) : RGB(255, 255, 255));
        SelectObject(hdc, b2); SelectObject(hdc, p2);
        RoundRect(hdc, bx2, by1, bx2 + bw1, by1 + bh1, 8, 8);
        DeleteObject(b2); DeleteObject(p2);
        RECT rB2 = { bx2, by1, bx2 + bw1, by1 + bh1 };
        DrawTextA(hdc, sel2 ? "> VOLTAR [B] <" : "VOLTAR", -1, &rB2, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (h1 && g_ctx.mouse_clicked) {
            g_ctx.save_cursor = 0;
            execute_save_menu_action(0);
            g_ctx.mouse_clicked = 0;
        }
        if (h2 && g_ctx.mouse_clicked) {
            g_ctx.save_cursor = 1;
            execute_save_menu_action(1);
            g_ctx.mouse_clicked = 0;
        }
    }
    // 10. Sub-Estado: Menu de PERFIL (Trainer Card / Horas de Jogo e Insígnias)
    else if (g_ctx.ovw_sub == OVW_SUB_PROFILE_MENU) {
        int px = 80, py = 40, pw = 640, ph = 520;
        HBRUSH pBg = CreateSolidBrush(RGB(20, 28, 44));
        HPEN pPen = CreatePen(PS_SOLID, 3, RGB(240, 165, 40));
        SelectObject(hdc, pBg); SelectObject(hdc, pPen);
        RoundRect(hdc, px, py, px + pw, py + ph, 14, 14);
        DeleteObject(pBg); DeleteObject(pPen);

        // Header do Trainer Card
        SelectObject(hdc, g_ctx.font_title);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 225, 75));
        RECT rHdr = { px, py + 14, px + pw, py + 48 };
        DrawTextA(hdc, "CARTAO DE TREINADOR / PERFIL", -1, &rHdr, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(180, 210, 240));
        RECT rSub = { px, py + 48, px + pw, py + 68 };
        DrawTextA(hdc, "Liga Oficial de Lolomons - Projeto AOC", -1, &rSub, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        // Painel Superior: Dados do Treinador e Tempo de Jogo
        int tBoxX = px + 25, tBoxY = py + 72, tBoxW = pw - 50, tBoxH = 145;
        HBRUSH tBox = CreateSolidBrush(RGB(28, 40, 62));
        HPEN tBoxPen = CreatePen(PS_SOLID, 2, RGB(90, 120, 160));
        SelectObject(hdc, tBox); SelectObject(hdc, tBoxPen);
        RoundRect(hdc, tBoxX, tBoxY, tBoxX + tBoxW, tBoxY + tBoxH, 10, 10);
        DeleteObject(tBox); DeleteObject(tBoxPen);

        char time_str[64];
        format_play_time(time_str, sizeof(time_str));

        const char* p_name = (g_ctx.player_gender == GENDER_FEMALE) ? "BIANCA" : "BRUNO";
        char name_str[64];
        snprintf(name_str, sizeof(name_str), "NOME: %s (UNIFESP)", p_name);

        SelectObject(hdc, g_ctx.font_info);
        SetTextColor(hdc, RGB(255, 255, 255));
        TextOutA(hdc, tBoxX + 20, tBoxY + 18, name_str, (int)strlen(name_str));
        TextOutA(hdc, tBoxX + 20, tBoxY + 50, "ID No: 20261", 12);

        char cred_str[64];
        snprintf(cred_str, sizeof(cred_str), "DINHEIRO: %d Creditos", g_ctx.player_state.credits);
        TextOutA(hdc, tBoxX + 240, tBoxY + 18, cred_str, (int)strlen(cred_str));

        char team_count_str[64];
        snprintf(team_count_str, sizeof(team_count_str), "LOLOMONS NA EQUIPE: %d / %d", g_ctx.player_state.team_count, MAX_TEAM);
        TextOutA(hdc, tBoxX + 240, tBoxY + 50, team_count_str, (int)strlen(team_count_str));

        int p_gend = (g_ctx.player_gender == GENDER_FEMALE) ? 1 : 0;
        if (g_ctx.portrait_gender[p_gend]) {
            int port_h = 120;
            int port_w = (g_ctx.portrait_h[p_gend] > 0) ? (int)((float)port_h * ((float)g_ctx.portrait_w[p_gend] / (float)g_ctx.portrait_h[p_gend]) + 0.5f) : 70;
            int port_x = tBoxX + tBoxW - port_w - 24;
            int port_y = tBoxY + (tBoxH - port_h) / 2;
            draw_contact_shadow(hdc, port_x + port_w / 2, port_y + port_h - 2, port_w / 2 - 4, 6, 80);
            draw_alpha_bitmap(hdc, port_x, port_y, port_w, port_h,
                              g_ctx.portrait_gender[p_gend], g_ctx.portrait_w[p_gend], g_ctx.portrait_h[p_gend]);
        }

        // Destaque para o Tempo Total de Jogo
        char time_line[128];
        snprintf(time_line, sizeof(time_line), "TEMPO TOTAL DE JOGO:  %s", time_str);
        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(255, 220, 60));
        TextOutA(hdc, tBoxX + 20, tBoxY + 86, time_line, (int)strlen(time_line));

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(180, 210, 235));
        TextOutA(hdc, tBoxX + 20, tBoxY + 114, "(Computado com precisao em tempo real da sessao e save)", 55);

        // Painel Inferior: Insígnias de Ginásio Conquistadas
        int bBoxX = px + 25, bBoxY = tBoxY + tBoxH + 16, bBoxW = pw - 50, bBoxH = 195;
        HBRUSH bBox = CreateSolidBrush(RGB(26, 36, 56));
        HPEN bBoxPen = CreatePen(PS_SOLID, 2, RGB(224, 160, 40));
        SelectObject(hdc, bBox); SelectObject(hdc, bBoxPen);
        RoundRect(hdc, bBoxX, bBoxY, bBoxX + bBoxW, bBoxY + bBoxH, 10, 10);
        DeleteObject(bBox); DeleteObject(bBoxPen);

        SelectObject(hdc, g_ctx.font_title);
        SetTextColor(hdc, RGB(255, 225, 75));
        char bHdr[64];
        snprintf(bHdr, sizeof(bHdr), "INSIGNIAS DE GINASIO: %d / 8", g_ctx.has_earth_badge ? 1 : 0);
        RECT rBHdr = { bBoxX, bBoxY + 10, bBoxX + bBoxW, bBoxY + 38 };
        DrawTextA(hdc, bHdr, -1, &rBHdr, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        // Insígnia 1: Insígnia da Terra (Ginásio Oficial)
        int g1_x = bBoxX + 20, g1_y = bBoxY + 46, g1_w = bBoxW - 40, g1_h = 56;
        int has_g1 = g_ctx.has_earth_badge;

        HBRUSH g1_bg = CreateSolidBrush(has_g1 ? RGB(60, 50, 18) : RGB(35, 42, 54));
        HPEN g1_pen = CreatePen(PS_SOLID, 2, has_g1 ? RGB(255, 215, 0) : RGB(80, 95, 115));
        SelectObject(hdc, g1_bg); SelectObject(hdc, g1_pen);
        RoundRect(hdc, g1_x, g1_y, g1_x + g1_w, g1_y + g1_h, 8, 8);
        DeleteObject(g1_bg); DeleteObject(g1_pen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, has_g1 ? RGB(255, 225, 75) : RGB(160, 170, 180));
        const char* g1_title = has_g1 ? "[*] 1. INSIGNIA DA TERRA - CONQUISTADA!" : "[ ] 1. INSIGNIA DA TERRA - PENDENTE";
        TextOutA(hdc, g1_x + 16, g1_y + 8, g1_title, (int)strlen(g1_title));

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, has_g1 ? RGB(230, 240, 200) : RGB(140, 150, 165));
        const char* g1_sub = has_g1 ? "Conquistada ao derrotar o Lider Richterino no Ginasio de Terra!"
                                    : "Obtida ao derrotar o Lider no Ginasio de Terra (ao norte da Cidade Principal).";
        TextOutA(hdc, g1_x + 16, g1_y + 32, g1_sub, (int)strlen(g1_sub));

        // Grid das Insígnias Futuras (2 a 8)
        const char* future_badges[7] = {
            "2. Cascata (Agua)", "3. Vulcao (Fogo)", "4. Arco-Iris (Planta)",
            "5. Trovao (Eletrico)", "6. Alma", "7. Pantano", "8. Vulcao II"
        };
        for (int i = 0; i < 7; i++) {
            int col = i % 4;
            int row = i / 4;
            int fbx = bBoxX + 20 + col * 145;
            int fby = bBoxY + 112 + row * 34;
            int fbw = 135, fbh = 26;

            HBRUSH fbg = CreateSolidBrush(RGB(30, 36, 48));
            HPEN fpen = CreatePen(PS_SOLID, 1, RGB(60, 70, 85));
            SelectObject(hdc, fbg); SelectObject(hdc, fpen);
            RoundRect(hdc, fbx, fby, fbx + fbw, fby + fbh, 4, 4);
            DeleteObject(fbg); DeleteObject(fpen);

            SelectObject(hdc, g_ctx.font_tiny_pixel);
            SetTextColor(hdc, RGB(110, 120, 135));
            RECT rF = { fbx, fby, fbx + fbw, fby + fbh };
            DrawTextA(hdc, future_badges[i], -1, &rF, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
        }

        // Botão [ VOLTAR AO MENU ]
        int bcx = px + (pw - 240) / 2, bcy = py + ph - 50, bcw = 240, bch = 40;
        int hc = (g_ctx.mouse_active && g_ctx.mouse_x >= bcx && g_ctx.mouse_x <= bcx + bcw && g_ctx.mouse_y >= bcy && g_ctx.mouse_y <= bcy + bch);
        HBRUSH bc = CreateSolidBrush(hc ? RGB(195, 60, 50) : RGB(145, 40, 35));
        HPEN bcPen = CreatePen(PS_SOLID, hc ? 3 : 2, hc ? RGB(255, 230, 80) : RGB(255, 255, 255));
        SelectObject(hdc, bc); SelectObject(hdc, bcPen);
        RoundRect(hdc, bcx, bcy, bcx + bcw, bcy + bch, 8, 8);
        DeleteObject(bc); DeleteObject(bcPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rc = { bcx, bcy, bcx + bcw, bcy + bch };
        DrawTextA(hdc, hc ? "> VOLTAR AO MENU [A/B] <" : "VOLTAR AO MENU [A/B]", -1, &rc, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (hc && g_ctx.mouse_clicked) {
            play_sfx(SFX_CLICK);
            g_ctx.ovw_sub = OVW_SUB_START_MENU;
            g_ctx.mouse_clicked = 0;
        }
    }
    // 11. Sub-Estado: Confirmação de Saída (Menu Principal ou Fechar Jogo) com opção de Salvar
    else if (g_ctx.ovw_sub == OVW_SUB_EXIT_CONFIRM) {
        int ex = 130, ey = 145, ew = 540, eh = 290;
        HBRUSH eBg = CreateSolidBrush(RGB(20, 28, 44));
        HPEN ePen = CreatePen(PS_SOLID, 3, RGB(240, 165, 40));
        SelectObject(hdc, eBg); SelectObject(hdc, ePen);
        RoundRect(hdc, ex, ey, ex + ew, ey + eh, 14, 14);
        DeleteObject(eBg); DeleteObject(ePen);

        SelectObject(hdc, g_ctx.font_title);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 225, 75));
        RECT rETitle = { ex, ey + 18, ex + ew, ey + 52 };
        const char* hdr_text = (g_ctx.exit_target_mode == 1) ? "VOLTAR AO MENU PRINCIPAL" : "FECHAR O JOGO";
        DrawTextA(hdc, hdr_text, -1, &rETitle, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rEQ1 = { ex + 20, ey + 64, ex + ew - 20, ey + 96 };
        DrawTextA(hdc, "Deseja salvar seu progresso antes de sair?", -1, &rEQ1, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        SelectObject(hdc, g_ctx.font_small_pixel);
        SetTextColor(hdc, RGB(190, 215, 240));
        RECT rEQ2 = { ex + 20, ey + 98, ex + ew - 20, ey + 140 };
        const char* sub_text = (g_ctx.exit_target_mode == 1)
            ? "Se salvar, seus Lolomons, itens e posicao ficarao salvos em savegame.bin.\nSe sair sem salvar, alteracoes recentes serao perdidas."
            : "Se salvar agora, voce podera continuar exatamente de onde parou.\nSe sair sem salvar, alteracoes recentes serao perdidas.";
        DrawTextA(hdc, sub_text, -1, &rEQ2, DT_WORDBREAK | DT_CENTER);

        // 3 Botões: [ SALVAR E SAIR ], [ SAIR SEM SALVAR ], [ CANCELAR ]
        int bw1 = 160, bw2 = 180, bw3 = 135, bh = 46;
        int by_btns = ey + 190;
        int bx1 = ex + 18;
        int bx2 = bx1 + bw1 + 10;
        int bx3 = bx2 + bw2 + 10;

        int h1 = (g_ctx.mouse_x >= bx1 && g_ctx.mouse_x <= bx1 + bw1 && g_ctx.mouse_y >= by_btns && g_ctx.mouse_y <= by_btns + bh);
        int h2 = (g_ctx.mouse_x >= bx2 && g_ctx.mouse_x <= bx2 + bw2 && g_ctx.mouse_y >= by_btns && g_ctx.mouse_y <= by_btns + bh);
        int h3 = (g_ctx.mouse_x >= bx3 && g_ctx.mouse_x <= bx3 + bw3 && g_ctx.mouse_y >= by_btns && g_ctx.mouse_y <= by_btns + bh);
        if (h1 && g_ctx.mouse_active) g_ctx.exit_cursor = 0;
        if (h2 && g_ctx.mouse_active) g_ctx.exit_cursor = 1;
        if (h3 && g_ctx.mouse_active) g_ctx.exit_cursor = 2;

        int sel1 = (g_ctx.exit_cursor == 0);
        int sel2 = (g_ctx.exit_cursor == 1);
        int sel3 = (g_ctx.exit_cursor == 2);

        // Botão 1: SALVAR E SAIR (Verde)
        HBRUSH b1 = CreateSolidBrush(sel1 ? RGB(45, 175, 85) : RGB(30, 135, 60));
        HPEN p1 = CreatePen(PS_SOLID, sel1 ? 3 : 2, sel1 ? RGB(255, 230, 80) : RGB(255, 255, 255));
        SelectObject(hdc, b1); SelectObject(hdc, p1);
        RoundRect(hdc, bx1, by_btns, bx1 + bw1, by_btns + bh, 8, 8);
        DeleteObject(b1); DeleteObject(p1);
        RECT rB1 = { bx1, by_btns, bx1 + bw1, by_btns + bh };
        SelectObject(hdc, g_ctx.font_dialog); SetTextColor(hdc, RGB(255, 255, 255));
        DrawTextA(hdc, sel1 ? "> SALVAR E SAIR [A] <" : "SALVAR E SAIR", -1, &rB1, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        // Botão 2: SAIR SEM SALVAR (Vermelho)
        HBRUSH b2 = CreateSolidBrush(sel2 ? RGB(200, 50, 45) : RGB(150, 38, 35));
        HPEN p2 = CreatePen(PS_SOLID, sel2 ? 3 : 2, sel2 ? RGB(255, 230, 80) : RGB(255, 255, 255));
        SelectObject(hdc, b2); SelectObject(hdc, p2);
        RoundRect(hdc, bx2, by_btns, bx2 + bw2, by_btns + bh, 8, 8);
        DeleteObject(b2); DeleteObject(p2);
        RECT rB2 = { bx2, by_btns, bx2 + bw2, by_btns + bh };
        DrawTextA(hdc, sel2 ? "> SAIR S/ SALVAR <" : "SAIR S/ SALVAR", -1, &rB2, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        // Botão 3: CANCELAR (Azul/Cinza)
        HBRUSH b3 = CreateSolidBrush(sel3 ? RGB(65, 95, 140) : RGB(45, 68, 105));
        HPEN p3 = CreatePen(PS_SOLID, sel3 ? 3 : 2, sel3 ? RGB(255, 230, 80) : RGB(255, 255, 255));
        SelectObject(hdc, b3); SelectObject(hdc, p3);
        RoundRect(hdc, bx3, by_btns, bx3 + bw3, by_btns + bh, 8, 8);
        DeleteObject(b3); DeleteObject(p3);
        RECT rB3 = { bx3, by_btns, bx3 + bw3, by_btns + bh };
        DrawTextA(hdc, sel3 ? "> CANCELAR [B] <" : "CANCELAR [B]", -1, &rB3, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (h1 && g_ctx.mouse_clicked) {
            g_ctx.exit_cursor = 0;
            execute_exit_confirm_action(0);
            g_ctx.mouse_clicked = 0;
        }
        if (h2 && g_ctx.mouse_clicked) {
            g_ctx.exit_cursor = 1;
            execute_exit_confirm_action(1);
            g_ctx.mouse_clicked = 0;
        }
        if (h3 && g_ctx.mouse_clicked) {
            g_ctx.exit_cursor = 2;
            execute_exit_confirm_action(2);
            g_ctx.mouse_clicked = 0;
        }
    }

    // 12. Cortina suave de fade-out / fade-in ao entrar e sair pelas portas
    {
        int fade_a = (g_ctx.vila_door_fade_alpha > g_ctx.overworld_fade_in_alpha)
                     ? g_ctx.vila_door_fade_alpha : g_ctx.overworld_fade_in_alpha;
        if (fade_a > 0) {
            draw_screen_fade_overlay(hdc, fade_a);
        }
    }
}

static LRESULT CALLBACK WndProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam) {
    switch (msg) {
        case WM_MOUSEMOVE: {
            int mx = (int)(short)LOWORD(lParam);
            int my = (int)(short)HIWORD(lParam);
            if (mx != g_ctx.mouse_x || my != g_ctx.mouse_y) {
                g_ctx.mouse_x = mx;
                g_ctx.mouse_y = my;
                g_ctx.mouse_active = 1;
            }
            if (!g_ctx.mouse_tracking) {
                TRACKMOUSEEVENT tme;
                tme.cbSize = sizeof(TRACKMOUSEEVENT);
                tme.dwFlags = TME_LEAVE;
                tme.hwndTrack = hwnd;
                tme.dwHoverTime = 0;
                TrackMouseEvent(&tme);
                g_ctx.mouse_tracking = 1;
            }
            break;
        }

        case WM_MOUSELEAVE:
            g_ctx.mouse_tracking = 0;
            g_ctx.mouse_active = 0;
            g_ctx.mouse_x = -1;
            g_ctx.mouse_y = -1;
            g_ctx.mouse_clicked = 0;
            break;

        case WM_ACTIVATE:
            if (LOWORD(wParam) == WA_INACTIVE) {
                g_ctx.mouse_tracking = 0;
                g_ctx.mouse_active = 0;
                g_ctx.mouse_x = -1;
                g_ctx.mouse_y = -1;
            }
            break;

        case WM_KILLFOCUS:
            g_ctx.mouse_tracking = 0;
            g_ctx.mouse_active = 0;
            g_ctx.mouse_x = -1;
            g_ctx.mouse_y = -1;
            break;

        case WM_LBUTTONDOWN:
            SetFocus(hwnd);
            g_ctx.mouse_x = (int)(short)LOWORD(lParam);
            g_ctx.mouse_y = (int)(short)HIWORD(lParam);
            g_ctx.mouse_active = 1;
            if (g_ctx.map_transition_active || g_ctx.capture_active) break;
            g_ctx.mouse_clicked = 1;
            break;

        case WM_LBUTTONUP:
            g_ctx.mouse_clicked = 0;
            break;

        case WM_RBUTTONUP:
            if (g_ctx.map_transition_active || g_ctx.capture_active) break;
            if (g_ctx.app_mode == APP_MODE_BATTLE) {
                if (g_ctx.state == GUI_STATE_MOVE_SELECT || g_ctx.state == GUI_STATE_BAG_MENU || g_ctx.state == GUI_STATE_TEAM_MENU) {
                    g_ctx.state = GUI_STATE_MAIN_MENU;
                }
            } else if (g_ctx.app_mode == APP_MODE_CHARACTER_SELECT) {
                g_ctx.app_mode = APP_MODE_TITLE;
            } else if (g_ctx.app_mode == APP_MODE_STARTER_SELECT) {
                if (g_ctx.player_state.team_count == 0) {
                    g_ctx.app_mode = APP_MODE_OVERWORLD;
                    g_ctx.ovw_sub = OVW_SUB_NONE;
                } else {
                    g_ctx.app_mode = APP_MODE_TITLE;
                }
            } else if (g_ctx.app_mode == APP_MODE_OVERWORLD) {
                if (g_ctx.ovw_sub == OVW_SUB_TEAM_MENU || g_ctx.ovw_sub == OVW_SUB_CARE_MENU ||
                    g_ctx.ovw_sub == OVW_SUB_BAG_MENU ||
                    g_ctx.ovw_sub == OVW_SUB_SAVE_MENU || g_ctx.ovw_sub == OVW_SUB_PROFILE_MENU ||
                    g_ctx.ovw_sub == OVW_SUB_EXIT_CONFIRM) {
                    if (g_ctx.learn_stage > 0) {
                        g_ctx.learn_stage = 0;
                    } else if (g_ctx.release_confirm_idx != -1) {
                        g_ctx.release_confirm_idx = -1;
                    } else {
                        g_ctx.ovw_sub = OVW_SUB_START_MENU;
                    }
                } else if (g_ctx.ovw_sub == OVW_SUB_START_MENU || g_ctx.ovw_sub == OVW_SUB_POKECENTER) {
                    g_ctx.ovw_sub = OVW_SUB_NONE;
                }
            }
            break;

        case WM_KEYDOWN:
            g_ctx.mouse_active = 0; // Desativa interferência de hover do mouse para o teclado navegar livremente
            if (g_ctx.map_transition_active || g_ctx.capture_active) break;
            // 1. TELA INICIAL (Title Screen)
            if (g_ctx.app_mode == APP_MODE_TITLE) {
                if (is_gba_up(wParam)) {
                    g_ctx.title_cursor = (g_ctx.title_cursor + 2) % 3;
                } else if (is_gba_down(wParam)) {
                    g_ctx.title_cursor = (g_ctx.title_cursor + 1) % 3;
                } else if (is_gba_btn_a(wParam) || is_gba_start(wParam)) {
                    execute_title_screen_action();
                }
            }
            // 2. SELEÇÃO DE PERSONAGEM (Character Select)
            else if (g_ctx.app_mode == APP_MODE_CHARACTER_SELECT) {
                if (is_gba_left(wParam) || is_gba_up(wParam)) {
                    g_ctx.char_select_cursor = (g_ctx.char_select_cursor + 1) % 2;
                } else if (is_gba_right(wParam) || is_gba_down(wParam)) {
                    g_ctx.char_select_cursor = (g_ctx.char_select_cursor + 1) % 2;
                } else if (is_gba_btn_a(wParam) || is_gba_start(wParam)) {
                    execute_character_select_action(g_ctx.char_select_cursor);
                } else if (is_gba_btn_b(wParam)) {
                    play_sfx(SFX_CLICK);
                    g_ctx.app_mode = APP_MODE_TITLE;
                }
            }
            // 3. SELEÇÃO DE INICIAL (Inspecao Individual de Capsula)
            else if (g_ctx.app_mode == APP_MODE_STARTER_SELECT) {
                if (is_gba_left(wParam) || is_gba_up(wParam) || is_gba_right(wParam) || is_gba_down(wParam)) {
                    g_ctx.starter_btn_cursor = 1 - g_ctx.starter_btn_cursor;
                } else if (is_gba_btn_a(wParam) || is_gba_start(wParam)) {
                    if (g_ctx.starter_btn_cursor == 0) {
                        execute_starter_select_action(g_ctx.starter_inspect_idx);
                    } else {
                        play_sfx(SFX_CLICK);
                        g_ctx.app_mode = APP_MODE_OVERWORLD;
                        g_ctx.ovw_sub = OVW_SUB_NONE;
                    }
                } else if (is_gba_btn_b(wParam)) {
                    play_sfx(SFX_CLICK);
                    if (g_ctx.player_state.team_count == 0) {
                        g_ctx.app_mode = APP_MODE_OVERWORLD;
                        g_ctx.ovw_sub = OVW_SUB_NONE;
                    } else {
                        g_ctx.app_mode = APP_MODE_TITLE;
                    }
                }
            }
            // 3. EXPLORAÇÃO DO MAPA & SUB-MENUS (Overworld)
            else if (g_ctx.app_mode == APP_MODE_OVERWORLD) {
                // 3.1 Caixa de Diálogo do Mapa
                if (g_ctx.ovw_sub == OVW_SUB_DIALOG) {
                    if (is_gba_btn_a(wParam) || is_gba_btn_b(wParam) || is_gba_start(wParam) || wParam == 'E' || wParam == 'e') {
                        trigger_overworld_interaction();
                    }
                }
                // 3.2 Menu de Start (8 Opções)
                else if (g_ctx.ovw_sub == OVW_SUB_START_MENU) {
                    if (is_gba_up(wParam)) {
                        g_ctx.start_menu_cursor = (g_ctx.start_menu_cursor + 7) % 8;
                    } else if (is_gba_down(wParam)) {
                        g_ctx.start_menu_cursor = (g_ctx.start_menu_cursor + 1) % 8;
                    } else if (is_gba_btn_a(wParam)) {
                        execute_start_menu_action(g_ctx.start_menu_cursor);
                    } else if (is_gba_btn_b(wParam) || is_gba_start(wParam)) {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_NONE;
                    }
                }
                // 3.2b Menu Cuidar (estilo Pou: Alimentar, Escovar, Carinho)
                else if (g_ctx.ovw_sub == OVW_SUB_CARE_MENU) {
                    if (is_gba_left(wParam)) {
                        g_ctx.care_cursor = (g_ctx.care_cursor + 3) % 4;
                    } else if (is_gba_right(wParam)) {
                        g_ctx.care_cursor = (g_ctx.care_cursor + 1) % 4;
                    } else if (is_gba_up(wParam)) {
                        if (g_ctx.player_state.team_count > 1) {
                            g_ctx.care_mon_idx = (g_ctx.care_mon_idx + g_ctx.player_state.team_count - 1) % g_ctx.player_state.team_count;
                            g_ctx.care_anim_type = 0; g_ctx.care_anim_timer = 0;
                        }
                    } else if (is_gba_down(wParam)) {
                        if (g_ctx.player_state.team_count > 1) {
                            g_ctx.care_mon_idx = (g_ctx.care_mon_idx + 1) % g_ctx.player_state.team_count;
                            g_ctx.care_anim_type = 0; g_ctx.care_anim_timer = 0;
                        }
                    } else if (is_gba_btn_a(wParam)) {
                        execute_care_action(g_ctx.care_cursor);
                    } else if (is_gba_btn_b(wParam) || is_gba_start(wParam)) {
                        execute_care_action(3);
                    }
                }
                // 3.3 Lolo Store (4 Opcoes: 3 itens + Sair)
                else if (g_ctx.ovw_sub == OVW_SUB_POKECENTER) {
                    if (is_gba_up(wParam)) {
                        g_ctx.pokecenter_cursor = (g_ctx.pokecenter_cursor + 3) % 4;
                    } else if (is_gba_down(wParam)) {
                        g_ctx.pokecenter_cursor = (g_ctx.pokecenter_cursor + 1) % 4;
                    } else if (is_gba_btn_a(wParam)) {
                        execute_pokecenter_action(g_ctx.pokecenter_cursor);
                    } else if (is_gba_btn_b(wParam) || is_gba_start(wParam)) {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_NONE;
                    }
                }
                // 3.4 Menu da Equipe Pokémon & Libertação
                else if (g_ctx.ovw_sub == OVW_SUB_TEAM_MENU) {
                    if (g_ctx.learn_stage > 0) {
                        learn_menu_handle_key(wParam);
                    } else if (g_ctx.release_confirm_idx != -1) {
                        if (is_gba_left(wParam) || is_gba_right(wParam) || is_gba_up(wParam) || is_gba_down(wParam)) {
                            g_ctx.release_modal_cursor = 1 - g_ctx.release_modal_cursor;
                        } else if (is_gba_btn_a(wParam)) {
                            if (g_ctx.release_modal_cursor == 0) {
                                execute_release_pokemon(g_ctx.release_confirm_idx);
                            } else {
                                play_sfx(SFX_CLICK);
                                g_ctx.release_confirm_idx = -1;
                            }
                        } else if (is_gba_btn_b(wParam)) {
                            play_sfx(SFX_CLICK);
                            g_ctx.release_confirm_idx = -1;
                        }
                    } else {
                        // Navegação na lista de Pokémon + botão Voltar
                        int total_opts = g_ctx.player_state.team_count + 1;
                        if (wParam == 'G' || wParam == 'g') {
                            open_learn_menu();
                        } else if (is_gba_up(wParam)) {
                            g_ctx.team_menu_cursor = (g_ctx.team_menu_cursor + total_opts - 1) % total_opts;
                            g_ctx.team_lib_focus = 0;
                        } else if (is_gba_down(wParam)) {
                            g_ctx.team_menu_cursor = (g_ctx.team_menu_cursor + 1) % total_opts;
                            g_ctx.team_lib_focus = 0;
                        } else if (is_gba_left(wParam) || is_gba_right(wParam) || is_gba_select(wParam)) {
                            if (g_ctx.team_menu_cursor < g_ctx.player_state.team_count) {
                                g_ctx.team_lib_focus = 1 - g_ctx.team_lib_focus;
                            }
                        } else if (is_gba_btn_a(wParam)) {
                            play_sfx(SFX_CLICK);
                            if (g_ctx.team_menu_cursor == g_ctx.player_state.team_count) {
                                g_ctx.ovw_sub = OVW_SUB_START_MENU;
                            } else if (g_ctx.team_lib_focus == 1) {
                                if (g_ctx.player_state.team_count <= 1) {
                                    snprintf(g_ctx.release_msg, sizeof(g_ctx.release_msg), "Voce nao pode libertar seu unico Lolomon!");
                                } else {
                                    g_ctx.release_confirm_idx = g_ctx.team_menu_cursor;
                                    g_ctx.release_modal_cursor = 1;
                                }
                            } else {
                                g_ctx.player_state.active_idx = g_ctx.team_menu_cursor;
                                g_ctx.player = g_ctx.player_state.team[g_ctx.player_state.active_idx];
                            }
                        } else if (is_gba_btn_b(wParam) || is_gba_start(wParam)) {
                            play_sfx(SFX_CLICK);
                            g_ctx.ovw_sub = OVW_SUB_START_MENU;
                        }
                    }
                }
                // 3.5 Menu de Bolsa / Itens
                else if (g_ctx.ovw_sub == OVW_SUB_BAG_MENU) {
                    if (is_gba_up(wParam)) {
                        g_ctx.bag_ovw_cursor = (g_ctx.bag_ovw_cursor + 3) % 4;
                    } else if (is_gba_down(wParam)) {
                        g_ctx.bag_ovw_cursor = (g_ctx.bag_ovw_cursor + 1) % 4;
                    } else if (is_gba_btn_a(wParam)) {
                        execute_bag_ovw_action(g_ctx.bag_ovw_cursor);
                    } else if (is_gba_btn_b(wParam) || is_gba_start(wParam)) {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_START_MENU;
                    }
                }
                // 3.6 Menu de Salvar Progresso
                else if (g_ctx.ovw_sub == OVW_SUB_SAVE_MENU) {
                    if (is_gba_left(wParam) || is_gba_right(wParam) || is_gba_up(wParam) || is_gba_down(wParam)) {
                        g_ctx.save_cursor = 1 - g_ctx.save_cursor;
                    } else if (is_gba_btn_a(wParam)) {
                        execute_save_menu_action(g_ctx.save_cursor);
                    } else if (is_gba_btn_b(wParam) || is_gba_start(wParam)) {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_START_MENU;
                    }
                }
                // 3.7 Menu de Perfil / Cartão de Treinador
                else if (g_ctx.ovw_sub == OVW_SUB_PROFILE_MENU) {
                    if (is_gba_btn_a(wParam) || is_gba_btn_b(wParam) || is_gba_start(wParam)) {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_START_MENU;
                    }
                }
                // 3.8 Modal de Confirmação de Saída
                else if (g_ctx.ovw_sub == OVW_SUB_EXIT_CONFIRM) {
                    if (is_gba_left(wParam) || is_gba_up(wParam)) {
                        g_ctx.exit_cursor = (g_ctx.exit_cursor + 2) % 3;
                    } else if (is_gba_right(wParam) || is_gba_down(wParam)) {
                        g_ctx.exit_cursor = (g_ctx.exit_cursor + 1) % 3;
                    } else if (is_gba_btn_a(wParam)) {
                        execute_exit_confirm_action(g_ctx.exit_cursor);
                    } else if (is_gba_btn_b(wParam) || is_gba_start(wParam)) {
                        execute_exit_confirm_action(2);
                    }
                }
                // 3.9 Movimentação no Mundo (Sem sub-menu aberto)
                else if (g_ctx.ovw_sub == OVW_SUB_NONE) {
                    if (g_ctx.vila_door_anim_active > 0 || g_ctx.overworld_fade_in_alpha > 120 || is_lab_cutscene_locking_input()) {
                        // Aguarda a animação da porta, cutscene ou transição concluir
                    } else if (is_gba_up(wParam)) {
                        move_overworld_player(0, -1, DIR_UP);
                    } else if (is_gba_down(wParam)) {
                        move_overworld_player(0, 1, DIR_DOWN);
                    } else if (is_gba_left(wParam)) {
                        move_overworld_player(-1, 0, DIR_LEFT);
                    } else if (is_gba_right(wParam)) {
                        move_overworld_player(1, 0, DIR_RIGHT);
                    } else if (is_gba_btn_a(wParam) || wParam == 'E' || wParam == 'e') {
                        trigger_overworld_interaction();
                    } else if (is_gba_start(wParam)) {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_START_MENU;
                        g_ctx.start_menu_cursor = 0;
                    } else if (wParam == 'T' || wParam == 't') {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_TEAM_MENU;
                        g_ctx.team_menu_cursor = 0;
                        g_ctx.team_lib_focus = 0;
                        g_ctx.release_confirm_idx = -1;
                        g_ctx.release_msg[0] = '\0';
                        g_ctx.learn_stage = 0;
                    } else if (wParam == 'B' || wParam == 'b') {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_BAG_MENU;
                        g_ctx.bag_ovw_cursor = 0;
                    } else if (wParam == 'P' || wParam == 'p') {
                        play_sfx(SFX_CLICK);
                        g_ctx.ovw_sub = OVW_SUB_PROFILE_MENU;
                    }
                }
            }
            // 4. MODO DE COMBATE (Battle System)
            else if (g_ctx.app_mode == APP_MODE_BATTLE) {
                // 4.1 Entrada e Caixa de Mensagem
                if (g_ctx.state == GUI_STATE_INTRO) {
                    if (is_gba_btn_a(wParam) || is_gba_btn_b(wParam) || is_gba_start(wParam) || wParam == 'E' || wParam == 'e') {
                        g_ctx.state = GUI_STATE_MAIN_MENU;
                    }
                } else if (g_ctx.state == GUI_STATE_MESSAGE) {
                    if (is_gba_btn_a(wParam) || is_gba_btn_b(wParam) || is_gba_start(wParam) || wParam == 'E' || wParam == 'e') {
                        advance_message();
                    }
                }
                // 4.2 Menu Principal de Batalha (Lutar, Mochila, Pokémon, Fugir)
                else if (g_ctx.state == GUI_STATE_MAIN_MENU) {
                    if (is_gba_left(wParam)) {
                        if (g_ctx.battle_menu_cursor % 2 == 1) g_ctx.battle_menu_cursor--;
                    } else if (is_gba_right(wParam)) {
                        if (g_ctx.battle_menu_cursor % 2 == 0) g_ctx.battle_menu_cursor++;
                    } else if (is_gba_up(wParam)) {
                        if (g_ctx.battle_menu_cursor >= 2) g_ctx.battle_menu_cursor -= 2;
                    } else if (is_gba_down(wParam)) {
                        if (g_ctx.battle_menu_cursor <= 1) g_ctx.battle_menu_cursor += 2;
                    } else if (is_gba_btn_a(wParam) || is_gba_start(wParam)) {
                        execute_battle_menu_action();
                    }
                }
                // 4.3 Seleção de Golpes
                else if (g_ctx.state == GUI_STATE_MOVE_SELECT) {
                    int move_count = g_ctx.player.num_moves;
                    if (is_gba_left(wParam)) {
                        if (g_ctx.hovered_move_idx % 2 == 1) g_ctx.hovered_move_idx--;
                    } else if (is_gba_right(wParam)) {
                        if (g_ctx.hovered_move_idx % 2 == 0 && g_ctx.hovered_move_idx + 1 < move_count) {
                            g_ctx.hovered_move_idx++;
                        }
                    } else if (is_gba_up(wParam)) {
                        if (g_ctx.hovered_move_idx >= 2) g_ctx.hovered_move_idx -= 2;
                    } else if (is_gba_down(wParam)) {
                        if (g_ctx.hovered_move_idx + 2 < move_count) g_ctx.hovered_move_idx += 2;
                    } else if (is_gba_btn_a(wParam)) {
                        execute_battle_move_action(g_ctx.hovered_move_idx);
                    } else if (is_gba_btn_b(wParam)) {
                        play_sfx(SFX_CLICK);
                        g_ctx.state = GUI_STATE_MAIN_MENU;
                    }
                }
                // 4.4 Mochila na Batalha
                else if (g_ctx.state == GUI_STATE_BAG_MENU) {
                    if (is_gba_up(wParam)) {
                        g_ctx.hovered_bag_idx = (g_ctx.hovered_bag_idx + ITEM_TOTAL_TYPES - 1) % ITEM_TOTAL_TYPES;
                    } else if (is_gba_down(wParam)) {
                        g_ctx.hovered_bag_idx = (g_ctx.hovered_bag_idx + 1) % ITEM_TOTAL_TYPES;
                    } else if (is_gba_btn_a(wParam)) {
                        execute_battle_bag_action(g_ctx.hovered_bag_idx);
                    } else if (is_gba_btn_b(wParam)) {
                        play_sfx(SFX_CLICK);
                        g_ctx.state = GUI_STATE_MAIN_MENU;
                    }
                }
                // 4.5 Troca de Pokémon na Batalha
                else if (g_ctx.state == GUI_STATE_TEAM_MENU) {
                    int total_opts = g_ctx.player_state.team_count + 1; // 0..team_count-1 + botão Voltar
                    if (total_opts > 1) {
                        if (is_gba_up(wParam)) {
                            g_ctx.hovered_team_idx = (g_ctx.hovered_team_idx + total_opts - 1) % total_opts;
                        } else if (is_gba_down(wParam)) {
                            g_ctx.hovered_team_idx = (g_ctx.hovered_team_idx + 1) % total_opts;
                        } else if (is_gba_btn_a(wParam)) {
                            if (g_ctx.hovered_team_idx == g_ctx.player_state.team_count) {
                                if (!is_fainted(&g_ctx.player)) {
                                    play_sfx(SFX_CLICK);
                                    g_ctx.state = GUI_STATE_MAIN_MENU;
                                }
                            } else if (g_ctx.hovered_team_idx != g_ctx.player_state.active_idx) {
                                Pokemon* new_p = &g_ctx.player_state.team[g_ctx.hovered_team_idx];
                                if (!is_fainted(new_p)) {
                                    switch_player_active_pokemon(g_ctx.hovered_team_idx);
                                }
                            }
                        } else if (is_gba_btn_b(wParam)) {
                            if (!is_fainted(&g_ctx.player)) {
                                play_sfx(SFX_CLICK);
                                g_ctx.state = GUI_STATE_MAIN_MENU;
                            }
                        }
                    }
                }
                // 4.6 Fim de Batalha (Vitória ou Derrota - Transição Automática / Pular espera)
                else if (g_ctx.state == GUI_STATE_BATTLE_OVER) {
                    if (is_gba_btn_a(wParam) || is_gba_btn_b(wParam) || is_gba_start(wParam) || wParam == 'E' || wParam == 'e') {
                        if (!g_ctx.map_transition_active) {
                            g_ctx.map_transition_active = 1;
                            g_ctx.map_transition_frame = 0;
                            g_ctx.map_transition_dir = 1;
                        }
                    }
                }
            }
            break;

        case WM_DESTROY:
            PostQuitMessage(0);
            return 0;

        default:
            return DefWindowProc(hwnd, msg, wParam, lParam);
    }
    return 0;
}

static void init_common_window_and_assets(BattleBackground initial_bg) {
    HINSTANCE hInstance = GetModuleHandle(NULL);
    const char* CLASS_NAME = "PokemonFireRedBattleWindow";

    WNDCLASSA wc = {0};
    wc.lpfnWndProc = WndProc;
    wc.hInstance = hInstance;
    wc.lpszClassName = CLASS_NAME;
    wc.hCursor = LoadCursor(NULL, IDC_ARROW);
    wc.hIcon = LoadIcon(NULL, IDI_APPLICATION);
    RegisterClassA(&wc);

    RECT wr = { 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT };
    AdjustWindowRect(&wr, WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX, FALSE);

    g_hwnd = CreateWindowExA(
        0, CLASS_NAME, "Lolomon - Aventura & Sistema de Batalha (AOC)",
        WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX,
        CW_USEDEFAULT, CW_USEDEFAULT, wr.right - wr.left, wr.bottom - wr.top,
        NULL, NULL, hInstance, NULL
    );

    if (!g_hwnd) {
        printf("Erro ao criar janela Win32.\n");
        return;
    }

    g_ctx.mouse_x = -1;
    g_ctx.mouse_y = -1;
    g_ctx.mouse_active = 0;
    g_ctx.mouse_tracking = 0;
    g_ctx.mouse_clicked = 0;

    HDC hdcWin = GetDC(g_hwnd);

    g_ctx.font_loaded = AddFontResourceExA("assets/fonts/pokemon_pixel.ttf", FR_PRIVATE, 0);
    const char* font_face = (g_ctx.font_loaded > 0) ? "Press Start 2P" : "Segoe UI";

    g_ctx.font_title = CreateFontA(18, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, 
                                  OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, font_face);
    g_ctx.font_dialog = CreateFontA(16, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, 
                                   OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, font_face);
    g_ctx.font_move_name = CreateFontA(15, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, 
                                      OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, font_face);
    g_ctx.font_pokemon_name = CreateFontA(16, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, 
                                         OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, font_face);
    g_ctx.font_info = CreateFontA(13, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, 
                                 OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, font_face);
    g_ctx.font_small_pixel = CreateFontA(11, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, 
                                        OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, NONANTIALIASED_QUALITY, DEFAULT_PITCH, font_face);
    g_ctx.font_tiny_pixel = CreateFontA(9, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, 
                                       OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, NONANTIALIASED_QUALITY, DEFAULT_PITCH, font_face);

    const char* bg_path = "assets/backgrounds/forest.jpg";
    switch (initial_bg) {
        case BG_LAKE:     bg_path = "assets/backgrounds/lake.jpg"; break;
        case BG_FOREST:   bg_path = "assets/backgrounds/forest.jpg"; break;
        case BG_MOUNTAIN: bg_path = "assets/backgrounds/mountain.jpg"; break;
        case BG_CAVE:     bg_path = "assets/backgrounds/cave.jpg"; break;
        case BG_GYM:      bg_path = "assets/backgrounds/gym.jpg"; break;
        case BG_FIELD:
        default:          bg_path = "assets/backgrounds/field.png"; break;
    }

    g_ctx.bg_bitmap = load_png_to_hbitmap(hdcWin, bg_path, &g_ctx.bg_w, &g_ctx.bg_h);

    char path_buf[128];
    snprintf(path_buf, sizeof(path_buf), "assets/sprites/back_%d.png", g_ctx.player.sprite_id > 0 ? g_ctx.player.sprite_id : 1);
    g_ctx.player_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.player_sprite_w, &g_ctx.player_sprite_h);

    snprintf(path_buf, sizeof(path_buf), "assets/sprites/front_%d.png", g_ctx.enemy.sprite_id > 0 ? g_ctx.enemy.sprite_id : 1);
    g_ctx.enemy_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.enemy_sprite_w, &g_ctx.enemy_sprite_h);

    for (int id = 1; id <= 11; id++) {
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/icon_%d.png", id);
        g_ctx.icon_sprites[id] = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.icon_w[id], &g_ctx.icon_h[id]);
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/front_%d.png", id);
        g_ctx.front_sprites[id] = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.front_w[id], &g_ctx.front_h[id]);
    }

    const char* map_files[MAP_COUNT] = {
        "assets/maps/cenario_vila.png",
        "assets/maps/cenario_casa.png",
        "assets/maps/cenario_laboratorio.png",
        "assets/maps/cenario_bosque.png",
        "assets/maps/cenario_cidade.png",
        "assets/maps/cenario_ginasio.png",
        "assets/maps/cenario_quarto.png",
        "assets/maps/cenario_caverna.png",
        "assets/maps/cenario_lolocenter.png",
        "assets/maps/cenario_lolostore.png"
    };
    for (int m = 0; m < MAP_COUNT; m++) {
        g_ctx.map_bitmaps[m] = load_png_to_hbitmap(hdcWin, map_files[m], &g_ctx.map_w[m], &g_ctx.map_h[m]);
    }

    const char* genders[2] = { "m", "f" };
#if USE_UPDATED_PLAYER_SPRITES
    static const char* const updated_idle_paths[2][4] = {
        { // GENDER_MALE (0)
            "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_2.png",
            "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_0.png",
            "assets/sprites/sprites atualizados/left_m/player_m_left_2.png",
            "assets/sprites/sprites atualizados/right_m/player_m_right_2.png"
        },
        { // GENDER_FEMALE (1)
            "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_2.png",
            "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_0.png",
            "assets/sprites/sprites atualizados/left_fem/player_f_left_5.png",
            "assets/sprites/sprites atualizados/right_fem/player_f_right_5.png"
        }
    };
    static const char* const updated_walk_paths[2][4][PLAYER_WALK_FRAMES] = {
        { // GENDER_MALE (0)
            { // DIR_DOWN (0)
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_2.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_2.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_2.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_2.png"
            },
            { // DIR_UP (1)
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_2.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_2.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_up_0.png"
            },
            { // DIR_LEFT (2)
                "assets/sprites/sprites atualizados/left_m/player_m_left_1.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_1.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_2.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_2.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_3.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_3.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_2.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_2.png"
            },
            { // DIR_RIGHT (3)
                "assets/sprites/sprites atualizados/right_m/player_m_right_1.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_1.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_2.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_2.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_3.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_3.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_2.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_2.png"
            }
        },
        { // GENDER_FEMALE (1)
            { // DIR_DOWN (0)
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_2.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_2.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_2.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_2.png"
            },
            { // DIR_UP (1)
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_2.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_2.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_up_0.png"
            },
            { // DIR_LEFT (2)
                "assets/sprites/sprites atualizados/left_fem/player_f_left_1.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_1.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_5.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_5.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_3.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_3.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_5.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_5.png"
            },
            { // DIR_RIGHT (3)
                "assets/sprites/sprites atualizados/right_fem/player_f_right_1.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_1.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_5.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_5.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_3.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_3.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_5.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_5.png"
            }
        }
    };
    static const char* const updated_run_paths[2][4][PLAYER_RUN_FRAMES] = {
        { // GENDER_MALE (0)
            { // DIR_DOWN (0)
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_3.png"
            },
            { // DIR_UP (1)
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_run_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_run_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_run_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_run_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_run_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_run_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_run_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_run_up_1.png"
            },
            { // DIR_LEFT (2)
                "assets/sprites/sprites atualizados/left_m/player_m_left_4.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_4.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_run_pass_a.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_run_pass_a.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_6.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_6.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_run_pass_b.png",
                "assets/sprites/sprites atualizados/left_m/player_m_left_run_pass_b.png"
            },
            { // DIR_RIGHT (3)
                "assets/sprites/sprites atualizados/right_m/player_m_right_4.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_4.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_run_pass_a.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_run_pass_a.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_6.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_6.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_run_pass_b.png",
                "assets/sprites/sprites atualizados/right_m/player_m_right_run_pass_b.png"
            }
        },
        { // GENDER_FEMALE (1)
            { // DIR_DOWN (0)
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_3.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_down_3.png"
            },
            { // DIR_UP (1)
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_run_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_run_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_run_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_run_up_0.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_run_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_run_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_run_up_1.png",
                "assets/sprites/sprites atualizados/frente_tras_fem/player_f_run_up_1.png"
            },
            { // DIR_LEFT (2)
                "assets/sprites/sprites atualizados/left_fem/player_f_left_4.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_4.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_run_pass_a.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_run_pass_a.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_6.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_6.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_run_pass_b.png",
                "assets/sprites/sprites atualizados/left_fem/player_f_left_run_pass_b.png"
            },
            { // DIR_RIGHT (3)
                "assets/sprites/sprites atualizados/right_fem/player_f_right_4.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_4.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_run_pass_a.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_run_pass_a.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_6.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_6.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_run_pass_b.png",
                "assets/sprites/sprites atualizados/right_fem/player_f_right_run_pass_b.png"
            }
        }
    };
    for (int g = 0; g < 2; g++) {
        for (int d = 0; d < 4; d++) {
            g_ctx.player_idle_sprites[g][d] = load_png_to_hbitmap(hdcWin, updated_idle_paths[g][d],
                &g_ctx.player_idle_w[g][d], &g_ctx.player_idle_h[g][d]);
            for (int f = 0; f < PLAYER_WALK_FRAMES; f++) {
                g_ctx.player_walk_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, updated_walk_paths[g][d][f],
                    &g_ctx.player_walk_w[g][d][f], &g_ctx.player_walk_h[g][d][f]);
            }
            for (int f = 0; f < PLAYER_RUN_FRAMES; f++) {
                g_ctx.player_run_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, updated_run_paths[g][d][f],
                    &g_ctx.player_run_w[g][d][f], &g_ctx.player_run_h[g][d][f]);
            }
        }
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/portrait_%s.png", genders[g]);
        g_ctx.portrait_gender[g] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.portrait_w[g], &g_ctx.portrait_h[g]);
    }
#else
    const char* dir_names[4] = { "down", "up", "left", "right" };
    for (int g = 0; g < 2; g++) {
        for (int d = 0; d < 4; d++) {
            snprintf(path_buf, sizeof(path_buf), "assets/sprites/player_%s_idle_%s.png", genders[g], dir_names[d]);
            g_ctx.player_idle_sprites[g][d] = load_png_to_hbitmap(hdcWin, path_buf,
                &g_ctx.player_idle_w[g][d], &g_ctx.player_idle_h[g][d]);
            for (int f = 0; f < PLAYER_WALK_FRAMES; f++) {
                snprintf(path_buf, sizeof(path_buf), "assets/sprites/player_%s_walk_%s_%d.png", genders[g], dir_names[d], f);
                g_ctx.player_walk_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, path_buf,
                    &g_ctx.player_walk_w[g][d][f], &g_ctx.player_walk_h[g][d][f]);
            }
            for (int f = 0; f < PLAYER_RUN_FRAMES; f++) {
                snprintf(path_buf, sizeof(path_buf), "assets/sprites/player_%s_run_%s_%d.png", genders[g], dir_names[d], f);
                g_ctx.player_run_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, path_buf,
                    &g_ctx.player_run_w[g][d][f], &g_ctx.player_run_h[g][d][f]);
                if (!g_ctx.player_run_sprites[g][d][f]) {
                    int legacy_rf = (f < 4) ? 1 : 2;
                    snprintf(path_buf, sizeof(path_buf), "assets/sprites/player_%s_run_%s_%d.png", genders[g], dir_names[d], legacy_rf);
                    g_ctx.player_run_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, path_buf,
                        &g_ctx.player_run_w[g][d][f], &g_ctx.player_run_h[g][d][f]);
                }
            }
        }
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/portrait_%s.png", genders[g]);
        g_ctx.portrait_gender[g] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.portrait_w[g], &g_ctx.portrait_h[g]);
    }
#endif

    g_ctx.ui_bar_bitmap = load_png_to_hbitmap(hdcWin, "assets/ui_bottom_bar.png", &g_ctx.ui_bar_w, &g_ctx.ui_bar_h);

    load_effect_anim(hdcWin, &g_ctx.fx_fire, "fire", 6);
    load_effect_anim(hdcWin, &g_ctx.fx_water, "water", 6);
    load_effect_anim(hdcWin, &g_ctx.fx_grass, "grass", 7);
    load_effect_anim(hdcWin, &g_ctx.fx_electric, "electric", 7);
    load_effect_anim(hdcWin, &g_ctx.fx_physical, "physical", 4);
    load_effect_anim(hdcWin, &g_ctx.fx_brasa, "brasa", 6);
    load_effect_anim(hdcWin, &g_ctx.fx_brasa_rev, "brasa_rev", 6);
    load_effect_anim(hdcWin, &g_ctx.fx_churrascada, "churrascada", 7);
    load_effect_anim(hdcWin, &g_ctx.fx_churrascada_rev, "churrascada_rev", 7);

    for (int i = 0; i < 5; i++) {
        snprintf(path_buf, sizeof(path_buf), "assets/effects/capture_%d.png", i);
        g_ctx.capture_sprites[i] = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.capture_w[i], &g_ctx.capture_h[i]);
    }

    // Carrega Sprites e Objetos do Bosque Selvagem
    g_ctx.bosque_tree_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/bosque/tree_standard.png", &g_ctx.bosque_tree_w, &g_ctx.bosque_tree_h);
    g_ctx.bosque_border_trees_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/bosque/border_trees_overlay.png", &g_ctx.bosque_border_trees_w, &g_ctx.bosque_border_trees_h);
    g_ctx.bosque_rock_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/bosque/rock.png", &g_ctx.bosque_rock_w, &g_ctx.bosque_rock_h);
    g_ctx.bosque_water_rock_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/bosque/water_rock.png", &g_ctx.bosque_water_rock_w, &g_ctx.bosque_water_rock_h);
    g_ctx.bosque_log_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/bosque/log.png", &g_ctx.bosque_log_w, &g_ctx.bosque_log_h);
    g_ctx.bosque_fence_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/bosque/fence.png", &g_ctx.bosque_fence_w, &g_ctx.bosque_fence_h);
    g_ctx.bosque_pier_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/bosque/pier.png", &g_ctx.bosque_pier_w, &g_ctx.bosque_pier_h);

    for (int p = 0; p < 4; p++) {
        for (int f = 0; f < 4; f++) {
            snprintf(path_buf, sizeof(path_buf), "assets/sprites/bosque/tall_grass_patch%d_%d.png", p + 1, f);
            g_ctx.bosque_grass_patch_hbm[p][f] = load_png_to_hbitmap(hdcWin, path_buf,
                &g_ctx.bosque_grass_patch_w[p], &g_ctx.bosque_grass_patch_h[p]);
        }
    }

    for (int f = 0; f < 4; f++) {
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/bosque/tall_grass_fg_%d.png", f);
        g_ctx.bosque_grass_fg_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.bosque_grass_fg_w, &g_ctx.bosque_grass_fg_h);
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/bosque/tall_grass_stepped_%d.png", f);
        g_ctx.bosque_grass_stepped_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.bosque_grass_stepped_w, &g_ctx.bosque_grass_stepped_h);
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/bosque/grass_rustle_%d.png", f);
        g_ctx.bosque_grass_rustle_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.bosque_grass_rustle_w, &g_ctx.bosque_grass_rustle_h);
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/bosque/wind_leaf_%d.png", f);
        g_ctx.bosque_wind_leaf_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.bosque_wind_leaf_w, &g_ctx.bosque_wind_leaf_h);
    }

    for (int f = 0; f < 4; f++) {
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/bosque/water_lake1_%d.png", f);
        g_ctx.bosque_water_lake1_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.bosque_water_lake1_w, &g_ctx.bosque_water_lake1_h);
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/bosque/water_lake2_%d.png", f);
        g_ctx.bosque_water_lake2_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.bosque_water_lake2_w, &g_ctx.bosque_water_lake2_h);
    }

    // Carrega Sprites e Objetos da Vila Inicial (MAP_VILA)
    g_ctx.vila_house_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/vila/house.png", &g_ctx.vila_house_w, &g_ctx.vila_house_h);
    g_ctx.vila_lab_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/vila/lab.png", &g_ctx.vila_lab_w, &g_ctx.vila_lab_h);
    g_ctx.vila_pier_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/vila/pier.png", &g_ctx.vila_pier_w, &g_ctx.vila_pier_h);
    g_ctx.vila_border_trees_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/vila/border_trees_overlay.png", &g_ctx.vila_border_trees_w, &g_ctx.vila_border_trees_h);

    for (int f = 0; f < 4; f++) {
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/vila/water_lake_%d.png", f);
        g_ctx.vila_water_lake_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.vila_water_lake_w[f], &g_ctx.vila_water_lake_h[f]);
    }
    for (int f = 0; f < VILA_DOOR_FRAMES; f++) {
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/vila/house_door_%d.png", f);
        g_ctx.vila_house_door_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.vila_house_door_w[f], &g_ctx.vila_house_door_h[f]);

        snprintf(path_buf, sizeof(path_buf), "assets/sprites/vila/lab_door_%d.png", f);
        g_ctx.vila_lab_door_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.vila_lab_door_w[f], &g_ctx.vila_lab_door_h[f]);
    }

    // Carrega Sprites do Novo Laboratorio do Prof. Carvalho e Fundos de Escolha
    g_ctx.lab_prof_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/lab/prof_carvalho.png",
        &g_ctx.lab_prof_w, &g_ctx.lab_prof_h);
    g_ctx.lab_prof_portrait_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/lab/prof_portrait.png",
        &g_ctx.lab_prof_portrait_w, &g_ctx.lab_prof_portrait_h);
    g_ctx.lab_tree_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/lab/potted_tree.png",
        &g_ctx.lab_tree_w, &g_ctx.lab_tree_h);

    const char* cap_empty_files[3] = {
        "assets/sprites/lab/capsule_empty_planta.png",
        "assets/sprites/lab/capsule_empty_fogo.png",
        "assets/sprites/lab/capsule_empty_agua.png"
    };
    const char* starter_bg_files[3] = {
        "assets/ui/starter_bg_planta.png",
        "assets/ui/starter_bg_fogo.png",
        "assets/ui/starter_bg_agua.png"
    };
    for (int i = 0; i < 3; i++) {
        g_ctx.lab_capsule_empty_hbm[i] = load_png_to_hbitmap(hdcWin, cap_empty_files[i],
            &g_ctx.lab_capsule_empty_w[i], &g_ctx.lab_capsule_empty_h[i]);
        g_ctx.starter_bg_hbm[i] = load_png_to_hbitmap(hdcWin, starter_bg_files[i],
            &g_ctx.starter_bg_w[i], &g_ctx.starter_bg_h[i]);
    }

    // Carrega Sprites da Casa (Sala, Quarto), Mae, Portal Secreto e Giralolo Overworld
    g_ctx.casa_mae_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/casa/mae.png",
        &g_ctx.casa_mae_w, &g_ctx.casa_mae_h);
    g_ctx.casa_mae_portrait_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/casa/mae_portrait.png",
        &g_ctx.casa_mae_portrait_w, &g_ctx.casa_mae_portrait_h);
    g_ctx.casa_tree_large_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/casa/casa_tree_large.png",
        &g_ctx.casa_tree_large_w, &g_ctx.casa_tree_large_h);
    g_ctx.casa_floor_lamp_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/casa/casa_floor_lamp.png",
        &g_ctx.casa_floor_lamp_w, &g_ctx.casa_floor_lamp_h);
    g_ctx.quarto_wardrobe_portal_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/casa/wardrobe_portal.png",
        &g_ctx.quarto_wardrobe_portal_w, &g_ctx.quarto_wardrobe_portal_h);
    g_ctx.caverna_giralolo_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/casa/giralolo_overworld.png",
        &g_ctx.caverna_giralolo_w, &g_ctx.caverna_giralolo_h);
    g_ctx.cave_wardrobe_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/casa/cave_wardrobe.png",
        &g_ctx.cave_wardrobe_w, &g_ctx.cave_wardrobe_h);

    // Carrega Portas Animadas (Lolo Store e Lolo Center) e Fonte Central Animada (8 frames) da Cidade
    for (int f = 0; f < VILA_DOOR_FRAMES; f++) {
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/cidade/store_door_%d.png", f);
        g_ctx.cidade_store_door_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.cidade_store_door_w[f], &g_ctx.cidade_store_door_h[f]);
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/cidade/center_door_%d.png", f);
        g_ctx.cidade_center_door_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.cidade_center_door_w[f], &g_ctx.cidade_center_door_h[f]);
    }
    for (int f = 0; f < CIDADE_FOUNTAIN_FRAMES; f++) {
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/cidade/fountain_%d.png", f);
        g_ctx.cidade_fountain_hbm[f] = load_png_to_hbitmap(hdcWin, path_buf,
            &g_ctx.cidade_fountain_w[f], &g_ctx.cidade_fountain_h[f]);
    }

    // Carrega NPCs do Ginasio de Terra (Lider + Discipulos + retratos)
    g_ctx.gym_leader_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/cidade/gym_leader.png",
        &g_ctx.gym_leader_w, &g_ctx.gym_leader_h);
    g_ctx.gym_disciple_east_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/cidade/gym_disciple_east.png",
        &g_ctx.gym_disciple_east_w, &g_ctx.gym_disciple_east_h);
    g_ctx.gym_disciple_west_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/cidade/gym_disciple_west.png",
        &g_ctx.gym_disciple_west_w, &g_ctx.gym_disciple_west_h);
    g_ctx.gym_leader_portrait_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/cidade/gym_leader_portrait.png",
        &g_ctx.gym_leader_portrait_w, &g_ctx.gym_leader_portrait_h);
    g_ctx.gym_disciple_portrait_hbm = load_png_to_hbitmap(hdcWin, "assets/sprites/cidade/gym_disciple_portrait.png",
        &g_ctx.gym_disciple_portrait_w, &g_ctx.gym_disciple_portrait_h);

    // Nova capa oficial da Tela de Título (800x600)
    g_ctx.title_cover_hbm = load_png_to_hbitmap(hdcWin, "assets/ui/title_cover.png",
        &g_ctx.title_cover_w, &g_ctx.title_cover_h);

    // Inicializa motor de áudio nativo (waveOut polifônico baixa latência + BGM via MCI)
    audio_engine_init();

    ReleaseDC(g_hwnd, hdcWin);
}

static void run_main_window_loop(void) {
    if (!g_hwnd) return;

    HDC hdcWin = GetDC(g_hwnd);
    ShowWindow(g_hwnd, SW_SHOW);
    UpdateWindow(g_hwnd);

    HDC hdcMem = CreateCompatibleDC(hdcWin);
    HBITMAP hbmMem = CreateCompatibleBitmap(hdcWin, WINDOW_WIDTH, WINDOW_HEIGHT);
    HGDIOBJ oldBmp = SelectObject(hdcMem, hbmMem);

    MSG msg = {0};
    int running = 1;

    while (running) {
        while (PeekMessage(&msg, NULL, 0, 0, PM_REMOVE)) {
            if (msg.message == WM_QUIT) {
                running = 0;
                break;
            }
            TranslateMessage(&msg);
            DispatchMessage(&msg);
        }

        g_ctx.frame_count++;
        update_bgm_for_current_mode();

        if (g_ctx.app_mode == APP_MODE_BATTLE) {
            if (g_ctx.capture_active) {
                update_capture_animation();
            }

            if (g_ctx.anim_active) {
                g_ctx.anim_tick++;
                int frame_delay = (g_ctx.anim_effect == FX_CHURRASCADA) ? 3 : 4;
                if (g_ctx.anim_tick >= frame_delay) {
                    g_ctx.anim_tick = 0;
                    g_ctx.anim_frame++;

                    if (g_ctx.anim_effect == FX_CHURRASCADA) {
                        // Durante a torrente contínua (frames 3 a 10), o alvo treme sob o fogo contínuo
                        if (g_ctx.anim_frame >= 3 && g_ctx.anim_frame <= 10) {
                            g_ctx.shake_target = g_ctx.anim_target;
                            g_ctx.shake_timer = 6;
                        }
                    } else {
                        if (g_ctx.anim_frame == 3) {
                            g_ctx.shake_target = g_ctx.anim_target;
                            g_ctx.shake_timer = 15;
                        }
                    }

                    if (g_ctx.anim_frame >= g_ctx.anim_total_frames) {
                        g_ctx.anim_active = 0;
                        advance_message();
                    }
                }
            }

            if (g_ctx.player_display_hp > (float)g_ctx.player.current_hp) {
                g_ctx.player_display_hp -= 0.5f;
                if (g_ctx.player_display_hp < (float)g_ctx.player.current_hp) {
                    g_ctx.player_display_hp = (float)g_ctx.player.current_hp;
                }
            } else if (g_ctx.player_display_hp < (float)g_ctx.player.current_hp) {
                g_ctx.player_display_hp += 0.5f;
                if (g_ctx.player_display_hp > (float)g_ctx.player.current_hp) {
                    g_ctx.player_display_hp = (float)g_ctx.player.current_hp;
                }
            }

            if (g_ctx.enemy_display_hp > (float)g_ctx.enemy.current_hp) {
                g_ctx.enemy_display_hp -= 0.5f;
                if (g_ctx.enemy_display_hp < (float)g_ctx.enemy.current_hp) {
                    g_ctx.enemy_display_hp = (float)g_ctx.enemy.current_hp;
                }
            }

            if (g_ctx.shake_timer > 0) {
                g_ctx.shake_timer--;
            }

            // Controle da contagem automática pós-batalha e disparo da transição
            if (g_ctx.state == GUI_STATE_BATTLE_OVER) {
                if (!g_ctx.map_transition_active) {
                    g_ctx.battle_over_timer++;
                    if (g_ctx.battle_over_timer >= 45) {
                        g_ctx.map_transition_active = 1;
                        g_ctx.map_transition_frame = 0;
                        g_ctx.map_transition_dir = 1;
                    }
                } else if (g_ctx.map_transition_dir == 1) {
                    g_ctx.map_transition_frame++;
                    if (g_ctx.map_transition_frame >= 20) {
                        finish_battle_and_exit();
                        if (g_ctx.app_mode == APP_MODE_OVERWORLD) {
                            g_ctx.map_transition_dir = -1;
                            g_ctx.map_transition_frame = 20;
                        }
                    }
                }
            } else if (g_ctx.map_transition_active && g_ctx.map_transition_dir == -1) {
                // Transição de entrada na batalha: abrindo persianas sobre o combate (preto -> batalha)
                g_ctx.map_transition_frame--;
                if (g_ctx.map_transition_frame <= 0) {
                    g_ctx.map_transition_active = 0;
                    g_ctx.map_transition_frame = 0;
                }
            }

            render_scene(hdcMem);
            if (g_ctx.map_transition_active) {
                float p = (float)g_ctx.map_transition_frame / 20.0f;
                render_shutter_transition(hdcMem, p);
            }
        } else if (g_ctx.app_mode == APP_MODE_TITLE) {
            render_title_screen(hdcMem);
        } else if (g_ctx.app_mode == APP_MODE_CHARACTER_SELECT) {
            render_character_select(hdcMem);
        } else if (g_ctx.app_mode == APP_MODE_STARTER_SELECT) {
            render_starter_select(hdcMem);
        } else if (g_ctx.app_mode == APP_MODE_OVERWORLD) {
            update_overworld_movement();
            if (g_ctx.map_transition_active) {
                if (g_ctx.map_transition_dir == -1) {
                    // Retorno da batalha: abrindo persianas sobre o mapa (preto -> mapa)
                    g_ctx.map_transition_frame--;
                    if (g_ctx.map_transition_frame <= 0) {
                        g_ctx.map_transition_active = 0;
                        g_ctx.map_transition_frame = 0;
                    }
                } else if (g_ctx.map_transition_dir == 1 && g_ctx.battle_transition_pending) {
                    // Entrada na batalha: fechando persianas sobre o mapa (mapa -> preto)
                    g_ctx.map_transition_frame++;
                    if (g_ctx.map_transition_frame >= 20) {
                        execute_start_overworld_battle(
                            g_ctx.pending_enemy1,
                            g_ctx.pending_has_enemy2 ? &g_ctx.pending_enemy2 : NULL,
                            g_ctx.pending_bg,
                            g_ctx.pending_is_wild,
                            g_ctx.pending_battle_tag
                        );
                        g_ctx.battle_transition_pending = 0;
                        g_ctx.map_transition_active = 1;
                        g_ctx.map_transition_dir = -1;
                        g_ctx.map_transition_frame = 20;
                    }
                }
            }

            render_overworld_scene(hdcMem);
            if (g_ctx.map_transition_active) {
                float p = (float)g_ctx.map_transition_frame / 20.0f;
                render_shutter_transition(hdcMem, p);
            }
        }

        BitBlt(hdcWin, 0, 0, WINDOW_WIDTH, WINDOW_HEIGHT, hdcMem, 0, 0, SRCCOPY);

        g_ctx.mouse_clicked = 0;

        Sleep(16); // ~60 FPS
    }

    SelectObject(hdcMem, oldBmp);
    DeleteObject(hbmMem);
    DeleteDC(hdcMem);
    ReleaseDC(g_hwnd, hdcWin);

    if (g_ctx.bg_bitmap) DeleteObject(g_ctx.bg_bitmap);
    if (g_ctx.player_sprite) DeleteObject(g_ctx.player_sprite);
    if (g_ctx.enemy_sprite) DeleteObject(g_ctx.enemy_sprite);
    for (int id = 1; id <= 11; id++) {
        if (g_ctx.icon_sprites[id]) DeleteObject(g_ctx.icon_sprites[id]);
        if (g_ctx.front_sprites[id]) DeleteObject(g_ctx.front_sprites[id]);
    }
    for (int m = 0; m < MAP_COUNT; m++) {
        if (g_ctx.map_bitmaps[m]) DeleteObject(g_ctx.map_bitmaps[m]);
    }
    for (int g = 0; g < 2; g++) {
        for (int d = 0; d < 4; d++) {
            if (g_ctx.player_idle_sprites[g][d]) DeleteObject(g_ctx.player_idle_sprites[g][d]);
            for (int f = 0; f < PLAYER_WALK_FRAMES; f++) {
                if (g_ctx.player_walk_sprites[g][d][f]) DeleteObject(g_ctx.player_walk_sprites[g][d][f]);
            }
            for (int f = 0; f < PLAYER_RUN_FRAMES; f++) {
                if (g_ctx.player_run_sprites[g][d][f]) DeleteObject(g_ctx.player_run_sprites[g][d][f]);
            }
        }
        if (g_ctx.portrait_gender[g]) DeleteObject(g_ctx.portrait_gender[g]);
    }
    if (g_ctx.ui_bar_bitmap) DeleteObject(g_ctx.ui_bar_bitmap);

    free_effect_anim(&g_ctx.fx_fire);
    free_effect_anim(&g_ctx.fx_water);
    free_effect_anim(&g_ctx.fx_grass);
    free_effect_anim(&g_ctx.fx_electric);
    free_effect_anim(&g_ctx.fx_physical);
    free_effect_anim(&g_ctx.fx_brasa);
    free_effect_anim(&g_ctx.fx_brasa_rev);
    free_effect_anim(&g_ctx.fx_churrascada);
    free_effect_anim(&g_ctx.fx_churrascada_rev);

    for (int i = 0; i < 5; i++) {
        if (g_ctx.capture_sprites[i]) DeleteObject(g_ctx.capture_sprites[i]);
    }

    if (g_ctx.bosque_tree_hbm)         DeleteObject(g_ctx.bosque_tree_hbm);
    if (g_ctx.bosque_border_trees_hbm) DeleteObject(g_ctx.bosque_border_trees_hbm);
    if (g_ctx.bosque_rock_hbm)         DeleteObject(g_ctx.bosque_rock_hbm);
    if (g_ctx.bosque_water_rock_hbm)   DeleteObject(g_ctx.bosque_water_rock_hbm);
    if (g_ctx.bosque_log_hbm)          DeleteObject(g_ctx.bosque_log_hbm);
    if (g_ctx.bosque_fence_hbm)        DeleteObject(g_ctx.bosque_fence_hbm);
    if (g_ctx.bosque_pier_hbm)         DeleteObject(g_ctx.bosque_pier_hbm);

    for (int p = 0; p < 4; p++) {
        for (int f = 0; f < 4; f++) {
            if (g_ctx.bosque_grass_patch_hbm[p][f]) DeleteObject(g_ctx.bosque_grass_patch_hbm[p][f]);
        }
    }
    for (int f = 0; f < 4; f++) {
        if (g_ctx.bosque_grass_fg_hbm[f])      DeleteObject(g_ctx.bosque_grass_fg_hbm[f]);
        if (g_ctx.bosque_grass_stepped_hbm[f]) DeleteObject(g_ctx.bosque_grass_stepped_hbm[f]);
        if (g_ctx.bosque_grass_rustle_hbm[f])  DeleteObject(g_ctx.bosque_grass_rustle_hbm[f]);
        if (g_ctx.bosque_wind_leaf_hbm[f])     DeleteObject(g_ctx.bosque_wind_leaf_hbm[f]);
        if (g_ctx.bosque_water_lake1_hbm[f])   DeleteObject(g_ctx.bosque_water_lake1_hbm[f]);
        if (g_ctx.bosque_water_lake2_hbm[f])   DeleteObject(g_ctx.bosque_water_lake2_hbm[f]);
    }

    if (g_ctx.vila_house_hbm)        DeleteObject(g_ctx.vila_house_hbm);
    if (g_ctx.vila_lab_hbm)          DeleteObject(g_ctx.vila_lab_hbm);
    if (g_ctx.vila_pier_hbm)         DeleteObject(g_ctx.vila_pier_hbm);
    if (g_ctx.vila_border_trees_hbm) DeleteObject(g_ctx.vila_border_trees_hbm);

    for (int f = 0; f < 4; f++) {
        if (g_ctx.vila_water_lake_hbm[f]) DeleteObject(g_ctx.vila_water_lake_hbm[f]);
    }
    for (int f = 0; f < VILA_DOOR_FRAMES; f++) {
        if (g_ctx.vila_house_door_hbm[f]) DeleteObject(g_ctx.vila_house_door_hbm[f]);
        if (g_ctx.vila_lab_door_hbm[f])   DeleteObject(g_ctx.vila_lab_door_hbm[f]);
    }

    if (g_ctx.lab_prof_hbm)          DeleteObject(g_ctx.lab_prof_hbm);
    if (g_ctx.lab_prof_portrait_hbm) DeleteObject(g_ctx.lab_prof_portrait_hbm);
    if (g_ctx.lab_tree_hbm)          DeleteObject(g_ctx.lab_tree_hbm);
    for (int i = 0; i < 3; i++) {
        if (g_ctx.lab_capsule_empty_hbm[i]) DeleteObject(g_ctx.lab_capsule_empty_hbm[i]);
        if (g_ctx.starter_bg_hbm[i])        DeleteObject(g_ctx.starter_bg_hbm[i]);
    }

    if (g_ctx.casa_mae_hbm)               DeleteObject(g_ctx.casa_mae_hbm);
    if (g_ctx.casa_mae_portrait_hbm)      DeleteObject(g_ctx.casa_mae_portrait_hbm);
    if (g_ctx.casa_tree_large_hbm)        DeleteObject(g_ctx.casa_tree_large_hbm);
    if (g_ctx.casa_floor_lamp_hbm)        DeleteObject(g_ctx.casa_floor_lamp_hbm);
    if (g_ctx.quarto_wardrobe_portal_hbm) DeleteObject(g_ctx.quarto_wardrobe_portal_hbm);
    if (g_ctx.caverna_giralolo_hbm)       DeleteObject(g_ctx.caverna_giralolo_hbm);
    if (g_ctx.cave_wardrobe_hbm)          DeleteObject(g_ctx.cave_wardrobe_hbm);
    for (int f = 0; f < VILA_DOOR_FRAMES; f++) {
        if (g_ctx.cidade_store_door_hbm[f])  DeleteObject(g_ctx.cidade_store_door_hbm[f]);
        if (g_ctx.cidade_center_door_hbm[f]) DeleteObject(g_ctx.cidade_center_door_hbm[f]);
    }
    for (int f = 0; f < CIDADE_FOUNTAIN_FRAMES; f++) {
        if (g_ctx.cidade_fountain_hbm[f])    DeleteObject(g_ctx.cidade_fountain_hbm[f]);
    }
    if (g_ctx.gym_leader_hbm)            DeleteObject(g_ctx.gym_leader_hbm);
    if (g_ctx.gym_disciple_east_hbm)     DeleteObject(g_ctx.gym_disciple_east_hbm);
    if (g_ctx.gym_disciple_west_hbm)     DeleteObject(g_ctx.gym_disciple_west_hbm);
    if (g_ctx.gym_leader_portrait_hbm)   DeleteObject(g_ctx.gym_leader_portrait_hbm);
    if (g_ctx.gym_disciple_portrait_hbm) DeleteObject(g_ctx.gym_disciple_portrait_hbm);

    if (g_ctx.enemy_silhouette_black) DeleteObject(g_ctx.enemy_silhouette_black);
    if (g_ctx.enemy_silhouette_cyan)  DeleteObject(g_ctx.enemy_silhouette_cyan);
    if (g_ctx.enemy_silhouette_red)   DeleteObject(g_ctx.enemy_silhouette_red);

    DeleteObject(g_ctx.font_title);
    DeleteObject(g_ctx.font_dialog);
    DeleteObject(g_ctx.font_move_name);
    DeleteObject(g_ctx.font_pokemon_name);
    DeleteObject(g_ctx.font_info);
    DeleteObject(g_ctx.font_small_pixel);
    DeleteObject(g_ctx.font_tiny_pixel);

    if (g_ctx.title_cover_hbm) DeleteObject(g_ctx.title_cover_hbm);

    if (g_ctx.font_loaded > 0) {
        RemoveFontResourceExA("assets/fonts/pokemon_pixel.ttf", FR_PRIVATE, 0);
    }

    audio_engine_shutdown();
}

void run_gui_game(void) {
    memset(&g_ctx, 0, sizeof(BattleContext));

    init_player_state(&g_ctx.player_state);
    g_ctx.player = g_ctx.player_state.team[0];
    g_ctx.enemy = create_rabito(5);

    g_ctx.app_mode = APP_MODE_TITLE;
    g_ctx.game_started = 0;
    g_ctx.current_map = MAP_VILA;
    g_ctx.player_tx = 15;
    g_ctx.player_ty = 10;
    g_ctx.player_dir = DIR_DOWN;
    g_ctx.player_render_alpha = 255;
    g_ctx.lab_chosen_starter = -1;
    init_default_care_stats();
    sync_player_screen_pos();
    g_ctx.session_start_time = time(NULL);
    g_ctx.total_play_time_seconds = 0;

    init_common_window_and_assets(BG_FOREST);
    run_main_window_loop();
}
