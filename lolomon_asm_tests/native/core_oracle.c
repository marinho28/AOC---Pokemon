/*
 * Self-contained 32-bit mingw32 C-ABI oracle test binary for Lolomon core modules (F1-F4).
 * Zero -I dependency on Pokemon Fire Red - AOC or lolomon_asm; compiles identically against
 * RefDir/types.c + RefDir/pokemon.c (-Mode cref) or TargetDir/types.o + TargetDir/pokemon.o (-Mode asm).
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stddef.h>

#define MAX_MOVES 4
#define MAX_TEAM  6
#define MAX_LEVEL 12
#define INITIAL_LEVEL 5

typedef enum {
    TYPE_NONE = 0,
    TYPE_NORMAL = 1,
    TYPE_PLANTA = 2,
    TYPE_FOGO = 3,
    TYPE_AGUA = 4,
    TYPE_TERRA = 5,
    TYPE_ELETRICO = 6,
    TYPE_LENDARIO = 7,
    TYPE_COUNT = 8
} PokemonType;

typedef enum {
    EFFECT_NONE = 0,
    EFFECT_BOOST_AGILITY_SELF,
    EFFECT_DROP_AGILITY_TARGET
} MoveEffect;

typedef struct {
    int id;
    char name[32];
    PokemonType type;
    int power;
    int current_pp;
    int max_pp;
    int infinite_pp;
    int learn_level;
    MoveEffect effect;
    char description[96];
} Move;

typedef struct {
    int id;
    char name[32];
    PokemonType type1;
    PokemonType type2;
    int level;
    char gender;

    int max_hp;
    int current_hp;
    int attack;
    int defense;
    int agility;
    int battle_agility;

    int current_exp;
    int max_exp;

    Move moves[MAX_MOVES];
    int num_moves;

    int sprite_id;
} Pokemon;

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
    int credits;
    Item bag[ITEM_TOTAL_TYPES];
} PlayerState;

/* Compile-time 32-bit mingw32 ABI struct size assertions */
typedef char abi_chk_type[sizeof(PokemonType) == 4 ? 1 : -1];
typedef char abi_chk_eff[sizeof(MoveEffect) == 4 ? 1 : -1];
typedef char abi_chk_itype[sizeof(ItemType) == 4 ? 1 : -1];
typedef char abi_chk_move[sizeof(Move) == 160 ? 1 : -1];
typedef char abi_chk_poke[sizeof(Pokemon) == 732 ? 1 : -1];
typedef char abi_chk_item[sizeof(Item) == 108 ? 1 : -1];
typedef char abi_chk_ps[sizeof(PlayerState) == 4728 ? 1 : -1];

/* External symbols from types.c / types.s (4 symbols) */
extern const char* get_type_name(PokemonType type);
extern int get_type_relation(PokemonType attack_type, PokemonType defense_type);
extern int get_dual_type_shift(PokemonType attack_type, PokemonType def_type1, PokemonType def_type2);
extern unsigned long get_type_color(PokemonType type);

/* External symbols from pokemon.c / pokemon.s (25 symbols) */
extern Move get_move_by_id(int id);
extern Move get_struggle_move(void);
extern int is_move_unlocked(const Move* m, int level);
extern int can_use_move(const Move* m, int level);
extern void consume_move_pp(Move* m);
extern void add_move(Pokemon* p, Move move);
extern int is_fainted(const Pokemon* p);
extern int calculate_damage_aoc(const Pokemon* attacker, const Pokemon* defender, const Move* move, int* out_crit, int* out_shift);
extern int add_xp(Pokemon* p, int xp_gained);
extern int use_potion(Pokemon* p);
extern int use_revive(Pokemon* p);
extern int can_capture_wild(const Pokemon* wild_p);
extern void init_player_state(PlayerState* state);

extern Pokemon create_bearso(int level);
extern Pokemon create_lavitite(int level);
extern Pokemon create_tubarina(int level);
extern Pokemon create_rabito(int level);
extern Pokemon create_trincaco(int level);
extern Pokemon create_giralolo(int level);
extern Pokemon create_rosaldo(int level);
extern Pokemon create_nimbus(int level);
extern Pokemon create_rocky(int level);
extern Pokemon create_richterino(int level);
extern Pokemon create_sparkie(int level);
extern Pokemon create_creature_by_id(int id, int level);

static int check_offset(const char* name, size_t actual, size_t expected) {
    if (actual != expected) {
        fprintf(stderr, "ABI_OFFSET_MISMATCH %s: actual=%u expected=%u\n",
                name, (unsigned)actual, (unsigned)expected);
        return 0;
    }
    return 1;
}

static int cmd_abi(void) {
    int ok = 1;
    ok &= check_offset("sizeof(Move)", sizeof(Move), 160);
    ok &= check_offset("Move.id", offsetof(Move, id), 0);
    ok &= check_offset("Move.name", offsetof(Move, name), 4);
    ok &= check_offset("Move.type", offsetof(Move, type), 36);
    ok &= check_offset("Move.power", offsetof(Move, power), 40);
    ok &= check_offset("Move.current_pp", offsetof(Move, current_pp), 44);
    ok &= check_offset("Move.max_pp", offsetof(Move, max_pp), 48);
    ok &= check_offset("Move.infinite_pp", offsetof(Move, infinite_pp), 52);
    ok &= check_offset("Move.learn_level", offsetof(Move, learn_level), 56);
    ok &= check_offset("Move.effect", offsetof(Move, effect), 60);
    ok &= check_offset("Move.description", offsetof(Move, description), 64);

    ok &= check_offset("sizeof(Pokemon)", sizeof(Pokemon), 732);
    ok &= check_offset("Pokemon.id", offsetof(Pokemon, id), 0);
    ok &= check_offset("Pokemon.name", offsetof(Pokemon, name), 4);
    ok &= check_offset("Pokemon.type1", offsetof(Pokemon, type1), 36);
    ok &= check_offset("Pokemon.type2", offsetof(Pokemon, type2), 40);
    ok &= check_offset("Pokemon.level", offsetof(Pokemon, level), 44);
    ok &= check_offset("Pokemon.gender", offsetof(Pokemon, gender), 48);
    ok &= check_offset("Pokemon.max_hp", offsetof(Pokemon, max_hp), 52);
    ok &= check_offset("Pokemon.current_hp", offsetof(Pokemon, current_hp), 56);
    ok &= check_offset("Pokemon.attack", offsetof(Pokemon, attack), 60);
    ok &= check_offset("Pokemon.defense", offsetof(Pokemon, defense), 64);
    ok &= check_offset("Pokemon.agility", offsetof(Pokemon, agility), 68);
    ok &= check_offset("Pokemon.battle_agility", offsetof(Pokemon, battle_agility), 72);
    ok &= check_offset("Pokemon.current_exp", offsetof(Pokemon, current_exp), 76);
    ok &= check_offset("Pokemon.max_exp", offsetof(Pokemon, max_exp), 80);
    ok &= check_offset("Pokemon.moves", offsetof(Pokemon, moves), 84);
    ok &= check_offset("Pokemon.num_moves", offsetof(Pokemon, num_moves), 724);
    ok &= check_offset("Pokemon.sprite_id", offsetof(Pokemon, sprite_id), 728);

    ok &= check_offset("sizeof(Item)", sizeof(Item), 108);
    ok &= check_offset("Item.type", offsetof(Item, type), 0);
    ok &= check_offset("Item.name", offsetof(Item, name), 4);
    ok &= check_offset("Item.description", offsetof(Item, description), 36);
    ok &= check_offset("Item.count", offsetof(Item, count), 100);
    ok &= check_offset("Item.price", offsetof(Item, price), 104);

    ok &= check_offset("sizeof(PlayerState)", sizeof(PlayerState), 4728);
    ok &= check_offset("PlayerState.team", offsetof(PlayerState, team), 0);
    ok &= check_offset("PlayerState.team_count", offsetof(PlayerState, team_count), 4392);
    ok &= check_offset("PlayerState.active_idx", offsetof(PlayerState, active_idx), 4396);
    ok &= check_offset("PlayerState.credits", offsetof(PlayerState, credits), 4400);
    ok &= check_offset("PlayerState.bag", offsetof(PlayerState, bag), 4404);

    if (!ok) return 1;
    printf("ABI_OK\n");
    return 0;
}

static void print_move_line(const Move* m) {
    int desc_nonempty = (strlen(m->description) > 0) ? 1 : 0;
    printf("%d|%s|%d|%d|%d|%d|%d|%d|%d|%d\n",
           m->id, m->name, (int)m->type, m->power, m->current_pp, m->max_pp,
           m->infinite_pp, m->learn_level, (int)m->effect, desc_nonempty);
}

static Pokemon call_factory_by_id(int id, int level) {
    switch (id) {
        case 1:  return create_bearso(level);
        case 2:  return create_lavitite(level);
        case 3:  return create_tubarina(level);
        case 4:  return create_rabito(level);
        case 5:  return create_trincaco(level);
        case 6:  return create_giralolo(level);
        case 7:  return create_rosaldo(level);
        case 8:  return create_nimbus(level);
        case 9:  return create_rocky(level);
        case 10: return create_richterino(level);
        case 11: return create_sparkie(level);
        default: return create_creature_by_id(id, level);
    }
}

int main(int argc, char** argv) {
    if (argc < 3 || strcmp(argv[1], "--test") != 0) {
        fprintf(stderr, "Usage: %s --test <subcommand> [args...]\n", argc > 0 ? argv[0] : "core_oracle");
        return 2;
    }

    const char* cmd = argv[2];

    if (strcmp(cmd, "abi") == 0) {
        return cmd_abi();
    }

    if (strcmp(cmd, "f1_matrix_all") == 0) {
        int a, d;
        for (a = 0; a < 8; a++) {
            printf("%d:", a);
            for (d = 0; d < 8; d++) {
                printf("%d%s", get_type_relation((PokemonType)a, (PokemonType)d), (d == 7) ? "" : ",");
            }
            printf("\n");
        }
        return 0;
    }

    if (strcmp(cmd, "f1_name_color") == 0) {
        int t;
        const char* name;
        unsigned long col;
        if (argc < 4) return 2;
        t = atoi(argv[3]);
        name = get_type_name((PokemonType)t);
        col = get_type_color((PokemonType)t);
        printf("%s|0x%08lX\n", name ? name : "", col);
        return 0;
    }

    if (strcmp(cmd, "f1_relation") == 0) {
        int a, d;
        if (argc < 5) return 2;
        a = atoi(argv[3]);
        d = atoi(argv[4]);
        printf("%d\n", get_type_relation((PokemonType)a, (PokemonType)d));
        return 0;
    }

    if (strcmp(cmd, "f1_dual") == 0) {
        int a, d1, d2;
        if (argc < 6) return 2;
        a = atoi(argv[3]);
        d1 = atoi(argv[4]);
        d2 = atoi(argv[5]);
        printf("%d\n", get_dual_type_shift((PokemonType)a, (PokemonType)d1, (PokemonType)d2));
        return 0;
    }

    if (strcmp(cmd, "f2_move") == 0) {
        int id;
        Move m;
        if (argc < 4) return 2;
        id = atoi(argv[3]);
        m = get_move_by_id(id);
        print_move_line(&m);
        return 0;
    }

    if (strcmp(cmd, "f2_struggle") == 0) {
        Move m = get_struggle_move();
        print_move_line(&m);
        return 0;
    }

    if (strcmp(cmd, "f2_species") == 0) {
        int id, level;
        Pokemon p;
        char g;
        if (argc < 5) return 2;
        id = atoi(argv[3]);
        level = atoi(argv[4]);
        p = create_creature_by_id(id, level);
        g = p.gender ? p.gender : '?';
        printf("%d|%s|%d|%d|%d|%c|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d,%d,%d,%d\n",
               p.id, p.name, (int)p.type1, (int)p.type2, p.level, g,
               p.max_hp, p.current_hp, p.attack, p.defense, p.agility, p.battle_agility,
               p.current_exp, p.max_exp, p.num_moves, p.sprite_id,
               p.moves[0].id, p.moves[1].id, p.moves[2].id, p.moves[3].id);
        return 0;
    }

    if (strcmp(cmd, "f2_factory_parity") == 0) {
        int id, level;
        Pokemon a, b;
        if (argc < 5) return 2;
        id = atoi(argv[3]);
        level = atoi(argv[4]);
        a = call_factory_by_id(id, level);
        b = create_creature_by_id(id, level);
        if (memcmp(&a, &b, sizeof(Pokemon)) != 0) {
            fprintf(stderr, "Factory parity mismatch for id=%d level=%d\n", id, level);
            return 1;
        }
        printf("MATCH\n");
        return 0;
    }

    if (strcmp(cmd, "f2_add_move") == 0) {
        int init_count, move_id, i;
        Pokemon p;
        Move m;
        if (argc < 5) return 2;
        init_count = atoi(argv[3]);
        move_id = atoi(argv[4]);
        memset(&p, 0, sizeof(p));
        p.num_moves = init_count;
        for (i = 0; i < init_count && i < MAX_MOVES; i++) {
            p.moves[i].id = 99;
        }
        m = get_move_by_id(move_id);
        add_move(&p, m);
        printf("%d|%d|%d\n", p.num_moves,
               (p.num_moves > 0 && p.num_moves <= MAX_MOVES) ? p.moves[p.num_moves - 1].id : -1,
               p.moves[3].id);
        return 0;
    }

    if (strcmp(cmd, "f2_move_pp") == 0) {
        int move_id, level, consume_n, i, u0, c0, pp_after, c1;
        Move m;
        if (argc < 6) return 2;
        move_id = atoi(argv[3]);
        level = atoi(argv[4]);
        consume_n = atoi(argv[5]);
        m = get_move_by_id(move_id);
        u0 = is_move_unlocked(&m, level);
        c0 = can_use_move(&m, level);
        for (i = 0; i < consume_n; i++) {
            consume_move_pp(&m);
        }
        pp_after = m.current_pp;
        c1 = can_use_move(&m, level);
        printf("%d|%d|%d|%d\n", u0, c0, pp_after, c1);
        return 0;
    }

    if (strcmp(cmd, "f2_null_safety") == 0) {
        int u_null = is_move_unlocked(NULL, 5);
        int c_null = can_use_move(NULL, 5);
        consume_move_pp(NULL);
        printf("%d|%d\n", u_null, c_null);
        return 0;
    }

    if (strcmp(cmd, "f3_damage") == 0) {
        int atk_id, atk_lvl, def_id, def_lvl, move_id, seed;
        int crit = -1, shift = -99, dmg;
        Pokemon atk, def;
        Move m;
        if (argc < 9) return 2;
        atk_id  = atoi(argv[3]);
        atk_lvl = atoi(argv[4]);
        def_id  = atoi(argv[5]);
        def_lvl = atoi(argv[6]);
        move_id = atoi(argv[7]);
        seed    = atoi(argv[8]);
        atk = create_creature_by_id(atk_id, atk_lvl);
        def = create_creature_by_id(def_id, def_lvl);
        m   = get_move_by_id(move_id);
        srand((unsigned)seed);
        dmg = calculate_damage_aoc(&atk, &def, &m, &crit, &shift);
        printf("%d|%d|%d\n", dmg, crit, shift);
        return 0;
    }

    if (strcmp(cmd, "f3_damage_custom") == 0) {
        int atq, def_v, t1, t2, mtype, mpow, seed;
        int crit = -1, shift = -99, dmg;
        Pokemon atk, def;
        Move m;
        if (argc < 10) return 2;
        atq   = atoi(argv[3]);
        def_v = atoi(argv[4]);
        t1    = atoi(argv[5]);
        t2    = atoi(argv[6]);
        mtype = atoi(argv[7]);
        mpow  = atoi(argv[8]);
        seed  = atoi(argv[9]);
        memset(&atk, 0, sizeof(atk));
        memset(&def, 0, sizeof(def));
        memset(&m, 0, sizeof(m));
        atk.attack = atq;
        def.defense = def_v;
        def.type1 = (PokemonType)t1;
        def.type2 = (PokemonType)t2;
        m.type = (PokemonType)mtype;
        m.power = mpow;
        srand((unsigned)seed);
        dmg = calculate_damage_aoc(&atk, &def, &m, &crit, &shift);
        printf("%d|%d|%d\n", dmg, crit, shift);
        return 0;
    }

    if (strcmp(cmd, "f3_damage_nulls") == 0) {
        Pokemon a = create_bearso(5);
        Pokemon d = create_trincaco(5);
        Move m = get_move_by_id(2);
        int c = 0, s = 0;
        int r1 = calculate_damage_aoc(NULL, &d, &m, &c, &s);
        int r2 = calculate_damage_aoc(&a, NULL, &m, &c, &s);
        int r3 = calculate_damage_aoc(&a, &d, NULL, &c, &s);
        int r_outnull;
        srand(0);
        r_outnull = calculate_damage_aoc(&a, &d, &m, NULL, NULL);
        printf("%d|%d|%d|%d\n", r1, r2, r3, r_outnull);
        return 0;
    }

    if (strcmp(cmd, "f3_crit_stats") == 0) {
        int seed, trials, i, crit_count = 0;
        Pokemon a = create_bearso(5);
        Pokemon d = create_trincaco(5);
        Move m = get_move_by_id(2);
        if (argc < 5) return 2;
        seed = atoi(argv[3]);
        trials = atoi(argv[4]);
        srand((unsigned)seed);
        for (i = 0; i < trials; i++) {
            int crit = 0, shift = 0;
            calculate_damage_aoc(&a, &d, &m, &crit, &shift);
            if (crit == 1) crit_count++;
        }
        printf("%d|%d\n", crit_count, trials);
        return 0;
    }

    if (strcmp(cmd, "f4_xp") == 0) {
        int id, start_lvl, start_exp, xp_gain, ret;
        Pokemon p;
        if (argc < 7) return 2;
        id = atoi(argv[3]);
        start_lvl = atoi(argv[4]);
        start_exp = atoi(argv[5]);
        xp_gain = atoi(argv[6]);
        p = create_creature_by_id(id, start_lvl);
        p.current_exp = start_exp;
        ret = add_xp(&p, xp_gain);
        printf("%d|%d|%d|%d|%d|%d|%d|%d|%d|%d\n",
               ret, p.level, p.current_exp, p.max_exp,
               p.max_hp, p.current_hp, p.attack, p.defense, p.agility, p.battle_agility);
        return 0;
    }

    if (strcmp(cmd, "f4_potion") == 0) {
        int id, lvl, start_hp, ret;
        Pokemon p;
        if (argc < 6) return 2;
        id = atoi(argv[3]);
        lvl = atoi(argv[4]);
        start_hp = atoi(argv[5]);
        p = create_creature_by_id(id, lvl);
        if (argc >= 7) {
            p.max_hp = atoi(argv[6]);
        }
        p.current_hp = start_hp;
        ret = use_potion(&p);
        printf("%d|%d|%d|%d\n", ret, p.current_hp, p.max_hp, is_fainted(&p));
        return 0;
    }

    if (strcmp(cmd, "f4_revive") == 0) {
        int id, lvl, start_hp, ret;
        Pokemon p;
        if (argc < 6) return 2;
        id = atoi(argv[3]);
        lvl = atoi(argv[4]);
        start_hp = atoi(argv[5]);
        p = create_creature_by_id(id, lvl);
        if (argc >= 7) {
            p.max_hp = atoi(argv[6]);
        }
        p.current_hp = start_hp;
        ret = use_revive(&p);
        printf("%d|%d|%d|%d\n", ret, p.current_hp, p.max_hp, is_fainted(&p));
        return 0;
    }

    if (strcmp(cmd, "f4_capture") == 0) {
        int max_hp, cur_hp, null_flag = 0, ret, fainted_or_neg1;
        Pokemon p;
        if (argc < 5) return 2;
        max_hp = atoi(argv[3]);
        cur_hp = atoi(argv[4]);
        if (argc >= 6) null_flag = atoi(argv[5]);
        memset(&p, 0, sizeof(p));
        p.max_hp = max_hp;
        p.current_hp = cur_hp;
        if (null_flag == 1) {
            ret = can_capture_wild(NULL);
            fainted_or_neg1 = -1;
        }
        else {
            ret = can_capture_wild(&p);
            fainted_or_neg1 = is_fainted(&p);
        }
        printf("%d|%d\n", ret, fainted_or_neg1);
        return 0;
    }

    if (strcmp(cmd, "f4_init_player") == 0) {
        PlayerState ps;
        Pokemon bearso;
        int team_ok, zero_pad_ok = 1;
        const unsigned char* tail_ptr;
        size_t i;
        memset(&ps, 0xAA, sizeof(ps));
        init_player_state(&ps);
        bearso = create_bearso(5);
        team_ok = (memcmp(&ps.team[0], &bearso, sizeof(Pokemon)) == 0) ? 1 : 0;
        tail_ptr = (const unsigned char*)&ps.team[1];
        for (i = 0; i < sizeof(Pokemon) * (MAX_TEAM - 1); i++) {
            if (tail_ptr[i] != 0) {
                zero_pad_ok = 0;
                break;
            }
        }
        printf("%d|%d|%d|%d|%d|%d,%s,%d,%d|%d,%s,%d,%d|%d,%s,%d,%d\n",
               team_ok, zero_pad_ok, ps.team_count, ps.active_idx, ps.credits,
               (int)ps.bag[0].type, ps.bag[0].name, ps.bag[0].count, ps.bag[0].price,
               (int)ps.bag[1].type, ps.bag[1].name, ps.bag[1].count, ps.bag[1].price,
               (int)ps.bag[2].type, ps.bag[2].name, ps.bag[2].count, ps.bag[2].price);
        return 0;
    }

    fprintf(stderr, "Unknown --test subcommand: %s\n", cmd);
    return 2;
}
