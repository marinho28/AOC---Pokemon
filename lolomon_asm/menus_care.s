# ==================== INDICE DE BLOCOS: menus_care.s ====================
# Modulo: Menus do Overworld (9 Overlays), Sistema Cuidar (Tamagotchi), Loja, Equipe e Perfil
# Navegacao rapida: cada intervalo abaixo aponta o bloco responsavel no codigo.
# ------------------------------------------------------------------------------
#  Linhas   458 a   552 | _execute_character_select_action: Confirma escolha do personagem e inicia o jogo no Quarto/Casa
#  Linhas   554 a   615 | _execute_title_screen_action: Trata clique/tecla na Tela de Titulo (Novo Jogo ou Continuar Save existente)
#  Linhas   617 a   743 | _execute_starter_select_action: Entrega o Lolomon inicial escolhido ao time do jogador e atualiza progresso
#  Linhas   745 a   853 | _execute_care_action: Executa acoes do modo Cuidar (Alimentar, Brincar, Carinho) atualizando felicidade/fome/energia
#  Linhas   855 a   978 | _execute_start_menu_action: Navega pelas opcoes do Menu de Pausa (Equipe, Cuidar, Mochila, Salvar, Perfil, Sair)
#  Linhas   980 a  1022 | _execute_pokecenter_action: Trata opcoes da Lolo Store / Lolo Center (comprar itens ou curar equipe)
#  Linhas  1024 a  1146 | _execute_release_pokemon: Solta um Lolomon da equipe (com protecao para nao soltar o ultimo)
#  Linhas  1148 a  1196 | _execute_exit_confirm_action: Trata modal de confirmacao ao sair para o menu ou fechar o jogo
#  Linhas  1198 a  1293 | _execute_bag_ovw_action: Usa itens da Mochila fora da batalha (Pocao/Revive na equipe)
#  Linhas  1295 a  1335 | _execute_save_menu_action: Aciona salvamento do jogo a partir do Menu de Pausa
#  Linhas  1337 a  1660 | _find_giralolo_in_team: Localiza se o jogador possui o lendario Giralolo na equipe
#  Linhas  1662 a  2212 | _render_learn_move_modal: Renderiza modal especial para ensinar novo golpe (ex: golpe assinatura do Giralolo)
#  Linhas  2214 a  6048 | _render_overworld_menus: Despachante grafico de todos os 9 overlays/menus do Overworld
#    -> Linhas  2250 a  2558 | L_rom_dialog: SUB-BLOCO [Menu Overlay 1]: Caixa de Dialogo com NPCs e avisos
#    -> Linhas  2560 a  2738 | L_rom_pokecenter: SUB-BLOCO [Menu Overlay 2]: Interface da Lolo Store / Pokecenter
#    -> Linhas  2740 a  2877 | L_rom_start_menu: SUB-BLOCO [Menu Overlay 3]: Menu de Pausa lateral (Start Menu)
#    -> Linhas  2879 a  3925 | L_rom_care_menu: SUB-BLOCO [Menu Overlay 4]: Tela interativa de Cuidar (Tamagotchi: fome, carinho, diversao)
#    -> Linhas  3927 a  4739 | L_rom_team_menu: SUB-BLOCO [Menu Overlay 5]: Tela de Gerenciamento da Equipe (ate 6 Lolomons)
#    -> Linhas  4741 a  5098 | L_rom_bag_menu: SUB-BLOCO [Menu Overlay 6]: Tela da Mochila no Overworld (itens e quantidades)
#    -> Linhas  5100 a  5416 | L_rom_save_menu: SUB-BLOCO [Menu Overlay 7]: Tela de confirmacao de Salvamento
#    -> Linhas  5418 a  5820 | L_rom_profile_menu: SUB-BLOCO [Menu Overlay 8]: Cartao de Perfil do Treinador (tempo de jogo, insignias, capturas)
#    -> Linhas  5822 a  6048 | L_rom_exit_confirm: SUB-BLOCO [Menu Overlay 9]: Modal de Confirmacao de Saida
# ==================== FIM DO INDICE ====================

# ==============================================================================
# menus_care.s — Fase 6: Overworld Menu Actions, Care (Pou), Giralolo Learn Move
#                & Overworld Menu Overlay Renderer
# Target: mingw32 (32-bit IA-32, GNU as 2.28, .intel_syntax noprefix)
# ==============================================================================
.intel_syntax noprefix
.include "lolomon_defs.inc"

# ------------------------------------------------------------------------------
# External Symbols
# ------------------------------------------------------------------------------
.extern _g_ctx
.extern _g_hwnd

# Audio / Save / Overworld / Pokemon / Types / Render helpers
.extern _play_sfx
.extern _init_player_state
.extern _init_default_care_stats
.extern _sync_player_screen_pos
.extern _does_save_file_exist
.extern _save_game_to_file
.extern _load_game_from_file
.extern _format_play_time
.extern _trigger_overworld_interaction
.extern _get_map_title

.extern _create_bearso
.extern _create_lavitite
.extern _create_tubarina
.extern _get_move_by_id
.extern _is_fainted
.extern _use_potion
.extern _use_revive
.extern _get_type_name
.extern _get_type_color

.extern _draw_fill_rect
.extern _draw_round_box
.extern _draw_text_rect
.extern _draw_ui_btn
.extern _draw_alpha_bitmap
.extern _draw_alpha_bitmap_rect
.extern _draw_contact_shadow

# CRT & Win32
.extern _memset
.extern _memcpy
.extern _strncpy
.extern _strlen
.extern _snprintf
.extern _time

.extern _DestroyWindow@4
.extern _CreateSolidBrush@4
.extern _CreatePen@12
.extern _SelectObject@8
.extern _DeleteObject@4
.extern _GetStockObject@4
.extern _RoundRect@28
.extern _Ellipse@20
.extern _Rectangle@20
.extern _Polygon@12
.extern _SetBkMode@8
.extern _SetTextColor@8
.extern _TextOutA@20
.extern _DrawTextA@20

# ==============================================================================
# .rodata — Strings, Tables & Float Constants
# ==============================================================================
.section .rodata

.align 4
L_LEARN_POOL:
    .long 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16

# Float/Double constants for Care animations (x87)
.align 8
L_dbl_010:   .double 0.10
L_dbl_3:     .double 3.0
L_dbl_38:    .double 38.0
L_dbl_16:    .double 16.0
L_dbl_pi:    .double 3.141592653589793
L_dbl_2pi:   .double 6.283185307179586
L_dbl_4pi:   .double 12.566370614359172
L_dbl_065:   .double 0.65
L_dbl_035:   .double 0.35
L_dbl_126:   .double 126.0
L_dbl_110:   .double 110.0
L_dbl_45:    .double 45.0
L_dbl_1047:  .double 1.047
L_dbl_03:    .double 0.3
L_dbl_18:    .double 18.0
L_dbl_44:    .double 44.0
L_dbl_14:    .double 14.0
L_dbl_34:    .double 34.0
L_dbl_58:    .double 58.0
L_dbl_6:     .double 6.0
L_dbl_10:    .double 10.0
L_dbl_115:   .double 115.0

# General strings
L_str_savefile:     .asciz "savegame.bin"
L_str_bruno:        .asciz "Bruno"
L_str_bianca:       .asciz "Bianca"
L_str_BRUNO:        .asciz "BRUNO"
L_str_BIANCA:       .asciz "BIANCA"
L_str_empty:        .asciz ""
L_str_slash:        .asciz "/"

L_str_intro_dialog:
    .asciz "Bom dia, %s! Desca as escadas para a sala e va ate o Laboratorio do Prof. Carvalho ao lado para escolher seu primeiro Lolomon!"
L_str_no_save:
    .asciz "Nenhum jogo salvo encontrado!"
L_str_starter_dialog:
    .asciz "Excelente escolha, %s! %s agora e seu parceiro oficial de jornada! O mundo e o Bosque la fora esperam por voces!"

# Care feedback strings
L_str_care_feed:
    .asciz "%s devorou o petisco com muita alegria!"
L_str_care_brush:
    .asciz "%s ficou brilhando e super cheiroso!"
L_str_care_pet:
    .asciz "%s adorou o carinho e deu um pulinho feliz!"
L_str_care_hint:
    .asciz "Escolha Alimentar, Escovar ou Carinho (ou clique no Lolomon)!"

# Start menu warning dialogs
L_str_no_team_dlg:
    .asciz "Voce ainda nao possui nenhum Lolomon na equipe! Visite o Laboratorio do Prof. Carvalho!"
L_str_no_care_dlg:
    .asciz "Voce ainda nao possui nenhum Lolomon para cuidar! Escolha o primeiro no Laboratorio!"

# Release & Learn messages
L_str_release_ok:
    .asciz "Sucesso! %s foi libertado na natureza."
L_str_learn_known:
    .asciz "%s ja conhece esse golpe!"
L_str_learn_ok:
    .asciz "%s aprendeu %s!"
L_str_learn_hdr_fmt:
    .asciz "APRENDER GOLPE - %s"
L_str_learn_step1:
    .asciz "1. Golpe a SUBSTITUIR:"
L_str_learn_step2:
    .asciz "2. NOVO golpe (qualquer golpe do jogo):"
L_str_learn_slot_fmt:
    .asciz "%s  P:%d  PP:%d"
L_str_learn_grid_fmt:
    .asciz "%s P:%d"
L_str_learn_tip1:
    .asciz "[Setas] Escolher slot  [A] Confirmar  [B] Fechar"
L_str_learn_tip2:
    .asciz "[Setas] Escolher golpe  [A] Aprender  [B] Voltar"
L_str_voltar_b:
    .asciz "VOLTAR [B]"

# Dialog speakers & prompts
L_str_spk_prof:     .asciz "PROF. CARVALHO"
L_str_spk_mae:      .asciz "MAE"
L_str_spk_lider:    .asciz "LIDER DA TERRA"
L_str_spk_disc:     .asciz "DISCIPULO"
L_str_prompt_bat:   .asciz "[ Pressione ESPACO/ENTER ou Clique para INICIAR BATALHA! ]"
L_str_prompt_cont:  .asciz "[ Pressione ESPACO/ENTER ou Clique para continuar ]"
L_str_page_fmt:     .asciz "%d/%d"

# Lolo Store
L_str_shop_title:   .asciz "LOLOSTORE OFICIAL - ITENS DE BATALHA"
L_str_shop_cred:    .asciz "Seus Creditos: %d Cr."
L_str_shop_0:       .asciz "COMPRAR CAPSULA AOC (30 Cr.) - Captura se HP*4 < HP_max"
L_str_shop_1:       .asciz "COMPRAR POCAO (50 Cr.) - Cura 40% do HP"
L_str_shop_2:       .asciz "COMPRAR REVIVE (150 Cr.) - Revive com 50% do HP"
L_str_shop_3:       .asciz "SAIR DA LOLOSTORE"
L_str_fmt_arrow:    .asciz "> %s"
L_str_fmt_plain:    .asciz "%s"
L_str_fmt_both:     .asciz "> %s <"
L_str_shop_own:     .asciz "Mochila: x%d"

.align 4
L_shop_btns:
    .long L_str_shop_0, L_str_shop_1, L_str_shop_2, L_str_shop_3
L_shop_y:
    .long 212, 274, 336, 412

# Start Menu
L_str_start_hdr:    .asciz "MENU DE START"
L_str_sm_0:         .asciz "LOLOMONS"
L_str_sm_1:         .asciz "CUIDAR"
L_str_sm_2:         .asciz "BOLSA"
L_str_sm_3:         .asciz "SALVAR O JOGO"
L_str_sm_4:         .asciz "PERFIL"
L_str_sm_5:         .asciz "MENU PRINCIPAL"
L_str_sm_6:         .asciz "FECHAR O JOGO"
L_str_sm_7:         .asciz "VOLTAR AO MAPA"

.align 4
L_start_opts:
    .long L_str_sm_0, L_str_sm_1, L_str_sm_2, L_str_sm_3
    .long L_str_sm_4, L_str_sm_5, L_str_sm_6, L_str_sm_7
# COLORREF = 0x00BBGGRR
L_start_norm_cols:
    .long 0x00402A1E, 0x004A2A5C, 0x00402A1E, 0x00402A1E
    .long 0x00402A1E, 0x004E3620, 0x0020203E, 0x00382D26
L_start_hov_cols:
    .long 0x00B97337, 0x00804EC3, 0x00B97337, 0x00B97337
    .long 0x00B97337, 0x00AF6E37, 0x002A30AF, 0x00645041

# Care Menu
L_str_care_title:   .asciz "CUIDAR DO LOLOMON"
L_str_mood_rad:     .asciz "RADIANTE!"
L_str_mood_fel:     .asciz "FELIZ"
L_str_mood_tranq:   .asciz "TRANQUILO"
L_str_mood_car:     .asciz "CARENTE"
L_str_lt:           .asciz "<"
L_str_gt:           .asciz ">"
L_str_care_mon_fmt: .asciz "%s (Lv.%d)  [%d/%d]"
L_str_mood_hdr:     .asciz "HUMOR ATUAL:"
L_str_bar_0:        .asciz "ALIMENTACAO"
L_str_bar_1:        .asciz "HIGIENE"
L_str_bar_2:        .asciz "CARINHO"
L_str_pct_fmt:      .asciz "%d%%"
L_str_cbtn_0:       .asciz "ALIMENTAR"
L_str_cbtn_1:       .asciz "ESCOVAR"
L_str_cbtn_2:       .asciz "CARINHO"
L_str_cbtn_3:       .asciz "VOLTAR [B]"
L_str_care_footer:  .asciz "[Esq/Dir] Acao | [Cima/Baixo] Trocar Lolomon | [Espaco/Enter] Usar | [B/Esc] Voltar"

.align 4
L_care_bar_names:
    .long L_str_bar_0, L_str_bar_1, L_str_bar_2
L_care_bar_cols:
    .long 0x003496F0, 0x00F0C84B, 0x009460F2
L_care_btns:
    .long L_str_cbtn_0, L_str_cbtn_1, L_str_cbtn_2, L_str_cbtn_3
L_care_norm_cols:
    .long 0x002266B4, 0x00AA8028, 0x007240BA, 0x002A2A82
L_care_hov_cols:
    .long 0x00308CE6, 0x00E0AF3E, 0x009158EB, 0x00343AB9

# Team Menu
L_str_team_hdr:     .asciz "SUA EQUIPE LOLOMON (%d / 6)"
L_str_team_sub:     .asciz "[A/ESPACO] Tornar LIDER | [SELECT/SETAS ESQ/DIR] Focar [LIBERAR] | [B/ESC] Voltar"
L_str_team_lead:    .asciz " [LIDER]"
L_str_team_l1:      .asciz "%s (Lv.%d)%s | HP: %d/%d | EXP: %d/%d"
L_str_team_l2:      .asciz "Tipo: %s%s%s | ATQ:%d DEF:%d AGI:%d"
L_str_team_l3:      .asciz "Golpes: %s (%d), %s (%d), %s (%d)"
L_str_lib_foc:      .asciz "> LIBERAR <"
L_str_lib_norm:     .asciz "LIBERAR"
L_str_back_foc:     .asciz "> VOLTAR AO MENU [B] <"
L_str_back_norm:    .asciz "VOLTAR AO MENU [B]"
L_str_golpes_g:     .asciz "GOLPES [G]"
L_str_rel_title:    .asciz "LIBERTAR LOLOMON?"
L_str_rel_q1:       .asciz "Deseja realmente libertar %s (Nv.%d)?"
L_str_rel_q2:       .asciz "Ele voltara para o seu habitat natural e saira permanentemente da equipe."
L_str_rel_yes_f:    .asciz "> SIM, LIBERTAR <"
L_str_rel_yes_n:    .asciz "SIM, LIBERTAR"
L_str_rel_can_f:    .asciz "> CANCELAR <"
L_str_rel_can_n:    .asciz "CANCELAR"
L_str_rel_err_t:    .asciz "NAO E POSSIVEL LIBERTAR"
L_str_rel_err_1:    .asciz "Voce nao pode libertar seu unico Lolomon!"
L_str_rel_err_2:    .asciz "Sua equipe precisa de pelo menos 1 Lolomon para continuar!"
L_str_rel_err_ok:   .asciz "> ENTENDIDO [A] <"

# Bag Menu
L_str_bag_title:    .asciz "BOLSA DE ITENS"
L_str_bag_cred:     .asciz "Saldo Disponivel: %d Creditos"
L_str_bag_qtd:      .asciz "Quantidade: x%d"
L_str_bag_use_f:    .asciz "> USAR [A] <"
L_str_bag_use_hp:   .asciz "USAR (HP)"
L_str_bag_use_rev:  .asciz "USAR (REV)"
L_str_bag_battle:   .asciz "EM BATALHA"

# Save Menu
L_str_save_title:   .asciz "SALVAR O PROGRESSO"
L_str_save_p:       .asciz "Treinador: %s (ID #20261)"
L_str_save_l:       .asciz "Localizacao: %s"
L_str_save_b:       .asciz "Insignias de Ginasio: %s"
L_str_save_b1:      .asciz "1 / 8 (Insignia da Terra)"
L_str_save_b0:      .asciz "0 / 8"
L_str_save_t:       .asciz "Tempo Total de Jogo: %s"
L_str_save_q:       .asciz "Equipe: %d Lolomon(s) | Saldo: %d Cr."
L_str_save_msg_ok:  .asciz "Jogo salvo (slot unico) em savegame.bin!"
L_str_save_msg_err: .asciz "Erro ao gravar savegame.bin!"
L_str_save_msg_ask: .asciz "Deseja sobrescrever o save atual?"
L_str_save_btn1_f:  .asciz "> SALVAR [A] <"
L_str_save_btn1_n:  .asciz "SALVAR JOGO"
L_str_save_btn2_f:  .asciz "> VOLTAR [B] <"
L_str_save_btn2_n:  .asciz "VOLTAR"

# Profile Menu
L_str_prof_title:   .asciz "CARTAO DE TREINADOR / PERFIL"
L_str_prof_sub:     .asciz "Liga Oficial de Lolomons - Projeto AOC"
L_str_prof_name:    .asciz "NOME: %s (UNIFESP)"
L_str_prof_id:      .asciz "ID No: 20261"
L_str_prof_cred:    .asciz "DINHEIRO: %d Creditos"
L_str_prof_team:    .asciz "LOLOMONS NA EQUIPE: %d / %d"
L_str_prof_time:    .asciz "TEMPO TOTAL DE JOGO:  %s"
L_str_prof_tnote:   .asciz "(Computado com precisao em tempo real da sessao e save)"
L_str_prof_bhdr:    .asciz "INSIGNIAS DE GINASIO: %d / 8"
L_str_prof_g1_y:    .asciz "[*] 1. INSIGNIA DA TERRA - CONQUISTADA!"
L_str_prof_g1_n:    .asciz "[ ] 1. INSIGNIA DA TERRA - PENDENTE"
L_str_prof_g1_sy:   .asciz "Conquistada ao derrotar o Lider Richterino no Ginasio de Terra!"
L_str_prof_g1_sn:   .asciz "Obtida ao derrotar o Lider no Ginasio de Terra (ao norte da Cidade Principal)."
L_str_prof_back_f:  .asciz "> VOLTAR AO MENU [A/B] <"
L_str_prof_back_n:  .asciz "VOLTAR AO MENU [A/B]"

L_str_fb_0:         .asciz "2. Cascata (Agua)"
L_str_fb_1:         .asciz "3. Vulcao (Fogo)"
L_str_fb_2:         .asciz "4. Arco-Iris (Planta)"
L_str_fb_3:         .asciz "5. Trovao (Eletrico)"
L_str_fb_4:         .asciz "6. Alma"
L_str_fb_5:         .asciz "7. Pantano"
L_str_fb_6:         .asciz "8. Vulcao II"

.align 4
L_future_badges:
    .long L_str_fb_0, L_str_fb_1, L_str_fb_2, L_str_fb_3
    .long L_str_fb_4, L_str_fb_5, L_str_fb_6

# Exit Confirm Menu
L_str_exit_t1:      .asciz "VOLTAR AO MENU PRINCIPAL"
L_str_exit_t2:      .asciz "FECHAR O JOGO"
L_str_exit_q1:      .asciz "Deseja salvar seu progresso antes de sair?"
L_str_exit_s1:      .asciz "Se salvar, seus Lolomons, itens e posicao ficarao salvos em savegame.bin.\nSe sair sem salvar, alteracoes recentes serao perdidas."
L_str_exit_s2:      .asciz "Se salvar agora, voce podera continuar exatamente de onde parou.\nSe sair sem salvar, alteracoes recentes serao perdidas."
L_str_exit_b1_f:    .asciz "> SALVAR E SAIR [A] <"
L_str_exit_b1_n:    .asciz "SALVAR E SAIR"
L_str_exit_b2_f:    .asciz "> SAIR S/ SALVAR <"
L_str_exit_b2_n:    .asciz "SAIR S/ SALVAR"
L_str_exit_b3_f:    .asciz "> CANCELAR [B] <"
L_str_exit_b3_n:    .asciz "CANCELAR [B]"

# ==============================================================================
# .text — Local GBA Key Helpers
# ==============================================================================
.section .text

L_mc_is_gba_up:
    cmp eax, VK_UP
    je L_mc_key_yes
    cmp eax, 'W'
    je L_mc_key_yes
    cmp eax, 'w'
    je L_mc_key_yes
    xor eax, eax
    ret

L_mc_is_gba_down:
    cmp eax, VK_DOWN
    je L_mc_key_yes
    cmp eax, 'S'
    je L_mc_key_yes
    cmp eax, 's'
    je L_mc_key_yes
    xor eax, eax
    ret

L_mc_is_gba_left:
    cmp eax, VK_LEFT
    je L_mc_key_yes
    cmp eax, 'A'
    je L_mc_key_yes
    cmp eax, 'a'
    je L_mc_key_yes
    xor eax, eax
    ret

L_mc_is_gba_right:
    cmp eax, VK_RIGHT
    je L_mc_key_yes
    cmp eax, 'D'
    je L_mc_key_yes
    cmp eax, 'd'
    je L_mc_key_yes
    xor eax, eax
    ret

L_mc_is_gba_btn_a:
    cmp eax, 'Z'
    je L_mc_key_yes
    cmp eax, 'z'
    je L_mc_key_yes
    cmp eax, 'J'
    je L_mc_key_yes
    cmp eax, 'j'
    je L_mc_key_yes
    cmp eax, VK_SPACE
    je L_mc_key_yes
    cmp eax, VK_RETURN
    je L_mc_key_yes
    xor eax, eax
    ret

L_mc_is_gba_btn_b:
    cmp eax, 'X'
    je L_mc_key_yes
    cmp eax, 'x'
    je L_mc_key_yes
    cmp eax, 'K'
    je L_mc_key_yes
    cmp eax, 'k'
    je L_mc_key_yes
    cmp eax, VK_ESCAPE
    je L_mc_key_yes
    cmp eax, VK_BACK
    je L_mc_key_yes
    xor eax, eax
    ret

L_mc_is_gba_start:
    cmp eax, VK_RETURN
    je L_mc_key_yes
    cmp eax, 'M'
    je L_mc_key_yes
    cmp eax, 'm'
    je L_mc_key_yes
    xor eax, eax
    ret

L_mc_key_yes:
    mov eax, 1
    ret

# ==============================================================================
# 1. _execute_character_select_action(int gender)
# ==============================================================================
.globl _execute_character_select_action
.def _execute_character_select_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_character_select_action] Confirma escolha do personagem e inicia o jogo no Quarto/Casa
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_character_select_action:
    push ebp
    mov ebp, esp
    push ebx

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov ebx, DWORD PTR [ebp + 8]    # gender
    cmp ebx, 0
    jl L_csa_def_g
    cmp ebx, 1
    jle L_csa_g_ok
L_csa_def_g:
    xor ebx, ebx
L_csa_g_ok:
    mov DWORD PTR [_g_ctx + CTX_player_gender], ebx

    lea eax, [_g_ctx + CTX_player_state]
    push eax
    call _init_player_state
    add esp, 4

    mov DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_QUARTO
    mov DWORD PTR [_g_ctx + CTX_player_tx], 15
    mov DWORD PTR [_g_ctx + CTX_player_ty], 7
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_LEFT

    call _sync_player_screen_pos

    xor eax, eax
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], eax
    mov DWORD PTR [_g_ctx + CTX_fixed_bosque_done], eax
    mov DWORD PTR [_g_ctx + CTX_gym_trainer1_done], eax
    mov DWORD PTR [_g_ctx + CTX_gym_trainer2_done], eax
    mov DWORD PTR [_g_ctx + CTX_gym_leader_defeated], eax
    mov DWORD PTR [_g_ctx + CTX_has_earth_badge], eax
    mov DWORD PTR [_g_ctx + CTX_giralolo_done], eax
    mov DWORD PTR [_g_ctx + CTX_learn_stage], eax
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], eax
    mov DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], eax
    mov DWORD PTR [_g_ctx + CTX_lab_chosen_starter], -1
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_NONE
    mov DWORD PTR [_g_ctx + CTX_lab_intro_timer], eax
    mov DWORD PTR [_g_ctx + CTX_lab_intro_walk_steps_left], eax
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], eax
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], eax

    push 32
    push 0
    lea ecx, [_g_ctx + CTX_ovw_dialog_speaker]
    push ecx
    call _memset
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker], 3

    push 0
    call _time
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_session_start_time], eax
    mov DWORD PTR [_g_ctx + CTX_total_play_time_seconds], 0
    mov DWORD PTR [_g_ctx + CTX_game_started], 1

    lea eax, [L_str_bruno]
    cmp ebx, GENDER_MALE
    je L_csa_name_ok
    lea eax, [L_str_bianca]
L_csa_name_ok:
    push eax
    push OFFSET L_str_intro_dialog
    push 256
    lea ecx, [_g_ctx + CTX_ovw_dialog]
    push ecx
    call _snprintf
    add esp, 16

    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 0
    call _init_default_care_stats
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD

    pop ebx
    pop ebp
    ret

# ==============================================================================
# 2. _execute_title_screen_action(void)
# ==============================================================================
.globl _execute_title_screen_action
.def _execute_title_screen_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_title_screen_action] Trata clique/tecla na Tela de Titulo (Novo Jogo ou Continuar Save existente)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_title_screen_action:
    push ebp
    mov ebp, esp

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov eax, DWORD PTR [_g_ctx + CTX_title_cursor]
    cmp eax, 0
    je L_tsa_new
    cmp eax, 1
    je L_tsa_load
    cmp eax, 2
    je L_tsa_quit
    jmp L_tsa_done

L_tsa_new:
    mov DWORD PTR [_g_ctx + CTX_title_notice_timer], 0
    mov DWORD PTR [_g_ctx + CTX_char_select_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_CHARACTER_SELECT
    jmp L_tsa_done

L_tsa_load:
    push OFFSET L_str_savefile
    call _does_save_file_exist
    add esp, 4
    test eax, eax
    jz L_tsa_no_save
    push OFFSET L_str_savefile
    call _load_game_from_file
    add esp, 4
    test eax, eax
    jz L_tsa_no_save
    mov DWORD PTR [_g_ctx + CTX_title_notice_timer], 0
    jmp L_tsa_done

L_tsa_no_save:
    push OFFSET L_str_no_save
    push 96
    lea ecx, [_g_ctx + CTX_title_notice]
    push ecx
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_title_notice_timer], 150
    jmp L_tsa_done

L_tsa_quit:
    push DWORD PTR [_g_hwnd]
    call _DestroyWindow@4

L_tsa_done:
    pop ebp
    ret

# ==============================================================================
# 3. _execute_starter_select_action(int idx)
# ==============================================================================
.globl _execute_starter_select_action
.def _execute_starter_select_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_starter_select_action] Entrega o Lolomon inicial escolhido ao time do jogador e atualiza progresso
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_starter_select_action:
    push ebp
    mov ebp, esp
    sub esp, 736                    # local Pokemon p at [ebp - 736]
    push ebx

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov ebx, DWORD PTR [ebp + 8]    # idx
    cmp ebx, 0
    jl L_ssa_done
    cmp ebx, 2
    jg L_ssa_done

    lea eax, [ebp - 736]            # &p
    push 5                          # level = 5
    push eax                        # sret = &p
    cmp ebx, 0
    je L_ssa_c0
    cmp ebx, 1
    je L_ssa_c1
    call _create_tubarina
    jmp L_ssa_created
L_ssa_c0:
    call _create_bearso
    jmp L_ssa_created
L_ssa_c1:
    call _create_lavitite
L_ssa_created:
    add esp, 8

    # g_ctx.player_state.team[0] = p
    push PKMN_SIZE
    lea eax, [ebp - 736]
    push eax
    lea ecx, [_g_ctx + CTX_player_state + PS_TEAM]
    push ecx
    call _memcpy
    add esp, 12

    mov DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 1
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], 0

    # g_ctx.player = p
    push PKMN_SIZE
    lea eax, [ebp - 736]
    push eax
    lea ecx, [_g_ctx + CTX_player]
    push ecx
    call _memcpy
    add esp, 12

    mov DWORD PTR [_g_ctx + CTX_care_stats + CARE_HUNGER], 65
    mov DWORD PTR [_g_ctx + CTX_care_stats + CARE_HYGIENE], 65
    mov DWORD PTR [_g_ctx + CTX_care_stats + CARE_AFFECTION], 65

    mov DWORD PTR [_g_ctx + CTX_lab_chosen_starter], ebx
    mov DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], 1
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_NONE
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_LABORATORIO

    cmp DWORD PTR [_g_ctx + CTX_player_ty], 6
    je L_ssa_dir_up
    cmp DWORD PTR [_g_ctx + CTX_player_tx], 6
    je L_ssa_dir_right
    cmp DWORD PTR [_g_ctx + CTX_player_tx], 13
    je L_ssa_dir_left
    # fallback tile based on idx
    mov eax, 7
    cmp ebx, 0
    je L_ssa_set_pos
    mov eax, 9
    cmp ebx, 1
    je L_ssa_set_pos
    mov eax, 11
L_ssa_set_pos:
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], 6
L_ssa_dir_up:
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    jmp L_ssa_sync
L_ssa_dir_right:
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_RIGHT
    jmp L_ssa_sync
L_ssa_dir_left:
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_LEFT
L_ssa_sync:
    call _sync_player_screen_pos

    lea eax, [L_str_bruno]
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_MALE
    je L_ssa_pname_ok
    lea eax, [L_str_bianca]
L_ssa_pname_ok:
    lea edx, [ebp - 736 + PKMN_NAME]
    push edx
    push eax
    push OFFSET L_str_starter_dialog
    push 256
    lea ecx, [_g_ctx + CTX_ovw_dialog]
    push ecx
    call _snprintf
    add esp, 20

    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD

L_ssa_done:
    pop ebx
    mov esp, ebp
    pop ebp
    ret

# ==============================================================================
# 4. _execute_care_action(int idx)
# ==============================================================================
.globl _execute_care_action
.def _execute_care_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_care_action] Executa acoes do modo Cuidar (Alimentar, Brincar, Carinho) atualizando felicidade/fome/energia
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_care_action:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov ebx, DWORD PTR [ebp + 8]    # idx
    cmp ebx, 3
    jne L_ca_check_team
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 0
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU
    jmp L_ca_done

L_ca_check_team:
    mov ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    test ecx, ecx
    jle L_ca_done

    mov eax, DWORD PTR [_g_ctx + CTX_care_mon_idx]
    cmp eax, 0
    jl L_ca_fix_idx
    cmp eax, ecx
    jl L_ca_idx_ok
L_ca_fix_idx:
    xor eax, eax
    mov DWORD PTR [_g_ctx + CTX_care_mon_idx], 0
L_ca_idx_ok:
    # esi = &team[care_mon_idx], edi = &care_stats[care_mon_idx]
    imul edx, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + edx]
    imul edx, eax, CARE_SIZE
    lea edi, [_g_ctx + CTX_care_stats + edx]

    cmp ebx, 0
    je L_ca_feed
    cmp ebx, 1
    je L_ca_brush
    cmp ebx, 2
    je L_ca_pet
    jmp L_ca_done

L_ca_feed:
    mov eax, DWORD PTR [edi + CARE_HUNGER]
    add eax, 25
    cmp eax, 100
    jle L_ca_f_ok
    mov eax, 100
L_ca_f_ok:
    mov DWORD PTR [edi + CARE_HUNGER], eax
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 1
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 38
    lea eax, [L_str_care_feed]
    jmp L_ca_fmt

L_ca_brush:
    mov eax, DWORD PTR [edi + CARE_HYGIENE]
    add eax, 25
    cmp eax, 100
    jle L_ca_b_ok
    mov eax, 100
L_ca_b_ok:
    mov DWORD PTR [edi + CARE_HYGIENE], eax
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 2
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 38
    lea eax, [L_str_care_brush]
    jmp L_ca_fmt

L_ca_pet:
    mov eax, DWORD PTR [edi + CARE_AFFECTION]
    add eax, 25
    cmp eax, 100
    jle L_ca_p_ok
    mov eax, 100
L_ca_p_ok:
    mov DWORD PTR [edi + CARE_AFFECTION], eax
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 3
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 38
    lea eax, [L_str_care_pet]

L_ca_fmt:
    lea edx, [esi + PKMN_NAME]
    push edx
    push eax
    push 128
    lea ecx, [_g_ctx + CTX_care_feedback]
    push ecx
    call _snprintf
    add esp, 16

L_ca_done:
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 5. _execute_start_menu_action(int idx)
# ==============================================================================
.globl _execute_start_menu_action
.def _execute_start_menu_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_start_menu_action] Navega pelas opcoes do Menu de Pausa (Equipe, Cuidar, Mochila, Salvar, Perfil, Sair)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_start_menu_action:
    push ebp
    mov ebp, esp
    push ebx

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov ebx, DWORD PTR [ebp + 8]    # idx
    cmp ebx, 0
    je L_sma_0
    cmp ebx, 1
    je L_sma_1
    cmp ebx, 2
    je L_sma_2
    cmp ebx, 3
    je L_sma_3
    cmp ebx, 4
    je L_sma_4
    cmp ebx, 5
    je L_sma_5
    cmp ebx, 6
    je L_sma_6
    cmp ebx, 7
    je L_sma_7
    jmp L_sma_done

L_sma_0:
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne L_sma_0_open
    push OFFSET L_str_no_team_dlg
    push 256
    lea ecx, [_g_ctx + CTX_ovw_dialog]
    push ecx
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp L_sma_done
L_sma_0_open:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_TEAM_MENU
    mov DWORD PTR [_g_ctx + CTX_team_menu_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_team_lib_focus], 0
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    mov BYTE PTR [_g_ctx + CTX_release_msg], 0
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jmp L_sma_done

L_sma_1:
    mov ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    test ecx, ecx
    jnz L_sma_1_open
    push OFFSET L_str_no_care_dlg
    push 256
    lea ecx, [_g_ctx + CTX_ovw_dialog]
    push ecx
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp L_sma_done
L_sma_1_open:
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    cmp eax, 0
    jl L_sma_1_zero
    cmp eax, ecx
    jl L_sma_1_ok
L_sma_1_zero:
    xor eax, eax
L_sma_1_ok:
    mov DWORD PTR [_g_ctx + CTX_care_mon_idx], eax
    mov DWORD PTR [_g_ctx + CTX_care_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 0
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    push OFFSET L_str_care_hint
    push 128
    lea ecx, [_g_ctx + CTX_care_feedback]
    push ecx
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_CARE_MENU
    jmp L_sma_done

L_sma_2:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_BAG_MENU
    mov DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], 0
    jmp L_sma_done

L_sma_3:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_SAVE_MENU
    mov DWORD PTR [_g_ctx + CTX_save_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_save_success_flag], 0
    jmp L_sma_done

L_sma_4:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_PROFILE_MENU
    jmp L_sma_done

L_sma_5:
    mov DWORD PTR [_g_ctx + CTX_exit_target_mode], 1
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_EXIT_CONFIRM
    jmp L_sma_done

L_sma_6:
    mov DWORD PTR [_g_ctx + CTX_exit_target_mode], 2
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_EXIT_CONFIRM
    jmp L_sma_done

L_sma_7:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE

L_sma_done:
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 6. _execute_pokecenter_action(int idx)
# ==============================================================================
.globl _execute_pokecenter_action
.def _execute_pokecenter_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_pokecenter_action] Trata opcoes da Lolo Store / Lolo Center (comprar itens ou curar equipe)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_pokecenter_action:
    push ebp
    mov ebp, esp
    push ebx

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov ebx, DWORD PTR [ebp + 8]    # idx
    cmp ebx, 0
    jl L_pca_done
    cmp ebx, 2
    jg L_pca_check3

    imul eax, ebx, ITEM_SIZE
    lea edx, [_g_ctx + CTX_player_state + PS_BAG + eax]
    mov ecx, DWORD PTR [edx + ITEM_PRICE]
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS]
    cmp eax, ecx
    jl L_pca_done
    sub eax, ecx
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS], eax
    inc DWORD PTR [edx + ITEM_COUNT]
    jmp L_pca_done

L_pca_check3:
    cmp ebx, 3
    jne L_pca_done
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE

L_pca_done:
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 7. _execute_release_pokemon(int target)
# ==============================================================================
.globl _execute_release_pokemon
.def _execute_release_pokemon; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_release_pokemon] Solta um Lolomon da equipe (com protecao para nao soltar o ultimo)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_release_pokemon:
    push ebp
    mov ebp, esp
    sub esp, 32                     # char rName[32] at [ebp - 32]
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [ebp + 8]    # target
    cmp ebx, 0
    jl L_rp_done
    cmp ebx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge L_rp_done

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    imul eax, ebx, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax + PKMN_NAME]
    push 31
    push esi
    lea edi, [ebp - 32]
    push edi
    call _strncpy
    add esp, 12
    mov BYTE PTR [ebp - 1], 0

    # Shift team[k] = team[k+1] and care_stats[k] = care_stats[k+1]
    mov esi, ebx                    # k = target
L_rp_loop:
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    dec eax
    cmp esi, eax
    jge L_rp_loop_end

    imul eax, esi, PKMN_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    lea edx, [edi + PKMN_SIZE]
    push PKMN_SIZE
    push edx
    push edi
    call _memcpy
    add esp, 12

    imul eax, esi, CARE_SIZE
    lea edi, [_g_ctx + CTX_care_stats + eax]
    mov edx, DWORD PTR [edi + CARE_SIZE + 0]
    mov DWORD PTR [edi + 0], edx
    mov edx, DWORD PTR [edi + CARE_SIZE + 4]
    mov DWORD PTR [edi + 4], edx
    mov edx, DWORD PTR [edi + CARE_SIZE + 8]
    mov DWORD PTR [edi + 8], edx

    inc esi
    jmp L_rp_loop

L_rp_loop_end:
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    dec eax
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], eax
    cmp eax, MAX_TEAM
    jge L_rp_chk_active
    imul edx, eax, CARE_SIZE
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_HUNGER], 65
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_HYGIENE], 65
    mov DWORD PTR [_g_ctx + CTX_care_stats + edx + CARE_AFFECTION], 65

L_rp_chk_active:
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    cmp eax, ebx
    je L_rp_act_zero
    jg L_rp_act_dec
    jmp L_rp_sync_pl
L_rp_act_zero:
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], 0
    jmp L_rp_sync_pl
L_rp_act_dec:
    dec eax
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], eax

L_rp_sync_pl:
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    imul eax, eax, PKMN_SIZE
    lea edx, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push PKMN_SIZE
    push edx
    lea ecx, [_g_ctx + CTX_player]
    push ecx
    call _memcpy
    add esp, 12

    lea eax, [ebp - 32]
    push eax
    push OFFSET L_str_release_ok
    push 128
    lea ecx, [_g_ctx + CTX_release_msg]
    push ecx
    call _snprintf
    add esp, 16

    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    cmp DWORD PTR [_g_ctx + CTX_team_menu_cursor], eax
    jl L_rp_done
    mov DWORD PTR [_g_ctx + CTX_team_menu_cursor], eax
    mov DWORD PTR [_g_ctx + CTX_team_lib_focus], 0

L_rp_done:
    pop edi
    pop esi
    pop ebx
    mov esp, ebp
    pop ebp
    ret

# ==============================================================================
# 8. _execute_exit_confirm_action(int idx)
# ==============================================================================
.globl _execute_exit_confirm_action
.def _execute_exit_confirm_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_exit_confirm_action] Trata modal de confirmacao ao sair para o menu ou fechar o jogo
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_exit_confirm_action:
    push ebp
    mov ebp, esp
    push ebx

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov ebx, DWORD PTR [ebp + 8]    # idx
    cmp ebx, 0
    je L_eca_save_exit
    cmp ebx, 1
    je L_eca_do_exit
    cmp ebx, 2
    je L_eca_cancel
    jmp L_eca_done

L_eca_save_exit:
    push OFFSET L_str_savefile
    call _save_game_to_file
    add esp, 4
L_eca_do_exit:
    cmp DWORD PTR [_g_ctx + CTX_exit_target_mode], 1
    jne L_eca_destroy
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    mov DWORD PTR [_g_ctx + CTX_title_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_TITLE
    jmp L_eca_done
L_eca_destroy:
    push DWORD PTR [_g_hwnd]
    call _DestroyWindow@4
    jmp L_eca_done

L_eca_cancel:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU

L_eca_done:
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 9. _execute_bag_ovw_action(int idx)
# ==============================================================================
.globl _execute_bag_ovw_action
.def _execute_bag_ovw_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_bag_ovw_action] Usa itens da Mochila fora da batalha (Pocao/Revive na equipe)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_bag_ovw_action:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov ebx, DWORD PTR [ebp + 8]    # idx
    cmp ebx, ITEM_POCAO             # 1: Pocao
    je L_boa_potion
    cmp ebx, ITEM_REVIVE            # 2: Revive
    je L_boa_revive
    cmp ebx, 3                      # 3: Voltar
    je L_boa_back
    jmp L_boa_done

L_boa_potion:
    lea esi, [_g_ctx + CTX_player_state + PS_BAG + ITEM_POCAO * ITEM_SIZE]
    cmp DWORD PTR [esi + ITEM_COUNT], 0
    jle L_boa_done
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    imul eax, eax, PKMN_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push edi
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz L_boa_done
    mov eax, DWORD PTR [edi + PKMN_CURRENT_HP]
    cmp eax, DWORD PTR [edi + PKMN_MAX_HP]
    jge L_boa_done
    dec DWORD PTR [esi + ITEM_COUNT]
    push edi
    call _use_potion
    add esp, 4
    push PKMN_SIZE
    push edi
    lea ecx, [_g_ctx + CTX_player]
    push ecx
    call _memcpy
    add esp, 12
    jmp L_boa_done

L_boa_revive:
    lea esi, [_g_ctx + CTX_player_state + PS_BAG + ITEM_REVIVE * ITEM_SIZE]
    cmp DWORD PTR [esi + ITEM_COUNT], 0
    jle L_boa_done
    xor ebx, ebx                    # k = 0
L_boa_rev_loop:
    cmp ebx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge L_boa_done
    imul eax, ebx, PKMN_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    push edi
    call _is_fainted
    add esp, 4
    test eax, eax
    jz L_boa_rev_next
    dec DWORD PTR [esi + ITEM_COUNT]
    push edi
    call _use_revive
    add esp, 4
    cmp ebx, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    jne L_boa_done
    push PKMN_SIZE
    push edi
    lea ecx, [_g_ctx + CTX_player]
    push ecx
    call _memcpy
    add esp, 12
    jmp L_boa_done
L_boa_rev_next:
    inc ebx
    jmp L_boa_rev_loop

L_boa_back:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU

L_boa_done:
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 10. _execute_save_menu_action(int idx)
# ==============================================================================
.globl _execute_save_menu_action
.def _execute_save_menu_action; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _execute_save_menu_action] Aciona salvamento do jogo a partir do Menu de Pausa
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_execute_save_menu_action:
    push ebp
    mov ebp, esp

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov eax, DWORD PTR [ebp + 8]    # idx
    cmp eax, 0
    je L_savm_save
    cmp eax, 1
    je L_savm_back
    jmp L_savm_done

L_savm_save:
    push OFFSET L_str_savefile
    call _save_game_to_file
    add esp, 4
    test eax, eax
    jz L_savm_fail
    mov DWORD PTR [_g_ctx + CTX_save_success_flag], 1
    jmp L_savm_done
L_savm_fail:
    mov DWORD PTR [_g_ctx + CTX_save_success_flag], -1
    jmp L_savm_done

L_savm_back:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU

L_savm_done:
    pop ebp
    ret

# ==============================================================================
# 11. _find_giralolo_in_team(void) -> int
# ==============================================================================
.globl _find_giralolo_in_team
.def _find_giralolo_in_team; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _find_giralolo_in_team] Localiza se o jogador possui o lendario Giralolo na equipe
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_find_giralolo_in_team:
    xor ecx, ecx
    mov edx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
L_fgit_loop:
    cmp ecx, edx
    jge L_fgit_not_found
    imul eax, ecx, PKMN_SIZE
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM + eax + PKMN_ID], 6
    je L_fgit_found
    inc ecx
    jmp L_fgit_loop
L_fgit_found:
    mov eax, ecx
    ret
L_fgit_not_found:
    mov eax, -1
    ret

# ==============================================================================
# 12. _open_learn_menu(void)
# ==============================================================================
.globl _open_learn_menu
.def _open_learn_menu; .scl 2; .type 32; .endef
_open_learn_menu:
    push ebp
    mov ebp, esp
    push ebx

    call _find_giralolo_in_team
    mov ebx, eax
    cmp ebx, 0
    jl L_olm_done

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov DWORD PTR [_g_ctx + CTX_learn_mon_idx], ebx
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 1
    mov DWORD PTR [_g_ctx + CTX_learn_slot_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_learn_move_cursor], 0
    mov BYTE PTR [_g_ctx + CTX_learn_msg], 0

L_olm_done:
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 13. _execute_learn_move(void)
# ==============================================================================
.globl _execute_learn_move
.def _execute_learn_move; .scl 2; .type 32; .endef
_execute_learn_move:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    mov eax, DWORD PTR [_g_ctx + CTX_learn_mon_idx]
    cmp eax, 0
    jl L_elm_done
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge L_elm_done

    push SFX_CLICK
    call _play_sfx
    add esp, 4

    mov eax, DWORD PTR [_g_ctx + CTX_learn_mon_idx]
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]    # esi = mon

    mov ebx, DWORD PTR [_g_ctx + CTX_learn_slot_cursor]     # ebx = slot
    cmp ebx, 0
    jl L_elm_done
    cmp ebx, 2
    jg L_elm_done

    mov eax, DWORD PTR [_g_ctx + CTX_learn_move_cursor]
    mov edi, DWORD PTR [L_LEARN_POOL + eax * 4]             # edi = mid

    # Check if already known
    xor ecx, ecx
    mov edx, DWORD PTR [esi + PKMN_NUM_MOVES]
L_elm_chk_loop:
    cmp ecx, edx
    jge L_elm_do_learn
    imul eax, ecx, MOVE_SIZE
    cmp DWORD PTR [esi + PKMN_MOVES + eax + MOVE_ID], edi
    je L_elm_already
    inc ecx
    jmp L_elm_chk_loop

L_elm_already:
    lea eax, [esi + PKMN_NAME]
    push eax
    push OFFSET L_str_learn_known
    push 96
    lea ecx, [_g_ctx + CTX_learn_msg]
    push ecx
    call _snprintf
    add esp, 16
    jmp L_elm_done

L_elm_do_learn:
    imul eax, ebx, MOVE_SIZE
    lea ebx, [esi + PKMN_MOVES + eax]                       # ebx = &mon->moves[slot]
    push edi                                                # mid
    push ebx                                                # sret = &mon->moves[slot]
    call _get_move_by_id
    add esp, 8

    lea eax, [ebx + MOVE_NAME]
    lea edx, [esi + PKMN_NAME]
    push eax
    push edx
    push OFFSET L_str_learn_ok
    push 96
    lea ecx, [_g_ctx + CTX_learn_msg]
    push ecx
    call _snprintf
    add esp, 20

    mov eax, DWORD PTR [_g_ctx + CTX_learn_mon_idx]
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    jne L_elm_set_stage1
    push PKMN_SIZE
    push esi
    lea ecx, [_g_ctx + CTX_player]
    push ecx
    call _memcpy
    add esp, 12

L_elm_set_stage1:
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 1

L_elm_done:
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 14. _learn_menu_handle_key(int wParam)
# ==============================================================================
.globl _learn_menu_handle_key
.def _learn_menu_handle_key; .scl 2; .type 32; .endef
_learn_menu_handle_key:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [ebp + 8]    # k = wParam
    mov eax, DWORD PTR [_g_ctx + CTX_learn_stage]
    cmp eax, 1
    je L_lmhk_stage1
    cmp eax, 2
    je L_lmhk_stage2
    jmp L_lmhk_done

L_lmhk_stage1:
    mov eax, ebx
    call L_mc_is_gba_left
    test eax, eax
    jz L_lmhk_s1_right
    mov eax, DWORD PTR [_g_ctx + CTX_learn_slot_cursor]
    add eax, 2
    xor edx, edx
    mov ecx, 3
    div ecx
    mov DWORD PTR [_g_ctx + CTX_learn_slot_cursor], edx
    jmp L_lmhk_done

L_lmhk_s1_right:
    mov eax, ebx
    call L_mc_is_gba_right
    test eax, eax
    jz L_lmhk_s1_a
    mov eax, DWORD PTR [_g_ctx + CTX_learn_slot_cursor]
    inc eax
    xor edx, edx
    mov ecx, 3
    div ecx
    mov DWORD PTR [_g_ctx + CTX_learn_slot_cursor], edx
    jmp L_lmhk_done

L_lmhk_s1_a:
    mov eax, ebx
    call L_mc_is_gba_btn_a
    test eax, eax
    jz L_lmhk_s1_b
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 2
    mov BYTE PTR [_g_ctx + CTX_learn_msg], 0
    jmp L_lmhk_done

L_lmhk_s1_b:
    mov eax, ebx
    call L_mc_is_gba_btn_b
    test eax, eax
    jnz L_lmhk_s1_close
    mov eax, ebx
    call L_mc_is_gba_start
    test eax, eax
    jz L_lmhk_done
L_lmhk_s1_close:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jmp L_lmhk_done

L_lmhk_stage2:
    mov eax, DWORD PTR [_g_ctx + CTX_learn_move_cursor]
    mov esi, eax
    shr esi, 3                      # esi = col = cursor / 8
    mov edi, eax
    and edi, 7                      # edi = row = cursor % 8
    mov ecx, 8
    test esi, esi
    jz L_lmhk_s2_rows_ok
    mov ecx, LEARN_POOL_SIZE - 8    # 7
L_lmhk_s2_rows_ok:
    # push rows in ecx across key tests? Key helpers don't clobber ecx!
    mov eax, ebx
    call L_mc_is_gba_up
    test eax, eax
    jz L_lmhk_s2_dn
    mov eax, edi
    add eax, ecx
    dec eax
    xor edx, edx
    div ecx
    mov edi, edx
    jmp L_lmhk_s2_apply

L_lmhk_s2_dn:
    mov eax, ebx
    call L_mc_is_gba_down
    test eax, eax
    jz L_lmhk_s2_lr
    mov eax, edi
    inc eax
    xor edx, edx
    div ecx
    mov edi, edx
    jmp L_lmhk_s2_apply

L_lmhk_s2_lr:
    mov eax, ebx
    call L_mc_is_gba_left
    test eax, eax
    jnz L_lmhk_s2_flip
    mov eax, ebx
    call L_mc_is_gba_right
    test eax, eax
    jz L_lmhk_s2_a
L_lmhk_s2_flip:
    mov eax, 1
    sub eax, esi
    mov esi, eax
    mov ecx, 8
    test esi, esi
    jz L_lmhk_s2_f_ok
    mov ecx, LEARN_POOL_SIZE - 8
L_lmhk_s2_f_ok:
    cmp edi, ecx
    jl L_lmhk_s2_apply
    mov edi, ecx
    dec edi
    jmp L_lmhk_s2_apply

L_lmhk_s2_a:
    mov eax, ebx
    call L_mc_is_gba_btn_a
    test eax, eax
    jz L_lmhk_s2_b
    call _execute_learn_move
    jmp L_lmhk_done

L_lmhk_s2_b:
    mov eax, ebx
    call L_mc_is_gba_btn_b
    test eax, eax
    jnz L_lmhk_s2_back
    mov eax, ebx
    call L_mc_is_gba_start
    test eax, eax
    jz L_lmhk_s2_apply
L_lmhk_s2_back:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 1
    jmp L_lmhk_done

L_lmhk_s2_apply:
    mov eax, esi
    shl eax, 3
    add eax, edi
    mov DWORD PTR [_g_ctx + CTX_learn_move_cursor], eax
    mov BYTE PTR [_g_ctx + CTX_learn_msg], 0

L_lmhk_done:
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 15. _render_learn_move_modal(HDC hdc)
# ==============================================================================
.globl _render_learn_move_modal
.def _render_learn_move_modal; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_learn_move_modal] Renderiza modal especial para ensinar novo golpe (ex: golpe assinatura do Giralolo)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_learn_move_modal:
    push ebp
    mov ebp, esp
    sub esp, 288                    # [ebp-160]: Move mv(160B), [ebp-256]: char buf[96], [ebp-288..]: locals
    push ebx
    push esi
    push edi

    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jle L_rlmm_done
    mov eax, DWORD PTR [_g_ctx + CTX_learn_mon_idx]
    cmp eax, 0
    jl L_rlmm_done
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge L_rlmm_done

    mov ebx, DWORD PTR [ebp + 8]    # ebx = hdc
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]  # esi = mon

    # Main modal box: (50, 30, 700, 540, 14, RGB(16,20,38), RGB(176,96,232), 3)
    push 3
    push 0x00E860B0
    push 0x00261410
    push 14
    push 540
    push 700
    push 30
    push 50
    push ebx
    call _draw_round_box
    add esp, 36

    # Title: "APRENDER GOLPE - %s"
    lea eax, [esi + PKMN_NAME]
    push eax
    push OFFSET L_str_learn_hdr_fmt
    push 96
    lea ecx, [ebp - 256]
    push ecx
    call _snprintf
    add esp, 16

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 256]
    push ecx
    push 0x00FFAAE1
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 30
    push 700
    push 38
    push 50
    push ebx
    call _draw_text_rect
    add esp, 36

    # Step 1 header
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push OFFSET L_str_learn_step1
    push 0x00F0D7BE
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 660
    push 76
    push 70
    push ebx
    call _draw_text_rect
    add esp, 36

    # 3 current move slots
    xor edi, edi                    # i = 0
L_rlmm_slot_loop:
    cmp edi, 3
    jge L_rlmm_slot_end

    # sx = 70 + i * 223, sy = 96, sw = 211, sh = 52
    imul eax, edi, 223
    add eax, 70
    mov DWORD PTR [ebp - 260], eax  # sx

    # hover check
    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rlmm_s_nohov
    mov edx, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp edx, eax
    jl L_rlmm_s_nohov
    add eax, 211
    cmp edx, eax
    jg L_rlmm_s_nohov
    mov edx, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp edx, 96
    jl L_rlmm_s_nohov
    cmp edx, 148
    jg L_rlmm_s_nohov
    mov ecx, 1
L_rlmm_s_nohov:
    mov DWORD PTR [ebp - 264], ecx  # hov
    test ecx, ecx
    jz L_rlmm_s_nocur
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 1
    jne L_rlmm_s_nocur
    mov DWORD PTR [_g_ctx + CTX_learn_slot_cursor], edi
L_rlmm_s_nocur:
    # mv = &mon->moves[i]
    imul eax, edi, MOVE_SIZE
    lea edx, [esi + PKMN_MOVES + eax]
    mov DWORD PTR [ebp - 268], edx  # mv ptr

    # tcol = bswap(get_type_color(mv->type)) >> 8
    push DWORD PTR [edx + MOVE_TYPE]
    call _get_type_color
    add esp, 4
    bswap eax
    shr eax, 8
    mov DWORD PTR [ebp - 272], eax  # tcol

    # sel = (learn_slot_cursor == i)
    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_learn_slot_cursor], edi
    sete cl
    # fill = sel ? 0x00562C34 : 0x003C241E
    mov edx, 0x003C241E
    test ecx, ecx
    jz L_rlmm_s_col_ok
    mov edx, 0x00562C34
L_rlmm_s_col_ok:
    # border = (sel && stage==1) ? 0x0078F0FF : (sel ? 0x00E860B0 : tcol)
    test ecx, ecx
    jz L_rlmm_s_brd_tcol
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 1
    je L_rlmm_s_brd_yel
    mov eax, 0x00E860B0
    jmp L_rlmm_s_brd_ok
L_rlmm_s_brd_yel:
    mov eax, 0x0078F0FF
    jmp L_rlmm_s_brd_ok
L_rlmm_s_brd_tcol:
    mov eax, DWORD PTR [ebp - 272]
L_rlmm_s_brd_ok:
    # pen_w = sel ? 3 : 2
    add ecx, 2
    push ecx
    push eax
    push edx
    push 8
    push 52
    push 211
    push 96
    push DWORD PTR [ebp - 260]
    push ebx
    call _draw_round_box
    add esp, 36

    # Pick font by strlen(mv->name)
    mov edx, DWORD PTR [ebp - 268]
    lea eax, [edx + MOVE_NAME]
    push eax
    call _strlen
    add esp, 4
    mov ecx, DWORD PTR [_g_ctx + CTX_font_dialog]
    cmp eax, 15
    jae L_rlmm_s_f_sm
    cmp eax, 12
    jae L_rlmm_s_f_in
    jmp L_rlmm_s_f_ok
L_rlmm_s_f_sm:
    mov ecx, DWORD PTR [_g_ctx + CTX_font_small_pixel]
    jmp L_rlmm_s_f_ok
L_rlmm_s_f_in:
    mov ecx, DWORD PTR [_g_ctx + CTX_font_info]
L_rlmm_s_f_ok:
    mov edx, DWORD PTR [ebp - 268]
    lea eax, [edx + MOVE_NAME]
    mov edx, DWORD PTR [ebp - 260]
    add edx, 8
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push eax
    push 0x00FFFFFF
    push ecx
    push 22
    push 197
    push 100
    push edx
    push ebx
    call _draw_text_rect
    add esp, 36

    # Slot info line: "%s  P:%d  PP:%d"
    mov edx, DWORD PTR [ebp - 268]
    push DWORD PTR [edx + MOVE_TYPE]
    call _get_type_name
    add esp, 4
    mov edx, DWORD PTR [ebp - 268]
    push DWORD PTR [edx + MOVE_MAX_PP]
    push DWORD PTR [edx + MOVE_POWER]
    push eax
    push OFFSET L_str_learn_slot_fmt
    push 96
    lea ecx, [ebp - 256]
    push ecx
    call _snprintf
    add esp, 24

    mov edx, DWORD PTR [ebp - 260]
    add edx, 8
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 256]
    push ecx
    push DWORD PTR [ebp - 272]
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 20
    push 197
    push 124
    push edx
    push ebx
    call _draw_text_rect
    add esp, 36

    # Click on slot when stage == 1
    cmp DWORD PTR [ebp - 264], 0
    je L_rlmm_s_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rlmm_s_next
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 1
    jne L_rlmm_s_next
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_learn_stage], 2
    mov BYTE PTR [_g_ctx + CTX_learn_msg], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rlmm_s_next:
    inc edi
    jmp L_rlmm_slot_loop

L_rlmm_slot_end:
    # Step 2 header
    mov eax, 0x00AA8C78
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 2
    jne L_rlmm_s2h_col
    mov eax, 0x0078F0FF
L_rlmm_s2h_col:
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push OFFSET L_str_learn_step2
    push eax
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 660
    push 154
    push 70
    push ebx
    call _draw_text_rect
    add esp, 36

    # 15-move grid (2 columns)
    xor edi, edi                    # n = 0
L_rlmm_grid_loop:
    cmp edi, LEARN_POOL_SIZE
    jge L_rlmm_grid_end

    # cx = 70 + (n/8)*340, cy = 176 + (n%8)*38, cw = 330, ch = 34
    mov eax, edi
    shr eax, 3
    imul eax, eax, 340
    add eax, 70
    mov DWORD PTR [ebp - 260], eax  # cx

    mov eax, edi
    and eax, 7
    imul eax, eax, 38
    add eax, 176
    mov DWORD PTR [ebp - 264], eax  # cy

    # get_move_by_id(&mv, LEARN_POOL[n])
    push DWORD PTR [L_LEARN_POOL + edi * 4]
    lea ecx, [ebp - 160]
    push ecx
    call _get_move_by_id
    add esp, 8

    # hov check
    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rlmm_g_nohov
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 2
    jne L_rlmm_g_nohov
    mov eax, DWORD PTR [ebp - 260]
    mov edx, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp edx, eax
    jl L_rlmm_g_nohov
    add eax, 330
    cmp edx, eax
    jg L_rlmm_g_nohov
    mov eax, DWORD PTR [ebp - 264]
    mov edx, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp edx, eax
    jl L_rlmm_g_nohov
    add eax, 34
    cmp edx, eax
    jg L_rlmm_g_nohov
    mov ecx, 1
    mov DWORD PTR [_g_ctx + CTX_learn_move_cursor], edi
L_rlmm_g_nohov:
    mov DWORD PTR [ebp - 268], ecx  # hov

    # known check
    xor ecx, ecx
    xor edx, edx
    mov eax, DWORD PTR [ebp - 160 + MOVE_ID]
L_rlmm_g_kn_loop:
    cmp edx, DWORD PTR [esi + PKMN_NUM_MOVES]
    jge L_rlmm_g_kn_end
    imul ecx, edx, MOVE_SIZE
    cmp DWORD PTR [esi + PKMN_MOVES + ecx + MOVE_ID], eax
    je L_rlmm_g_kn_yes
    inc edx
    jmp L_rlmm_g_kn_loop
L_rlmm_g_kn_yes:
    mov ecx, 1
    jmp L_rlmm_g_kn_done
L_rlmm_g_kn_end:
    xor ecx, ecx
L_rlmm_g_kn_done:
    mov DWORD PTR [ebp - 276], ecx  # known

    # tcol
    push DWORD PTR [ebp - 160 + MOVE_TYPE]
    call _get_type_color
    add esp, 4
    bswap eax
    shr eax, 8
    mov DWORD PTR [ebp - 272], eax  # tcol

    # sel = (learn_move_cursor == n && learn_stage == 2)
    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 2
    jne L_rlmm_g_sel_done
    cmp DWORD PTR [_g_ctx + CTX_learn_move_cursor], edi
    sete cl
L_rlmm_g_sel_done:
    # fill = sel ? 0x0060343C : (known ? 0x00282C1A : 0x0038221C)
    test ecx, ecx
    jnz L_rlmm_g_f_sel
    cmp DWORD PTR [ebp - 276], 0
    jnz L_rlmm_g_f_kn
    mov edx, 0x0038221C
    jmp L_rlmm_g_f_ok
L_rlmm_g_f_kn:
    mov edx, 0x00282C1A
    jmp L_rlmm_g_f_ok
L_rlmm_g_f_sel:
    mov edx, 0x0060343C
L_rlmm_g_f_ok:
    mov eax, DWORD PTR [ebp - 272]
    mov DWORD PTR [ebp - 280], 1    # pen_w
    test ecx, ecx
    jz L_rlmm_g_brd_ok
    mov eax, 0x0078F0FF
    mov DWORD PTR [ebp - 280], 3
L_rlmm_g_brd_ok:
    push DWORD PTR [ebp - 280]
    push eax
    push edx
    push 6
    push 34
    push 330
    push DWORD PTR [ebp - 264]
    push DWORD PTR [ebp - 260]
    push ebx
    call _draw_round_box
    add esp, 36

    # Move name
    mov eax, 0x00FFFFFF
    cmp DWORD PTR [ebp - 276], 0
    je L_rlmm_g_nc_ok
    mov eax, 0x0096C882
L_rlmm_g_nc_ok:
    mov edx, DWORD PTR [ebp - 260]
    add edx, 8
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 160 + MOVE_NAME]
    push ecx
    push eax
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 34
    push 182
    push DWORD PTR [ebp - 264]
    push edx
    push ebx
    call _draw_text_rect
    add esp, 36

    # Type & Power
    push DWORD PTR [ebp - 160 + MOVE_TYPE]
    call _get_type_name
    add esp, 4
    push DWORD PTR [ebp - 160 + MOVE_POWER]
    push eax
    push OFFSET L_str_learn_grid_fmt
    push 96
    lea ecx, [ebp - 256]
    push ecx
    call _snprintf
    add esp, 20

    mov edx, DWORD PTR [ebp - 260]
    add edx, 150
    push DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 256]
    push ecx
    push DWORD PTR [ebp - 272]
    push 0
    push 34
    push 172
    push DWORD PTR [ebp - 264]
    push edx
    push ebx
    call _draw_text_rect
    add esp, 36

    # Click on move
    cmp DWORD PTR [ebp - 268], 0
    je L_rlmm_g_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rlmm_g_next
    mov DWORD PTR [_g_ctx + CTX_learn_move_cursor], edi
    call _execute_learn_move
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rlmm_g_next:
    inc edi
    jmp L_rlmm_grid_loop

L_rlmm_grid_end:
    # Description of focused move when stage == 2
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 2
    jne L_rlmm_msg_area
    mov eax, DWORD PTR [_g_ctx + CTX_learn_move_cursor]
    push DWORD PTR [L_LEARN_POOL + eax * 4]
    lea ecx, [ebp - 160]
    push ecx
    call _get_move_by_id
    add esp, 8

    push DT_LEFT | DT_WORDBREAK | DT_NOPREFIX
    lea ecx, [ebp - 160 + MOVE_DESCRIPTION]
    push ecx
    push 0x00F5E1D2
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 38
    push 330
    push 442                        # 30 + 146 + 7*38 = 442
    push 410                        # 50 + 360 = 410
    push ebx
    call _draw_text_rect
    add esp, 36

L_rlmm_msg_area:
    # Bottom message or tips: (70, 530, 530, 26)
    cmp BYTE PTR [_g_ctx + CTX_learn_msg], 0
    je L_rlmm_tips
    lea eax, [_g_ctx + CTX_learn_msg]
    mov ecx, 0x0096F56E
    jmp L_rlmm_draw_msg
L_rlmm_tips:
    lea eax, [L_str_learn_tip1]
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 1
    je L_rlmm_tip_ok
    lea eax, [L_str_learn_tip2]
L_rlmm_tip_ok:
    mov ecx, 0x00C8AA96
L_rlmm_draw_msg:
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push eax
    push ecx
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 26
    push 530
    push 530
    push 70
    push ebx
    call _draw_text_rect
    add esp, 36

    # VOLTAR [B] button: vx = 620, vy = 528, vw = 110, vh = 30
    xor esi, esi
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rlmm_v_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 620
    jl L_rlmm_v_nohov
    cmp eax, 730
    jg L_rlmm_v_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 528
    jl L_rlmm_v_nohov
    cmp eax, 558
    jg L_rlmm_v_nohov
    mov esi, 1
L_rlmm_v_nohov:
    mov eax, 0x00232891
    test esi, esi
    jz L_rlmm_v_col_ok
    mov eax, 0x00323CC3
L_rlmm_v_col_ok:
    push OFFSET L_str_voltar_b
    push 0x00FFFFFF
    push 0
    push 2
    push 0x00FFFFFF
    push eax
    push 8
    push 30
    push 110
    push 528
    push 620
    push ebx
    call _draw_ui_btn
    add esp, 48

    test esi, esi
    jz L_rlmm_done
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rlmm_done
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    xor eax, eax
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 2
    sete al
    mov DWORD PTR [_g_ctx + CTX_learn_stage], eax
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rlmm_done:
    pop edi
    pop esi
    pop ebx
    mov esp, ebp
    pop ebp
    ret

# ==============================================================================
# 16. _render_overworld_menus(HDC hdc) — Dispatcher & Overlays 1..4
# ==============================================================================
.globl _render_overworld_menus
.def _render_overworld_menus; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_overworld_menus] Despachante grafico de todos os 9 overlays/menus do Overworld
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# utiliza o estado atual da interface para direcionar o fluxo de execucao ao bloco do codigo 
# 9 overlays 

_render_overworld_menus:
    push ebp
    mov ebp, esp
    sub esp, 640                    # generous local scratch buffer for all sub-menus
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [ebp + 8]    # ebx = hdc
    mov eax, DWORD PTR [_g_ctx + CTX_ovw_sub]
    cmp eax, OVW_SUB_DIALOG
    je L_rom_dialog
    cmp eax, OVW_SUB_POKECENTER
    je L_rom_pokecenter
    cmp eax, OVW_SUB_START_MENU
    je L_rom_start_menu
    cmp eax, OVW_SUB_CARE_MENU
    je L_rom_care_menu
    cmp eax, OVW_SUB_TEAM_MENU
    je L_rom_team_menu
    cmp eax, OVW_SUB_BAG_MENU
    je L_rom_bag_menu
    cmp eax, OVW_SUB_SAVE_MENU
    je L_rom_save_menu
    cmp eax, OVW_SUB_PROFILE_MENU
    je L_rom_profile_menu
    cmp eax, OVW_SUB_EXIT_CONFIRM
    je L_rom_exit_confirm
    jmp L_rom_done

# ------------------------------------------------------------------------------
# Overlay 1: OVW_SUB_DIALOG
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_dialog] SUB-BLOCO [Menu Overlay 1]: Caixa de Dialogo com NPCs e avisos
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_dialog:
    xor esi, esi                    # speaker = 0
    mov eax, DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count]
    test eax, eax
    jle L_dlg_spk_ok
    mov ecx, DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx]
    cmp ecx, eax
    jge L_dlg_spk_ok
    mov esi, DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + ecx * 4]
L_dlg_spk_ok:
    # Outer box: (30, 455, 740, 130, 12, RGB(36,42,56), RGB(224,154,40), 3)
    push 3
    push 0x00289AE0
    push 0x00382A24
    push 12
    push 130
    push 740
    push 455
    push 30
    push ebx
    call _draw_round_box
    add esp, 36

    # Inner box: (40, 465, 720, 110, 8, RGB(244,242,230), RGB(244,242,230), 1)
    push 1
    push 0x00E6F2F4
    push 0x00E6F2F4
    push 8
    push 110
    push 720
    push 465
    push 40
    push ebx
    call _draw_round_box
    add esp, 36

    mov edi, 56                     # text_left = 56
    cmp esi, 1
    jl L_dlg_text
    cmp esi, 5
    jg L_dlg_text

    # Select speaker name (eax) and color (edx)
    cmp esi, 1
    je L_dlg_spk1
    cmp esi, 3
    je L_dlg_spk3
    cmp esi, 4
    je L_dlg_spk4
    cmp esi, 5
    je L_dlg_spk5
    # speaker == 2 (player)
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_MALE
    jne L_dlg_spk2_f
    lea eax, [L_str_BRUNO]
    mov edx, 0x00487E24
    jmp L_dlg_spk_draw
L_dlg_spk2_f:
    lea eax, [L_str_BIANCA]
    mov edx, 0x00B2762C
    jmp L_dlg_spk_draw
L_dlg_spk1:
    lea eax, [L_str_spk_prof]
    mov edx, 0x001A7EC4
    jmp L_dlg_spk_draw
L_dlg_spk3:
    lea eax, [L_str_spk_mae]
    mov edx, 0x007056C4
    jmp L_dlg_spk_draw
L_dlg_spk4:
    lea eax, [L_str_spk_lider]
    mov edx, 0x0026548E
    jmp L_dlg_spk_draw
L_dlg_spk5:
    lea eax, [L_str_spk_disc]
    mov edx, 0x00306CA6

L_dlg_spk_draw:
    mov DWORD PTR [ebp - 4], edx    # save spk_bg
    # Nameplate: (44, 436, 192, 26, 8, spk_bg, RGB(255,240,170), 2, font_small_pixel, white, spk_name)
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 2
    push 0x00AAF0FF
    push edx
    push 8
    push 26
    push 192
    push 436
    push 44
    push ebx
    call _draw_ui_btn
    add esp, 48

    # Portrait frame: (50, 474, 84, 84, 10, RGB(20,32,50), spk_bg, 2)
    push 2
    push DWORD PTR [ebp - 4]
    push 0x00322014
    push 10
    push 84
    push 84
    push 474
    push 50
    push ebx
    call _draw_round_box
    add esp, 36

    cmp esi, 1
    je L_dlg_p1
    cmp esi, 3
    je L_dlg_p3
    cmp esi, 4
    je L_dlg_p4
    cmp esi, 5
    je L_dlg_p5
    # speaker == 2 (player portrait cropped)
    mov ecx, DWORD PTR [_g_ctx + CTX_player_gender]
    mov eax, DWORD PTR [_g_ctx + CTX_portrait_gender + ecx * 4]
    test eax, eax
    jz L_dlg_set_tl
    mov edx, DWORD PTR [_g_ctx + CTX_portrait_w + ecx * 4]
    mov esi, DWORD PTR [_g_ctx + CTX_portrait_h + ecx * 4]
    # crop_sz = (pw > 0) ? (pw*140)/184 : 140
    mov DWORD PTR [ebp - 8], eax    # hbm
    mov DWORD PTR [ebp - 12], edx   # pw
    mov DWORD PTR [ebp - 16], esi   # ph
    mov eax, 140
    test edx, edx
    jle L_dlg_csz_ok
    imul eax, edx, 140
    cdq
    mov ecx, 184
    idiv ecx
L_dlg_csz_ok:
    mov edi, eax                    # edi = crop_sz
    # crop_x = (pw > crop_sz) ? (pw - crop_sz)/2 : 0
    xor ecx, ecx
    mov eax, DWORD PTR [ebp - 12]
    cmp eax, edi
    jle L_dlg_cx_ok
    sub eax, edi
    sar eax, 1
    mov ecx, eax
L_dlg_cx_ok:
    mov DWORD PTR [ebp - 20], ecx   # crop_x
    # crop_y = (ph > crop_sz) ? (ph*10)/316 : 0
    xor ecx, ecx
    mov eax, DWORD PTR [ebp - 16]
    cmp eax, edi
    jle L_dlg_cy_ok
    imul eax, eax, 10
    cdq
    mov esi, 316
    idiv esi
    mov ecx, eax
L_dlg_cy_ok:
    mov DWORD PTR [ebp - 24], ecx   # crop_y
    # bounds check
    cmp edi, 0
    jle L_dlg_c_fix
    mov eax, DWORD PTR [ebp - 20]
    add eax, edi
    cmp eax, DWORD PTR [ebp - 12]
    jg L_dlg_c_fix
    mov eax, DWORD PTR [ebp - 24]
    add eax, edi
    cmp eax, DWORD PTR [ebp - 16]
    jle L_dlg_c_draw
L_dlg_c_fix:
    mov DWORD PTR [ebp - 20], 0
    mov DWORD PTR [ebp - 24], 0
    mov edi, DWORD PTR [ebp - 16]
    mov eax, DWORD PTR [ebp - 12]
    test eax, eax
    jle L_dlg_c_draw
    cmp eax, edi
    jge L_dlg_c_draw
    mov edi, eax
L_dlg_c_draw:
    push edi
    push edi
    push DWORD PTR [ebp - 24]
    push DWORD PTR [ebp - 20]
    push DWORD PTR [ebp - 8]
    push 74
    push 74
    push 479
    push 55
    push ebx
    call _draw_alpha_bitmap_rect
    add esp, 40
    jmp L_dlg_set_tl

L_dlg_p1:
    mov eax, DWORD PTR [_g_ctx + CTX_lab_prof_portrait_hbm]
    test eax, eax
    jz L_dlg_set_tl
    push DWORD PTR [_g_ctx + CTX_lab_prof_portrait_h]
    push DWORD PTR [_g_ctx + CTX_lab_prof_portrait_w]
    jmp L_dlg_p_draw
L_dlg_p3:
    mov eax, DWORD PTR [_g_ctx + CTX_casa_mae_portrait_hbm]
    test eax, eax
    jz L_dlg_set_tl
    push DWORD PTR [_g_ctx + CTX_casa_mae_portrait_h]
    push DWORD PTR [_g_ctx + CTX_casa_mae_portrait_w]
    jmp L_dlg_p_draw
L_dlg_p4:
    mov eax, DWORD PTR [_g_ctx + CTX_gym_leader_portrait_hbm]
    test eax, eax
    jz L_dlg_set_tl
    push DWORD PTR [_g_ctx + CTX_gym_leader_portrait_h]
    push DWORD PTR [_g_ctx + CTX_gym_leader_portrait_w]
    jmp L_dlg_p_draw
L_dlg_p5:
    mov eax, DWORD PTR [_g_ctx + CTX_gym_disciple_portrait_hbm]
    test eax, eax
    jz L_dlg_set_tl
    push DWORD PTR [_g_ctx + CTX_gym_disciple_portrait_h]
    push DWORD PTR [_g_ctx + CTX_gym_disciple_portrait_w]
L_dlg_p_draw:
    push eax
    push 78
    push 78
    push 477
    push 53
    push ebx
    call _draw_alpha_bitmap
    add esp, 32

L_dlg_set_tl:
    mov edi, 148

L_dlg_text:
    mov eax, 744
    sub eax, edi
    push DT_WORDBREAK | DT_LEFT | DT_NOPREFIX
    lea ecx, [_g_ctx + CTX_ovw_dialog]
    push ecx
    push 0x00202020
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 72
    push eax
    push 476
    push edi
    push ebx
    call _draw_text_rect
    add esp, 36

    # Prompt line
    lea eax, [L_str_prompt_cont]
    cmp DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 0
    jle L_dlg_pr_ok
    lea eax, [L_str_prompt_bat]
L_dlg_pr_ok:
    mov edx, 744
    sub edx, edi
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push eax
    push 0x00282DB4
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push edx
    push 550
    push edi
    push ebx
    call _draw_text_rect
    add esp, 36

    # Page indicator if queue_count > 1
    cmp DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    jle L_dlg_click
    push DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count]
    mov eax, DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx]
    inc eax
    push eax
    push OFFSET L_str_page_fmt
    push 16
    lea ecx, [ebp - 64]
    push ecx
    call _snprintf
    add esp, 20

    push DT_RIGHT | DT_VCENTER | DT_SINGLELINE
    lea ecx, [ebp - 64]
    push ecx
    push 0x00665246
    push 0
    push 18
    push 58
    push 550
    push 690
    push ebx
    call _draw_text_rect
    add esp, 36

L_dlg_click:
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rom_done
    call _trigger_overworld_interaction
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done

# ------------------------------------------------------------------------------
# Overlay 2: OVW_SUB_POKECENTER (Lolo Store)
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_pokecenter] SUB-BLOCO [Menu Overlay 2]: Interface da Lolo Store / Pokecenter
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_pokecenter:
    push 3
    push 0x002DAFF0
    push 0x00302016
    push 14
    push 375
    push 650
    push 115
    push 75
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push OFFSET L_str_shop_title
    push 0x004BE1FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 35
    push 650
    push 130
    push 75
    push ebx
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS]
    push OFFSET L_str_shop_cred
    push 64
    lea ecx, [ebp - 64]
    push ecx
    call _snprintf
    add esp, 16

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 64]
    push ecx
    push 0x00A0F082
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 28
    push 650
    push 168
    push 75
    push ebx
    call _draw_text_rect
    add esp, 36

    xor edi, edi                    # i = 0..3
L_shop_loop:
    cmp edi, 4
    jge L_rom_done

    mov esi, DWORD PTR [L_shop_y + edi * 4]    # sby[i]
    # hover check: sbx=95, sbw=610, sbh=50
    xor ecx, ecx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 95
    jl L_shop_nohov
    cmp eax, 705
    jg L_shop_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, esi
    jl L_shop_nohov
    lea edx, [esi + 50]
    cmp eax, edx
    jg L_shop_nohov
    mov ecx, 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_shop_nohov
    mov DWORD PTR [_g_ctx + CTX_pokecenter_cursor], edi
L_shop_nohov:
    mov DWORD PTR [ebp - 4], ecx    # hover
    xor edx, edx
    cmp DWORD PTR [_g_ctx + CTX_pokecenter_cursor], edi
    sete dl
    mov DWORD PTR [ebp - 8], edx    # is_focused

    # fill color
    cmp edi, 3
    jne L_shop_col_buy
    mov eax, 0x00232891
    test edx, edx
    jz L_shop_col_ok
    mov eax, 0x002D37BE
    jmp L_shop_col_ok
L_shop_col_buy:
    mov eax, 0x00734426
    test edx, edx
    jz L_shop_col_ok
    mov eax, 0x009B5F37
L_shop_col_ok:
    mov ecx, 0x00D7C3B4
    test edx, edx
    jz L_shop_brd_ok
    mov ecx, 0x0064EBFF
L_shop_brd_ok:
    push 2
    push ecx
    push eax
    push 8
    push 50
    push 610
    push esi
    push 95
    push ebx
    call _draw_round_box
    add esp, 36

    # label
    lea ecx, [L_str_fmt_plain]
    cmp DWORD PTR [ebp - 8], 0
    je L_shop_lbl_ok
    lea ecx, [L_str_fmt_arrow]
L_shop_lbl_ok:
    push DWORD PTR [L_shop_btns + edi * 4]
    push ecx
    push 128
    lea eax, [ebp - 192]
    push eax
    call _snprintf
    add esp, 16

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea eax, [ebp - 192]
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 50
    push 582
    push esi
    push 109
    push ebx
    call _draw_text_rect
    add esp, 36

    # Owned count for i = 0..2
    cmp edi, 2
    jg L_shop_chk_click
    imul eax, edi, ITEM_SIZE
    push DWORD PTR [_g_ctx + CTX_player_state + PS_BAG + eax + ITEM_COUNT]
    push OFFSET L_str_shop_own
    push 32
    lea ecx, [ebp - 64]
    push ecx
    call _snprintf
    add esp, 16

    push DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 64]
    push ecx
    push 0x006EE6FF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 50
    push 582
    push esi
    push 109
    push ebx
    call _draw_text_rect
    add esp, 36

L_shop_chk_click:
    cmp DWORD PTR [ebp - 4], 0
    je L_shop_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_shop_next
    mov DWORD PTR [_g_ctx + CTX_pokecenter_cursor], edi
    push edi
    call _execute_pokecenter_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_shop_next:
    inc edi
    jmp L_shop_loop

# ------------------------------------------------------------------------------
# Overlay 3: OVW_SUB_START_MENU
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_start_menu] SUB-BLOCO [Menu Overlay 3]: Menu de Pausa lateral (Start Menu)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_start_menu:
    # Panel: mx=515, my=20, mw=260, mh=456
    push 3
    push 0x0028A5F0
    push 0x002C1C14
    push 12
    push 456
    push 260
    push 20
    push 515
    push ebx
    call _draw_round_box
    add esp, 36

    # Header bar: (523, 28, 244, 36)
    push 1
    push 0x00462E20
    push 0x00462E20
    push 8
    push 36
    push 244
    push 28
    push 523
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_start_hdr
    push 0x004BE1FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 36
    push 260
    push 28
    push 515
    push ebx
    call _draw_text_rect
    add esp, 36

    xor edi, edi                    # i = 0..7
L_sm_loop:
    cmp edi, 8
    jge L_rom_done

    # bx=527, by=70+i*48, bw=236, bh=40
    imul esi, edi, 48
    add esi, 70

    xor ecx, ecx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 527
    jl L_sm_nohov
    cmp eax, 763
    jg L_sm_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, esi
    jl L_sm_nohov
    lea edx, [esi + 40]
    cmp eax, edx
    jg L_sm_nohov
    mov ecx, 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_sm_nohov
    mov DWORD PTR [_g_ctx + CTX_start_menu_cursor], edi
L_sm_nohov:
    mov DWORD PTR [ebp - 4], ecx    # hover
    xor edx, edx
    cmp DWORD PTR [_g_ctx + CTX_start_menu_cursor], edi
    sete dl
    mov DWORD PTR [ebp - 8], edx    # is_focused

    mov eax, DWORD PTR [L_start_norm_cols + edi * 4]
    mov ecx, 0x0091735A
    test edx, edx
    jz L_sm_col_ok
    mov eax, DWORD PTR [L_start_hov_cols + edi * 4]
    mov ecx, 0x0078F0FF
L_sm_col_ok:
    push 2
    push ecx
    push eax
    push 8
    push 40
    push 236
    push esi
    push 527
    push ebx
    call _draw_round_box
    add esp, 36

    lea ecx, [L_str_fmt_plain]
    mov edx, 0x00F5EBE1
    cmp DWORD PTR [ebp - 8], 0
    je L_sm_lbl_ok
    lea ecx, [L_str_fmt_both]
    mov edx, 0x00FFFFFF
L_sm_lbl_ok:
    mov DWORD PTR [ebp - 12], edx
    push DWORD PTR [L_start_opts + edi * 4]
    push ecx
    push 64
    lea eax, [ebp - 80]
    push eax
    call _snprintf
    add esp, 16

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    lea eax, [ebp - 80]
    push eax
    push DWORD PTR [ebp - 12]
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 40
    push 236
    push esi
    push 527
    push ebx
    call _draw_text_rect
    add esp, 36

    cmp DWORD PTR [ebp - 4], 0
    je L_sm_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_sm_next
    mov DWORD PTR [_g_ctx + CTX_start_menu_cursor], edi
    push edi
    call _execute_start_menu_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_sm_next:
    inc edi
    jmp L_sm_loop

# ------------------------------------------------------------------------------
# Overlay 4: OVW_SUB_CARE_MENU (Pou-style Care System)
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_care_menu] SUB-BLOCO [Menu Overlay 4]: Tela interativa de Cuidar (Tamagotchi: fome, carinho, diversao)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_care_menu:
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jg L_care_has_team
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU
    jmp L_rom_done

L_care_has_team:
    mov eax, DWORD PTR [_g_ctx + CTX_care_mon_idx]
    cmp eax, 0
    jl L_care_fix_m
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jl L_care_m_ok
L_care_fix_m:
    xor eax, eax
    mov DWORD PTR [_g_ctx + CTX_care_mon_idx], 0
L_care_m_ok:
    cmp DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    jle L_care_t_ok
    dec DWORD PTR [_g_ctx + CTX_care_anim_timer]
    cmp DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    jne L_care_t_ok
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 0
L_care_t_ok:
    # esi = cm = &team[care_mon_idx], edi = cs = &care_stats[care_mon_idx]
    mov eax, DWORD PTR [_g_ctx + CTX_care_mon_idx]
    imul edx, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + edx]
    imul edx, eax, CARE_SIZE
    lea edi, [_g_ctx + CTX_care_stats + edx]
    mov DWORD PTR [ebp - 4], esi    # cm
    mov DWORD PTR [ebp - 8], edi    # cs

    # avg_mood = (hunger + hygiene + affection) / 3
    mov eax, DWORD PTR [edi + CARE_HUNGER]
    add eax, DWORD PTR [edi + CARE_HYGIENE]
    add eax, DWORD PTR [edi + CARE_AFFECTION]
    cdq
    mov ecx, 3
    idiv ecx
    cmp eax, 85
    jge L_care_m_rad
    cmp eax, 60
    jge L_care_m_fel
    cmp eax, 35
    jge L_care_m_tr
    lea edx, [L_str_mood_car]
    mov ecx, 0x009182FF
    jmp L_care_m_set
L_care_m_rad:
    lea edx, [L_str_mood_rad]
    mov ecx, 0x0046D7FF
    jmp L_care_m_set
L_care_m_fel:
    lea edx, [L_str_mood_fel]
    mov ecx, 0x008CEB64
    jmp L_care_m_set
L_care_m_tr:
    lea edx, [L_str_mood_tranq]
    mov ecx, 0x00FFC882
L_care_m_set:
    mov DWORD PTR [ebp - 12], edx   # mood_label
    mov DWORD PTR [ebp - 16], ecx   # mood_col

    # Outer panel: px=40, py=20, pw=720, ph=560
    push 3
    push 0x00A276EB
    push 0x00301E16
    push 16
    push 560
    push 720
    push 20
    push 40
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push OFFSET L_str_care_title
    push 0x00DCC3FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 30
    push 720
    push 30
    push 40
    push ebx
    call _draw_text_rect
    add esp, 36

    # Team selector (< >): sel_y=66, sel_h=34, prev_x=180, next_x=570, arr_w=50
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 1
    jle L_care_hdr

    # h_prev
    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_care_hp_ok
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 180
    jl L_care_hp_ok
    cmp eax, 230
    jg L_care_hp_ok
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 66
    jl L_care_hp_ok
    cmp eax, 100
    jg L_care_hp_ok
    mov ecx, 1
L_care_hp_ok:
    mov DWORD PTR [ebp - 20], ecx
    mov eax, 0x00543828
    test ecx, ecx
    jz L_care_hp_c
    mov eax, 0x00BE7D55
L_care_hp_c:
    push OFFSET L_str_lt
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push 0x00E6C8B4
    push eax
    push 8
    push 34
    push 50
    push 66
    push 180
    push ebx
    call _draw_ui_btn
    add esp, 48

    # h_next
    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_care_hn_ok
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 570
    jl L_care_hn_ok
    cmp eax, 620
    jg L_care_hn_ok
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 66
    jl L_care_hn_ok
    cmp eax, 100
    jg L_care_hn_ok
    mov ecx, 1
L_care_hn_ok:
    mov DWORD PTR [ebp - 24], ecx
    mov eax, 0x00543828
    test ecx, ecx
    jz L_care_hn_c
    mov eax, 0x00BE7D55
L_care_hn_c:
    push OFFSET L_str_gt
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push 0x00E6C8B4
    push eax
    push 8
    push 34
    push 50
    push 66
    push 570
    push ebx
    call _draw_ui_btn
    add esp, 48

    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_care_hdr
    cmp DWORD PTR [ebp - 20], 0
    jne L_care_click_prev
    cmp DWORD PTR [ebp - 24], 0
    jne L_care_click_next
    jmp L_care_hdr
L_care_click_prev:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov eax, DWORD PTR [_g_ctx + CTX_care_mon_idx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    add eax, ecx
    dec eax
    xor edx, edx
    div ecx
    mov DWORD PTR [_g_ctx + CTX_care_mon_idx], edx
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 0
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_care_hdr
L_care_click_next:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov eax, DWORD PTR [_g_ctx + CTX_care_mon_idx]
    inc eax
    mov ecx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    xor edx, edx
    div ecx
    mov DWORD PTR [_g_ctx + CTX_care_mon_idx], edx
    mov DWORD PTR [_g_ctx + CTX_care_anim_type], 0
    mov DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_care_hdr:
    mov esi, DWORD PTR [ebp - 4]
    push DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    mov eax, DWORD PTR [_g_ctx + CTX_care_mon_idx]
    inc eax
    push eax
    push DWORD PTR [esi + PKMN_LEVEL]
    lea eax, [esi + PKMN_NAME]
    push eax
    push OFFSET L_str_care_mon_fmt
    push 96
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 28

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 128]
    push ecx
    push 0x0096F0FF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 34
    push 324                        # (570 - 8) - (180 + 50 + 8) = 324
    push 66
    push 238
    push ebx
    call _draw_text_rect
    add esp, 36

    # Stage: stx=66, sty=114, stw=320, sth=304
    push 2
    push 0x00C89B78
    push 0x0070482C
    push 14
    push 304
    push 320
    push 114
    push 66
    push ebx
    call _draw_round_box
    add esp, 36

    # Green cushion & shadow ellipse inside stage
    push 0x005C8044
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 28], eax   # flBr
    push eax
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 32], eax   # oB

    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 36], eax   # oP

    push 10
    push 10
    push 412                        # sty+sth-6
    push 380                        # stx+stw-6
    push 318                        # sty+204
    push 72                         # stx+6
    push ebx
    call _RoundRect@28

    push 0x003A522A
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 40], eax   # shBr
    push eax
    push ebx
    call _SelectObject@8

    push 382                        # sty+268
    push 300                        # stx+234
    push 350                        # sty+236
    push 152                        # stx+86
    push ebx
    call _Ellipse@20

    push DWORD PTR [ebp - 32]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 36]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 28]
    call _DeleteObject@4
    push DWORD PTR [ebp - 40]
    call _DeleteObject@4

    # Lolomon sprite with idle_bob + happy_jump (x87)
    fild DWORD PTR [_g_ctx + CTX_frame_count]
    fmul QWORD PTR [L_dbl_010]
    fsin
    fmul QWORD PTR [L_dbl_3]
    fistp DWORD PTR [ebp - 28]      # idle_bob

    mov DWORD PTR [ebp - 32], 0     # happy_jump = 0
    mov eax, DWORD PTR [_g_ctx + CTX_care_anim_timer]
    test eax, eax
    jle L_care_draw_spr
    mov ecx, 38
    sub ecx, eax
    mov DWORD PTR [ebp - 40], ecx
    fild DWORD PTR [ebp - 40]
    fdiv QWORD PTR [L_dbl_38]
    fst QWORD PTR [ebp - 208]       # save p (double) at [ebp-208]
    fmul QWORD PTR [L_dbl_2pi]
    fsin
    fabs
    fmul QWORD PTR [L_dbl_16]
    fistp DWORD PTR [ebp - 32]      # happy_jump

L_care_draw_spr:
    mov esi, DWORD PTR [ebp - 4]
    mov eax, DWORD PTR [esi + PKMN_SPRITE_ID]
    cmp eax, 1
    jl L_care_sid_1
    cmp eax, 11
    jle L_care_sid_ok
L_care_sid_1:
    mov eax, 1
L_care_sid_ok:
    mov edx, DWORD PTR [_g_ctx + CTX_front_sprites + eax * 4]
    test edx, edx
    jz L_care_stage_click
    mov ecx, 192                    # sty(114) + 78
    add ecx, DWORD PTR [ebp - 28]   # + idle_bob
    sub ecx, DWORD PTR [ebp - 32]   # - happy_jump
    push DWORD PTR [_g_ctx + CTX_front_h + eax * 4]
    push DWORD PTR [_g_ctx + CTX_front_w + eax * 4]
    push edx
    push 176
    push 176
    push ecx
    push 138                        # stx(66) + (320-176)/2 = 138
    push ebx
    call _draw_alpha_bitmap
    add esp, 32

L_care_stage_click:
    # Click on stage triggers pet (action 2)
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_care_anims
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_care_anims
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 106
    jl L_care_anims
    cmp eax, 346
    jg L_care_anims
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 154
    jl L_care_anims
    cmp eax, 398
    jg L_care_anims
    mov DWORD PTR [_g_ctx + CTX_care_cursor], 2
    push 2
    call _execute_care_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_care_anims:
    # 3 Care animations if care_anim_timer > 0 (p is already at [ebp - 208])
    cmp DWORD PTR [_g_ctx + CTX_care_anim_timer], 0
    jle L_care_right_panel

    mov eax, DWORD PTR [_g_ctx + CTX_care_anim_type]
    cmp eax, 1
    je L_care_anim_food
    cmp eax, 2
    je L_care_anim_brush
    cmp eax, 3
    je L_care_anim_hearts
    jmp L_care_right_panel

L_care_anim_food:
    fld QWORD PTR [ebp - 208]       # p
    fcomp QWORD PTR [L_dbl_065]
    fnstsw ax
    sahf
    jae L_care_food_crumbs
    # Flying berry: t = p / 0.65
    fld QWORD PTR [ebp - 208]
    fdiv QWORD PTR [L_dbl_065]
    fst QWORD PTR [ebp - 216]       # t
    fmul QWORD PTR [L_dbl_126]
    fistp DWORD PTR [ebp - 28]
    mov eax, DWORD PTR [ebp - 28]
    add eax, 94                     # stx(66) + 28
    mov DWORD PTR [ebp - 28], eax   # fx

    fld QWORD PTR [ebp - 216]
    fmul QWORD PTR [L_dbl_pi]
    fsin
    fmul QWORD PTR [L_dbl_110]
    fistp DWORD PTR [ebp - 32]
    fld QWORD PTR [ebp - 216]
    fmul QWORD PTR [L_dbl_45]
    fistp DWORD PTR [ebp - 36]
    mov eax, 334                    # sty(114) + 220
    sub eax, DWORD PTR [ebp - 32]
    sub eax, DWORD PTR [ebp - 36]
    mov DWORD PTR [ebp - 32], eax   # fy

    push 0x004844EB                 # RGB(235,68,72)
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 36], eax
    push 0x00191478                 # RGB(120,20,25)
    push 2
    push PS_SOLID
    call _CreatePen@12
    mov DWORD PTR [ebp - 40], eax
    push DWORD PTR [ebp - 36]
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 44], eax   # oB
    push DWORD PTR [ebp - 40]
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 48], eax   # oP

    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [ecx + 14]
    push edx
    lea edx, [eax + 14]
    push edx
    lea edx, [ecx - 14]
    push edx
    lea edx, [eax - 14]
    push edx
    push ebx
    call _Ellipse@20

    push 0x005FDC5A                 # RGB(90,220,95)
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 52], eax
    push eax
    push ebx
    call _SelectObject@8

    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [ecx - 10]
    push edx
    lea edx, [eax + 12]
    push edx
    lea edx, [ecx - 20]
    push edx
    lea edx, [eax - 2]
    push edx
    push ebx
    call _Ellipse@20

    push DWORD PTR [ebp - 44]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 48]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 36]
    call _DeleteObject@4
    push DWORD PTR [ebp - 40]
    call _DeleteObject@4
    push DWORD PTR [ebp - 52]
    call _DeleteObject@4
    jmp L_care_right_panel

L_care_food_crumbs:
    fld QWORD PTR [ebp - 208]
    fsub QWORD PTR [L_dbl_065]
    fdiv QWORD PTR [L_dbl_035]
    fstp QWORD PTR [ebp - 216]      # t

    push 0x005ADCFF                 # RGB(255,220,90)
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 36], eax
    push eax
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 44], eax
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 48], eax

    xor edi, edi
L_care_cr_loop:
    cmp edi, 6
    jge L_care_cr_end
    mov DWORD PTR [ebp - 28], edi
    fild DWORD PTR [ebp - 28]
    fmul QWORD PTR [L_dbl_1047]
    fadd QWORD PTR [L_dbl_03]
    fst QWORD PTR [ebp - 224]       # ang
    fcos
    fld QWORD PTR [ebp - 216]
    fmul QWORD PTR [L_dbl_44]
    fadd QWORD PTR [L_dbl_18]
    fmulp st(1), st(0)
    fistp DWORD PTR [ebp - 28]
    add DWORD PTR [ebp - 28], 226   # stx + stw/2

    fld QWORD PTR [ebp - 224]
    fsin
    fld QWORD PTR [ebp - 216]
    fmul QWORD PTR [L_dbl_34]
    fadd QWORD PTR [L_dbl_14]
    fmulp st(1), st(0)
    fistp DWORD PTR [ebp - 32]
    add DWORD PTR [ebp - 32], 264   # sty + 150

    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [ecx + 5]
    push edx
    lea edx, [eax + 5]
    push edx
    lea edx, [ecx - 4]
    push edx
    lea edx, [eax - 4]
    push edx
    push ebx
    call _Ellipse@20
    inc edi
    jmp L_care_cr_loop
L_care_cr_end:
    push DWORD PTR [ebp - 44]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 48]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 36]
    call _DeleteObject@4
    jmp L_care_right_panel

L_care_anim_brush:
    fld QWORD PTR [ebp - 208]
    fmul QWORD PTR [L_dbl_4pi]
    fsin
    fmul QWORD PTR [L_dbl_58]
    fistp DWORD PTR [ebp - 28]
    add DWORD PTR [ebp - 28], 226   # bx

    fld QWORD PTR [ebp - 208]
    fmul QWORD PTR [L_dbl_2pi]
    fcos
    fmul QWORD PTR [L_dbl_16]
    fistp DWORD PTR [ebp - 32]
    add DWORD PTR [ebp - 32], 226   # sty(114)+112 = 226 = by

    push 0x004280BE                 # RGB(190,128,66)
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 36], eax
    push 0x00FAF0EB                 # RGB(235,240,250)
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 40], eax
    push 0x0012243C                 # RGB(60,36,18)
    push 2
    push PS_SOLID
    call _CreatePen@12
    mov DWORD PTR [ebp - 52], eax

    push DWORD PTR [ebp - 36]
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 44], eax
    push DWORD PTR [ebp - 52]
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 48], eax

    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    push 6
    push 6
    lea edx, [ecx + 4]
    push edx
    lea edx, [eax + 22]
    push edx
    lea edx, [ecx - 10]
    push edx
    lea edx, [eax - 22]
    push edx
    push ebx
    call _RoundRect@28

    push DWORD PTR [ebp - 40]
    push ebx
    call _SelectObject@8
    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [ecx + 13]
    push edx
    lea edx, [eax + 18]
    push edx
    lea edx, [ecx + 3]
    push edx
    lea edx, [eax - 18]
    push edx
    push ebx
    call _Rectangle@20

    push DWORD PTR [ebp - 44]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 48]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 36]
    call _DeleteObject@4
    push DWORD PTR [ebp - 40]
    call _DeleteObject@4
    push DWORD PTR [ebp - 52]
    call _DeleteObject@4

    # Sparkles
    fld QWORD PTR [ebp - 208]
    fmul QWORD PTR [L_dbl_18]
    fistp DWORD PTR [ebp - 52]      # (int)(p*18.0)

    push 0x00FFF5A5                 # RGB(165,245,255)
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 36], eax
    push eax
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 44], eax
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 48], eax

    xor edi, edi
L_care_sp_loop:
    cmp edi, 6
    jge L_care_sp_end
    imul eax, edi, 43
    mov ecx, DWORD PTR [_g_ctx + CTX_frame_count]
    imul ecx, ecx, 3
    add eax, ecx
    xor edx, edx
    mov ecx, 180
    div ecx
    add edx, 136                    # stx(66)+70
    mov DWORD PTR [ebp - 28], edx   # sx

    imul eax, edi, 57
    xor edx, edx
    mov ecx, 130
    div ecx
    add edx, 189                    # sty(114)+75
    sub edx, DWORD PTR [ebp - 52]
    mov DWORD PTR [ebp - 32], edx   # sy

    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [ecx + 2]
    push edx
    lea edx, [eax + 6]
    push edx
    lea edx, [ecx - 1]
    push edx
    lea edx, [eax - 5]
    push edx
    push ebx
    call _Rectangle@20

    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [ecx + 6]
    push edx
    lea edx, [eax + 2]
    push edx
    lea edx, [ecx - 5]
    push edx
    lea edx, [eax - 1]
    push edx
    push ebx
    call _Rectangle@20

    inc edi
    jmp L_care_sp_loop
L_care_sp_end:
    push DWORD PTR [ebp - 44]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 48]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 36]
    call _DeleteObject@4
    jmp L_care_right_panel

L_care_anim_hearts:
    fld QWORD PTR [ebp - 208]
    fmul QWORD PTR [L_dbl_115]
    fistp DWORD PTR [ebp - 52]      # (int)(p*115.0)

    push 0x00915CFF                 # RGB(255,92,145)
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 36], eax
    push 0x0044199B                 # RGB(155,25,68)
    push 1
    push PS_SOLID
    call _CreatePen@12
    mov DWORD PTR [ebp - 40], eax
    push DWORD PTR [ebp - 36]
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 44], eax
    push DWORD PTR [ebp - 40]
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 48], eax

    xor edi, edi
L_care_ht_loop:
    cmp edi, 5
    jge L_care_ht_end
    mov DWORD PTR [ebp - 28], edi
    fld QWORD PTR [ebp - 208]
    fmul QWORD PTR [L_dbl_6]
    fiadd DWORD PTR [ebp - 28]
    fsin
    fmul QWORD PTR [L_dbl_10]
    fistp DWORD PTR [ebp - 28]
    imul eax, edi, 38
    add eax, 151                    # stx(66)+85
    add DWORD PTR [ebp - 28], eax   # hx

    mov eax, 289                    # sty(114)+175
    sub eax, DWORD PTR [ebp - 52]
    test edi, 1
    jz L_care_ht_y_ok
    sub eax, 22
L_care_ht_y_ok:
    mov DWORD PTR [ebp - 32], eax   # hy

    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [ecx + 2]
    push edx
    lea edx, [eax + 1]
    push edx
    lea edx, [ecx - 8]
    push edx
    lea edx, [eax - 9]
    push edx
    push ebx
    call _Ellipse@20

    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [ecx + 2]
    push edx
    lea edx, [eax + 9]
    push edx
    lea edx, [ecx - 8]
    push edx
    lea edx, [eax - 1]
    push edx
    push ebx
    call _Ellipse@20

    # Triangle POINT[3] at [ebp - 260] (24 bytes)
    mov eax, DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 32]
    lea edx, [eax - 9]
    mov DWORD PTR [ebp - 260], edx
    lea edx, [ecx - 1]
    mov DWORD PTR [ebp - 256], edx
    lea edx, [eax + 9]
    mov DWORD PTR [ebp - 252], edx
    lea edx, [ecx - 1]
    mov DWORD PTR [ebp - 248], edx
    mov DWORD PTR [ebp - 244], eax
    lea edx, [ecx + 10]
    mov DWORD PTR [ebp - 240], edx

    push 3
    lea eax, [ebp - 260]
    push eax
    push ebx
    call _Polygon@12

    inc edi
    jmp L_care_ht_loop
L_care_ht_end:
    push DWORD PTR [ebp - 44]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 48]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 36]
    call _DeleteObject@4
    push DWORD PTR [ebp - 40]
    call _DeleteObject@4

L_care_right_panel:
    # Right panel: rx=408, ry=114, rw=326, sth=304
    push 2
    push 0x00A57D5F
    push 0x0040281C
    push 14
    push 304
    push 326
    push 114
    push 408
    push ebx
    call _draw_round_box
    add esp, 36

    # Mood badge
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push OFFSET L_str_mood_hdr
    push 0x00EBD2B9
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 294
    push 130
    push 424
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push DWORD PTR [ebp - 12]       # mood_label
    push DWORD PTR [ebp - 16]       # mood_col
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 30
    push 294
    push 148
    push 424
    push ebx
    call _draw_text_rect
    add esp, 36

    # 3 Care status bars
    xor edi, edi                    # b = 0..2
L_care_bar_loop:
    cmp edi, 3
    jge L_care_bar_end

    imul esi, edi, 70
    add esi, 198                    # by = 114 + 84 + b*70
    mov eax, DWORD PTR [ebp - 8]    # cs
    mov eax, DWORD PTR [eax + edi * 4]  # val
    mov DWORD PTR [ebp - 28], eax

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push DWORD PTR [L_care_bar_names + edi * 4]
    push 0x00FFF2EB
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 20
    push 230
    push esi
    push 424
    push ebx
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [ebp - 28]
    push OFFSET L_str_pct_fmt
    push 16
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 16

    push DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 128]
    push ecx
    push DWORD PTR [L_care_bar_cols + edi * 4]
    push 0
    push 20
    push 60
    push esi
    push 658                        # rx + rw - 76 = 658
    push ebx
    call _draw_text_rect
    add esp, 36

    # Bar track: (424, by+24, 294, 22)
    lea eax, [esi + 24]
    push 2
    push 0x007D5C46
    push 0x00241610
    push 8
    push 22
    push 294
    push eax
    push 424
    push ebx
    call _draw_round_box
    add esp, 36

    # fill_w = 290 * val / 100
    imul eax, DWORD PTR [ebp - 28], 290
    cdq
    mov ecx, 100
    idiv ecx
    test eax, eax
    jle L_care_bar_next
    lea edx, [esi + 26]
    push 1
    push DWORD PTR [L_care_bar_cols + edi * 4]
    push DWORD PTR [L_care_bar_cols + edi * 4]
    push 6
    push 18
    push eax
    push edx
    push 426
    push ebx
    call _draw_round_box
    add esp, 36

L_care_bar_next:
    inc edi
    jmp L_care_bar_loop

L_care_bar_end:
    # Feedback box: (66, 432, 668, 44)
    push 2
    push 0x00289AE0
    push 0x00E6F2F4
    push 10
    push 44
    push 668
    push 432
    push 66
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [_g_ctx + CTX_care_feedback]
    push ecx
    push 0x00302420
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 44
    push 640
    push 432
    push 80
    push ebx
    call _draw_text_rect
    add esp, 36

    # 4 Action buttons: cby=490, cbh=48, cbw=158, cgap=12 -> stride=170
    xor edi, edi
L_care_btn_loop:
    cmp edi, 4
    jge L_care_footer

    imul esi, edi, 170
    add esi, 66                     # cbx

    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_care_b_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, esi
    jl L_care_b_nohov
    lea edx, [esi + 158]
    cmp eax, edx
    jg L_care_b_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 490
    jl L_care_b_nohov
    cmp eax, 538
    jg L_care_b_nohov
    mov ecx, 1
    mov DWORD PTR [_g_ctx + CTX_care_cursor], edi
L_care_b_nohov:
    mov DWORD PTR [ebp - 20], ecx   # hov
    xor edx, edx
    cmp DWORD PTR [_g_ctx + CTX_care_cursor], edi
    sete dl

    mov eax, DWORD PTR [L_care_norm_cols + edi * 4]
    mov ecx, 0x00F0E1D7
    mov DWORD PTR [ebp - 24], 2
    test edx, edx
    jz L_care_b_col_ok
    mov eax, DWORD PTR [L_care_hov_cols + edi * 4]
    mov ecx, 0x0082F5FF
    mov DWORD PTR [ebp - 24], 3
L_care_b_col_ok:
    push DWORD PTR [L_care_btns + edi * 4]
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push DWORD PTR [ebp - 24]
    push ecx
    push eax
    push 10
    push 48
    push 158
    push 490
    push esi
    push ebx
    call _draw_ui_btn
    add esp, 48

    cmp DWORD PTR [ebp - 20], 0
    je L_care_b_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_care_b_next
    mov DWORD PTR [_g_ctx + CTX_care_cursor], edi
    push edi
    call _execute_care_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_care_b_next:
    inc edi
    jmp L_care_btn_loop

L_care_footer:
    push DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push OFFSET L_str_care_footer
    push 0x00D7B9A5
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 720
    push 556
    push 40
    push ebx
    call _draw_text_rect
    add esp, 36
    jmp L_rom_done

# ------------------------------------------------------------------------------
# Overlay 5: OVW_SUB_TEAM_MENU
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_team_menu] SUB-BLOCO [Menu Overlay 5]: Tela de Gerenciamento da Equipe (ate 6 Lolomons)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_team_menu:
    # Panel: px=40, py=15, pw=720, ph=570
    push 3
    push 0x0028A5F0
    push 0x002C1C14
    push 14
    push 570
    push 720
    push 15
    push 40
    push ebx
    call _draw_round_box
    add esp, 36

    push DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    push OFFSET L_str_team_hdr
    push 64
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 16

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    lea ecx, [ebp - 128]
    push ecx
    push 0x004BE1FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 28
    push 720
    push 23
    push 40
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_team_sub
    push 0x00F0D7BE
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 720
    push 51
    push 40
    push ebx
    call _draw_text_rect
    add esp, 36

    # Optional release_msg
    mov DWORD PTR [ebp - 4], 71     # start_y = py + 56 = 71
    cmp BYTE PTR [_g_ctx + CTX_release_msg], 0
    je L_tm_cards_prep
    mov DWORD PTR [ebp - 4], 85     # start_y = py + 70 = 85
    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    lea ecx, [_g_ctx + CTX_release_msg]
    push ecx
    push 0x0096F56E
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 660
    push 67
    push 70
    push ebx
    call _draw_text_rect
    add esp, 36

L_tm_cards_prep:
    mov DWORD PTR [ebp - 8], 68     # card_h
    mov DWORD PTR [ebp - 12], 8     # card_gap
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 5
    jle L_tm_loop_init
    mov DWORD PTR [ebp - 8], 64
    mov DWORD PTR [ebp - 12], 6

L_tm_loop_init:
    xor edi, edi                    # i = 0
L_tm_loop:
    cmp edi, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge L_tm_back_btn

    imul eax, edi, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]    # esi = tp
    mov DWORD PTR [ebp - 16], esi

    # ry = start_y + i * (card_h + card_gap); rx = 60, rw = 680, rh = card_h
    mov eax, DWORD PTR [ebp - 8]
    add eax, DWORD PTR [ebp - 12]
    imul eax, edi
    add eax, DWORD PTR [ebp - 4]
    mov DWORD PTR [ebp - 20], eax   # ry

    # lx = 60 + 680 - 110 = 630, ly = ry + (rh - 34)/2, lw = 95, lh = 34
    mov ecx, DWORD PTR [ebp - 8]
    sub ecx, 34
    sar ecx, 1
    add ecx, eax
    mov DWORD PTR [ebp - 24], ecx   # ly

    # is_card_hover
    xor edx, edx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 60
    jl L_tm_no_chov
    cmp eax, 740
    jg L_tm_no_chov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, DWORD PTR [ebp - 20]
    jl L_tm_no_chov
    mov ecx, DWORD PTR [ebp - 20]
    add ecx, DWORD PTR [ebp - 8]
    cmp eax, ecx
    jg L_tm_no_chov
    mov edx, 1
L_tm_no_chov:
    mov DWORD PTR [ebp - 28], edx   # is_card_hover

    # h_lib
    xor edx, edx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 630
    jl L_tm_no_lhov
    cmp eax, 725
    jg L_tm_no_lhov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, DWORD PTR [ebp - 24]
    jl L_tm_no_lhov
    mov ecx, DWORD PTR [ebp - 24]
    add ecx, 34
    cmp eax, ecx
    jg L_tm_no_lhov
    mov edx, 1
L_tm_no_lhov:
    mov DWORD PTR [ebp - 32], edx   # h_lib

    cmp DWORD PTR [ebp - 28], 0
    je L_tm_no_mcur
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_tm_no_mcur
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jne L_tm_no_mcur
    cmp DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    jne L_tm_no_mcur
    mov DWORD PTR [_g_ctx + CTX_team_menu_cursor], edi
    mov DWORD PTR [_g_ctx + CTX_team_lib_focus], edx
L_tm_no_mcur:
    # is_lead
    xor eax, eax
    cmp edi, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    sete al
    mov DWORD PTR [ebp - 36], eax   # is_lead

    # is_card_focused / is_lib_focused
    xor ecx, ecx
    xor edx, edx
    cmp DWORD PTR [_g_ctx + CTX_team_menu_cursor], edi
    jne L_tm_foc_done
    cmp DWORD PTR [_g_ctx + CTX_team_lib_focus], 0
    sete cl
    cmp DWORD PTR [_g_ctx + CTX_team_lib_focus], 1
    sete dl
L_tm_foc_done:
    mov DWORD PTR [ebp - 40], edx   # is_lib_focused

    # Card colors
    cmp DWORD PTR [ebp - 36], 0
    jne L_tm_col_lead
    test ecx, ecx
    jnz L_tm_col_foc
    mov eax, 0x003E281C             # RGB(28,40,62)
    mov edx, 0x0091735A             # RGB(90,115,145)
    jmp L_tm_col_ok
L_tm_col_lead:
    mov eax, 0x00304620             # RGB(32,70,48)
    mov edx, 0x006EE650             # RGB(80,230,110)
    jmp L_tm_col_ok
L_tm_col_foc:
    mov eax, 0x005F412D             # RGB(45,65,95)
    mov edx, 0x0078F0FF             # RGB(255,240,120)
L_tm_col_ok:
    push 2
    push edx
    push eax
    push 10
    push DWORD PTR [ebp - 8]
    push 680
    push DWORD PTR [ebp - 20]
    push 60
    push ebx
    call _draw_round_box
    add esp, 36

    # Icon sprite
    mov eax, DWORD PTR [esi + PKMN_SPRITE_ID]
    cmp eax, 1
    jl L_tm_sid_1
    cmp eax, 11
    jle L_tm_sid_ok
L_tm_sid_1:
    mov eax, 1
L_tm_sid_ok:
    mov edx, DWORD PTR [_g_ctx + CTX_icon_sprites + eax * 4]
    test edx, edx
    jz L_tm_lines
    mov ecx, DWORD PTR [ebp - 8]
    sub ecx, 52
    sar ecx, 1
    add ecx, DWORD PTR [ebp - 20]
    push DWORD PTR [_g_ctx + CTX_icon_h + eax * 4]
    push DWORD PTR [_g_ctx + CTX_icon_w + eax * 4]
    push edx
    push 52
    push 52
    push ecx
    push 68
    push ebx
    call _draw_alpha_bitmap
    add esp, 32

L_tm_lines:
    # line1: "%s (Lv.%d)%s | HP: %d/%d | EXP: %d/%d"
    lea eax, [L_str_empty]
    cmp DWORD PTR [ebp - 36], 0
    je L_tm_l1_tag_ok
    lea eax, [L_str_team_lead]
L_tm_l1_tag_ok:
    push DWORD PTR [esi + PKMN_MAX_EXP]
    push DWORD PTR [esi + PKMN_CURRENT_EXP]
    push DWORD PTR [esi + PKMN_MAX_HP]
    push DWORD PTR [esi + PKMN_CURRENT_HP]
    push eax
    push DWORD PTR [esi + PKMN_LEVEL]
    lea ecx, [esi + PKMN_NAME]
    push ecx
    push OFFSET L_str_team_l1
    push 128
    lea ecx, [ebp - 256]
    push ecx
    call _snprintf
    add esp, 40

    mov eax, DWORD PTR [ebp - 20]
    add eax, 5
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS | DT_NOPREFIX
    lea ecx, [ebp - 256]
    push ecx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 19
    push 494                        # (630 - 8) - 128 = 494
    push eax
    push 128
    push ebx
    call _draw_text_rect
    add esp, 36

    # line2: "Tipo: %s%s%s | ATQ:%d DEF:%d AGI:%d"
    push DWORD PTR [esi + PKMN_TYPE1]
    call _get_type_name
    add esp, 4
    mov DWORD PTR [ebp - 44], eax   # t1_name

    lea ecx, [L_str_empty]
    lea edx, [L_str_empty]
    cmp DWORD PTR [esi + PKMN_TYPE2], TYPE_NONE
    je L_tm_l2_t2_ok
    push DWORD PTR [esi + PKMN_TYPE2]
    call _get_type_name
    add esp, 4
    mov edx, eax
    lea ecx, [L_str_slash]
L_tm_l2_t2_ok:
    push DWORD PTR [esi + PKMN_AGILITY]
    push DWORD PTR [esi + PKMN_DEFENSE]
    push DWORD PTR [esi + PKMN_ATTACK]
    push edx
    push ecx
    push DWORD PTR [ebp - 44]
    push OFFSET L_str_team_l2
    push 128
    lea ecx, [ebp - 256]
    push ecx
    call _snprintf
    add esp, 36

    mov eax, DWORD PTR [ebp - 20]
    add eax, 25
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS | DT_NOPREFIX
    lea ecx, [ebp - 256]
    push ecx
    push 0x0050DCFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 17
    push 494
    push eax
    push 128
    push ebx
    call _draw_text_rect
    add esp, 36

    # line3: "Golpes: %s (%d), %s (%d), %s (%d)"
    push DWORD PTR [esi + PKMN_MOVES + 2 * MOVE_SIZE + MOVE_CURRENT_PP]
    lea eax, [esi + PKMN_MOVES + 2 * MOVE_SIZE + MOVE_NAME]
    push eax
    push DWORD PTR [esi + PKMN_MOVES + 1 * MOVE_SIZE + MOVE_CURRENT_PP]
    lea eax, [esi + PKMN_MOVES + 1 * MOVE_SIZE + MOVE_NAME]
    push eax
    push DWORD PTR [esi + PKMN_MOVES + 0 * MOVE_SIZE + MOVE_CURRENT_PP]
    lea eax, [esi + PKMN_MOVES + 0 * MOVE_SIZE + MOVE_NAME]
    push eax
    push OFFSET L_str_team_l3
    push 128
    lea ecx, [ebp - 256]
    push ecx
    call _snprintf
    add esp, 36

    mov eax, DWORD PTR [ebp - 20]
    add eax, 43
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS | DT_NOPREFIX
    lea ecx, [ebp - 256]
    push ecx
    push 0x00EBD2BE
    push DWORD PTR [_g_ctx + CTX_font_tiny_pixel]
    push 18
    push 494
    push eax
    push 128
    push ebx
    call _draw_text_rect
    add esp, 36

    # LIBERAR button
    mov eax, 0x002326A0             # norm fill RGB(160,38,35)
    mov ecx, 0x00E6E6E6             # norm border
    lea edx, [L_str_lib_norm]
    cmp DWORD PTR [ebp - 40], 0
    je L_tm_lib_draw
    mov eax, 0x002D32DC             # foc fill RGB(220,50,45)
    mov ecx, 0x0078F0FF             # foc border
    lea edx, [L_str_lib_foc]
L_tm_lib_draw:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push ecx
    push eax
    push 6
    push 34
    push 95
    push DWORD PTR [ebp - 24]
    push 630
    push ebx
    call _draw_ui_btn
    add esp, 48

    # Click on card / LIBERAR
    cmp DWORD PTR [ebp - 28], 0
    je L_tm_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_tm_next
    cmp DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    jne L_tm_next
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jne L_tm_next

    push SFX_CLICK
    call _play_sfx
    add esp, 4
    cmp DWORD PTR [ebp - 32], 0
    je L_tm_set_lead
    # Clicked LIBERAR
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 1
    jg L_tm_ask_rel
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], -2
    jmp L_tm_clr_clk
L_tm_ask_rel:
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], edi
    mov DWORD PTR [_g_ctx + CTX_release_modal_cursor], 0
    jmp L_tm_clr_clk
L_tm_set_lead:
    push esi
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz L_tm_clr_clk
    mov DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX], edi
    push PKMN_SIZE
    push esi
    lea ecx, [_g_ctx + CTX_player]
    push ecx
    call _memcpy
    add esp, 12
L_tm_clr_clk:
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_tm_next:
    inc edi
    jmp L_tm_loop

L_tm_back_btn:
    # Back button: bcx=240, bcy=539, bcw=320, bch=36
    xor esi, esi
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_tm_bk_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 240
    jl L_tm_bk_nohov
    cmp eax, 560
    jg L_tm_bk_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 539
    jl L_tm_bk_nohov
    cmp eax, 575
    jg L_tm_bk_nohov
    mov esi, 1
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jne L_tm_bk_nohov
    cmp DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    jne L_tm_bk_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    mov DWORD PTR [_g_ctx + CTX_team_menu_cursor], eax
    mov DWORD PTR [_g_ctx + CTX_team_lib_focus], 0
L_tm_bk_nohov:
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    cmp DWORD PTR [_g_ctx + CTX_team_menu_cursor], eax
    je L_tm_bk_foc
    mov eax, 0x00232891
    mov ecx, 0x00FFFFFF
    lea edx, [L_str_back_norm]
    jmp L_tm_bk_draw
L_tm_bk_foc:
    mov eax, 0x00323CC3
    mov ecx, 0x0078F0FF
    lea edx, [L_str_back_foc]
L_tm_bk_draw:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push ecx
    push eax
    push 8
    push 36
    push 320
    push 539
    push 240
    push ebx
    call _draw_ui_btn
    add esp, 48

    test esi, esi
    jz L_tm_giralolo_btn
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_tm_giralolo_btn
    cmp DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    jne L_tm_giralolo_btn
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jne L_tm_giralolo_btn
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    mov DWORD PTR [_g_ctx + CTX_team_menu_cursor], eax
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_tm_giralolo_btn:
    call _find_giralolo_in_team
    cmp eax, 0
    jl L_tm_learn_modal

    # GOLPES [G] button: ax=590, ay=23, aw=150, ah=26
    xor esi, esi
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_tm_gb_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 590
    jl L_tm_gb_nohov
    cmp eax, 740
    jg L_tm_gb_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 23
    jl L_tm_gb_nohov
    cmp eax, 49
    jg L_tm_gb_nohov
    mov esi, 1
L_tm_gb_nohov:
    mov eax, 0x00963460             # RGB(96,52,150)
    mov ecx, 0x00FFAAE1             # RGB(225,170,255)
    test esi, esi
    jz L_tm_gb_draw
    mov eax, 0x00D2508C             # RGB(140,80,210)
    mov ecx, 0x0078F0FF
L_tm_gb_draw:
    push OFFSET L_str_golpes_g
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 2
    push ecx
    push eax
    push 8
    push 26
    push 150
    push 23
    push 590
    push ebx
    call _draw_ui_btn
    add esp, 48

    test esi, esi
    jz L_tm_learn_modal
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_tm_learn_modal
    cmp DWORD PTR [_g_ctx + CTX_learn_stage], 0
    jne L_tm_learn_modal
    cmp DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    jne L_tm_learn_modal
    call _open_learn_menu
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_tm_learn_modal:
    push ebx
    call _render_learn_move_modal
    add esp, 4

    # Release confirm modal (>= 0) or last-mon warning (== -2)
    mov eax, DWORD PTR [_g_ctx + CTX_release_confirm_idx]
    cmp eax, -2
    je L_tm_rel_warn
    cmp eax, 0
    jl L_rom_done
    cmp eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge L_rom_done

    # Confirm modal: cx=150, cy=155, cw=500, ch=250
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]

    push 3
    push 0x0028A0F0
    push 0x00261812
    push 14
    push 250
    push 500
    push 155
    push 150
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_rel_title
    push 0x004BDCFF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 30
    push 500
    push 169
    push 150
    push ebx
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [esi + PKMN_LEVEL]
    lea eax, [esi + PKMN_NAME]
    push eax
    push OFFSET L_str_rel_q1
    push 128
    lea ecx, [ebp - 256]
    push ecx
    call _snprintf
    add esp, 20

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    lea ecx, [ebp - 256]
    push ecx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 30
    push 460
    push 209
    push 170
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_rel_q2
    push 0x00EBDCD2
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 36
    push 460
    push 243
    push 170
    push ebx
    call _draw_text_rect
    add esp, 36

    # Buttons: b1=(185,315,195,44), b2=(420,315,195,44)
    xor ecx, ecx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 185
    jl L_tm_r_h1_no
    cmp eax, 380
    jg L_tm_r_h1_no
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 315
    jl L_tm_r_h1_no
    cmp eax, 359
    jg L_tm_r_h1_no
    mov ecx, 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_tm_r_h1_no
    mov DWORD PTR [_g_ctx + CTX_release_modal_cursor], 0
L_tm_r_h1_no:
    mov DWORD PTR [ebp - 4], ecx    # h1

    xor ecx, ecx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 420
    jl L_tm_r_h2_no
    cmp eax, 615
    jg L_tm_r_h2_no
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 315
    jl L_tm_r_h2_no
    cmp eax, 359
    jg L_tm_r_h2_no
    mov ecx, 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_tm_r_h2_no
    mov DWORD PTR [_g_ctx + CTX_release_modal_cursor], 1
L_tm_r_h2_no:
    mov DWORD PTR [ebp - 8], ecx    # h2

    # Button 1: SIM, LIBERTAR
    cmp DWORD PTR [_g_ctx + CTX_release_modal_cursor], 0
    je L_tm_r_b1_f
    mov eax, 0x002328A5
    mov ecx, 0x00FFFFFF
    lea edx, [L_str_rel_yes_n]
    jmp L_tm_r_b1_d
L_tm_r_b1_f:
    mov eax, 0x002D37D7
    mov ecx, 0x0078F0FF
    lea edx, [L_str_rel_yes_f]
L_tm_r_b1_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push ecx
    push eax
    push 8
    push 44
    push 195
    push 315
    push 185
    push ebx
    call _draw_ui_btn
    add esp, 48

    # Button 2: CANCELAR
    cmp DWORD PTR [_g_ctx + CTX_release_modal_cursor], 1
    je L_tm_r_b2_f
    mov eax, 0x0069442D
    mov ecx, 0x00FFFFFF
    lea edx, [L_str_rel_can_n]
    jmp L_tm_r_b2_d
L_tm_r_b2_f:
    mov eax, 0x008C5F41
    mov ecx, 0x0078F0FF
    lea edx, [L_str_rel_can_f]
L_tm_r_b2_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push ecx
    push eax
    push 8
    push 44
    push 195
    push 315
    push 420
    push ebx
    call _draw_ui_btn
    add esp, 48

    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rom_done
    cmp DWORD PTR [ebp - 4], 0
    jne L_tm_r_clk1
    cmp DWORD PTR [ebp - 8], 0
    jne L_tm_r_clk2
    jmp L_rom_done
L_tm_r_clk1:
    mov DWORD PTR [_g_ctx + CTX_release_modal_cursor], 0
    push DWORD PTR [_g_ctx + CTX_release_confirm_idx]
    call _execute_release_pokemon
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done
L_tm_r_clk2:
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_release_modal_cursor], 1
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done

L_tm_rel_warn:
    # Last-mon warning modal: cx=120, cy=165, cw=560, ch=220
    push 3
    push 0x002D32DC
    push 0x00261812
    push 14
    push 220
    push 560
    push 165
    push 120
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_rel_err_t
    push 0x00505AFF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 30
    push 560
    push 181
    push 120
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_rel_err_1
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 30
    push 520
    push 221
    push 140
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_rel_err_2
    push 0x00EBDCD2
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 36
    push 520
    push 253
    push 140
    push ebx
    call _draw_text_rect
    add esp, 36

    # OK button: (320, 309, 160, 44)
    xor esi, esi
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_tm_rw_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 320
    jl L_tm_rw_nohov
    cmp eax, 480
    jg L_tm_rw_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 309
    jl L_tm_rw_nohov
    cmp eax, 353
    jg L_tm_rw_nohov
    mov esi, 1
L_tm_rw_nohov:
    mov eax, 0x008C5826
    test esi, esi
    jz L_tm_rw_draw
    mov eax, 0x00B97837
L_tm_rw_draw:
    push OFFSET L_str_rel_err_ok
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push 0x0078F0FF
    push eax
    push 8
    push 44
    push 160
    push 309
    push 320
    push ebx
    call _draw_ui_btn
    add esp, 48

    test esi, esi
    jz L_rom_done
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rom_done
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_release_confirm_idx], -1
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done

# ------------------------------------------------------------------------------
# Overlay 6: OVW_SUB_BAG_MENU
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_bag_menu] SUB-BLOCO [Menu Overlay 6]: Tela da Mochila no Overworld (itens e quantidades)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_bag_menu:
    # Panel: px=80, py=45, pw=640, ph=510
    push 3
    push 0x0028A5F0
    push 0x002C1C14
    push 14
    push 510
    push 640
    push 45
    push 80
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_bag_title
    push 0x004BE1FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 34
    push 640
    push 59
    push 80
    push ebx
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS]
    push OFFSET L_str_bag_cred
    push 64
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 16

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    lea ecx, [ebp - 128]
    push ecx
    push 0x00B4E6B4
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 24
    push 640
    push 93
    push 80
    push ebx
    call _draw_text_rect
    add esp, 36

    xor edi, edi                    # i = 0..2
L_bag_loop:
    cmp edi, ITEM_TOTAL_TYPES
    jge L_bag_back

    imul eax, edi, ITEM_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_BAG + eax]
    mov DWORD PTR [ebp - 4], esi

    # ix=110, iy=125+i*92, iw=580, ih=80
    imul eax, edi, 92
    add eax, 125
    mov DWORD PTR [ebp - 8], eax    # iy

    # hover card
    mov edx, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp edx, 110
    jl L_bag_no_chov
    cmp edx, 690
    jg L_bag_no_chov
    mov edx, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp edx, eax
    jl L_bag_no_chov
    lea ecx, [eax + 80]
    cmp edx, ecx
    jg L_bag_no_chov
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_bag_no_chov
    mov DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], edi
L_bag_no_chov:
    xor edx, edx
    cmp DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], edi
    sete dl
    mov DWORD PTR [ebp - 12], edx   # is_focused

    mov eax, 0x003E281C
    mov ecx, 0x0091735A
    mov DWORD PTR [ebp - 16], 2
    test edx, edx
    jz L_bag_c_ok
    mov eax, 0x00503424
    mov ecx, 0x003CDCFF
    mov DWORD PTR [ebp - 16], 3
L_bag_c_ok:
    push DWORD PTR [ebp - 16]
    push ecx
    push eax
    push 8
    push 80
    push 580
    push DWORD PTR [ebp - 8]
    push 110
    push ebx
    call _draw_round_box
    add esp, 36

    # Name
    lea ecx, [L_str_fmt_plain]
    mov eax, 0x0064EBFF
    cmp DWORD PTR [ebp - 12], 0
    je L_bag_n_ok
    lea ecx, [L_str_fmt_arrow]
    mov eax, 0x0082F5FF
L_bag_n_ok:
    mov DWORD PTR [ebp - 16], eax
    lea edx, [esi + ITEM_NAME]
    push edx
    push ecx
    push 64
    lea eax, [ebp - 128]
    push eax
    call _snprintf
    add esp, 16

    mov eax, DWORD PTR [ebp - 8]
    add eax, 8
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 128]
    push ecx
    push DWORD PTR [ebp - 16]
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 28
    push 220
    push eax
    push 126
    push ebx
    call _draw_text_rect
    add esp, 36

    # Quantity
    push DWORD PTR [esi + ITEM_COUNT]
    push OFFSET L_str_bag_qtd
    push 32
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 16

    mov eax, 0x00A0A0A0
    cmp DWORD PTR [esi + ITEM_COUNT], 0
    jle L_bag_q_c
    mov eax, 0x00FFFFFF
L_bag_q_c:
    mov edx, DWORD PTR [ebp - 8]
    add edx, 10
    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 128]
    push ecx
    push eax
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 24
    push 190
    push edx
    push 350
    push ebx
    call _draw_text_rect
    add esp, 36

    # Description
    mov edx, DWORD PTR [ebp - 8]
    add edx, 40
    push DT_WORDBREAK | DT_LEFT
    lea ecx, [esi + ITEM_DESCRIPTION]
    push ecx
    push 0x00EBD2BE
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 34
    push 404
    push edx
    push 126
    push ebx
    call _draw_text_rect
    add esp, 36

    # Right action button: ux=545, uy=iy+20, uw=130, uh=38
    mov edx, DWORD PTR [ebp - 8]
    add edx, 20
    mov DWORD PTR [ebp - 20], edx   # uy

    cmp edi, ITEM_POKEBOLA
    je L_bag_pokeball_btn

    # Pocao / Revive USAR button
    xor ecx, ecx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 545
    jl L_bag_u_nohov
    cmp eax, 675
    jg L_bag_u_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, edx
    jl L_bag_u_nohov
    add edx, 38
    cmp eax, edx
    jg L_bag_u_nohov
    mov ecx, 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_bag_u_nohov
    mov DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], edi
L_bag_u_nohov:
    mov DWORD PTR [ebp - 24], ecx   # h_u

    xor edx, edx
    cmp DWORD PTR [esi + ITEM_COUNT], 0
    setg dl
    mov DWORD PTR [ebp - 28], edx   # can_use

    # fill / border / text color
    test edx, edx
    jz L_bag_u_dis
    mov eax, 0x003C7D23             # norm green
    cmp DWORD PTR [ebp - 12], 0
    jne L_bag_u_hi
    test ecx, ecx
    jz L_bag_u_f_ok
L_bag_u_hi:
    mov eax, 0x005AAF37             # hi green
L_bag_u_f_ok:
    mov ecx, 0x00C8C8C8
    mov DWORD PTR [ebp - 32], 0x00FFFFFF
    jmp L_bag_u_brd
L_bag_u_dis:
    mov eax, 0x0050463C
    mov ecx, 0x00646464
    mov DWORD PTR [ebp - 32], 0x008C8C8C
L_bag_u_brd:
    mov DWORD PTR [ebp - 36], 1     # pen_w
    cmp DWORD PTR [ebp - 12], 0
    je L_bag_u_lbl
    mov ecx, 0x00FFFFFF
    mov DWORD PTR [ebp - 36], 2
L_bag_u_lbl:
    cmp DWORD PTR [ebp - 12], 0
    jne L_bag_u_lf
    lea edx, [L_str_bag_use_hp]
    cmp edi, ITEM_POCAO
    je L_bag_u_draw
    lea edx, [L_str_bag_use_rev]
    jmp L_bag_u_draw
L_bag_u_lf:
    lea edx, [L_str_bag_use_f]
L_bag_u_draw:
    push edx
    push DWORD PTR [ebp - 32]
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push DWORD PTR [ebp - 36]
    push ecx
    push eax
    push 6
    push 38
    push 130
    push DWORD PTR [ebp - 20]
    push 545
    push ebx
    call _draw_ui_btn
    add esp, 48

    cmp DWORD PTR [ebp - 24], 0
    je L_bag_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_bag_next
    cmp DWORD PTR [ebp - 28], 0
    je L_bag_next
    push edi
    call _execute_bag_ovw_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_bag_next

L_bag_pokeball_btn:
    push OFFSET L_str_bag_battle
    push 0x00A5968C
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 1
    push 0x0073645A
    push 0x00463A32
    push 6
    push 38
    push 130
    push DWORD PTR [ebp - 20]
    push 545
    push ebx
    call _draw_ui_btn
    add esp, 48

L_bag_next:
    inc edi
    jmp L_bag_loop

L_bag_back:
    # Back button: bcx=280, bcy=503, bcw=240, bch=40
    xor esi, esi
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_bag_bk_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 280
    jl L_bag_bk_nohov
    cmp eax, 520
    jg L_bag_bk_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 503
    jl L_bag_bk_nohov
    cmp eax, 543
    jg L_bag_bk_nohov
    mov esi, 1
    mov DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], 3
L_bag_bk_nohov:
    cmp DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], 3
    je L_bag_bk_f
    mov eax, 0x00232891
    mov ecx, 0x00FFFFFF
    mov DWORD PTR [ebp - 4], 2
    lea edx, [L_str_back_norm]
    jmp L_bag_bk_d
L_bag_bk_f:
    mov eax, 0x003741CD
    mov ecx, 0x0050E6FF
    mov DWORD PTR [ebp - 4], 3
    lea edx, [L_str_back_foc]
L_bag_bk_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push DWORD PTR [ebp - 4]
    push ecx
    push eax
    push 8
    push 40
    push 240
    push 503
    push 280
    push ebx
    call _draw_ui_btn
    add esp, 48

    test esi, esi
    jz L_rom_done
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rom_done
    mov DWORD PTR [_g_ctx + CTX_bag_ovw_cursor], 3
    push 3
    call _execute_bag_ovw_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done

# ------------------------------------------------------------------------------
# Overlay 7: OVW_SUB_SAVE_MENU
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_save_menu] SUB-BLOCO [Menu Overlay 7]: Tela de confirmacao de Salvamento
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_save_menu:
    # Panel: sx=80, sy=75, sw=640, sh=440
    push 3
    push 0x0028A5F0
    push 0x002C1C14
    push 14
    push 440
    push 640
    push 75
    push 80
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_save_title
    push 0x004BE1FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 34
    push 640
    push 91
    push 80
    push ebx
    call _draw_text_rect
    add esp, 36

    # format_play_time(time_str, 64) at [ebp - 64]
    push 64
    lea ecx, [ebp - 64]
    push ecx
    call _format_play_time
    add esp, 8

    # Line 1: Treinador
    lea eax, [L_str_BRUNO]
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_FEMALE
    jne L_sav_n_ok
    lea eax, [L_str_BIANCA]
L_sav_n_ok:
    push eax
    push OFFSET L_str_save_p
    push 128
    lea ecx, [ebp - 192]
    push ecx
    call _snprintf
    add esp, 16

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 192]
    push ecx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 28
    push 576
    push 143
    push 112
    push ebx
    call _draw_text_rect
    add esp, 36

    # Line 2: Localizacao
    push DWORD PTR [_g_ctx + CTX_current_map]
    call _get_map_title
    add esp, 4
    push eax
    push OFFSET L_str_save_l
    push 128
    lea ecx, [ebp - 192]
    push ecx
    call _snprintf
    add esp, 16

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 192]
    push ecx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 28
    push 576
    push 177
    push 112
    push ebx
    call _draw_text_rect
    add esp, 36

    # Line 3: Insignias
    lea eax, [L_str_save_b0]
    cmp DWORD PTR [_g_ctx + CTX_has_earth_badge], 0
    je L_sav_b_ok
    lea eax, [L_str_save_b1]
L_sav_b_ok:
    push eax
    push OFFSET L_str_save_b
    push 128
    lea ecx, [ebp - 192]
    push ecx
    call _snprintf
    add esp, 16

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 192]
    push ecx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 28
    push 576
    push 211
    push 112
    push ebx
    call _draw_text_rect
    add esp, 36

    # Line 4: Tempo Total
    lea eax, [ebp - 64]
    push eax
    push OFFSET L_str_save_t
    push 128
    lea ecx, [ebp - 192]
    push ecx
    call _snprintf
    add esp, 16

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 192]
    push ecx
    push 0x0050DCFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 28
    push 576
    push 245
    push 112
    push ebx
    call _draw_text_rect
    add esp, 36

    # Line 5: Equipe | Saldo
    push DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS]
    push DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    push OFFSET L_str_save_q
    push 128
    lea ecx, [ebp - 192]
    push ecx
    call _snprintf
    add esp, 20

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 192]
    push ecx
    push 0x00FADCB4
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 28
    push 576
    push 279
    push 112
    push ebx
    call _draw_text_rect
    add esp, 36

    # Confirmation box: (110, 323, 580, 54)
    mov eax, DWORD PTR [_g_ctx + CTX_save_success_flag]
    cmp eax, 0
    jg L_sav_box_ok
    jl L_sav_box_err
    mov eax, 0x00442E20             # ask fill
    mov ecx, 0x009B7D64             # ask border
    mov edx, 0x00F0DCC8             # ask text
    lea esi, [L_str_save_msg_ask]
    jmp L_sav_box_draw
L_sav_box_ok:
    mov eax, 0x0032551E
    mov ecx, 0x0078F050
    mov edx, 0x00FFFFFF
    lea esi, [L_str_save_msg_ok]
    jmp L_sav_box_draw
L_sav_box_err:
    mov eax, 0x00202069
    mov ecx, 0x00505AF0
    mov edx, 0x00FFFFFF
    lea esi, [L_str_save_msg_err]
L_sav_box_draw:
    push esi
    push edx
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push ecx
    push eax
    push 8
    push 54
    push 580
    push 323
    push 110
    push ebx
    call _draw_ui_btn
    add esp, 48

    # Buttons: bx1=120, bx2=485, by1=451, bw1=195, bh1=44
    xor ecx, ecx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 120
    jl L_sav_h1_no
    cmp eax, 315
    jg L_sav_h1_no
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 451
    jl L_sav_h1_no
    cmp eax, 495
    jg L_sav_h1_no
    mov ecx, 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_sav_h1_no
    mov DWORD PTR [_g_ctx + CTX_save_cursor], 0
L_sav_h1_no:
    mov DWORD PTR [ebp - 4], ecx    # h1

    xor ecx, ecx
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 485
    jl L_sav_h2_no
    cmp eax, 680
    jg L_sav_h2_no
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 451
    jl L_sav_h2_no
    cmp eax, 495
    jg L_sav_h2_no
    mov ecx, 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_sav_h2_no
    mov DWORD PTR [_g_ctx + CTX_save_cursor], 1
L_sav_h2_no:
    mov DWORD PTR [ebp - 8], ecx    # h2

    # Button 1: SALVAR
    cmp DWORD PTR [_g_ctx + CTX_save_cursor], 0
    je L_sav_b1_f
    mov eax, 0x003C871E
    mov ecx, 0x00FFFFFF
    mov DWORD PTR [ebp - 12], 2
    lea edx, [L_str_save_btn1_n]
    jmp L_sav_b1_d
L_sav_b1_f:
    mov eax, 0x0055AF2D
    mov ecx, 0x0050E6FF
    mov DWORD PTR [ebp - 12], 3
    lea edx, [L_str_save_btn1_f]
L_sav_b1_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push DWORD PTR [ebp - 12]
    push ecx
    push eax
    push 8
    push 44
    push 195
    push 451
    push 120
    push ebx
    call _draw_ui_btn
    add esp, 48

    # Button 2: VOLTAR
    cmp DWORD PTR [_g_ctx + CTX_save_cursor], 1
    je L_sav_b2_f
    mov eax, 0x00232887
    mov ecx, 0x00FFFFFF
    mov DWORD PTR [ebp - 12], 2
    lea edx, [L_str_save_btn2_n]
    jmp L_sav_b2_d
L_sav_b2_f:
    mov eax, 0x002D37B4
    mov ecx, 0x0050E6FF
    mov DWORD PTR [ebp - 12], 3
    lea edx, [L_str_save_btn2_f]
L_sav_b2_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push DWORD PTR [ebp - 12]
    push ecx
    push eax
    push 8
    push 44
    push 195
    push 451
    push 485
    push ebx
    call _draw_ui_btn
    add esp, 48

    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rom_done
    cmp DWORD PTR [ebp - 4], 0
    jne L_sav_clk1
    cmp DWORD PTR [ebp - 8], 0
    jne L_sav_clk2
    jmp L_rom_done
L_sav_clk1:
    mov DWORD PTR [_g_ctx + CTX_save_cursor], 0
    push 0
    call _execute_save_menu_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done
L_sav_clk2:
    mov DWORD PTR [_g_ctx + CTX_save_cursor], 1
    push 1
    call _execute_save_menu_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done

# ------------------------------------------------------------------------------
# Overlay 8: OVW_SUB_PROFILE_MENU
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_profile_menu] SUB-BLOCO [Menu Overlay 8]: Cartao de Perfil do Treinador (tempo de jogo, insignias, capturas)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_profile_menu:
    # Panel: px=80, py=40, pw=640, ph=520
    push 3
    push 0x0028A5F0
    push 0x002C1C14
    push 14
    push 520
    push 640
    push 40
    push 80
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_prof_title
    push 0x004BE1FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 34
    push 640
    push 54
    push 80
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_prof_sub
    push 0x00F0D2B4
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 20
    push 640
    push 88
    push 80
    push ebx
    call _draw_text_rect
    add esp, 36

    # Top panel: tBoxX=105, tBoxY=112, tBoxW=590, tBoxH=145
    push 2
    push 0x00A0785A
    push 0x003E281C
    push 10
    push 145
    push 590
    push 112
    push 105
    push ebx
    call _draw_round_box
    add esp, 36

    push 64
    lea ecx, [ebp - 64]
    push ecx
    call _format_play_time
    add esp, 8

    lea eax, [L_str_BRUNO]
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_FEMALE
    jne L_prof_n_ok
    lea eax, [L_str_BIANCA]
L_prof_n_ok:
    push eax
    push OFFSET L_str_prof_name
    push 64
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 16

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 128]
    push ecx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 24
    push 220
    push 128
    push 125
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push OFFSET L_str_prof_id
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 24
    push 220
    push 160
    push 125
    push ebx
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS]
    push OFFSET L_str_prof_cred
    push 64
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 16

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 128]
    push ecx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 24
    push 250
    push 128
    push 345
    push ebx
    call _draw_text_rect
    add esp, 36

    push MAX_TEAM
    push DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    push OFFSET L_str_prof_team
    push 64
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 20

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 128]
    push ecx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 24
    push 250
    push 160
    push 345
    push ebx
    call _draw_text_rect
    add esp, 36

    # Trainer portrait inside top panel
    xor eax, eax
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_FEMALE
    sete al
    mov esi, eax
    mov eax, DWORD PTR [_g_ctx + CTX_portrait_gender + esi * 4]
    test eax, eax
    jz L_prof_time_txt
    mov DWORD PTR [ebp - 4], eax    # hbm
    mov ecx, DWORD PTR [_g_ctx + CTX_portrait_h + esi * 4]
    mov eax, 70
    test ecx, ecx
    jle L_prof_pw_ok
    imul eax, DWORD PTR [_g_ctx + CTX_portrait_w + esi * 4], 120
    cdq
    idiv ecx
L_prof_pw_ok:
    mov edi, eax                    # port_w
    mov ecx, 671                    # tBoxX(105)+tBoxW(590)-24 = 671
    sub ecx, edi                    # port_x
    mov DWORD PTR [ebp - 8], ecx
    # contact shadow
    mov eax, edi
    sar eax, 1
    lea edx, [ecx + eax]            # port_x + port_w/2
    sub eax, 4                      # port_w/2 - 4
    push 80
    push 6
    push eax
    push 242                        # port_y(124) + 120 - 2 = 242
    push edx
    push ebx
    call _draw_contact_shadow
    add esp, 24

    push DWORD PTR [_g_ctx + CTX_portrait_h + esi * 4]
    push DWORD PTR [_g_ctx + CTX_portrait_w + esi * 4]
    push DWORD PTR [ebp - 4]
    push 120
    push edi
    push 124
    push DWORD PTR [ebp - 8]
    push ebx
    call _draw_alpha_bitmap
    add esp, 32

L_prof_time_txt:
    lea eax, [ebp - 64]
    push eax
    push OFFSET L_str_prof_time
    push 128
    lea ecx, [ebp - 256]
    push ecx
    call _snprintf
    add esp, 16

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    lea ecx, [ebp - 256]
    push ecx
    push 0x003CDCFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 26
    push 440
    push 196
    push 125
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push OFFSET L_str_prof_tnote
    push 0x00EBD2B4
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 20
    push 460
    push 224
    push 125
    push ebx
    call _draw_text_rect
    add esp, 36

    # Bottom panel (Badges): bBoxX=105, bBoxY=273, bBoxW=590, bBoxH=195
    push 2
    push 0x0028A0E0
    push 0x0038241A
    push 10
    push 195
    push 590
    push 273
    push 105
    push ebx
    call _draw_round_box
    add esp, 36

    xor eax, eax
    cmp DWORD PTR [_g_ctx + CTX_has_earth_badge], 0
    setne al
    push eax
    push OFFSET L_str_prof_bhdr
    push 64
    lea ecx, [ebp - 128]
    push ecx
    call _snprintf
    add esp, 16

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    lea ecx, [ebp - 128]
    push ecx
    push 0x004BE1FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 28
    push 590
    push 283
    push 105
    push ebx
    call _draw_text_rect
    add esp, 36

    # Earth badge box: (125, 319, 550, 56)
    cmp DWORD PTR [_g_ctx + CTX_has_earth_badge], 0
    jne L_prof_g1_yes
    mov eax, 0x00362A23
    mov ecx, 0x00735F50
    mov DWORD PTR [ebp - 4], 0x00B4AAA0
    mov DWORD PTR [ebp - 8], 0x00A5968C
    lea esi, [L_str_prof_g1_n]
    lea edi, [L_str_prof_g1_sn]
    jmp L_prof_g1_draw
L_prof_g1_yes:
    mov eax, 0x0012323C
    mov ecx, 0x0000D7FF
    mov DWORD PTR [ebp - 4], 0x004BE1FF
    mov DWORD PTR [ebp - 8], 0x00C8F0E6
    lea esi, [L_str_prof_g1_y]
    lea edi, [L_str_prof_g1_sy]
L_prof_g1_draw:
    push 2
    push ecx
    push eax
    push 8
    push 56
    push 550
    push 319
    push 125
    push ebx
    call _draw_round_box
    add esp, 36

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push esi
    push DWORD PTR [ebp - 4]
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 24
    push 520
    push 325
    push 141
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    push edi
    push DWORD PTR [ebp - 8]
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 20
    push 520
    push 349
    push 141
    push ebx
    call _draw_text_rect
    add esp, 36

    # Future badges grid (7 items)
    xor edi, edi
L_prof_fb_loop:
    cmp edi, 7
    jge L_prof_back
    mov eax, edi
    and eax, 3
    imul eax, eax, 145
    add eax, 125                    # fbx
    mov ecx, edi
    shr ecx, 2
    imul ecx, ecx, 34
    add ecx, 385                    # fby = 273 + 112 + row*34

    push DWORD PTR [L_future_badges + edi * 4]
    push 0x0087786E
    push DWORD PTR [_g_ctx + CTX_font_tiny_pixel]
    push 1
    push 0x0055463C
    push 0x0030241E
    push 4
    push 26
    push 135
    push ecx
    push eax
    push ebx
    call _draw_ui_btn
    add esp, 48

    inc edi
    jmp L_prof_fb_loop

L_prof_back:
    # Back button: (280, 510, 240, 40)
    xor esi, esi
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_prof_bk_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 280
    jl L_prof_bk_nohov
    cmp eax, 520
    jg L_prof_bk_nohov
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 510
    jl L_prof_bk_nohov
    cmp eax, 550
    jg L_prof_bk_nohov
    mov esi, 1
L_prof_bk_nohov:
    test esi, esi
    jnz L_prof_bk_f
    mov eax, 0x00232891
    mov ecx, 0x00FFFFFF
    mov DWORD PTR [ebp - 4], 2
    lea edx, [L_str_prof_back_n]
    jmp L_prof_bk_d
L_prof_bk_f:
    mov eax, 0x00323CC3
    mov ecx, 0x0050E6FF
    mov DWORD PTR [ebp - 4], 3
    lea edx, [L_str_prof_back_f]
L_prof_bk_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push DWORD PTR [ebp - 4]
    push ecx
    push eax
    push 8
    push 40
    push 240
    push 510
    push 280
    push ebx
    call _draw_ui_btn
    add esp, 48

    test esi, esi
    jz L_rom_done
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rom_done
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done

# ------------------------------------------------------------------------------
# Overlay 9: OVW_SUB_EXIT_CONFIRM
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rom_exit_confirm] SUB-BLOCO [Menu Overlay 9]: Modal de Confirmacao de Saida
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rom_exit_confirm:
    # Panel: ex=130, ey=145, ew=540, eh=290
    push 3
    push 0x0028A5F0
    push 0x002C1C14
    push 14
    push 290
    push 540
    push 145
    push 130
    push ebx
    call _draw_round_box
    add esp, 36

    lea eax, [L_str_exit_t2]
    lea edx, [L_str_exit_s2]
    cmp DWORD PTR [_g_ctx + CTX_exit_target_mode], 1
    jne L_ec_txt_ok
    lea eax, [L_str_exit_t1]
    lea edx, [L_str_exit_s1]
L_ec_txt_ok:
    mov DWORD PTR [ebp - 4], edx    # sub_text

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push eax
    push 0x004BE1FF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 34
    push 540
    push 163
    push 130
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET L_str_exit_q1
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 32
    push 500
    push 209
    push 150
    push ebx
    call _draw_text_rect
    add esp, 36

    push DT_WORDBREAK | DT_CENTER
    push DWORD PTR [ebp - 4]
    push 0x00F0D7BE
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 42
    push 500
    push 243
    push 150
    push ebx
    call _draw_text_rect
    add esp, 36

    # 3 buttons at by_btns = 335, bh = 46
    # b1: x=148, w=160; b2: x=318, w=180; b3: x=508, w=135
    mov DWORD PTR [ebp - 8], 0      # h1
    mov DWORD PTR [ebp - 12], 0     # h2
    mov DWORD PTR [ebp - 16], 0     # h3

    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 335
    jl L_ec_draw_btns
    cmp eax, 381
    jg L_ec_draw_btns
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 148
    jl L_ec_draw_btns
    cmp eax, 308
    jle L_ec_hov1
    cmp eax, 318
    jl L_ec_draw_btns
    cmp eax, 498
    jle L_ec_hov2
    cmp eax, 508
    jl L_ec_draw_btns
    cmp eax, 643
    jg L_ec_draw_btns
    mov DWORD PTR [ebp - 16], 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_ec_draw_btns
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], 2
    jmp L_ec_draw_btns
L_ec_hov1:
    mov DWORD PTR [ebp - 8], 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_ec_draw_btns
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], 0
    jmp L_ec_draw_btns
L_ec_hov2:
    mov DWORD PTR [ebp - 12], 1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_ec_draw_btns
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], 1

L_ec_draw_btns:
    # Btn 1: SALVAR E SAIR
    cmp DWORD PTR [_g_ctx + CTX_exit_cursor], 0
    je L_ec_b1_f
    mov eax, 0x003C871E
    mov ecx, 0x00FFFFFF
    mov DWORD PTR [ebp - 20], 2
    lea edx, [L_str_exit_b1_n]
    jmp L_ec_b1_d
L_ec_b1_f:
    mov eax, 0x0055AF2D
    mov ecx, 0x0050E6FF
    mov DWORD PTR [ebp - 20], 3
    lea edx, [L_str_exit_b1_f]
L_ec_b1_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push DWORD PTR [ebp - 20]
    push ecx
    push eax
    push 8
    push 46
    push 160
    push 335
    push 148
    push ebx
    call _draw_ui_btn
    add esp, 48

    # Btn 2: SAIR S/ SALVAR
    cmp DWORD PTR [_g_ctx + CTX_exit_cursor], 1
    je L_ec_b2_f
    mov eax, 0x00232696
    mov ecx, 0x00FFFFFF
    mov DWORD PTR [ebp - 20], 2
    lea edx, [L_str_exit_b2_n]
    jmp L_ec_b2_d
L_ec_b2_f:
    mov eax, 0x002D32C8
    mov ecx, 0x0050E6FF
    mov DWORD PTR [ebp - 20], 3
    lea edx, [L_str_exit_b2_f]
L_ec_b2_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push DWORD PTR [ebp - 20]
    push ecx
    push eax
    push 8
    push 46
    push 180
    push 335
    push 318
    push ebx
    call _draw_ui_btn
    add esp, 48

    # Btn 3: CANCELAR [B]
    cmp DWORD PTR [_g_ctx + CTX_exit_cursor], 2
    je L_ec_b3_f
    mov eax, 0x0069442D
    mov ecx, 0x00FFFFFF
    mov DWORD PTR [ebp - 20], 2
    lea edx, [L_str_exit_b3_n]
    jmp L_ec_b3_d
L_ec_b3_f:
    mov eax, 0x008C5F41
    mov ecx, 0x0050E6FF
    mov DWORD PTR [ebp - 20], 3
    lea edx, [L_str_exit_b3_f]
L_ec_b3_d:
    push edx
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push DWORD PTR [ebp - 20]
    push ecx
    push eax
    push 8
    push 46
    push 135
    push 335
    push 508
    push ebx
    call _draw_ui_btn
    add esp, 48

    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rom_done
    cmp DWORD PTR [ebp - 8], 0
    jne L_ec_clk0
    cmp DWORD PTR [ebp - 12], 0
    jne L_ec_clk1
    cmp DWORD PTR [ebp - 16], 0
    jne L_ec_clk2
    jmp L_rom_done
L_ec_clk0:
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], 0
    push 0
    call _execute_exit_confirm_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done
L_ec_clk1:
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], 1
    push 1
    call _execute_exit_confirm_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rom_done
L_ec_clk2:
    mov DWORD PTR [_g_ctx + CTX_exit_cursor], 2
    push 2
    call _execute_exit_confirm_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rom_done:
    pop edi
    pop esi
    pop ebx
    mov esp, ebp
    pop ebp
    ret
