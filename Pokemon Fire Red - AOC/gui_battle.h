#ifndef GUI_BATTLE_H
#define GUI_BATTLE_H

#include "pokemon.h"

// Tipos de Cenários de Batalha baseados nos fundos oficiais
typedef enum {
    BG_FIELD = 0,    // Campo Aberto / Rota de Kanto
    BG_LAKE,         // Lago Sereno com vitórias-régias e reflexos d'agua
    BG_FOREST,       // Floresta Mística com musgo e raios solares
    BG_MOUNTAIN,     // Cume de Montanha acima do mar de nuvens
    BG_CAVE,         // Caverna subterranea com cristais luminosos
    BG_GYM,          // Ginasio Pokemon Oficial com arena e torcida
    BG_COUNT
} BattleBackground;

// Retorna o nome amigável do cenário
const char* get_background_name(BattleBackground bg);

// Inicia a janela gráfica da batalha estilo Pokémon Fire Red com o cenário escolhido
void run_gui_battle(Pokemon player_mon, Pokemon enemy_mon, BattleBackground bg_type);

// Versão com controle explícito de selvagem vs treinador (para fuga e captura)
void run_gui_battle_wild(Pokemon player_mon, Pokemon enemy_mon, BattleBackground bg_type, int is_wild);

// Inicia o jogo completo com Tela Inicial, Mapas (Vila, Bosque, Cidade, Ginásio) e Batalhas integradas
void run_gui_game(void);

#endif // GUI_BATTLE_H
