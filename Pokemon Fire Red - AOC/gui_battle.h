#ifndef GUI_BATTLE_H
#define GUI_BATTLE_H

#include "pokemon.h"

// Tipos de Cenários de Batalha baseados nos fundos oficiais
typedef enum {
    BG_FIELD = 0,    // Campo Aberto / Trilha Oficial
    BG_LAKE,         // Lago Sereno com vitórias-régias e reflexos d'agua
    BG_FOREST,       // Floresta Mística com musgo e raios solares
    BG_MOUNTAIN,     // Cume de Montanha acima do mar de nuvens
    BG_CAVE,         // Caverna subterranea com cristais luminosos
    BG_GYM,          // Ginasio Lolomon Oficial com arena e torcida
    BG_COUNT
} BattleBackground;

// Inicia o jogo completo com Tela Inicial, Mapas (Vila, Bosque, Cidade, Ginásio) e Batalhas integradas
void run_gui_game(void);

#endif // GUI_BATTLE_H
