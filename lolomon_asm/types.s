# ==================== INDICE DE BLOCOS: types.s ====================
# Modulo: Tabela de Tipos Elementais (8x8), Efetividade e Cores
# Navegacao rapida: cada intervalo abaixo aponta o bloco responsavel no codigo.
# ------------------------------------------------------------------------------
#  Linhas    22 a    78 | TYPE_CHART: Matriz 8x8 de vantagem elemental em .rodata (0=neutro, 1=super efetivo, -1=nao efetivo)
#  Linhas    80 a    97 | _get_type_name: Retorna ponteiro para o nome em texto do tipo elemental (ex: Fogo, Agua, Planta)
#  Linhas    99 a   122 | _get_type_relation: Consulta matriz TYPE_CHART via deslocamento de bits (shl ecx, 3) para efetividade
#  Linhas   124 a   161 | _get_dual_type_shift: Combina efetividade contra dois tipos (primario + secundario) retornando deslocamento de dano
#  Linhas   163 a   174 | _get_type_color: Retorna cor RGB hexadecimal (COLORREF) associada a cada tipo elemental para a interface
# ==================== FIM DO INDICE ====================

# ==============================================================================
# types.s — Phase 1: Type Chart, Names, Dual-Type Shift, Colors (32-bit IA-32)
# Pure GNU Assembler (.intel_syntax noprefix), mingw32 __cdecl ABI
# ==============================================================================
.intel_syntax noprefix
.include "lolomon_defs.inc"

.section .rdata,"dr"
.p2align 5
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: TYPE_CHART] Matriz 8x8 de vantagem elemental em .rodata (0=neutro, 1=super efetivo, -1=nao efetivo)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
TYPE_CHART:
    #        NONE, Normal, Planta, Fogo, Agua, Terra, Eletrico, Lendario
    .long       0,      0,      0,    0,    0,     0,        0,        0  # 0 NONE
    .long       0,      0,      0,    0,    0,     0,        0,        0  # 1 Normal
    .long       0,      0,     -1,   -1,    1,     1,        1,        0  # 2 Planta
    .long       0,      0,      1,   -1,   -1,     0,       -1,        0  # 3 Fogo
    .long       0,      0,     -1,    1,   -1,     1,       -1,        0  # 4 Agua
    .long       0,      0,     -1,    1,    0,     0,        1,        0  # 5 Terra
    .long       0,      0,     -1,    1,    1,    -1,       -1,        0  # 6 Eletrico
    .long       0,      0,      0,    0,    0,     0,        0,        0  # 7 Lendario

.p2align 2
TYPE_COLORS_TABLE:
    .long 0x00A8A878    # 1 TYPE_NORMAL
    .long 0x0078C850    # 2 TYPE_PLANTA
    .long 0x00F08030    # 3 TYPE_FOGO
    .long 0x006890F0    # 4 TYPE_AGUA
    .long 0x00E0C068    # 5 TYPE_TERRA
    .long 0x00F8D030    # 6 TYPE_ELETRICO
    .long 0x00B060E8    # 7 TYPE_LENDARIO

.p2align 2
TYPE_NAMES_TABLE:
    .long L_type_str_normal
    .long L_type_str_planta
    .long L_type_str_fogo
    .long L_type_str_agua
    .long L_type_str_terra
    .long L_type_str_eletrico
    .long L_type_str_lendario

L_type_str_normal:
    .asciz "Normal"
L_type_str_planta:
    .asciz "Planta"
L_type_str_fogo:
    .asciz "Fogo"
L_type_str_agua:
    .asciz "Agua"
L_type_str_terra:
    .asciz "Terra"
L_type_str_eletrico:
    .asciz "Eletrico"
L_type_str_lendario:
    .asciz "Lendario"
L_type_str_default:
    .asciz "---"

.text

# ------------------------------------------------------------------------------
# const char* _get_type_name(PokemonType type)
# ------------------------------------------------------------------------------
.globl _get_type_name
.def _get_type_name; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_type_name] Retorna ponteiro para o nome em texto do tipo elemental (ex: Fogo, Agua, Planta)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_type_name:
    mov eax, DWORD PTR [esp + 4]
    sub eax, TYPE_NORMAL
    cmp eax, (TYPE_LENDARIO - TYPE_NORMAL)
    ja .L_name_default
    mov eax, DWORD PTR [TYPE_NAMES_TABLE + eax * 4]
    ret
.L_name_default:
    mov eax, OFFSET FLAT:L_type_str_default
    ret

# ------------------------------------------------------------------------------
# int _get_type_relation(PokemonType attack_type, PokemonType defense_type)
# ------------------------------------------------------------------------------
.globl _get_type_relation
.def _get_type_relation; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_type_relation] Consulta matriz TYPE_CHART via deslocamento de bits (shl ecx, 3) para efetividade
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_type_relation:
    mov ecx, DWORD PTR [esp + 4]
    lea eax, [ecx - TYPE_NORMAL]
    cmp eax, (TYPE_LENDARIO - TYPE_NORMAL)
    ja .L_rel_zero
    mov edx, DWORD PTR [esp + 8]
    lea eax, [edx - TYPE_NORMAL]
    cmp eax, (TYPE_LENDARIO - TYPE_NORMAL)
    ja .L_rel_zero
    shl ecx, 3
    add ecx, edx
    mov eax, DWORD PTR [TYPE_CHART + ecx * 4]
    ret
.L_rel_zero:
    xor eax, eax
    ret

# ------------------------------------------------------------------------------
# int _get_dual_type_shift(PokemonType atk, PokemonType def1, PokemonType def2)
# ------------------------------------------------------------------------------
.globl _get_dual_type_shift
.def _get_dual_type_shift; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_dual_type_shift] Combina efetividade contra dois tipos (primario + secundario) retornando deslocamento de dano
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_dual_type_shift:
    push ebx
    push esi
    push edi
    mov ebx, DWORD PTR [esp + 16]   # attack_type
    mov esi, DWORD PTR [esp + 20]   # def_type1
    mov edi, DWORD PTR [esp + 24]   # def_type2

    push esi
    push ebx
    call _get_type_relation
    add esp, 8

    test edi, edi
    jz .L_dual_done
    cmp edi, esi
    je .L_dual_done

    mov esi, eax                    # save rel1
    push edi
    push ebx
    call _get_type_relation
    add esp, 8
    add eax, esi

.L_dual_done:
    pop edi
    pop esi
    pop ebx
    ret

# ------------------------------------------------------------------------------
# unsigned long _get_type_color(PokemonType type)
# ------------------------------------------------------------------------------
.globl _get_type_color
.def _get_type_color; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_type_color] Retorna cor RGB hexadecimal (COLORREF) associada a cada tipo elemental para a interface
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_type_color:
    mov eax, DWORD PTR [esp + 4]
    sub eax, TYPE_NORMAL
    cmp eax, (TYPE_LENDARIO - TYPE_NORMAL)
    ja .L_color_default
    mov eax, DWORD PTR [TYPE_COLORS_TABLE + eax * 4]
    ret
.L_color_default:
    mov eax, 0x0068A090
    ret
