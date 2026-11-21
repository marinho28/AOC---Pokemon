// ====================================================================
// GRAPHICS SUBSYSTEM - ARMv7 Assembly
// Sprite Blitting (com transparência Color-Key 0xF81F), Fonte 8x8 e HUD
// ====================================================================

.text
.align 2

.equ VGA_BASE, 0xC8000000
.equ COLOR_KEY, 0xF81F

// Cores comuns em RGB565
.equ COLOR_BLACK,       0x0000
.equ COLOR_WHITE,       0xFFFF
.equ COLOR_RED,         0xF800
.equ COLOR_GREEN,       0x07E0
.equ COLOR_YELLOW,      0xFDE0
.equ COLOR_BLUE,        0x001F
.equ COLOR_CYAN,        0x07FF
.equ COLOR_DARK_GRAY,   0x3186
.equ COLOR_LIGHT_BEIGE, 0xEF7B
.equ COLOR_BORDER_DARK, 0x2965

// --------------------------------------------------------------------
// draw_sprite_transparent
// --------------------------------------------------------------------
.global draw_sprite_transparent
draw_sprite_transparent:
    push    {r4-r10, lr}
    ldr     r4, [sp, #32]
    cmp     r4, #0
    beq     .Ldraw_sp_done

    mov     r5, r0
    mov     r6, r1
    mov     r7, r2
    mov     r8, r3

    ldr     r9, =VGA_BASE
    ldr     r10, =COLOR_KEY

    mov     r1, #0
.Lsp_row_loop:
    cmp     r1, r8
    bge     .Ldraw_sp_done

    add     r3, r6, r1
    cmp     r3, #0
    blt     .Lsp_skip_row
    cmp     r3, #240
    bge     .Ldraw_sp_done

    lsl     r12, r3, #10
    add     r12, r9, r12

    mov     r0, #0
.Lsp_col_loop:
    cmp     r0, r7
    bge     .Lsp_skip_row

    ldrh    r2, [r4], #2

    add     r3, r5, r0
    cmp     r3, #0
    blt     .Lsp_next_col
    cmp     r3, #320
    bge     .Lsp_next_col

    cmp     r2, r10
    beq     .Lsp_next_col

    lsl     r3, r3, #1
    strh    r2, [r12, r3]

.Lsp_next_col:
    add     r0, r0, #1
    b       .Lsp_col_loop

.Lsp_skip_row:
    add     r1, r1, #1
    b       .Lsp_row_loop

.Ldraw_sp_done:
    pop     {r4-r10, pc}
    .ltorg

// --------------------------------------------------------------------
// draw_background_320x140
// --------------------------------------------------------------------
.global draw_background_320x140
draw_background_320x140:
    push    {r4-r7, lr}
    mov     r4, r0
    ldr     r5, =VGA_BASE
    mov     r1, #0
.Lbg_y_loop:
    cmp     r1, #140
    bge     .Lbg_done
    lsl     r12, r1, #10
    add     r12, r5, r12
    mov     r2, #0
.Lbg_x_loop:
    cmp     r2, #320
    bge     .Lbg_next_y
    ldmia   r4!, {r6, r7}
    stmia   r12!, {r6, r7}
    ldmia   r4!, {r6, r7}
    stmia   r12!, {r6, r7}
    add     r2, r2, #8
    b       .Lbg_x_loop
.Lbg_next_y:
    add     r1, r1, #1
    b       .Lbg_y_loop
.Lbg_done:
    pop     {r4-r7, pc}
    .ltorg

// --------------------------------------------------------------------
// draw_char_8x8
// --------------------------------------------------------------------
.global draw_char_8x8
draw_char_8x8:
    push    {r4-r9, lr}
    and     r2, r2, #0xFF
    cmp     r2, #0x20
    blt     .Lchar_done
    cmp     r2, #0x7E
    bgt     .Lchar_done

    sub     r2, r2, #0x20
    ldr     r4, =font_data_8x8
    lsl     r2, r2, #3
    add     r4, r4, r2

    ldr     r5, =VGA_BASE
    mov     r6, #0

.Lchar_row_loop:
    cmp     r6, #8
    bge     .Lchar_done

    add     r7, r1, r6
    cmp     r7, #0
    blt     .Lchar_next_row
    cmp     r7, #240
    bge     .Lchar_done

    lsl     r12, r7, #10
    add     r12, r5, r12

    ldrb    r8, [r4, r6]
    mov     r9, #0

.Lchar_col_loop:
    cmp     r9, #8
    bge     .Lchar_next_row

    mov     r2, #0x80
    lsr     r2, r2, r9
    tst     r8, r2
    beq     .Lchar_skip_pixel

    add     r2, r0, r9
    cmp     r2, #0
    blt     .Lchar_skip_pixel
    cmp     r2, #320
    bge     .Lchar_skip_pixel

    lsl     r2, r2, #1
    strh    r3, [r12, r2]

.Lchar_skip_pixel:
    add     r9, r9, #1
    b       .Lchar_col_loop

.Lchar_next_row:
    add     r6, r6, #1
    b       .Lchar_row_loop

.Lchar_done:
    pop     {r4-r9, pc}
    .ltorg

// --------------------------------------------------------------------
// draw_string
// --------------------------------------------------------------------
.global draw_string
draw_string:
    push    {r4-r8, lr}
    mov     r4, r0
    mov     r5, r1
    mov     r6, r2
    mov     r7, r3
.Lstr_loop:
    ldrb    r8, [r6], #1
    cmp     r8, #0
    beq     .Lstr_done
    cmp     r8, #'\n'
    beq     .Lstr_newline

    mov     r0, r4
    mov     r1, r5
    mov     r2, r8
    mov     r3, r7
    bl      draw_char_8x8
    add     r4, r4, #8
    cmp     r4, #312
    blt     .Lstr_loop

.Lstr_newline:
    mov     r4, #8
    add     r5, r5, #10
    b       .Lstr_loop

.Lstr_done:
    pop     {r4-r8, pc}
    .ltorg

// --------------------------------------------------------------------
// draw_number
// --------------------------------------------------------------------
.global draw_number
draw_number:
    push    {r4-r8, lr}
    mov     r4, r0
    mov     r5, r1
    mov     r6, r2
    mov     r7, r3

    sub     sp, sp, #16
    mov     r0, sp
    mov     r1, #0
    strb    r1, [r0, #15]
    add     r8, r0, #15

    cmp     r6, #0
    bne     .Lnum_convert
    sub     r8, r8, #1
    mov     r1, #'0'
    strb    r1, [r8]
    b       .Lnum_print

.Lnum_convert:
.Lnum_div_loop:
    cmp     r6, #0
    beq     .Lnum_print

    mov     r1, #0
    mov     r2, r6
.Ldiv10_sub:
    cmp     r2, #10
    blt     .Ldiv10_found
    sub     r2, r2, #10
    add     r1, r1, #1
    b       .Ldiv10_sub

.Ldiv10_found:
    add     r2, r2, #'0'
    sub     r8, r8, #1
    strb    r2, [r8]
    mov     r6, r1
    b       .Lnum_div_loop

.Lnum_print:
    mov     r0, r4
    mov     r1, r5
    mov     r2, r8
    mov     r3, r7
    bl      draw_string

    add     sp, sp, #16
    pop     {r4-r8, pc}
    .ltorg

// --------------------------------------------------------------------
// draw_hp_bar
// --------------------------------------------------------------------
.global draw_hp_bar
draw_hp_bar:
    push    {r4-r10, lr}
    ldr     r4, [sp, #32]
    mov     r5, r0
    mov     r6, r1
    mov     r7, r2
    mov     r8, r3

    mov     r0, r5
    mov     r1, r6
    mov     r2, r4
    mov     r3, #4
    movw    r12, #COLOR_DARK_GRAY
    push    {r12}
    bl      vga_draw_rect
    add     sp, sp, #4

    cmp     r7, #0
    ble     .Lhp_bar_done

    mul     r0, r7, r4
    mov     r1, #0
.Lhp_div_loop:
    cmp     r0, r8
    blt     .Lhp_div_done
    sub     r0, r0, r8
    add     r1, r1, #1
    cmp     r1, r4
    bge     .Lhp_div_done
    b       .Lhp_div_loop

.Lhp_div_done:
    cmp     r1, #1
    movlt   r1, #1
    mov     r9, r1

    lsl     r0, r7, #1
    cmp     r0, r8
    bgt     .Lhp_color_green

    mov     r0, #5
    mul     r2, r7, r0
    cmp     r2, r8
    bge     .Lhp_color_yellow

    movw    r10, #COLOR_RED
    b       .Lhp_draw_fill

.Lhp_color_green:
    movw    r10, #COLOR_GREEN
    b       .Lhp_draw_fill

.Lhp_color_yellow:
    movw    r10, #COLOR_YELLOW

.Lhp_draw_fill:
    mov     r0, r5
    mov     r1, r6
    mov     r2, r9
    mov     r3, #4
    push    {r10}
    bl      vga_draw_rect
    add     sp, sp, #4

.Lhp_bar_done:
    pop     {r4-r10, pc}
    .ltorg

// --------------------------------------------------------------------
// TABELA DA FONTE 8x8
// --------------------------------------------------------------------
.data
.align 2
.global font_data_8x8
font_data_8x8:
    // 0x20 ' '
    .byte 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    // 0x21 '!'
    .byte 0x18, 0x18, 0x18, 0x18, 0x00, 0x18, 0x00, 0x00
    // 0x22 '"'
    .byte 0x66, 0x66, 0x24, 0x00, 0x00, 0x00, 0x00, 0x00
    // 0x23 '#'
    .byte 0x24, 0x7E, 0x24, 0x24, 0x7E, 0x24, 0x00, 0x00
    // 0x24 '$'
    .byte 0x18, 0x3E, 0x60, 0x3C, 0x06, 0x7C, 0x18, 0x00
    // 0x25 '%'
    .byte 0x62, 0x64, 0x08, 0x10, 0x26, 0x46, 0x00, 0x00
    // 0x26 '&'
    .byte 0x38, 0x44, 0x38, 0x54, 0x4A, 0x34, 0x00, 0x00
    // 0x27 '''
    .byte 0x18, 0x18, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00
    // 0x28 '('
    .byte 0x0C, 0x18, 0x30, 0x30, 0x18, 0x0C, 0x00, 0x00
    // 0x29 ')'
    .byte 0x30, 0x18, 0x0C, 0x0C, 0x18, 0x30, 0x00, 0x00
    // 0x2A '*'
    .byte 0x00, 0x66, 0x3C, 0xFF, 0x3C, 0x66, 0x00, 0x00
    // 0x2B '+'
    .byte 0x00, 0x18, 0x18, 0x7E, 0x18, 0x18, 0x00, 0x00
    // 0x2C ','
    .byte 0x00, 0x00, 0x00, 0x00, 0x18, 0x18, 0x08, 0x00
    // 0x2D '-'
    .byte 0x00, 0x00, 0x00, 0x7E, 0x00, 0x00, 0x00, 0x00
    // 0x2E '.'
    .byte 0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x18, 0x00
    // 0x2F '/'
    .byte 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x00, 0x00
    // 0x30 '0'
    .byte 0x3C, 0x66, 0x6E, 0x76, 0x66, 0x3C, 0x00, 0x00
    // 0x31 '1'
    .byte 0x18, 0x38, 0x18, 0x18, 0x18, 0x7E, 0x00, 0x00
    // 0x32 '2'
    .byte 0x3C, 0x66, 0x0E, 0x1C, 0x30, 0x7E, 0x00, 0x00
    // 0x33 '3'
    .byte 0x3C, 0x66, 0x0C, 0x1E, 0x66, 0x3C, 0x00, 0x00
    // 0x34 '4'
    .byte 0x0C, 0x1C, 0x34, 0x64, 0x7E, 0x0C, 0x00, 0x00
    // 0x35 '5'
    .byte 0x7E, 0x60, 0x7C, 0x06, 0x66, 0x3C, 0x00, 0x00
    // 0x36 '6'
    .byte 0x3C, 0x60, 0x7C, 0x66, 0x66, 0x3C, 0x00, 0x00
    // 0x37 '7'
    .byte 0x7E, 0x06, 0x0C, 0x18, 0x30, 0x30, 0x00, 0x00
    // 0x38 '8'
    .byte 0x3C, 0x66, 0x3C, 0x66, 0x66, 0x3C, 0x00, 0x00
    // 0x39 '9'
    .byte 0x3C, 0x66, 0x3E, 0x06, 0x0C, 0x38, 0x00, 0x00
    // 0x3A ':'
    .byte 0x00, 0x18, 0x18, 0x00, 0x18, 0x18, 0x00, 0x00
    // 0x3B ';'
    .byte 0x00, 0x18, 0x18, 0x00, 0x18, 0x18, 0x08, 0x00
    // 0x3C '<'
    .byte 0x0C, 0x18, 0x30, 0x18, 0x0C, 0x00, 0x00, 0x00
    // 0x3D '='
    .byte 0x00, 0x7E, 0x00, 0x7E, 0x00, 0x00, 0x00, 0x00
    // 0x3E '>'
    .byte 0x30, 0x18, 0x0C, 0x18, 0x30, 0x00, 0x00, 0x00
    // 0x3F '?'
    .byte 0x3C, 0x66, 0x0C, 0x18, 0x00, 0x18, 0x00, 0x00
    // 0x40 '@'
    .byte 0x3C, 0x42, 0x5D, 0x55, 0x47, 0x3C, 0x00, 0x00
    // 0x41 'A'
    .byte 0x18, 0x3C, 0x66, 0x7E, 0x66, 0x66, 0x00, 0x00
    // 0x42 'B'
    .byte 0x7C, 0x66, 0x7C, 0x66, 0x66, 0x7C, 0x00, 0x00
    // 0x43 'C'
    .byte 0x3C, 0x66, 0x60, 0x60, 0x66, 0x3C, 0x00, 0x00
    // 0x44 'D'
    .byte 0x78, 0x6C, 0x66, 0x66, 0x6C, 0x78, 0x00, 0x00
    // 0x45 'E'
    .byte 0x7E, 0x60, 0x7C, 0x60, 0x60, 0x7E, 0x00, 0x00
    // 0x46 'F'
    .byte 0x7E, 0x60, 0x7C, 0x60, 0x60, 0x60, 0x00, 0x00
    // 0x47 'G'
    .byte 0x3C, 0x66, 0x60, 0x6E, 0x66, 0x3E, 0x00, 0x00
    // 0x48 'H'
    .byte 0x66, 0x66, 0x7E, 0x66, 0x66, 0x66, 0x00, 0x00
    // 0x49 'I'
    .byte 0x3C, 0x18, 0x18, 0x18, 0x18, 0x3C, 0x00, 0x00
    // 0x4A 'J'
    .byte 0x0E, 0x06, 0x06, 0x66, 0x66, 0x3C, 0x00, 0x00
    // 0x4B 'K'
    .byte 0x66, 0x6C, 0x78, 0x78, 0x6C, 0x66, 0x00, 0x00
    // 0x4C 'L'
    .byte 0x60, 0x60, 0x60, 0x60, 0x60, 0x7E, 0x00, 0x00
    // 0x4D 'M'
    .byte 0x63, 0x77, 0x5B, 0x49, 0x63, 0x63, 0x00, 0x00
    // 0x4E 'N'
    .byte 0x66, 0x76, 0x7E, 0x6E, 0x66, 0x66, 0x00, 0x00
    // 0x4F 'O'
    .byte 0x3C, 0x66, 0x66, 0x66, 0x66, 0x3C, 0x00, 0x00
    // 0x50 'P'
    .byte 0x7C, 0x66, 0x7C, 0x60, 0x60, 0x60, 0x00, 0x00
    // 0x51 'Q'
    .byte 0x3C, 0x66, 0x66, 0x66, 0x6A, 0x3C, 0x02, 0x00
    // 0x52 'R'
    .byte 0x7C, 0x66, 0x7C, 0x78, 0x6C, 0x66, 0x00, 0x00
    // 0x53 'S'
    .byte 0x3C, 0x66, 0x30, 0x0C, 0x66, 0x3C, 0x00, 0x00
    // 0x54 'T'
    .byte 0x7E, 0x18, 0x18, 0x18, 0x18, 0x18, 0x00, 0x00
    // 0x55 'U'
    .byte 0x66, 0x66, 0x66, 0x66, 0x66, 0x3C, 0x00, 0x00
    // 0x56 'V'
    .byte 0x66, 0x66, 0x66, 0x66, 0x3C, 0x18, 0x00, 0x00
    // 0x57 'W'
    .byte 0x63, 0x63, 0x49, 0x5B, 0x77, 0x63, 0x00, 0x00
    // 0x58 'X'
    .byte 0x66, 0x3C, 0x18, 0x3C, 0x66, 0x66, 0x00, 0x00
    // 0x59 'Y'
    .byte 0x66, 0x66, 0x3C, 0x18, 0x18, 0x18, 0x00, 0x00
    // 0x5A 'Z'
    .byte 0x7E, 0x0C, 0x18, 0x30, 0x60, 0x7E, 0x00, 0x00
    // 0x5B '['
    .byte 0x3C, 0x30, 0x30, 0x30, 0x30, 0x3C, 0x00, 0x00
    // 0x5C '\'
    .byte 0x40, 0x20, 0x10, 0x08, 0x04, 0x02, 0x00, 0x00
    // 0x5D ']'
    .byte 0x3C, 0x0C, 0x0C, 0x0C, 0x0C, 0x3C, 0x00, 0x00
    // 0x5E '^'
    .byte 0x18, 0x3C, 0x66, 0x00, 0x00, 0x00, 0x00, 0x00
    // 0x5F '_'
    .byte 0x00, 0x00, 0x00, 0x00, 0x00, 0x7E, 0x00, 0x00
