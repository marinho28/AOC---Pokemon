#include "types.h"

// Tabela Oficial de Relações de Tipos (tabela_tipos.csv + Elétrico)
// Linhas: Tipo Atacante (1=Normal, 2=Planta, 3=Fogo, 4=Agua, 5=Terra, 6=Eletrico)
// Colunas: Tipo Alvo (1=Normal, 2=Planta, 3=Fogo, 4=Agua, 5=Terra, 6=Eletrico)
// Valores:
//   -1: Desvantagem / Resiste (dano / 2 -> shift >> 1)
//    0: Neutro (dano normal)
//   +1: Vantagem / Super efetivo (dano * 2 -> shift << 1)
// Tipo Lendario (7): neutro em todas as direcoes (ataca e recebe dano sem vantagem/desvantagem)
static const int TYPE_CHART[8][8] = {
    //              NONE, Normal, Planta, Fogo, Agua, Terra, Eletrico, Lendario
    /* NONE     */ {  0,      0,      0,    0,    0,     0,        0,        0 },
    /* Normal   */ {  0,      0,      0,    0,    0,     0,        0,        0 },
    /* Planta   */ {  0,      0,     -1,   -1,    1,     1,        1,        0 },
    /* Fogo     */ {  0,      0,      1,   -1,   -1,     0,       -1,        0 },
    /* Agua     */ {  0,      0,     -1,    1,   -1,     1,       -1,        0 },
    /* Terra    */ {  0,      0,     -1,    1,    0,     0,        1,        0 },
    /* Eletrico */ {  0,      0,     -1,    1,    1,    -1,       -1,        0 },
    /* Lendario */ {  0,      0,      0,    0,    0,     0,        0,        0 },
};

const char* get_type_name(PokemonType type) {
    switch (type) {
        case TYPE_NORMAL:   return "Normal";
        case TYPE_PLANTA:   return "Planta";
        case TYPE_FOGO:     return "Fogo";
        case TYPE_AGUA:     return "Agua";
        case TYPE_TERRA:    return "Terra";
        case TYPE_ELETRICO: return "Eletrico";
        case TYPE_LENDARIO: return "Lendario";
        default:            return "---";
    }
}

int get_type_relation(PokemonType attack_type, PokemonType defense_type) {
    if (attack_type < TYPE_NORMAL || attack_type > TYPE_LENDARIO) return 0;
    if (defense_type < TYPE_NORMAL || defense_type > TYPE_LENDARIO) return 0;
    return TYPE_CHART[attack_type][defense_type];
}

int get_dual_type_shift(PokemonType attack_type, PokemonType def_type1, PokemonType def_type2) {
    int rel1 = get_type_relation(attack_type, def_type1);
    int rel2 = 0;
    if (def_type2 != TYPE_NONE && def_type2 != def_type1) {
        rel2 = get_type_relation(attack_type, def_type2);
    }
    // Soma as duas relações do alvo: cada uma vale -1, 0 ou +1
    // Total varia de -2 a +2
    return rel1 + rel2;
}

unsigned long get_type_color(PokemonType type) {
    switch (type) {
        case TYPE_NORMAL:   return 0x00A8A878; // Cinza neutro / bege
        case TYPE_PLANTA:   return 0x0078C850; // Verde vívido
        case TYPE_FOGO:     return 0x00F08030; // Laranja fogo
        case TYPE_AGUA:     return 0x006890F0; // Azul água
        case TYPE_TERRA:    return 0x00E0C068; // Marrom terroso / areia
        case TYPE_ELETRICO: return 0x00F8D030; // Amarelo elétrico
        case TYPE_LENDARIO: return 0x00B060E8; // Roxo ametista lendário
        default:            return 0x0068A090;
    }
}
