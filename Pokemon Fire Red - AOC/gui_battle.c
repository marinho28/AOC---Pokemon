#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"

#include "gui_battle.h"
#include "types.h"

#define WINDOW_WIDTH  800
#define WINDOW_HEIGHT 600

// Estados da Interface (Design Oficial AOC)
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
    FX_WATER,
    FX_GRASS,
    FX_ELECTRIC,
    FX_PHYSICAL
} EffectType;

#define MAX_FX_FRAMES 8

// Estrutura de Animação de Efeito
typedef struct {
    HBITMAP frames[MAX_FX_FRAMES];
    int frame_w[MAX_FX_FRAMES];
    int frame_h[MAX_FX_FRAMES];
    int num_frames;
} EffectAnim;

// Evento de Mensagem / Ação no combate estritamente sequencial
typedef struct {
    char text[128];
    int shake_target;     // 1: Oponente, 2: Jogador, 0: Nenhum
    int update_hp_target; // 1: Oponente, 2: Jogador, 0: Nenhum
    int new_hp;           // HP resultante aplicado exatamente quando a mensagem se torna ativa
    EffectType effect;    // Efeito visual associado a esta ação
    int effect_target;    // 1: Oponente, 2: Jogador
} BattleMessage;

#define MAX_MESSAGES 16

// Contexto Global da Batalha
typedef struct {
    Pokemon player;
    Pokemon enemy;

    PlayerState player_state;
    int is_wild;          // 1: Selvagem (capturável e fugível), 0: Treinador
    int captured;

    // Valores animados de HP
    float player_display_hp;
    float enemy_display_hp;

    // Animação de impacto (shake / flicker)
    int shake_timer;
    int shake_target;

    // Animações de Golpes
    EffectAnim fx_fire;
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

    // Ícones de inventário/equipe das 10 criaturas (1..10)
    HBITMAP icon_sprites[11];
    int icon_w[11], icon_h[11];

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

    int hovered_move_idx;
    int hovered_bag_idx;
    int hovered_team_idx;

    // Fontes dimensionadas sem cortes
    HFONT font_title;
    HFONT font_dialog;
    HFONT font_move_name;
    HFONT font_pokemon_name;
    HFONT font_info;
    HFONT font_small_pixel;
    HFONT font_tiny_pixel;
    int font_loaded;

    int frame_count;
} BattleContext;

static BattleContext g_ctx;
static HWND g_hwnd = NULL;

const char* get_background_name(BattleBackground bg) {
    switch (bg) {
        case BG_FIELD:    return "Campo Aberto / Bosque";
        case BG_LAKE:     return "Lago Sereno (Vitorias-regias)";
        case BG_FOREST:   return "Bosque Mistico (Gramados)";
        case BG_MOUNTAIN: return "Montanha Alta (Mar de Nuvens)";
        case BG_CAVE:     return "Caverna Subterranea de Cristais";
        case BG_GYM:      return "Ginasio de Terra Oficial";
        default:          return "Arena Padrao";
    }
}

// Retorna o tipo de efeito visual para cada golpe
static EffectType get_move_effect_type(const Move* m) {
    if (!m) return FX_PHYSICAL;
    switch (m->type) {
        case TYPE_FOGO:   return FX_FIRE;
        case TYPE_AGUA:   return FX_WATER;
        case TYPE_PLANTA: return FX_GRASS;
        case TYPE_TERRA:  return FX_PHYSICAL;
        case TYPE_NORMAL:
        default:          return FX_PHYSICAL;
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

static void draw_alpha_bitmap(HDC hdcDest, int destX, int destY, int destW, int destH, 
                              HBITMAP hbmSrc, int srcW, int srcH) {
    if (!hbmSrc) return;

    HDC hdcMem = CreateCompatibleDC(hdcDest);
    HGDIOBJ oldBmp = SelectObject(hdcMem, hbmSrc);

    BLENDFUNCTION bf;
    bf.BlendOp = AC_SRC_OVER;
    bf.BlendFlags = 0;
    bf.SourceConstantAlpha = 255;
    bf.AlphaFormat = AC_SRC_ALPHA;

    AlphaBlend(hdcDest, destX, destY, destW, destH, hdcMem, 0, 0, srcW, srcH, bf);

    SelectObject(hdcMem, oldBmp);
    DeleteDC(hdcMem);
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
    }
}

static void enqueue_message(const char* text, int shake_target, int update_hp_target, int new_hp) {
    enqueue_message_fx(text, shake_target, update_hp_target, new_hp, FX_NONE, 0);
}

// Aplica os efeitos associados à mensagem no momento exato em que ela passa a ser exibida
static void apply_message_effects(const BattleMessage* m) {
    if (!m) return;

    if (m->effect != FX_NONE) {
        g_ctx.anim_active = 1;
        g_ctx.anim_effect = m->effect;
        g_ctx.anim_target = m->effect_target;
        g_ctx.anim_frame = 0;
        g_ctx.anim_tick = 0;

        switch (m->effect) {
            case FX_FIRE:     g_ctx.anim_total_frames = g_ctx.fx_fire.num_frames; break;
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

    g_ctx.current_message_idx++;
    if (g_ctx.current_message_idx >= g_ctx.message_count) {
        g_ctx.message_count = 0;
        g_ctx.current_message_idx = 0;

        if (g_ctx.captured || is_fainted(&g_ctx.enemy) || is_fainted(&g_ctx.player)) {
            g_ctx.state = GUI_STATE_BATTLE_OVER;
        } else {
            g_ctx.state = GUI_STATE_MAIN_MENU;
        }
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
    enqueue_message(msg_buf, 2, 2, new_hp);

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
        enqueue_message(msg_buf, def_target, def_target, *def_sim_hp);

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

// Renderiza mensagem de diálogo na caixa bege inferior
static void draw_dialog_message(HDC hdc, const char* msg) {
    SelectObject(hdc, g_ctx.font_dialog);
    SetBkMode(hdc, TRANSPARENT);

    char line1[64] = {0};
    char line2[64] = {0};

    int len = (int)strlen(msg);
    if (len <= 20) {
        strncpy(line1, msg, sizeof(line1) - 1);
    } else {
        int split = 20;
        while (split > 8 && msg[split] != ' ') split--;
        if (msg[split] != ' ') split = 20;

        strncpy(line1, msg, split);
        line1[split] = '\0';

        const char* rest = msg + split;
        while (*rest == ' ') rest++;
        strncpy(line2, rest, sizeof(line2) - 1);
    }

    SetTextColor(hdc, RGB(200, 200, 190));
    TextOutA(hdc, 56, 477, line1, (int)strlen(line1));
    if (line2[0]) TextOutA(hdc, 56, 511, line2, (int)strlen(line2));

    SetTextColor(hdc, RGB(32, 32, 32));
    TextOutA(hdc, 55, 476, line1, (int)strlen(line1));
    if (line2[0]) TextOutA(hdc, 55, 510, line2, (int)strlen(line2));

    if ((g_ctx.frame_count % 30) < 18) {
        POINT pts[3] = { { 350, 546 }, { 364, 546 }, { 357, 555 } };
        HBRUSH triBrush = CreateSolidBrush(RGB(220, 40, 40));
        SelectObject(hdc, triBrush);
        SelectObject(hdc, GetStockObject(NULL_PEN));
        Polygon(hdc, pts, 3);
        DeleteObject(triBrush);
    }
}

static void draw_hud_button_hover(HDC hdc, int x, int y, int w, int h) {
    HPEN hPen = CreatePen(PS_SOLID, 2, RGB(255, 255, 230));
    SelectObject(hdc, hPen);
    SelectObject(hdc, GetStockObject(NULL_BRUSH));
    RoundRect(hdc, x + 1, y + 1, x + w - 1, y + h - 1, 8, 8);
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

// Renderiza a animação de ataque ativa sobre o alvo
static void render_attack_effect(HDC hdc) {
    if (!g_ctx.anim_active) return;

    EffectAnim* anim = NULL;
    switch (g_ctx.anim_effect) {
        case FX_FIRE:     anim = &g_ctx.fx_fire; break;
        case FX_WATER:    anim = &g_ctx.fx_water; break;
        case FX_GRASS:    anim = &g_ctx.fx_grass; break;
        case FX_ELECTRIC: anim = &g_ctx.fx_electric; break;
        case FX_PHYSICAL: anim = &g_ctx.fx_physical; break;
        default: return;
    }

    if (!anim || g_ctx.anim_frame < 0 || g_ctx.anim_frame >= anim->num_frames) return;

    HBITMAP hbm = anim->frames[g_ctx.anim_frame];
    int fw = anim->frame_w[g_ctx.anim_frame];
    int fh = anim->frame_h[g_ctx.anim_frame];
    if (!hbm || fw <= 0 || fh <= 0) return;

    int target_cx, target_cy;
    if (g_ctx.anim_target == 1) { // Oponente
        int enemy_x = 510, enemy_y = 22;
        if (g_ctx.bg_type == BG_FIELD)       { enemy_x = 444; enemy_y = 63; }
        else if (g_ctx.bg_type == BG_FOREST) { enemy_x = 468; enemy_y = 60; }
        else if (g_ctx.bg_type == BG_GYM)    { enemy_x = 495; enemy_y = 12; }
        target_cx = enemy_x + 90;
        target_cy = enemy_y + 90;
    } else { // Jogador
        int player_x = 130, player_y = 160;
        if (g_ctx.bg_type == BG_FIELD)       { player_x = 158; player_y = 152; }
        else if (g_ctx.bg_type == BG_FOREST) { player_x = 180; player_y = 152; }
        else if (g_ctx.bg_type == BG_GYM)    { player_x = 130; player_y = 150; }
        target_cx = player_x + 105;
        target_cy = player_y + 105;
    }

    float scale = 1.35f;
    int draw_w = (int)(fw * scale);
    int draw_h = (int)(fh * scale);
    int draw_x = target_cx - (draw_w / 2);
    int draw_y = target_cy - (draw_h / 2);

    draw_alpha_bitmap(hdc, draw_x, draw_y, draw_w, draw_h, hbm, fw, fh);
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
    if (enemy_visible && !is_fainted(&g_ctx.enemy)) {
        draw_alpha_bitmap(hdc, enemy_x + enemy_shake_x, enemy_y, enemy_w, enemy_h, 
                          g_ctx.enemy_sprite, g_ctx.enemy_sprite_w, g_ctx.enemy_sprite_h);
    }

    if (player_visible && !is_fainted(&g_ctx.player)) {
        draw_alpha_bitmap(hdc, player_x + player_shake_x, player_y, player_w, player_h, 
                          g_ctx.player_sprite, g_ctx.player_sprite_w, g_ctx.player_sprite_h);
    }

    // 5. Animações de golpe ativas
    render_attack_effect(hdc);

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
    int btn_lutar_x = 414, btn_lutar_y = 444, btn_lutar_w = 170, btn_lutar_h = 54;
    int btn_mochila_x = 598, btn_mochila_y = 444, btn_mochila_w = 170, btn_mochila_h = 54;
    int btn_poke_x = 414, btn_poke_y = 509, btn_poke_w = 170, btn_poke_h = 54;
    int btn_fugir_x = 598, btn_fugir_y = 509, btn_fugir_w = 170, btn_fugir_h = 54;

    // 8. Lógica e Renderização por Estado
    if (g_ctx.state == GUI_STATE_INTRO) {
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
        TextOutA(hdc, 55, 540, "[ Clique para comecar ]", 23);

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

        if (h_lutar)   draw_hud_button_hover(hdc, btn_lutar_x, btn_lutar_y, btn_lutar_w, btn_lutar_h);
        if (h_mochila) draw_hud_button_hover(hdc, btn_mochila_x, btn_mochila_y, btn_mochila_w, btn_mochila_h);
        if (h_poke)    draw_hud_button_hover(hdc, btn_poke_x, btn_poke_y, btn_poke_w, btn_poke_h);
        if (h_fugir)   draw_hud_button_hover(hdc, btn_fugir_x, btn_fugir_y, btn_fugir_w, btn_fugir_h);

        if (g_ctx.mouse_clicked) {
            if (h_lutar) {
                g_ctx.state = GUI_STATE_MOVE_SELECT;
                g_ctx.hovered_move_idx = 0;
            } else if (h_mochila) {
                g_ctx.state = GUI_STATE_BAG_MENU;
                g_ctx.hovered_bag_idx = 0;
            } else if (h_poke) {
                g_ctx.state = GUI_STATE_TEAM_MENU;
                g_ctx.hovered_team_idx = 0;
            } else if (h_fugir) {
                if (g_ctx.is_wild) {
                    enqueue_message("Voce fugiu em seguranca da batalha!", 0, 0, 0);
                    g_ctx.state = GUI_STATE_MESSAGE;
                } else {
                    enqueue_message("Nao e possivel fugir de uma batalha de treinador!", 0, 0, 0);
                    g_ctx.state = GUI_STATE_MESSAGE;
                }
            }
        }
    } else if (g_ctx.state == GUI_STATE_MOVE_SELECT) {
        // Grade 2x2 com os 4 golpes da criatura (golpe1, golpe2, golpe3 e 4º golpe padrão: Esforço com PP Infinito)
        int mv_x[4] = { 40, 204, 40, 204 };
        int mv_y[4] = { 450, 450, 508, 508 };
        int mv_w = 156;
        int mv_h = 50;

        for (int i = 0; i < g_ctx.player.num_moves; i++) {
            Move* m = &g_ctx.player.moves[i];
            int unlocked = is_move_unlocked(m, g_ctx.player.level);
            int usable = can_use_move(m, g_ctx.player.level);

            int hover = (g_ctx.mouse_x >= mv_x[i] && g_ctx.mouse_x <= mv_x[i] + mv_w &&
                         g_ctx.mouse_y >= mv_y[i] && g_ctx.mouse_y <= mv_y[i] + mv_h);

            if (hover && unlocked) {
                g_ctx.hovered_move_idx = i;
            }

            COLORREF btn_bg = !unlocked ? RGB(215, 215, 215) : (hover ? RGB(255, 255, 240) : RGB(244, 244, 236));
            HBRUSH mBg = CreateSolidBrush(btn_bg);
            HPEN mPen = CreatePen(PS_SOLID, 2, !unlocked ? RGB(160, 160, 160) : (hover ? RGB(220, 60, 40) : RGB(140, 140, 130)));
            SelectObject(hdc, mBg); SelectObject(hdc, mPen);
            RoundRect(hdc, mv_x[i], mv_y[i], mv_x[i] + mv_w, mv_y[i] + mv_h, 8, 8);
            DeleteObject(mBg); DeleteObject(mPen);

            SetBkMode(hdc, TRANSPARENT);

            if (!unlocked) {
                SelectObject(hdc, g_ctx.font_small_pixel);
                SetTextColor(hdc, RGB(120, 120, 120));
                TextOutA(hdc, mv_x[i] + 10, mv_y[i] + 10, m->name, (int)strlen(m->name));
                SetTextColor(hdc, RGB(180, 50, 50));
                TextOutA(hdc, mv_x[i] + 10, mv_y[i] + 28, "[BLOQUEADO-LV 7]", 16);
            } else {
                if (hover) {
                    SelectObject(hdc, g_ctx.font_move_name);
                    SetTextColor(hdc, RGB(220, 40, 40));
                    TextOutA(hdc, mv_x[i] + 4, mv_y[i] + 10, ">", 1);
                }

                SelectObject(hdc, g_ctx.font_move_name);
                SetTextColor(hdc, usable ? RGB(32, 32, 32) : RGB(140, 140, 140));
                TextOutA(hdc, mv_x[i] + (hover ? 18 : 10), mv_y[i] + 10, m->name, (int)strlen(m->name));

                char pp_str[24];
                if (m->infinite_pp) {
                    snprintf(pp_str, sizeof(pp_str), "PP INFINITO");
                } else {
                    snprintf(pp_str, sizeof(pp_str), "PP %d/%d", m->current_pp, m->max_pp);
                }

                SelectObject(hdc, g_ctx.font_small_pixel);
                SetTextColor(hdc, m->infinite_pp ? RGB(30, 130, 60) : RGB(90, 95, 105));
                TextOutA(hdc, mv_x[i] + (hover ? 18 : 10), mv_y[i] + 30, pp_str, (int)strlen(pp_str));

                if (hover && g_ctx.mouse_clicked) {
                    if (usable) {
                        process_turn(i);
                    }
                }
            }
        }

        // Painel Direito: Exibição detalhada de Tipo, Poder e Descrição
        int panel_x = 405;
        int panel_y = 435;
        int panel_w = 380;
        int panel_h = 145;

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

            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(255, 230, 80));
            TextOutA(hdc, panel_x + 145, panel_y + 18, info_pp, (int)strlen(info_pp));
            SetTextColor(hdc, RGB(230, 235, 245));
            TextOutA(hdc, panel_x + 250, panel_y + 18, info_pow, (int)strlen(info_pow));

            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(180, 200, 220));
            RECT rDesc = { panel_x + 20, panel_y + 48, panel_x + panel_w - 20, panel_y + 92 };
            DrawTextA(hdc, sel->description, -1, &rDesc, DT_WORDBREAK | DT_LEFT);
        }

        // Botão [ VOLTAR ]
        int back_x = panel_x + 100, back_y = panel_y + 96, back_w = 180, back_h = 38;
        int h_back = (g_ctx.mouse_x >= back_x && g_ctx.mouse_x <= back_x + back_w &&
                      g_ctx.mouse_y >= back_y && g_ctx.mouse_y <= back_y + back_h);

        HBRUSH bBg = CreateSolidBrush(h_back ? RGB(70, 85, 110) : RGB(48, 60, 82));
        HPEN bPen = CreatePen(PS_SOLID, 2, h_back ? RGB(255, 255, 255) : RGB(100, 115, 135));
        SelectObject(hdc, bBg); SelectObject(hdc, bPen);
        RoundRect(hdc, back_x, back_y, back_x + back_w, back_y + back_h, 8, 8);
        DeleteObject(bBg); DeleteObject(bPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rB = { back_x, back_y, back_x + back_w, back_y + back_h };
        DrawTextA(hdc, h_back ? "> VOLTAR" : "VOLTAR", -1, &rB, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (h_back && g_ctx.mouse_clicked) {
            g_ctx.state = GUI_STATE_MAIN_MENU;
        }
    } else if (g_ctx.state == GUI_STATE_BAG_MENU) {
        // Menu de Itens (itens.csv): Pokébola, Poção, Revive
        int itm_y[3] = { 446, 488, 530 };
        int itm_x = 42;
        int itm_w = 340;
        int itm_h = 36;

        for (int i = 0; i < ITEM_TOTAL_TYPES; i++) {
            Item* itm = &g_ctx.player_state.bag[i];
            int hover = (g_ctx.mouse_x >= itm_x && g_ctx.mouse_x <= itm_x + itm_w &&
                         g_ctx.mouse_y >= itm_y[i] && g_ctx.mouse_y <= itm_y[i] + itm_h);

            if (hover) g_ctx.hovered_bag_idx = i;

            COLORREF bg_col = hover ? RGB(255, 255, 240) : RGB(244, 244, 236);
            HBRUSH mBg = CreateSolidBrush(bg_col);
            HPEN mPen = CreatePen(PS_SOLID, 2, hover ? RGB(220, 60, 40) : RGB(140, 140, 130));
            SelectObject(hdc, mBg); SelectObject(hdc, mPen);
            RoundRect(hdc, itm_x, itm_y[i], itm_x + itm_w, itm_y[i] + itm_h, 6, 6);
            DeleteObject(mBg); DeleteObject(mPen);

            SetBkMode(hdc, TRANSPARENT);
            SelectObject(hdc, g_ctx.font_dialog);

            if (hover) {
                SetTextColor(hdc, RGB(220, 40, 40));
                TextOutA(hdc, itm_x + 6, itm_y[i] + 8, ">", 1);
            }

            SetTextColor(hdc, (itm->count > 0) ? RGB(32, 32, 32) : RGB(150, 150, 150));
            TextOutA(hdc, itm_x + 22, itm_y[i] + 8, itm->name, (int)strlen(itm->name));

            char qtd_buf[16];
            snprintf(qtd_buf, sizeof(qtd_buf), "x%d", itm->count);
            TextOutA(hdc, itm_x + itm_w - 55, itm_y[i] + 8, qtd_buf, (int)strlen(qtd_buf));

            if (hover && g_ctx.mouse_clicked) {
                if (i == ITEM_POKEBOLA) {
                    if (!g_ctx.is_wild) {
                        enqueue_message("Nao e possivel capturar a criatura de outro treinador!", 0, 0, 0);
                        g_ctx.state = GUI_STATE_MESSAGE;
                    } else if (itm->count <= 0) {
                        enqueue_message("Voce nao possui mais Pokebolas!", 0, 0, 0);
                        g_ctx.state = GUI_STATE_MESSAGE;
                    } else {
                        itm->count--;
                        enqueue_message("Voce arremessou uma Pokebola!", 0, 0, 0);
                        if (can_capture_wild(&g_ctx.enemy)) {
                            enqueue_message("Gotcha! A criatura foi capturada com sucesso!", 0, 0, 0);
                            if (g_ctx.player_state.team_count < MAX_TEAM) {
                                g_ctx.player_state.team[g_ctx.player_state.team_count++] = g_ctx.enemy;
                            }
                            g_ctx.captured = 1;
                        } else {
                            enqueue_message("Oh nao! A criatura escapou da Pokebola!", 0, 0, 0);
                            process_enemy_turn();
                        }
                        g_ctx.state = GUI_STATE_MESSAGE;
                        if (g_ctx.message_count > 0) apply_message_effects(&g_ctx.messages[0]);
                    }
                } else if (i == ITEM_POCAO) {
                    if (itm->count <= 0) {
                        enqueue_message("Voce nao possui mais Pocoes!", 0, 0, 0);
                        g_ctx.state = GUI_STATE_MESSAGE;
                    } else if (g_ctx.player.current_hp >= g_ctx.player.max_hp) {
                        enqueue_message("O HP do seu Pokemon ja esta cheio!", 0, 0, 0);
                        g_ctx.state = GUI_STATE_MESSAGE;
                    } else {
                        itm->count--;
                        int healed = use_potion(&g_ctx.player);
                        g_ctx.player_display_hp = (float)g_ctx.player.current_hp;
                        char msg_buf[128];
                        snprintf(msg_buf, sizeof(msg_buf), "Usou Pocao! Recuperou %d de HP!", healed);
                        enqueue_message(msg_buf, 0, 0, 0);
                        process_enemy_turn();
                        g_ctx.state = GUI_STATE_MESSAGE;
                        if (g_ctx.message_count > 0) apply_message_effects(&g_ctx.messages[0]);
                    }
                } else if (i == ITEM_REVIVE) {
                    if (itm->count <= 0) {
                        enqueue_message("Voce nao possui Revives!", 0, 0, 0);
                        g_ctx.state = GUI_STATE_MESSAGE;
                    } else {
                        enqueue_message("O Pokemon ativo ja esta acordado!", 0, 0, 0);
                        g_ctx.state = GUI_STATE_MESSAGE;
                    }
                }
            }
        }

        // Painel Direito: Descrição do item e [VOLTAR]
        int panel_x = 405, panel_y = 435, panel_w = 380, panel_h = 145;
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
        int back_x = panel_x + 100, back_y = panel_y + 96, back_w = 180, back_h = 38;
        int h_back = (g_ctx.mouse_x >= back_x && g_ctx.mouse_x <= back_x + back_w &&
                      g_ctx.mouse_y >= back_y && g_ctx.mouse_y <= back_y + back_h);

        HBRUSH bBg = CreateSolidBrush(h_back ? RGB(70, 85, 110) : RGB(48, 60, 82));
        HPEN bPen = CreatePen(PS_SOLID, 2, h_back ? RGB(255, 255, 255) : RGB(100, 115, 135));
        SelectObject(hdc, bBg); SelectObject(hdc, bPen);
        RoundRect(hdc, back_x, back_y, back_x + back_w, back_y + back_h, 8, 8);
        DeleteObject(bBg); DeleteObject(bPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rB = { back_x, back_y, back_x + back_w, back_y + back_h };
        DrawTextA(hdc, h_back ? "> VOLTAR" : "VOLTAR", -1, &rB, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (h_back && g_ctx.mouse_clicked) {
            g_ctx.state = GUI_STATE_MAIN_MENU;
        }
    } else if (g_ctx.state == GUI_STATE_TEAM_MENU) {
        // Exibição da equipe (até 4 criaturas)
        int t_x[4] = { 42, 218, 42, 218 };
        int t_y[4] = { 446, 446, 506, 506 };
        int t_w = 166;
        int t_h = 52;

        for (int i = 0; i < g_ctx.player_state.team_count; i++) {
            Pokemon* tp = &g_ctx.player_state.team[i];
            int is_active = (i == g_ctx.player_state.active_idx);
            int fainted = is_fainted(tp);

            int hover = (g_ctx.mouse_x >= t_x[i] && g_ctx.mouse_x <= t_x[i] + t_w &&
                         g_ctx.mouse_y >= t_y[i] && g_ctx.mouse_y <= t_y[i] + t_h);

            COLORREF bg_col = is_active ? RGB(230, 245, 230) : (hover ? RGB(255, 255, 240) : RGB(244, 244, 236));
            HBRUSH mBg = CreateSolidBrush(bg_col);
            HPEN mPen = CreatePen(PS_SOLID, 2, is_active ? RGB(40, 180, 60) : (hover ? RGB(220, 60, 40) : RGB(140, 140, 130)));
            SelectObject(hdc, mBg); SelectObject(hdc, mPen);
            RoundRect(hdc, t_x[i], t_y[i], t_x[i] + t_w, t_y[i] + t_h, 6, 6);
            DeleteObject(mBg); DeleteObject(mPen);

            int sid = (tp->sprite_id >= 1 && tp->sprite_id <= 10) ? tp->sprite_id : 1;
            if (g_ctx.icon_sprites[sid]) {
                draw_alpha_bitmap(hdc, t_x[i] + 4, t_y[i] + 6, 40, 40,
                                  g_ctx.icon_sprites[sid], g_ctx.icon_w[sid], g_ctx.icon_h[sid]);
            }

            SetBkMode(hdc, TRANSPARENT);
            SelectObject(hdc, g_ctx.font_small_pixel);
            SetTextColor(hdc, RGB(32, 32, 32));
            TextOutA(hdc, t_x[i] + 46, t_y[i] + 6, tp->name, (int)strlen(tp->name));

            char lvl_buf[16];
            snprintf(lvl_buf, sizeof(lvl_buf), "Lv.%d", tp->level);
            SetTextColor(hdc, RGB(100, 100, 100));
            TextOutA(hdc, t_x[i] + t_w - 42, t_y[i] + 6, lvl_buf, (int)strlen(lvl_buf));

            char hp_str[32];
            snprintf(hp_str, sizeof(hp_str), "HP: %d/%d", tp->current_hp, tp->max_hp);
            SetTextColor(hdc, fainted ? RGB(200, 40, 40) : RGB(40, 120, 40));
            TextOutA(hdc, t_x[i] + 46, t_y[i] + 22, hp_str, (int)strlen(hp_str));

            if (is_active) {
                SetTextColor(hdc, RGB(30, 140, 40));
                TextOutA(hdc, t_x[i] + 46, t_y[i] + 36, "[EM CAMPO]", 10);
            } else if (fainted) {
                SetTextColor(hdc, RGB(220, 30, 30));
                TextOutA(hdc, t_x[i] + 46, t_y[i] + 36, "[DESMAIADO]", 11);
            }

            if (hover && g_ctx.mouse_clicked && !is_active && !fainted) {
                switch_player_active_pokemon(i);
            }
        }

        // Painel Direito
        int panel_x = 405, panel_y = 435, panel_w = 380, panel_h = 145;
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
        int back_x = panel_x + 100, back_y = panel_y + 96, back_w = 180, back_h = 38;
        int h_back = (g_ctx.mouse_x >= back_x && g_ctx.mouse_x <= back_x + back_w &&
                      g_ctx.mouse_y >= back_y && g_ctx.mouse_y <= back_y + back_h);

        HBRUSH bBg = CreateSolidBrush(h_back ? RGB(70, 85, 110) : RGB(48, 60, 82));
        HPEN bPen = CreatePen(PS_SOLID, 2, h_back ? RGB(255, 255, 255) : RGB(100, 115, 135));
        SelectObject(hdc, bBg); SelectObject(hdc, bPen);
        RoundRect(hdc, back_x, back_y, back_x + back_w, back_y + back_h, 8, 8);
        DeleteObject(bBg); DeleteObject(bPen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetBkMode(hdc, TRANSPARENT);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rB = { back_x, back_y, back_x + back_w, back_y + back_h };
        DrawTextA(hdc, h_back ? "> VOLTAR" : "VOLTAR", -1, &rB, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (h_back && g_ctx.mouse_clicked) {
            g_ctx.state = GUI_STATE_MAIN_MENU;
        }
    } else if (g_ctx.state == GUI_STATE_MESSAGE) {
        if (g_ctx.current_message_idx < g_ctx.message_count) {
            draw_dialog_message(hdc, g_ctx.messages[g_ctx.current_message_idx].text);
        }

        if (g_ctx.mouse_clicked) {
            advance_message();
        }
    } else if (g_ctx.state == GUI_STATE_BATTLE_OVER) {
        SelectObject(hdc, g_ctx.font_title);
        SetBkMode(hdc, TRANSPARENT);

        if (g_ctx.captured) {
            SetTextColor(hdc, RGB(180, 240, 200));
            TextOutA(hdc, 56, 474, "CAPTURADO!", 10);
            SelectObject(hdc, g_ctx.font_dialog);
            TextOutA(hdc, 56, 506, "Adicionado a sua", 16);
            TextOutA(hdc, 56, 536, "equipe com sucesso!", 19);

            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(20, 150, 80));
            TextOutA(hdc, 55, 473, "CAPTURADO!", 10);
            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(32, 32, 32));
            TextOutA(hdc, 55, 505, "Adicionado a sua", 16);
            TextOutA(hdc, 55, 535, "equipe com sucesso!", 19);
        } else if (is_fainted(&g_ctx.enemy)) {
            SetTextColor(hdc, RGB(180, 220, 180));
            TextOutA(hdc, 56, 474, "VITORIA!", 8);
            SelectObject(hdc, g_ctx.font_dialog);
            TextOutA(hdc, 56, 506, "O oponente", 10);
            TextOutA(hdc, 56, 536, "foi derrotado!", 14);

            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(30, 140, 60));
            TextOutA(hdc, 55, 473, "VITORIA!", 8);
            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(32, 32, 32));
            TextOutA(hdc, 55, 505, "O oponente", 10);
            TextOutA(hdc, 55, 535, "foi derrotado!", 14);
        } else {
            SetTextColor(hdc, RGB(240, 180, 180));
            TextOutA(hdc, 56, 474, "DERROTA!", 8);
            SelectObject(hdc, g_ctx.font_dialog);
            TextOutA(hdc, 56, 506, "Seu time desmaiou,", 18);
            TextOutA(hdc, 56, 536, "indo para a mae!", 16);

            SelectObject(hdc, g_ctx.font_title);
            SetTextColor(hdc, RGB(200, 40, 40));
            TextOutA(hdc, 55, 473, "DERROTA!", 8);
            SelectObject(hdc, g_ctx.font_dialog);
            SetTextColor(hdc, RGB(32, 32, 32));
            TextOutA(hdc, 55, 505, "Seu time desmaiou,", 18);
            TextOutA(hdc, 55, 535, "indo para a mae!", 16);
        }

        int btn_exit_x = 480, btn_exit_y = 480, btn_exit_w = 260, btn_exit_h = 50;
        int h_exit = (g_ctx.mouse_x >= btn_exit_x && g_ctx.mouse_x <= btn_exit_x + btn_exit_w &&
                      g_ctx.mouse_y >= btn_exit_y && g_ctx.mouse_y <= btn_exit_y + btn_exit_h);

        HBRUSH eBg = CreateSolidBrush(h_exit ? RGB(220, 60, 40) : RGB(180, 40, 30));
        HPEN ePen = CreatePen(PS_SOLID, 2, RGB(255, 255, 255));
        SelectObject(hdc, eBg); SelectObject(hdc, ePen);
        RoundRect(hdc, btn_exit_x, btn_exit_y, btn_exit_x + btn_exit_w, btn_exit_y + btn_exit_h, 8, 8);
        DeleteObject(eBg); DeleteObject(ePen);

        SelectObject(hdc, g_ctx.font_dialog);
        SetTextColor(hdc, RGB(255, 255, 255));
        RECT rE = { btn_exit_x, btn_exit_y, btn_exit_x + btn_exit_w, btn_exit_y + btn_exit_h };
        DrawTextA(hdc, h_exit ? "> CONCLUIR" : "CONCLUIR", -1, &rE, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

        if (h_exit && g_ctx.mouse_clicked) {
            DestroyWindow(g_hwnd);
        }
    }
}

static LRESULT CALLBACK WndProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam) {
    switch (msg) {
        case WM_MOUSEMOVE:
            g_ctx.mouse_x = LOWORD(lParam);
            g_ctx.mouse_y = HIWORD(lParam);
            break;

        case WM_LBUTTONDOWN:
            g_ctx.mouse_x = LOWORD(lParam);
            g_ctx.mouse_y = HIWORD(lParam);
            g_ctx.mouse_clicked = 1;
            break;

        case WM_RBUTTONUP:
            if (g_ctx.state == GUI_STATE_MOVE_SELECT || g_ctx.state == GUI_STATE_BAG_MENU || g_ctx.state == GUI_STATE_TEAM_MENU) {
                g_ctx.state = GUI_STATE_MAIN_MENU;
            }
            break;

        case WM_KEYDOWN:
            if (wParam == VK_ESCAPE) {
                if (g_ctx.state == GUI_STATE_MOVE_SELECT || g_ctx.state == GUI_STATE_BAG_MENU || g_ctx.state == GUI_STATE_TEAM_MENU) {
                    g_ctx.state = GUI_STATE_MAIN_MENU;
                }
            } else if (wParam == VK_SPACE || wParam == VK_RETURN) {
                if (g_ctx.state == GUI_STATE_MESSAGE) {
                    advance_message();
                } else if (g_ctx.state == GUI_STATE_INTRO) {
                    g_ctx.state = GUI_STATE_MAIN_MENU;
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

void run_gui_battle(Pokemon player_mon, Pokemon enemy_mon, BattleBackground bg_type) {
    run_gui_battle_wild(player_mon, enemy_mon, bg_type, (bg_type == BG_GYM ? 0 : 1));
}

void run_gui_battle_wild(Pokemon player_mon, Pokemon enemy_mon, BattleBackground bg_type, int is_wild) {
    memset(&g_ctx, 0, sizeof(BattleContext));

    init_player_state(&g_ctx.player_state);
    g_ctx.player_state.team[0] = player_mon;
    g_ctx.player = player_mon;
    g_ctx.enemy = enemy_mon;

    g_ctx.is_wild = is_wild;
    g_ctx.captured = 0;

    // Reset agilidade de combate
    g_ctx.player.battle_agility = player_mon.agility;
    g_ctx.enemy.battle_agility = enemy_mon.agility;

    g_ctx.player_display_hp = (float)player_mon.current_hp;
    g_ctx.enemy_display_hp = (float)enemy_mon.current_hp;
    g_ctx.state = GUI_STATE_INTRO;
    g_ctx.bg_type = bg_type;
    g_ctx.hovered_move_idx = 0;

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
        0, CLASS_NAME, "Pokemon Fire Red - Sistema de Batalha (AOC)",
        WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX,
        CW_USEDEFAULT, CW_USEDEFAULT, wr.right - wr.left, wr.bottom - wr.top,
        NULL, NULL, hInstance, NULL
    );

    if (!g_hwnd) {
        printf("Erro ao criar janela Win32.\n");
        return;
    }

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

    g_ctx.bg_bitmap = load_png_to_hbitmap(hdcWin, bg_path, &g_ctx.bg_w, &g_ctx.bg_h);

    char path_buf[128];
    snprintf(path_buf, sizeof(path_buf), "assets/sprites/back_%d.png", g_ctx.player.sprite_id > 0 ? g_ctx.player.sprite_id : 1);
    g_ctx.player_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.player_sprite_w, &g_ctx.player_sprite_h);

    snprintf(path_buf, sizeof(path_buf), "assets/sprites/front_%d.png", g_ctx.enemy.sprite_id > 0 ? g_ctx.enemy.sprite_id : 1);
    g_ctx.enemy_sprite = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.enemy_sprite_w, &g_ctx.enemy_sprite_h);

    for (int id = 1; id <= 10; id++) {
        snprintf(path_buf, sizeof(path_buf), "assets/sprites/icon_%d.png", id);
        g_ctx.icon_sprites[id] = load_png_to_hbitmap(hdcWin, path_buf, &g_ctx.icon_w[id], &g_ctx.icon_h[id]);
    }

    g_ctx.ui_bar_bitmap = load_png_to_hbitmap(hdcWin, "assets/ui_bottom_bar.png", &g_ctx.ui_bar_w, &g_ctx.ui_bar_h);

    load_effect_anim(hdcWin, &g_ctx.fx_fire, "fire", 6);
    load_effect_anim(hdcWin, &g_ctx.fx_water, "water", 6);
    load_effect_anim(hdcWin, &g_ctx.fx_grass, "grass", 7);
    load_effect_anim(hdcWin, &g_ctx.fx_electric, "electric", 7);
    load_effect_anim(hdcWin, &g_ctx.fx_physical, "physical", 4);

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

        if (g_ctx.anim_active) {
            g_ctx.anim_tick++;
            if (g_ctx.anim_tick >= 4) {
                g_ctx.anim_tick = 0;
                g_ctx.anim_frame++;

                if (g_ctx.anim_frame == 3) {
                    g_ctx.shake_target = g_ctx.anim_target;
                    g_ctx.shake_timer = 15;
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

        render_scene(hdcMem);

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
    for (int id = 1; id <= 10; id++) {
        if (g_ctx.icon_sprites[id]) DeleteObject(g_ctx.icon_sprites[id]);
    }
    if (g_ctx.ui_bar_bitmap) DeleteObject(g_ctx.ui_bar_bitmap);

    free_effect_anim(&g_ctx.fx_fire);
    free_effect_anim(&g_ctx.fx_water);
    free_effect_anim(&g_ctx.fx_grass);
    free_effect_anim(&g_ctx.fx_electric);
    free_effect_anim(&g_ctx.fx_physical);

    DeleteObject(g_ctx.font_title);
    DeleteObject(g_ctx.font_dialog);
    DeleteObject(g_ctx.font_move_name);
    DeleteObject(g_ctx.font_pokemon_name);
    DeleteObject(g_ctx.font_info);
    DeleteObject(g_ctx.font_small_pixel);
    DeleteObject(g_ctx.font_tiny_pixel);

    if (g_ctx.font_loaded > 0) {
        RemoveFontResourceExA("assets/fonts/pokemon_pixel.ttf", FR_PRIVATE, 0);
    }
}
