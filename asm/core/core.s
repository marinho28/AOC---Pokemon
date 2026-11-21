// ====================================================================
// CORE GAME LOGIC - ARMv7 Assembly
// Relações de Tipo, Fórmulas de Dano (Shifts), Progressão, Itens e RNG
// ====================================================================

.text
.align 2

// Constantes
.equ TYPE_NONE, 6

// Estado global do RNG
.data
.align 2
.global g_rng_seed
g_rng_seed: .word 0x12345678

.text

// --------------------------------------------------------------------
// next_rand: Retorna número pseudoaleatório de 32 bits em r0
// --------------------------------------------------------------------
.global next_rand
next_rand:
    ldr     r1, =g_rng_seed
    ldr     r0, [r1]
    ldr     r2, =1664525
    ldr     r3, =1013904223
    mla     r0, r0, r2, r3
    str     r0, [r1]
    bx      lr
    .ltorg

// --------------------------------------------------------------------
// rand_range: Retorna valor pseudoaleatório no intervalo [min, max]
// --------------------------------------------------------------------
.global rand_range
rand_range:
    push    {r4-r6, lr}
    mov     r4, r0                 // min
    mov     r5, r1                 // max
    sub     r6, r5, r4             // diff = max - min
    add     r6, r6, #1             // range = diff + 1

    bl      next_rand
    bic     r0, r0, #0x80000000    // Garante positivo (substitui and 0x7FFFFFFF)
.Lrand_mod:
    cmp     r0, r6
    blt     .Lrand_mod_done
    mov     r1, r6
.Lrand_shift:
    lsl     r2, r1, #1
    cmp     r0, r2
    movge   r1, r2
    bge     .Lrand_shift
    sub     r0, r0, r1
    b       .Lrand_mod

.Lrand_mod_done:
    add     r0, r4, r0
    pop     {r4-r6, pc}
    .ltorg

// --------------------------------------------------------------------
// get_type_relation
// --------------------------------------------------------------------
.global get_type_relation
get_type_relation:
    cmp     r0, #0
    blt     .Lrel_neutral
    cmp     r0, #5
    bgt     .Lrel_neutral
    cmp     r1, #0
    blt     .Lrel_neutral
    cmp     r1, #5
    bgt     .Lrel_neutral

    mov     r2, #6
    mul     r0, r0, r2
    add     r0, r0, r1
    ldr     r1, =tabela_tipos
    ldrsb   r0, [r1, r0]
    bx      lr

.Lrel_neutral:
    mov     r0, #0
    bx      lr
    .ltorg

// --------------------------------------------------------------------
// get_dual_type_shift
// --------------------------------------------------------------------
.global get_dual_type_shift
get_dual_type_shift:
    push    {r4-r6, lr}
    mov     r4, r0
    mov     r5, r1
    mov     r6, r2

    mov     r0, r4
    mov     r1, r5
    bl      get_type_relation
    mov     r5, r0

    cmp     r6, #TYPE_NONE
    beq     .Lshift_done
    cmp     r6, r5
    beq     .Lshift_done

    mov     r0, r4
    mov     r1, r6
    bl      get_type_relation
    add     r5, r5, r0

.Lshift_done:
    mov     r0, r5
    pop     {r4-r6, pc}
    .ltorg

// --------------------------------------------------------------------
// calculate_damage
// --------------------------------------------------------------------
.global calculate_damage
calculate_damage:
    push    {r4, lr}
    cmp     r0, #0
    beq     .Ldmg_zero

    lsl     r4, r0, #1             // poder << 1
    add     r4, r4, r1             // + atq
    sub     r4, r4, r2             // - def
    cmp     r4, #1
    movlt   r4, #1

    cmp     r3, #0
    bgt     .Ldmg_shift_left
    blt     .Ldmg_shift_right
    b       .Ldmg_check_crit

.Ldmg_shift_left:
    lsl     r4, r4, r3
    b       .Ldmg_check_crit

.Ldmg_shift_right:
    rsb     r3, r3, #0
    lsr     r4, r4, r3
    cmp     r4, #1
    movlt   r4, #1

.Ldmg_check_crit:
    ldr     r12, [sp, #8]
    cmp     r12, #1
    lsleq   r4, r4, #1

    cmp     r4, #1
    movlt   r4, #1
    mov     r0, r4
    pop     {r4, pc}

.Ldmg_zero:
    mov     r0, #0
    pop     {r4, pc}
    .ltorg

// --------------------------------------------------------------------
// init_creature
// --------------------------------------------------------------------
.global init_creature
init_creature:
    push    {r4-r8, lr}
    mov     r4, r0
    mov     r5, r1
    mov     r6, r2

    mov     r0, #0
    mov     r1, #0
.Lzero_mon:
    str     r0, [r4, r1]
    add     r1, r1, #4
    cmp     r1, #64
    blt     .Lzero_mon

    ldr     r7, =table_species
    lsl     r8, r5, #5
    add     r7, r7, r8

    str     r5, [r4, #0]
    ldr     r0, [r7, #4]
    str     r0, [r4, #4]
    ldrb    r0, [r7, #8]
    strb    r0, [r4, #8]
    ldrb    r0, [r7, #9]
    strb    r0, [r4, #9]
    strb    r6, [r4, #10]
    mov     r0, #'M'
    strb    r0, [r4, #11]

    ldrb    r0, [r7, #10]          // hp_base
    ldrb    r1, [r7, #11]          // atq_base
    ldrb    r2, [r7, #12]          // def_base
    ldrb    r3, [r7, #13]          // agi_base

    sub     r8, r6, #5
    lsl     r12, r8, #2
    add     r0, r0, r12
    add     r1, r1, r8
    add     r2, r2, r8
    add     r3, r3, r8

    strh    r0, [r4, #12]          // max_hp
    strh    r0, [r4, #14]          // current_hp
    strb    r1, [r4, #16]          // attack
    strb    r2, [r4, #17]          // defense
    strb    r3, [r4, #18]          // agility
    strb    r3, [r4, #19]          // battle_agility

    mov     r0, #10
    mul     r0, r6, r0
    str     r0, [r4, #24]

    ldrb    r0, [r7, #14]
    strb    r0, [r4, #28]
    ldrb    r1, [r7, #15]
    strb    r1, [r4, #29]
    ldrb    r2, [r7, #16]
    strb    r2, [r4, #30]
    ldrb    r3, [r7, #17]
    strb    r3, [r4, #31]

    ldr     r8, =table_moves
    mov     r12, #20
    mul     r0, r0, r12
    add     r0, r8, r0
    ldrb    r0, [r0, #10]
    strb    r0, [r4, #32]

    mul     r1, r1, r12
    add     r1, r8, r1
    ldrb    r1, [r1, #10]
    strb    r1, [r4, #33]

    mul     r2, r2, r12
    add     r2, r8, r2
    ldrb    r2, [r2, #10]
    strb    r2, [r4, #34]

    mov     r3, #99
    strb    r3, [r4, #35]

    ldrb    r0, [r7, #18]
    str     r0, [r4, #36]

    pop     {r4-r8, pc}
    .ltorg

// --------------------------------------------------------------------
// check_capture
// --------------------------------------------------------------------
.global check_capture
check_capture:
    lsl     r0, r0, #2
    cmp     r0, r1
    movlt   r0, #1
    movge   r0, #0
    bx      lr
    .ltorg

// --------------------------------------------------------------------
// apply_potion
// --------------------------------------------------------------------
.global apply_potion
apply_potion:
    ldrh    r1, [r0, #12]
    ldrh    r2, [r0, #14]
    cmp     r2, #0
    moveq   r0, #0
    bxeq    lr

    mov     r3, #51
    mul     r3, r1, r3
    lsr     r3, r3, #7
    cmp     r3, #1
    movlt   r3, #1

    add     r2, r2, r3
    cmp     r2, r1
    movgt   r2, r1
    strh    r2, [r0, #14]
    mov     r0, r3
    bx      lr
    .ltorg

// --------------------------------------------------------------------
// apply_revive
// --------------------------------------------------------------------
.global apply_revive
apply_revive:
    ldrh    r1, [r0, #12]
    ldrh    r2, [r0, #14]
    cmp     r2, #0
    movne   r0, #0
    bxne    lr

    lsr     r1, r1, #1
    cmp     r1, #1
    movlt   r1, #1
    strh    r1, [r0, #14]
    mov     r0, r1
    bx      lr
    .ltorg
