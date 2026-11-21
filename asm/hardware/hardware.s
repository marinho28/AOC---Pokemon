// ====================================================================
// HARDWARE DRIVERS - CPUlator ARMv7 (Altera DE1-SoC)
// VGA Pixel Buffer (0xC8000000), PS/2 Keyboard (0xFF200100), KEYs, Timer
// ====================================================================

.text
.align 2

// Constantes de Endereço de Hardware
.equ VGA_BASE,    0xC8000000
.equ PS2_BASE,    0xFF200100
.equ KEYS_BASE,   0xFF200050
.equ TIMER_BASE,  0xFF202000

// Estado dos botões (1 = pressionado nesta iteração, 0 = solto)
.data
.align 2
.global g_input_state
.global g_prev_input_state
g_input_state:       .word 0
g_prev_input_state:  .word 0
ps2_extended_flag:   .byte 0
ps2_break_flag:      .byte 0
.align 2

.text

// --------------------------------------------------------------------
// vga_clear_screen: Preenche todo o buffer VGA 320x240 com uma cor RGB565
// r0 = cor RGB565 (16 bits)
// --------------------------------------------------------------------
.global vga_clear_screen
vga_clear_screen:
    push    {r4-r7, lr}
    uxth    r0, r0                 // Mascara 16 bits nativamente (sem erro de imediato)
    orr     r0, r0, r0, lsl #16    // Duplica cor para 32 bits (2 pixels por word)
    mov     r4, r0
    mov     r5, r0
    mov     r6, r0
    mov     r7, r0

    ldr     r1, =VGA_BASE
    mov     r2, #0                 // y = 0
.Lclear_y_loop:
    mov     r3, #0                 // x = 0 (320 pixels = 160 words = 40 blocos de 4 words)
    lsl     r12, r2, #10
    add     r12, r1, r12

.Lclear_x_loop:
    stmia   r12!, {r4-r7}          // Escreve 8 pixels (16 bytes)
    stmia   r12!, {r4-r7}          // +8 = 16 pixels
    add     r3, r3, #16
    cmp     r3, #320
    blt     .Lclear_x_loop

    add     r2, r2, #1
    cmp     r2, #240
    blt     .Lclear_y_loop

    pop     {r4-r7, pc}
    .ltorg

// --------------------------------------------------------------------
// vga_draw_rect: Desenha retângulo preenchido
// r0 = x (0..319), r1 = y (0..239), r2 = w, r3 = h, [sp] = cor RGB565
// --------------------------------------------------------------------
.global vga_draw_rect
vga_draw_rect:
    push    {r4-r8, lr}
    ldr     r4, [sp, #24]          // Cor RGB565
    uxth    r4, r4                 // Mascara 16 bits nativamente

    // Limites de segurança
    cmp     r0, #320
    bge     .Lrect_end
    cmp     r1, #240
    bge     .Lrect_end
    add     r5, r0, r2             // x_max
    cmp     r5, #320
    movgt   r5, #320
    add     r6, r1, r3             // y_max
    cmp     r6, #240
    movgt   r6, #240

    ldr     r7, =VGA_BASE
    mov     r8, r1                 // cur_y = y

.Lrect_y_loop:
    cmp     r8, r6
    bge     .Lrect_end

    lsl     r12, r8, #10           // cur_y << 10
    add     r12, r7, r12
    lsl     r2, r0, #1             // x << 1
    add     r12, r12, r2           // ptr = VGA_BASE + (cur_y << 10) + (cur_x << 1)

    mov     r2, r0                 // cur_x = x
.Lrect_x_loop:
    cmp     r2, r5
    bge     .Lrect_next_y
    strh    r4, [r12], #2
    add     r2, r2, #1
    b       .Lrect_x_loop

.Lrect_next_y:
    add     r8, r8, #1
    b       .Lrect_y_loop

.Lrect_end:
    pop     {r4-r8, pc}
    .ltorg

// --------------------------------------------------------------------
// vga_plot_pixel: Plota um único pixel
// r0 = x, r1 = y, r2 = cor RGB565
// --------------------------------------------------------------------
.global vga_plot_pixel
vga_plot_pixel:
    cmp     r0, #320
    bxge    lr
    cmp     r1, #240
    bxge    lr
    ldr     r3, =VGA_BASE
    lsl     r12, r1, #10
    add     r3, r3, r12
    lsl     r12, r0, #1
    add     r3, r3, r12
    strh    r2, [r3]
    bx      lr
    .ltorg

// --------------------------------------------------------------------
// update_inputs: Lê teclado PS/2 e KEYs da DE1-SoC e atualiza g_input_state
// --------------------------------------------------------------------
.global update_inputs
update_inputs:
    push    {r4-r6, lr}

    // Salva estado anterior
    ldr     r4, =g_input_state
    ldr     r5, [r4]
    ldr     r6, =g_prev_input_state
    str     r5, [r6]

    // Lê teclado PS/2 enquanto houver bytes válidos
    ldr     r6, =PS2_BASE
.Lps2_poll_loop:
    ldr     r0, [r6]
    tst     r0, #0x8000            // Bit 15 = RVALID
    beq     .Lcheck_hardware_keys

    and     r1, r0, #0xFF          // Byte lido do PS/2

    // Prefixo estendido 0xE0
    cmp     r1, #0xE0
    beq     .Lset_extended

    // Prefixo de liberação 0xF0
    cmp     r1, #0xF0
    beq     .Lset_break

    // Byte normal ou scan code após prefixo
    ldr     r2, =ps2_extended_flag
    ldrb    r3, [r2]
    ldr     r0, =ps2_break_flag
    ldrb    r12, [r0]

    // Reseta flags
    mov     r0, #0
    strb    r0, [r2]
    ldr     r2, =ps2_break_flag
    strb    r0, [r2]

    mov     r2, #0                 // Máscara do bit

    // W (0x1D) ou Seta Cima (0x75 estendida)
    cmp     r1, #0x1D
    moveq   r2, #0x01
    cmp     r1, #0x75
    cmpeq   r3, #1
    moveq   r2, #0x01

    // S (0x1B) ou Seta Baixo (0x72 estendida)
    cmp     r1, #0x1B
    moveq   r2, #0x02
    cmp     r1, #0x72
    cmpeq   r3, #1
    moveq   r2, #0x02

    // A (0x1C) ou Seta Esquerda (0x6B estendida)
    cmp     r1, #0x1C
    moveq   r2, #0x04
    cmp     r1, #0x6B
    cmpeq   r3, #1
    moveq   r2, #0x04

    // D (0x23) ou Seta Direita (0x74 estendida)
    cmp     r1, #0x23
    moveq   r2, #0x08
    cmp     r1, #0x74
    cmpeq   r3, #1
    moveq   r2, #0x08

    // Enter (0x5A) ou Espaço (0x29) -> ACTION_A
    cmp     r1, #0x5A
    moveq   r2, #0x10
    cmp     r1, #0x29
    moveq   r2, #0x10

    // Esc (0x76) ou Backspace (0x66) -> ACTION_B
    cmp     r1, #0x76
    moveq   r2, #0x20
    cmp     r1, #0x66
    moveq   r2, #0x20

    cmp     r2, #0
    beq     .Lps2_poll_loop

    // Aplica make/break
    cmp     r12, #1
    biceq   r5, r5, r2
    orrne   r5, r5, r2
    str     r5, [r4]
    b       .Lps2_poll_loop

.Lset_extended:
    ldr     r2, =ps2_extended_flag
    mov     r0, #1
    strb    r0, [r2]
    b       .Lps2_poll_loop

.Lset_break:
    ldr     r2, =ps2_break_flag
    mov     r0, #1
    strb    r0, [r2]
    b       .Lps2_poll_loop

.Lcheck_hardware_keys:
    ldr     r6, =KEYS_BASE
    ldr     r0, [r6]
    tst     r0, #0x01
    orrne   r5, r5, #0x10
    tst     r0, #0x02
    orrne   r5, r5, #0x20
    tst     r0, #0x04
    orrne   r5, r5, #0x04
    tst     r0, #0x08
    orrne   r5, r5, #0x08

    str     r5, [r4]
    pop     {r4-r6, pc}
    .ltorg

// --------------------------------------------------------------------
// is_key_just_pressed
// --------------------------------------------------------------------
.global is_key_just_pressed
is_key_just_pressed:
    ldr     r1, =g_input_state
    ldr     r1, [r1]
    ldr     r2, =g_prev_input_state
    ldr     r2, [r2]

    and     r1, r1, r0
    and     r2, r2, r0
    cmp     r1, #0
    moveq   r0, #0
    bxeq    lr
    cmp     r2, #0
    movne   r0, #0
    moveq   r0, #1
    bx      lr
    .ltorg

// --------------------------------------------------------------------
// delay_frames
// --------------------------------------------------------------------
.global delay_frames
delay_frames:
    push    {r4, lr}
.Ldelay_outer:
    cmp     r0, #0
    ble     .Ldelay_done
    mov     r4, #20000
.Ldelay_inner:
    subs    r4, r4, #1
    bne     .Ldelay_inner
    subs    r0, r0, #1
    b       .Ldelay_outer
.Ldelay_done:
    pop     {r4, pc}
    .ltorg
