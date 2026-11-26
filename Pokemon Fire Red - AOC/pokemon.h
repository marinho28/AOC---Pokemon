#ifndef POKEMON_H
#define POKEMON_H

#include "types.h"

#define MAX_MOVES 4       // 4 golpes por criatura (os 3 específicos + 4º padrão: Esforço com PP infinito)
#define MAX_TEAM  6       // Time máximo: 6 criaturas
#define MAX_LEVEL 12      // Nível máximo 12
#define INITIAL_LEVEL 5   // Nível inicial padrão 5

// Efeitos especiais de golpes (golpes.csv)
typedef enum {
    EFFECT_NONE = 0,
    EFFECT_BOOST_AGILITY_SELF,  // Maratona: agilidade própria sobe
    EFFECT_DROP_AGILITY_TARGET  // Espreguiçar: agilidade do inimigo cai
} MoveEffect;

typedef struct {
    int id;                 // ID do golpe
    char name[32];
    PokemonType type;
    int power;              // 0 a 7
    int current_pp;         // -1 ou 999 para PP infinito (Esforço)
    int max_pp;             // -1 para PP infinito (Esforço)
    int infinite_pp;        // 1 se PP infinito (Esforço), 0 caso contrário
    int learn_level;        // 1, 5 ou 7
    MoveEffect effect;
    char description[96];
} Move;

typedef struct {
    int id;                 // 1 a 11 (Lolomons da tabela oficial)
    char name[32];
    PokemonType type1;
    PokemonType type2;      // TYPE_NONE para tipo único
    int level;
    char gender;            // 'M' ou 'F'
    
    // Status Oficiais: Status base no nível 5 + (+4 HP e +1 nos demais por nível acima de 5)
    int max_hp;
    int current_hp;
    int attack;
    int defense;
    int agility;            // Agilidade base
    int battle_agility;     // Agilidade modificada durante o combate

    // XP (5 * nível do inimigo ao derrotar)
    int current_exp;
    int max_exp;

    // 4 Golpes: Golpe 1, Golpe 2, Golpe 3 e Golpe 4 (Esforço - PP infinito)
    Move moves[MAX_MOVES];
    int num_moves;

    int sprite_id;          // Mapeamento para sprites PNG existentes
} Pokemon;

// Tipos de itens (itens.csv)
typedef enum {
    ITEM_POKEBOLA = 0,
    ITEM_POCAO = 1,
    ITEM_REVIVE = 2,
    ITEM_TOTAL_TYPES = 3
} ItemType;

typedef struct {
    ItemType type;
    char name[32];
    char description[64];
    int count;
    int price;
} Item;

typedef struct {
    Pokemon team[MAX_TEAM];
    int team_count;
    int active_idx;
    int credits;            // Começa com 500
    Item bag[ITEM_TOTAL_TYPES];
} PlayerState;

// Criadores de Golpes Oficiais
Move get_move_by_id(int id);
Move get_struggle_move(void); // Golpe 4 padrão "Esforço" (id 13, poder 3, PP infinito)

// Verifica se um golpe está desbloqueado para o nível atual da criatura
int is_move_unlocked(const Move* m, int level);

// Verifica se um golpe pode ser usado (desbloqueado e com PP > 0 ou PP infinito)
int can_use_move(const Move* m, int level);

// Consome 1 PP do golpe (se não for PP infinito)
void consume_move_pp(Move* m);

// Adiciona golpe à criatura
void add_move(Pokemon* p, Move move);

// Verifica se a criatura desmaiou (HP <= 0)
int is_fainted(const Pokemon* p);

// Fórmula Oficial de Dano do Grupo (Design de Batalha AOC):
// dano = poder + ATQ - DEF (mínimo 1)
// com x2 / x½ por shift conforme o tipo duplo do alvo
// Crítico de 1 em 16 (shift << 1)
int calculate_damage_aoc(const Pokemon* attacker, const Pokemon* defender, const Move* move, int* out_crit, int* out_shift);

// Ganho de XP e Level Up (+4 HP e +1 nos demais)
int add_xp(Pokemon* p, int xp_gained);

// Funções de Itens (itens.csv)
// Poção: cura 40% do HP máximo -> (HP_max * 51) >> 7
int use_potion(Pokemon* p);

// Revive: revive com metade do HP -> HP_max >> 1
int use_revive(Pokemon* p);

// Capsula AOC: captura se selvagem e (HP_atual * 4 < HP_max)
int can_capture_wild(const Pokemon* wild_p);

// Inicializador da Mochila do Jogador (5 Capsulas AOC, 2 Poções, 0 Revives, 500 créditos)
void init_player_state(PlayerState* state);

// Criadores dos 11 Lolomons Oficiais do Jogo:
// Iniciais (Laboratório):
Pokemon create_bearso(int level);      // 1: Planta (HP 40, ATQ 8, DEF 9, AGI 6)
Pokemon create_lavitite(int level);    // 2: Fogo (HP 35, ATQ 11, DEF 8, AGI 7)
Pokemon create_tubarina(int level);    // 3: Agua (HP 37, ATQ 10, DEF 8, AGI 7)

// Bosque (Gramado):
Pokemon create_rabito(int level);      // 4: Normal/Terra (HP 30, ATQ 7, DEF 6, AGI 9)
Pokemon create_trincaco(int level);    // 5: Normal (HP 38, ATQ 6, DEF 8, AGI 4)
Pokemon create_giralolo(int level);    // 6: Normal (HP 50, ATQ 12, DEF 9, AGI 12)

// Bosque (Encontro Fixo Sorteado):
Pokemon create_rosaldo(int level);     // 7: Normal/Planta (HP 40, ATQ 7, DEF 8, AGI 5)
Pokemon create_nimbus(int level);      // 8: Eletrico/Agua (HP 36, ATQ 8, DEF 7, AGI 7)

// Ginásio:
Pokemon create_rocky(int level);       // 9: Terra (HP 40, ATQ 9, DEF 9, AGI 4)
Pokemon create_richterino(int level);  // 10: Terra (HP 46, ATQ 10, DEF 10, AGI 5)

// Elétrico Especial (Bosque / Encontros):
Pokemon create_sparkie(int level);     // 11: Eletrico (HP 36, ATQ 10, DEF 7, AGI 9)

// Helper para obter qualquer uma das 11 criaturas por ID (1 a 11)
Pokemon create_creature_by_id(int id, int level);

#endif // POKEMON_H
