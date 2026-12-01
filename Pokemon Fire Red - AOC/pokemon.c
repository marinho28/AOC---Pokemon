#include <stdlib.h>
#include <string.h>
#include "pokemon.h"

typedef struct {
    int id; const char* name; PokemonType type;
    int power, max_pp, infinite_pp, learn_level;
    MoveEffect effect; const char* desc;
} MoveSpec;

typedef struct {
    int id; const char* name; PokemonType t1, t2; char gender;
    int hp, atq, def, agi;
    int m1, m2, m3;
} SpeciesSpec;

static const MoveSpec MOVES_TABLE[] = {
    {  1, "Investida",         TYPE_NORMAL,   6,  15, 0, 5, EFFECT_NONE,                "O atacante se joga com forca contra o alvo." },
    {  2, "Arranhar",          TYPE_NORMAL,   4,  25, 0, 5, EFFECT_NONE,                "Golpe rapido e fraco com as garras." },
    {  3, "Folha Cortante",    TYPE_PLANTA,   7,   8, 0, 7, EFFECT_NONE,                "Lanca folhas afiadas como laminas contra o alvo." },
    {  4, "Chicotada",         TYPE_PLANTA,   5,  20, 0, 5, EFFECT_NONE,                "Acoita o alvo com cipos ou folhas." },
    {  5, "Churrascada",       TYPE_FOGO,     7,   8, 0, 7, EFFECT_NONE,                "Uma labareda intensa que queima o alvo." },
    {  6, "Brasa",             TYPE_FOGO,     5,  20, 0, 5, EFFECT_NONE,                "Cospe pequenas brasas contra o alvo." },
    {  7, "Nado Letal",        TYPE_AGUA,     7,   8, 0, 7, EFFECT_NONE,                "Investe em alta velocidade com o corpo envolto em agua." },
    {  8, "Jato-Aquatico",     TYPE_AGUA,     5,  20, 0, 5, EFFECT_NONE,                "Dispara um jato de agua em direcao ao alvo." },
    {  9, "Treme Terra",       TYPE_TERRA,    7,   8, 0, 7, EFFECT_NONE,                "Faz o chao tremer e atinge o alvo com a forca do impacto." },
    { 10, "Escavacao Sismica", TYPE_TERRA,    5,  20, 0, 5, EFFECT_NONE,                "Cava rapido e surge de baixo do alvo." },
    { 11, "Maratona",          TYPE_NORMAL,   0,  10, 0, 5, EFFECT_BOOST_AGILITY_SELF,  "Aquece o corpo e aumenta a propria agilidade." },
    { 12, "Espreguicar",       TYPE_NORMAL,   0,  10, 0, 5, EFFECT_DROP_AGILITY_TARGET, "Contagia o alvo com moleza e reduz a agilidade dele." },
    { 13, "Esforco",           TYPE_NORMAL,   3, 999, 1, 1, EFFECT_NONE,                "4o ataque padrao com PP infinito e dano baixo (Poder 3)." },
    { 14, "Gira-Gira",         TYPE_LENDARIO, 7,  12, 0, 5, EFFECT_NONE,                "Gira o cajado mistico liberando energia lendaria contra o oponente." },
    { 15, "Choque do Trovao",  TYPE_ELETRICO, 5,  20, 0, 5, EFFECT_NONE,                "Dispara uma rajada eletrica crepitante contra o alvo." },
    { 16, "Raio Eletrico",     TYPE_ELETRICO, 7,   8, 0, 7, EFFECT_NONE,                "Uma poderosa descarga de alta voltagem eletrica." }
};

static const SpeciesSpec SPECIES_TABLE[11] = {
    {  1, "Bearso",     TYPE_PLANTA,   TYPE_NONE,   'M', 40,  8,  9,  6,  2,  4,  3 },
    {  2, "Lavitite",   TYPE_FOGO,     TYPE_NONE,   'M', 35, 11,  8,  7,  1,  6,  5 },
    {  3, "Tubarina",   TYPE_AGUA,     TYPE_NONE,   'F', 37, 10,  8,  7,  1,  8,  7 },
    {  4, "Rabito",     TYPE_NORMAL,   TYPE_TERRA,  'M', 30,  7,  6,  9,  2, 12, 10 },
    {  5, "Trincaco",   TYPE_NORMAL,   TYPE_NONE,   'M', 38,  6,  8,  4,  2, 11,  1 },
    {  6, "Giralolo",   TYPE_LENDARIO, TYPE_NONE,   'M', 50, 12,  9, 12, 14, 11,  2 },
    {  7, "Rosaldo",    TYPE_NORMAL,   TYPE_PLANTA, 'M', 40,  9,  8,  5,  4, 12,  1 },
    {  8, "Nimbus",     TYPE_ELETRICO, TYPE_AGUA,   'M', 36, 10,  7,  8,  8, 15, 11 },
    {  9, "Rocky",      TYPE_TERRA,    TYPE_NONE,   'M', 40,  9,  9,  4,  2, 12, 10 },
    { 10, "Richterino", TYPE_TERRA,    TYPE_NONE,   'M', 46, 10, 10,  5,  1, 10,  9 },
    { 11, "Sparkie",    TYPE_ELETRICO, TYPE_NONE,   'M', 36, 10,  7,  9,  1, 15, 16 }
};

Move get_move_by_id(int id) {
    int idx = (id >= 1 && id <= 16) ? (id - 1) : 12; // fallback: Esforco (id 13)
    const MoveSpec* s = &MOVES_TABLE[idx];
    Move m;
    memset(&m, 0, sizeof(m));
    m.id = s->id;
    strncpy(m.name, s->name, sizeof(m.name) - 1);
    m.type = s->type;
    m.power = s->power;
    m.max_pp = s->max_pp;
    m.current_pp = s->max_pp;
    m.infinite_pp = s->infinite_pp;
    m.learn_level = s->learn_level;
    m.effect = s->effect;
    strncpy(m.description, s->desc, sizeof(m.description) - 1);
    return m;
}

Move get_struggle_move(void) { return get_move_by_id(13); }
int is_move_unlocked(const Move* m, int level) { return (m && level >= m->learn_level); }
int can_use_move(const Move* m, int level) { return is_move_unlocked(m, level) && (m->infinite_pp || m->current_pp > 0); }
void consume_move_pp(Move* m) { if (m && !m->infinite_pp && m->current_pp > 0) m->current_pp--; }
void add_move(Pokemon* p, Move move) { if (p->num_moves < MAX_MOVES) p->moves[p->num_moves++] = move; }
int is_fainted(const Pokemon* p) { return (p->current_hp <= 0); }

Pokemon create_creature_by_id(int id, int level) {
    const SpeciesSpec* s = &SPECIES_TABLE[(id >= 1 && id <= 11) ? (id - 1) : 10];
    int cap = (s->id == 6) ? 13 : MAX_LEVEL;
    if (level < INITIAL_LEVEL) level = INITIAL_LEVEL;
    if (level > cap) level = cap;
    int extra = level - INITIAL_LEVEL;

    Pokemon p;
    memset(&p, 0, sizeof(p));
    p.id = s->id;
    p.sprite_id = s->id;
    strncpy(p.name, s->name, sizeof(p.name) - 1);
    p.type1 = s->t1;
    p.type2 = s->t2;
    p.level = level;
    p.gender = s->gender;
    p.max_hp = s->hp + (extra << 2);
    p.current_hp = p.max_hp;
    p.attack = s->atq + extra;
    p.defense = s->def + extra;
    p.agility = s->agi + extra;
    p.battle_agility = p.agility;
    p.max_exp = level * 10;

    add_move(&p, get_move_by_id(s->m1));
    add_move(&p, get_move_by_id(s->m2));
    add_move(&p, get_move_by_id(s->m3));
    add_move(&p, get_move_by_id(13));
    return p;
}

Pokemon create_bearso(int l)     { return create_creature_by_id(1, l); }
Pokemon create_lavitite(int l)   { return create_creature_by_id(2, l); }
Pokemon create_tubarina(int l)   { return create_creature_by_id(3, l); }
Pokemon create_rabito(int l)     { return create_creature_by_id(4, l); }
Pokemon create_trincaco(int l)   { return create_creature_by_id(5, l); }
Pokemon create_giralolo(int l)   { return create_creature_by_id(6, l); }
Pokemon create_rosaldo(int l)    { return create_creature_by_id(7, l); }
Pokemon create_nimbus(int l)     { return create_creature_by_id(8, l); }
Pokemon create_rocky(int l)      { return create_creature_by_id(9, l); }
Pokemon create_richterino(int l) { return create_creature_by_id(10, l); }
Pokemon create_sparkie(int l)    { return create_creature_by_id(11, l); }

int calculate_damage_aoc(const Pokemon* atk, const Pokemon* def, const Move* move, int* out_crit, int* out_shift) {
    if (!atk || !def || !move) return 1;
    if (move->power == 0) {
        if (out_crit) *out_crit = 0;
        if (out_shift) *out_shift = 0;
        return 0;
    }
    int dmg = (move->power << 1) + atk->attack - def->defense;
    if (dmg < 1) dmg = 1;
    int shift = get_dual_type_shift(move->type, def->type1, def->type2);
    if (out_shift) *out_shift = shift;
    if (shift > 0) dmg <<= shift;
    else if (shift < 0) dmg >>= (-shift);
    if (dmg < 1) dmg = 1;
    int crit = ((rand() & 15) == 0);
    if (out_crit) *out_crit = crit;
    if (crit) dmg <<= 1;
    return dmg;
}

int add_xp(Pokemon* p, int xp_gained) {
    if (p->level >= MAX_LEVEL) return 0;
    p->current_exp += xp_gained;
    int leveled_up = 0;
    while (p->current_exp >= p->max_exp && p->level < MAX_LEVEL) {
        p->current_exp -= p->max_exp;
        p->level++;
        leveled_up = 1;
        p->max_hp += 4; p->current_hp += 4;
        p->attack++; p->defense++; p->agility++; p->battle_agility++;
        p->max_exp = p->level * 10;
    }
    return leveled_up;
}

int use_potion(Pokemon* p) {
    if (is_fainted(p)) return 0;
    int heal = (p->max_hp * 51) >> 7;
    if (heal < 1) heal = 1;
    int old_hp = p->current_hp;
    p->current_hp += heal;
    if (p->current_hp > p->max_hp) p->current_hp = p->max_hp;
    return p->current_hp - old_hp;
}

int use_revive(Pokemon* p) {
    if (!is_fainted(p)) return 0;
    p->current_hp = p->max_hp >> 1;
    if (p->current_hp < 1) p->current_hp = 1;
    return p->current_hp;
}

int can_capture_wild(const Pokemon* wild_p) {
    return (wild_p && !is_fainted(wild_p) && (wild_p->current_hp * 4) < wild_p->max_hp);
}

void init_player_state(PlayerState* s) {
    static const Item INIT_BAG[ITEM_TOTAL_TYPES] = {
        { ITEM_POKEBOLA, "Capsula AOC", "Captura selvagem se HP*4 < HP_max", 5,  30 },
        { ITEM_POCAO,    "Pocao",       "Cura 40% do HP maximo",             2,  50 },
        { ITEM_REVIVE,   "Revive",      "Revive com metade do HP",           0, 150 }
    };
    memset(s, 0, sizeof(PlayerState));
    s->credits = 500;
    s->team_count = 1;
    s->team[0] = create_bearso(5);
    memcpy(s->bag, INIT_BAG, sizeof(INIT_BAG));
}
