#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void append_file_content(FILE* out, const char* filepath) {
    FILE* in = fopen(filepath, "r");
    if (!in) {
        printf(" [!] Nao foi possivel abrir: %s\n", filepath);
        return;
    }
    printf(" Mesclando: %s\n", filepath);
    fprintf(out, "\n// ====================================================================\n");
    fprintf(out, "// MODULO: %s\n", filepath);
    fprintf(out, "// ====================================================================\n\n");

    char buffer[4096];
    while (fgets(buffer, sizeof(buffer), in)) {
        fputs(buffer, out);
    }
    fclose(in);
    fprintf(out, "\n");
}

int main(int argc, char** argv) {
    printf("====================================================\n");
    printf("   GERADOR DO ARQUIVO UNICO PARA O CPULATOR ARM     \n");
    printf("====================================================\n");

    // 1. Gera versão FULL com todos os cenários (3.1 MB)
    const char* output_full = "pokemon_game_cpulator_full.s";
    FILE* out_full = fopen(output_full, "w");
    if (out_full) {
        fprintf(out_full, "// ====================================================================\n");
        fprintf(out_full, "// POKEMON FIRE RED - VERSAO FULL EM ARMv7 ASSEMBLY (AOC)\n");
        fprintf(out_full, "// Alvo: CPUlator (Altera DE1-SoC / ARM Cortex-A9)\n");
        fprintf(out_full, "// Video: VGA Pixel Buffer 320x240 RGB565 (0xC8000000)\n");
        fprintf(out_full, "// Entrada: Teclado PS/2 (WASD, Setas, Enter, Espaco) e KEYs da DE1-SoC\n");
        fprintf(out_full, "// ====================================================================\n\n");

        const char* modules[] = {
            "asm/main.s",
            "asm/hardware/hardware.s",
            "asm/graphics/graphics.s",
            "asm/core/core.s",
            "asm/battle/battle.s",
            "asm/overworld/overworld.s",
            "asm/data/data_tables.s",
            "asm/assets/sprites_pokemon.s",
            "asm/assets/sprites_player.s",
            "asm/assets/backgrounds.s"
        };
        for (int i = 0; i < 10; i++) {
            append_file_content(out_full, modules[i]);
        }
        fclose(out_full);
        printf("\n [OK] Versao Full gerada: %s\n", output_full);
    }

    // 2. Gera versão LITE (otimizada para carregamento ultra rápido no navegador, ~600 KB)
    // Extrai apenas bg_forest de backgrounds.s e cria tabela apontando para ele
    FILE* bg_lite = fopen("asm/assets/background_lite.s", "w");
    if (bg_lite) {
        fprintf(bg_lite, "// Cenario de Batalha Otimizado (bg_forest 320x140)\n.data\n\n");
        fprintf(bg_lite, ".global battle_bg_table\n.align 2\nbattle_bg_table:\n");
        for (int i = 0; i < 6; i++) {
            fprintf(bg_lite, "    .word bg_forest\n");
        }
        fprintf(bg_lite, "\n");

        // Lê backgrounds.s até o fim de bg_forest
        FILE* bg_in = fopen("asm/assets/backgrounds.s", "r");
        if (bg_in) {
            char line[1024];
            int copying = 0;
            while (fgets(line, sizeof(line), bg_in)) {
                if (strstr(line, ".global bg_forest")) {
                    copying = 1;
                } else if (strstr(line, ".global bg_mountain")) {
                    copying = 0;
                    break;
                }
                if (copying) {
                    fputs(line, bg_lite);
                }
            }
            fclose(bg_in);
        }
        fclose(bg_lite);
    }

    const char* output_lite = "pokemon_game_cpulator.s";
    FILE* out_lite = fopen(output_lite, "w");
    if (out_lite) {
        fprintf(out_lite, "// ====================================================================\n");
        fprintf(out_lite, "// POKEMON FIRE RED - VERSAO OTIMIZADA PARA O CPULATOR (ARMv7)\n");
        fprintf(out_lite, "// Alvo: CPUlator (Altera DE1-SoC / ARM Cortex-A9)\n");
        fprintf(out_lite, "// Video: VGA Pixel Buffer 320x240 RGB565 (0xC8000000)\n");
        fprintf(out_lite, "// Entrada: Teclado PS/2 (WASD, Setas, Enter, Espaco) e KEYs da DE1-SoC\n");
        fprintf(out_lite, "// ====================================================================\n\n");

        const char* modules_lite[] = {
            "asm/main.s",
            "asm/hardware/hardware.s",
            "asm/graphics/graphics.s",
            "asm/core/core.s",
            "asm/battle/battle.s",
            "asm/overworld/overworld.s",
            "asm/data/data_tables.s",
            "asm/assets/sprites_pokemon.s",
            "asm/assets/sprites_player.s",
            "asm/assets/background_lite.s"
        };
        for (int i = 0; i < 10; i++) {
            append_file_content(out_lite, modules_lite[i]);
        }
        fclose(out_lite);
        printf("\n [OK] Versao Otimizada gerada: %s\n", output_lite);
    }

    return 0;
}
