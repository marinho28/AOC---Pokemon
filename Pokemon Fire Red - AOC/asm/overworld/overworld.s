// ====================================================================
// OVERWORLD ENGINE - ARMv7 Assembly
// 6 Mapas em Tilemap 20x15, Movimentação do Protagonista, Colisão e Warps
// ====================================================================

.text
.align 2

// Constantes de Mapas
.equ MAP_VILA,   0
.equ MAP_CASA,   1
.equ MAP_LAB,    2
.equ MAP_BOSQUE, 3
.equ MAP_CIDADE, 4
.equ MAP_GINASIO,5

// Constantes de Direção
.equ DIR_DOWN,  0
.equ DIR_UP,    1
.equ DIR_LEFT,  2
.equ DIR_RIGHT, 3

// Variáveis Globais do Overworld
.data
.align 2
.global g_current_map
.global g_player_tx
.global g_player_ty
.global g_player_dir
.global g_wild_encounter_flag

g_current_map:         .word MAP_VILA
g_player_tx:           .word 10
g_player_ty:           .word 8
g_player_dir:          .word DIR_DOWN
g_wild_encounter_flag: .word 0

// Textos de Diálogo de NPCs
.global str_mom_dialog
.global str_prof_dialog
.global str_leader_dialog
str_mom_dialog:    .asciz "MAE: DESCANSE UM POUCO! SEU TIME FOI CURADO."
str_prof_dialog:   .asciz "PROF: CUIDE BEM DO SEU POKEMON NESTA JORNADA!"
str_leader_dialog: .asciz "LIDER: BEM-VINDO AO GINASIO! PREPARE-SE PARA BATALHAR!"
.align 2

.text

// --------------------------------------------------------------------
// is_tile_walkable
// --------------------------------------------------------------------
.global is_tile_walkable
is_tile_walkable:
    cmp     r1, #0
    bxlt    lr
    cmp     r1, #20
    bxge    lr
    cmp     r2, #0
    bxlt    lr
    cmp     r2, #15
    bxge    lr

    ldr     r3, =map_data_table
    lsl     r0, r0, #2
    ldr     r3, [r3, r0]

    mov     r12, #20
    mul     r2, r2, r12
    add     r2, r2, r1
    ldrb    r0, [r3, r2]

    cmp     r0, #2
    moveq   r0, #0
    bxeq    lr
    cmp     r0, #4
    moveq   r0, #0
    bxeq    lr
    cmp     r0, #5
    moveq   r0, #0
    bxeq    lr
    cmp     r0, #6
    moveq   r0, #0
    bxeq    lr
    cmp     r0, #10
    moveq   r0, #0
    bxeq    lr
    cmp     r0, #12
    moveq   r0, #0
    bxeq    lr

    mov     r0, #1
    bx      lr
    .ltorg

// --------------------------------------------------------------------
// render_overworld
// --------------------------------------------------------------------
.global render_overworld
render_overworld:
    push    {r4-r10, lr}

    ldr     r4, =g_current_map
    ldr     r4, [r4]
    ldr     r5, =map_data_table
    lsl     r4, r4, #2
    ldr     r5, [r5, r4]

    mov     r6, #0                 // ty = 0
.Lovw_ty_loop:
    cmp     r6, #15
    bge     .Lovw_draw_player

    mov     r7, #0                 // tx = 0
.Lovw_tx_loop:
    cmp     r7, #20
    bge     .Lovw_next_ty

    mov     r12, #20
    mul     r8, r6, r12
    add     r8, r8, r7
    ldrb    r8, [r5, r8]           // tile_id (0..15)

    lsl     r0, r7, #4             // x = tx * 16
    lsl     r1, r6, #4             // y = ty * 16
    mov     r2, #16
    mov     r3, #16

    movw    r12, #0x45E6           // Default: Grama
    cmp     r8, #1
    movweq  r12, #0xCE73           // Caminho
    cmp     r8, #2
    movweq  r12, #0x1B84           // Árvores / Parede
    cmp     r8, #3
    movweq  r12, #0x2CE4           // Mato Alto
    cmp     r8, #4
    movweq  r12, #0x2CDD           // Água
    cmp     r8, #5
    movweq  r12, #0xB245           // Parede
    cmp     r8, #6
    movweq  r12, #0xD945           // Telhado
    cmp     r8, #7
    movweq  r12, #0x9324           // Porta
    cmp     r8, #8
    movweq  r12, #0xDDF4           // Chão interno
    cmp     r8, #9
    movweq  r12, #0xC1A4           // Tapete
    cmp     r8, #11
    movweq  r12, #0x8410           // Arena

    push    {r12}
    bl      vga_draw_rect
    add     sp, sp, #4

    add     r7, r7, #1
    b       .Lovw_tx_loop

.Lovw_next_ty:
    add     r6, r6, #1
    b       .Lovw_ty_loop

.Lovw_draw_player:
    b       .Lpool_skip_ov1
    .ltorg
.Lpool_skip_ov1:

    ldr     r4, =g_player_tx
    ldr     r4, [r4]
    lsl     r0, r4, #4

    ldr     r5, =g_player_ty
    ldr     r5, [r5]
    lsl     r1, r5, #4

    mov     r2, #16
    mov     r3, #16

    ldr     r6, =g_player_dir
    ldr     r6, [r6]

    ldr     r7, =sprite_player_down
    cmp     r6, #DIR_UP
    ldreq   r7, =sprite_player_up
    cmp     r6, #DIR_LEFT
    ldreq   r7, =sprite_player_left
    cmp     r6, #DIR_RIGHT
    ldreq   r7, =sprite_player_right

    push    {r7}
    bl      draw_sprite_transparent
    add     sp, sp, #4

    pop     {r4-r10, pc}
    .ltorg

// --------------------------------------------------------------------
// update_overworld
// --------------------------------------------------------------------
.global update_overworld
update_overworld:
    push    {r4-r9, lr}

    bl      update_inputs

    ldr     r4, =g_player_tx
    ldr     r5, [r4]
    ldr     r6, =g_player_ty
    ldr     r7, [r6]
    ldr     r8, =g_player_dir

    mov     r9, #0

    mov     r0, #0x01
    bl      is_key_just_pressed
    cmp     r0, #1
    beq     .Lmove_up

    mov     r0, #0x02
    bl      is_key_just_pressed
    cmp     r0, #1
    beq     .Lmove_down

    mov     r0, #0x04
    bl      is_key_just_pressed
    cmp     r0, #1
    beq     .Lmove_left

    mov     r0, #0x08
    bl      is_key_just_pressed
    cmp     r0, #1
    beq     .Lmove_right

    b       .Lovw_check_events

.Lmove_up:
    mov     r0, #DIR_UP
    str     r0, [r8]
    sub     r2, r7, #1
    mov     r1, r5
    ldr     r0, =g_current_map
    ldr     r0, [r0]
    bl      is_tile_walkable
    cmp     r0, #1
    subeq   r7, r7, #1
    moveq   r9, #1
    b       .Lovw_apply_move

.Lmove_down:
    mov     r0, #DIR_DOWN
    str     r0, [r8]
    add     r2, r7, #1
    mov     r1, r5
    ldr     r0, =g_current_map
    ldr     r0, [r0]
    bl      is_tile_walkable
    cmp     r0, #1
    addeq   r7, r7, #1
    moveq   r9, #1
    b       .Lovw_apply_move

.Lmove_left:
    mov     r0, #DIR_LEFT
    str     r0, [r8]
    sub     r1, r5, #1
    mov     r2, r7
    ldr     r0, =g_current_map
    ldr     r0, [r0]
    bl      is_tile_walkable
    cmp     r0, #1
    subeq   r5, r5, #1
    moveq   r9, #1
    b       .Lovw_apply_move

.Lmove_right:
    mov     r0, #DIR_RIGHT
    str     r0, [r8]
    add     r1, r5, #1
    mov     r2, r7
    ldr     r0, =g_current_map
    ldr     r0, [r0]
    bl      is_tile_walkable
    cmp     r0, #1
    addeq   r5, r5, #1
    moveq   r9, #1

.Lovw_apply_move:
    str     r5, [r4]
    str     r7, [r6]

.Lovw_check_events:
    b       .Lpool_skip_ov2
    .ltorg
.Lpool_skip_ov2:

    cmp     r9, #1
    bne     .Lovw_no_battle

    ldr     r8, =g_current_map
    ldr     r0, [r8]

    cmp     r0, #MAP_VILA
    bne     .Lcheck_warp_casa

    cmp     r5, #5
    cmpeq   r7, #6
    moveq   r1, #MAP_CASA
    streq   r1, [r8]
    moveq   r1, #10
    streq   r1, [r4]
    moveq   r1, #13
    streq   r1, [r6]
    beq     .Lovw_no_battle

    cmp     r5, #14
    cmpeq   r7, #6
    moveq   r1, #MAP_LAB
    streq   r1, [r8]
    moveq   r1, #10
    streq   r1, [r4]
    moveq   r1, #13
    streq   r1, [r6]
    beq     .Lovw_no_battle

    cmp     r7, #0
    moveq   r1, #MAP_BOSQUE
    streq   r1, [r8]
    moveq   r1, #14
    streq   r1, [r6]
    beq     .Lovw_no_battle
    b       .Lovw_check_wild

.Lcheck_warp_casa:
    cmp     r0, #MAP_CASA
    bne     .Lcheck_warp_lab
    cmp     r7, #14
    moveq   r1, #MAP_VILA
    streq   r1, [r8]
    moveq   r1, #5
    streq   r1, [r4]
    moveq   r1, #7
    streq   r1, [r6]
    beq     .Lovw_no_battle
    b       .Lovw_no_battle

.Lcheck_warp_lab:
    cmp     r0, #MAP_LAB
    bne     .Lcheck_warp_bosque
    cmp     r7, #14
    moveq   r1, #MAP_VILA
    streq   r1, [r8]
    moveq   r1, #14
    streq   r1, [r4]
    moveq   r1, #7
    streq   r1, [r6]
    beq     .Lovw_no_battle
    b       .Lovw_no_battle

.Lcheck_warp_bosque:
    cmp     r0, #MAP_BOSQUE
    bne     .Lcheck_warp_cidade
    cmp     r7, #14
    moveq   r1, #MAP_VILA
    streq   r1, [r8]
    moveq   r1, #1
    streq   r1, [r6]
    beq     .Lovw_no_battle

    cmp     r7, #0
    moveq   r1, #MAP_CIDADE
    streq   r1, [r8]
    moveq   r1, #14
    streq   r1, [r6]
    beq     .Lovw_no_battle

.Lovw_check_wild:
    cmp     r0, #MAP_BOSQUE
    bne     .Lovw_no_battle

    ldr     r3, =map_data_table
    lsl     r0, r0, #2
    ldr     r3, [r3, r0]
    mov     r12, #20
    mul     r2, r7, r12
    add     r2, r2, r5
    ldrb    r2, [r3, r2]
    cmp     r2, #3
    bne     .Lovw_no_battle

    bl      next_rand
    and     r0, r0, #0x03
    cmp     r0, #0
    beq     .Ltrigger_wild_battle

    b       .Lovw_no_battle

.Lcheck_warp_cidade:
    cmp     r0, #MAP_CIDADE
    bne     .Lcheck_warp_ginasio
    cmp     r5, #15
    cmpeq   r7, #6
    moveq   r1, #MAP_GINASIO
    streq   r1, [r8]
    moveq   r1, #10
    streq   r1, [r4]
    moveq   r1, #13
    streq   r1, [r6]
    beq     .Lovw_no_battle

    cmp     r7, #14
    moveq   r1, #MAP_BOSQUE
    streq   r1, [r8]
    moveq   r1, #1
    streq   r1, [r6]
    beq     .Lovw_no_battle
    b       .Lovw_no_battle

.Lcheck_warp_ginasio:
    cmp     r0, #MAP_GINASIO
    bne     .Lovw_no_battle
    cmp     r7, #14
    moveq   r1, #MAP_CIDADE
    streq   r1, [r8]
    moveq   r1, #15
    streq   r1, [r4]
    moveq   r1, #7
    streq   r1, [r6]
    beq     .Lovw_no_battle

.Ltrigger_wild_battle:
    mov     r0, #1
    pop     {r4-r9, pc}

.Lovw_no_battle:
    mov     r0, #0
    pop     {r4-r9, pc}
    .ltorg

// --------------------------------------------------------------------
// TABELAS DE DADOS DOS 6 MAPAS
// --------------------------------------------------------------------
.data
.align 2
.global map_data_table
map_data_table:
    .word map_vila_tiles
    .word map_casa_tiles
    .word map_lab_tiles
    .word map_bosque_tiles
    .word map_cidade_tiles
    .word map_ginasio_tiles

map_vila_tiles:
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 6, 6, 6, 6, 0, 0, 1, 1, 1, 1, 0, 6, 6, 6, 6, 0, 0, 2
    .byte 2, 0, 6, 6, 6, 6, 0, 0, 1, 1, 1, 1, 0, 6, 6, 6, 6, 0, 0, 2
    .byte 2, 0, 5, 5, 5, 5, 0, 0, 1, 1, 1, 1, 0, 5, 5, 5, 5, 0, 0, 2
    .byte 2, 0, 5, 5, 5, 5, 0, 0, 1, 1, 1, 1, 0, 5, 5, 5, 5, 0, 0, 2
    .byte 2, 0, 5, 5, 5, 7, 0, 0, 1, 1, 1, 1, 0, 5, 5, 5, 7, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 4, 4, 4, 4, 4, 0, 0, 1, 1, 1, 1, 0, 0, 4, 4, 4, 4, 4, 2
    .byte 2, 4, 4, 4, 4, 4, 4, 0, 1, 1, 1, 1, 0, 4, 4, 4, 4, 4, 4, 2
    .byte 2, 4, 4, 4, 4, 4, 4, 0, 0, 1, 1, 0, 0, 4, 4, 4, 4, 4, 4, 2
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2

map_casa_tiles:
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 10,10, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 10,10, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9, 9, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9, 9, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9, 9, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9, 9, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 7, 7, 2, 2, 2, 2, 2, 2, 2, 2, 2

map_lab_tiles:
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 10,10,10, 8, 8, 8, 8, 8, 8, 8, 8, 8, 10,10,10, 8, 8, 2
    .byte 2, 8, 10,10,10, 8, 8, 8, 8, 8, 8, 8, 8, 8, 10,10,10, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 10,10,10,10, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 10,10,10,10, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 7, 7, 2, 2, 2, 2, 2, 2, 2, 2, 2

map_bosque_tiles:
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 3, 3, 3, 3, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 3, 3, 3, 3, 2
    .byte 2, 3, 3, 3, 3, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 3, 3, 3, 3, 2
    .byte 2, 3, 3, 3, 3, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 3, 3, 3, 3, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 2
    .byte 2, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 2
    .byte 2, 3, 3, 3, 3, 3, 0, 0, 1, 1, 1, 1, 0, 0, 3, 3, 3, 3, 3, 2
    .byte 2, 3, 3, 3, 3, 3, 0, 0, 1, 1, 1, 1, 0, 0, 3, 3, 3, 3, 3, 2
    .byte 2, 3, 3, 3, 3, 3, 0, 0, 1, 1, 1, 1, 0, 0, 3, 3, 3, 3, 3, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2

map_cidade_tiles:
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2
    .byte 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2
    .byte 2, 1, 6, 6, 6, 1, 1, 1, 1, 1, 1, 1, 6, 6, 6, 6, 6, 1, 1, 2
    .byte 2, 1, 6, 6, 6, 1, 1, 1, 1, 1, 1, 1, 6, 6, 6, 6, 6, 1, 1, 2
    .byte 2, 1, 5, 5, 5, 1, 1, 1, 1, 1, 1, 1, 5, 5, 5, 5, 5, 1, 1, 2
    .byte 2, 1, 5, 5, 5, 1, 1, 1, 1, 1, 1, 1, 5, 5, 5, 5, 5, 1, 1, 2
    .byte 2, 1, 5, 7, 5, 1, 1, 1, 1, 1, 1, 1, 5, 5, 5, 7, 5, 1, 1, 2
    .byte 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2
    .byte 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2
    .byte 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2

map_ginasio_tiles:
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 11,11,11,11,11,11,11,11,11,11, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 11,11,11,11,11,11,11,11,11,11, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 11,11,11,11,11,11,11,11,11,11, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 11,11,11,11,11,11,11,11,11,11, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 11,11,11,11,11,11,11,11,11,11, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 2
    .byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 7, 7, 2, 2, 2, 2, 2, 2, 2, 2, 2
