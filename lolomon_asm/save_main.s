# ==================== INDICE DE BLOCOS: save_main.s ====================
# Modulo: Persistencia Atomica (Save/Load), Window Procedure (stdcall), Loop 60 FPS e Entrada _main
# Navegacao rapida: cada intervalo abaixo aponta o bloco responsavel no codigo.
# ------------------------------------------------------------------------------
#  Linhas   249 a   275 | _init_default_care_stats: Inicializa estatisticas padrao do sistema Cuidar (fome, felicidade, energia) dos Lolomons
#  Linhas   277 a   301 | _get_total_play_seconds: Calcula tempo total jogado em segundos somando tempo salvo + sessao atual (GetTickCount)
#  Linhas   303 a   338 | _format_play_time: Formata tempo de jogo em string HH:MM:SS para o Perfil e Save
#  Linhas   340 a   395 | _resolve_save_path: Monta caminho completo do arquivo lolomon_save.dat na pasta do executavel
#  Linhas   397 a   458 | _does_save_file_exist: Verifica no sistema de arquivos se ja existe um save valido (habilita botao Continuar)
#  Linhas   460 a   675 | _save_game_to_file: Gravacao atomica do save: Stack Probing de 4 KB, copia rapida via rep movsd, grava .tmp e MoveFileExA
#  Linhas   677 a   879 | _load_game_from_file: Leitura e validacao de magic/versao do lolomon_save.dat restaurando estado completo na memoria
#  Linhas   881 a  2226 | _WndProc@16: Window Procedure Win32 (convencao stdcall, ret 16): processa teclado, mouse, timer 60 FPS e pintura
#  Linhas  2228 a  2599 | _run_main_window_loop: Loop principal de mensagens Win32 com renderizacao a 60 FPS e Double Buffering (sem flickering)
#  Linhas  2601 a  2664 | _run_gui_game: Cria janela principal, inicializa audio/video, verifica save e entrega controle ao loop principal
#  Linhas  2666 a  2684 | _main: Ponto de entrada do executavel: inicializa semente aleatoria (srand) e chama _run_gui_game
# ==================== FIM DO INDICE ====================

# ==============================================================================
# save_main.s — Phase 8: Save/Load V5, WndProc, Main 60-FPS Loop & Entry (IA-32)
# Pure GNU Assembler (.intel_syntax noprefix), mingw32 32-bit ABI
# ==============================================================================
.intel_syntax noprefix
.include "lolomon_defs.inc"

# ------------------------------------------------------------------------------
# External Symbols — CRT
# ------------------------------------------------------------------------------
.extern _memset
.extern _memcpy
.extern _snprintf
.extern _fopen
.extern _fread
.extern _fwrite
.extern _fflush
.extern _fclose
.extern _time
.extern _srand

# ------------------------------------------------------------------------------
# External Symbols — Win32 API (stdcall)
# ------------------------------------------------------------------------------
.extern _MoveFileExA@12
.extern _DeleteFileA@4
.extern _TrackMouseEvent@4
.extern _SetFocus@4
.extern _PostQuitMessage@4
.extern _DefWindowProcA@16
.extern _GetDC@4
.extern _ShowWindow@8
.extern _UpdateWindow@4
.extern _CreateCompatibleDC@4
.extern _CreateCompatibleBitmap@12
.extern _SelectObject@8
.extern _PeekMessageA@20
.extern _TranslateMessage@4
.extern _DispatchMessageA@4
.extern _BitBlt@36
.extern _Sleep@4
.extern _DeleteObject@4
.extern _DeleteDC@4
.extern _ReleaseDC@8

# ------------------------------------------------------------------------------
# External Symbols — Game Modules
# ------------------------------------------------------------------------------
.extern _init_player_state
.extern _create_rabito
.extern _is_fainted
.extern _play_sfx
.extern _update_bgm_for_current_mode
.extern _get_exe_rel_path
.extern _init_common_window_and_assets
.extern _cleanup_window_and_assets
.extern _advance_message
.extern _execute_battle_menu_action
.extern _execute_battle_move_action
.extern _execute_battle_bag_action
.extern _switch_player_active_pokemon
.extern _update_capture_animation
.extern _finish_battle_and_exit
.extern _execute_start_overworld_battle
.extern _sync_player_screen_pos
.extern _execute_title_screen_action
.extern _execute_character_select_action
.extern _execute_starter_select_action
.extern _trigger_overworld_interaction
.extern _execute_start_menu_action
.extern _execute_care_action
.extern _execute_pokecenter_action
.extern _learn_menu_handle_key
.extern _execute_release_pokemon
.extern _open_learn_menu
.extern _execute_bag_ovw_action
.extern _execute_save_menu_action
.extern _execute_exit_confirm_action
.extern _is_lab_cutscene_locking_input
.extern _move_overworld_player
.extern _update_overworld_movement
.extern _render_scene
.extern _render_shutter_transition
.extern _render_title_screen
.extern _render_character_select
.extern _render_starter_select
.extern _render_overworld_scene

# ==============================================================================
# Global BSS Data
# ==============================================================================
.section .bss
.p2align 4
.globl _g_ctx
_g_ctx:
    .space CTX_TOTAL_SIZE

.p2align 2
.globl _g_hwnd
_g_hwnd:
    .space 4

# ==============================================================================
# Read-Only Data
# ==============================================================================
.section .rdata,"dr"
L_save_default:     .asciz "savegame.bin"
L_fmt_playtime:     .asciz "%02dh %02dm %02ds"
L_fmt_str:          .asciz "%s"
L_fmt_tmp:          .asciz "%s.tmp"
L_mode_rb:          .asciz "rb"
L_mode_wb:          .asciz "wb"
L_msg_cant_release: .asciz "Voce nao pode libertar seu unico Lolomon!"

.p2align 2
L_flt_half:         .float 0.5
L_flt_20:           .float 20.0

# ==============================================================================
# Text Section
# ==============================================================================
.section .text

# ------------------------------------------------------------------------------
# Private GBA Key-Mapping Helpers (input: eax = WPARAM; output: eax = 0 or 1)
# Preserves ebx, ecx, edx, esi, edi, ebp.
# ------------------------------------------------------------------------------
L_is_gba_up:
    cmp eax, VK_UP
    je L_gba_yes
    cmp eax, 0x57                   # 'W'
    je L_gba_yes
    cmp eax, 0x77                   # 'w'
    je L_gba_yes
    xor eax, eax
    ret

L_is_gba_down:
    cmp eax, VK_DOWN
    je L_gba_yes
    cmp eax, 0x53                   # 'S'
    je L_gba_yes
    cmp eax, 0x73                   # 's'
    je L_gba_yes
    xor eax, eax
    ret

L_is_gba_left:
    cmp eax, VK_LEFT
    je L_gba_yes
    cmp eax, 0x41                   # 'A'
    je L_gba_yes
    cmp eax, 0x61                   # 'a'
    je L_gba_yes
    xor eax, eax
    ret

L_is_gba_right:
    cmp eax, VK_RIGHT
    je L_gba_yes
    cmp eax, 0x44                   # 'D'
    je L_gba_yes
    cmp eax, 0x64                   # 'd'
    je L_gba_yes
    xor eax, eax
    ret

L_is_gba_btn_a:
    cmp eax, 0x5A                   # 'Z'
    je L_gba_yes
    cmp eax, 0x7A                   # 'z'
    je L_gba_yes
    cmp eax, 0x4A                   # 'J'
    je L_gba_yes
    cmp eax, 0x6A                   # 'j'
    je L_gba_yes
    cmp eax, VK_SPACE
    je L_gba_yes
    cmp eax, VK_RETURN
    je L_gba_yes
    xor eax, eax
    ret

L_is_gba_btn_b:
    cmp eax, 0x58                   # 'X'
    je L_gba_yes
    cmp eax, 0x78                   # 'x'
    je L_gba_yes
    cmp eax, 0x4B                   # 'K'
    je L_gba_yes
    cmp eax, 0x6B                   # 'k'
    je L_gba_yes
    cmp eax, VK_ESCAPE
    je L_gba_yes
    cmp eax, VK_BACK
    je L_gba_yes
    xor eax, eax
    ret

L_is_gba_start:
    cmp eax, VK_RETURN
    je L_gba_yes
    cmp eax, 0x4D                   # 'M'
    je L_gba_yes
    cmp eax, 0x6D                   # 'm'
    je L_gba_yes
    xor eax, eax
    ret

L_is_gba_select:
    cmp eax, VK_TAB
    je L_gba_yes
    cmp eax, VK_SHIFT
    je L_gba_yes
    cmp eax, 0x4C                   # 'L'
    je L_gba_yes
    cmp eax, 0x6C                   # 'l'
    je L_gba_yes
    xor eax, eax
    ret

L_gba_yes:
    mov eax, 1
    ret

# ==============================================================================
# void init_default_care_stats(void)
# ==============================================================================
.globl _init_default_care_stats
.def _init_default_care_stats; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _init_default_care_stats] Inicializa estatisticas padrao do sistema Cuidar (fome, felicidade, energia) dos Lolomons
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_init_default_care_stats:
    lea edx, [_g_ctx + CTX_care_stats]
    mov ecx, MAX_TEAM
L_care_init_loop:
    mov DWORD PTR [edx + CARE_HUNGER], 65
    mov DWORD PTR [edx + CARE_HYGIENE], 65
    mov DWORD PTR [edx + CARE_AFFECTION], 65
    add edx, CARE_SIZE
    dec ecx
    jnz L_care_init_loop

    xor eax, eax
    mov DWORD PTR [_g_ctx + CTX_care_mon_idx], eax
    mov DWORD PTR [_g_ctx + CTX_care_cursor], eax
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], eax
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], eax
    mov DWORD PTR [_g_ctx + CTX_care_step_accum], eax
    mov BYTE PTR [_g_ctx + CTX_care_feedback], al
    ret

# ==============================================================================
# unsigned long get_total_play_seconds(void)
# ==============================================================================
.globl _get_total_play_seconds
.def _get_total_play_seconds; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_total_play_seconds] Calcula tempo total jogado em segundos somando tempo salvo + sessao atual (GetTickCount)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_total_play_seconds:
    push 0
    call _time
    add esp, 4

    mov edx, DWORD PTR [_g_ctx + CTX_session_start_time]
    test edx, edx
    jle L_play_sec_no_elapsed
    cmp eax, edx
    jle L_play_sec_no_elapsed
    sub eax, edx
    jmp L_play_sec_add
L_play_sec_no_elapsed:
    xor eax, eax
L_play_sec_add:
    add eax, DWORD PTR [_g_ctx + CTX_total_play_time_seconds]
    ret

# ==============================================================================
# void format_play_time(char* out_buf, size_t buf_size)
# ==============================================================================
.globl _format_play_time
.def _format_play_time; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _format_play_time] Formata tempo de jogo em string HH:MM:SS para o Perfil e Save
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_format_play_time:
    push ebp
    mov ebp, esp
    push ebx

    call _get_total_play_seconds
    xor edx, edx
    mov ecx, 3600
    div ecx                         # eax = h, edx = rem
    mov ebx, eax                    # ebx = h

    mov eax, edx
    xor edx, edx
    mov ecx, 60
    div ecx                         # eax = m, edx = s

    push edx                        # s
    push eax                        # m
    push ebx                        # h
    push OFFSET L_fmt_playtime
    push DWORD PTR [ebp + 12]       # buf_size
    push DWORD PTR [ebp + 8]        # out_buf
    call _snprintf
    add esp, 24

    pop ebx
    pop ebp
    ret

# ==============================================================================
# void resolve_save_path(const char* filename, char* out, size_t out_sz)
# ==============================================================================
.globl _resolve_save_path
.def _resolve_save_path; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _resolve_save_path] Monta caminho completo do arquivo lolomon_save.dat na pasta do executavel
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_resolve_save_path:
    push ebp
    mov ebp, esp
    push esi

    mov esi, DWORD PTR [ebp + 8]    # filename
    test esi, esi
    jz L_res_use_rel

    mov edx, esi
L_res_scan:
    mov al, BYTE PTR [edx]
    test al, al
    jz L_res_use_rel
    cmp al, 0x5C                    # '\\'
    je L_res_is_abs
    cmp al, 0x2F                    # '/'
    je L_res_is_abs
    cmp al, 0x3A                    # ':'
    je L_res_is_abs
    inc edx
    jmp L_res_scan

L_res_is_abs:
    push esi
    push OFFSET L_fmt_str
    push DWORD PTR [ebp + 16]       # out_sz
    push DWORD PTR [ebp + 12]       # out
    call _snprintf
    add esp, 16
    jmp L_res_done

L_res_use_rel:
    mov eax, esi
    test eax, eax
    jnz L_res_has_name
    lea eax, [L_save_default]
L_res_has_name:
    push DWORD PTR [ebp + 16]       # out_sz
    push DWORD PTR [ebp + 12]       # out
    push eax
    call _get_exe_rel_path
    add esp, 12

L_res_done:
    pop esi
    pop ebp
    ret

# ==============================================================================
# int does_save_file_exist(const char* filename)
# ==============================================================================
.globl _does_save_file_exist
.def _does_save_file_exist; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _does_save_file_exist] Verifica no sistema de arquivos se ja existe um save valido (habilita botao Continuar)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_does_save_file_exist:
    push ebp
    mov ebp, esp
    push ebx
    sub esp, 272                    # [ebp-268]=full[264], [ebp-272]=magic[4]

    push MAX_PATH
    lea eax, [ebp - 268]
    push eax
    push DWORD PTR [ebp + 8]
    call _resolve_save_path
    add esp, 12

    push OFFSET L_mode_rb
    lea eax, [ebp - 268]
    push eax
    call _fopen
    add esp, 8
    test eax, eax
    jz L_dse_false

    mov ebx, eax                    # ebx = FILE*
    push ebx
    push 4
    push 1
    lea eax, [ebp - 272]
    push eax
    call _fread
    add esp, 16

    push eax                        # save r
    push ebx
    call _fclose
    add esp, 4
    pop eax                         # restore r

    cmp eax, 4
    jne L_dse_false
    cmp DWORD PTR [ebp - 272], SAVE_MAGIC_U32
    jne L_dse_false
    mov eax, 1
    jmp L_dse_ret

L_dse_false:
    xor eax, eax
L_dse_ret:
    add esp, 272
    pop ebx
    pop ebp
    ret

# ==============================================================================
# int save_game_to_file(const char* filename)
# Stack layout (below saved ebx/esi/edi at [ebp-4..-12]):
#   [ebp - 280]   = full[264]
#   [ebp - 548]   = tmp[268]
#   [ebp - 5404]  = data (SAVE_SIZE = 4856)
# ==============================================================================
.globl _save_game_to_file
.def _save_game_to_file; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _save_game_to_file] Gravacao atomica do save: Stack Probing de 4 KB, copia rapida via rep movsd, grava .tmp e MoveFileExA
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_save_game_to_file:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    # Probe stack pages safely (> 4096 bytes)
    sub esp, 4096
    mov DWORD PTR [esp], 0
    sub esp, 1312                   # total 5408 bytes (esp = ebp - 5420)
    mov DWORD PTR [esp], 0

    # resolve_save_path(filename, full, MAX_PATH)
    push MAX_PATH
    lea eax, [ebp - 280]
    push eax
    push DWORD PTR [ebp + 8]
    call _resolve_save_path
    add esp, 12

    # snprintf(tmp, MAX_PATH + 8, "%s.tmp", full)
    lea eax, [ebp - 280]
    push eax
    push OFFSET L_fmt_tmp
    push (MAX_PATH + 8)
    lea eax, [ebp - 548]
    push eax
    call _snprintf
    add esp, 16

    # Sync active Pokemon to team if valid
    mov ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    test ecx, ecx
    jle L_save_skip_sync
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    test eax, eax
    js L_save_skip_sync
    cmp eax, ecx
    jge L_save_skip_sync

    imul eax, eax, PKMN_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    lea esi, [_g_ctx + CTX_player]
    mov ecx, (PKMN_SIZE / 4)
    rep movsd

L_save_skip_sync:
    # memset(&data, 0, SAVE_SIZE)
    lea edi, [ebp - 5404]
    push SAVE_SIZE
    push 0
    push edi
    call _memset
    add esp, 12

    # Populate SaveGameData V5
    lea edi, [ebp - 5404]
    mov DWORD PTR [edi + SAVE_MAGIC], SAVE_MAGIC_U32
    mov DWORD PTR [edi + SAVE_VERSION_OFF], SAVE_VERSION

    call _get_total_play_seconds
    mov DWORD PTR [edi + SAVE_TOTAL_PLAY_TIME_SECONDS], eax

    mov eax, DWORD PTR [_g_ctx + CTX_current_map]
    mov DWORD PTR [edi + SAVE_CURRENT_MAP], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    mov DWORD PTR [edi + SAVE_PLAYER_TX], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    mov DWORD PTR [edi + SAVE_PLAYER_TY], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_dir]
    mov DWORD PTR [edi + SAVE_PLAYER_DIR], eax
    mov eax, DWORD PTR [_g_ctx + CTX_fixed_bosque_done]
    mov DWORD PTR [edi + SAVE_FIXED_BOSQUE_DONE], eax
    mov eax, DWORD PTR [_g_ctx + CTX_gym_trainer1_done]
    mov DWORD PTR [edi + SAVE_GYM_TRAINER1_DONE], eax
    mov eax, DWORD PTR [_g_ctx + CTX_gym_trainer2_done]
    mov DWORD PTR [edi + SAVE_GYM_TRAINER2_DONE], eax
    mov eax, DWORD PTR [_g_ctx + CTX_gym_leader_defeated]
    mov DWORD PTR [edi + SAVE_GYM_LEADER_DEFEATED], eax
    mov eax, DWORD PTR [_g_ctx + CTX_has_earth_badge]
    mov DWORD PTR [edi + SAVE_HAS_EARTH_BADGE], eax

    # Copy player_state (PS_SIZE = 4728)
    push PS_SIZE
    push OFFSET _g_ctx + CTX_player_state
    lea eax, [edi + SAVE_PLAYER_STATE]
    push eax
    call _memcpy
    add esp, 12

    mov eax, DWORD PTR [_g_ctx + CTX_player_gender]
    mov DWORD PTR [edi + SAVE_PLAYER_GENDER], eax
    mov eax, DWORD PTR [_g_ctx + CTX_giralolo_done]
    mov DWORD PTR [edi + SAVE_GIRALOLO_DONE], eax

    # Copy care_stats[MAX_TEAM] (72 bytes)
    push (MAX_TEAM * CARE_SIZE)
    push OFFSET _g_ctx + CTX_care_stats
    lea eax, [edi + SAVE_CARE_STATS]
    push eax
    call _memcpy
    add esp, 12

    # Atomic write: fopen(tmp, "wb")
    xor esi, esi                    # esi = ok (0)
    push OFFSET L_mode_wb
    lea eax, [ebp - 548]
    push eax
    call _fopen
    add esp, 8
    test eax, eax
    jz L_save_fallback

    mov ebx, eax                    # ebx = f
    push ebx
    push 1
    push SAVE_SIZE
    push edi                        # &data
    call _fwrite
    add esp, 16
    push eax                        # save written

    push ebx
    call _fflush
    add esp, 4
    push ebx
    call _fclose
    add esp, 4

    pop eax                         # written
    cmp eax, 1
    jne L_save_del_tmp

    push (MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)
    lea eax, [ebp - 280]            # full
    push eax
    lea eax, [ebp - 548]            # tmp
    push eax
    call _MoveFileExA@12
    test eax, eax
    jz L_save_del_tmp
    mov esi, 1
    jmp L_save_check_ok

L_save_del_tmp:
    lea eax, [ebp - 548]
    push eax
    call _DeleteFileA@4

L_save_fallback:
    test esi, esi
    jnz L_save_check_ok

    push OFFSET L_mode_wb
    lea eax, [ebp - 280]            # full
    push eax
    call _fopen
    add esp, 8
    test eax, eax
    jz L_save_check_ok

    mov ebx, eax
    push ebx
    push 1
    push SAVE_SIZE
    push edi
    call _fwrite
    add esp, 16
    push eax                        # save written

    push ebx
    call _fflush
    add esp, 4
    push ebx
    call _fclose
    add esp, 4

    pop eax
    cmp eax, 1
    jne L_save_check_ok
    mov esi, 1

L_save_check_ok:
    test esi, esi
    jz L_save_fail

    mov eax, DWORD PTR [edi + SAVE_TOTAL_PLAY_TIME_SECONDS]
    mov DWORD PTR [_g_ctx + CTX_total_play_time_seconds], eax
    push 0
    call _time
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_session_start_time], eax
    mov eax, 1
    jmp L_save_ret

L_save_fail:
    xor eax, eax
L_save_ret:
    add esp, 5408
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# int load_game_from_file(const char* filename)
# Stack layout (below saved ebx/esi/edi at [ebp-4..-12]):
#   [ebp - 280]   = full[264]
#   [ebp - 5136]  = data (SAVE_SIZE = 4856)
# ==============================================================================
.globl _load_game_from_file
.def _load_game_from_file; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _load_game_from_file] Leitura e validacao de magic/versao do lolomon_save.dat restaurando estado completo na memoria
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_load_game_from_file:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    # Probe stack pages safely (> 4096 bytes)
    sub esp, 4096
    mov DWORD PTR [esp], 0
    sub esp, 1044                   # total 5140 bytes (esp = ebp - 5152)
    mov DWORD PTR [esp], 0

    # resolve_save_path(filename, full, MAX_PATH)
    push MAX_PATH
    lea eax, [ebp - 280]
    push eax
    push DWORD PTR [ebp + 8]
    call _resolve_save_path
    add esp, 12

    push OFFSET L_mode_rb
    lea eax, [ebp - 280]
    push eax
    call _fopen
    add esp, 8
    test eax, eax
    jz L_load_fail

    mov ebx, eax                    # ebx = f
    lea esi, [ebp - 5136]           # esi = &data
    push ebx
    push 1
    push SAVE_SIZE
    push esi
    call _fread
    add esp, 16

    push eax                        # save r
    push ebx
    call _fclose
    add esp, 4
    pop eax                         # restore r

    cmp eax, 1
    jne L_load_fail
    cmp DWORD PTR [esi + SAVE_MAGIC], SAVE_MAGIC_U32
    jne L_load_fail

    # Restore fields into g_ctx
    mov eax, DWORD PTR [esi + SAVE_TOTAL_PLAY_TIME_SECONDS]
    mov DWORD PTR [_g_ctx + CTX_total_play_time_seconds], eax
    push 0
    call _time
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_session_start_time], eax

    mov eax, DWORD PTR [esi + SAVE_CURRENT_MAP]
    mov DWORD PTR [_g_ctx + CTX_current_map], eax
    mov eax, DWORD PTR [esi + SAVE_PLAYER_TX]
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov eax, DWORD PTR [esi + SAVE_PLAYER_TY]
    mov DWORD PTR [_g_ctx + CTX_player_ty], eax
    mov eax, DWORD PTR [esi + SAVE_PLAYER_DIR]
    mov DWORD PTR [_g_ctx + CTX_player_dir], eax
    mov eax, DWORD PTR [esi + SAVE_FIXED_BOSQUE_DONE]
    mov DWORD PTR [_g_ctx + CTX_fixed_bosque_done], eax
    mov eax, DWORD PTR [esi + SAVE_GYM_TRAINER1_DONE]
    mov DWORD PTR [_g_ctx + CTX_gym_trainer1_done], eax
    mov eax, DWORD PTR [esi + SAVE_GYM_TRAINER2_DONE]
    mov DWORD PTR [_g_ctx + CTX_gym_trainer2_done], eax
    mov eax, DWORD PTR [esi + SAVE_GYM_LEADER_DEFEATED]
    mov DWORD PTR [_g_ctx + CTX_gym_leader_defeated], eax
    mov eax, DWORD PTR [esi + SAVE_HAS_EARTH_BADGE]
    mov DWORD PTR [_g_ctx + CTX_has_earth_badge], eax

    # Copy player_state
    push PS_SIZE
    lea eax, [esi + SAVE_PLAYER_STATE]
    push eax
    push OFFSET _g_ctx + CTX_player_state
    call _memcpy
    add esp, 12

    mov eax, DWORD PTR [esi + SAVE_PLAYER_GENDER]
    mov DWORD PTR [_g_ctx + CTX_player_gender], eax
    mov eax, DWORD PTR [esi + SAVE_GIRALOLO_DONE]
    mov DWORD PTR [_g_ctx + CTX_giralolo_done], eax

    call _init_default_care_stats
    xor ecx, ecx                    # ci = 0
L_load_care_loop:
    imul edx, ecx, CARE_SIZE
    mov eax, DWORD PTR [esi + SAVE_CARE_STATS + edx + CARE_HUNGER]
    test eax, eax
    jg L_load_care_copy
    mov eax, DWORD PTR [esi + SAVE_CARE_STATS + edx + CARE_HYGIENE]
    test eax, eax
    jg L_load_care_copy
    mov eax, DWORD PTR [esi + SAVE_CARE_STATS + edx + CARE_AFFECTION]
    test eax, eax
    jle L_load_care_next
L_load_care_copy:
    mov eax, DWORD PTR [esi + SAVE_CARE_STATS + edx + CARE_HUNGER]
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_HUNGER], eax
    mov eax, DWORD PTR [esi + SAVE_CARE_STATS + edx + CARE_HYGIENE]
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_HYGIENE], eax
    mov eax, DWORD PTR [esi + SAVE_CARE_STATS + edx + CARE_AFFECTION]
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_AFFECTION], eax
L_load_care_next:
    inc ecx
    cmp ecx, MAX_TEAM
    jl L_load_care_loop

    xor eax, eax
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], eax
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_NONE
    mov DWORD PTR [_g_ctx + CTX_lab_intro_timer], eax
    mov DWORD PTR [_g_ctx + CTX_lab_intro_walk_steps_left], eax
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], eax
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], eax
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], eax

    push 32
    push 0
    push OFFSET _g_ctx + CTX_ovw_dialog_speaker
    call _memset
    add esp, 12

    mov DWORD PTR [_g_ctx + CTX_lab_chosen_starter], -1

    mov ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    test ecx, ecx
    jle L_load_no_team

    mov DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], 1
    xor ebx, ebx                    # ti = 0
L_load_find_starter:
    imul eax, ebx, PKMN_SIZE
    mov edx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM + eax + PKMN_ID]
    cmp edx, 1
    jl L_load_next_ti
    cmp edx, 3
    jg L_load_next_ti
    dec edx
    mov DWORD PTR [_g_ctx + CTX_lab_chosen_starter], edx
    jmp L_load_starter_done
L_load_next_ti:
    inc ebx
    cmp ebx, ecx
    jl L_load_find_starter

L_load_starter_done:
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    test eax, eax
    js L_load_fix_active
    cmp eax, ecx
    jl L_load_active_ok
L_load_fix_active:
    xor eax, eax
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], eax
L_load_active_ok:
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    lea edi, [_g_ctx + CTX_player]
    mov ecx, (PKMN_SIZE / 4)
    rep movsd
    jmp L_load_finish

L_load_no_team:
    mov DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], 0

L_load_finish:
    mov DWORD PTR [_g_ctx + CTX_game_started], 1
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 0
    call _sync_player_screen_pos
    mov eax, 1
    jmp L_load_ret

L_load_fail:
    xor eax, eax
L_load_ret:
    add esp, 5140
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# LRESULT CALLBACK WndProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam)
# stdcall: callee cleans 16 bytes!
#   [ebp + 8]  = hwnd
#   [ebp + 12] = msg
#   [ebp + 16] = wParam
#   [ebp + 20] = lParam
# ==============================================================================
.globl _WndProc@16
.def _WndProc@16; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _WndProc@16] Window Procedure Win32 (convencao stdcall, ret 16): processa teclado, mouse, timer 60 FPS e pintura
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_WndProc@16:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, TME_SIZE               # [ebp - 28]..[ebp - 13] -> use [esp] for TRACKMOUSEEVENT

    mov eax, DWORD PTR [ebp + 12]   # msg

    cmp eax, WM_MOUSEMOVE
    je L_wp_mousemove
    cmp eax, WM_MOUSELEAVE
    je L_wp_mouseleave
    cmp eax, WM_ACTIVATE
    je L_wp_activate
    cmp eax, WM_KILLFOCUS
    je L_wp_killfocus
    cmp eax, WM_LBUTTONDOWN
    je L_wp_lbuttondown
    cmp eax, WM_LBUTTONUP
    je L_wp_lbuttonup
    cmp eax, WM_RBUTTONUP
    je L_wp_rbuttonup
    cmp eax, WM_KEYDOWN
    je L_wp_keydown
    cmp eax, WM_DESTROY
    je L_wp_destroy

    # Default: DefWindowProcA(hwnd, msg, wParam, lParam)
    push DWORD PTR [ebp + 20]
    push DWORD PTR [ebp + 16]
    push DWORD PTR [ebp + 12]
    push DWORD PTR [ebp + 8]
    call _DefWindowProcA@16
    jmp L_wp_exit

# --- WM_MOUSEMOVE ---
L_wp_mousemove:
    movsx eax, WORD PTR [ebp + 20]  # mx = (short)LOWORD(lParam)
    movsx edx, WORD PTR [ebp + 22]  # my = (short)HIWORD(lParam)
    cmp eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    jne L_wp_mm_update
    cmp edx, DWORD PTR [_g_ctx + CTX_mouse_y]
    je L_wp_mm_track
L_wp_mm_update:
    mov DWORD PTR [_g_ctx + CTX_mouse_x], eax
    mov DWORD PTR [_g_ctx + CTX_mouse_y], edx
    mov DWORD PTR [_g_ctx + CTX_mouse_active], 1
L_wp_mm_track:
    cmp DWORD PTR [_g_ctx + CTX_mouse_tracking], 0
    jne L_wp_ret0
    mov DWORD PTR [esp + TME_cbSize], TME_SIZE
    mov DWORD PTR [esp + TME_dwFlags], TME_LEAVE
    mov eax, DWORD PTR [ebp + 8]
    mov DWORD PTR [esp + TME_hwndTrack], eax
    mov DWORD PTR [esp + TME_dwHoverTime], 0
    mov eax, esp
    push eax
    call _TrackMouseEvent@4
    mov DWORD PTR [_g_ctx + CTX_mouse_tracking], 1
    jmp L_wp_ret0

# --- WM_MOUSELEAVE ---
L_wp_mouseleave:
    mov DWORD PTR [_g_ctx + CTX_mouse_tracking], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_active], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_x], -1
    mov DWORD PTR [_g_ctx + CTX_mouse_y], -1
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_wp_ret0

# --- WM_ACTIVATE ---
L_wp_activate:
    movzx eax, WORD PTR [ebp + 16]
    cmp eax, WA_INACTIVE
    jne L_wp_ret0
    # fallthrough to clear mouse state
L_wp_killfocus:
    mov DWORD PTR [_g_ctx + CTX_mouse_tracking], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_active], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_x], -1
    mov DWORD PTR [_g_ctx + CTX_mouse_y], -1
    jmp L_wp_ret0

# --- WM_LBUTTONDOWN ---
L_wp_lbuttondown:
    push DWORD PTR [ebp + 8]
    call _SetFocus@4
    movsx eax, WORD PTR [ebp + 20]
    movsx edx, WORD PTR [ebp + 22]
    mov DWORD PTR [_g_ctx + CTX_mouse_x], eax
    mov DWORD PTR [_g_ctx + CTX_mouse_y], edx
    mov DWORD PTR [_g_ctx + CTX_mouse_active], 1
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne L_wp_ret0
    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    jne L_wp_ret0
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 1
    jmp L_wp_ret0

# --- WM_LBUTTONUP ---
L_wp_lbuttonup:
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_wp_ret0

# --- WM_RBUTTONUP ---
L_wp_rbuttonup:
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne L_wp_ret0
    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    jne L_wp_ret0

    mov eax, DWORD PTR [_g_ctx + CTX_app_mode]
    cmp eax, APP_MODE_BATTLE
    je L_wp_rbu_battle
    cmp eax, APP_MODE_CHARACTER_SELECT
    je L_wp_rbu_char
    cmp eax, APP_MODE_STARTER_SELECT
    je L_wp_rbu_starter
    cmp eax, APP_MODE_OVERWORLD
    je L_wp_rbu_ovw
    jmp L_wp_ret0

L_wp_rbu_battle:
    mov eax, DWORD PTR [_g_ctx + CTX_state]
    cmp eax, GUI_STATE_MOVE_SELECT
    je L_wp_rbu_battle_main
    cmp eax, GUI_STATE_BAG_MENU
    je L_wp_rbu_battle_main
    cmp eax, GUI_STATE_TEAM_MENU
    jne L_wp_ret0
L_wp_rbu_battle_main:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    jmp L_wp_ret0

L_wp_rbu_char:
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_TITLE
    jmp L_wp_ret0

L_wp_rbu_starter:
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne L_wp_rbu_char
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jmp L_wp_ret0

L_wp_rbu_ovw:
    mov eax, DWORD PTR [_g_ctx + CTX_ovw_sub]
    cmp eax, OVW_SUB_TEAM_MENU
    je L_wp_rbu_ovw_sub
    cmp eax, OVW_SUB_CARE_MENU
    je L_wp_rbu_ovw_sub
    cmp eax, OVW_SUB_BAG_MENU
    je L_wp_rbu_ovw_sub
    cmp eax, OVW_SUB_SAVE_MENU
    je L_wp_rbu_ovw_sub
    cmp eax, OVW_SUB_PROFILE_MENU
    je L_wp_rbu_ovw_sub
    cmp eax, OVW_SUB_EXIT_CONFIRM
    je L_wp_rbu_ovw_sub
    cmp eax, OVW_SUB_START_MENU
    je L_wp_rbu_ovw_close
    cmp eax, OVW_SUB_POKECENTER
    je L_wp_rbu_ovw_close
    jmp L_wp_ret0

L_wp_rbu_ovw_sub:
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jle L_wp_rbu_chk_rel
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jmp L_wp_ret0
L_wp_rbu_chk_rel:
    cmp DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    je L_wp_rbu_to_start
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    jmp L_wp_ret0
L_wp_rbu_to_start:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU
    jmp L_wp_ret0
L_wp_rbu_ovw_close:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jmp L_wp_ret0

# --- WM_KEYDOWN ---
L_wp_keydown:
    mov DWORD PTR [_g_ctx + CTX_mouse_active], 0
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne L_wp_ret0
    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    jne L_wp_ret0

    mov ebx, DWORD PTR [ebp + 16]   # ebx = wParam
    mov eax, DWORD PTR [_g_ctx + CTX_app_mode]
    cmp eax, APP_MODE_TITLE
    je L_kd_title
    cmp eax, APP_MODE_CHARACTER_SELECT
    je L_kd_char
    cmp eax, APP_MODE_STARTER_SELECT
    je L_kd_starter
    cmp eax, APP_MODE_OVERWORLD
    je L_kd_overworld
    cmp eax, APP_MODE_BATTLE
    je L_kd_battle
    jmp L_wp_ret0

# 1. Title Screen
L_kd_title:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_title_down
    mov eax, DWORD PTR [_g_ctx + CTX_title_cursor]
    add eax, 2
    xor edx, edx
    mov ecx, 3
    div ecx
    mov DWORD PTR [_g_ctx + CTX_title_cursor], edx
    jmp L_wp_ret0
L_kd_title_down:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_title_act
    mov eax, DWORD PTR [_g_ctx + CTX_title_cursor]
    inc eax
    xor edx, edx
    mov ecx, 3
    div ecx
    mov DWORD PTR [_g_ctx + CTX_title_cursor], edx
    jmp L_wp_ret0
L_kd_title_act:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_title_exec
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jz L_wp_ret0
L_kd_title_exec:
    call _execute_title_screen_action
    jmp L_wp_ret0

# 2. Character Select
L_kd_char:
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jnz L_kd_char_toggle
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jnz L_kd_char_toggle
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jnz L_kd_char_toggle
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_char_a
L_kd_char_toggle:
    xor DWORD PTR [_g_ctx + CTX_char_select_cursor], 1
    jmp L_wp_ret0
L_kd_char_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_char_exec
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jz L_kd_char_b
L_kd_char_exec:
    push DWORD PTR [_g_ctx + CTX_char_select_cursor]
    call _execute_character_select_action
    add esp, 4
    jmp L_wp_ret0
L_kd_char_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jz L_wp_ret0
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_TITLE
    jmp L_wp_ret0

# 3. Starter Select
L_kd_starter:
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jnz L_kd_st_toggle
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jnz L_kd_st_toggle
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jnz L_kd_st_toggle
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_st_a
L_kd_st_toggle:
    mov eax, 1
    sub eax, DWORD PTR [_g_ctx + CTX_starter_btn_cursor]
    mov DWORD PTR [_g_ctx + CTX_starter_btn_cursor], eax
    jmp L_wp_ret0
L_kd_st_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_st_exec
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jz L_kd_st_b
L_kd_st_exec:
    cmp DWORD PTR [_g_ctx + CTX_starter_btn_cursor], 0
    jne L_kd_st_cancel
    push DWORD PTR [_g_ctx + CTX_starter_inspect_idx]
    call _execute_starter_select_action
    add esp, 4
    jmp L_wp_ret0
L_kd_st_cancel:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jmp L_wp_ret0
L_kd_st_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jz L_wp_ret0
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne L_kd_st_to_title
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jmp L_wp_ret0
L_kd_st_to_title:
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_TITLE
    jmp L_wp_ret0

# 4. Overworld
L_kd_overworld:
    mov eax, DWORD PTR [_g_ctx + CTX_ovw_sub]
    cmp eax, OVW_SUB_DIALOG
    je L_kd_ovw_dialog
    cmp eax, OVW_SUB_START_MENU
    je L_kd_ovw_start
    cmp eax, OVW_SUB_CARE_MENU
    je L_kd_ovw_care
    cmp eax, OVW_SUB_POKECENTER
    je L_kd_ovw_poke
    cmp eax, OVW_SUB_TEAM_MENU
    je L_kd_ovw_team
    cmp eax, OVW_SUB_BAG_MENU
    je L_kd_ovw_bag
    cmp eax, OVW_SUB_SAVE_MENU
    je L_kd_ovw_save
    cmp eax, OVW_SUB_PROFILE_MENU
    je L_kd_ovw_profile
    cmp eax, OVW_SUB_EXIT_CONFIRM
    je L_kd_ovw_exit
    cmp eax, OVW_SUB_NONE
    je L_kd_ovw_none
    jmp L_wp_ret0

# 4.1 Dialog
L_kd_ovw_dialog:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_ovw_dlg_go
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_ovw_dlg_go
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_ovw_dlg_go
    cmp ebx, 0x45                   # 'E'
    je L_kd_ovw_dlg_go
    cmp ebx, 0x65                   # 'e'
    jne L_wp_ret0
L_kd_ovw_dlg_go:
    call _trigger_overworld_interaction
    jmp L_wp_ret0

# 4.2 Start Menu (8 options)
L_kd_ovw_start:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_ovw_st_dn
    mov eax, DWORD PTR [_g_ctx + CTX_start_menu_cursor]
    add eax, 7
    and eax, 7
    mov DWORD PTR [_g_ctx + CTX_start_menu_cursor], eax
    jmp L_wp_ret0
L_kd_ovw_st_dn:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_ovw_st_a
    mov eax, DWORD PTR [_g_ctx + CTX_start_menu_cursor]
    inc eax
    and eax, 7
    mov DWORD PTR [_g_ctx + CTX_start_menu_cursor], eax
    jmp L_wp_ret0
L_kd_ovw_st_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_ovw_st_b
    push DWORD PTR [_g_ctx + CTX_start_menu_cursor]
    call _execute_start_menu_action
    add esp, 4
    jmp L_wp_ret0
L_kd_ovw_st_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_ovw_close_sfx
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jz L_wp_ret0
L_kd_ovw_close_sfx:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jmp L_wp_ret0

# 4.2b Care Menu
L_kd_ovw_care:
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jz L_kd_care_r
    mov eax, DWORD PTR [_g_ctx + CTX_care_cursor]
    add eax, 3
    and eax, 3
    mov DWORD PTR [_g_ctx + CTX_care_cursor], eax
    jmp L_wp_ret0
L_kd_care_r:
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jz L_kd_care_u
    mov eax, DWORD PTR [_g_ctx + CTX_care_cursor]
    inc eax
    and eax, 3
    mov DWORD PTR [_g_ctx + CTX_care_cursor], eax
    jmp L_wp_ret0
L_kd_care_u:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_care_d
    mov ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    cmp ecx, 1
    jle L_wp_ret0
    mov eax, DWORD PTR [_g_ctx + CTX_care_mon_idx]
    add eax, ecx
    dec eax
    xor edx, edx
    div ecx
    mov DWORD PTR [_g_ctx + CTX_care_mon_idx], edx
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 0
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    jmp L_wp_ret0
L_kd_care_d:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_care_a
    mov ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    cmp ecx, 1
    jle L_wp_ret0
    mov eax, DWORD PTR [_g_ctx + CTX_care_mon_idx]
    inc eax
    xor edx, edx
    div ecx
    mov DWORD PTR [_g_ctx + CTX_care_mon_idx], edx
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 0
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    jmp L_wp_ret0
L_kd_care_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_care_b
    push DWORD PTR [_g_ctx + CTX_care_cursor]
    call _execute_care_action
    add esp, 4
    jmp L_wp_ret0
L_kd_care_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_care_exit
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jz L_wp_ret0
L_kd_care_exit:
    push 3
    call _execute_care_action
    add esp, 4
    jmp L_wp_ret0

# 4.3 Pokecenter / Lolo Store
L_kd_ovw_poke:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_poke_dn
    mov eax, DWORD PTR [_g_ctx + CTX_pokecenter_cursor]
    add eax, 3
    and eax, 3
    mov DWORD PTR [_g_ctx + CTX_pokecenter_cursor], eax
    jmp L_wp_ret0
L_kd_poke_dn:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_poke_a
    mov eax, DWORD PTR [_g_ctx + CTX_pokecenter_cursor]
    inc eax
    and eax, 3
    mov DWORD PTR [_g_ctx + CTX_pokecenter_cursor], eax
    jmp L_wp_ret0
L_kd_poke_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_poke_b
    push DWORD PTR [_g_ctx + CTX_pokecenter_cursor]
    call _execute_pokecenter_action
    add esp, 4
    jmp L_wp_ret0
L_kd_poke_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_ovw_close_sfx
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_ovw_close_sfx
    jmp L_wp_ret0

# 4.4 Team Menu & Release & Learn
L_kd_ovw_team:
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jle L_kd_team_chk_rel
    push ebx
    call _learn_menu_handle_key
    add esp, 4
    jmp L_wp_ret0

L_kd_team_chk_rel:
    cmp DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    je L_kd_team_list

    # Release confirm modal
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jnz L_kd_rel_toggle
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jnz L_kd_rel_toggle
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jnz L_kd_rel_toggle
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_rel_a
L_kd_rel_toggle:
    mov eax, 1
    sub eax, DWORD PTR [_g_ctx + CTX_release_modal_cursor]
    mov DWORD PTR [_g_ctx + CTX_release_modal_cursor], eax
    jmp L_wp_ret0
L_kd_rel_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_rel_b
    cmp DWORD PTR [_g_ctx + CTX_release_modal_cursor], 0
    jne L_kd_rel_cancel
    push DWORD PTR [_g_ctx + CTX_release_confirm_idx]
    call _execute_release_pokemon
    add esp, 4
    jmp L_wp_ret0
L_kd_rel_cancel:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    jmp L_wp_ret0
L_kd_rel_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_rel_cancel
    jmp L_wp_ret0

L_kd_team_list:
    mov esi, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    inc esi                         # esi = total_opts = team_count + 1
    cmp ebx, 0x47                   # 'G'
    je L_kd_team_learn
    cmp ebx, 0x67                   # 'g'
    jne L_kd_team_up
L_kd_team_learn:
    call _open_learn_menu
    jmp L_wp_ret0
L_kd_team_up:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_team_dn
    mov eax, DWORD PTR [_g_ctx + CTX_team_menu_cursor]
    add eax, esi
    dec eax
    xor edx, edx
    div esi
    mov DWORD PTR [_g_ctx + CTX_team_menu_cursor], edx
    mov DWORD PTR [_g_ctx + CTX_team_lib_focus], 0
    jmp L_wp_ret0
L_kd_team_dn:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_team_lr
    mov eax, DWORD PTR [_g_ctx + CTX_team_menu_cursor]
    inc eax
    xor edx, edx
    div esi
    mov DWORD PTR [_g_ctx + CTX_team_menu_cursor], edx
    mov DWORD PTR [_g_ctx + CTX_team_lib_focus], 0
    jmp L_wp_ret0
L_kd_team_lr:
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jnz L_kd_team_tog_lib
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jnz L_kd_team_tog_lib
    mov eax, ebx
    call L_is_gba_select
    test eax, eax
    jz L_kd_team_a
L_kd_team_tog_lib:
    mov eax, DWORD PTR [_g_ctx + CTX_team_menu_cursor]
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge L_wp_ret0
    mov eax, 1
    sub eax, DWORD PTR [_g_ctx + CTX_team_lib_focus]
    mov DWORD PTR [_g_ctx + CTX_team_lib_focus], eax
    jmp L_wp_ret0
L_kd_team_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_team_b
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov eax, DWORD PTR [_g_ctx + CTX_team_menu_cursor]
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    je L_kd_ovw_to_start_nosfx
    cmp DWORD PTR [_g_ctx + CTX_team_lib_focus], 1
    jne L_kd_team_set_active
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 1
    jg L_kd_team_ask_rel
    push OFFSET L_msg_cant_release
    push 128
    push OFFSET _g_ctx + CTX_release_msg
    call _snprintf
    add esp, 12
    jmp L_wp_ret0
L_kd_team_ask_rel:
    mov eax, DWORD PTR [_g_ctx + CTX_team_menu_cursor]
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], eax
    mov DWORD PTR [_g_ctx + CTX_release_modal_cursor], 1
    jmp L_wp_ret0
L_kd_team_set_active:
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], eax
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    lea edi, [_g_ctx + CTX_player]
    mov ecx, (PKMN_SIZE / 4)
    rep movsd
    jmp L_wp_ret0
L_kd_team_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    jmp L_wp_ret0

L_kd_ovw_to_start_sfx:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
L_kd_ovw_to_start_nosfx:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU
    jmp L_wp_ret0

# 4.5 Bag Menu
L_kd_ovw_bag:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_bag_dn
    mov eax, DWORD PTR [_g_ctx + CTX_bag_ovw_cursor]
    add eax, 3
    and eax, 3
    mov DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], eax
    jmp L_wp_ret0
L_kd_bag_dn:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_bag_a
    mov eax, DWORD PTR [_g_ctx + CTX_bag_ovw_cursor]
    inc eax
    and eax, 3
    mov DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], eax
    jmp L_wp_ret0
L_kd_bag_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_bag_b
    push DWORD PTR [_g_ctx + CTX_bag_ovw_cursor]
    call _execute_bag_ovw_action
    add esp, 4
    jmp L_wp_ret0
L_kd_bag_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    jmp L_wp_ret0

# 4.6 Save Menu
L_kd_ovw_save:
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jnz L_kd_save_tog
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jnz L_kd_save_tog
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jnz L_kd_save_tog
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_save_a
L_kd_save_tog:
    mov eax, 1
    sub eax, DWORD PTR [_g_ctx + CTX_save_cursor]
    mov DWORD PTR [_g_ctx + CTX_save_cursor], eax
    jmp L_wp_ret0
L_kd_save_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_save_b
    push DWORD PTR [_g_ctx + CTX_save_cursor]
    call _execute_save_menu_action
    add esp, 4
    jmp L_wp_ret0
L_kd_save_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    jmp L_wp_ret0

# 4.7 Profile Menu
L_kd_ovw_profile:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_ovw_to_start_sfx
    jmp L_wp_ret0

# 4.8 Exit Confirm
L_kd_ovw_exit:
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jnz L_kd_exit_prev
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_exit_chk_next
L_kd_exit_prev:
    mov eax, DWORD PTR [_g_ctx + CTX_exit_cursor]
    add eax, 2
    xor edx, edx
    mov ecx, 3
    div ecx
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], edx
    jmp L_wp_ret0
L_kd_exit_chk_next:
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jnz L_kd_exit_next
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_exit_a
L_kd_exit_next:
    mov eax, DWORD PTR [_g_ctx + CTX_exit_cursor]
    inc eax
    xor edx, edx
    mov ecx, 3
    div ecx
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], edx
    jmp L_wp_ret0
L_kd_exit_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_exit_b
    push DWORD PTR [_g_ctx + CTX_exit_cursor]
    call _execute_exit_confirm_action
    add esp, 4
    jmp L_wp_ret0
L_kd_exit_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_exit_cancel
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jz L_wp_ret0
L_kd_exit_cancel:
    push 2
    call _execute_exit_confirm_action
    add esp, 4
    jmp L_wp_ret0

# 4.9 Overworld Free Exploration
L_kd_ovw_none:
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    jg L_wp_ret0
    cmp DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 120
    jg L_wp_ret0
    call _is_lab_cutscene_locking_input
    test eax, eax
    jnz L_wp_ret0

    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_mv_dn
    push DIR_UP
    push -1
    push 0
    call _move_overworld_player
    add esp, 12
    jmp L_wp_ret0
L_kd_mv_dn:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_mv_lt
    push DIR_DOWN
    push 1
    push 0
    call _move_overworld_player
    add esp, 12
    jmp L_wp_ret0
L_kd_mv_lt:
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jz L_kd_mv_rt
    push DIR_LEFT
    push 0
    push -1
    call _move_overworld_player
    add esp, 12
    jmp L_wp_ret0
L_kd_mv_rt:
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jz L_kd_ovw_int
    push DIR_RIGHT
    push 0
    push 1
    call _move_overworld_player
    add esp, 12
    jmp L_wp_ret0
L_kd_ovw_int:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_ovw_do_int
    cmp ebx, 0x45                   # 'E'
    je L_kd_ovw_do_int
    cmp ebx, 0x65                   # 'e'
    jne L_kd_ovw_open_start
L_kd_ovw_do_int:
    call _trigger_overworld_interaction
    jmp L_wp_ret0
L_kd_ovw_open_start:
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jz L_kd_ovw_key_t
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU
    mov DWORD PTR [_g_ctx + CTX_start_menu_cursor], 0
    jmp L_wp_ret0
L_kd_ovw_key_t:
    cmp ebx, 0x54                   # 'T'
    je L_kd_ovw_do_t
    cmp ebx, 0x74                   # 't'
    jne L_kd_ovw_key_b
L_kd_ovw_do_t:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_TEAM_MENU
    mov DWORD PTR [_g_ctx + CTX_team_menu_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_team_lib_focus], 0
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    mov BYTE PTR [_g_ctx + CTX_release_msg], 0
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jmp L_wp_ret0
L_kd_ovw_key_b:
    cmp ebx, 0x42                   # 'B'
    je L_kd_ovw_do_b
    cmp ebx, 0x62                   # 'b'
    jne L_kd_ovw_key_p
L_kd_ovw_do_b:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_BAG_MENU
    mov DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], 0
    jmp L_wp_ret0
L_kd_ovw_key_p:
    cmp ebx, 0x50                   # 'P'
    je L_kd_ovw_do_p
    cmp ebx, 0x70                   # 'p'
    jne L_wp_ret0
L_kd_ovw_do_p:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_PROFILE_MENU
    jmp L_wp_ret0

# 5. Battle System
L_kd_battle:
    mov eax, DWORD PTR [_g_ctx + CTX_state]
    cmp eax, GUI_STATE_INTRO
    je L_kd_bat_intro
    cmp eax, GUI_STATE_MESSAGE
    je L_kd_bat_msg
    cmp eax, GUI_STATE_MAIN_MENU
    je L_kd_bat_main
    cmp eax, GUI_STATE_MOVE_SELECT
    je L_kd_bat_move
    cmp eax, GUI_STATE_BAG_MENU
    je L_kd_bat_bag
    cmp eax, GUI_STATE_TEAM_MENU
    je L_kd_bat_team
    cmp eax, GUI_STATE_BATTLE_OVER
    je L_kd_bat_over
    jmp L_wp_ret0

# 5.1 Intro
L_kd_bat_intro:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_bat_to_main_nosfx
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_bat_to_main_nosfx
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_bat_to_main_nosfx
    cmp ebx, 0x45
    je L_kd_bat_to_main_nosfx
    cmp ebx, 0x65
    jne L_wp_ret0
L_kd_bat_to_main_nosfx:
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    jmp L_wp_ret0

# 5.1b Message
L_kd_bat_msg:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_bat_adv
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_bat_adv
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_bat_adv
    cmp ebx, 0x45
    je L_kd_bat_adv
    cmp ebx, 0x65
    jne L_wp_ret0
L_kd_bat_adv:
    call _advance_message
    jmp L_wp_ret0

# 5.2 Battle Main Menu
L_kd_bat_main:
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jz L_kd_bm_r
    test DWORD PTR [_g_ctx + CTX_battle_menu_cursor], 1
    jz L_wp_ret0
    dec DWORD PTR [_g_ctx + CTX_battle_menu_cursor]
    jmp L_wp_ret0
L_kd_bm_r:
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jz L_kd_bm_u
    test DWORD PTR [_g_ctx + CTX_battle_menu_cursor], 1
    jnz L_wp_ret0
    inc DWORD PTR [_g_ctx + CTX_battle_menu_cursor]
    jmp L_wp_ret0
L_kd_bm_u:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_bm_d
    cmp DWORD PTR [_g_ctx + CTX_battle_menu_cursor], 2
    jl L_wp_ret0
    sub DWORD PTR [_g_ctx + CTX_battle_menu_cursor], 2
    jmp L_wp_ret0
L_kd_bm_d:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_bm_a
    cmp DWORD PTR [_g_ctx + CTX_battle_menu_cursor], 1
    jg L_wp_ret0
    add DWORD PTR [_g_ctx + CTX_battle_menu_cursor], 2
    jmp L_wp_ret0
L_kd_bm_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_bm_exec
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jz L_wp_ret0
L_kd_bm_exec:
    call _execute_battle_menu_action
    jmp L_wp_ret0

# 5.3 Move Select
L_kd_bat_move:
    mov esi, DWORD PTR [_g_ctx + CTX_player + PKMN_NUM_MOVES]
    mov eax, ebx
    call L_is_gba_left
    test eax, eax
    jz L_kd_mv_r
    test DWORD PTR [_g_ctx + CTX_hovered_move_idx], 1
    jz L_wp_ret0
    dec DWORD PTR [_g_ctx + CTX_hovered_move_idx]
    jmp L_wp_ret0
L_kd_mv_r:
    mov eax, ebx
    call L_is_gba_right
    test eax, eax
    jz L_kd_mv_u
    mov eax, DWORD PTR [_g_ctx + CTX_hovered_move_idx]
    test eax, 1
    jnz L_wp_ret0
    inc eax
    cmp eax, esi
    jge L_wp_ret0
    mov DWORD PTR [_g_ctx + CTX_hovered_move_idx], eax
    jmp L_wp_ret0
L_kd_mv_u:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_mv_d
    cmp DWORD PTR [_g_ctx + CTX_hovered_move_idx], 2
    jl L_wp_ret0
    sub DWORD PTR [_g_ctx + CTX_hovered_move_idx], 2
    jmp L_wp_ret0
L_kd_mv_d:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_mv_a
    mov eax, DWORD PTR [_g_ctx + CTX_hovered_move_idx]
    add eax, 2
    cmp eax, esi
    jge L_wp_ret0
    mov DWORD PTR [_g_ctx + CTX_hovered_move_idx], eax
    jmp L_wp_ret0
L_kd_mv_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_mv_b
    push DWORD PTR [_g_ctx + CTX_hovered_move_idx]
    call _execute_battle_move_action
    add esp, 4
    jmp L_wp_ret0
L_kd_mv_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jz L_wp_ret0
L_kd_bat_to_main_sfx:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    jmp L_wp_ret0

# 5.4 Battle Bag
L_kd_bat_bag:
    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_bb_dn
    mov eax, DWORD PTR [_g_ctx + CTX_hovered_bag_idx]
    add eax, (ITEM_TOTAL_TYPES - 1)
    xor edx, edx
    mov ecx, ITEM_TOTAL_TYPES
    div ecx
    mov DWORD PTR [_g_ctx + CTX_hovered_bag_idx], edx
    jmp L_wp_ret0
L_kd_bb_dn:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_bb_a
    mov eax, DWORD PTR [_g_ctx + CTX_hovered_bag_idx]
    inc eax
    xor edx, edx
    mov ecx, ITEM_TOTAL_TYPES
    div ecx
    mov DWORD PTR [_g_ctx + CTX_hovered_bag_idx], edx
    jmp L_wp_ret0
L_kd_bb_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_bb_b
    push DWORD PTR [_g_ctx + CTX_hovered_bag_idx]
    call _execute_battle_bag_action
    add esp, 4
    jmp L_wp_ret0
L_kd_bb_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_bat_to_main_sfx
    jmp L_wp_ret0

# 5.5 Battle Team Switch
L_kd_bat_team:
    mov esi, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    inc esi                         # total_opts
    cmp esi, 1
    jle L_wp_ret0

    mov eax, ebx
    call L_is_gba_up
    test eax, eax
    jz L_kd_bt_dn
    mov eax, DWORD PTR [_g_ctx + CTX_hovered_team_idx]
    add eax, esi
    dec eax
    xor edx, edx
    div esi
    mov DWORD PTR [_g_ctx + CTX_hovered_team_idx], edx
    jmp L_wp_ret0
L_kd_bt_dn:
    mov eax, ebx
    call L_is_gba_down
    test eax, eax
    jz L_kd_bt_a
    mov eax, DWORD PTR [_g_ctx + CTX_hovered_team_idx]
    inc eax
    xor edx, edx
    div esi
    mov DWORD PTR [_g_ctx + CTX_hovered_team_idx], edx
    jmp L_wp_ret0
L_kd_bt_a:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jz L_kd_bt_b
    mov eax, DWORD PTR [_g_ctx + CTX_hovered_team_idx]
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    je L_kd_bt_back_chk
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    je L_wp_ret0
    imul edx, eax, PKMN_SIZE
    lea edx, [_g_ctx + CTX_player_state + PS_TEAM + edx]
    push edx
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz L_wp_ret0
    push DWORD PTR [_g_ctx + CTX_hovered_team_idx]
    call _switch_player_active_pokemon
    add esp, 4
    jmp L_wp_ret0
L_kd_bt_b:
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jz L_wp_ret0
L_kd_bt_back_chk:
    push OFFSET _g_ctx + CTX_player
    call _is_fainted
    add esp, 4
    test eax, eax
    jz L_kd_bat_to_main_sfx
    jmp L_wp_ret0

# 5.6 Battle Over
L_kd_bat_over:
    mov eax, ebx
    call L_is_gba_btn_a
    test eax, eax
    jnz L_kd_bo_skip
    mov eax, ebx
    call L_is_gba_btn_b
    test eax, eax
    jnz L_kd_bo_skip
    mov eax, ebx
    call L_is_gba_start
    test eax, eax
    jnz L_kd_bo_skip
    cmp ebx, 0x45
    je L_kd_bo_skip
    cmp ebx, 0x65
    jne L_wp_ret0
L_kd_bo_skip:
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne L_wp_ret0
    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 1
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_dir], 1
    jmp L_wp_ret0

# --- WM_DESTROY ---
L_wp_destroy:
    push 0
    call _PostQuitMessage@4

L_wp_ret0:
    xor eax, eax
L_wp_exit:
    add esp, TME_SIZE
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret 16

# ==============================================================================
# void run_main_window_loop(void)
# Locals (below saved ebx/esi/edi at [ebp-4..-12]):
#   [ebp - 16] = hdcWin
#   [ebp - 20] = hdcMem
#   [ebp - 24] = hbmMem
#   [ebp - 28] = oldBmp
#   [ebp - 32] = running
#   [ebp - 60] = MSG (28 bytes: -60..-33)
#   [ebp - 64] = float temp
# ==============================================================================
.globl _run_main_window_loop
.def _run_main_window_loop; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _run_main_window_loop] Loop principal de mensagens Win32 com renderizacao a 60 FPS e Double Buffering (sem flickering)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_run_main_window_loop:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 56

    cmp DWORD PTR [_g_hwnd], 0
    je L_loop_early_ret

    push DWORD PTR [_g_hwnd]
    call _GetDC@4
    mov DWORD PTR [ebp - 16], eax   # hdcWin

    push SW_SHOW
    push DWORD PTR [_g_hwnd]
    call _ShowWindow@8

    push DWORD PTR [_g_hwnd]
    call _UpdateWindow@4

    push DWORD PTR [ebp - 16]
    call _CreateCompatibleDC@4
    mov DWORD PTR [ebp - 20], eax   # hdcMem

    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push DWORD PTR [ebp - 16]
    call _CreateCompatibleBitmap@12
    mov DWORD PTR [ebp - 24], eax   # hbmMem

    push eax
    push DWORD PTR [ebp - 20]
    call _SelectObject@8
    mov DWORD PTR [ebp - 28], eax   # oldBmp

    push MSG_SIZE
    push 0
    lea eax, [ebp - 60]
    push eax
    call _memset
    add esp, 12

    mov DWORD PTR [ebp - 32], 1     # running = 1

L_main_loop:
    cmp DWORD PTR [ebp - 32], 0
    je L_main_loop_end

L_peek_loop:
    push PM_REMOVE
    push 0
    push 0
    push 0
    lea eax, [ebp - 60]
    push eax
    call _PeekMessageA@20
    test eax, eax
    jz L_peek_done

    cmp DWORD PTR [ebp - 60 + MSG_message], WM_QUIT
    jne L_peek_dispatch
    mov DWORD PTR [ebp - 32], 0
    jmp L_peek_done

L_peek_dispatch:
    lea eax, [ebp - 60]
    push eax
    call _TranslateMessage@4
    lea eax, [ebp - 60]
    push eax
    call _DispatchMessageA@4
    jmp L_peek_loop

L_peek_done:
    inc DWORD PTR [_g_ctx + CTX_frame_count]
    call _update_bgm_for_current_mode

    mov eax, DWORD PTR [_g_ctx + CTX_app_mode]
    cmp eax, APP_MODE_BATTLE
    je L_mode_battle
    cmp eax, APP_MODE_TITLE
    je L_mode_title
    cmp eax, APP_MODE_CHARACTER_SELECT
    je L_mode_char
    cmp eax, APP_MODE_STARTER_SELECT
    je L_mode_starter
    cmp eax, APP_MODE_OVERWORLD
    je L_mode_overworld
    jmp L_do_blt

# --- APP_MODE_BATTLE ---
L_mode_battle:
    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    je L_bat_chk_anim
    call _update_capture_animation

L_bat_chk_anim:
    cmp DWORD PTR [_g_ctx + CTX_anim_active], 0
    je L_bat_hp_smooth

    inc DWORD PTR [_g_ctx + CTX_anim_tick]
    mov ecx, 4
    cmp DWORD PTR [_g_ctx + CTX_anim_effect], FX_CHURRASCADA
    jne L_bat_anim_cmp
    mov ecx, 3
L_bat_anim_cmp:
    cmp DWORD PTR [_g_ctx + CTX_anim_tick], ecx
    jl L_bat_hp_smooth

    mov DWORD PTR [_g_ctx + CTX_anim_tick], 0
    inc DWORD PTR [_g_ctx + CTX_anim_frame]
    mov eax, DWORD PTR [_g_ctx + CTX_anim_frame]

    cmp DWORD PTR [_g_ctx + CTX_anim_effect], FX_CHURRASCADA
    jne L_bat_anim_norm_shake
    cmp eax, 3
    jl L_bat_anim_chk_end
    cmp eax, 10
    jg L_bat_anim_chk_end
    mov edx, DWORD PTR [_g_ctx + CTX_anim_target]
    mov DWORD PTR [_g_ctx + CTX_shake_target], edx
    mov DWORD PTR [_g_ctx + CTX_shake_timer], 6
    jmp L_bat_anim_chk_end

L_bat_anim_norm_shake:
    cmp eax, 3
    jne L_bat_anim_chk_end
    mov edx, DWORD PTR [_g_ctx + CTX_anim_target]
    mov DWORD PTR [_g_ctx + CTX_shake_target], edx
    mov DWORD PTR [_g_ctx + CTX_shake_timer], 15

L_bat_anim_chk_end:
    cmp eax, DWORD PTR [_g_ctx + CTX_anim_total_frames]
    jl L_bat_hp_smooth
    mov DWORD PTR [_g_ctx + CTX_anim_active], 0
    call _advance_message

L_bat_hp_smooth:
    # Smooth player_display_hp -> (float)player.current_hp
    fild DWORD PTR [_g_ctx + CTX_player + PKMN_CURRENT_HP]  # st0 = target
    fld DWORD PTR [_g_ctx + CTX_player_display_hp]          # st0 = disp, st1 = target
    fcomi st(0), st(1)
    ja L_bat_php_dec
    jb L_bat_php_inc
    fstp st(0)
    fstp st(0)
    jmp L_bat_ehp_smooth

L_bat_php_dec:
    fsub DWORD PTR [L_flt_half]
    fcomi st(0), st(1)
    jae L_bat_php_store
    fstp st(0)
    fld st(0)
    jmp L_bat_php_store

L_bat_php_inc:
    fadd DWORD PTR [L_flt_half]
    fcomi st(0), st(1)
    jbe L_bat_php_store
    fstp st(0)
    fld st(0)

L_bat_php_store:
    fstp DWORD PTR [_g_ctx + CTX_player_display_hp]
    fstp st(0)

L_bat_ehp_smooth:
    # Smooth enemy_display_hp -> (float)enemy.current_hp (down only)
    fild DWORD PTR [_g_ctx + CTX_enemy + PKMN_CURRENT_HP]
    fld DWORD PTR [_g_ctx + CTX_enemy_display_hp]
    fcomi st(0), st(1)
    jbe L_bat_ehp_done
    fsub DWORD PTR [L_flt_half]
    fcomi st(0), st(1)
    jae L_bat_ehp_store
    fstp st(0)
    fld st(0)
L_bat_ehp_store:
    fstp DWORD PTR [_g_ctx + CTX_enemy_display_hp]
    fstp st(0)
    jmp L_bat_shake
L_bat_ehp_done:
    fstp st(0)
    fstp st(0)

L_bat_shake:
    cmp DWORD PTR [_g_ctx + CTX_shake_timer], 0
    jle L_bat_over_chk
    dec DWORD PTR [_g_ctx + CTX_shake_timer]

L_bat_over_chk:
    cmp DWORD PTR [_g_ctx + CTX_state], GUI_STATE_BATTLE_OVER
    jne L_bat_enter_trans

    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne L_bat_over_trans
    inc DWORD PTR [_g_ctx + CTX_battle_over_timer]
    cmp DWORD PTR [_g_ctx + CTX_battle_over_timer], 45
    jl L_bat_render
    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 1
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_dir], 1
    jmp L_bat_render

L_bat_over_trans:
    cmp DWORD PTR [_g_ctx + CTX_map_transition_dir], 1
    jne L_bat_render
    inc DWORD PTR [_g_ctx + CTX_map_transition_frame]
    cmp DWORD PTR [_g_ctx + CTX_map_transition_frame], 20
    jl L_bat_render
    call _finish_battle_and_exit
    cmp DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD
    jne L_bat_render
    mov DWORD PTR [_g_ctx + CTX_map_transition_dir], -1
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 20
    jmp L_bat_render

L_bat_enter_trans:
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    je L_bat_render
    cmp DWORD PTR [_g_ctx + CTX_map_transition_dir], -1
    jne L_bat_render
    dec DWORD PTR [_g_ctx + CTX_map_transition_frame]
    cmp DWORD PTR [_g_ctx + CTX_map_transition_frame], 0
    jg L_bat_render
    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 0

L_bat_render:
    push DWORD PTR [ebp - 20]
    call _render_scene
    add esp, 4
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    je L_do_blt
    fild DWORD PTR [_g_ctx + CTX_map_transition_frame]
    fdiv DWORD PTR [L_flt_20]
    fstp DWORD PTR [ebp - 64]
    push DWORD PTR [ebp - 64]
    push DWORD PTR [ebp - 20]
    call _render_shutter_transition
    add esp, 8
    jmp L_do_blt

# --- APP_MODE_TITLE / CHAR / STARTER ---
L_mode_title:
    push DWORD PTR [ebp - 20]
    call _render_title_screen
    add esp, 4
    jmp L_do_blt

L_mode_char:
    push DWORD PTR [ebp - 20]
    call _render_character_select
    add esp, 4
    jmp L_do_blt

L_mode_starter:
    push DWORD PTR [ebp - 20]
    call _render_starter_select
    add esp, 4
    jmp L_do_blt

# --- APP_MODE_OVERWORLD ---
L_mode_overworld:
    call _update_overworld_movement

    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    je L_ovw_render

    cmp DWORD PTR [_g_ctx + CTX_map_transition_dir], -1
    jne L_ovw_chk_start_bat
    dec DWORD PTR [_g_ctx + CTX_map_transition_frame]
    cmp DWORD PTR [_g_ctx + CTX_map_transition_frame], 0
    jg L_ovw_render
    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 0
    jmp L_ovw_render

L_ovw_chk_start_bat:
    cmp DWORD PTR [_g_ctx + CTX_map_transition_dir], 1
    jne L_ovw_render
    cmp DWORD PTR [_g_ctx + CTX_battle_transition_pending], 0
    je L_ovw_render
    inc DWORD PTR [_g_ctx + CTX_map_transition_frame]
    cmp DWORD PTR [_g_ctx + CTX_map_transition_frame], 20
    jl L_ovw_render

    # execute_start_overworld_battle(&pending_enemy1, has_e2 ? &pending_enemy2 : NULL, bg, is_wild, tag)
    push DWORD PTR [_g_ctx + CTX_pending_battle_tag]
    push DWORD PTR [_g_ctx + CTX_pending_is_wild]
    push DWORD PTR [_g_ctx + CTX_pending_bg]
    xor eax, eax
    cmp DWORD PTR [_g_ctx + CTX_pending_has_enemy2], 0
    je L_ovw_no_e2
    lea eax, [_g_ctx + CTX_pending_enemy2]
L_ovw_no_e2:
    push eax
    push OFFSET _g_ctx + CTX_pending_enemy1
    call _execute_start_overworld_battle
    add esp, 20

    mov DWORD PTR [_g_ctx + CTX_battle_transition_pending], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 1
    mov DWORD PTR [_g_ctx + CTX_map_transition_dir], -1
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 20

L_ovw_render:
    push DWORD PTR [ebp - 20]
    call _render_overworld_scene
    add esp, 4
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    je L_do_blt
    fild DWORD PTR [_g_ctx + CTX_map_transition_frame]
    fdiv DWORD PTR [L_flt_20]
    fstp DWORD PTR [ebp - 64]
    push DWORD PTR [ebp - 64]
    push DWORD PTR [ebp - 20]
    call _render_shutter_transition
    add esp, 8

L_do_blt:
    push SRCCOPY
    push 0
    push 0
    push DWORD PTR [ebp - 20]       # hdcMem
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push DWORD PTR [ebp - 16]       # hdcWin
    call _BitBlt@36

    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    push 16
    call _Sleep@4
    jmp L_main_loop

L_main_loop_end:
    push DWORD PTR [ebp - 28]       # oldBmp
    push DWORD PTR [ebp - 20]       # hdcMem
    call _SelectObject@8

    push DWORD PTR [ebp - 24]       # hbmMem
    call _DeleteObject@4

    push DWORD PTR [ebp - 20]       # hdcMem
    call _DeleteDC@4

    push DWORD PTR [ebp - 16]       # hdcWin
    push DWORD PTR [_g_hwnd]
    call _ReleaseDC@8

    call _cleanup_window_and_assets

L_loop_early_ret:
    add esp, 56
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void run_gui_game(void)
# ==============================================================================
.globl _run_gui_game
.def _run_gui_game; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _run_gui_game] Cria janela principal, inicializa audio/video, verifica save e entrega controle ao loop principal
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_run_gui_game:
    push ebp
    mov ebp, esp
    push esi
    push edi

    push CTX_TOTAL_SIZE
    push 0
    push OFFSET _g_ctx
    call _memset
    add esp, 12

    push OFFSET _g_ctx + CTX_player_state
    call _init_player_state
    add esp, 4

    # g_ctx.player = g_ctx.player_state.team[0]
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM]
    lea edi, [_g_ctx + CTX_player]
    mov ecx, (PKMN_SIZE / 4)
    rep movsd

    # create_rabito(&g_ctx.enemy, 5)
    push 5
    push OFFSET _g_ctx + CTX_enemy
    call _create_rabito
    add esp, 8

    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_TITLE
    mov DWORD PTR [_g_ctx + CTX_game_started], 0
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_VILA
    mov DWORD PTR [_g_ctx + CTX_player_tx], 15
    mov DWORD PTR [_g_ctx + CTX_player_ty], 10
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 255
    mov DWORD PTR [_g_ctx + CTX_lab_chosen_starter], -1

    call _init_default_care_stats
    call _sync_player_screen_pos

    push 0
    call _time
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_session_start_time], eax
    mov DWORD PTR [_g_ctx + CTX_total_play_time_seconds], 0

    push BG_FOREST
    call _init_common_window_and_assets
    add esp, 4

    call _run_main_window_loop

    pop edi
    pop esi
    pop ebp
    ret

# ==============================================================================
# int main(void)
# ==============================================================================
.globl _main
.def _main; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _main] Ponto de entrada do executavel: inicializa semente aleatoria (srand) e chama _run_gui_game
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_main:
    push ebp
    mov ebp, esp

    push 0
    call _time
    add esp, 4

    push eax
    call _srand
    add esp, 4

    call _run_gui_game

    xor eax, eax
    pop ebp
    ret
