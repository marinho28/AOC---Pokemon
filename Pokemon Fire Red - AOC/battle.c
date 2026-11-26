#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#define SLEEP_MS(ms) Sleep(ms)
#else
#include <unistd.h>
#define SLEEP_MS(ms) usleep((ms) * 1000)
#endif

#include "battle.h"

static void wait_for_player(void) {
    printf(" [Pressione Enter para continuar...]");
    fflush(stdout);
    int c;
    while ((c = getchar()) != '\n' && c != EOF) {}
}

static void print_hp_bar(int current, int max, int bar_width) {
    if (current < 0) current = 0;
    float ratio = (max > 0) ? ((float)current / (float)max) : 0.0f;
    int filled = (int)(ratio * bar_width);

    printf("[");
    for (int i = 0; i < bar_width; i++) {
        if (i < filled) printf("=");
        else printf(" ");
    }
    printf("] %3d/%3d", current, max);
}

static void render_battle_screen(const Pokemon* player, const Pokemon* enemy) {
    printf("\n");
    printf("==============================================================\n");
    printf("           BATALHA DE LOLOMONS (REGRAS AOC / Lolomon)         \n");
    printf("==============================================================\n");
    
    // Inimigo
    printf("  OPONENTE: %-14s Lv. %-2d  Tipo: %s", enemy->name, enemy->level, get_type_name(enemy->type1));
    if (enemy->type2 != TYPE_NONE) {
        printf("/%s", get_type_name(enemy->type2));
    }
    printf(" | Agi: %d\n  HP: ", enemy->battle_agility);
    print_hp_bar(enemy->current_hp, enemy->max_hp, 20);
    printf("\n");
    printf("--------------------------------------------------------------\n");
    
    // Jogador
    printf("  VOCE:     %-14s Lv. %-2d  Tipo: %s", player->name, player->level, get_type_name(player->type1));
    if (player->type2 != TYPE_NONE) {
        printf("/%s", get_type_name(player->type2));
    }
    printf(" | Agi: %d\n  HP: ", player->battle_agility);
    print_hp_bar(player->current_hp, player->max_hp, 20);
    printf("\n");
    printf("==============================================================\n");
}

static int ai_choose_move(const Pokemon* enemy) {
    int valid[MAX_MOVES];
    int count = 0;

    // A IA tenta escolher entre os 3 primeiros golpes se estiverem desbloqueados e com PP
    for (int i = 0; i < enemy->num_moves - 1; i++) {
        if (can_use_move(&enemy->moves[i], enemy->level)) {
            valid[count++] = i;
        }
    }

    if (count == 0) return enemy->num_moves - 1; // Sem PP nos 3 primeiros: usa o 4° golpe (Esforço)
    return valid[rand() % count];
}

static void execute_attack(Pokemon* attacker, Pokemon* defender, int move_index) {
    Move move;
    if (move_index >= 0 && move_index < attacker->num_moves && can_use_move(&attacker->moves[move_index], attacker->level)) {
        move = attacker->moves[move_index];
        consume_move_pp(&attacker->moves[move_index]);
    } else {
        move = get_struggle_move(); // Esforço (Poder 3, PP infinito)
    }

    printf("\n > %s usou %s!\n", attacker->name, move.name);
    SLEEP_MS(500);

    // Efeitos de Agilidade (Maratona / Espreguiçar)
    if (move.effect == EFFECT_BOOST_AGILITY_SELF) {
        attacker->battle_agility += 3;
        printf(" > A agilidade de %s subiu!\n", attacker->name);
        return;
    } else if (move.effect == EFFECT_DROP_AGILITY_TARGET) {
        defender->battle_agility -= 3;
        if (defender->battle_agility < 1) defender->battle_agility = 1;
        printf(" > A agilidade de %s caiu!\n", defender->name);
        return;
    }

    // Cálculo do dano oficial do grupo
    int is_crit = 0;
    int shift = 0;
    int damage = calculate_damage_aoc(attacker, defender, &move, &is_crit, &shift);

    defender->current_hp -= damage;
    if (defender->current_hp < 0) defender->current_hp = 0;

    if (is_crit) {
        printf(" > Acerto critico! (Dano dobrado por shift << 1)\n");
    }

    if (shift > 0) {
        printf(" > Foi super efetivo! (Vantagem de tipo: << %d)\n", shift);
    } else if (shift < 0) {
        printf(" > Nao foi muito efetivo... (Resistencia de tipo: >> %d)\n", -shift);
    }

    printf(" > %s sofreu %d de dano! (HP restante: %d/%d)\n", 
           defender->name, damage, defender->current_hp, defender->max_hp);

    SLEEP_MS(400);
}

void start_battle(Pokemon* player_mon, Pokemon* enemy_mon) {
    printf("\n==============================================================\n");
    printf(" Um %s selvagem apareceu!\n", enemy_mon->name);
    printf(" Vai, %s!\n", player_mon->name);
    printf("==============================================================\n");
    wait_for_player();

    // Reset agilidade de combate
    player_mon->battle_agility = player_mon->agility;
    enemy_mon->battle_agility = enemy_mon->agility;

    int turn = 1;
    PlayerState state;
    init_player_state(&state);

    while (!is_fainted(player_mon) && !is_fainted(enemy_mon)) {
        render_battle_screen(player_mon, enemy_mon);

        printf(" O que %s vai fazer?\n", player_mon->name);
        printf(" [1] LUTAR\n");
        printf(" [2] MOCHILA (Pocao: %d, Revive: %d, Capsula AOC: %d)\n", 
               state.bag[ITEM_POCAO].count, state.bag[ITEM_REVIVE].count, state.bag[ITEM_POKEBOLA].count);
        printf(" [3] CAPTURAR (Usar Capsula AOC se HP*4 < HP_max)\n");
        printf(" [4] FUGIR\n");
        printf(" Escolha uma opcao: ");

        int main_choice = 0;
        if (scanf("%d", &main_choice) != 1) {
            while (getchar() != '\n');
            continue;
        }

        if (main_choice == 4) {
            printf("\n > Voce fugiu em seguranca da batalha selvagem!\n");
            return;
        }

        if (main_choice == 3) {
            // Tentativa de Captura com Capsula AOC
            if (state.bag[ITEM_POKEBOLA].count <= 0) {
                printf("\n [!] Voce nao tem mais Capsulas AOC!\n");
                wait_for_player();
                continue;
            }
            state.bag[ITEM_POKEBOLA].count--;
            printf("\n > Voce lancou uma Capsula AOC em %s!\n", enemy_mon->name);
            SLEEP_MS(600);

            if (can_capture_wild(enemy_mon)) {
                printf(" > Gotcha! %s foi capturado com sucesso!\n\n", enemy_mon->name);
                return;
            } else {
                printf(" > Oh nao! O Lolomon escapou da Capsula AOC! Enfrente-o mais um pouco!\n");
                // Turno gasto, inimigo ataca!
                int e_move = ai_choose_move(enemy_mon);
                execute_attack(enemy_mon, player_mon, e_move);
                turn++;
                wait_for_player();
                continue;
            }
        }

        if (main_choice == 2) {
            // Mochila: Poção
            printf("\n --- MOCHILA ---\n");
            printf(" [1] Pocao (Resta: %d) - Cura 40%% HP [(HP_max*51)>>7]\n", state.bag[ITEM_POCAO].count);
            printf(" [0] Voltar\n");
            printf(" Escolha: ");
            int item_ch = 0;
            scanf("%d", &item_ch);
            while (getchar() != '\n');

            if (item_ch == 1 && state.bag[ITEM_POCAO].count > 0) {
                state.bag[ITEM_POCAO].count--;
                int healed = use_potion(player_mon);
                printf("\n > Usou Pocao! %s recuperou %d de HP!\n", player_mon->name, healed);
                // Turno gasto, inimigo ataca
                int e_move = ai_choose_move(enemy_mon);
                execute_attack(enemy_mon, player_mon, e_move);
                turn++;
                wait_for_player();
                continue;
            } else {
                continue;
            }
        }

        if (main_choice != 1) continue;

        // Submenu de Golpes
        int chosen_move = -1;
        while (1) {
            printf("\n --- MOVIMENTOS DE %s (4 Golpes: 3 + Esforco) ---\n", player_mon->name);
            for (int i = 0; i < player_mon->num_moves; i++) {
                Move* m = &player_mon->moves[i];
                int unlocked = is_move_unlocked(m, player_mon->level);
                if (!unlocked) {
                    printf(" [%d] %-18s | [BLOQUEADO - Liberado no Nivel %d]\n", i + 1, m->name, m->learn_level);
                } else if (m->infinite_pp) {
                    printf(" [%d] %-18s | Tipo: %-7s | Pod: %d | PP: INFINITO\n",
                           i + 1, m->name, get_type_name(m->type), m->power);
                } else {
                    printf(" [%d] %-18s | Tipo: %-7s | Pod: %d | PP: %2d/%2d\n",
                           i + 1, m->name, get_type_name(m->type), m->power, m->current_pp, m->max_pp);
                }
            }

            printf(" [0] Voltar\n");
            printf(" Escolha o movimento (0-%d): ", player_mon->num_moves);

            int move_choice = 0;
            if (scanf("%d", &move_choice) != 1) {
                while (getchar() != '\n');
                continue;
            }

            if (move_choice == 0) break;

            if (move_choice >= 1 && move_choice <= player_mon->num_moves) {
                Move* m = &player_mon->moves[move_choice - 1];
                if (!is_move_unlocked(m, player_mon->level)) {
                    printf("\n [!] Esse movimento esta bloqueado ate o nivel %d!\n", m->learn_level);
                    continue;
                }
                if (!m->infinite_pp && m->current_pp <= 0) {
                    printf("\n [!] Esse movimento nao tem mais PP! Use outro ou [4] Esforco!\n");
                    continue;
                }
                chosen_move = move_choice - 1;
                break;
            }
        }

        if (chosen_move == -1) {
            continue; // Voltou
        }

        while (getchar() != '\n'); // Limpa buffer

        int enemy_move = ai_choose_move(enemy_mon);

        printf("\n==================== TURNO %d ====================\n", turn);

        // Ordem do turno pela Agilidade (em empate: o jogador ataca primeiro)
        int player_goes_first = (player_mon->battle_agility >= enemy_mon->battle_agility);

        if (player_goes_first) {
            execute_attack(player_mon, enemy_mon, chosen_move);
            if (!is_fainted(enemy_mon)) {
                execute_attack(enemy_mon, player_mon, enemy_move);
            }
        } else {
            execute_attack(enemy_mon, player_mon, enemy_move);
            if (!is_fainted(player_mon)) {
                execute_attack(player_mon, enemy_mon, chosen_move);
            }
        }

        printf("==================================================\n");

        if (is_fainted(enemy_mon)) {
            printf("\n > O %s inimigo desmaiou!\n", enemy_mon->name);
            int xp = 5 * enemy_mon->level;
            printf(" > %s ganhou %d de EXP (5 x %d)!\n", player_mon->name, xp, enemy_mon->level);
            if (add_xp(player_mon, xp)) {
                printf(" > Subiu para o Nivel %d! (+4 HP, +1 ATQ, +1 DEF, +1 AGI)!\n", player_mon->level);
            }
            printf(" > Voce venceu o combate!\n\n");
            break;
        } else if (is_fainted(player_mon)) {
            printf("\n > Seu %s desmaiou!\n", player_mon->name);
            printf(" > Voce perdeu a batalha... Voltando para a casa da mae!\n\n");
            break;
        }

        turn++;
        wait_for_player();
    }
}
