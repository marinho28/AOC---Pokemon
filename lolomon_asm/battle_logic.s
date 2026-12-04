# ==================== INDICE DE BLOCOS: battle_logic.s ====================
# Modulo: Logica de Combate por Turnos, IA Inimiga, Fila de Mensagens e Maquina de Estados de Captura
# Navegacao rapida: cada intervalo abaixo aponta o bloco responsavel no codigo.
# ------------------------------------------------------------------------------
#  Linhas   400 a   442 | _enqueue_message_fx: Enfileira mensagem de combate com animacao elemental, alvo, dano e som sincronizados
#  Linhas   444 a   471 | _enqueue_message_sfx: Enfileira mensagem de combate com disparo de efeito sonoro (SFX)
#  Linhas   473 a   490 | _enqueue_message: Enfileira mensagem de texto simples na fila FIFO da batalha
#  Linhas   492 a   595 | _apply_message_effects: Aplica efeitos pendentes da mensagem atual (dano real no HP, animacao de golpe, flash e som)
#  Linhas   597 a   645 | _heal_player_team: Restaura 100% do HP e PP de todos os Lolomons da equipe (Lolo Center / Mae)
#  Linhas   647 a   674 | _sync_active_pokemon_to_team: Sincroniza o estado do Lolomon ativo em batalha de volta para o slot da equipe
#  Linhas   676 a   960 | _execute_enemy_turn: IA do turno inimigo: escolhe golpe valido, calcula dano e enfileira ataque contra o jogador
#  Linhas   962 a  1096 | _switch_player_active_pokemon: Troca o Lolomon ativo do jogador em batalha e recarrega sprites/HUD
#  Linhas  1098 a  1551 | _execute_attack_sequence: Orquestra um turno completo de combate (quem ataca primeiro por agilidade, golpe do jogador e contra-ataque)
#  Linhas  1553 a  1774 | _advance_message: Avanca a fila de mensagens de batalha, trata desmaio, vitoria, XP, derrota e fim de luta
#  Linhas  1776 a  1883 | _start_capture_sequence: Inicia tentativa de captura com Pokebola: valida inventario, calcula sucesso e arma fases da animacao
#  Linhas  1885 a  2367 | _update_capture_animation: Maquina de estados da captura (60 FPS): arremesso, feixe, balanco, fisica x87 de estilhacos e SFX de captura
#  Linhas  2369 a  2433 | _execute_battle_menu_action: Despacha a escolha do menu principal de batalha (Lutar, Mochila, Equipe, Fugir)
#  Linhas  2435 a  2480 | _execute_battle_move_action: Executa o golpe escolhido pelo jogador no submenu de ataques (consome PP e inicia turno)
#  Linhas  2482 a  2706 | _execute_battle_bag_action: Executa item usado na batalha (Pokebola para captura, Pocao de cura ou Revive)
#  Linhas  2708 a  2727 | _roll_wild_grass_pokemon: Sorteia especie e nivel de Lolomon selvagem ao caminhar na grama alta do Bosque
#  Linhas  2729 a  2870 | _execute_start_overworld_battle: Prepara contexto da batalha disparada a partir do Overworld (selvagem, treinador ou Giralolo)
#  Linhas  2872 a  2920 | _start_overworld_battle: Inicia transicao visual (shutter) do mapa Overworld para a tela de combate
#  Linhas  2922 a  3113 | _launch_pending_overworld_battle: Conclui transicao e entra efetivamente no modo de combate ativo
#  Linhas  3115 a  3335 | _finish_battle_and_exit: Encerra batalha, restaura estado da equipe, retorna ao Overworld e atualiza musica (BGM)
# ==================== FIM DO INDICE ====================

# ==============================================================================
# battle_logic.s — Phase 3: Battle Engine, Turn Loop, Capture & Transitions
# Pure 32-bit IA-32 GNU Assembler (.intel_syntax noprefix), mingw32 __cdecl ABI
# ==============================================================================
.intel_syntax noprefix
.include "lolomon_defs.inc"

# External Game State & Modules
.extern _g_ctx
.extern _play_sfx
.extern _reload_battle_sprites

# External pokemon.s functions
.extern _calculate_damage_aoc
.extern _add_xp
.extern _use_potion
.extern _use_revive
.extern _can_capture_wild
.extern _can_use_move
.extern _consume_move_pp
.extern _is_fainted
.extern _create_creature_by_id
.extern _get_struggle_move

# External CRT functions (cdecl)
.extern _strncpy
.extern _snprintf
.extern _strstr
.extern _rand

# External Win32 APIs (stdcall)
.extern _GetDC@4
.extern _ReleaseDC@8
.extern _DeleteObject@4
.extern _GetObjectA@12
.extern _CreateDIBSection@24

# ==============================================================================
# Read-only Data (.rdata)
# ==============================================================================
.section .rdata,"dr"

.p2align 2
L_flt_0_8:      .float 0.8
L_flt_1_0:      .float 1.0
L_flt_neg1_0:   .float -1.0
L_flt_31_0:     .float 31.0
L_flt_3_5:      .float 3.5
L_flt_7_0:      .float 7.0
L_flt_0_2:      .float 0.2
L_flt_1_2:      .float 1.2
L_flt_15_0:     .float 15.0
L_flt_0_15:     .float 0.15

# Weighted wild grass encounter table (20 entries)
.p2align 2
L_wild_table:
    .long 4, 4, 4, 4, 4, 4, 4      # Rabito (35%)
    .long 5, 5, 5, 5, 5, 5, 5      # Trincaco (35%)
    .long 11, 11                   # Sparkie (10%)
    .long 7, 7                     # Rosaldo (10%)
    .long 8, 8                     # Nimbus (10%)

# Strings for get_move_effect_type
L_str_Brasa:        .asciz "Brasa"
L_str_brasa:        .asciz "brasa"
L_str_Churrascada:  .asciz "Churrascada"
L_str_churrascada:  .asciz "churrascada"

# Battle Message Formats & Literals
L_fmt_trainer_sent: .asciz "O treinador enviou %s!"
L_fmt_vai:          .asciz "Vai, %s!"
L_fmt_volte:        .asciz "Volte, %s!"
L_fmt_usou:         .asciz "%s usou %s!"
L_fmt_agi_up:       .asciz "A agilidade de %s subiu!"
L_fmt_agi_down:     .asciz "A agilidade de %s caiu!"
L_fmt_dmg:          .asciz "%s sofreu %d de dano!"
L_fmt_fainted:      .asciz "%s desmaiou!"
L_fmt_xp:           .asciz "%s ganhou %d de EXP!"
L_fmt_lvlup:        .asciz "Subiu para o Nivel %d!"

L_str_crit:         .asciz "Acerto critico! (Shift << 1)"
L_str_super:        .asciz "Foi super efetivo!"
L_str_weak:         .asciz "Nao foi muito efetivo..."
L_str_stats_up:     .asciz "+4 HP, +1 ATQ, +1 DEF, +1 AGI!"
L_str_lvl7_move:    .asciz "Aprendeu golpe de Poder 7!"
L_str_already_faint:.asciz "Essa criatura esta desmaiada!"

# Capture Messages
L_fmt_cap_ok:       .asciz "PARABENS!\nVoce capturou o %s!"
L_fmt_cap_added:    .asciz "%s foi adicionado\na sua equipe!"
L_str_cap_full:     .asciz "Sua equipe esta cheia (6/6)!\nEnviado para o PC do Lab!"
L_str_cap_shatter:  .asciz "A capsula sobrecarregou!\nO feixe quebrou em estilhacos!"
L_fmt_cap_angry:    .asciz "%s ficou irritado\ne contra-atacou furiosamente!"
L_fmt_cap_scared:   .asciz "%s ficou assustado\ne fugiu da batalha!"
L_fmt_cap_guard:    .asciz "%s assumiu postura\ndefensiva de combate!"

# Battle Menu & Bag Messages
L_str_fled_ok:      .asciz "Voce fugiu em seguranca\nda batalha!"
L_str_no_flee:      .asciz "Nao e possivel fugir\nde um duelo de treinador!"
L_str_no_balls:     .asciz "Voce nao possui mais\nCapsulas AOC na bolsa!"
L_str_trainer_blk1: .asciz "O treinador bloqueou\na sua Capsula AOC!"
L_str_trainer_blk2: .asciz "Nao seja um ladrao!\nNao roube Lolomons!"
L_str_no_potions:   .asciz "Voce nao possui mais\nPocoes na bolsa!"
L_str_hp_full:      .asciz "O HP do seu Lolomon\nja esta cheio!"
L_fmt_potion_used:  .asciz "Usou Pocao! Recuperou\n%d de HP!"
L_str_no_revives:   .asciz "Voce nao possui\nRevives na bolsa!"
L_str_none_fainted: .asciz "Nenhum Lolomon da equipe\nesta desmaiado!"
L_fmt_revived:      .asciz "%s reviveu com\nmetade do HP!"

# Post-battle Overworld Dialogs
L_str_blackout:     .asciz "Que susto! Seus Lolomons desmaiaram, mas eu te trouxe para descansar no seu quarto e restaurei 100% de HP e PP!"
L_str_gira_cap:     .asciz "INCRIVEL! O lendario mestre Giralolo reconheceu sua forca e se juntou a sua equipe!"
L_str_gira_def:     .asciz "Giralolo dissipou sua ilusao na nevoa da caverna! Volte quando quiser tentar captura-lo novamente."
L_str_tag2_win:     .asciz "TREINADOR DO CAMPO: Bela batalha! Tome +60 Creditos pela vitoria! Siga para o NORTE rumo a Cidade Principal!"
L_str_tag3_win:     .asciz "DISCIPULO 1: Voce e muito forte! Receba +80 Creditos pela vitoria!"
L_str_tag4_win:     .asciz "DISCIPULO 2: Impressionante! +80 Creditos! O Lider aguarda no altar ao norte!"
L_str_tag5_win:     .asciz "LIDER DO GINASIO: Incrivel! Voce venceu Rocky e Richterino! Receba a INSIGNIA DA TERRA e +250 Creditos!"
L_str_tag6_win:     .asciz "MENTOR DA CIDADE: Otimo treino! Tome +60 Creditos para comprar itens na Lolostore!"

# ==============================================================================
# Code Section (.text)
# ==============================================================================
.text

# ------------------------------------------------------------------------------
# Local Helper: int L_get_move_effect_type(const Move* m)
# ------------------------------------------------------------------------------
L_get_move_effect_type:
    push ebx
    mov ebx, DWORD PTR [esp + 8]        # m
    test ebx, ebx
    jz .L_gmet_phys

    mov eax, DWORD PTR [ebx + MOVE_TYPE]
    cmp eax, TYPE_FOGO
    jne .L_gmet_switch

    # TYPE_FOGO checks
    cmp DWORD PTR [ebx + MOVE_ID], 6
    je .L_gmet_brasa

    push OFFSET FLAT:L_str_Brasa
    lea eax, [ebx + MOVE_NAME]
    push eax
    call _strstr
    add esp, 8
    test eax, eax
    jnz .L_gmet_brasa

    push OFFSET FLAT:L_str_brasa
    lea eax, [ebx + MOVE_NAME]
    push eax
    call _strstr
    add esp, 8
    test eax, eax
    jnz .L_gmet_brasa

    cmp DWORD PTR [ebx + MOVE_ID], 5
    je .L_gmet_churr

    push OFFSET FLAT:L_str_Churrascada
    lea eax, [ebx + MOVE_NAME]
    push eax
    call _strstr
    add esp, 8
    test eax, eax
    jnz .L_gmet_churr

    push OFFSET FLAT:L_str_churrascada
    lea eax, [ebx + MOVE_NAME]
    push eax
    call _strstr
    add esp, 8
    test eax, eax
    jnz .L_gmet_churr

    cmp DWORD PTR [ebx + MOVE_POWER], 7
    jge .L_gmet_churr
.L_gmet_brasa:
    mov eax, FX_BRASA
    pop ebx
    ret
.L_gmet_churr:
    mov eax, FX_CHURRASCADA
    pop ebx
    ret

.L_gmet_switch:
    cmp eax, TYPE_AGUA
    je .L_gmet_water
    cmp eax, TYPE_PLANTA
    je .L_gmet_grass
    cmp eax, TYPE_ELETRICO
    je .L_gmet_elec
.L_gmet_phys:
    mov eax, FX_PHYSICAL
    pop ebx
    ret
.L_gmet_water:
    mov eax, FX_WATER
    pop ebx
    ret
.L_gmet_grass:
    mov eax, FX_GRASS
    pop ebx
    ret
.L_gmet_elec:
    mov eax, FX_ELECTRIC
    pop ebx
    ret

# ------------------------------------------------------------------------------
# Local Helper: HBITMAP L_create_tinted_silhouette(HDC hdc, HBITMAP hbmSrc,
#                                                  int w, int h, COLORREF col)
# ------------------------------------------------------------------------------
L_create_tinted_silhouette:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    # Locals:
    # [ebp-84]  DIBSECTION ds (84 B)
    # [ebp-128] BITMAPINFO bmi (44 B)
    # [ebp-132] void* destBits
    # [ebp-136] HBITMAP hbmDest
    # [ebp-140] int r_col
    # [ebp-144] int g_col
    # [ebp-148] int b_col
    sub esp, 148

    mov eax, DWORD PTR [ebp + 12]       # hbmSrc
    test eax, eax
    jz .L_cts_null
    cmp DWORD PTR [ebp + 16], 0         # w
    jle .L_cts_null
    cmp DWORD PTR [ebp + 20], 0         # h
    jle .L_cts_null

    # Zero ds (21 dwords)
    lea edi, [ebp - 84]
    xor eax, eax
    mov ecx, 21
    cld
    rep stosd

    # GetObjectA(hbmSrc, 84, &ds)
    lea eax, [ebp - 84]
    push eax
    push DIB_SIZE
    push DWORD PTR [ebp + 12]
    call _GetObjectA@12
    cmp eax, DIB_SIZE
    jne .L_cts_null

    mov esi, DWORD PTR [ebp - 84 + DIB_dsBm + BM_bmBits]
    test esi, esi
    jz .L_cts_null

    # Zero bmi (11 dwords)
    lea edi, [ebp - 128]
    xor eax, eax
    mov ecx, 11
    cld
    rep stosd

    mov DWORD PTR [ebp - 128 + BMIH_biSize], BMIH_SIZE
    mov eax, DWORD PTR [ebp + 16]
    mov DWORD PTR [ebp - 128 + BMIH_biWidth], eax
    mov eax, DWORD PTR [ebp + 20]
    neg eax
    mov DWORD PTR [ebp - 128 + BMIH_biHeight], eax
    mov WORD PTR [ebp - 128 + BMIH_biPlanes], 1
    mov WORD PTR [ebp - 128 + BMIH_biBitCount], 32
    mov DWORD PTR [ebp - 128 + BMIH_biCompression], BI_RGB

    mov DWORD PTR [ebp - 132], 0
    push 0
    push 0
    lea eax, [ebp - 132]
    push eax
    push DIB_RGB_COLORS
    lea eax, [ebp - 128]
    push eax
    push DWORD PTR [ebp + 8]            # hdc
    call _CreateDIBSection@24
    test eax, eax
    jz .L_cts_null
    mov DWORD PTR [ebp - 136], eax      # hbmDest

    mov edi, DWORD PTR [ebp - 132]      # destBits
    test edi, edi
    jz .L_cts_null

    # Extract RGB from COLORREF (0x00BBGGRR)
    mov eax, DWORD PTR [ebp + 24]
    mov edx, eax
    and edx, 0xFF
    mov DWORD PTR [ebp - 140], edx      # r_col
    mov edx, eax
    shr edx, 8
    and edx, 0xFF
    mov DWORD PTR [ebp - 144], edx      # g_col
    shr eax, 16
    and eax, 0xFF
    mov DWORD PTR [ebp - 148], eax      # b_col

    mov ecx, DWORD PTR [ebp + 16]
    imul ecx, DWORD PTR [ebp + 20]      # pixel count = w * h
    test ecx, ecx
    jle .L_cts_done

.L_cts_loop:
    movzx ebx, BYTE PTR [esi + 3]       # a = src[3]

    # dest[0] = (b_col * a) / 255
    mov eax, DWORD PTR [ebp - 148]
    imul eax, ebx
    xor edx, edx
    push ecx
    mov ecx, 255
    div ecx
    mov BYTE PTR [edi + 0], al

    # dest[1] = (g_col * a) / 255
    mov eax, DWORD PTR [ebp - 144]
    imul eax, ebx
    xor edx, edx
    div ecx
    mov BYTE PTR [edi + 1], al

    # dest[2] = (r_col * a) / 255
    mov eax, DWORD PTR [ebp - 140]
    imul eax, ebx
    xor edx, edx
    div ecx
    mov BYTE PTR [edi + 2], al
    pop ecx

    mov BYTE PTR [edi + 3], bl

    add esi, 4
    add edi, 4
    dec ecx
    jnz .L_cts_loop

.L_cts_done:
    mov eax, DWORD PTR [ebp - 136]
    add esp, 148
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

.L_cts_null:
    xor eax, eax
    add esp, 148
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 1. void _enqueue_message_fx(const char* text, int shake_target,
#                             int update_hp_target, int new_hp,
#                             int effect, int effect_target)
# ==============================================================================
.globl _enqueue_message_fx
.def _enqueue_message_fx; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _enqueue_message_fx] Enfileira mensagem de combate com animacao elemental, alvo, dano e som sincronizados
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_enqueue_message_fx:
    push ebx
    mov eax, DWORD PTR [_g_ctx + CTX_message_count]
    cmp eax, MAX_MESSAGES
    jge .L_emf_done

    lea edx, [eax + 1]
    mov DWORD PTR [_g_ctx + CTX_message_count], edx

    imul eax, eax, BMSG_SIZE
    lea ebx, [_g_ctx + CTX_messages + eax]

    push 127
    push DWORD PTR [esp + 12]           # text ([esp+8] before push 127)
    push ebx                            # m->text
    call _strncpy
    add esp, 12
    mov BYTE PTR [ebx + 127], 0

    mov eax, DWORD PTR [esp + 12]       # shake_target
    mov DWORD PTR [ebx + BMSG_SHAKE_TARGET], eax
    mov eax, DWORD PTR [esp + 16]       # update_hp_target
    mov DWORD PTR [ebx + BMSG_UPDATE_HP_TARGET], eax
    mov eax, DWORD PTR [esp + 20]       # new_hp
    mov DWORD PTR [ebx + BMSG_NEW_HP], eax
    mov eax, DWORD PTR [esp + 24]       # effect
    mov DWORD PTR [ebx + BMSG_EFFECT], eax
    mov eax, DWORD PTR [esp + 28]       # effect_target
    mov DWORD PTR [ebx + BMSG_EFFECT_TARGET], eax
    mov DWORD PTR [ebx + BMSG_SFX_ID], SFX_NONE

.L_emf_done:
    pop ebx
    ret

# ==============================================================================
# 2. void _enqueue_message_sfx(const char* text, int shake_target,
#                              int update_hp_target, int new_hp, int sfx_id)
# ==============================================================================
.globl _enqueue_message_sfx
.def _enqueue_message_sfx; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _enqueue_message_sfx] Enfileira mensagem de combate com disparo de efeito sonoro (SFX)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_enqueue_message_sfx:
    push 0                              # effect_target
    push FX_NONE                        # effect
    push DWORD PTR [esp + 24]           # new_hp
    push DWORD PTR [esp + 24]           # update_hp_target
    push DWORD PTR [esp + 24]           # shake_target
    push DWORD PTR [esp + 24]           # text
    call _enqueue_message_fx
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_message_count]
    test eax, eax
    jle .L_ems_done
    dec eax
    imul eax, eax, BMSG_SIZE
    mov edx, DWORD PTR [esp + 20]       # sfx_id
    mov DWORD PTR [_g_ctx + CTX_messages + eax + BMSG_SFX_ID], edx
.L_ems_done:
    ret

# ==============================================================================
# 3. void _enqueue_message(const char* text, int shake_target,
#                          int update_hp_target, int new_hp)
# ==============================================================================
.globl _enqueue_message
.def _enqueue_message; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _enqueue_message] Enfileira mensagem de texto simples na fila FIFO da batalha
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_enqueue_message:
    push 0
    push FX_NONE
    push DWORD PTR [esp + 24]           # new_hp
    push DWORD PTR [esp + 24]           # update_hp_target
    push DWORD PTR [esp + 24]           # shake_target
    push DWORD PTR [esp + 24]           # text
    call _enqueue_message_fx
    add esp, 24
    ret

# ==============================================================================
# 4. void _apply_message_effects(const BattleMessage* m)
# ==============================================================================
.globl _apply_message_effects
.def _apply_message_effects; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _apply_message_effects] Aplica efeitos pendentes da mensagem atual (dano real no HP, animacao de golpe, flash e som)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_apply_message_effects:
    push ebx
    mov ebx, DWORD PTR [esp + 8]        # m
    test ebx, ebx
    jz .L_ame_done

    # 1. Play SFX if any
    mov eax, DWORD PTR [ebx + BMSG_SFX_ID]
    cmp eax, SFX_NONE
    je .L_ame_chk_fx
    push eax
    call _play_sfx
    add esp, 4

.L_ame_chk_fx:
    # 2. Trigger Attack FX if any
    mov eax, DWORD PTR [ebx + BMSG_EFFECT]
    cmp eax, FX_NONE
    je .L_ame_chk_shake

    mov DWORD PTR [_g_ctx + CTX_anim_active], 1
    mov DWORD PTR [_g_ctx + CTX_anim_effect], eax
    mov edx, DWORD PTR [ebx + BMSG_EFFECT_TARGET]
    mov DWORD PTR [_g_ctx + CTX_anim_target], edx
    mov DWORD PTR [_g_ctx + CTX_anim_frame], 0
    mov DWORD PTR [_g_ctx + CTX_anim_tick], 0

    cmp eax, FX_BRASA
    je .L_ame_fx_brasa
    cmp eax, FX_FIRE
    je .L_ame_fx_brasa
    cmp eax, FX_CHURRASCADA
    je .L_ame_fx_churr
    cmp eax, FX_WATER
    je .L_ame_fx_water
    cmp eax, FX_GRASS
    je .L_ame_fx_grass
    cmp eax, FX_ELECTRIC
    je .L_ame_fx_elec
    cmp eax, FX_PHYSICAL
    je .L_ame_fx_phys
    xor ecx, ecx
    jmp .L_ame_fx_store

.L_ame_fx_brasa:
    mov ecx, DWORD PTR [_g_ctx + CTX_fx_brasa + FXANIM_NUM_FRAMES]
    test ecx, ecx
    jg .L_ame_fx_store
    mov ecx, 6
    jmp .L_ame_fx_store
.L_ame_fx_churr:
    mov ecx, 15
    jmp .L_ame_fx_store
.L_ame_fx_water:
    mov ecx, DWORD PTR [_g_ctx + CTX_fx_water + FXANIM_NUM_FRAMES]
    jmp .L_ame_fx_store
.L_ame_fx_grass:
    mov ecx, DWORD PTR [_g_ctx + CTX_fx_grass + FXANIM_NUM_FRAMES]
    jmp .L_ame_fx_store
.L_ame_fx_elec:
    mov ecx, DWORD PTR [_g_ctx + CTX_fx_electric + FXANIM_NUM_FRAMES]
    jmp .L_ame_fx_store
.L_ame_fx_phys:
    mov ecx, DWORD PTR [_g_ctx + CTX_fx_physical + FXANIM_NUM_FRAMES]
.L_ame_fx_store:
    mov DWORD PTR [_g_ctx + CTX_anim_total_frames], ecx

.L_ame_chk_shake:
    # 3. Trigger Shake if shake_target > 0
    mov eax, DWORD PTR [ebx + BMSG_SHAKE_TARGET]
    test eax, eax
    jle .L_ame_chk_hp
    mov DWORD PTR [_g_ctx + CTX_shake_timer], 20
    mov DWORD PTR [_g_ctx + CTX_shake_target], eax

.L_ame_chk_hp:
    # 4. Update HP target (1 = enemy, 2 = player)
    mov eax, DWORD PTR [ebx + BMSG_UPDATE_HP_TARGET]
    cmp eax, 1
    je .L_ame_hp_enemy
    cmp eax, 2
    je .L_ame_hp_player
    jmp .L_ame_done

.L_ame_hp_enemy:
    mov edx, DWORD PTR [ebx + BMSG_NEW_HP]
    mov DWORD PTR [_g_ctx + CTX_enemy + PKMN_CURRENT_HP], edx
    jmp .L_ame_done

.L_ame_hp_player:
    mov edx, DWORD PTR [ebx + BMSG_NEW_HP]
    mov DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP], edx

.L_ame_done:
    pop ebx
    ret

# ==============================================================================
# 5. void _heal_player_team(PlayerState* ps)
# ==============================================================================
.globl _heal_player_team
.def _heal_player_team; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _heal_player_team] Restaura 100% do HP e PP de todos os Lolomons da equipe (Lolo Center / Mae)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_heal_player_team:
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [esp + 16]       # ps
    test ebx, ebx
    jz .L_hpt_done

    xor esi, esi                        # i = 0
.L_hpt_outer:
    cmp esi, DWORD PTR [ebx + PS_TEAM_COUNT]
    jge .L_hpt_done

    imul edi, esi, PKMN_SIZE
    add edi, ebx                        # edi = &ps->team[i]

    mov eax, DWORD PTR [edi + PKMN_MAX_HP]
    mov DWORD PTR [edi + PKMN_CURRENT_HP], eax
    mov eax, DWORD PTR [edi + PKMN_AGILITY]
    mov DWORD PTR [edi + PKMN_BATTLE_AGILITY], eax

    xor ecx, ecx                        # m = 0
.L_hpt_inner:
    cmp ecx, DWORD PTR [edi + PKMN_NUM_MOVES]
    jge .L_hpt_next
    imul edx, ecx, MOVE_SIZE
    mov eax, DWORD PTR [edi + PKMN_MOVES + edx + MOVE_MAX_PP]
    mov DWORD PTR [edi + PKMN_MOVES + edx + MOVE_CURRENT_PP], eax
    inc ecx
    jmp .L_hpt_inner

.L_hpt_next:
    inc esi
    jmp .L_hpt_outer

.L_hpt_done:
    pop edi
    pop esi
    pop ebx
    ret

# ==============================================================================
# 6. void _sync_active_pokemon_to_team(void)
# ==============================================================================
.globl _sync_active_pokemon_to_team
.def _sync_active_pokemon_to_team; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _sync_active_pokemon_to_team] Sincroniza o estado do Lolomon ativo em batalha de volta para o slot da equipe
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_sync_active_pokemon_to_team:
    push esi
    push edi
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    cmp eax, 0
    jl .L_sapt_done
    cmp eax, MAX_TEAM
    jge .L_sapt_done
    imul eax, eax, PKMN_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    mov esi, OFFSET FLAT:_g_ctx + CTX_player
    mov ecx, 183                        # 732 / 4
    cld
    rep movsd
.L_sapt_done:
    pop edi
    pop esi
    ret

# ==============================================================================
# 7. void _execute_enemy_turn(void)  (alias: _process_enemy_turn)
# ==============================================================================
.globl _execute_enemy_turn
.def _execute_enemy_turn; .scl 2; .type 32; .endef
.globl _process_enemy_turn
.def _process_enemy_turn; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_enemy_turn] IA do turno inimigo: escolhe golpe valido, calcula dano e enfileira ataque contra o jogador
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_enemy_turn:
_process_enemy_turn:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    # Locals:
    # [ebp-16]  int valid_moves[4]
    # [ebp-176] Move e_move (160 B)
    # [ebp-304] char msg_buf[128]
    # [ebp-308] int crit
    # [ebp-312] int shift
    # [ebp-316] int new_hp
    sub esp, 316

    push OFFSET FLAT:_g_ctx + CTX_enemy
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz .L_eet_ret

    push OFFSET FLAT:_g_ctx + CTX_player
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz .L_eet_ret

    # Build valid_moves from 0 .. enemy.num_moves - 2
    xor ebx, ebx                        # valid_count = 0
    xor esi, esi                        # k = 0
.L_eet_vloop:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy + PKMN_NUM_MOVES]
    dec eax
    cmp esi, eax
    jge .L_eet_vdone

    imul edx, esi, MOVE_SIZE
    lea eax, [_g_ctx + CTX_enemy + PKMN_MOVES + edx]
    push DWORD PTR [_g_ctx + CTX_enemy + PKMN_LEVEL]
    push eax
    call _can_use_move
    add esp, 8
    test eax, eax
    jz .L_eet_vnext

    mov DWORD PTR [ebp - 16 + ebx * 4], esi
    inc ebx
.L_eet_vnext:
    inc esi
    jmp .L_eet_vloop

.L_eet_vdone:
    mov eax, 3                          # default 4th move: Esforco
    test ebx, ebx
    jle .L_eet_got_idx
    call _rand
    xor edx, edx
    div ebx
    mov eax, DWORD PTR [ebp - 16 + edx * 4]
.L_eet_got_idx:
    imul eax, eax, MOVE_SIZE
    lea esi, [_g_ctx + CTX_enemy + PKMN_MOVES + eax]

    # Copy enemy.moves[e_move_idx] -> e_move ([ebp-176])
    push esi
    lea edi, [ebp - 176]
    mov ecx, 40
    cld
    rep movsd
    pop esi

    # consume_move_pp(&g_ctx.enemy.moves[e_move_idx])
    push esi
    call _consume_move_pp
    add esp, 4

    # fx = L_get_move_effect_type(&e_move)
    lea eax, [ebp - 176]
    push eax
    call L_get_move_effect_type
    add esp, 4
    mov ebx, eax                        # ebx = fx

    # snprintf(msg_buf, 128, "%s usou %s!", enemy.name, e_move.name)
    lea eax, [ebp - 176 + MOVE_NAME]
    push eax
    push OFFSET FLAT:_g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET FLAT:L_fmt_usou
    push 128
    lea eax, [ebp - 304]
    push eax
    call _snprintf
    add esp, 20

    # enqueue_message_fx(msg_buf, 0, 0, 0, fx, 2)
    push 2
    push ebx
    push 0
    push 0
    push 0
    lea eax, [ebp - 304]
    push eax
    call _enqueue_message_fx
    add esp, 24

    # Check agility status moves
    mov eax, DWORD PTR [ebp - 176 + MOVE_EFFECT]
    cmp eax, EFFECT_BOOST_AGILITY_SELF
    je .L_eet_boost_agi
    cmp eax, EFFECT_DROP_AGILITY_TARGET
    je .L_eet_drop_agi
    jmp .L_eet_damage

.L_eet_boost_agi:
    add DWORD PTR [_g_ctx + CTX_enemy + PKMN_BATTLE_AGILITY], 3
    push OFFSET FLAT:_g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET FLAT:L_fmt_agi_up
    push 128
    lea eax, [ebp - 304]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 304]
    push eax
    call _enqueue_message
    add esp, 16
    jmp .L_eet_ret

.L_eet_drop_agi:
    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_BATTLE_AGILITY]
    sub eax, 3
    cmp eax, 1
    jge .L_eet_drop_ok
    mov eax, 1
.L_eet_drop_ok:
    mov DWORD PTR [_g_ctx + CTX_player + PKMN_BATTLE_AGILITY], eax

    push OFFSET FLAT:_g_ctx + CTX_player + PKMN_NAME
    push OFFSET FLAT:L_fmt_agi_down
    push 128
    lea eax, [ebp - 304]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 304]
    push eax
    call _enqueue_message
    add esp, 16
    jmp .L_eet_ret

.L_eet_damage:
    mov DWORD PTR [ebp - 308], 0        # crit = 0
    mov DWORD PTR [ebp - 312], 0        # shift = 0

    lea eax, [ebp - 312]
    push eax
    lea eax, [ebp - 308]
    push eax
    lea eax, [ebp - 176]
    push eax
    push OFFSET FLAT:_g_ctx + CTX_player
    push OFFSET FLAT:_g_ctx + CTX_enemy
    call _calculate_damage_aoc
    add esp, 20
    mov ebx, eax                        # dmg

    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]
    sub eax, ebx
    test eax, eax
    jge .L_eet_hp_ok
    xor eax, eax
.L_eet_hp_ok:
    mov DWORD PTR [ebp - 316], eax      # new_hp

    push ebx
    push OFFSET FLAT:_g_ctx + CTX_player + PKMN_NAME
    push OFFSET FLAT:L_fmt_dmg
    push 128
    lea eax, [ebp - 304]
    push eax
    call _snprintf
    add esp, 20

    # Determine hit_sfx
    cmp DWORD PTR [ebp - 308], 0
    jne .L_eet_sfx_crit
    mov eax, DWORD PTR [ebp - 312]
    test eax, eax
    jl .L_eet_sfx_weak
    jg .L_eet_sfx_super
    mov eax, SFX_HIT_NORMAL
    jmp .L_eet_sfx_go
.L_eet_sfx_crit:
    mov eax, SFX_HIT_CRIT
    jmp .L_eet_sfx_go
.L_eet_sfx_weak:
    mov eax, SFX_HIT_WEAK
    jmp .L_eet_sfx_go
.L_eet_sfx_super:
    mov eax, SFX_HIT_SUPER
.L_eet_sfx_go:
    push eax
    push DWORD PTR [ebp - 316]          # new_hp
    push 2
    push 2
    lea eax, [ebp - 304]
    push eax
    call _enqueue_message_sfx
    add esp, 20

    cmp DWORD PTR [ebp - 308], 0
    je .L_eet_chk_shift
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_crit
    call _enqueue_message
    add esp, 16

.L_eet_chk_shift:
    mov eax, DWORD PTR [ebp - 312]
    test eax, eax
    jg .L_eet_msg_super
    jl .L_eet_msg_weak
    jmp .L_eet_chk_faint
.L_eet_msg_super:
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_super
    call _enqueue_message
    add esp, 16
    jmp .L_eet_chk_faint
.L_eet_msg_weak:
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_weak
    call _enqueue_message
    add esp, 16

.L_eet_chk_faint:
    cmp DWORD PTR [ebp - 316], 0
    jg .L_eet_ret

    push OFFSET FLAT:_g_ctx + CTX_player + PKMN_NAME
    push OFFSET FLAT:L_fmt_fainted
    push 128
    lea eax, [ebp - 304]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 304]
    push eax
    call _enqueue_message
    add esp, 16

.L_eet_ret:
    add esp, 316
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 8. void _switch_player_active_pokemon(int new_team_idx)
# ==============================================================================
.globl _switch_player_active_pokemon
.def _switch_player_active_pokemon; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _switch_player_active_pokemon] Troca o Lolomon ativo do jogador em batalha e recarrega sprites/HUD
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_switch_player_active_pokemon:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    # Locals:
    # [ebp-32]  char old_name[32]
    # [ebp-160] char msg_buf[128]
    sub esp, 160

    mov ebx, DWORD PTR [ebp + 8]        # new_team_idx
    test ebx, ebx
    jl .L_sw_ret
    cmp ebx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge .L_sw_ret
    cmp ebx, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    je .L_sw_ret

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    # Check if target is fainted
    imul eax, ebx, PKMN_SIZE
    lea eax, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push eax
    call _is_fainted
    add esp, 4
    test eax, eax
    jz .L_sw_alive

    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_already_faint
    call _enqueue_message
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE
    jmp .L_sw_ret

.L_sw_alive:
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0

    call _sync_active_pokemon_to_team

    # strncpy(old_name, g_ctx.player.name, 31); old_name[31] = 0
    push 31
    push OFFSET FLAT:_g_ctx + CTX_player + PKMN_NAME
    lea eax, [ebp - 32]
    push eax
    call _strncpy
    add esp, 12
    mov BYTE PTR [ebp - 1], 0

    # Activate new pokemon
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], ebx
    imul eax, ebx, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    mov edi, OFFSET FLAT:_g_ctx + CTX_player
    mov ecx, 183
    cld
    rep movsd

    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_AGILITY]
    mov DWORD PTR [_g_ctx + CTX_player + PKMN_BATTLE_AGILITY], eax

    fild DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]
    fstp DWORD PTR [_g_ctx + CTX_player_display_hp]

    call _reload_battle_sprites

    # "Volte, %s!"
    lea eax, [ebp - 32]
    push eax
    push OFFSET FLAT:L_fmt_volte
    push 128
    lea eax, [ebp - 160]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 160]
    push eax
    call _enqueue_message
    add esp, 16

    # "Vai, %s!"
    push OFFSET FLAT:_g_ctx + CTX_player + PKMN_NAME
    push OFFSET FLAT:L_fmt_vai
    push 128
    lea eax, [ebp - 160]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 160]
    push eax
    call _enqueue_message
    add esp, 16

    call _execute_enemy_turn

    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE
    cmp DWORD PTR [_g_ctx + CTX_message_count], 0
    jle .L_sw_ret
    push OFFSET FLAT:_g_ctx + CTX_messages
    call _apply_message_effects
    add esp, 4

.L_sw_ret:
    add esp, 160
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 9. void _execute_attack_sequence(int player_move_idx)
#    void _process_turn(int move_idx)
# ==============================================================================
.globl _execute_attack_sequence
.def _execute_attack_sequence; .scl 2; .type 32; .endef
.globl _process_turn
.def _process_turn; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_attack_sequence] Orquestra um turno completo de combate (quem ataca primeiro por agilidade, golpe do jogador e contra-ataque)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_attack_sequence:
_process_turn:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    # Locals:
    # [ebp-160] Move p_move (160 B)
    # [ebp-320] Move e_move (160 B)
    # [ebp-336] int valid_moves[4]
    # [ebp-464] char msg_buf[128]
    # [ebp-468] int player_first
    # [ebp-472] int sim_player_hp
    # [ebp-476] int sim_enemy_hp
    # [ebp-480] int step
    # [ebp-484] int is_player_turn
    # [ebp-488] Pokemon* attacker
    # [ebp-492] Pokemon* defender
    # [ebp-496] int* def_sim_hp
    # [ebp-500] Move* move
    # [ebp-504] int def_target
    # [ebp-508] int crit
    # [ebp-512] int shift
    sub esp, 512

    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE

    # Select player move
    mov ebx, DWORD PTR [ebp + 8]        # player_move_idx
    test ebx, ebx
    jl .L_pt_struggle
    cmp ebx, DWORD PTR [_g_ctx + CTX_player + PKMN_NUM_MOVES]
    jge .L_pt_struggle

    imul eax, ebx, MOVE_SIZE
    lea esi, [_g_ctx + CTX_player + PKMN_MOVES + eax]
    push DWORD PTR [_g_ctx + CTX_player + PKMN_LEVEL]
    push esi
    call _can_use_move
    add esp, 8
    test eax, eax
    jz .L_pt_struggle

    push esi
    lea edi, [ebp - 160]
    mov ecx, 40
    cld
    rep movsd
    pop esi

    push esi
    call _consume_move_pp
    add esp, 4
    jmp .L_pt_enemy_ai

.L_pt_struggle:
    lea eax, [ebp - 160]
    push eax
    call _get_struggle_move
    add esp, 4

.L_pt_enemy_ai:
    xor ebx, ebx                        # valid_count = 0
    xor esi, esi                        # k = 0
.L_pt_vloop:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy + PKMN_NUM_MOVES]
    dec eax
    cmp esi, eax
    jge .L_pt_vdone

    imul edx, esi, MOVE_SIZE
    lea eax, [_g_ctx + CTX_enemy + PKMN_MOVES + edx]
    push DWORD PTR [_g_ctx + CTX_enemy + PKMN_LEVEL]
    push eax
    call _can_use_move
    add esp, 8
    test eax, eax
    jz .L_pt_vnext

    mov DWORD PTR [ebp - 336 + ebx * 4], esi
    inc ebx
.L_pt_vnext:
    inc esi
    jmp .L_pt_vloop

.L_pt_vdone:
    mov eax, 3
    test ebx, ebx
    jle .L_pt_got_eidx
    call _rand
    xor edx, edx
    div ebx
    mov eax, DWORD PTR [ebp - 336 + edx * 4]
.L_pt_got_eidx:
    imul eax, eax, MOVE_SIZE
    lea esi, [_g_ctx + CTX_enemy + PKMN_MOVES + eax]

    push esi
    lea edi, [ebp - 320]
    mov ecx, 40
    cld
    rep movsd
    pop esi

    push esi
    call _consume_move_pp
    add esp, 4

    # player_first = (player.battle_agility >= enemy.battle_agility)
    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_BATTLE_AGILITY]
    cmp eax, DWORD PTR [_g_ctx + CTX_enemy + PKMN_BATTLE_AGILITY]
    setge al
    movzx eax, al
    mov DWORD PTR [ebp - 468], eax

    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]
    mov DWORD PTR [ebp - 472], eax      # sim_player_hp
    mov eax, DWORD PTR [_g_ctx + CTX_enemy + PKMN_CURRENT_HP]
    mov DWORD PTR [ebp - 476], eax      # sim_enemy_hp

    mov DWORD PTR [ebp - 480], 0        # step = 0

.L_pt_step_loop:
    cmp DWORD PTR [ebp - 480], 2
    jge .L_pt_after_steps

    mov eax, DWORD PTR [ebp - 468]      # player_first
    cmp DWORD PTR [ebp - 480], 0
    je .L_pt_step0
    xor eax, 1                          # !player_first
.L_pt_step0:
    mov DWORD PTR [ebp - 484], eax      # is_player_turn

    test eax, eax
    jz .L_pt_setup_enemy

    # Player attacking enemy
    cmp DWORD PTR [ebp - 472], 0
    jle .L_pt_after_steps
    mov DWORD PTR [ebp - 488], OFFSET FLAT:_g_ctx + CTX_player
    mov DWORD PTR [ebp - 492], OFFSET FLAT:_g_ctx + CTX_enemy
    lea eax, [ebp - 476]
    mov DWORD PTR [ebp - 496], eax
    lea eax, [ebp - 160]
    mov DWORD PTR [ebp - 500], eax
    mov DWORD PTR [ebp - 504], 1
    jmp .L_pt_exec_attack

.L_pt_setup_enemy:
    # Enemy attacking player
    cmp DWORD PTR [ebp - 476], 0
    jle .L_pt_after_steps
    mov DWORD PTR [ebp - 488], OFFSET FLAT:_g_ctx + CTX_enemy
    mov DWORD PTR [ebp - 492], OFFSET FLAT:_g_ctx + CTX_player
    lea eax, [ebp - 472]
    mov DWORD PTR [ebp - 496], eax
    lea eax, [ebp - 320]
    mov DWORD PTR [ebp - 500], eax
    mov DWORD PTR [ebp - 504], 2

.L_pt_exec_attack:
    mov esi, DWORD PTR [ebp - 488]      # attacker
    mov edi, DWORD PTR [ebp - 492]      # defender

    push DWORD PTR [ebp - 500]
    call L_get_move_effect_type
    add esp, 4
    mov ebx, eax                        # fx

    mov eax, DWORD PTR [ebp - 500]
    lea edx, [eax + MOVE_NAME]
    push edx
    lea edx, [esi + PKMN_NAME]
    push edx
    push OFFSET FLAT:L_fmt_usou
    push 128
    lea eax, [ebp - 464]
    push eax
    call _snprintf
    add esp, 20

    push DWORD PTR [ebp - 504]
    push ebx
    push 0
    push 0
    push 0
    lea eax, [ebp - 464]
    push eax
    call _enqueue_message_fx
    add esp, 24

    mov eax, DWORD PTR [ebp - 500]
    mov eax, DWORD PTR [eax + MOVE_EFFECT]
    cmp eax, EFFECT_BOOST_AGILITY_SELF
    je .L_pt_boost_agi
    cmp eax, EFFECT_DROP_AGILITY_TARGET
    je .L_pt_drop_agi
    jmp .L_pt_calc_dmg

.L_pt_boost_agi:
    add DWORD PTR [esi + PKMN_BATTLE_AGILITY], 3
    lea eax, [esi + PKMN_NAME]
    push eax
    push OFFSET FLAT:L_fmt_agi_up
    push 128
    lea eax, [ebp - 464]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 464]
    push eax
    call _enqueue_message
    add esp, 16
    jmp .L_pt_next_step

.L_pt_drop_agi:
    mov eax, DWORD PTR [edi + PKMN_BATTLE_AGILITY]
    sub eax, 3
    cmp eax, 1
    jge .L_pt_drop_ok
    mov eax, 1
.L_pt_drop_ok:
    mov DWORD PTR [edi + PKMN_BATTLE_AGILITY], eax
    lea eax, [edi + PKMN_NAME]
    push eax
    push OFFSET FLAT:L_fmt_agi_down
    push 128
    lea eax, [ebp - 464]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 464]
    push eax
    call _enqueue_message
    add esp, 16
    jmp .L_pt_next_step

.L_pt_calc_dmg:
    mov DWORD PTR [ebp - 508], 0        # crit
    mov DWORD PTR [ebp - 512], 0        # shift

    lea eax, [ebp - 512]
    push eax
    lea eax, [ebp - 508]
    push eax
    push DWORD PTR [ebp - 500]          # move
    push edi                            # defender
    push esi                            # attacker
    call _calculate_damage_aoc
    add esp, 20
    mov ebx, eax                        # dmg

    mov edx, DWORD PTR [ebp - 496]      # def_sim_hp ptr
    mov eax, DWORD PTR [edx]
    sub eax, ebx
    test eax, eax
    jge .L_pt_hp_ok
    xor eax, eax
.L_pt_hp_ok:
    mov DWORD PTR [edx], eax

    push ebx
    lea ecx, [edi + PKMN_NAME]
    push ecx
    push OFFSET FLAT:L_fmt_dmg
    push 128
    lea ecx, [ebp - 464]
    push ecx
    call _snprintf
    add esp, 20

    cmp DWORD PTR [ebp - 508], 0
    jne .L_pt_sfx_crit
    mov eax, DWORD PTR [ebp - 512]
    test eax, eax
    jl .L_pt_sfx_weak
    jg .L_pt_sfx_super
    mov eax, SFX_HIT_NORMAL
    jmp .L_pt_sfx_go
.L_pt_sfx_crit:
    mov eax, SFX_HIT_CRIT
    jmp .L_pt_sfx_go
.L_pt_sfx_weak:
    mov eax, SFX_HIT_WEAK
    jmp .L_pt_sfx_go
.L_pt_sfx_super:
    mov eax, SFX_HIT_SUPER
.L_pt_sfx_go:
    mov edx, DWORD PTR [ebp - 496]
    push eax
    push DWORD PTR [edx]
    push DWORD PTR [ebp - 504]
    push DWORD PTR [ebp - 504]
    lea ecx, [ebp - 464]
    push ecx
    call _enqueue_message_sfx
    add esp, 20

    cmp DWORD PTR [ebp - 508], 0
    je .L_pt_chk_shift
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_crit
    call _enqueue_message
    add esp, 16

.L_pt_chk_shift:
    mov eax, DWORD PTR [ebp - 512]
    test eax, eax
    jg .L_pt_msg_super
    jl .L_pt_msg_weak
    jmp .L_pt_chk_faint
.L_pt_msg_super:
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_super
    call _enqueue_message
    add esp, 16
    jmp .L_pt_chk_faint
.L_pt_msg_weak:
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_weak
    call _enqueue_message
    add esp, 16

.L_pt_chk_faint:
    mov edx, DWORD PTR [ebp - 496]
    cmp DWORD PTR [edx], 0
    jg .L_pt_next_step

    # Defender fainted!
    lea eax, [edi + PKMN_NAME]
    push eax
    push OFFSET FLAT:L_fmt_fainted
    push 128
    lea eax, [ebp - 464]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 464]
    push eax
    call _enqueue_message
    add esp, 16

    # Award XP if player knocked out enemy
    cmp DWORD PTR [ebp - 484], 0
    je .L_pt_after_steps

    mov ebx, DWORD PTR [edi + PKMN_LEVEL]
    imul ebx, ebx, 5                    # xp = 5 * defender->level

    push ebx
    lea eax, [esi + PKMN_NAME]
    push eax
    push OFFSET FLAT:L_fmt_xp
    push 128
    lea eax, [ebp - 464]
    push eax
    call _snprintf
    add esp, 20

    push 0
    push 0
    push 0
    lea eax, [ebp - 464]
    push eax
    call _enqueue_message
    add esp, 16

    push ebx
    push esi
    call _add_xp
    add esp, 8
    test eax, eax
    jz .L_pt_after_steps

    push DWORD PTR [esi + PKMN_LEVEL]
    push OFFSET FLAT:L_fmt_lvlup
    push 128
    lea eax, [ebp - 464]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 464]
    push eax
    call _enqueue_message
    add esp, 16

    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_stats_up
    call _enqueue_message
    add esp, 16

    cmp DWORD PTR [esi + PKMN_LEVEL], 7
    jne .L_pt_after_steps
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_lvl7_move
    call _enqueue_message
    add esp, 16
    jmp .L_pt_after_steps

.L_pt_next_step:
    inc DWORD PTR [ebp - 480]
    jmp .L_pt_step_loop

.L_pt_after_steps:
    cmp DWORD PTR [_g_ctx + CTX_message_count], 0
    jle .L_pt_ret
    push OFFSET FLAT:_g_ctx + CTX_messages
    call _apply_message_effects
    add esp, 4

.L_pt_ret:
    add esp, 512
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 10. void _advance_message(void)
# ==============================================================================
.globl _advance_message
.def _advance_message; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _advance_message] Avanca a fila de mensagens de batalha, trata desmaio, vitoria, XP, derrota e fim de luta
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_advance_message:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    # [ebp-128] char msg_buf[128]
    sub esp, 128

    cmp DWORD PTR [_g_ctx + CTX_anim_active], 0
    je .L_adv_chk_ehp
    mov DWORD PTR [_g_ctx + CTX_anim_active], 0
    mov DWORD PTR [_g_ctx + CTX_anim_frame], 0
    mov DWORD PTR [_g_ctx + CTX_anim_tick], 0

.L_adv_chk_ehp:
    # if (fabs(enemy_display_hp - (float)enemy.current_hp) > 0.8f) snap & return
    fild DWORD PTR [_g_ctx + CTX_enemy + PKMN_CURRENT_HP]
    fld  DWORD PTR [_g_ctx + CTX_enemy_display_hp]
    fsub st(0), st(1)
    fabs
    fcomp DWORD PTR [L_flt_0_8]
    fnstsw ax
    test ah, 0x45
    jnz .L_adv_ehp_ok
    fstp DWORD PTR [_g_ctx + CTX_enemy_display_hp]
    jmp .L_adv_ret
.L_adv_ehp_ok:
    fstp st(0)

    # if (fabs(player_display_hp - (float)player.current_hp) > 0.8f) snap & return
    fild DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]
    fld  DWORD PTR [_g_ctx + CTX_player_display_hp]
    fsub st(0), st(1)
    fabs
    fcomp DWORD PTR [L_flt_0_8]
    fnstsw ax
    test ah, 0x45
    jnz .L_adv_php_ok
    fstp DWORD PTR [_g_ctx + CTX_player_display_hp]
    jmp .L_adv_ret
.L_adv_php_ok:
    fstp st(0)

    call _sync_active_pokemon_to_team

    mov eax, DWORD PTR [_g_ctx + CTX_current_message_idx]
    inc eax
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], eax
    cmp eax, DWORD PTR [_g_ctx + CTX_message_count]
    jl .L_adv_apply_next

    # Queue finished
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0

    mov eax, DWORD PTR [_g_ctx + CTX_captured]
    or  eax, DWORD PTR [_g_ctx + CTX_fled]
    jnz .L_adv_battle_over

    # Check if enemy fainted
    push OFFSET FLAT:_g_ctx + CTX_enemy
    call _is_fainted
    add esp, 4
    test eax, eax
    jz .L_adv_chk_player_faint

    cmp DWORD PTR [_g_ctx + CTX_enemy_queue_count], 0
    jle .L_adv_battle_over

    # Pop next enemy from queue[0]
    mov esi, OFFSET FLAT:_g_ctx + CTX_enemy_queue
    mov edi, OFFSET FLAT:_g_ctx + CTX_enemy
    mov ecx, 183
    cld
    rep movsd

    # Shift queue left
    mov ebx, DWORD PTR [_g_ctx + CTX_enemy_queue_count]
    dec ebx
    mov DWORD PTR [_g_ctx + CTX_enemy_queue_count], ebx
    xor edx, edx                        # k = 0
.L_adv_qshift:
    cmp edx, ebx
    jge .L_adv_qshift_done
    imul eax, edx, PKMN_SIZE
    lea edi, [_g_ctx + CTX_enemy_queue + eax]
    lea esi, [edi + PKMN_SIZE]
    mov ecx, 183
    cld
    rep movsd
    inc edx
    jmp .L_adv_qshift
.L_adv_qshift_done:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy + PKMN_AGILITY]
    mov DWORD PTR [_g_ctx + CTX_enemy + PKMN_BATTLE_AGILITY], eax
    fild DWORD PTR [_g_ctx + CTX_enemy + PKMN_CURRENT_HP]
    fstp DWORD PTR [_g_ctx + CTX_enemy_display_hp]

    call _reload_battle_sprites

    push OFFSET FLAT:_g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET FLAT:L_fmt_trainer_sent
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE
    push OFFSET FLAT:_g_ctx + CTX_messages
    call _apply_message_effects
    add esp, 4
    jmp .L_adv_ret

.L_adv_chk_player_faint:
    push OFFSET FLAT:_g_ctx + CTX_player
    call _is_fainted
    add esp, 4
    test eax, eax
    jz .L_adv_main_menu

    # Find next alive in team
    mov ebx, -1
    xor esi, esi
.L_adv_find_alive:
    cmp esi, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge .L_adv_found_done
    imul eax, esi, PKMN_SIZE
    lea eax, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push eax
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz .L_adv_find_next
    mov ebx, esi
    jmp .L_adv_found_done
.L_adv_find_next:
    inc esi
    jmp .L_adv_find_alive

.L_adv_found_done:
    test ebx, ebx
    jl .L_adv_battle_over

    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], ebx
    imul eax, ebx, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    mov edi, OFFSET FLAT:_g_ctx + CTX_player
    mov ecx, 183
    cld
    rep movsd

    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_AGILITY]
    mov DWORD PTR [_g_ctx + CTX_player + PKMN_BATTLE_AGILITY], eax
    fild DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]
    fstp DWORD PTR [_g_ctx + CTX_player_display_hp]

    call _reload_battle_sprites

    push OFFSET FLAT:_g_ctx + CTX_player + PKMN_NAME
    push OFFSET FLAT:L_fmt_vai
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE
    push OFFSET FLAT:_g_ctx + CTX_messages
    call _apply_message_effects
    add esp, 4
    jmp .L_adv_ret

.L_adv_battle_over:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_BATTLE_OVER
    mov DWORD PTR [_g_ctx + CTX_battle_over_timer], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_dir], 1
    jmp .L_adv_ret

.L_adv_main_menu:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    jmp .L_adv_ret

.L_adv_apply_next:
    imul eax, eax, BMSG_SIZE
    lea eax, [_g_ctx + CTX_messages + eax]
    push eax
    call _apply_message_effects
    add esp, 4

.L_adv_ret:
    add esp, 128
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 11. void _start_capture_sequence(void)
# ==============================================================================
.globl _start_capture_sequence
.def _start_capture_sequence; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _start_capture_sequence] Inicia tentativa de captura com Pokebola: valida inventario, calcula sucesso e arma fases da animacao
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_start_capture_sequence:
    push ebx

    mov DWORD PTR [_g_ctx + CTX_capture_active], 1
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_THROW
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    mov DWORD PTR [_g_ctx + CTX_capture_wobble_count], 0
    mov DWORD PTR [_g_ctx + CTX_capture_enemy_hidden], 0
    mov DWORD PTR [_g_ctx + CTX_capture_shard_count], 0

    push OFFSET FLAT:_g_ctx + CTX_enemy
    call _can_capture_wild
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_capture_will_succeed], eax

    # Roll fail reaction: <50 -> 0 (angry), <75 -> 1 (scared), else 2 (guard)
    call _rand
    xor edx, edx
    mov ecx, 100
    div ecx
    cmp edx, 50
    jl .L_scs_r0
    cmp edx, 75
    jl .L_scs_r1
    mov DWORD PTR [_g_ctx + CTX_capture_fail_reaction], 2
    jmp .L_scs_silhouettes
.L_scs_r0:
    mov DWORD PTR [_g_ctx + CTX_capture_fail_reaction], 0
    jmp .L_scs_silhouettes
.L_scs_r1:
    mov DWORD PTR [_g_ctx + CTX_capture_fail_reaction], 1

.L_scs_silhouettes:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_silhouette_black]
    test eax, eax
    jz .L_scs_del_cyan
    push eax
    call _DeleteObject@4
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_black], 0
.L_scs_del_cyan:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan]
    test eax, eax
    jz .L_scs_del_red
    push eax
    call _DeleteObject@4
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan], 0
.L_scs_del_red:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_silhouette_red]
    test eax, eax
    jz .L_scs_make_sil
    push eax
    call _DeleteObject@4
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_red], 0

.L_scs_make_sil:
    cmp DWORD PTR [_g_ctx + CTX_enemy_sprite], 0
    je .L_scs_done

    push 0
    call _GetDC@4
    mov ebx, eax                        # hdcScreen

    # Black RGB(0, 0, 0) = 0x00000000
    push 0x00000000
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite]
    push ebx
    call L_create_tinted_silhouette
    add esp, 20
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_black], eax

    # Cyan RGB(70, 220, 255) = 0x00FFDC46
    push 0x00FFDC46
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite]
    push ebx
    call L_create_tinted_silhouette
    add esp, 20
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan], eax

    # Red RGB(255, 30, 40) = 0x00281EFF
    push 0x00281EFF
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite]
    push ebx
    call L_create_tinted_silhouette
    add esp, 20
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_red], eax

    push ebx
    push 0
    call _ReleaseDC@8

.L_scs_done:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    pop ebx
    ret

# ==============================================================================
# 12. void _update_capture_animation(void)
# ==============================================================================
.globl _update_capture_animation
.def _update_capture_animation; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _update_capture_animation] Maquina de estados da captura (60 FPS): arremesso, feixe, balanco, fisica x87 de estilhacos e SFX de captura
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_update_capture_animation:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    # Locals:
    # [ebp-128] char buf[128]
    # [ebp-132] float dx
    # [ebp-136] float dy
    # [ebp-140] float nx
    # [ebp-144] float ny
    # [ebp-148] float spd
    # [ebp-152] float side
    # [ebp-156] int tmp_int
    # [ebp-160] int origin_x
    # [ebp-164] int origin_y
    sub esp, 164

    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    je .L_uca_ret

    inc DWORD PTR [_g_ctx + CTX_capture_timer]
    mov eax, DWORD PTR [_g_ctx + CTX_capture_phase]
    mov ecx, DWORD PTR [_g_ctx + CTX_capture_timer]

    cmp eax, CAP_PHASE_THROW
    je .L_uca_throw
    cmp eax, CAP_PHASE_BEAM_EXTEND
    je .L_uca_beam_ext
    cmp eax, CAP_PHASE_SILHOUETTE_DISSOLVE
    je .L_uca_dissolve
    cmp eax, CAP_PHASE_BEAM_RETRACT
    je .L_uca_beam_ret
    cmp eax, CAP_PHASE_CLOSE
    je .L_uca_close
    cmp eax, CAP_PHASE_WOBBLE
    je .L_uca_wobble
    cmp eax, CAP_PHASE_SUCCESS
    je .L_uca_success
    cmp eax, CAP_PHASE_FAIL_RED_BEAM
    je .L_uca_fail_red
    cmp eax, CAP_PHASE_FAIL_SHATTER
    je .L_uca_fail_shatter
    jmp .L_uca_ret

.L_uca_throw:
    cmp ecx, 24
    jl .L_uca_ret
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_BEAM_EXTEND
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    jmp .L_uca_ret

.L_uca_beam_ext:
    cmp ecx, 18
    jl .L_uca_ret
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_SILHOUETTE_DISSOLVE
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    jmp .L_uca_ret

.L_uca_dissolve:
    cmp ecx, 34
    jl .L_uca_ret
    mov DWORD PTR [_g_ctx + CTX_capture_enemy_hidden], 1
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_BEAM_RETRACT
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    jmp .L_uca_ret

.L_uca_beam_ret:
    cmp ecx, 18
    jl .L_uca_ret
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_CLOSE
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    jmp .L_uca_ret

.L_uca_close:
    cmp ecx, 14
    jl .L_uca_ret
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_WOBBLE
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    mov DWORD PTR [_g_ctx + CTX_capture_wobble_count], 0
    jmp .L_uca_ret

.L_uca_wobble:
    mov eax, ecx
    cdq
    mov ebx, 24
    idiv ebx                            # eax = cycle = timer / 24
    mov edx, 2
    cmp DWORD PTR [_g_ctx + CTX_capture_will_succeed], 0
    je .L_uca_wob_chk
    mov edx, 3
.L_uca_wob_chk:
    cmp eax, edx
    jl .L_uca_ret

    cmp DWORD PTR [_g_ctx + CTX_capture_will_succeed], 0
    je .L_uca_wob_fail
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_SUCCESS
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    push SFX_CAPTURE_SUCCESS
    call _play_sfx
    add esp, 4
    jmp .L_uca_ret

.L_uca_wob_fail:
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_FAIL_RED_BEAM
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    jmp .L_uca_ret

.L_uca_success:
    cmp ecx, 38
    jl .L_uca_ret

    mov DWORD PTR [_g_ctx + CTX_capture_active], 0
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_NONE
    mov DWORD PTR [_g_ctx + CTX_capture_enemy_hidden], 1

    xor ebx, ebx                        # added = 0
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    cmp eax, MAX_TEAM
    jge .L_uca_succ_msgs

    lea edx, [eax + 1]
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], edx

    imul edx, eax, PKMN_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_TEAM + edx]
    mov esi, OFFSET FLAT:_g_ctx + CTX_enemy
    mov ecx, 183
    cld
    rep movsd

    imul edx, eax, CARE_SIZE
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_HUNGER], 65
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_HYGIENE], 65
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_AFFECTION], 65
    mov ebx, 1

.L_uca_succ_msgs:
    mov DWORD PTR [_g_ctx + CTX_captured], 1
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0

    push OFFSET FLAT:_g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET FLAT:L_fmt_cap_ok
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16

    test ebx, ebx
    jz .L_uca_succ_full

    push OFFSET FLAT:_g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET FLAT:L_fmt_cap_added
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16
    jmp .L_uca_succ_end

.L_uca_succ_full:
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_cap_full
    call _enqueue_message
    add esp, 16

.L_uca_succ_end:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE
    cmp DWORD PTR [_g_ctx + CTX_message_count], 0
    jle .L_uca_ret
    push OFFSET FLAT:_g_ctx + CTX_messages
    call _apply_message_effects
    add esp, 4
    jmp .L_uca_ret

.L_uca_fail_red:
    cmp ecx, 22
    jl .L_uca_ret

    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_FAIL_SHATTER
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0

    mov DWORD PTR [ebp - 160], 440      # origin_x
    mov DWORD PTR [ebp - 164], 258      # origin_y (270 - 12)

    mov eax, 510                        # enemy_x
    mov edx, 22                         # enemy_y
    mov ecx, DWORD PTR [_g_ctx + CTX_bg_type]
    cmp ecx, BG_FIELD
    je .L_uca_bg_field
    cmp ecx, BG_FOREST
    je .L_uca_bg_forest
    cmp ecx, BG_GYM
    je .L_uca_bg_gym
    jmp .L_uca_bg_ok
.L_uca_bg_field:
    mov eax, 444
    mov edx, 63
    jmp .L_uca_bg_ok
.L_uca_bg_forest:
    mov eax, 468
    mov edx, 60
    jmp .L_uca_bg_ok
.L_uca_bg_gym:
    mov eax, 495
    mov edx, 12
.L_uca_bg_ok:
    add eax, 90                         # enemy_cx
    add edx, 90                         # enemy_cy
    sub eax, 440                        # enemy_cx - origin_x
    sub edx, 258                        # enemy_cy - origin_y

    mov DWORD PTR [_g_ctx + CTX_capture_shard_count], 32

    mov DWORD PTR [ebp - 156], eax
    fild DWORD PTR [ebp - 156]
    fstp DWORD PTR [ebp - 132]          # dx

    mov DWORD PTR [ebp - 156], edx
    fild DWORD PTR [ebp - 156]
    fstp DWORD PTR [ebp - 136]          # dy

    # len = sqrt(dx*dx + dy*dy); if (len < 1.0f) len = 1.0f
    fld DWORD PTR [ebp - 132]
    fmul st(0), st(0)
    fld DWORD PTR [ebp - 136]
    fmul st(0), st(0)
    faddp st(1), st(0)
    fsqrt
    fcom DWORD PTR [L_flt_1_0]
    fnstsw ax
    test ah, 0x01                       # C0=1 => st(0) < 1.0f
    jz .L_uca_len_ok
    fstp st(0)
    fld DWORD PTR [L_flt_1_0]
.L_uca_len_ok:
    # st(0) = len
    # nx = -dy / len
    fld DWORD PTR [ebp - 136]
    fchs
    fdiv st(0), st(1)
    fstp DWORD PTR [ebp - 140]          # nx
    # ny = dx / len
    fld DWORD PTR [ebp - 132]
    fdivrp st(1), st(0)                 # st(0) = dx / len, pops len
    fstp DWORD PTR [ebp - 144]          # ny

    # Generate 32 shards
    xor esi, esi                        # i = 0
.L_uca_sh_loop:
    cmp esi, 32
    jge .L_uca_ret

    imul edi, esi, SHARD_SIZEOF
    add edi, OFFSET FLAT:_g_ctx + CTX_capture_shards

    # t = (float)i / 31.0f
    mov DWORD PTR [ebp - 156], esi
    fild DWORD PTR [ebp - 156]
    fdiv DWORD PTR [L_flt_31_0]         # st(0) = t

    # shard.x = origin_x + dx * t
    fld st(0)
    fmul DWORD PTR [ebp - 132]
    fiadd DWORD PTR [ebp - 160]
    fstp DWORD PTR [edi + SHARD_X]

    # shard.y = origin_y + dy * t
    fmul DWORD PTR [ebp - 136]
    fiadd DWORD PTR [ebp - 164]
    fstp DWORD PTR [edi + SHARD_Y]

    # side = (i % 2 == 0) ? 1.0f : -1.0f
    test esi, 1
    jnz .L_uca_side_neg
    mov eax, DWORD PTR [L_flt_1_0]
    jmp .L_uca_side_ok
.L_uca_side_neg:
    mov eax, DWORD PTR [L_flt_neg1_0]
.L_uca_side_ok:
    mov DWORD PTR [ebp - 152], eax

    # spd = 3.5f + (float)(rand() % 40) / 7.0f
    call _rand
    xor edx, edx
    mov ecx, 40
    div ecx
    mov DWORD PTR [ebp - 156], edx
    fild DWORD PTR [ebp - 156]
    fdiv DWORD PTR [L_flt_7_0]
    fadd DWORD PTR [L_flt_3_5]
    fstp DWORD PTR [ebp - 148]          # spd

    # vx = nx * side * spd + ((rand() % 20) - 10) * 0.2f
    call _rand
    xor edx, edx
    mov ecx, 20
    div ecx
    sub edx, 10
    mov DWORD PTR [ebp - 156], edx
    fild DWORD PTR [ebp - 156]
    fmul DWORD PTR [L_flt_0_2]
    fld DWORD PTR [ebp - 140]
    fmul DWORD PTR [ebp - 152]
    fmul DWORD PTR [ebp - 148]
    faddp st(1), st(0)
    fstp DWORD PTR [edi + SHARD_VX]

    # vy = ny * side * spd + ((rand() % 20) - 10) * 0.2f - 1.2f
    call _rand
    xor edx, edx
    mov ecx, 20
    div ecx
    sub edx, 10
    mov DWORD PTR [ebp - 156], edx
    fild DWORD PTR [ebp - 156]
    fmul DWORD PTR [L_flt_0_2]
    fsub DWORD PTR [L_flt_1_2]
    fld DWORD PTR [ebp - 144]
    fmul DWORD PTR [ebp - 152]
    fmul DWORD PTR [ebp - 148]
    faddp st(1), st(0)
    fstp DWORD PTR [edi + SHARD_VY]

    # rot = (float)(rand() % 360)
    call _rand
    xor edx, edx
    mov ecx, 360
    div ecx
    mov DWORD PTR [ebp - 156], edx
    fild DWORD PTR [ebp - 156]
    fstp DWORD PTR [edi + SHARD_ROT]

    # vrot = ((float)(rand() % 30) - 15.0f) * 0.15f
    call _rand
    xor edx, edx
    mov ecx, 30
    div ecx
    mov DWORD PTR [ebp - 156], edx
    fild DWORD PTR [ebp - 156]
    fsub DWORD PTR [L_flt_15_0]
    fmul DWORD PTR [L_flt_0_15]
    fstp DWORD PTR [edi + SHARD_VROT]

    # size = 4 + (rand() % 6)
    call _rand
    xor edx, edx
    mov ecx, 6
    div ecx
    add edx, 4
    mov DWORD PTR [edi + SHARD_SIZE], edx

    # shape = rand() % 3
    call _rand
    xor edx, edx
    mov ecx, 3
    div ecx
    mov DWORD PTR [edi + SHARD_SHAPE], edx

    inc esi
    jmp .L_uca_sh_loop

.L_uca_fail_shatter:
    cmp ecx, 32
    jl .L_uca_ret

    mov DWORD PTR [_g_ctx + CTX_capture_active], 0
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_NONE
    mov DWORD PTR [_g_ctx + CTX_capture_enemy_hidden], 0

    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0

    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_cap_shatter
    call _enqueue_message
    add esp, 16

    mov eax, DWORD PTR [_g_ctx + CTX_capture_fail_reaction]
    cmp eax, 0
    je .L_uca_react_angry
    cmp eax, 1
    je .L_uca_react_scared

    # Guard posture
    push OFFSET FLAT:_g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET FLAT:L_fmt_cap_guard
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16
    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16
    jmp .L_uca_shatter_end

.L_uca_react_angry:
    push OFFSET FLAT:_g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET FLAT:L_fmt_cap_angry
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16
    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16
    call _execute_enemy_turn
    jmp .L_uca_shatter_end

.L_uca_react_scared:
    push OFFSET FLAT:_g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET FLAT:L_fmt_cap_scared
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16
    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_fled], 1

.L_uca_shatter_end:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE
    cmp DWORD PTR [_g_ctx + CTX_message_count], 0
    jle .L_uca_ret
    push OFFSET FLAT:_g_ctx + CTX_messages
    call _apply_message_effects
    add esp, 4

.L_uca_ret:
    add esp, 164
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 13. void _execute_battle_menu_action(void)
# ==============================================================================
.globl _execute_battle_menu_action
.def _execute_battle_menu_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_battle_menu_action] Despacha a escolha do menu principal de batalha (Lutar, Mochila, Equipe, Fugir)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_battle_menu_action:
    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov eax, DWORD PTR [_g_ctx + CTX_battle_menu_cursor]
    cmp eax, 0
    je .L_ebma_fight
    cmp eax, 1
    je .L_ebma_bag
    cmp eax, 2
    je .L_ebma_team
    cmp eax, 3
    je .L_ebma_run
    ret

.L_ebma_fight:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MOVE_SELECT
    mov DWORD PTR [_g_ctx + CTX_hovered_move_idx], 0
    ret
.L_ebma_bag:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_BAG_MENU
    mov DWORD PTR [_g_ctx + CTX_hovered_bag_idx], 0
    ret
.L_ebma_team:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_TEAM_MENU
    mov DWORD PTR [_g_ctx + CTX_hovered_team_idx], 0
    ret
.L_ebma_run:
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    cmp DWORD PTR [_g_ctx + CTX_is_wild], 0
    je .L_ebma_no_flee

    mov DWORD PTR [_g_ctx + CTX_fled], 1
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_fled_ok
    call _enqueue_message
    add esp, 16
    jmp .L_ebma_show_msg

.L_ebma_no_flee:
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_no_flee
    call _enqueue_message
    add esp, 16

.L_ebma_show_msg:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE
    push OFFSET FLAT:_g_ctx + CTX_messages
    call _apply_message_effects
    add esp, 4
    ret

# ==============================================================================
# 14. void _execute_battle_move_action(int idx)
# ==============================================================================
.globl _execute_battle_move_action
.def _execute_battle_move_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_battle_move_action] Executa o golpe escolhido pelo jogador no submenu de ataques (consome PP e inicia turno)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_battle_move_action:
    push ebx
    mov ebx, DWORD PTR [esp + 8]        # idx
    cmp ebx, 4
    jne .L_ebmv_chk
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    pop ebx
    ret

.L_ebmv_chk:
    test ebx, ebx
    jl .L_ebmv_ret
    cmp ebx, DWORD PTR [_g_ctx + CTX_player + PKMN_NUM_MOVES]
    jge .L_ebmv_ret

    imul eax, ebx, MOVE_SIZE
    lea eax, [_g_ctx + CTX_player + PKMN_MOVES + eax]
    push DWORD PTR [_g_ctx + CTX_player + PKMN_LEVEL]
    push eax
    call _can_use_move
    add esp, 8
    test eax, eax
    jz .L_ebmv_ret

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    push ebx
    call _process_turn
    add esp, 4

.L_ebmv_ret:
    pop ebx
    ret

# ==============================================================================
# 15. void _execute_battle_bag_action(int idx)
# ==============================================================================
.globl _execute_battle_bag_action
.def _execute_battle_bag_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_battle_bag_action] Executa item usado na batalha (Pokebola para captura, Pocao de cura ou Revive)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_battle_bag_action:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    # [ebp-128] char msg_buf[128]
    sub esp, 128

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov eax, DWORD PTR [ebp + 8]        # idx
    cmp eax, 3
    je .L_ebbg_back
    cmp eax, ITEM_POKEBOLA
    je .L_ebbg_ball
    cmp eax, ITEM_POCAO
    je .L_ebbg_potion
    cmp eax, ITEM_REVIVE
    je .L_ebbg_revive
    jmp .L_ebbg_ret

.L_ebbg_back:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    jmp .L_ebbg_ret

.L_ebbg_ball:
    lea ebx, [_g_ctx + CTX_player_state + PS_BAG + (ITEM_POKEBOLA * ITEM_SIZE)]
    cmp DWORD PTR [ebx + ITEM_COUNT], 0
    jg .L_ebbg_ball_wild
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_no_balls
    call _enqueue_message
    add esp, 16
    jmp .L_ebbg_msg

.L_ebbg_ball_wild:
    cmp DWORD PTR [_g_ctx + CTX_is_wild], 0
    jne .L_ebbg_ball_throw
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_trainer_blk1
    call _enqueue_message
    add esp, 16
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_trainer_blk2
    call _enqueue_message
    add esp, 16
    jmp .L_ebbg_msg

.L_ebbg_ball_throw:
    dec DWORD PTR [ebx + ITEM_COUNT]
    call _start_capture_sequence
    jmp .L_ebbg_ret

.L_ebbg_potion:
    lea ebx, [_g_ctx + CTX_player_state + PS_BAG + (ITEM_POCAO * ITEM_SIZE)]
    cmp DWORD PTR [ebx + ITEM_COUNT], 0
    jg .L_ebbg_pot_hp
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_no_potions
    call _enqueue_message
    add esp, 16
    jmp .L_ebbg_msg

.L_ebbg_pot_hp:
    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]
    cmp eax, DWORD PTR [_g_ctx + CTX_player + PKMN_MAX_HP]
    jl .L_ebbg_pot_use
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_hp_full
    call _enqueue_message
    add esp, 16
    jmp .L_ebbg_msg

.L_ebbg_pot_use:
    dec DWORD PTR [ebx + ITEM_COUNT]
    push OFFSET FLAT:_g_ctx + CTX_player
    call _use_potion
    add esp, 4
    mov esi, eax                        # healed

    fild DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]
    fstp DWORD PTR [_g_ctx + CTX_player_display_hp]

    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0

    push esi
    push OFFSET FLAT:L_fmt_potion_used
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16

    call _execute_enemy_turn
    jmp .L_ebbg_msg

.L_ebbg_revive:
    lea ebx, [_g_ctx + CTX_player_state + PS_BAG + (ITEM_REVIVE * ITEM_SIZE)]
    cmp DWORD PTR [ebx + ITEM_COUNT], 0
    jg .L_ebbg_rev_find
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_no_revives
    call _enqueue_message
    add esp, 16
    jmp .L_ebbg_msg

.L_ebbg_rev_find:
    mov esi, -1                         # fainted_idx = -1
    xor ecx, ecx                        # k = 0
.L_ebbg_rev_loop:
    cmp ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge .L_ebbg_rev_found
    push ecx
    imul eax, ecx, PKMN_SIZE
    lea eax, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push eax
    call _is_fainted
    add esp, 4
    pop ecx
    test eax, eax
    jz .L_ebbg_rev_next
    mov esi, ecx
    jmp .L_ebbg_rev_found
.L_ebbg_rev_next:
    inc ecx
    jmp .L_ebbg_rev_loop

.L_ebbg_rev_found:
    test esi, esi
    jge .L_ebbg_rev_use
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    push 0
    push 0
    push 0
    push OFFSET FLAT:L_str_none_fainted
    call _enqueue_message
    add esp, 16
    jmp .L_ebbg_msg

.L_ebbg_rev_use:
    dec DWORD PTR [ebx + ITEM_COUNT]
    imul eax, esi, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push esi
    call _use_revive
    add esp, 4

    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0

    lea eax, [esi + PKMN_NAME]
    push eax
    push OFFSET FLAT:L_fmt_revived
    push 128
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp - 128]
    push eax
    call _enqueue_message
    add esp, 16

    call _execute_enemy_turn

.L_ebbg_msg:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MESSAGE
    cmp DWORD PTR [_g_ctx + CTX_message_count], 0
    jle .L_ebbg_ret
    push OFFSET FLAT:_g_ctx + CTX_messages
    call _apply_message_effects
    add esp, 4

.L_ebbg_ret:
    add esp, 128
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 16. int _roll_wild_grass_pokemon(void)
# ==============================================================================
.globl _roll_wild_grass_pokemon
.def _roll_wild_grass_pokemon; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _roll_wild_grass_pokemon] Sorteia especie e nivel de Lolomon selvagem ao caminhar na grama alta do Bosque
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_roll_wild_grass_pokemon:
    call _rand
    xor edx, edx
    mov ecx, 20
    div ecx
    mov eax, DWORD PTR [L_wild_table + edx * 4]
    ret

# ==============================================================================
# 17. void _execute_start_overworld_battle_ptr(const Pokemon* enemy1,
#                                              const Pokemon* enemy2_opt,
#                                              int bg_type, int is_wild,
#                                              int battle_tag)
# ==============================================================================
.globl _execute_start_overworld_battle_ptr
.globl _execute_start_overworld_battle
.def _execute_start_overworld_battle_ptr; .scl 2; .type 32; .endef
.def _execute_start_overworld_battle; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_start_overworld_battle] Prepara contexto da batalha disparada a partir do Overworld (selvagem, treinador ou Giralolo)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_start_overworld_battle:
_execute_start_overworld_battle_ptr:
    push ebx
    push esi
    push edi

    # Ensure active_idx points to a healthy creature if current is fainted
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    imul eax, eax, PKMN_SIZE
    lea eax, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push eax
    call _is_fainted
    add esp, 4
    test eax, eax
    jz .L_esob_active_ok

    xor ebx, ebx
.L_esob_find:
    cmp ebx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge .L_esob_active_ok
    imul eax, ebx, PKMN_SIZE
    lea eax, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push eax
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz .L_esob_fnext
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], ebx
    jmp .L_esob_active_ok
.L_esob_fnext:
    inc ebx
    jmp .L_esob_find

.L_esob_active_ok:
    # g_ctx.player = g_ctx.player_state.team[active_idx]
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    mov edi, OFFSET FLAT:_g_ctx + CTX_player
    mov ecx, 183
    cld
    rep movsd

    # g_ctx.enemy = *enemy1
    mov esi, DWORD PTR [esp + 16]       # enemy1
    mov edi, OFFSET FLAT:_g_ctx + CTX_enemy
    mov ecx, 183
    cld
    rep movsd

    mov DWORD PTR [_g_ctx + CTX_enemy_queue_count], 0
    mov esi, DWORD PTR [esp + 20]       # enemy2_opt
    test esi, esi
    jz .L_esob_no_e2
    mov edi, OFFSET FLAT:_g_ctx + CTX_enemy_queue
    mov ecx, 183
    cld
    rep movsd
    mov DWORD PTR [_g_ctx + CTX_enemy_queue_count], 1

.L_esob_no_e2:
    mov eax, DWORD PTR [esp + 24]       # bg_type
    mov DWORD PTR [_g_ctx + CTX_bg_type], eax
    mov eax, DWORD PTR [esp + 28]       # is_wild
    mov DWORD PTR [_g_ctx + CTX_is_wild], eax
    mov eax, DWORD PTR [esp + 32]       # battle_tag
    mov DWORD PTR [_g_ctx + CTX_active_battle_tag], eax

    mov DWORD PTR [_g_ctx + CTX_captured], 0
    mov DWORD PTR [_g_ctx + CTX_fled], 0

    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_AGILITY]
    mov DWORD PTR [_g_ctx + CTX_player + PKMN_BATTLE_AGILITY], eax
    mov eax, DWORD PTR [_g_ctx + CTX_enemy + PKMN_AGILITY]
    mov DWORD PTR [_g_ctx + CTX_enemy + PKMN_BATTLE_AGILITY], eax

    fild DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]
    fstp DWORD PTR [_g_ctx + CTX_player_display_hp]
    fild DWORD PTR [_g_ctx + CTX_enemy + PKMN_CURRENT_HP]
    fstp DWORD PTR [_g_ctx + CTX_enemy_display_hp]

    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_INTRO
    mov DWORD PTR [_g_ctx + CTX_hovered_move_idx], 0
    mov DWORD PTR [_g_ctx + CTX_message_count], 0
    mov DWORD PTR [_g_ctx + CTX_current_message_idx], 0
    mov DWORD PTR [_g_ctx + CTX_anim_active], 0
    mov DWORD PTR [_g_ctx + CTX_shake_timer], 0
    mov DWORD PTR [_g_ctx + CTX_battle_over_timer], 0
    mov DWORD PTR [_g_ctx + CTX_capture_active], 0
    mov DWORD PTR [_g_ctx + CTX_capture_phase], CAP_PHASE_NONE
    mov DWORD PTR [_g_ctx + CTX_capture_timer], 0
    mov DWORD PTR [_g_ctx + CTX_capture_enemy_hidden], 0
    mov DWORD PTR [_g_ctx + CTX_capture_shard_count], 0

    mov eax, DWORD PTR [_g_ctx + CTX_enemy_silhouette_black]
    test eax, eax
    jz .L_esob_d2
    push eax
    call _DeleteObject@4
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_black], 0
.L_esob_d2:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan]
    test eax, eax
    jz .L_esob_d3
    push eax
    call _DeleteObject@4
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan], 0
.L_esob_d3:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_silhouette_red]
    test eax, eax
    jz .L_esob_trans
    push eax
    call _DeleteObject@4
    mov DWORD PTR [_g_ctx + CTX_enemy_silhouette_red], 0

.L_esob_trans:
    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 1
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 20
    mov DWORD PTR [_g_ctx + CTX_map_transition_dir], -1

    call _reload_battle_sprites

    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_BATTLE

    pop edi
    pop esi
    pop ebx
    ret

# ==============================================================================
# 18. void _start_overworld_battle_ptr(const Pokemon* enemy1,
#                                      const Pokemon* enemy2_opt,
#                                      int bg_type, int is_wild, int battle_tag)
#     (alias: _start_overworld_battle)
# ==============================================================================
.globl _start_overworld_battle_ptr
.def _start_overworld_battle_ptr; .scl 2; .type 32; .endef
.globl _start_overworld_battle
.def _start_overworld_battle; .scl 2; .type 32; .endef
_start_overworld_battle_ptr:
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _start_overworld_battle] Inicia transicao visual (shutter) do mapa Overworld para a tela de combate
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_start_overworld_battle:
    push esi
    push edi

    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 0
    mov DWORD PTR [_g_ctx + CTX_battle_transition_pending], 1

    mov esi, DWORD PTR [esp + 12]       # enemy1
    mov edi, OFFSET FLAT:_g_ctx + CTX_pending_enemy1
    mov ecx, 183
    cld
    rep movsd

    mov esi, DWORD PTR [esp + 16]       # enemy2_opt
    test esi, esi
    jz .L_sob_no_e2
    mov edi, OFFSET FLAT:_g_ctx + CTX_pending_enemy2
    mov ecx, 183
    cld
    rep movsd
    mov DWORD PTR [_g_ctx + CTX_pending_has_enemy2], 1
    jmp .L_sob_rest
.L_sob_no_e2:
    mov DWORD PTR [_g_ctx + CTX_pending_has_enemy2], 0

.L_sob_rest:
    mov eax, DWORD PTR [esp + 20]       # bg_type
    mov DWORD PTR [_g_ctx + CTX_pending_bg], eax
    mov eax, DWORD PTR [esp + 24]       # is_wild
    mov DWORD PTR [_g_ctx + CTX_pending_is_wild], eax
    mov eax, DWORD PTR [esp + 28]       # battle_tag
    mov DWORD PTR [_g_ctx + CTX_pending_battle_tag], eax

    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 1
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_dir], 1

    pop edi
    pop esi
    ret

# ==============================================================================
# 19. void _launch_pending_overworld_battle(int pending_type)
# ==============================================================================
.globl _launch_pending_overworld_battle
.def _launch_pending_overworld_battle; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _launch_pending_overworld_battle] Conclui transicao e entra efetivamente no modo de combate ativo
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_launch_pending_overworld_battle:
    push ebp
    mov ebp, esp
    push ebx
    # Locals:
    # [ebp-732]  Pokemon e1 (732 B)
    # [ebp-1464] Pokemon e2 (732 B)
    sub esp, 1464

    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE

    mov eax, DWORD PTR [ebp + 8]
    cmp eax, 1
    je .L_lpob_1
    cmp eax, 2
    je .L_lpob_2
    cmp eax, 3
    je .L_lpob_3
    cmp eax, 4
    je .L_lpob_4
    cmp eax, 5
    je .L_lpob_5
    cmp eax, 6
    je .L_lpob_6
    cmp eax, 7
    je .L_lpob_7
    jmp .L_lpob_ret

.L_lpob_1:
    call _roll_wild_grass_pokemon
    mov ebx, eax
    call _rand
    and eax, 1
    add eax, 5
    push eax
    push ebx
    lea eax, [ebp - 732]
    push eax
    call _create_creature_by_id
    add esp, 12

    push 1                              # battle_tag
    push 1                              # is_wild
    push BG_FOREST
    push 0
    lea eax, [ebp - 732]
    push eax
    call _start_overworld_battle_ptr
    add esp, 20
    jmp .L_lpob_ret

.L_lpob_2:
    call _rand
    and eax, 1
    add eax, 7                          # 7 (Rosaldo) or 8 (Nimbus)
    push 5
    push eax
    lea eax, [ebp - 732]
    push eax
    call _create_creature_by_id
    add esp, 12

    push 2
    push 0
    push BG_FOREST
    push 0
    lea eax, [ebp - 732]
    push eax
    call _start_overworld_battle_ptr
    add esp, 20
    jmp .L_lpob_ret

.L_lpob_3:
    push 6
    push 9                              # Rocky
    lea eax, [ebp - 732]
    push eax
    call _create_creature_by_id
    add esp, 12

    push 3
    push 0
    push BG_GYM
    push 0
    lea eax, [ebp - 732]
    push eax
    call _start_overworld_battle_ptr
    add esp, 20
    jmp .L_lpob_ret

.L_lpob_4:
    push 7
    push 9                              # Rocky
    lea eax, [ebp - 732]
    push eax
    call _create_creature_by_id
    add esp, 12

    push 4
    push 0
    push BG_GYM
    push 0
    lea eax, [ebp - 732]
    push eax
    call _start_overworld_battle_ptr
    add esp, 20
    jmp .L_lpob_ret

.L_lpob_5:
    push 8
    push 9                              # Rocky Nv 8
    lea eax, [ebp - 732]
    push eax
    call _create_creature_by_id
    add esp, 12

    push 9
    push 10                             # Richterino Nv 9
    lea eax, [ebp - 1464]
    push eax
    call _create_creature_by_id
    add esp, 12

    push 5
    push 0
    push BG_GYM
    lea eax, [ebp - 1464]
    push eax
    lea eax, [ebp - 732]
    push eax
    call _start_overworld_battle_ptr
    add esp, 20
    jmp .L_lpob_ret

.L_lpob_6:
    call _rand
    and eax, 1
    add eax, 2                          # 2 (Lavitite) or 3 (Tubarina)
    mov ebx, eax
    push 6
    push ebx
    lea eax, [ebp - 732]
    push eax
    call _create_creature_by_id
    add esp, 12

    mov edx, BG_LAKE
    cmp ebx, 2
    jne .L_lpob_6_bg
    mov edx, BG_MOUNTAIN
.L_lpob_6_bg:
    push 6
    push 0
    push edx
    push 0
    lea eax, [ebp - 732]
    push eax
    call _start_overworld_battle_ptr
    add esp, 20
    jmp .L_lpob_ret

.L_lpob_7:
    push 13
    push 6                              # Giralolo Nv 13
    lea eax, [ebp - 732]
    push eax
    call _create_creature_by_id
    add esp, 12

    push 7
    push 1
    push BG_CAVE
    push 0
    lea eax, [ebp - 732]
    push eax
    call _start_overworld_battle_ptr
    add esp, 20

.L_lpob_ret:
    add esp, 1464
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 20. void _finish_battle_and_exit(void)
# ==============================================================================
.globl _finish_battle_and_exit
.def _finish_battle_and_exit; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _finish_battle_and_exit] Encerra batalha, restaura estado da equipe, retorna ao Overworld e atualiza musica (BGM)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_finish_battle_and_exit:
    push ebx
    push esi
    push edi

    call _sync_active_pokemon_to_team

    # Check if all team members are fainted
    mov ebx, 1                          # all_dead = 1
    xor esi, esi
.L_fbe_dead_loop:
    cmp esi, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge .L_fbe_dead_done
    imul eax, esi, PKMN_SIZE
    lea eax, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push eax
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz .L_fbe_dead_next
    xor ebx, ebx
    jmp .L_fbe_dead_done
.L_fbe_dead_next:
    inc esi
    jmp .L_fbe_dead_loop

.L_fbe_dead_done:
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD

    # Mild care_stats decay after battle (floor = 15)
    xor esi, esi
.L_fbe_care_loop:
    cmp esi, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge .L_fbe_care_done
    cmp esi, MAX_TEAM
    jge .L_fbe_care_done

    imul edx, esi, CARE_SIZE
    lea edi, [_g_ctx + CTX_care_stats + edx]

    mov eax, DWORD PTR [edi + CARE_HUNGER]
    sub eax, 4
    cmp eax, 15
    jge .L_fbe_c1
    mov eax, 15
.L_fbe_c1:
    mov DWORD PTR [edi + CARE_HUNGER], eax

    mov eax, DWORD PTR [edi + CARE_HYGIENE]
    sub eax, 3
    cmp eax, 15
    jge .L_fbe_c2
    mov eax, 15
.L_fbe_c2:
    mov DWORD PTR [edi + CARE_HYGIENE], eax

    mov eax, DWORD PTR [edi + CARE_AFFECTION]
    sub eax, 2
    cmp eax, 15
    jge .L_fbe_c3
    mov eax, 15
.L_fbe_c3:
    mov DWORD PTR [edi + CARE_AFFECTION], eax

    inc esi
    jmp .L_fbe_care_loop

.L_fbe_care_done:
    test ebx, ebx
    jz .L_fbe_not_dead

    # Blackout: heal team and return to MAP_QUARTO
    push OFFSET FLAT:_g_ctx + CTX_player_state
    call _heal_player_team
    add esp, 4

    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], 0
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jle .L_fbe_bo_pos
    mov esi, OFFSET FLAT:_g_ctx + CTX_player_state + PS_TEAM
    mov edi, OFFSET FLAT:_g_ctx + CTX_player
    mov ecx, 183
    cld
    rep movsd

.L_fbe_bo_pos:
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_QUARTO
    mov DWORD PTR [_g_ctx + CTX_player_tx], 15
    mov DWORD PTR [_g_ctx + CTX_player_ty], 7
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_LEFT
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 220

    push 255
    push OFFSET FLAT:L_str_blackout
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _strncpy
    add esp, 12
    mov BYTE PTR [_g_ctx + CTX_ovw_dialog + 255], 0

    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker], 3
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_fbe_finish

.L_fbe_not_dead:
    cmp DWORD PTR [_g_ctx + CTX_captured], 0
    jne .L_fbe_won
    push OFFSET FLAT:_g_ctx + CTX_enemy
    call _is_fainted
    add esp, 4
    test eax, eax
    jz .L_fbe_no_dialog

.L_fbe_won:
    mov eax, DWORD PTR [_g_ctx + CTX_active_battle_tag]
    cmp eax, 7
    je .L_fbe_tag7
    cmp eax, 2
    je .L_fbe_tag2
    cmp eax, 3
    je .L_fbe_tag3
    cmp eax, 4
    je .L_fbe_tag4
    cmp eax, 5
    je .L_fbe_tag5
    cmp eax, 6
    je .L_fbe_tag6
    jmp .L_fbe_no_dialog

.L_fbe_tag7:
    cmp DWORD PTR [_g_ctx + CTX_captured], 0
    je .L_fbe_tag7_def
    mov DWORD PTR [_g_ctx + CTX_giralolo_done], 1
    mov eax, OFFSET FLAT:L_str_gira_cap
    jmp .L_fbe_tag7_set
.L_fbe_tag7_def:
    mov eax, OFFSET FLAT:L_str_gira_def
.L_fbe_tag7_set:
    push 255
    push eax
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _strncpy
    add esp, 12
    mov BYTE PTR [_g_ctx + CTX_ovw_dialog + 255], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_fbe_finish

.L_fbe_tag2:
    mov DWORD PTR [_g_ctx + CTX_fixed_bosque_done], 1
    add DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS], 60
    mov eax, OFFSET FLAT:L_str_tag2_win
    jmp .L_fbe_set_dlg

.L_fbe_tag3:
    mov DWORD PTR [_g_ctx + CTX_gym_trainer1_done], 1
    add DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS], 80
    mov eax, OFFSET FLAT:L_str_tag3_win
    jmp .L_fbe_set_dlg

.L_fbe_tag4:
    mov DWORD PTR [_g_ctx + CTX_gym_trainer2_done], 1
    add DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS], 80
    mov eax, OFFSET FLAT:L_str_tag4_win
    jmp .L_fbe_set_dlg

.L_fbe_tag5:
    mov DWORD PTR [_g_ctx + CTX_gym_leader_defeated], 1
    mov DWORD PTR [_g_ctx + CTX_has_earth_badge], 1
    add DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS], 250
    mov eax, OFFSET FLAT:L_str_tag5_win
    jmp .L_fbe_set_dlg

.L_fbe_tag6:
    add DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS], 60
    mov eax, OFFSET FLAT:L_str_tag6_win

.L_fbe_set_dlg:
    push 255
    push eax
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _strncpy
    add esp, 12
    mov BYTE PTR [_g_ctx + CTX_ovw_dialog + 255], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_fbe_finish

.L_fbe_no_dialog:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE

.L_fbe_finish:
    mov DWORD PTR [_g_ctx + CTX_active_battle_tag], 0

    # Inline sync_player_screen_pos()
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    imul eax, eax, TILE_SIZE
    push eax
    fild DWORD PTR [esp]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_x]
    pop eax

    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    imul eax, eax, TILE_SIZE
    sub eax, 16
    push eax
    fild DWORD PTR [esp]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_y]
    pop eax

    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_move_step_frame], 0

    pop edi
    pop esi
    pop ebx
    ret
