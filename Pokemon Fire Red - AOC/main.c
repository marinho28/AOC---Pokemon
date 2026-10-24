#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include "pokemon.h"
#include "battle.h"
#include "gui_battle.h"

int main(int argc, char** argv) {
    (void)argv;
    srand((unsigned int)time(NULL));

    // Inicia diretamente o Jogo Completo (Tela Inicial -> Escolha de Inicial -> Mapas -> Batalhas)
    if (argc <= 1) {
        run_gui_game();
        return 0;
    }

    printf("==============================================================\n");
    printf("         SIMULADOR OFICIAL DE BATALHA - AOC POKEMON           \n");
    printf("         (5 Tipos: Normal, Planta, Fogo, Agua, Terra)         \n");
    printf("==============================================================\n\n");

    static int fixed_encounter_done = 0;

    int option = 0;
    while (1) {
        printf("Selecione o modo de batalha que deseja jogar:\n");
        printf(" [1] ENCONTRO FIXO NO BOSQUE: Criatura Mista (Rosaldo ou Nimbus) [Lv 5]\n");
        printf(" [2] BOSQUE SELVAGEM (Gramado): Rabito, Trincaco ou Giralolo [Lv 5]\n");
        printf(" [3] DESAFIO DO GINASIO DE TERRA: Treinador de Terra (Rocky ou Richterino) [Lv 8]\n");
        printf(" [4] DUELO DOS INICIAIS: Bearso vs Lavitite ou Tubarina [Lv 5]\n");
        printf(" [5] BATALHA PERSONALIZADA: Escolha Livre entre as 10 Criaturas (Lv 5 a 12)\n");
        printf(" [6] MODO TEXTO / TERMINAL (Simulacao Assembly de Baixo Nivel)\n");
        printf(" [7] JOGO COMPLETO (Tela Inicial + Vila + Bosque + Cidade + Ginasio)\n");
        printf(" [0] Sair do Jogo\n");
        printf("Escolha uma opcao: ");

        if (scanf("%d", &option) != 1) {
            while (getchar() != '\n');
            printf("\nOpcao invalida!\n\n");
            continue;
        }

        while (getchar() != '\n'); // Limpa buffer

        if (option == 0) {
            printf("\nObrigado por testar o sistema de combate AOC!\n");
            break;
        }

        Pokemon player = create_bearso(5);
        Pokemon enemy;

        switch (option) {
            case 1: {
                if (fixed_encounter_done) {
                    printf("\n [!] O encontro fixo do bosque ja foi realizado nesta sessao!\n");
                    printf("     Deseja forcar outro encontro? [1] Sim  [2] Nao: ");
                    int fch = 2;
                    scanf("%d", &fch);
                    while (getchar() != '\n');
                    if (fch != 1) break;
                }

                // Sorteia uma das 2 mistas do Encontro Fixo (7: Rosaldo [Normal/Planta] ou 8: Nimbus [Normal/Agua])
                int pick = (rand() % 2 == 0) ? 7 : 8;
                enemy = create_creature_by_id(pick, 5);
                printf("\n>>> Abrindo Encontro Fixo no Bosque com %s (%s)!\n", 
                       enemy.name, (pick == 7) ? "Normal/Planta" : "Normal/Agua");
                fixed_encounter_done = 1;

                run_gui_battle_wild(player, enemy, BG_FOREST, 1);
                break;
            }

            case 2: {
                // Sorteia criatura selvagem do gramado (4: Rabito, 5: Trincaco, 6: Giralolo)
                int wild_id = 4 + (rand() % 3);
                int lvl = 5 + (rand() % 2); // Lv 5 ou 6
                enemy = create_creature_by_id(wild_id, lvl);
                printf("\n>>> Abrindo Bosque Selvagem contra %s selvagem (Nivel %d)!\n", enemy.name, enemy.level);

                run_gui_battle_wild(player, enemy, BG_FIELD, 1);
                break;
            }

            case 3: {
                // Ginásio de Terra (9: Rocky ou 10: Richterino)
                int gym_id = (rand() % 2 == 0) ? 9 : 10;
                enemy = create_creature_by_id(gym_id, 8); // Lv 8
                player = create_bearso(8); // Jogador nivelado no ginásio

                printf("\n>>> Desafio Oficial do Ginasio de Terra contra %s (Nivel 8)!\n", enemy.name);
                run_gui_battle_wild(player, enemy, BG_GYM, 0); // is_wild = 0 (batalha de treinador, sem fuga/captura)
                break;
            }

            case 4: {
                // Duelo de iniciais: Bearso (Planta) vs Lavitite (Fogo) ou Tubarina (Água)
                int starter_e = (rand() % 2 == 0) ? 2 : 3;
                enemy = create_creature_by_id(starter_e, 5);
                printf("\n>>> Duelo de Iniciais: Bearso (Planta) vs %s (%s)!\n", 
                       enemy.name, (starter_e == 2) ? "Fogo" : "Agua");

                BattleBackground bg = (starter_e == 2) ? BG_MOUNTAIN : BG_LAKE;
                run_gui_battle_wild(player, enemy, bg, 0);
                break;
            }

            case 5: {
                int p_choice = 1, e_choice = 2, level = 5, bg_choice = 1;
                printf("\n--- ESCOLHA SUA CRIATURA (1 a 11) ---\n");
                printf(" Lab (Iniciais):   [1] Bearso (Planta)      [2] Lavitite (Fogo)    [3] Tubarina (Agua)\n");
                printf(" Bosque (Gramado): [4] Rabito (Normal/Terra)[5] Trincaco (Normal)  [6] Giralolo (Normal)\n");
                printf(" Bosque (Fixo):    [7] Rosaldo (Norm/Planta)[8] Nimbus (Norm/Agua) [11] Sparkie (Eletrico)\n");
                printf(" Ginasio (Terra):  [9] Rocky (Terra)        [10] Richterino (Terra)\n");
                printf("Opcao: ");
                scanf("%d", &p_choice);

                printf("Escolha o nivel da sua criatura (5 a 12): ");
                scanf("%d", &level);
                if (level < 5) level = 5;
                if (level > 12) level = 12;

                printf("\n--- ESCOLHA A CRIATURA OPONENTE (1 a 11) ---\n");
                printf("Opcao: ");
                scanf("%d", &e_choice);

                int e_level = 5;
                printf("Escolha o nivel do oponente (5 a 12): ");
                scanf("%d", &e_level);
                if (e_level < 5) e_level = 5;
                if (e_level > 12) e_level = 12;

                printf("\n--- CENARIO DE BATALHA ---\n");
                printf(" [1] Ginasio de Terra Oficial\n");
                printf(" [2] Lago Sereno (Vitorias-regias)\n");
                printf(" [3] Bosque Mistico (Viridian)\n");
                printf(" [4] Cume de Montanha\n");
                printf(" [5] Caverna de Cristais\n");
                printf(" [6] Campo Aberto / Gramados do Bosque\n");
                printf("Opcao: ");
                scanf("%d", &bg_choice);
                while (getchar() != '\n');

                BattleBackground bg = BG_GYM;
                if (bg_choice == 2) bg = BG_LAKE;
                else if (bg_choice == 3) bg = BG_FOREST;
                else if (bg_choice == 4) bg = BG_MOUNTAIN;
                else if (bg_choice == 5) bg = BG_CAVE;
                else if (bg_choice == 6) bg = BG_FIELD;

                player = create_creature_by_id(p_choice, level);
                enemy = create_creature_by_id(e_choice, e_level);

                int is_wild = (bg != BG_GYM);
                printf("\n>>> Abrindo Batalha Grafica Personalizada (%s vs %s)...\n", player.name, enemy.name);
                run_gui_battle_wild(player, enemy, bg, is_wild);
                break;
            }

            case 6: {
                printf("\n--- MODO TEXTO (TESTE DE FORMULAS ASSEMBLY) ---\n");
                player = create_bearso(5);
                enemy = create_creature_by_id(4, 5); // Rabito
                start_battle(&player, &enemy);
                break;
            }

            case 7: {
                run_gui_game();
                break;
            }

            default:
                printf("\nOpcao inexistente!\n\n");
                break;
        }

        printf("\nDeseja iniciar outro duelo?\n\n");
    }

    return 0;
}
