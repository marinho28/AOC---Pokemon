#define STB_IMAGE_IMPLEMENTATION
#include "../stb_image.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

#define COLOR_KEY_TRANSPARENT 0xF81F // Magenta (R=31, G=0, B=31)

static uint16_t rgba_to_rgb565(uint8_t r, uint8_t g, uint8_t b, uint8_t a) {
    if (a < 128) {
        return COLOR_KEY_TRANSPARENT;
    }
    uint16_t r5 = (r * 31 + 127) / 255;
    uint16_t g6 = (g * 63 + 127) / 255;
    uint16_t b5 = (b * 31 + 127) / 255;
    uint16_t val = (r5 << 11) | (g6 << 5) | b5;
    if (val == COLOR_KEY_TRANSPARENT) {
        val = 0xF81E; // Small tweak to prevent accidental transparency
    }
    return val;
}

// Resizes using nearest neighbor with optional border preservation
static uint16_t* load_and_convert(const char* filepath, int target_w, int target_h) {
    int orig_w, orig_h, channels;
    uint8_t* img = stbi_load(filepath, &orig_w, &orig_h, &channels, 4);
    if (!img) {
        printf(" [!] Erro ao abrir: %s\n", filepath);
        return NULL;
    }

    uint16_t* buffer = (uint16_t*)malloc(target_w * target_h * sizeof(uint16_t));
    if (!buffer) {
        stbi_image_free(img);
        return NULL;
    }

    for (int y = 0; y < target_h; y++) {
        int src_y = (y * orig_h) / target_h;
        for (int x = 0; x < target_w; x++) {
            int src_x = (x * orig_w) / target_w;
            int idx = (src_y * orig_w + src_x) * 4;
            uint8_t r = img[idx + 0];
            uint8_t g = img[idx + 1];
            uint8_t b = img[idx + 2];
            uint8_t a = img[idx + 3];
            buffer[y * target_w + x] = rgba_to_rgb565(r, g, b, a);
        }
    }

    stbi_image_free(img);
    return buffer;
}

static void export_assembly_array(FILE* out, const char* label, const uint16_t* data, int count, int per_line) {
    fprintf(out, ".global %s\n", label);
    fprintf(out, ".align 2\n");
    fprintf(out, "%s:\n", label);
    for (int i = 0; i < count; i++) {
        if (i % per_line == 0) {
            if (i > 0) fprintf(out, "\n");
            fprintf(out, "    .hword ");
        } else {
            fprintf(out, ", ");
        }
        fprintf(out, "0x%04X", data[i]);
    }
    fprintf(out, "\n\n");
}

int main(int argc, char** argv) {
    printf("====================================================\n");
    printf("   CONVERSOR DE ASSETS AOC POKEMON -> RGB565 ARM    \n");
    printf("====================================================\n");

    FILE* asm_sprites = fopen("asm/assets/sprites_pokemon.s", "w");
    if (!asm_sprites) {
        printf("Erro ao criar asm/assets/sprites_pokemon.s\n");
        return 1;
    }
    fprintf(asm_sprites, "// Sprites de Pokemon gerados em RGB565 (48x48)\n");
    fprintf(asm_sprites, "// Cor transparente: 0xF81F (Magenta)\n\n");
    fprintf(asm_sprites, ".data\n\n");

    // Tabela de ponteiros para sprites front e back
    fprintf(asm_sprites, ".global sprite_front_table\n");
    fprintf(asm_sprites, ".global sprite_back_table\n");
    fprintf(asm_sprites, ".align 2\n");
    fprintf(asm_sprites, "sprite_front_table:\n");
    fprintf(asm_sprites, "    .word 0\n"); // index 0 unused
    for (int i = 1; i <= 11; i++) {
        fprintf(asm_sprites, "    .word sprite_front_%d\n", i);
    }
    fprintf(asm_sprites, "\n");

    fprintf(asm_sprites, "sprite_back_table:\n");
    fprintf(asm_sprites, "    .word 0\n"); // index 0 unused
    for (int i = 1; i <= 11; i++) {
        fprintf(asm_sprites, "    .word sprite_back_%d\n", i);
    }
    fprintf(asm_sprites, "\n");

    // Converte os 11 front sprites (48x48)
    for (int i = 1; i <= 11; i++) {
        char path[128];
        snprintf(path, sizeof(path), "assets/sprites/front_%d.png", i);
        uint16_t* pixels = load_and_convert(path, 48, 48);
        if (pixels) {
            char label[64];
            snprintf(label, sizeof(label), "sprite_front_%d", i);
            export_assembly_array(asm_sprites, label, pixels, 48 * 48, 8);
            free(pixels);
            printf("Convertido: %s -> %s (48x48)\n", path, label);
        }
    }

    // Converte os 11 back sprites (48x48)
    for (int i = 1; i <= 11; i++) {
        char path[128];
        snprintf(path, sizeof(path), "assets/sprites/back_%d.png", i);
        uint16_t* pixels = load_and_convert(path, 48, 48);
        if (pixels) {
            char label[64];
            snprintf(label, sizeof(label), "sprite_back_%d", i);
            export_assembly_array(asm_sprites, label, pixels, 48 * 48, 8);
            free(pixels);
            printf("Convertido: %s -> %s (48x48)\n", path, label);
        }
    }
    fclose(asm_sprites);

    // Converte o sprite do jogador no Overworld (16x16 em 4 direcoes)
    FILE* asm_player = fopen("asm/assets/sprites_player.s", "w");
    if (asm_player) {
        fprintf(asm_player, "// Sprites do Protagonista (16x16)\n.data\n\n");
        const char* dirs[] = {"down", "up", "left", "right"};
        for (int d = 0; d < 4; d++) {
            char path[128];
            snprintf(path, sizeof(path), "assets/sprites/player_%s.png", dirs[d]);
            uint16_t* pixels = load_and_convert(path, 16, 16);
            if (pixels) {
                char label[64];
                snprintf(label, sizeof(label), "sprite_player_%s", dirs[d]);
                export_assembly_array(asm_player, label, pixels, 16 * 16, 8);
                free(pixels);
                printf("Convertido: %s -> %s (16x16)\n", path, label);
            }
        }
        fclose(asm_player);
    }

    // Converte cenários de batalha (320x140)
    FILE* asm_bg = fopen("asm/assets/backgrounds.s", "w");
    if (asm_bg) {
        fprintf(asm_bg, "// Cenarios de Batalha (320x140)\n.data\n\n");
        const char* bgs[] = {
            "assets/backgrounds/field.png",
            "assets/backgrounds/lake.jpg",
            "assets/backgrounds/forest.jpg",
            "assets/backgrounds/mountain.jpg",
            "assets/backgrounds/cave.jpg",
            "assets/backgrounds/gym.jpg"
        };
        const char* bg_labels[] = {
            "bg_field", "bg_lake", "bg_forest", "bg_mountain", "bg_cave", "bg_gym"
        };

        fprintf(asm_bg, ".global battle_bg_table\n");
        fprintf(asm_bg, ".align 2\n");
        fprintf(asm_bg, "battle_bg_table:\n");
        for (int i = 0; i < 6; i++) {
            fprintf(asm_bg, "    .word %s\n", bg_labels[i]);
        }
        fprintf(asm_bg, "\n");

        for (int i = 0; i < 6; i++) {
            uint16_t* pixels = load_and_convert(bgs[i], 320, 140);
            if (pixels) {
                export_assembly_array(asm_bg, bg_labels[i], pixels, 320 * 140, 8);
                free(pixels);
                printf("Convertido: %s -> %s (320x140)\n", bgs[i], bg_labels[i]);
            }
        }
        fclose(asm_bg);
    }

    printf("\n Conversao de assets concluida com sucesso!\n");
    return 0;
}
