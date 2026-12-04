# ==================== INDICE DE BLOCOS: pokemon.s ====================
# Modulo: Nucleo de Dados, Especies, Golpes, Formula de Dano AOC, XP, Itens e Regra de Captura
# Navegacao rapida: cada intervalo abaixo aponta o bloco responsavel no codigo.
# ------------------------------------------------------------------------------
#  Linhas    97 a   122 | MOVES_TABLE: Tabela somente leitura (.rodata) com todos os golpes (nome, tipo, poder, PP, efeito)
#  Linhas   124 a   184 | SPECIES_TABLE: Tabela somente leitura (.rodata) com todas as especies de Lolomons e atributos base
#  Linhas   186 a   251 | _get_move_by_id: Busca dados de um golpe na MOVES_TABLE pelo ID numerico
#  Linhas   253 a   266 | _get_struggle_move: Retorna o golpe de emergencia (Investida/Struggle) quando acabam todos os PPs
#  Linhas   268 a   285 | _is_move_unlocked: Verifica se o golpe ja esta desbloqueado conforme o nivel do Lolomon
#  Linhas   287 a   311 | _can_use_move: Valida se o Lolomon pode executar o golpe (desbloqueado e com PP > 0)
#  Linhas   313 a   332 | _consume_move_pp: Decrementa 1 ponto de PP do golpe usado em combate
#  Linhas   334 a   362 | _add_move: Adiciona um novo golpe ao moveset do Lolomon (ate MAX_MOVES = 4)
#  Linhas   364 a   378 | _is_fainted: Retorna 1 se o HP atual do Lolomon for <= 0 (desmaiado)
#  Linhas   380 a   497 | _create_creature_by_id: Instancia uma struct Pokemon completa na memoria a partir da SPECIES_TABLE e nivel
#  Linhas   499 a   550 | _create_bearso: Fabrica de especie: instancia Bearso (inicial de Terra/Normal)
#  Linhas   552 a   603 | _create_giralolo: Fabrica de especie: instancia Giralolo (Lendario da Caverna de Cristal)
#  Linhas   605 a   620 | _create_sparkie: Fabrica de especie: instancia Sparkie (Eletrico)
#  Linhas   622 a   726 | _calculate_damage_aoc: Formula de dano AOC: efetividade por shift (sal/sar), critico por mascara (and eax, 15) e variacao
#  Linhas   728 a   768 | _add_xp: Soma experiencia apos vitoria, trata subida de nivel (level up) e recalcula HP/atributos
#  Linhas   770 a   800 | _use_potion: Cura 40% do HP maximo usando aritmetica de ponto fixo (multiplicacao por 51 e shift >> 7)
#  Linhas   802 a   825 | _use_revive: Revive Lolomon desmaiado restaurando 50% do HP maximo via deslocamento de bits (>> 1)
#  Linhas   827 a   847 | _can_capture_wild: Regra de captura sem divisao: checa HP < 25% fazendo HP * 4 < max_HP (shl ecx, 2)
#  Linhas   849 a   882 | _init_player_state: Inicializa mochila, itens iniciais (Pokebolas/Pocoes/Revives) e time do jogador
# ==================== FIM DO INDICE ====================

# ==============================================================================
# pokemon.s — Phase 2: Moves, Species, Damage, XP, Items, PlayerState (IA-32)
# Pure GNU Assembler (.intel_syntax noprefix), mingw32 __cdecl ABI
# ==============================================================================
.intel_syntax noprefix
.include "lolomon_defs.inc"

.extern _get_dual_type_shift
.extern _strncpy
.extern _rand

.section .rdata,"dr"

# ------------------------------------------------------------------------------
# Move Strings
# ------------------------------------------------------------------------------
L_mv_n1:  .asciz "Investida"
L_mv_d1:  .asciz "O atacante se joga com forca contra o alvo."
L_mv_n2:  .asciz "Arranhar"
L_mv_d2:  .asciz "Golpe rapido e fraco com as garras."
L_mv_n3:  .asciz "Folha Cortante"
L_mv_d3:  .asciz "Lanca folhas afiadas como laminas contra o alvo."
L_mv_n4:  .asciz "Chicotada"
L_mv_d4:  .asciz "Acoita o alvo com cipos ou folhas."
L_mv_n5:  .asciz "Churrascada"
L_mv_d5:  .asciz "Uma labareda intensa que queima o alvo."
L_mv_n6:  .asciz "Brasa"
L_mv_d6:  .asciz "Cospe pequenas brasas contra o alvo."
L_mv_n7:  .asciz "Nado Letal"
L_mv_d7:  .asciz "Investe em alta velocidade com o corpo envolto em agua."
L_mv_n8:  .asciz "Jato-Aquatico"
L_mv_d8:  .asciz "Dispara um jato de agua em direcao ao alvo."
L_mv_n9:  .asciz "Treme Terra"
L_mv_d9:  .asciz "Faz o chao tremer e atinge o alvo com a forca do impacto."
L_mv_n10: .asciz "Escavacao Sismica"
L_mv_d10: .asciz "Cava rapido e surge de baixo do alvo."
L_mv_n11: .asciz "Maratona"
L_mv_d11: .asciz "Aquece o corpo e aumenta a propria agilidade."
L_mv_n12: .asciz "Espreguicar"
L_mv_d12: .asciz "Contagia o alvo com moleza e reduz a agilidade dele."
L_mv_n13: .asciz "Esforco"
L_mv_d13: .asciz "4o ataque padrao com PP infinito e dano baixo (Poder 3)."
L_mv_n14: .asciz "Gira-Gira"
L_mv_d14: .asciz "Gira o cajado mistico liberando energia lendaria contra o oponente."
L_mv_n15: .asciz "Choque do Trovao"
L_mv_d15: .asciz "Dispara uma rajada eletrica crepitante contra o alvo."
L_mv_n16: .asciz "Raio Eletrico"
L_mv_d16: .asciz "Uma poderosa descarga de alta voltagem eletrica."

# ------------------------------------------------------------------------------
# Species Strings
# ------------------------------------------------------------------------------
L_sp_n1:  .asciz "Bearso"
L_sp_n2:  .asciz "Lavitite"
L_sp_n3:  .asciz "Tubarina"
L_sp_n4:  .asciz "Rabito"
L_sp_n5:  .asciz "Trincaco"
L_sp_n6:  .asciz "Giralolo"
L_sp_n7:  .asciz "Rosaldo"
L_sp_n8:  .asciz "Nimbus"
L_sp_n9:  .asciz "Rocky"
L_sp_n10: .asciz "Richterino"
L_sp_n11: .asciz "Sparkie"

# ------------------------------------------------------------------------------
# MOVES_TABLE[16] — 36 bytes per MoveSpec entry
# Fields: id(+0), name(+4), type(+8), power(+12), max_pp(+16),
#         infinite_pp(+20), learn_level(+24), effect(+28), desc(+32)
# ------------------------------------------------------------------------------
.p2align 2
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: MOVES_TABLE] Tabela somente leitura (.rodata) com todos os golpes (nome, tipo, poder, PP, efeito)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
MOVES_TABLE:
    .long  1, L_mv_n1,  TYPE_NORMAL,   6,  15, 0, 5, EFFECT_NONE,                L_mv_d1
    .long  2, L_mv_n2,  TYPE_NORMAL,   4,  25, 0, 5, EFFECT_NONE,                L_mv_d2
    .long  3, L_mv_n3,  TYPE_PLANTA,   7,   8, 0, 7, EFFECT_NONE,                L_mv_d3
    .long  4, L_mv_n4,  TYPE_PLANTA,   5,  20, 0, 5, EFFECT_NONE,                L_mv_d4
    .long  5, L_mv_n5,  TYPE_FOGO,     7,   8, 0, 7, EFFECT_NONE,                L_mv_d5
    .long  6, L_mv_n6,  TYPE_FOGO,     5,  20, 0, 5, EFFECT_NONE,                L_mv_d6
    .long  7, L_mv_n7,  TYPE_AGUA,     7,   8, 0, 7, EFFECT_NONE,                L_mv_d7
    .long  8, L_mv_n8,  TYPE_AGUA,     5,  20, 0, 5, EFFECT_NONE,                L_mv_d8
    .long  9, L_mv_n9,  TYPE_TERRA,    7,   8, 0, 7, EFFECT_NONE,                L_mv_d9
    .long 10, L_mv_n10, TYPE_TERRA,    5,  20, 0, 5, EFFECT_NONE,                L_mv_d10
    .long 11, L_mv_n11, TYPE_NORMAL,   0,  10, 0, 5, EFFECT_BOOST_AGILITY_SELF,  L_mv_d11
    .long 12, L_mv_n12, TYPE_NORMAL,   0,  10, 0, 5, EFFECT_DROP_AGILITY_TARGET, L_mv_d12
    .long 13, L_mv_n13, TYPE_NORMAL,   3, 999, 1, 1, EFFECT_NONE,                L_mv_d13
    .long 14, L_mv_n14, TYPE_LENDARIO, 7,  12, 0, 5, EFFECT_NONE,                L_mv_d14
    .long 15, L_mv_n15, TYPE_ELETRICO, 5,  20, 0, 5, EFFECT_NONE,                L_mv_d15
    .long 16, L_mv_n16, TYPE_ELETRICO, 7,   8, 0, 7, EFFECT_NONE,                L_mv_d16

# ------------------------------------------------------------------------------
# SPECIES_TABLE[11] — 48 bytes per SpeciesSpec entry
# Fields: id(+0), name(+4), t1(+8), t2(+12), gender(+16), hp(+20), atq(+24),
#         def(+28), agi(+32), m1(+36), m2(+40), m3(+44)
# ------------------------------------------------------------------------------
.p2align 2
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: SPECIES_TABLE] Tabela somente leitura (.rodata) com todas as especies de Lolomons e atributos base
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
SPECIES_TABLE:
    .long  1, L_sp_n1,  TYPE_PLANTA,   TYPE_NONE,   0x4D, 40,  8,  9,  6,  2,  4,  3
    .long  2, L_sp_n2,  TYPE_FOGO,     TYPE_NONE,   0x4D, 35, 11,  8,  7,  1,  6,  5
    .long  3, L_sp_n3,  TYPE_AGUA,     TYPE_NONE,   0x46, 37, 10,  8,  7,  1,  8,  7
    .long  4, L_sp_n4,  TYPE_NORMAL,   TYPE_TERRA,  0x4D, 30,  7,  6,  9,  2, 12, 10
    .long  5, L_sp_n5,  TYPE_NORMAL,   TYPE_NONE,   0x4D, 38,  6,  8,  4,  2, 11,  1
    .long  6, L_sp_n6,  TYPE_LENDARIO, TYPE_NONE,   0x4D, 50, 12,  9, 12, 14, 11,  2
    .long  7, L_sp_n7,  TYPE_NORMAL,   TYPE_PLANTA, 0x4D, 40,  9,  8,  5,  4, 12,  1
    .long  8, L_sp_n8,  TYPE_ELETRICO, TYPE_AGUA,   0x4D, 36, 10,  7,  8,  8, 15, 11
    .long  9, L_sp_n9,  TYPE_TERRA,    TYPE_NONE,   0x4D, 40,  9,  9,  4,  2, 12, 10
    .long 10, L_sp_n10, TYPE_TERRA,    TYPE_NONE,   0x4D, 46, 10, 10,  5,  1, 10,  9
    .long 11, L_sp_n11, TYPE_ELETRICO, TYPE_NONE,   0x4D, 36, 10,  7,  9,  1, 15, 16

# ------------------------------------------------------------------------------
# INIT_BAG[3] — Exact 324-byte (3 * 108 B) initial Item array
# ------------------------------------------------------------------------------
.p2align 2
INIT_BAG:
    # Item 0: ITEM_POKEBOLA
    .long ITEM_POKEBOLA
L_bag0_name:
    .asciz "Capsula AOC"
    .zero (32 - (. - L_bag0_name))
L_bag0_desc:
    .asciz "Captura selvagem se HP*4 < HP_max"
    .zero (64 - (. - L_bag0_desc))
    .long 5
    .long 30

    # Item 1: ITEM_POCAO
    .long ITEM_POCAO
L_bag1_name:
    .asciz "Pocao"
    .zero (32 - (. - L_bag1_name))
L_bag1_desc:
    .asciz "Cura 40% do HP maximo"
    .zero (64 - (. - L_bag1_desc))
    .long 2
    .long 50

    # Item 2: ITEM_REVIVE
    .long ITEM_REVIVE
L_bag2_name:
    .asciz "Revive"
    .zero (32 - (. - L_bag2_name))
L_bag2_desc:
    .asciz "Revive com metade do HP"
    .zero (64 - (. - L_bag2_desc))
    .long 0
    .long 150

.text

# ------------------------------------------------------------------------------
# Move _get_move_by_id(int id)
# sret at [esp+4], id at [esp+8]; returns eax = sret, plain ret
# ------------------------------------------------------------------------------
.globl _get_move_by_id
.def _get_move_by_id; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_move_by_id] Busca dados de um golpe na MOVES_TABLE pelo ID numerico
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_move_by_id:
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [esp + 16]   # sret
    mov eax, DWORD PTR [esp + 20]   # id
    sub eax, 1
    cmp eax, 15
    jbe .L_gmb_idx_ok
    mov eax, 12                     # fallback: Esforco (id 13, idx 12)
.L_gmb_idx_ok:
    imul eax, eax, 36
    lea esi, [MOVES_TABLE + eax]

    # Zero all 160 bytes (40 dwords) of *sret
    mov edi, ebx
    xor eax, eax
    mov ecx, 40
    cld
    rep stosd

    mov eax, DWORD PTR [esi + 0]
    mov DWORD PTR [ebx + MOVE_ID], eax
    mov eax, DWORD PTR [esi + 8]
    mov DWORD PTR [ebx + MOVE_TYPE], eax
    mov eax, DWORD PTR [esi + 12]
    mov DWORD PTR [ebx + MOVE_POWER], eax
    mov eax, DWORD PTR [esi + 16]
    mov DWORD PTR [ebx + MOVE_MAX_PP], eax
    mov DWORD PTR [ebx + MOVE_CURRENT_PP], eax
    mov eax, DWORD PTR [esi + 20]
    mov DWORD PTR [ebx + MOVE_INFINITE_PP], eax
    mov eax, DWORD PTR [esi + 24]
    mov DWORD PTR [ebx + MOVE_LEARN_LEVEL], eax
    mov eax, DWORD PTR [esi + 28]
    mov DWORD PTR [ebx + MOVE_EFFECT], eax

    push 31
    push DWORD PTR [esi + 4]
    lea eax, [ebx + MOVE_NAME]
    push eax
    call _strncpy
    add esp, 12

    push 95
    push DWORD PTR [esi + 32]
    lea eax, [ebx + MOVE_DESCRIPTION]
    push eax
    call _strncpy
    add esp, 12

    mov eax, ebx
    pop edi
    pop esi
    pop ebx
    ret

# ------------------------------------------------------------------------------
# Move _get_struggle_move(void)
# sret at [esp+4]; returns eax = sret, plain ret
# ------------------------------------------------------------------------------
.globl _get_struggle_move
.def _get_struggle_move; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_struggle_move] Retorna o golpe de emergencia (Investida/Struggle) quando acabam todos os PPs
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_struggle_move:
    push 13
    push DWORD PTR [esp + 8]
    call _get_move_by_id
    add esp, 8
    ret

# ------------------------------------------------------------------------------
# int _is_move_unlocked(const Move* m, int level)
# ------------------------------------------------------------------------------
.globl _is_move_unlocked
.def _is_move_unlocked; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _is_move_unlocked] Verifica se o golpe ja esta desbloqueado conforme o nivel do Lolomon
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_is_move_unlocked:
    mov edx, DWORD PTR [esp + 4]
    xor eax, eax
    test edx, edx
    jz .L_imu_done
    mov ecx, DWORD PTR [esp + 8]
    cmp ecx, DWORD PTR [edx + MOVE_LEARN_LEVEL]
    setge al
.L_imu_done:
    ret

# ------------------------------------------------------------------------------
# int _can_use_move(const Move* m, int level)
# ------------------------------------------------------------------------------
.globl _can_use_move
.def _can_use_move; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _can_use_move] Valida se o Lolomon pode executar o golpe (desbloqueado e com PP > 0)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_can_use_move:
    mov edx, DWORD PTR [esp + 4]
    xor eax, eax
    test edx, edx
    jz .L_cum_done
    mov ecx, DWORD PTR [esp + 8]
    cmp ecx, DWORD PTR [edx + MOVE_LEARN_LEVEL]
    jl .L_cum_done
    cmp DWORD PTR [edx + MOVE_INFINITE_PP], 0
    jne .L_cum_yes
    cmp DWORD PTR [edx + MOVE_CURRENT_PP], 0
    setg al
    ret
.L_cum_yes:
    mov eax, 1
.L_cum_done:
    ret

# ------------------------------------------------------------------------------
# void _consume_move_pp(Move* m)
# ------------------------------------------------------------------------------
.globl _consume_move_pp
.def _consume_move_pp; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _consume_move_pp] Decrementa 1 ponto de PP do golpe usado em combate
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_consume_move_pp:
    mov eax, DWORD PTR [esp + 4]
    test eax, eax
    jz .L_cmp_done
    cmp DWORD PTR [eax + MOVE_INFINITE_PP], 0
    jne .L_cmp_done
    cmp DWORD PTR [eax + MOVE_CURRENT_PP], 0
    jle .L_cmp_done
    dec DWORD PTR [eax + MOVE_CURRENT_PP]
.L_cmp_done:
    ret

# ------------------------------------------------------------------------------
# void _add_move(Pokemon* p, Move move)
# p at [esp+4], 160-byte Move inline at [esp+8..esp+167]
# ------------------------------------------------------------------------------
.globl _add_move
.def _add_move; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _add_move] Adiciona um novo golpe ao moveset do Lolomon (ate MAX_MOVES = 4)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_add_move:
    push esi
    push edi

    mov edx, DWORD PTR [esp + 12]   # p
    mov eax, DWORD PTR [edx + PKMN_NUM_MOVES]
    cmp eax, MAX_MOVES
    jge .L_am_done

    imul ecx, eax, MOVE_SIZE
    lea edi, [edx + PKMN_MOVES + ecx]
    lea esi, [esp + 16]
    mov ecx, 40
    cld
    rep movsd
    inc DWORD PTR [edx + PKMN_NUM_MOVES]

.L_am_done:
    pop edi
    pop esi
    ret

# ------------------------------------------------------------------------------
# int _is_fainted(const Pokemon* p)
# ------------------------------------------------------------------------------
.globl _is_fainted
.def _is_fainted; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _is_fainted] Retorna 1 se o HP atual do Lolomon for <= 0 (desmaiado)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_is_fainted:
    mov edx, DWORD PTR [esp + 4]
    xor eax, eax
    cmp DWORD PTR [edx + PKMN_CURRENT_HP], 0
    setle al
    ret

# ------------------------------------------------------------------------------
# Pokemon _create_creature_by_id(int id, int level)
# sret at [esp+4], id at [esp+8], level at [esp+12]; returns eax = sret, ret
# ------------------------------------------------------------------------------
.globl _create_creature_by_id
.def _create_creature_by_id; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _create_creature_by_id] Instancia uma struct Pokemon completa na memoria a partir da SPECIES_TABLE e nivel
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_create_creature_by_id:
    push ebx
    push esi
    push edi
    push ebp

    mov ebx, DWORD PTR [esp + 20]   # sret
    mov eax, DWORD PTR [esp + 24]   # id
    sub eax, 1
    cmp eax, 10
    jbe .L_ccb_idx_ok
    mov eax, 10                     # fallback: Sparkie (id 11, idx 10)
.L_ccb_idx_ok:
    imul eax, eax, 48
    lea esi, [SPECIES_TABLE + eax]

    mov ebp, DWORD PTR [esp + 28]   # level
    mov ecx, MAX_LEVEL
    cmp DWORD PTR [esi + 0], 6      # Giralolo (id 6) caps at 13
    jne .L_ccb_cap_ok
    mov ecx, GIRALOLO_MAX_LEVEL
.L_ccb_cap_ok:
    cmp ebp, INITIAL_LEVEL
    jge .L_ccb_min_ok
    mov ebp, INITIAL_LEVEL
.L_ccb_min_ok:
    cmp ebp, ecx
    jle .L_ccb_max_ok
    mov ebp, ecx
.L_ccb_max_ok:

    # Zero all 732 bytes (183 dwords) including padding [49..51]
    mov edi, ebx
    xor eax, eax
    mov ecx, 183
    cld
    rep stosd

    mov eax, DWORD PTR [esi + 0]
    mov DWORD PTR [ebx + PKMN_ID], eax
    mov DWORD PTR [ebx + PKMN_SPRITE_ID], eax
    mov eax, DWORD PTR [esi + 8]
    mov DWORD PTR [ebx + PKMN_TYPE1], eax
    mov eax, DWORD PTR [esi + 12]
    mov DWORD PTR [ebx + PKMN_TYPE2], eax
    mov DWORD PTR [ebx + PKMN_LEVEL], ebp
    mov eax, DWORD PTR [esi + 16]
    mov BYTE PTR [ebx + PKMN_GENDER], al

    lea edx, [ebp - INITIAL_LEVEL]  # extra = level - 5
    lea eax, [edx * 4]
    add eax, DWORD PTR [esi + 20]
    mov DWORD PTR [ebx + PKMN_MAX_HP], eax
    mov DWORD PTR [ebx + PKMN_CURRENT_HP], eax

    mov eax, DWORD PTR [esi + 24]
    add eax, edx
    mov DWORD PTR [ebx + PKMN_ATTACK], eax

    mov eax, DWORD PTR [esi + 28]
    add eax, edx
    mov DWORD PTR [ebx + PKMN_DEFENSE], eax

    mov eax, DWORD PTR [esi + 32]
    add eax, edx
    mov DWORD PTR [ebx + PKMN_AGILITY], eax
    mov DWORD PTR [ebx + PKMN_BATTLE_AGILITY], eax

    imul eax, ebp, 10
    mov DWORD PTR [ebx + PKMN_MAX_EXP], eax

    push 31
    push DWORD PTR [esi + 4]
    lea eax, [ebx + PKMN_NAME]
    push eax
    call _strncpy
    add esp, 12

    push DWORD PTR [esi + 36]
    lea eax, [ebx + PKMN_MOVES]
    push eax
    call _get_move_by_id
    add esp, 8

    push DWORD PTR [esi + 40]
    lea eax, [ebx + PKMN_MOVES + MOVE_SIZE]
    push eax
    call _get_move_by_id
    add esp, 8

    push DWORD PTR [esi + 44]
    lea eax, [ebx + PKMN_MOVES + (2 * MOVE_SIZE)]
    push eax
    call _get_move_by_id
    add esp, 8

    push 13
    lea eax, [ebx + PKMN_MOVES + (3 * MOVE_SIZE)]
    push eax
    call _get_move_by_id
    add esp, 8

    mov DWORD PTR [ebx + PKMN_NUM_MOVES], 4

    mov eax, ebx
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret

# ------------------------------------------------------------------------------
# 11 Species Creators — sret at [esp+4], level at [esp+8]; eax = sret, plain ret
# ------------------------------------------------------------------------------
.globl _create_bearso
.def _create_bearso; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _create_bearso] Fabrica de especie: instancia Bearso (inicial de Terra/Normal)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_create_bearso:
    push DWORD PTR [esp + 8]
    push 1
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_lavitite
.def _create_lavitite; .scl 2; .type 32; .endef
_create_lavitite:
    push DWORD PTR [esp + 8]
    push 2
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_tubarina
.def _create_tubarina; .scl 2; .type 32; .endef
_create_tubarina:
    push DWORD PTR [esp + 8]
    push 3
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_rabito
.def _create_rabito; .scl 2; .type 32; .endef
_create_rabito:
    push DWORD PTR [esp + 8]
    push 4
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_trincaco
.def _create_trincaco; .scl 2; .type 32; .endef
_create_trincaco:
    push DWORD PTR [esp + 8]
    push 5
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_giralolo
.def _create_giralolo; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _create_giralolo] Fabrica de especie: instancia Giralolo (Lendario da Caverna de Cristal)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_create_giralolo:
    push DWORD PTR [esp + 8]
    push 6
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_rosaldo
.def _create_rosaldo; .scl 2; .type 32; .endef
_create_rosaldo:
    push DWORD PTR [esp + 8]
    push 7
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_nimbus
.def _create_nimbus; .scl 2; .type 32; .endef
_create_nimbus:
    push DWORD PTR [esp + 8]
    push 8
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_rocky
.def _create_rocky; .scl 2; .type 32; .endef
_create_rocky:
    push DWORD PTR [esp + 8]
    push 9
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_richterino
.def _create_richterino; .scl 2; .type 32; .endef
_create_richterino:
    push DWORD PTR [esp + 8]
    push 10
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

.globl _create_sparkie
.def _create_sparkie; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _create_sparkie] Fabrica de especie: instancia Sparkie (Eletrico)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_create_sparkie:
    push DWORD PTR [esp + 8]
    push 11
    push DWORD PTR [esp + 12]
    call _create_creature_by_id
    add esp, 12
    ret

# ------------------------------------------------------------------------------
# int _calculate_damage_aoc(const Pokemon* atk, const Pokemon* def,
#                           const Move* move, int* out_crit, int* out_shift)
# ------------------------------------------------------------------------------
.globl _calculate_damage_aoc
.def _calculate_damage_aoc; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _calculate_damage_aoc] Formula de dano AOC: efetividade por shift (sal/sar), critico por mascara (and eax, 15) e variacao
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_calculate_damage_aoc:
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [esp + 16]   # atk
    mov esi, DWORD PTR [esp + 20]   # def
    mov edi, DWORD PTR [esp + 24]   # move

    test ebx, ebx
    jz .L_cda_null
    test esi, esi
    jz .L_cda_null
    test edi, edi
    jnz .L_cda_nonnull
.L_cda_null:
    mov eax, 1
    jmp .L_cda_ret

.L_cda_nonnull:
    mov eax, DWORD PTR [edi + MOVE_POWER]
    test eax, eax
    jnz .L_cda_has_power

    mov ecx, DWORD PTR [esp + 28]   # out_crit
    test ecx, ecx
    jz .L_cda_p0_shift
    mov DWORD PTR [ecx], 0
.L_cda_p0_shift:
    mov ecx, DWORD PTR [esp + 32]   # out_shift
    test ecx, ecx
    jz .L_cda_p0_ret
    mov DWORD PTR [ecx], 0
.L_cda_p0_ret:
    xor eax, eax
    jmp .L_cda_ret

.L_cda_has_power:
    shl eax, 1
    add eax, DWORD PTR [ebx + PKMN_ATTACK]
    sub eax, DWORD PTR [esi + PKMN_DEFENSE]
    cmp eax, 1
    jge .L_cda_clamp1_ok
    mov eax, 1
.L_cda_clamp1_ok:
    mov ebx, eax                    # ebx = dmg

    push DWORD PTR [esi + PKMN_TYPE2]
    push DWORD PTR [esi + PKMN_TYPE1]
    push DWORD PTR [edi + MOVE_TYPE]
    call _get_dual_type_shift
    add esp, 12

    mov edx, DWORD PTR [esp + 32]   # out_shift
    test edx, edx
    jz .L_cda_skip_out_shift
    mov DWORD PTR [edx], eax
.L_cda_skip_out_shift:
    test eax, eax
    jg .L_cda_shl
    jl .L_cda_sar
    jmp .L_cda_clamp2
.L_cda_shl:
    mov ecx, eax
    sal ebx, cl
    jmp .L_cda_clamp2
.L_cda_sar:
    mov ecx, eax
    neg ecx
    sar ebx, cl

.L_cda_clamp2:
    cmp ebx, 1
    jge .L_cda_clamp2_ok
    mov ebx, 1
.L_cda_clamp2_ok:
    call _rand
    and eax, 15
    cmp eax, 0
    sete al
    movzx eax, al

    mov edx, DWORD PTR [esp + 28]   # out_crit
    test edx, edx
    jz .L_cda_skip_out_crit
    mov DWORD PTR [edx], eax
.L_cda_skip_out_crit:
    test eax, eax
    jz .L_cda_done
    shl ebx, 1
.L_cda_done:
    mov eax, ebx
.L_cda_ret:
    pop edi
    pop esi
    pop ebx
    ret

# ------------------------------------------------------------------------------
# int _add_xp(Pokemon* p, int xp_gained)
# ------------------------------------------------------------------------------
.globl _add_xp
.def _add_xp; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _add_xp] Soma experiencia apos vitoria, trata subida de nivel (level up) e recalcula HP/atributos
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_add_xp:
    mov edx, DWORD PTR [esp + 4]
    cmp DWORD PTR [edx + PKMN_LEVEL], MAX_LEVEL
    jl .L_axp_can
    xor eax, eax
    ret
.L_axp_can:
    mov ecx, DWORD PTR [esp + 8]
    add DWORD PTR [edx + PKMN_CURRENT_EXP], ecx
    xor eax, eax
.L_axp_loop:
    cmp DWORD PTR [edx + PKMN_LEVEL], MAX_LEVEL
    jge .L_axp_done
    mov ecx, DWORD PTR [edx + PKMN_CURRENT_EXP]
    cmp ecx, DWORD PTR [edx + PKMN_MAX_EXP]
    jl .L_axp_done

    sub ecx, DWORD PTR [edx + PKMN_MAX_EXP]
    mov DWORD PTR [edx + PKMN_CURRENT_EXP], ecx
    inc DWORD PTR [edx + PKMN_LEVEL]
    mov eax, 1

    add DWORD PTR [edx + PKMN_MAX_HP], 4
    add DWORD PTR [edx + PKMN_CURRENT_HP], 4
    inc DWORD PTR [edx + PKMN_ATTACK]
    inc DWORD PTR [edx + PKMN_DEFENSE]
    inc DWORD PTR [edx + PKMN_AGILITY]
    inc DWORD PTR [edx + PKMN_BATTLE_AGILITY]
    imul ecx, DWORD PTR [edx + PKMN_LEVEL], 10
    mov DWORD PTR [edx + PKMN_MAX_EXP], ecx
    jmp .L_axp_loop
.L_axp_done:
    ret

# ------------------------------------------------------------------------------
# int _use_potion(Pokemon* p)
# ------------------------------------------------------------------------------
.globl _use_potion
.def _use_potion; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _use_potion] Cura 40% do HP maximo usando aritmetica de ponto fixo (multiplicacao por 51 e shift >> 7)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_use_potion:
    mov edx, DWORD PTR [esp + 4]
    mov ecx, DWORD PTR [edx + PKMN_CURRENT_HP]
    test ecx, ecx
    jle .L_up_zero

    imul eax, DWORD PTR [edx + PKMN_MAX_HP], 51
    sar eax, 7
    cmp eax, 1
    jge .L_up_heal_ok
    mov eax, 1
.L_up_heal_ok:
    add eax, ecx
    cmp eax, DWORD PTR [edx + PKMN_MAX_HP]
    jle .L_up_cap_ok
    mov eax, DWORD PTR [edx + PKMN_MAX_HP]
.L_up_cap_ok:
    mov DWORD PTR [edx + PKMN_CURRENT_HP], eax
    sub eax, ecx
    ret
.L_up_zero:
    xor eax, eax
    ret

# ------------------------------------------------------------------------------
# int _use_revive(Pokemon* p)
# ------------------------------------------------------------------------------
.globl _use_revive
.def _use_revive; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _use_revive] Revive Lolomon desmaiado restaurando 50% do HP maximo via deslocamento de bits (>> 1)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_use_revive:
    mov edx, DWORD PTR [esp + 4]
    cmp DWORD PTR [edx + PKMN_CURRENT_HP], 0
    jg .L_ur_zero

    mov eax, DWORD PTR [edx + PKMN_MAX_HP]
    sar eax, 1
    cmp eax, 1
    jge .L_ur_ok
    mov eax, 1
.L_ur_ok:
    mov DWORD PTR [edx + PKMN_CURRENT_HP], eax
    ret
.L_ur_zero:
    xor eax, eax
    ret

# ------------------------------------------------------------------------------
# int _can_capture_wild(const Pokemon* wild_p)
# ------------------------------------------------------------------------------
.globl _can_capture_wild
.def _can_capture_wild; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _can_capture_wild] Regra de captura sem divisao: checa HP < 25% fazendo HP * 4 < max_HP (shl ecx, 2)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_can_capture_wild:
    mov edx, DWORD PTR [esp + 4]
    xor eax, eax
    test edx, edx
    jz .L_ccw_done
    mov ecx, DWORD PTR [edx + PKMN_CURRENT_HP]
    test ecx, ecx
    jle .L_ccw_done
    shl ecx, 2
    cmp ecx, DWORD PTR [edx + PKMN_MAX_HP]
    setl al
.L_ccw_done:
    ret

# ------------------------------------------------------------------------------
# void _init_player_state(PlayerState* s)
# ------------------------------------------------------------------------------
.globl _init_player_state
.def _init_player_state; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _init_player_state] Inicializa mochila, itens iniciais (Pokebolas/Pocoes/Revives) e time do jogador
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_init_player_state:
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [esp + 16]   # s

    # Zero all 4728 bytes (1182 dwords)
    mov edi, ebx
    xor eax, eax
    mov ecx, 1182
    cld
    rep stosd

    mov DWORD PTR [ebx + PS_CREDITS], 500
    mov DWORD PTR [ebx + PS_TEAM_COUNT], 1

    push 5
    push ebx
    call _create_bearso
    add esp, 8

    lea edi, [ebx + PS_BAG]
    mov esi, OFFSET FLAT:INIT_BAG
    mov ecx, 81
    cld
    rep movsd

    pop edi
    pop esi
    pop ebx
    ret
