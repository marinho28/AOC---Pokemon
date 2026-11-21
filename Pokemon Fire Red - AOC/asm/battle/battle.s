// ====================================================================
// BATTLE ENGINE & UI - ARMv7 Assembly
// Máquina de Estados, Renderização de HUDs, Menus, Turnos e Captura
// ====================================================================

.text
.align 2

// Constantes de Estados de Batalha
.equ BSTATE_INTRO,      0
.equ BSTATE_MENU,       1
.equ BSTATE_MOVES,      2
.equ BSTATE_BAG,        3
.equ BSTATE_TEAM,       4
.equ BSTATE_EXEC_TURN,  5
.equ BSTATE_MSG,        6
.equ BSTATE_WIN,        7
.equ BSTATE_LOSE,       8
.equ BSTATE_CAUGHT,     9
.equ BSTATE_RUN,        10

// Variáveis Globais de Combate
.data
.align 2
.global g_player_mon
.global g_enemy_mon
.global g_player_team
.global g_team_count
.global g_bag_pokebola
.global g_bag_pocao
.global g_bag_revive
.global g_battle_state
.global g_menu_cursor
.global g_move_cursor
.global g_bag_cursor
.global g_battle_bg_id
.global g_is_wild_battle

g_player_mon:      .space 64
g_enemy_mon:       .space 64
g_player_team:     .space 384     // 6 criaturas x 64 bytes
g_team_count:      .word 1

g_bag_pokebola:    .word 5
g_bag_pocao:       .word 2
g_bag_revive:      .word 0

g_battle_state:    .word 0
g_menu_cursor:     .word 0        // 0: LUTAR, 1: MOCHILA, 2: TIME, 3: FUGIR
g_move_cursor:     .word 0        // 0..3
g_bag_cursor:      .word 0        // 0..2
g_battle_bg_id:    .word 0        // 0: Field, 1: Lake, 2: Forest, 3: Mountain, 4: Cave, 5: Gym
g_is_wild_battle:  .word 1        // 1: Selvagem, 0: Treinador

// Mensagens dinâmicas
.global g_msg_line1
.global g_msg_line2
g_msg_line1:       .space 40
g_msg_line2:       .space 40

str_cursor:        .asciz ">"
str_lv:            .asciz "LV."
str_hp_label:      .asciz "HP"
str_slash:         .asciz "/"
str_pp_label:      .asciz "PP "

// Menus de Batalha
str_menu_lutar:    .asciz "LUTAR"
str_menu_mochila:  .asciz "MOCHILA"
str_menu_time:     .asciz "TIME"
str_menu_fugir:    .asciz "FUGIR"

str_what_will_do:  .asciz "O QUE VOCE VAI FAZER?"
str_fled_safely:   .asciz "FUGIU COM SEGURANCA!"
str_cant_flee:     .asciz "NAO PODE FUGIR DE DUELO!"
str_caught_mon:    .asciz "CRIATURA CAPTURADA!"
str_catch_failed:  .asciz "A CRIATURA ESCAPOU!"
str_enemy_fainted: .asciz "INIMIGO DESMAIOU!"
str_player_faint:  .asciz "SEU POKEMON DESMAIOU!"
str_used_move:     .asciz "USOU "
.align 2

.text

// --------------------------------------------------------------------
// start_battle
// --------------------------------------------------------------------
.global start_battle
start_battle:
    push    {r4-r8, lr}
    mov     r4, r0
    mov     r5, r1

    ldr     r6, =g_battle_bg_id
    str     r2, [r6]
    ldr     r6, =g_is_wild_battle
    str     r3, [r6]

    ldr     r6, =g_player_mon
    mov     r2, #0
.Lcopy_pmon:
    ldr     r3, [r4, r2]
    str     r3, [r6, r2]
    add     r2, r2, #4
    cmp     r2, #64
    blt     .Lcopy_pmon

    ldr     r6, =g_enemy_mon
    mov     r2, #0
.Lcopy_emon:
    ldr     r3, [r5, r2]
    str     r3, [r6, r2]
    add     r2, r2, #4
    cmp     r2, #64
    blt     .Lcopy_emon

    ldr     r6, =g_battle_state
    mov     r0, #BSTATE_MENU
    str     r0, [r6]

    mov     r0, #0
    ldr     r6, =g_menu_cursor
    str     r0, [r6]
    ldr     r6, =g_move_cursor
    str     r0, [r6]

    pop     {r4-r8, pc}
    .ltorg

// --------------------------------------------------------------------
// render_battle_screen
// --------------------------------------------------------------------
.global render_battle_screen
render_battle_screen:
    push    {r4-r10, lr}

    // 1. Cenário Panorâmico
    ldr     r4, =g_battle_bg_id
    ldr     r4, [r4]
    ldr     r5, =battle_bg_table
    lsl     r4, r4, #2
    ldr     r0, [r5, r4]
    bl      draw_background_320x140

    // 2. Plataformas
    mov     r0, #175
    mov     r1, #75
    mov     r2, #80
    mov     r3, #12
    movw    r4, #0x3B68
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    mov     r0, #20
    mov     r1, #120
    mov     r2, #90
    mov     r3, #15
    movw    r4, #0x4BEA
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    // 3. Sprite Frontal Inimigo (48x48)
    ldr     r4, =g_enemy_mon
    ldr     r5, [r4, #36]
    ldr     r6, =sprite_front_table
    lsl     r5, r5, #2
    ldr     r4, [r6, r5]
    mov     r0, #190
    mov     r1, #35
    mov     r2, #48
    mov     r3, #48
    push    {r4}
    bl      draw_sprite_transparent
    add     sp, sp, #4

    // 4. Sprite Costas Jogador (48x48)
    ldr     r4, =g_player_mon
    ldr     r5, [r4, #36]
    ldr     r6, =sprite_back_table
    lsl     r5, r5, #2
    ldr     r4, [r6, r5]
    mov     r0, #40
    mov     r1, #75
    mov     r2, #48
    mov     r3, #48
    push    {r4}
    bl      draw_sprite_transparent
    add     sp, sp, #4

    b       .Lpool_skip_bs1
    .ltorg
.Lpool_skip_bs1:

    // 5. HUD Inimigo
    mov     r0, #10
    mov     r1, #10
    mov     r2, #125
    mov     r3, #32
    movw    r4, #COLOR_LIGHT_BEIGE
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    mov     r0, #10
    mov     r1, #10
    mov     r2, #125
    mov     r3, #1
    movw    r4, #COLOR_BORDER_DARK
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    ldr     r4, =g_enemy_mon
    ldr     r2, [r4, #4]
    mov     r0, #14
    mov     r1, #13
    movw    r3, #COLOR_BLACK
    bl      draw_string

    mov     r0, #88
    mov     r1, #13
    ldr     r2, =str_lv
    movw    r3, #COLOR_BLACK
    bl      draw_string
    ldrb    r2, [r4, #10]
    mov     r0, #112
    mov     r1, #13
    movw    r3, #COLOR_BLACK
    bl      draw_number

    mov     r0, #14
    mov     r1, #25
    ldr     r2, =str_hp_label
    movw    r3, #COLOR_RED
    bl      draw_string

    ldrh    r2, [r4, #14]
    ldrh    r3, [r4, #12]
    mov     r0, #32
    mov     r1, #27
    mov     r12, #95
    push    {r12}
    bl      draw_hp_bar
    add     sp, sp, #4

    b       .Lpool_skip_bs2
    .ltorg
.Lpool_skip_bs2:

    // 6. HUD Jogador
    mov     r0, #175
    mov     r1, #90
    mov     r2, #135
    mov     r3, #42
    movw    r4, #COLOR_LIGHT_BEIGE
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    mov     r0, #175
    mov     r1, #90
    mov     r2, #135
    mov     r3, #1
    movw    r4, #COLOR_BORDER_DARK
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    ldr     r4, =g_player_mon
    ldr     r2, [r4, #4]
    mov     r0, #180
    mov     r1, #93
    movw    r3, #COLOR_BLACK
    bl      draw_string

    mov     r0, #255
    mov     r1, #93
    ldr     r2, =str_lv
    movw    r3, #COLOR_BLACK
    bl      draw_string
    ldrb    r2, [r4, #10]
    mov     r0, #280
    mov     r1, #93
    movw    r3, #COLOR_BLACK
    bl      draw_number

    mov     r0, #180
    mov     r1, #105
    ldr     r2, =str_hp_label
    movw    r3, #COLOR_RED
    bl      draw_string

    ldrh    r2, [r4, #14]
    ldrh    r3, [r4, #12]
    mov     r0, #200
    mov     r1, #107
    mov     r12, #100
    push    {r12}
    bl      draw_hp_bar
    add     sp, sp, #4

    mov     r0, #225
    mov     r1, #115
    ldrh    r2, [r4, #14]
    movw    r3, #COLOR_BLACK
    bl      draw_number

    mov     r0, #255
    mov     r1, #115
    ldr     r2, =str_slash
    movw    r3, #COLOR_BLACK
    bl      draw_string

    mov     r0, #265
    mov     r1, #115
    ldrh    r2, [r4, #12]
    movw    r3, #COLOR_BLACK
    bl      draw_number

    // 7. Painel Inferior
    mov     r0, #0
    mov     r1, #140
    mov     r2, #170
    mov     r3, #100
    movw    r4, #COLOR_LIGHT_BEIGE
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    mov     r0, #170
    mov     r1, #140
    mov     r2, #150
    mov     r3, #100
    movw    r4, #0x114D
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    mov     r0, #170
    mov     r1, #140
    mov     r2, #2
    mov     r3, #100
    movw    r4, #COLOR_WHITE
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    b       .Lpool_skip_bs3
    .ltorg
.Lpool_skip_bs3:

    ldr     r4, =g_battle_state
    ldr     r4, [r4]

    cmp     r4, #BSTATE_MENU
    beq     .Lrender_main_menu
    cmp     r4, #BSTATE_MOVES
    beq     .Lrender_moves_menu
    cmp     r4, #BSTATE_BAG
    beq     .Lrender_bag_menu
    cmp     r4, #BSTATE_MSG
    beq     .Lrender_msg_dialog
    cmp     r4, #BSTATE_WIN
    beq     .Lrender_win_dialog
    cmp     r4, #BSTATE_LOSE
    beq     .Lrender_lose_dialog
    cmp     r4, #BSTATE_CAUGHT
    beq     .Lrender_caught_dialog
    cmp     r4, #BSTATE_RUN
    beq     .Lrender_run_dialog
    b       .Lrender_screen_done

.Lrender_main_menu:
    mov     r0, #10
    mov     r1, #165
    ldr     r2, =str_what_will_do
    movw    r3, #COLOR_BLACK
    bl      draw_string

    mov     r0, #195
    mov     r1, #160
    ldr     r2, =str_menu_lutar
    movw    r3, #COLOR_WHITE
    bl      draw_string

    mov     r0, #260
    mov     r1, #160
    ldr     r2, =str_menu_mochila
    movw    r3, #COLOR_WHITE
    bl      draw_string

    mov     r0, #195
    mov     r1, #195
    ldr     r2, =str_menu_time
    movw    r3, #COLOR_WHITE
    bl      draw_string

    mov     r0, #260
    mov     r1, #195
    ldr     r2, =str_menu_fugir
    movw    r3, #COLOR_WHITE
    bl      draw_string

    ldr     r4, =g_menu_cursor
    ldr     r4, [r4]
    cmp     r4, #0
    moveq   r0, #182
    moveq   r1, #160
    cmp     r4, #1
    moveq   r0, #248
    moveq   r1, #160
    cmp     r4, #2
    moveq   r0, #182
    moveq   r1, #195
    cmp     r4, #3
    moveq   r0, #248
    moveq   r1, #195
    ldr     r2, =str_cursor
    movw    r3, #COLOR_YELLOW
    bl      draw_string
    b       .Lrender_screen_done

.Lrender_moves_menu:
    mov     r0, #0
    mov     r1, #140
    mov     r2, #320
    mov     r3, #100
    movw    r4, #COLOR_LIGHT_BEIGE
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    ldr     r5, =g_player_mon
    ldr     r6, =table_moves
    ldr     r7, =g_move_cursor
    ldr     r7, [r7]

    // Move 0
    ldrb    r8, [r5, #28]
    mov     r12, #20
    mul     r8, r8, r12
    add     r8, r6, r8
    ldr     r2, [r8, #4]
    mov     r0, #30
    mov     r1, #155
    movw    r3, #COLOR_BLACK
    bl      draw_string

    // Move 1
    ldrb    r8, [r5, #29]
    mov     r12, #20
    mul     r8, r8, r12
    add     r8, r6, r8
    ldr     r2, [r8, #4]
    mov     r0, #180
    mov     r1, #155
    movw    r3, #COLOR_BLACK
    bl      draw_string

    // Move 2
    ldrb    r8, [r5, #30]
    mov     r12, #20
    mul     r8, r8, r12
    add     r8, r6, r8
    ldr     r2, [r8, #4]
    mov     r0, #30
    mov     r1, #190
    movw    r3, #COLOR_BLACK
    bl      draw_string

    // Move 3
    ldrb    r8, [r5, #31]
    mov     r12, #20
    mul     r8, r8, r12
    add     r8, r6, r8
    ldr     r2, [r8, #4]
    mov     r0, #180
    mov     r1, #190
    movw    r3, #COLOR_BLACK
    bl      draw_string

    cmp     r7, #0
    moveq   r0, #18
    moveq   r1, #155
    cmp     r7, #1
    moveq   r0, #168
    moveq   r1, #155
    cmp     r7, #2
    moveq   r0, #18
    moveq   r1, #190
    cmp     r7, #3
    moveq   r0, #168
    moveq   r1, #190
    ldr     r2, =str_cursor
    movw    r3, #COLOR_RED
    bl      draw_string

    mov     r0, #20
    mov     r1, #220
    ldr     r2, =str_pp_label
    movw    r3, #COLOR_DARK_GRAY
    bl      draw_string

    add     r8, r5, #32
    ldrb    r2, [r8, r7]
    mov     r0, #45
    mov     r1, #220
    movw    r3, #COLOR_DARK_GRAY
    bl      draw_number
    b       .Lrender_screen_done

.Lrender_bag_menu:
    mov     r0, #0
    mov     r1, #140
    mov     r2, #320
    mov     r3, #100
    movw    r4, #COLOR_LIGHT_BEIGE
    push    {r4}
    bl      vga_draw_rect
    add     sp, sp, #4

    mov     r0, #30
    mov     r1, #155
    ldr     r2, =str_item_pokebola
    movw    r3, #COLOR_BLACK
    bl      draw_string
    ldr     r4, =g_bag_pokebola
    ldr     r2, [r4]
    mov     r0, #120
    mov     r1, #155
    movw    r3, #COLOR_BLACK
    bl      draw_number

    mov     r0, #30
    mov     r1, #175
    ldr     r2, =str_item_pocao
    movw    r3, #COLOR_BLACK
    bl      draw_string
    ldr     r4, =g_bag_pocao
    ldr     r2, [r4]
    mov     r0, #120
    mov     r1, #175
    movw    r3, #COLOR_BLACK
    bl      draw_number

    mov     r0, #30
    mov     r1, #195
    ldr     r2, =str_item_revive
    movw    r3, #COLOR_BLACK
    bl      draw_string
    ldr     r4, =g_bag_revive
    ldr     r2, [r4]
    mov     r0, #120
    mov     r1, #195
    movw    r3, #COLOR_BLACK
    bl      draw_number

    ldr     r4, =g_bag_cursor
    ldr     r4, [r4]
    cmp     r4, #0
    moveq   r1, #155
    cmp     r4, #1
    moveq   r1, #175
    cmp     r4, #2
    moveq   r1, #195
    mov     r0, #18
    ldr     r2, =str_cursor
    movw    r3, #COLOR_RED
    bl      draw_string
    b       .Lrender_screen_done

.Lrender_msg_dialog:
    mov     r0, #15
    mov     r1, #160
    ldr     r2, =g_msg_line1
    movw    r3, #COLOR_BLACK
    bl      draw_string

    mov     r0, #15
    mov     r1, #185
    ldr     r2, =g_msg_line2
    movw    r3, #COLOR_BLACK
    bl      draw_string
    b       .Lrender_screen_done

.Lrender_win_dialog:
    mov     r0, #15
    mov     r1, #170
    ldr     r2, =str_enemy_fainted
    movw    r3, #COLOR_BLACK
    bl      draw_string
    b       .Lrender_screen_done

.Lrender_lose_dialog:
    mov     r0, #15
    mov     r1, #170
    ldr     r2, =str_player_faint
    movw    r3, #COLOR_BLACK
    bl      draw_string
    b       .Lrender_screen_done

.Lrender_caught_dialog:
    mov     r0, #15
    mov     r1, #170
    ldr     r2, =str_caught_mon
    movw    r3, #COLOR_BLACK
    bl      draw_string
    b       .Lrender_screen_done

.Lrender_run_dialog:
    mov     r0, #15
    mov     r1, #170
    ldr     r2, =str_fled_safely
    movw    r3, #COLOR_BLACK
    bl      draw_string

.Lrender_screen_done:
    pop     {r4-r10, pc}
    .ltorg

// --------------------------------------------------------------------
// update_battle_turn
// --------------------------------------------------------------------
.global update_battle_turn
update_battle_turn:
    push    {r4-r8, lr}

    bl      update_inputs

    ldr     r4, =g_battle_state
    ldr     r5, [r4]

    cmp     r5, #BSTATE_MENU
    beq     .Lupdate_menu
    cmp     r5, #BSTATE_MOVES
    beq     .Lupdate_moves
    cmp     r5, #BSTATE_BAG
    beq     .Lupdate_bag
    cmp     r5, #BSTATE_MSG
    beq     .Lupdate_msg
    cmp     r5, #BSTATE_WIN
    beq     .Lend_win
    cmp     r5, #BSTATE_LOSE
    beq     .Lend_lose
    cmp     r5, #BSTATE_CAUGHT
    beq     .Lend_caught
    cmp     r5, #BSTATE_RUN
    beq     .Lend_run
    b       .Lturn_continue

.Lupdate_menu:
    ldr     r6, =g_menu_cursor
    ldr     r7, [r6]

    mov     r0, #0x01
    bl      is_key_just_pressed
    cmp     r0, #1
    subeq   r7, r7, #2

    mov     r0, #0x02
    bl      is_key_just_pressed
    cmp     r0, #1
    addeq   r7, r7, #2

    mov     r0, #0x04
    bl      is_key_just_pressed
    cmp     r0, #1
    subeq   r7, r7, #1

    mov     r0, #0x08
    bl      is_key_just_pressed
    cmp     r0, #1
    addeq   r7, r7, #1

    cmp     r7, #0
    movlt   r7, #0
    cmp     r7, #3
    movgt   r7, #3
    str     r7, [r6]

    mov     r0, #0x10
    bl      is_key_just_pressed
    cmp     r0, #1
    bne     .Lturn_continue

    cmp     r7, #0
    moveq   r0, #BSTATE_MOVES
    streq   r0, [r4]
    beq     .Lturn_continue

    cmp     r7, #1
    moveq   r0, #BSTATE_BAG
    streq   r0, [r4]
    beq     .Lturn_continue

    cmp     r7, #3
    beq     .Ltry_flee

    b       .Lturn_continue

.Ltry_flee:
    ldr     r0, =g_is_wild_battle
    ldr     r0, [r0]
    cmp     r0, #1
    beq     .Ldo_flee
    mov     r0, #BSTATE_MSG
    str     r0, [r4]
    b       .Lturn_continue

.Ldo_flee:
    mov     r0, #BSTATE_RUN
    str     r0, [r4]
    b       .Lturn_continue

.Lupdate_moves:
    mov     r0, #0x20
    bl      is_key_just_pressed
    cmp     r0, #1
    moveq   r0, #BSTATE_MENU
    streq   r0, [r4]
    beq     .Lturn_continue

    ldr     r6, =g_move_cursor
    ldr     r7, [r6]

    mov     r0, #0x01
    bl      is_key_just_pressed
    cmp     r0, #1
    subeq   r7, r7, #2

    mov     r0, #0x02
    bl      is_key_just_pressed
    cmp     r0, #1
    addeq   r7, r7, #2

    mov     r0, #0x04
    bl      is_key_just_pressed
    cmp     r0, #1
    subeq   r7, r7, #1

    mov     r0, #0x08
    bl      is_key_just_pressed
    cmp     r0, #1
    addeq   r7, r7, #1

    cmp     r7, #0
    movlt   r7, #0
    cmp     r7, #3
    movgt   r7, #3
    str     r7, [r6]

    mov     r0, #0x10
    bl      is_key_just_pressed
    cmp     r0, #1
    bne     .Lturn_continue

    bl      execute_battle_round
    b       .Lturn_continue

.Lupdate_bag:
    mov     r0, #0x20
    bl      is_key_just_pressed
    cmp     r0, #1
    moveq   r0, #BSTATE_MENU
    streq   r0, [r4]
    beq     .Lturn_continue

    ldr     r6, =g_bag_cursor
    ldr     r7, [r6]
    mov     r0, #0x01
    bl      is_key_just_pressed
    cmp     r0, #1
    subeq   r7, r7, #1
    mov     r0, #0x02
    bl      is_key_just_pressed
    cmp     r0, #1
    addeq   r7, r7, #1

    cmp     r7, #0
    movlt   r7, #0
    cmp     r7, #2
    movgt   r7, #2
    str     r7, [r6]

    mov     r0, #0x10
    bl      is_key_just_pressed
    cmp     r0, #1
    bne     .Lturn_continue

    cmp     r7, #0
    beq     .Luse_pokeball_turn
    cmp     r7, #1
    beq     .Luse_potion_turn
    b       .Lturn_continue

.Luse_pokeball_turn:
    ldr     r0, =g_bag_pokebola
    ldr     r1, [r0]
    cmp     r1, #0
    ble     .Lturn_continue
    sub     r1, r1, #1
    str     r1, [r0]

    ldr     r2, =g_enemy_mon
    ldrh    r0, [r2, #14]
    ldrh    r1, [r2, #12]
    bl      check_capture
    cmp     r0, #1
    moveq   r0, #BSTATE_CAUGHT
    movne   r0, #BSTATE_MSG
    str     r0, [r4]
    b       .Lturn_continue

.Luse_potion_turn:
    ldr     r0, =g_bag_pocao
    ldr     r1, [r0]
    cmp     r1, #0
    ble     .Lturn_continue
    sub     r1, r1, #1
    str     r1, [r0]

    ldr     r0, =g_player_mon
    bl      apply_potion

    bl      enemy_ai_attack
    mov     r0, #BSTATE_MENU
    str     r0, [r4]
    b       .Lturn_continue

.Lupdate_msg:
    mov     r0, #0x10
    bl      is_key_just_pressed
    cmp     r0, #1
    moveq   r0, #BSTATE_MENU
    streq   r0, [r4]
    b       .Lturn_continue

.Lend_win:
    mov     r0, #1
    pop     {r4-r8, pc}

.Lend_lose:
    mov     r0, #2
    pop     {r4-r8, pc}

.Lend_caught:
    mov     r0, #3
    pop     {r4-r8, pc}

.Lend_run:
    mov     r0, #4
    pop     {r4-r8, pc}

.Lturn_continue:
    mov     r0, #0
    pop     {r4-r8, pc}
    .ltorg

// --------------------------------------------------------------------
// execute_battle_round
// --------------------------------------------------------------------
.global execute_battle_round
execute_battle_round:
    push    {r4-r8, lr}

    ldr     r4, =g_player_mon
    ldr     r5, =g_enemy_mon

    ldrb    r6, [r4, #19]
    ldrb    r7, [r5, #19]

    cmp     r6, r7
    bge     .Lplayer_first

    bl      enemy_ai_attack
    ldrh    r0, [r4, #14]
    cmp     r0, #0
    ble     .Lplayer_fainted

    bl      player_exec_move
    ldrh    r0, [r5, #14]
    cmp     r0, #0
    ble     .Lenemy_fainted
    b       .Lround_done

.Lplayer_first:
    bl      player_exec_move
    ldrh    r0, [r5, #14]
    cmp     r0, #0
    ble     .Lenemy_fainted

    bl      enemy_ai_attack
    ldrh    r0, [r4, #14]
    cmp     r0, #0
    ble     .Lplayer_fainted
    b       .Lround_done

.Lenemy_fainted:
    ldr     r0, =g_battle_state
    mov     r1, #BSTATE_WIN
    str     r1, [r0]
    b       .Lround_done

.Lplayer_fainted:
    ldr     r0, =g_battle_state
    mov     r1, #BSTATE_LOSE
    str     r1, [r0]

.Lround_done:
    pop     {r4-r8, pc}
    .ltorg

// --------------------------------------------------------------------
// player_exec_move
// --------------------------------------------------------------------
player_exec_move:
    push    {r4-r8, lr}
    ldr     r4, =g_player_mon
    ldr     r5, =g_enemy_mon
    ldr     r6, =g_move_cursor
    ldr     r6, [r6]

    add     r7, r4, #28
    ldrb    r7, [r7, r6]

    ldr     r8, =table_moves
    mov     r12, #20
    mul     r7, r7, r12
    add     r8, r8, r7

    ldrb    r0, [r8, #9]
    ldrb    r1, [r4, #16]
    ldrb    r2, [r5, #17]

    ldrb    r3, [r8, #8]
    ldrb    r7, [r5, #8]
    ldrb    r12, [r5, #9]
    push    {r0-r2}
    mov     r0, r3
    mov     r1, r7
    mov     r2, r12
    bl      get_dual_type_shift
    mov     r3, r0
    pop     {r0-r2}

    mov     r12, #0
    push    {r12}
    bl      calculate_damage
    add     sp, sp, #4

    ldrh    r1, [r5, #14]
    subs    r1, r1, r0
    movlt   r1, #0
    strh    r1, [r5, #14]

    pop     {r4-r8, pc}
    .ltorg

// --------------------------------------------------------------------
// enemy_ai_attack
// --------------------------------------------------------------------
enemy_ai_attack:
    push    {r4-r8, lr}
    ldr     r4, =g_enemy_mon
    ldr     r5, =g_player_mon

    ldrb    r7, [r4, #28]
    ldr     r8, =table_moves
    mov     r12, #20
    mul     r7, r7, r12
    add     r8, r8, r7

    ldrb    r0, [r8, #9]
    ldrb    r1, [r4, #16]
    ldrb    r2, [r5, #17]

    ldrb    r3, [r8, #8]
    ldrb    r7, [r5, #8]
    ldrb    r12, [r5, #9]
    push    {r0-r2}
    mov     r0, r3
    mov     r1, r7
    mov     r2, r12
    bl      get_dual_type_shift
    mov     r3, r0
    pop     {r0-r2}

    mov     r12, #0
    push    {r12}
    bl      calculate_damage
    add     sp, sp, #4

    ldrh    r1, [r5, #14]
    subs    r1, r1, r0
    movlt   r1, #0
    strh    r1, [r5, #14]

    pop     {r4-r8, pc}
    .ltorg
