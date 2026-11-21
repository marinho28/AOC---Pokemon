// ====================================================================
// MAIN ENTRY POINT - ARMv7 Assembly (CPUlator DE1-SoC)
// Ponto de entrada _start, Tela de Título, Loop Principal e Transições
// ====================================================================

.text
.align 2

// Constantes de Modo Geral do Jogo
.equ MODE_TITLE,     0
.equ MODE_OVERWORLD, 1
.equ MODE_BATTLE,    2

.data
.align 2
.global g_game_mode
g_game_mode:       .word MODE_TITLE

// Textos da Tela Inicial
str_title_logo:    .asciz "POKEMON FIRE RED"
str_title_sub:     .asciz "EDICAO OFICIAL AOC (ARM)"
str_press_start:   .asciz "PRESSIONE ENTER OU ESPACO"
str_controls_hint: .asciz "SETAS/WASD: MOVER | ENTER: ACIONAR"
.align 2

.text
.global _start
_start:
    // 1. Configura Stack Pointer para o topo da SDRAM
    movw    sp, #0xFFF0
    movt    sp, #0x03FF

    // 2. Inicializa gerador de números aleatórios
    ldr     r0, =0x5A17C001
    ldr     r1, =g_rng_seed
    str     r0, [r1]

    // 3. Inicializa o Inicial do Jogador (1: Bearso, Nível 5)
    ldr     r0, =g_player_team
    mov     r1, #1
    mov     r2, #5
    bl      init_creature

    ldr     r0, =g_player_mon
    ldr     r1, =g_player_team
    mov     r2, #0
.Linit_copy_pmon:
    ldr     r3, [r1, r2]
    str     r3, [r0, r2]
    add     r2, r2, #4
    cmp     r2, #64
    blt     .Linit_copy_pmon

    // 4. Limpa a tela VGA
    mov     r0, #0
    bl      vga_clear_screen

    // 5. Inicia no modo Título
    ldr     r4, =g_game_mode
    mov     r0, #MODE_TITLE
    str     r0, [r4]

    b       .Lpool_skip_m1
    .ltorg
.Lpool_skip_m1:

// ====================================================================
// LOOP PRINCIPAL DO JOGO
// ====================================================================
.global game_main_loop
game_main_loop:
    ldr     r4, =g_game_mode
    ldr     r0, [r4]

    cmp     r0, #MODE_TITLE
    beq     .Lrun_title_mode
    cmp     r0, #MODE_OVERWORLD
    beq     .Lrun_overworld_mode
    cmp     r0, #MODE_BATTLE
    beq     .Lrun_battle_mode
    b       .Lframe_sync

// --------------------------------------------------------------------
// MODO TELA DE TÍTULO
// --------------------------------------------------------------------
.Lrun_title_mode:
    movw    r0, #0x08A5            // Azul escuro
    bl      vga_clear_screen

    mov     r0, #20
    mov     r1, #40
    mov     r2, #280
    mov     r3, #160
    movw    r4, #COLOR_LIGHT_BEIGE
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    mov     r0, #20
    mov     r1, #40
    mov     r2, #280
    mov     r3, #3
    movw    r4, #COLOR_RED
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    mov     r0, #75
    mov     r1, #60
    ldr     r2, =str_title_logo
    movw    r3, #COLOR_RED
    bl      draw_string

    mov     r0, #55
    mov     r1, #85
    ldr     r2, =str_title_sub
    movw    r3, #COLOR_BLACK
    bl      draw_string

    ldr     r4, =sprite_front_table
    ldr     r4, [r4, #4]
    mov     r0, #136
    mov     r1, #105
    mov     r2, #48
    mov     r3, #48
    push    {r4}
    bl      draw_sprite_transparent
    add     sp, sp, #4

    mov     r0, #60
    mov     r1, #165
    ldr     r2, =str_press_start
    movw    r3, #COLOR_BLACK
    bl      draw_string

    mov     r0, #25
    mov     r1, #215
    ldr     r2, =str_controls_hint
    movw    r3, #COLOR_WHITE
    bl      draw_string

    bl      update_inputs
    mov     r0, #0x10
    bl      is_key_just_pressed
    cmp     r0, #1
    bne     .Lframe_sync

    ldr     r4, =g_game_mode
    mov     r0, #MODE_OVERWORLD
    str     r0, [r4]
    b       .Lframe_sync

    b       .Lpool_skip_m2
    .ltorg
.Lpool_skip_m2:

// --------------------------------------------------------------------
// MODO OVERWORLD
// --------------------------------------------------------------------
.Lrun_overworld_mode:
    bl      render_overworld
    bl      update_overworld

    cmp     r0, #1
    bne     .Lframe_sync

    bl      next_rand
    and     r0, r0, #0x07
    cmp     r0, #0
    moveq   r1, #4
    cmp     r0, #1
    moveq   r1, #4
    cmp     r0, #2
    moveq   r1, #5
    cmp     r0, #3
    moveq   r1, #5
    cmp     r0, #4
    moveq   r1, #11
    cmp     r0, #5
    moveq   r1, #7
    cmp     r0, #6
    moveq   r1, #8
    cmp     r0, #7
    moveq   r1, #4

    bl      next_rand
    and     r0, r0, #0x01
    add     r2, r0, #5

    ldr     r0, =g_enemy_mon
    bl      init_creature

    ldr     r0, =g_player_mon
    ldr     r1, =g_enemy_mon
    mov     r2, #2
    mov     r3, #1
    bl      start_battle

    ldr     r4, =g_game_mode
    mov     r0, #MODE_BATTLE
    str     r0, [r4]
    b       .Lframe_sync

// --------------------------------------------------------------------
// MODO BATALHA
// --------------------------------------------------------------------
.Lrun_battle_mode:
    bl      render_battle_screen
    bl      update_battle_turn

    cmp     r0, #0
    beq     .Lframe_sync

    ldr     r1, =g_player_mon
    ldr     r2, =g_player_team
    ldrh    r3, [r1, #14]
    strh    r3, [r2, #14]

    cmp     r0, #2
    bne     .Lexit_battle_normal

    ldrh    r3, [r1, #12]
    strh    r3, [r1, #14]
    strh    r3, [r2, #14]

    ldr     r4, =g_current_map
    mov     r1, #MAP_CASA
    str     r1, [r4]
    ldr     r4, =g_player_tx
    mov     r1, #10
    str     r1, [r4]
    ldr     r4, =g_player_ty
    mov     r1, #8
    str     r1, [r4]

.Lexit_battle_normal:
    ldr     r4, =g_game_mode
    mov     r0, #MODE_OVERWORLD
    str     r0, [r4]

.Lframe_sync:
    mov     r0, #1
    bl      delay_frames
    b       game_main_loop
    .ltorg
