#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pokemon.h"

// Tabela Oficial de Golpes (golpes.csv + Gira-Gira)
Move get_move_by_id(int id) {
    Move m;
    memset(&m, 0, sizeof(m));
    m.id = id;
    m.infinite_pp = 0;

    switch (id) {
        case 1:
            strncpy(m.name, "Investida", sizeof(m.name));
            m.type = TYPE_NORMAL;
            m.power = 6;
            m.max_pp = 15;
            m.learn_level = 5;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "O atacante se joga com forca contra o alvo.", sizeof(m.description));
            break;
        case 2:
            strncpy(m.name, "Arranhar", sizeof(m.name));
            m.type = TYPE_NORMAL;
            m.power = 4;
            m.max_pp = 25;
            m.learn_level = 5;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Golpe rapido e fraco com as garras.", sizeof(m.description));
            break;
        case 3:
            strncpy(m.name, "Folha Cortante", sizeof(m.name));
            m.type = TYPE_PLANTA;
            m.power = 7;
            m.max_pp = 8;
            m.learn_level = 7; // Poder 7 liberado no nível 7
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Lanca folhas afiadas como laminas contra o alvo.", sizeof(m.description));
            break;
        case 4:
            strncpy(m.name, "Chicotada", sizeof(m.name));
            m.type = TYPE_PLANTA;
            m.power = 5;
            m.max_pp = 20;
            m.learn_level = 5;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Acoita o alvo com cipos ou folhas.", sizeof(m.description));
            break;
        case 5:
            strncpy(m.name, "Churrascada", sizeof(m.name));
            m.type = TYPE_FOGO;
            m.power = 7;
            m.max_pp = 8;
            m.learn_level = 7; // Poder 7 liberado no nível 7
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Uma labareda intensa que queima o alvo.", sizeof(m.description));
            break;
        case 6:
            strncpy(m.name, "Brasa", sizeof(m.name));
            m.type = TYPE_FOGO;
            m.power = 5;
            m.max_pp = 20;
            m.learn_level = 5;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Cospe pequenas brasas contra o alvo.", sizeof(m.description));
            break;
        case 7:
            strncpy(m.name, "Nado Letal", sizeof(m.name));
            m.type = TYPE_AGUA;
            m.power = 7;
            m.max_pp = 8;
            m.learn_level = 7; // Poder 7 liberado no nível 7
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Investe em alta velocidade com o corpo envolto em agua.", sizeof(m.description));
            break;
        case 8:
            strncpy(m.name, "Jato-Aquatico", sizeof(m.name));
            m.type = TYPE_AGUA;
            m.power = 5;
            m.max_pp = 20;
            m.learn_level = 5;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Dispara um jato de agua em direcao ao alvo.", sizeof(m.description));
            break;
        case 9:
            strncpy(m.name, "Treme Terra", sizeof(m.name));
            m.type = TYPE_TERRA;
            m.power = 7;
            m.max_pp = 8;
            m.learn_level = 7; // Poder 7 liberado no nível 7
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Faz o chao tremer e atinge o alvo com a forca do impacto.", sizeof(m.description));
            break;
        case 10:
            strncpy(m.name, "Escavacao Sismica", sizeof(m.name));
            m.type = TYPE_TERRA;
            m.power = 5;
            m.max_pp = 20;
            m.learn_level = 5;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Cava rapido e surge de baixo do alvo.", sizeof(m.description));
            break;
        case 11:
            strncpy(m.name, "Maratona", sizeof(m.name));
            m.type = TYPE_NORMAL;
            m.power = 0;
            m.max_pp = 10;
            m.learn_level = 5;
            m.effect = EFFECT_BOOST_AGILITY_SELF;
            strncpy(m.description, "Aquece o corpo e aumenta a propria agilidade.", sizeof(m.description));
            break;
        case 12:
            strncpy(m.name, "Espreguicar", sizeof(m.name));
            m.type = TYPE_NORMAL;
            m.power = 0;
            m.max_pp = 10;
            m.learn_level = 5;
            m.effect = EFFECT_DROP_AGILITY_TARGET;
            strncpy(m.description, "Contagia o alvo com moleza e reduz a agilidade dele.", sizeof(m.description));
            break;
        case 14:
            // Unico golpe do tipo LENDARIO do jogo (um pouco mais forte que o Normal original: Poder 7)
            strncpy(m.name, "Gira-Gira", sizeof(m.name));
            m.type = TYPE_LENDARIO;
            m.power = 7;
            m.max_pp = 12;
            m.learn_level = 5;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Gira o cajado mistico liberando energia lendaria contra o oponente.", sizeof(m.description));
            break;
        case 15:
            strncpy(m.name, "Choque do Trovao", sizeof(m.name));
            m.type = TYPE_ELETRICO;
            m.power = 5;
            m.max_pp = 20;
            m.learn_level = 5;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Dispara uma rajada eletrica crepitante contra o alvo.", sizeof(m.description));
            break;
        case 16:
            strncpy(m.name, "Raio Eletrico", sizeof(m.name));
            m.type = TYPE_ELETRICO;
            m.power = 7;
            m.max_pp = 8;
            m.learn_level = 7; // Poder 7 liberado no nível 7
            m.effect = EFFECT_NONE;
            strncpy(m.description, "Uma poderosa descarga de alta voltagem eletrica.", sizeof(m.description));
            break;
        case 13:
        default:
            strncpy(m.name, "Esforco", sizeof(m.name));
            m.type = TYPE_NORMAL;
            m.power = 3;
            m.max_pp = 999;
            m.current_pp = 999;
            m.infinite_pp = 1; // PP Infinito!
            m.learn_level = 1;
            m.effect = EFFECT_NONE;
            strncpy(m.description, "4o ataque padrao com PP infinito e dano baixo (Poder 3).", sizeof(m.description));
            return m;
    }

    m.current_pp = m.max_pp;
    return m;
}

Move get_struggle_move(void) {
    return get_move_by_id(13);
}

int is_move_unlocked(const Move* m, int level) {
    if (!m) return 0;
    return (level >= m->learn_level);
}

int can_use_move(const Move* m, int level) {
    if (!is_move_unlocked(m, level)) return 0;
    if (m->infinite_pp) return 1;
    return (m->current_pp > 0);
}

void consume_move_pp(Move* m) {
    if (!m || m->infinite_pp) return;
    if (m->current_pp > 0) {
        m->current_pp--;
    }
}

void add_move(Pokemon* p, Move move) {
    if (p->num_moves < MAX_MOVES) {
        p->moves[p->num_moves++] = move;
    }
}

int is_fainted(const Pokemon* p) {
    return (p->current_hp <= 0);
}

// Configura os status base exatos da tabela no nível 5 e adiciona (+4 HP, +1 demais) para níveis acima de 5
static void init_creature_stats(Pokemon* p, int level, int base_hp, int base_atq, int base_def, int base_agi) {
    int cap_level = (p->id == 6) ? 13 : MAX_LEVEL; // Chefe secreto Giralolo alcanca Nivel 13
    if (level < INITIAL_LEVEL) level = INITIAL_LEVEL;
    if (level > cap_level) level = cap_level;

    int extra_levels = level - INITIAL_LEVEL; // No nível 5, extra_levels = 0 (usa exatamente os status da tabela!)

    p->level = level;
    p->gender = 'M';
    p->num_moves = 0;

    p->max_hp = base_hp + (extra_levels * 4);
    p->current_hp = p->max_hp;
    p->attack = base_atq + (extra_levels * 1);
    p->defense = base_def + (extra_levels * 1);
    p->agility = base_agi + (extra_levels * 1);
    p->battle_agility = p->agility;

    p->current_exp = 0;
    p->max_exp = level * 10;
}

// 1. Bearso | Planta | HP: 40, ATQ: 8, DEF: 9, AGI: 6
// Golpes: Arranhar, Chicotada, Folha Cortante, Esforço
// Onde aparece: laboratório (inicial) - panda bebê segurando bambu
Pokemon create_bearso(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 1;
    p.sprite_id = 1; // Panda Bearso
    strncpy(p.name, "Bearso", sizeof(p.name));
    p.type1 = TYPE_PLANTA;
    p.type2 = TYPE_NONE;

    init_creature_stats(&p, level, 40, 8, 9, 6);

    add_move(&p, get_move_by_id(2));  // 1: Arranhar
    add_move(&p, get_move_by_id(4));  // 2: Chicotada
    add_move(&p, get_move_by_id(3));  // 3: Folha Cortante
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 2. Lavitite | Fogo | HP: 35, ATQ: 11, DEF: 8, AGI: 7
// Golpes: Investida, Brasa, Churrascada, Esforço
// Onde aparece: laboratório (inicial) - vulcão humanoide com cabeça de lava
Pokemon create_lavitite(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 2;
    p.sprite_id = 2; // Sprite Lavitite (Fogo)
    strncpy(p.name, "Lavitite", sizeof(p.name));
    p.type1 = TYPE_FOGO;
    p.type2 = TYPE_NONE;

    init_creature_stats(&p, level, 35, 11, 8, 7);

    add_move(&p, get_move_by_id(1));  // 1: Investida
    add_move(&p, get_move_by_id(6));  // 2: Brasa
    add_move(&p, get_move_by_id(5));  // 3: Churrascada
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 3. Tubarina | Água | HP: 37, ATQ: 10, DEF: 8, AGI: 7
// Golpes: Investida, Jato-Aquático, Nado Letal, Esforço
// Onde aparece: laboratório (inicial) - tubarão humanoide fofo
Pokemon create_tubarina(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 3;
    p.sprite_id = 3; // Sprite Tubarina (Água)
    strncpy(p.name, "Tubarina", sizeof(p.name));
    p.type1 = TYPE_AGUA;
    p.type2 = TYPE_NONE;
    p.gender = 'F';

    init_creature_stats(&p, level, 37, 10, 8, 7);

    add_move(&p, get_move_by_id(1));  // 1: Investida
    add_move(&p, get_move_by_id(8));  // 2: Jato-Aquatico
    add_move(&p, get_move_by_id(7));  // 3: Nado Letal
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 4. Rabito | Normal / Terra | HP: 30, ATQ: 7, DEF: 6, AGI: 9
// Golpes: Arranhar, Espreguiçar, Escavação Sísmica, Esforço
// Onde aparece: bosque (gramado) - Coelho/Lebre humanoide
Pokemon create_rabito(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 4;
    p.sprite_id = 4; // Sprite Rabito
    strncpy(p.name, "Rabito", sizeof(p.name));
    p.type1 = TYPE_NORMAL;
    p.type2 = TYPE_TERRA;

    init_creature_stats(&p, level, 30, 7, 6, 9);

    add_move(&p, get_move_by_id(2));  // 1: Arranhar
    add_move(&p, get_move_by_id(12)); // 2: Espreguicar
    add_move(&p, get_move_by_id(10)); // 3: Escavacao Sismica
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 5. Trincaço | Normal | HP: 38, ATQ: 6, DEF: 8, AGI: 4
// Golpes: Arranhar, Maratona, Investida, Esforço
// Onde aparece: bosque (gramado) - Pássaro inspirado no trinca-ferro
Pokemon create_trincaco(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 5;
    p.sprite_id = 5; // Sprite Trincaço
    strncpy(p.name, "Trincaco", sizeof(p.name));
    p.type1 = TYPE_NORMAL;
    p.type2 = TYPE_NONE;

    init_creature_stats(&p, level, 38, 6, 8, 4);

    add_move(&p, get_move_by_id(2));  // 1: Arranhar
    add_move(&p, get_move_by_id(11)); // 2: Maratona
    add_move(&p, get_move_by_id(1));  // 3: Investida
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 6. Giralolo | Normal | HP: 50, ATQ: 12, DEF: 9, AGI: 12
// Golpes: Gira-Gira, Maratona, Arranhar, Esforço
// Onde aparece: armario da casa da mae (Easter Egg) - Rato com cajado
Pokemon create_giralolo(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 6;
    p.sprite_id = 6; // Sprite Giralolo
    strncpy(p.name, "Giralolo", sizeof(p.name));
    p.type1 = TYPE_LENDARIO;
    p.type2 = TYPE_NONE;

    init_creature_stats(&p, level, 50, 12, 9, 12);

    add_move(&p, get_move_by_id(14)); // 1: Gira-Gira
    add_move(&p, get_move_by_id(11)); // 2: Maratona
    add_move(&p, get_move_by_id(2));  // 3: Arranhar
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 7. Rosaldo | Normal / Planta | HP: 40, ATQ: 7, DEF: 8, AGI: 5
// Golpes: Chicotada, Espreguiçar, Investida, Esforço
// Onde aparece: bosque (encontro fixo sorteado) - Rosa branca e vermelha
Pokemon create_rosaldo(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 7;
    p.sprite_id = 7; // Sprite Rosaldo
    strncpy(p.name, "Rosaldo", sizeof(p.name));
    p.type1 = TYPE_NORMAL;
    p.type2 = TYPE_PLANTA;

    init_creature_stats(&p, level, 40, 9, 8, 5);

    add_move(&p, get_move_by_id(4));  // 1: Chicotada
    add_move(&p, get_move_by_id(12)); // 2: Espreguicar
    add_move(&p, get_move_by_id(1));  // 3: Investida
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 8. Nimbus | Eletrico / Água | HP: 36, ATQ: 8, DEF: 7, AGI: 7
// Golpes: Jato-Aquatico, Choque do Trovao, Maratona, Esforço
// Onde aparece: bosque (encontro fixo sorteado) - Nuvem cinza
Pokemon create_nimbus(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 8;
    p.sprite_id = 8; // Sprite Nimbus
    strncpy(p.name, "Nimbus", sizeof(p.name));
    p.type1 = TYPE_ELETRICO;
    p.type2 = TYPE_AGUA;

    init_creature_stats(&p, level, 36, 10, 7, 8);

    add_move(&p, get_move_by_id(8));  // 1: Jato-Aquatico
    add_move(&p, get_move_by_id(15)); // 2: Choque do Trovao
    add_move(&p, get_move_by_id(11)); // 3: Maratona
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 9. Rocky | Terra | HP: 40, ATQ: 9, DEF: 9, AGI: 4
// Golpes: Arranhar, Espreguiçar, Escavação Sísmica, Esforço
// Onde aparece: ginásio - Humano de pedra sem pernas e forte
Pokemon create_rocky(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 9;
    p.sprite_id = 9; // Sprite Rocky
    strncpy(p.name, "Rocky", sizeof(p.name));
    p.type1 = TYPE_TERRA;
    p.type2 = TYPE_NONE;

    init_creature_stats(&p, level, 40, 9, 9, 4);

    add_move(&p, get_move_by_id(2));  // 1: Arranhar
    add_move(&p, get_move_by_id(12)); // 2: Espreguicar
    add_move(&p, get_move_by_id(10)); // 3: Escavacao Sismica
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 10. Richterino | Terra | HP: 46, ATQ: 10, DEF: 10, AGI: 5
// Golpes: Investida, Escavação Sísmica, Treme Terra, Esforço
// Onde aparece: ginásio - Montanha de terra com uma rachadinha
Pokemon create_richterino(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 10;
    p.sprite_id = 10; // Sprite Richterino
    strncpy(p.name, "Richterino", sizeof(p.name));
    p.type1 = TYPE_TERRA;
    p.type2 = TYPE_NONE;

    init_creature_stats(&p, level, 46, 10, 10, 5);

    add_move(&p, get_move_by_id(1));  // 1: Investida
    add_move(&p, get_move_by_id(10)); // 2: Escavacao Sismica
    add_move(&p, get_move_by_id(9));  // 3: Treme Terra
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

// 11. Sparkie | Eletrico | HP: 36, ATQ: 10, DEF: 7, AGI: 9
// Golpes: Investida, Choque do Trovao, Raio Eletrico, Esforco
// Onde aparece: bosque (gramado / raro) e encontros
Pokemon create_sparkie(int level) {
    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = 11;
    p.sprite_id = 11; // Sprite Sparkie
    strncpy(p.name, "Sparkie", sizeof(p.name));
    p.type1 = TYPE_ELETRICO;
    p.type2 = TYPE_NONE;
    p.gender = 'M';

    init_creature_stats(&p, level, 36, 10, 7, 9);

    add_move(&p, get_move_by_id(1));  // 1: Investida (Normal)
    add_move(&p, get_move_by_id(15)); // 2: Choque do Trovao (Eletrico)
    add_move(&p, get_move_by_id(16)); // 3: Raio Eletrico (Eletrico - Poder 7)
    add_move(&p, get_move_by_id(13)); // 4: Esforço (PP Infinito)

    return p;
}

Pokemon create_creature_by_id(int id, int level) {
    switch (id) {
        case 1: return create_bearso(level);
        case 2: return create_lavitite(level);
        case 3: return create_tubarina(level);
        case 4: return create_rabito(level);
        case 5: return create_trincaco(level);
        case 6: return create_giralolo(level);
        case 7: return create_rosaldo(level);
        case 8: return create_nimbus(level);
        case 9: return create_rocky(level);
        case 10: return create_richterino(level);
        case 11: return create_sparkie(level);
        default: return create_sparkie(level);
    }
}

// Fórmula de Dano Oficial do Grupo (AOC):
// dano = (poder << 1) + ATQ - DEF (mínimo 1)
// com x2 / x½ por shift conforme o tipo duplo do alvo
// Crítico de 1 em 16 (shift << 1)
int calculate_damage_aoc(const Pokemon* attacker, const Pokemon* defender, const Move* move, int* out_crit, int* out_shift) {
    if (!attacker || !defender || !move) return 1;

    if (move->power == 0) {
        if (out_crit) *out_crit = 0;
        if (out_shift) *out_shift = 0;
        return 0;
    }

    // 1. Dano Base: (poder << 1) + ATQ - DEF (mínimo 1)
    int base = (move->power << 1) + attacker->attack - defender->defense;
    if (base < 1) base = 1;

    // 2. Modificador por Shift de Tipo Duplo (-2, -1, 0, +1, +2)
    int shift = get_dual_type_shift(move->type, defender->type1, defender->type2);
    if (out_shift) *out_shift = shift;

    int damage = base;
    if (shift > 0) {
        damage = damage << shift; // x2 (shift=1) ou x4 (shift=2)
    } else if (shift < 0) {
        damage = damage >> (-shift); // /2 (shift=-1) ou /4 (shift=-2)
    }
    if (damage < 1) damage = 1;

    // 3. Crítico de 1 em 16 (shift << 1 -> dano dobrado)
    int crit = ((rand() % 16) == 0);
    if (out_crit) *out_crit = crit;
    if (crit) {
        damage = damage << 1;
    }

    return damage;
}

// Ganho de XP e Level Up (+4 HP e +1 nos demais status)
int add_xp(Pokemon* p, int xp_gained) {
    if (p->level >= MAX_LEVEL) return 0;

    p->current_exp += xp_gained;
    int leveled_up = 0;

    while (p->current_exp >= p->max_exp && p->level < MAX_LEVEL) {
        p->current_exp -= p->max_exp;
        p->level++;
        leveled_up = 1;

        p->max_hp += 4;
        p->current_hp += 4;
        p->attack += 1;
        p->defense += 1;
        p->agility += 1;
        p->battle_agility += 1;

        p->max_exp = p->level * 10;
    }

    return leveled_up;
}

// Poção: cura 40% do HP máximo -> (HP_max * 51) >> 7
int use_potion(Pokemon* p) {
    if (is_fainted(p)) return 0;

    int heal = (p->max_hp * 51) >> 7;
    if (heal < 1) heal = 1;

    int old_hp = p->current_hp;
    p->current_hp += heal;
    if (p->current_hp > p->max_hp) {
        p->current_hp = p->max_hp;
    }

    return p->current_hp - old_hp;
}

// Revive: revive com metade do HP -> HP_max >> 1
int use_revive(Pokemon* p) {
    if (!is_fainted(p)) return 0;

    p->current_hp = p->max_hp >> 1;
    if (p->current_hp < 1) p->current_hp = 1;

    return p->current_hp;
}

// Capsula AOC: funciona quando HP_atual * 4 < HP_max
int can_capture_wild(const Pokemon* wild_p) {
    if (!wild_p || is_fainted(wild_p)) return 0;
    return ((wild_p->current_hp * 4) < wild_p->max_hp);
}

// Inicializador da Mochila e Time do Jogador
void init_player_state(PlayerState* state) {
    memset(state, 0, sizeof(PlayerState));

    state->credits = 500;
    state->team_count = 1;
    state->active_idx = 0;

    state->team[0] = create_bearso(5);

    // 1: Capsula AOC (5 unids, preco 30)
    state->bag[ITEM_POKEBOLA].type = ITEM_POKEBOLA;
    strncpy(state->bag[ITEM_POKEBOLA].name, "Capsula AOC", 32);
    strncpy(state->bag[ITEM_POKEBOLA].description, "Captura selvagem se HP*4 < HP_max", 64);
    state->bag[ITEM_POKEBOLA].count = 5;
    state->bag[ITEM_POKEBOLA].price = 30;

    // 2: Pocao (2 unids, preco 50)
    state->bag[ITEM_POCAO].type = ITEM_POCAO;
    strncpy(state->bag[ITEM_POCAO].name, "Pocao", 32);
    strncpy(state->bag[ITEM_POCAO].description, "Cura 40% do HP maximo", 64);
    state->bag[ITEM_POCAO].count = 2;
    state->bag[ITEM_POCAO].price = 50;

    // 3: Revive (0 unids, preco 150)
    state->bag[ITEM_REVIVE].type = ITEM_REVIVE;
    strncpy(state->bag[ITEM_REVIVE].name, "Revive", 32);
    strncpy(state->bag[ITEM_REVIVE].description, "Revive com metade do HP", 64);
    state->bag[ITEM_REVIVE].count = 0;
    state->bag[ITEM_REVIVE].price = 150;
}
