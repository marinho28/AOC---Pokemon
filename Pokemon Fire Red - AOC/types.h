#ifndef TYPES_H
#define TYPES_H

// 6 Tipos Oficiais definidos pelo grupo (AOC)
typedef enum {
    TYPE_NONE = 0,
    TYPE_NORMAL = 1,
    TYPE_PLANTA = 2,
    TYPE_FOGO = 3,
    TYPE_AGUA = 4,
    TYPE_TERRA = 5,
    TYPE_ELETRICO = 6,
    TYPE_COUNT = 7
} PokemonType;

// Aliases para compatibilidade
#define TYPE_GRASS     TYPE_PLANTA
#define TYPE_FIRE      TYPE_FOGO
#define TYPE_WATER     TYPE_AGUA
#define TYPE_GROUND    TYPE_TERRA
#define TYPE_ELECTRIC  TYPE_ELETRICO

// Retorna o nome textual do tipo em Português
const char* get_type_name(PokemonType type);

// Relação simples entre 2 tipos (retorna -1 para desvantagem, 0 para neutro, +1 para vantagem)
// Baseado na tabela_tipos.csv do grupo
int get_type_relation(PokemonType attack_type, PokemonType defense_type);

// Relação com tipo duplo: soma as duas relações do alvo (-1, 0 ou +1) e retorna o shift total
// Total pode ser -2, -1, 0, +1, +2
int get_dual_type_shift(PokemonType attack_type, PokemonType def_type1, PokemonType def_type2);

// Multiplicador em float (para exibição ou compatibilidade)
float get_type_multiplier_float(int shift);

// Cor RGB (0x00RRGGBB) para UI e badges dos tipos
unsigned long get_type_color(PokemonType type);

#endif // TYPES_H
