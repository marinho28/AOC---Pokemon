// ====================================================================
// TABELAS ESTÁTICAS DE DADOS DO JOGO (AOC POKÉMON)
// Tipos (6x6), 11 Criaturas, 15 Golpes + Esforço, 3 Itens
// ====================================================================

.data
.align 2

// Constantes de Tipos
.equ TYPE_NORMAL,   0
.equ TYPE_PLANTA,   1
.equ TYPE_FOGO,     2
.equ TYPE_AGUA,     3
.equ TYPE_TERRA,    4
.equ TYPE_ELETRICO, 5
.equ TYPE_NONE,     6

// Efeitos de Golpes
.equ EFFECT_NONE,       0
.equ EFFECT_BOOST_AGI,  1
.equ EFFECT_DROP_AGI,   2

// Itens
.equ ITEM_POKEBOLA, 0
.equ ITEM_POCAO,    1
.equ ITEM_REVIVE,   2

// --------------------------------------------------------------------
// MATRIZ OFICIAL 6x6 DE RELAÇÕES DE TIPOS (tabela_tipos.csv + Elétrico)
// Linha: Tipo Atacante (0..5)
// Coluna: Tipo Defensor (0..5)
// Valores: -1 (resistência / dano / 2), 0 (neutro), 1 (vantagem / dano * 2)
// --------------------------------------------------------------------
.global tabela_tipos
tabela_tipos:
    //             NOR  PLA  FOG  AGU  TER  ELE
    /* NORMAL   */ .byte  0,   0,   0,   0,   0,   0
    /* PLANTA   */ .byte  0,  -1,  -1,   1,   1,   0
    /* FOGO     */ .byte  0,   1,  -1,  -1,   0,   0
    /* AGUA     */ .byte  0,  -1,   1,  -1,   1,   0
    /* TERRA    */ .byte  0,  -1,   1,   0,   0,   0
    /* ELETRICO */ .byte  0,   0,   0,   1,  -1,  -1
.align 2

// Nomes dos tipos
.global type_name_table
type_name_table:
    .word str_type_normal
    .word str_type_planta
    .word str_type_fogo
    .word str_type_agua
    .word str_type_terra
    .word str_type_eletrico
    .word str_type_none

str_type_normal:   .asciz "NORMAL"
str_type_planta:   .asciz "PLANTA"
str_type_fogo:     .asciz "FOGO"
str_type_agua:     .asciz "AGUA"
str_type_terra:    .asciz "TERRA"
str_type_eletrico: .asciz "ELETRICO"
str_type_none:     .asciz "---"
.align 2

// --------------------------------------------------------------------
// TABELA DE GOLPES (1 a 15 + Esforço)
// Estrutura do Golpe (20 bytes):
// offset 0:  ID (.word)
// offset 4:  Nome (.word ptr string)
// offset 8:  Tipo (.byte)
// offset 9:  Poder (.byte: 0 a 7)
// offset 10: PP Max (.byte: 8, 15, 20, 25, 99)
// offset 11: Nível que aprende (.byte: 1, 5 ou 7)
// offset 12: Efeito (.byte: 0=Nenhum, 1=AGI Sobe, 2=AGI Desce)
// offset 13: É Infinito (.byte: 1 se Esforço, 0 caso contrário)
// offset 14: padding (.hword)
// offset 16: Descrição (.word ptr string)
// --------------------------------------------------------------------
.global table_moves
.align 2
table_moves:
    // Move 0: Vazio
    .word 0, str_move_none
    .byte TYPE_NONE, 0, 0, 1, EFFECT_NONE, 0
    .hword 0
    .word str_move_none

    // Move 1: Investida (Normal, Poder 6, PP 15, Lv 1)
    .word 1, str_move_investida
    .byte TYPE_NORMAL, 6, 15, 1, EFFECT_NONE, 0
    .hword 0
    .word str_desc_investida

    // Move 2: Arranhar (Normal, Poder 4, PP 25, Lv 1)
    .word 2, str_move_arranhar
    .byte TYPE_NORMAL, 4, 25, 1, EFFECT_NONE, 0
    .hword 0
    .word str_desc_arranhar

    // Move 3: Folha Cortante (Planta, Poder 7, PP 8, Lv 7)
    .word 3, str_move_folha_cortante
    .byte TYPE_PLANTA, 7, 8, 7, EFFECT_NONE, 0
    .hword 0
    .word str_desc_folha_cortante

    // Move 4: Chicotada (Planta, Poder 5, PP 20, Lv 1)
    .word 4, str_move_chicotada
    .byte TYPE_PLANTA, 5, 20, 1, EFFECT_NONE, 0
    .hword 0
    .word str_desc_chicotada

    // Move 5: Churrascada (Fogo, Poder 7, PP 8, Lv 7)
    .word 5, str_move_churrascada
    .byte TYPE_FOGO, 7, 8, 7, EFFECT_NONE, 0
    .hword 0
    .word str_desc_churrascada

    // Move 6: Brasa (Fogo, Poder 5, PP 20, Lv 1)
    .word 6, str_move_brasa
    .byte TYPE_FOGO, 5, 20, 1, EFFECT_NONE, 0
    .hword 0
    .word str_desc_brasa

    // Move 7: Nado Letal (Água, Poder 7, PP 8, Lv 7)
    .word 7, str_move_nado_letal
    .byte TYPE_AGUA, 7, 8, 7, EFFECT_NONE, 0
    .hword 0
    .word str_desc_nado_letal

    // Move 8: Jato Aquático (Água, Poder 5, PP 20, Lv 1)
    .word 8, str_move_jato_aquatico
    .byte TYPE_AGUA, 5, 20, 1, EFFECT_NONE, 0
    .hword 0
    .word str_desc_jato_aquatico

    // Move 9: Tremeterra (Terra, Poder 7, PP 8, Lv 7)
    .word 9, str_move_tremeterra
    .byte TYPE_TERRA, 7, 8, 7, EFFECT_NONE, 0
    .hword 0
    .word str_desc_tremeterra

    // Move 10: Escavação Sísmica (Terra, Poder 5, PP 20, Lv 1)
    .word 10, str_move_escavacao
    .byte TYPE_TERRA, 5, 20, 1, EFFECT_NONE, 0
    .hword 0
    .word str_desc_escavacao

    // Move 11: Maratona (Normal, Poder 0, PP 10, Lv 1, AGI Sobe)
    .word 11, str_move_maratona
    .byte TYPE_NORMAL, 0, 10, 1, EFFECT_BOOST_AGI, 0
    .hword 0
    .word str_desc_maratona

    // Move 12: Espreguiçar (Normal, Poder 0, PP 10, Lv 1, AGI Desce)
    .word 12, str_move_espreguicar
    .byte TYPE_NORMAL, 0, 10, 1, EFFECT_DROP_AGI, 0
    .hword 0
    .word str_desc_espreguicar

    // Move 13: Esforço (Normal, Poder 3, PP 99, Lv 1, PP Infinito)
    .word 13, str_move_esforco
    .byte TYPE_NORMAL, 3, 99, 1, EFFECT_NONE, 1
    .hword 0
    .word str_desc_esforco

    // Move 14: Gira-Gira (Normal, Poder 5, PP 15, Lv 1)
    .word 14, str_move_gira_gira
    .byte TYPE_NORMAL, 5, 15, 1, EFFECT_NONE, 0
    .hword 0
    .word str_desc_gira_gira

    // Move 15: Choque do Trovão / Giga-Volt (Elétrico, Poder 7, PP 8, Lv 7)
    .word 15, str_move_gigavolt
    .byte TYPE_ELETRICO, 7, 8, 7, EFFECT_NONE, 0
    .hword 0
    .word str_desc_gigavolt

str_move_none:           .asciz "---"
str_move_investida:      .asciz "INVESTIDA"
str_move_arranhar:       .asciz "ARRANHAR"
str_move_folha_cortante: .asciz "FOLHA CORT."
str_move_chicotada:      .asciz "CHICOTADA"
str_move_churrascada:    .asciz "CHURRASCADA"
str_move_brasa:          .asciz "BRASA"
str_move_nado_letal:     .asciz "NADO LETAL"
str_move_jato_aquatico:  .asciz "JATO D'AGUA"
str_move_tremeterra:     .asciz "TREME TERRA"
str_move_escavacao:      .asciz "ESCAVACAO"
str_move_maratona:       .asciz "MARATONA"
str_move_espreguicar:    .asciz "ESPREGUICAR"
str_move_esforco:        .asciz "ESFORCO"
str_move_gira_gira:      .asciz "GIRA-GIRA"
str_move_gigavolt:       .asciz "RAIO ELETR."

str_desc_investida:      .asciz "Investe com forca corporal."
str_desc_arranhar:       .asciz "Ataque veloz com garras afiadas."
str_desc_folha_cortante: .asciz "Laminas de folhas cortantes."
str_desc_chicotada:      .asciz "Golpeia o alvo com cipo."
str_desc_churrascada:    .asciz "Labareda de fogo intenso."
str_desc_brasa:          .asciz "Cospe pequenas brasas quentes."
str_desc_nado_letal:     .asciz "Investe em alta velocidade na agua."
str_desc_jato_aquatico:  .asciz "Dispara jato de agua sob pressao."
str_desc_tremeterra:     .asciz "Abala o solo com forca sismica."
str_desc_escavacao:      .asciz "Emerge da terra de surpresa."
str_desc_maratona:       .asciz "Aumenta a propria agilidade (+3)."
str_desc_espreguicar:    .asciz "Reduz a agilidade do alvo (-3)."
str_desc_esforco:        .asciz "Golpe de emergencia (PP infinito)."
str_desc_gira_gira:      .asciz "Gira o corpo com ataque continuo."
str_desc_gigavolt:       .asciz "Descarga de alta voltagem."
.align 2

// --------------------------------------------------------------------
// TABELA DAS 11 CRIATURAS OFICIAIS (Status Base no Nível 5)
// Estrutura da Espécie (32 bytes):
// offset 0: ID (1..11)
// offset 4: Nome ptr
// offset 8: Tipo 1
// offset 9: Tipo 2
// offset 10: HP Base (Lv 5)
// offset 11: ATQ Base (Lv 5)
// offset 12: DEF Base (Lv 5)
// offset 13: AGI Base (Lv 5)
// offset 14: Golpe 1 ID
// offset 15: Golpe 2 ID
// offset 16: Golpe 3 ID
// offset 17: Golpe 4 ID (Sempre 13: Esforço)
// offset 18: Sprite ID (1..11)
// offset 19..31: padding
// --------------------------------------------------------------------
.global table_species
.align 2
table_species:
    // 0: Vazio
    .space 32

    // 1: Bearso (Planta) - HP 40, ATQ 8, DEF 9, AGI 6
    // Golpes: 2 (Arranhar), 4 (Chicotada), 3 (Folha Cortante), 13 (Esforço)
    .word 1, str_mon_bearso
    .byte TYPE_PLANTA, TYPE_NONE, 40, 8, 9, 6
    .byte 2, 4, 3, 13, 1, 0
    .space 12

    // 2: Lavitite (Fogo) - HP 35, ATQ 11, DEF 8, AGI 7
    // Golpes: 1 (Investida), 6 (Brasa), 5 (Churrascada), 13 (Esforço)
    .word 2, str_mon_lavitite
    .byte TYPE_FOGO, TYPE_NONE, 35, 11, 8, 7
    .byte 1, 6, 5, 13, 2, 0
    .space 12

    // 3: Tubarina (Água) - HP 37, ATQ 10, DEF 8, AGI 7
    // Golpes: 1 (Investida), 8 (Jato-Aquático), 7 (Nado Letal), 13 (Esforço)
    .word 3, str_mon_tubarina
    .byte TYPE_AGUA, TYPE_NONE, 37, 10, 8, 7
    .byte 1, 8, 7, 13, 3, 0
    .space 12

    // 4: Rabito (Normal/Terra) - HP 30, ATQ 7, DEF 6, AGI 9
    // Golpes: 2 (Arranhar), 12 (Espreguiçar), 10 (Escavação), 13 (Esforço)
    .word 4, str_mon_rabito
    .byte TYPE_NORMAL, TYPE_TERRA, 30, 7, 6, 9
    .byte 2, 12, 10, 13, 4, 0
    .space 12

    // 5: Trincaço (Normal) - HP 38, ATQ 6, DEF 8, AGI 4
    // Golpes: 2 (Arranhar), 11 (Maratona), 1 (Investida), 13 (Esforço)
    .word 5, str_mon_trincaco
    .byte TYPE_NORMAL, TYPE_NONE, 38, 6, 8, 4
    .byte 2, 11, 1, 13, 5, 0
    .space 12

    // 6: Giralolo (Normal) - HP 34, ATQ 8, DEF 7, AGI 6
    // Golpes: 14 (Gira-Gira), 11 (Maratona), 2 (Arranhar), 13 (Esforço)
    .word 6, str_mon_giralolo
    .byte TYPE_NORMAL, TYPE_NONE, 34, 8, 7, 6
    .byte 14, 11, 2, 13, 6, 0
    .space 12

    // 7: Rosaldo (Normal/Planta) - HP 40, ATQ 7, DEF 8, AGI 5
    // Golpes: 4 (Chicotada), 12 (Espreguiçar), 1 (Investida), 13 (Esforço)
    .word 7, str_mon_rosaldo
    .byte TYPE_NORMAL, TYPE_PLANTA, 40, 7, 8, 5
    .byte 4, 12, 1, 13, 7, 0
    .space 12

    // 8: Nimbus (Elétrico/Água) - HP 36, ATQ 8, DEF 7, AGI 7
    // Golpes: 8 (Jato-Aquático), 11 (Maratona), 1 (Investida), 13 (Esforço)
    .word 8, str_mon_nimbus
    .byte TYPE_ELETRICO, TYPE_AGUA, 36, 8, 7, 7
    .byte 8, 11, 1, 13, 8, 0
    .space 12

    // 9: Rocky (Terra) - HP 40, ATQ 9, DEF 9, AGI 4
    // Golpes: 2 (Arranhar), 12 (Espreguiçar), 10 (Escavação), 13 (Esforço)
    .word 9, str_mon_rocky
    .byte TYPE_TERRA, TYPE_NONE, 40, 9, 9, 4
    .byte 2, 12, 10, 13, 9, 0
    .space 12

    // 10: Richterino (Terra) - HP 46, ATQ 10, DEF 10, AGI 5
    // Golpes: 1 (Investida), 10 (Escavação), 9 (Tremeterra), 13 (Esforço)
    .word 10, str_mon_richterino
    .byte TYPE_TERRA, TYPE_NONE, 46, 10, 10, 5
    .byte 1, 10, 9, 13, 10, 0
    .space 12

    // 11: Sparkie (Elétrico) - HP 36, ATQ 10, DEF 7, AGI 9
    // Golpes: 1 (Investida), 15 (Raio Elétrico), 11 (Maratona), 13 (Esforço)
    .word 11, str_mon_sparkie
    .byte TYPE_ELETRICO, TYPE_NONE, 36, 10, 7, 9
    .byte 1, 15, 11, 13, 11, 0
    .space 12

str_mon_bearso:     .asciz "BEARSO"
str_mon_lavitite:   .asciz "LAVITITE"
str_mon_tubarina:   .asciz "TUBARINA"
str_mon_rabito:     .asciz "RABITO"
str_mon_trincaco:   .asciz "TRINCACO"
str_mon_giralolo:   .asciz "GIRALOLO"
str_mon_rosaldo:    .asciz "ROSALDO"
str_mon_nimbus:     .asciz "NIMBUS"
str_mon_rocky:      .asciz "ROCKY"
str_mon_richterino: .asciz "RICHTERINO"
str_mon_sparkie:    .asciz "SPARKIE"
.align 2

// --------------------------------------------------------------------
// TABELA DE ITENS (Pokébola, Poção, Revive)
// --------------------------------------------------------------------
.global table_items
table_items:
    // Pokébola (Preço 30, Inicial 5)
    .word str_item_pokebola, 30, 5
    // Poção (Preço 50, Inicial 2)
    .word str_item_pocao, 50, 2
    // Revive (Preço 150, Inicial 0)
    .word str_item_revive, 150, 0

str_item_pokebola: .asciz "POKEBOLA"
str_item_pocao:    .asciz "POCAO"
str_item_revive:   .asciz "REVIVE"
