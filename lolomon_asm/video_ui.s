# ==================== INDICE DE BLOCOS: video_ui.s ====================
# Modulo: Motor Grafico GDI/GDI+, Carregamento de PNGs, Efeitos Elementais, Captura e Telas de UI
# Navegacao rapida: cada intervalo abaixo aponta o bloco responsavel no codigo.
# ------------------------------------------------------------------------------
#  Linhas   696 a   900 | _load_png_to_hbitmap: Carregador de imagens PNG/JPG usando GDI+ Flat API (converte arquivo em HBITMAP Win32 com alpha)
#  Linhas   902 a   956 | _load_effect_anim: Carrega sequencia de frames PNG de um efeito de golpe (fogo, agua, planta, eletrico, fisico)
#  Linhas   958 a   991 | _free_effect_anim: Libera da memoria os HBITMAPs de todos os frames de uma animacao de efeito
#  Linhas   993 a  1033 | _draw_fill_rect: Helper GDI: desenha retangulo preenchido com cor solida
#  Linhas  1035 a  1106 | _draw_round_box: Helper GDI: desenha caixa com bordas arredondadas, preenchimento e contorno
#  Linhas  1108 a  1161 | _draw_text_rect: Helper GDI: renderiza texto alinhado com fonte, cor e retangulo delimitador
#  Linhas  1163 a  1201 | _draw_ui_btn: Helper GDI: desenha botao interativo estilizado com estado de selecao/foco
#  Linhas  1203 a  1305 | _draw_alpha_bitmap_rect: Desenha HBITMAP com transparencia alfa (AlphaBlend) em retangulo arbitrario
#  Linhas  1307 a  1334 | _draw_alpha_bitmap: Desenha HBITMAP com transparencia alfa (opacidade 100%)
#  Linhas  1336 a  1453 | _draw_alpha_bitmap_with_opacity: Desenha HBITMAP com canal alfa multiplicado por fator de opacidade (fade/dissolve)
#  Linhas  1455 a  1611 | _draw_contact_shadow: Desenha sombra eliptica semitransparente sob os sprites em batalha
#  Linhas  1613 a  1713 | _reload_battle_sprites: Recarrega sprites front/back dos Lolomons ativos na arena de combate
#  Linhas  1715 a  2210 | _render_shutter_transition: Renderiza animacao de transicao de tela (cortina/shutter) ao entrar em batalha ou trocar mapa
#  Linhas  2212 a  3450 | _draw_status_hud: Renderiza painel HUD de status em batalha (nome, nivel, barra de HP colorida e barra de XP)
#  Linhas  3452 a  3800 | _render_attack_effect: Renderizador de efeitos visuais dos golpes em batalha (Churrascada, Fogo/Brasa, Agua, Planta, Eletrico, Fisico)
#    -> Linhas  3521 a  3557 | L_rae_dispatch: SUB-BLOCO [Combate -> Golpe de Fogo Especial]: Despacho do golpe Churrascada (lanca-chamas animado)
#    -> Linhas  3559 a  3567 | L_rae_is_fire: SUB-BLOCO [Combate -> Golpe de Fogo]: Renderizacao de efeitos de Fogo e Brasa (FX_FIRE / FX_BRASA)
#    -> Linhas  3569 a  3573 | L_rae_water: SUB-BLOCO [Combate -> Golpe de Agua]: Seleciona sprites animados do efeito FX_WATER
#    -> Linhas  3575 a  3579 | L_rae_grass: SUB-BLOCO [Combate -> Golpe de Planta]: Seleciona sprites animados do efeito FX_GRASS
#    -> Linhas  3581 a  3585 | L_rae_elec: SUB-BLOCO [Combate -> Golpe Eletrico]: Seleciona sprites animados do efeito FX_ELECTRIC
#    -> Linhas  3587 a  3800 | L_rae_phys: SUB-BLOCO [Combate -> Golpe Fisico]: Seleciona sprites animados do efeito FX_PHYSICAL
#  Linhas  3802 a  5304 | _render_capture_effect: Renderizador completo das 9 fases visuais de captura com Pokebola (usa coprocessador x87)
#    -> Linhas  3872 a  3992 | L_rce_throw: SUB-BLOCO [Captura Fase 1]: Arremesso parabolico da Pokebola (calculo em ponto flutuante x87)
#    -> Linhas  3994 a  4162 | L_rce_beam_ext: SUB-BLOCO [Captura Fase 2]: Abertura da Pokebola e expansao do feixe de luz
#    -> Linhas  4164 a  4515 | L_rce_dissolve: SUB-BLOCO [Captura Fase 3]: Dissolucao da silhueta do Lolomon sendo absorvido
#    -> Linhas  4517 a  4665 | L_rce_retract: SUB-BLOCO [Captura Fase 4]: Retracao do feixe para dentro da Pokebola
#    -> Linhas  4667 a  4708 | L_rce_close: SUB-BLOCO [Captura Fase 5]: Fechamento da Pokebola e queda no chao
#    -> Linhas  4710 a  4788 | L_rce_wobble: SUB-BLOCO [Captura Fase 6]: Balanco de suspense da Pokebola (3 oscilacoes)
#    -> Linhas  4790 a  4864 | L_rce_success: SUB-BLOCO [Captura Fase 7]: Estrelas douradas e brilho de captura concluida com sucesso
#    -> Linhas  4866 a  5015 | L_rce_fail_beam: SUB-BLOCO [Captura Fase 8]: Feixe vermelho indicando escape do Lolomon
#    -> Linhas  5017 a  5304 | L_rce_fail_shatter: SUB-BLOCO [Captura Fase 9]: Estilhacos da Pokebola quebrada quando falha a captura
#  Linhas  5306 a  7185 | _render_scene: Renderizador principal da cena de combate (cenario, sprites, HUDs, efeitos, captura e menus de luta)
#  Linhas  7187 a  7404 | _render_title_screen: Renderiza a tela de titulo / capa principal do jogo com botoes Continuar e Novo Jogo
#  Linhas  7406 a  7866 | _render_character_select: Renderiza a tela de selecao de personagem jogavel (treinador/treinadora)
#  Linhas  7868 a  8635 | _render_starter_select: Renderiza a tela de escolha do Lolomon inicial no Laboratorio
#  Linhas  8637 a  9570 | _init_common_window_and_assets: Inicializa GDI+, fontes, buffers de Double Buffering e carrega todos os ~279 sprites/fundos
#  Linhas  9572 a  9733 | _cleanup_window_and_assets: Libera todos os HBITMAPs, fontes, DCs e encerra GDI+ ao fechar o jogo
# ==================== FIM DO INDICE ====================

# ==============================================================================
# video_ui.s — Phase 4: GDI+ PNG Loader, GDI Primitives, Battle UI & Screens
# Pure 32-bit IA-32 GNU Assembler (.intel_syntax noprefix), mingw32 ABI
# ==============================================================================
.intel_syntax noprefix
.include "lolomon_defs.inc"

# ------------------------------------------------------------------------------
# External Symbols — CRT
# ------------------------------------------------------------------------------
.extern _memset
.extern _memcpy
.extern _strncpy
.extern _strlen
.extern _snprintf
.extern _printf
.extern _rand

# ------------------------------------------------------------------------------
# External Symbols — Win32 API (stdcall)
# ------------------------------------------------------------------------------
.extern _MultiByteToWideChar@24
.extern _GetModuleHandleA@4
.extern _LoadCursorA@8
.extern _LoadIconA@8
.extern _RegisterClassA@4
.extern _AdjustWindowRect@12
.extern _CreateWindowExA@48
.extern _GetDC@4
.extern _ReleaseDC@8
.extern _CreateCompatibleDC@4
.extern _DeleteDC@4
.extern _CreateDIBSection@24
.extern _SelectObject@8
.extern _DeleteObject@4
.extern _GetStockObject@4
.extern _CreateSolidBrush@4
.extern _CreatePen@12
.extern _CreateFontA@56
.extern _FillRect@12
.extern _RoundRect@28
.extern _Ellipse@20
.extern _Polygon@12
.extern _MoveToEx@16
.extern _LineTo@12
.extern _SetBkMode@8
.extern _SetTextColor@8
.extern _DrawTextA@20
.extern _TextOutA@20
.extern _GetTextExtentPoint32A@16
.extern _StretchBlt@44
.extern _SetStretchBltMode@8
.extern _AlphaBlend@44
.extern _AddFontResourceExA@12
.extern _RemoveFontResourceExA@12

# ------------------------------------------------------------------------------
# External Symbols — GDI+ Flat API (gdiplus.dll, stdcall)
# ------------------------------------------------------------------------------
.extern _GdiplusStartup@12               # inicializa a biblioteca 
.extern _GdiplusShutdown@4
.extern _GdipCreateBitmapFromFile@8      #carrega imagens do jogo 
.extern _GdipGetImageWidth@8 
.extern _GdipGetImageHeight@8   #quantidade de bytes passados pela pilha
.extern _GdipBitmapLockBits@20
.extern _GdipBitmapUnlockBits@8         # obter as dimensoes das imagens e acessar seus pixels 
.extern _GdipDisposeImage@4             # funcoes seguem a convencao de stdcall 

# ------------------------------------------------------------------------------
# External Symbols — Game Modules
# ------------------------------------------------------------------------------
.extern _g_ctx
.extern _g_hwnd
.extern _WndProc@16
.extern _get_exe_rel_path
.extern _audio_engine_init
.extern _audio_engine_shutdown
.extern _play_sfx
.extern _get_type_name
.extern _get_type_color
.extern _is_fainted
.extern _is_move_unlocked
.extern _can_use_move
.extern _create_creature_by_id
.extern _advance_message
.extern _execute_battle_menu_action
.extern _execute_battle_move_action
.extern _execute_battle_bag_action
.extern _switch_player_active_pokemon
.extern _execute_title_screen_action
.extern _execute_character_select_action
.extern _execute_starter_select_action

# ==============================================================================
# BSS Data (GDI+ token & resolved font path)
# ==============================================================================
.section .bss
.p2align 2
g_gdip_token:
    .space 4
g_font_rel_path:
    .space 264

# ==============================================================================
# Read-Only Data
# ==============================================================================
.section .rdata,"dr"
.p2align 2
# Float constants
L_f_0:          .float 0.0
L_f_0001:       .float 0.001
L_f_005:        .float 0.05
L_f_007:        .float 0.07
L_f_008:        .float 0.08
L_f_0085:       .float 0.085
L_f_012:        .float 0.12
L_f_015:        .float 0.15
L_f_016:        .float 0.16
L_f_020:        .float 0.20
L_f_022:        .float 0.22
L_f_025:        .float 0.25
L_f_028:        .float 0.28
L_f_035:        .float 0.35
L_f_040:        .float 0.40
L_f_050:        .float 0.50
L_f_052:        .float 0.52
L_f_055:        .float 0.55
L_f_058:        .float 0.58
L_f_060:        .float 0.60
L_f_070:        .float 0.70
L_f_0785398:    .float 0.785398
L_f_080:        .float 0.80
L_f_085:        .float 0.85
L_f_088:        .float 0.88
L_f_090:        .float 0.90
L_f_096:        .float 0.96
L_f_0999:       .float 0.999
L_f_1:          .float 1.0
L_f_135:        .float 1.35
L_f_140:        .float 1.40
L_f_145:        .float 1.45
L_f_150:        .float 1.50
L_f_160:        .float 1.60
L_f_165:        .float 1.65
L_f_170:        .float 1.70
L_f_2:          .float 2.0
L_f_314159265:  .float 3.14159265
L_f_45:         .float 4.5
L_f_6:          .float 6.0
L_f_628:        .float 6.28
L_f_9:          .float 9.0
L_f_18:         .float 18.0
L_f_22:         .float 22.0
L_f_24:         .float 24.0
L_f_34:         .float 34.0
L_f_46:         .float 46.0
L_f_60:         .float 60.0
L_f_85:         .float 85.0
L_f_92:         .float 92.0
L_f_100:        .float 100.0
L_f_150f:       .float 150.0
L_f_255:        .float 255.0
L_f_800:        .float 800.0
L_f_deg2rad:    .float 0.01745329

# Strings
L_str_hp:           .asciz "HP"
L_str_L:            .asciz "L"
L_str_M:            .asciz "M"
L_str_F:            .asciz "F"
L_str_gt:           .asciz ">"
L_fmt_d:            .asciz "%d"
L_fmt_hp_pair:      .asciz "%d/ %d"
L_fmt_fx_path:      .asciz "assets/effects/%s_%d.png"
L_fmt_back_sprite:  .asciz "assets/sprites/back_%d.png"
L_fmt_front_sprite: .asciz "assets/sprites/front_%d.png"
L_fmt_icon_sprite:  .asciz "assets/sprites/icon_%d.png"
L_fmt_player_upd:   .asciz "assets/sprites/sprites atualizados/%s"
L_fmt_portrait:     .asciz "assets/sprites/portrait_%s.png"
L_fmt_capture_fx:   .asciz "assets/effects/capture_%d.png"
L_fmt_grass_patch:  .asciz "assets/sprites/bosque/tall_grass_patch%d_%d.png"
L_fmt_grass_fg:     .asciz "assets/sprites/bosque/tall_grass_fg_%d.png"
L_fmt_grass_step:   .asciz "assets/sprites/bosque/tall_grass_stepped_%d.png"
L_fmt_grass_rustle: .asciz "assets/sprites/bosque/grass_rustle_%d.png"
L_fmt_wind_leaf:    .asciz "assets/sprites/bosque/wind_leaf_%d.png"
L_fmt_b_lake1:      .asciz "assets/sprites/bosque/water_lake1_%d.png"
L_fmt_b_lake2:      .asciz "assets/sprites/bosque/water_lake2_%d.png"
L_fmt_v_lake:       .asciz "assets/sprites/vila/water_lake_%d.png"
L_fmt_v_hdoor:      .asciz "assets/sprites/vila/house_door_%d.png"
L_fmt_v_ldoor:      .asciz "assets/sprites/vila/lab_door_%d.png"
L_fmt_c_sdoor:      .asciz "assets/sprites/cidade/store_door_%d.png"
L_fmt_c_cdoor:      .asciz "assets/sprites/cidade/center_door_%d.png"
L_fmt_c_fountain:   .asciz "assets/sprites/cidade/fountain_%d.png"

# Background paths
L_bg_field:         .asciz "assets/backgrounds/field.png"
L_bg_lake:          .asciz "assets/backgrounds/lake.jpg"
L_bg_forest:        .asciz "assets/backgrounds/forest.jpg"
L_bg_mountain:      .asciz "assets/backgrounds/mountain.jpg"
L_bg_cave:          .asciz "assets/backgrounds/cave.jpg"
L_bg_gym:           .asciz "assets/backgrounds/gym.jpg"

# Window & Font strings
L_win_class:        .asciz "PokemonFireRedBattleWindow"
L_win_title:        .asciz "Lolomon - Aventura & Sistema de Batalha (AOC)"
L_err_win:          .asciz "Erro ao criar janela Win32.\n"
L_font_file:        .asciz "assets/fonts/pokemon_pixel.ttf"
L_font_press_start: .asciz "Press Start 2P"
L_font_segoe:       .asciz "Segoe UI"
L_ui_bar_path:      .asciz "assets/ui_bottom_bar.png"

# Battle Scene strings
L_cap_title_def:    .asciz "CAPSULA DE CAPTURA"
L_cap_title_ok:     .asciz "CAPTURADO!"
L_cap_title_fail1:  .asciz "ALERTA DE FALHA!"
L_cap_title_fail2:  .asciz "FEIXE ESTILHACADO!"
L_cap_sub_dots:     .asciz "..."
L_cap_sub_throw:    .asciz "Lancando capsula\nno centro da arena..."
L_cap_sub_ext:      .asciz "Disparando feixe de energia\nazul sobre o alvo!"
L_cap_sub_diss:     .asciz "Feixe azul cobre o Lolomon!\nDesfazendo materia..."
L_cap_sub_ret:      .asciz "Puxando energia do feixe\nde volta para a capsula!"
L_cap_sub_close:    .asciz "Capsula selada!\nIniciando confinamento..."
L_cap_sub_wob0:     .asciz "Sincronizando capsula\nVerificando integridade."
L_cap_sub_wob1:     .asciz "Sincronizando capsula\nVerificando integridade.."
L_cap_sub_wob2:     .asciz "Sincronizando capsula\nVerificando integridade..."
L_cap_sub_wob3:     .asciz "Sincronizando capsula\nVerificando integridade...."
L_cap_sub_ok:       .asciz "Dispositivo travado!\nLolomon contido com sucesso!"
L_cap_sub_fail1:    .asciz "Feixe e cristal vermelhos!\nSobrecarga critica iminente!"
L_cap_sub_fail2:    .asciz "O feixe quebrou em pedacos!\nO Lolomon se libertou!"

L_fmt_um_s:         .asciz "Um %s"
L_str_wild_app:     .asciz "selvagem apareceu!"
L_str_trn_app:      .asciz "do treinador surgiu!"
L_str_press_a:      .asciz "[ Pressione A / Z / ESPACO ]"
L_fmt_oque_s:       .asciz "O que %s"
L_str_vai_fazer:    .asciz "vai fazer?"
L_str_locked_lv7:   .asciz "[BLOQUEADO-LV 7]"
L_str_pp_inf:       .asciz "PP INFINITO"
L_fmt_pp:           .asciz "PP %d/%d"
L_str_info_pp_inf:  .asciz "PP: INF"
L_fmt_info_pp:      .asciz "PP: %d/%d"
L_fmt_poder:        .asciz "PODER: %d"
L_str_status_agi:   .asciz "STATUS / AGI"
L_str_voltar_foc:   .asciz "> VOLTAR [B] <"
L_str_voltar:       .asciz "VOLTAR [B]"
L_fmt_xd:           .asciz "x%d"
L_fmt_price_bal:    .asciz "Preco: %d Cr. | Saldo: %d Cr."
L_fmt_lv:           .asciz "Lv.%d"
L_fmt_hp_team:      .asciz "HP: %d/%d"
L_str_em_campo:     .asciz "[EM CAMPO]"
L_str_desmaiado:    .asciz "[DESMAIADO]"
L_str_equipe_hdr:   .asciz "EQUIPE DE COMBATE"
L_str_equipe_desc:  .asciz "Selecione uma criatura saudavel para trocar em combate (o oponente tera direito a 1 acao na troca)."
L_str_bo_cap_sub:   .asciz "Lolomon capturado\ncom sucesso!"
L_str_bo_fuga:      .asciz "FUGA!"
L_str_bo_fuga_sub:  .asciz "Voce escapou\nem seguranca!"
L_str_bo_vit:       .asciz "VITORIA!"
L_str_bo_vit_sub:   .asciz "O oponente\nfoi derrotado!"
L_str_bo_der:       .asciz "DERROTA!"
L_str_bo_der_sub:   .asciz "Seus Lolomons desmaiaram,\nvoltando para o quarto!"

# Character Select strings
L_cs_title:         .asciz "ESCOLHA SEU PROTAGONISTA"
L_cs_sub:           .asciz "Selecione o estudante da UNIFESP que ira viver esta jornada no mundo de Lolomon (AOC):"
L_cs_name_m:        .asciz "BRUNO"
L_cs_name_f:        .asciz "BIANCA"
L_cs_title_m:       .asciz "Estudante Masculino (UNIFESP)"
L_cs_title_f:       .asciz "Estudante Feminina (UNIFESP)"
L_cs_desc_m:        .asciz "Focado, estrategista e destemido.\nPronto para explorar a Vila, cruzar o Bosque e vencer o Ginasio!"
L_cs_desc_f:        .asciz "Curiosa, dedicada e cheia de energia.\nApaixonada pela natureza e pronta para pesquisar e vencer batalhas!"
L_cs_fmt_foc:       .asciz "> ESCOLHER %s [A] <"
L_cs_fmt_norm:      .asciz "ESCOLHER %s"
L_cs_footer:        .asciz "Navegue com [ESQUERDA / DIREITA] | Pressione [A / ESPACO / ENTER] para escolher | [B / ESC] Voltar"

# Starter Select strings
L_ss_hdr0:          .asciz "CAPSULA #01  //  PLANTA"
L_ss_hdr1:          .asciz "CAPSULA #02  //  FOGO"
L_ss_hdr2:          .asciz "CAPSULA #03  //  AGUA"
L_ss_role0:         .asciz "Tanque Botanico  |  Alta Defesa e HP"
L_ss_role1:         .asciz "Atacante Piroclastico  |  Alto Ataque"
L_ss_role2:         .asciz "Versatil Hidrodinamica  |  Equilibrada"
L_ss_str0:          .asciz "AGUA / TERRA"
L_ss_str1:          .asciz "PLANTA"
L_ss_str2:          .asciz "FOGO / TERRA"
L_ss_wk0:           .asciz "FOGO"
L_ss_wk1:           .asciz "AGUA / TERRA"
L_ss_wk2:           .asciz "PLANTA / ELETR."
L_ss_tip0:          .asciz "Bearso resiste bem golpes e tem grande vantagem contra o Ginasio de Terra!"
L_ss_tip1:          .asciz "Lavitite possui o maior Ataque inicial. Otima forca ofensiva para o Bosque!"
L_ss_tip2:          .asciz "Tubarina equilibra ataque e defesa, vencendo o Ginasio de Terra com folga!"
L_ss_lv5:           .asciz "NIVEL 5"
L_ss_dossier:       .asciz "DOSSIE DO ESPECIME"
L_ss_fmt_tag:       .asciz "#00%d // INICIAL"
L_ss_atq:           .asciz "ATQ"
L_ss_def:           .asciz "DEF"
L_ss_agi:           .asciz "AGI"
L_ss_moves_hdr:     .asciz "GOLPES INICIAIS:"
L_ss_fmt_mstats:    .asciz "P:%d PP:%d"
L_ss_fmt_lv7:       .asciz "Nv.7 desbloqueia: %s (Poder %d)"
L_ss_forte:         .asciz "FORTE:"
L_ss_fraco:         .asciz "FRACO:"
L_ss_prof_hdr:      .asciz "ANALISE DO PROF. CARVALHO:"
L_ss_fmt_btn0_foc:  .asciz "> ESCOLHER %s [A] <"
L_ss_fmt_btn0:      .asciz "ESCOLHER %s [A]"
L_ss_footer:        .asciz "[ESQ/DIR] Alternar  |  [A/ESPACO/ENTER] Confirmar  |  [B/ESC] Voltar a Bancada"

# Asset path tables
L_gen_m:            .asciz "m"
L_gen_f:            .asciz "f"
L_map_0:            .asciz "assets/maps/cenario_vila.png"
L_map_1:            .asciz "assets/maps/cenario_casa.png"
L_map_2:            .asciz "assets/maps/cenario_laboratorio.png"
L_map_3:            .asciz "assets/maps/cenario_bosque.png"
L_map_4:            .asciz "assets/maps/cenario_cidade.png"
L_map_5:            .asciz "assets/maps/cenario_ginasio.png"
L_map_6:            .asciz "assets/maps/cenario_quarto.png"
L_map_7:            .asciz "assets/maps/cenario_caverna.png"
L_map_8:            .asciz "assets/maps/cenario_lolocenter.png"
L_map_9:            .asciz "assets/maps/cenario_lolostore.png"

L_pi_m_d2:          .asciz "frente_tras_m/player_m_down_2.png"
L_pi_m_u0:          .asciz "frente_tras_m/player_m_up_0.png"
L_pi_m_l2:          .asciz "left_m/player_m_left_2.png"
L_pi_m_r2:          .asciz "right_m/player_m_right_2.png"
L_pi_f_d2:          .asciz "frente_tras_fem/player_f_down_2.png"
L_pi_f_u0:          .asciz "frente_tras_fem/player_f_up_0.png"
L_pi_f_l5:          .asciz "left_fem/player_f_left_5.png"
L_pi_f_r5:          .asciz "right_fem/player_f_right_5.png"

L_pw_m_d1:          .asciz "frente_tras_m/player_m_down_1.png"
L_pw_m_d3:          .asciz "frente_tras_m/player_m_down_3.png"
L_pw_m_u1:          .asciz "frente_tras_m/player_m_up_1.png"
L_pw_m_u2:          .asciz "frente_tras_m/player_m_up_2.png"
L_pw_m_l1:          .asciz "left_m/player_m_left_1.png"
L_pw_m_l3:          .asciz "left_m/player_m_left_3.png"
L_pw_m_r1:          .asciz "right_m/player_m_right_1.png"
L_pw_m_r3:          .asciz "right_m/player_m_right_3.png"

L_pw_f_d1:          .asciz "frente_tras_fem/player_f_down_1.png"
L_pw_f_d3:          .asciz "frente_tras_fem/player_f_down_3.png"
L_pw_f_u1:          .asciz "frente_tras_fem/player_f_up_1.png"
L_pw_f_u2:          .asciz "frente_tras_fem/player_f_up_2.png"
L_pw_f_l1:          .asciz "left_fem/player_f_left_1.png"
L_pw_f_l3:          .asciz "left_fem/player_f_left_3.png"
L_pw_f_r1:          .asciz "right_fem/player_f_right_1.png"
L_pw_f_r3:          .asciz "right_fem/player_f_right_3.png"

L_pr_m_ru0:         .asciz "frente_tras_m/player_m_run_up_0.png"
L_pr_m_ru1:         .asciz "frente_tras_m/player_m_run_up_1.png"
L_pr_m_l4:          .asciz "left_m/player_m_left_4.png"
L_pr_m_lpa:         .asciz "left_m/player_m_left_run_pass_a.png"
L_pr_m_l6:          .asciz "left_m/player_m_left_6.png"
L_pr_m_lpb:         .asciz "left_m/player_m_left_run_pass_b.png"
L_pr_m_r4:          .asciz "right_m/player_m_right_4.png"
L_pr_m_rpa:         .asciz "right_m/player_m_right_run_pass_a.png"
L_pr_m_r6:          .asciz "right_m/player_m_right_6.png"
L_pr_m_rpb:         .asciz "right_m/player_m_right_run_pass_b.png"

L_pr_f_ru0:         .asciz "frente_tras_fem/player_f_run_up_0.png"
L_pr_f_ru1:         .asciz "frente_tras_fem/player_f_run_up_1.png"
L_pr_f_l4:          .asciz "left_fem/player_f_left_4.png"
L_pr_f_lpa:         .asciz "left_fem/player_f_left_run_pass_a.png"
L_pr_f_l6:          .asciz "left_fem/player_f_left_6.png"
L_pr_f_lpb:         .asciz "left_fem/player_f_left_run_pass_b.png"
L_pr_f_r4:          .asciz "right_fem/player_f_right_4.png"
L_pr_f_rpa:         .asciz "right_fem/player_f_right_run_pass_a.png"
L_pr_f_r6:          .asciz "right_fem/player_f_right_6.png"
L_pr_f_rpb:         .asciz "right_fem/player_f_right_run_pass_b.png"

L_fxn_fire:         .asciz "fire"
L_fxn_water:        .asciz "water"
L_fxn_grass:        .asciz "grass"
L_fxn_electric:     .asciz "electric"
L_fxn_physical:     .asciz "physical"
L_fxn_brasa:        .asciz "brasa"
L_fxn_brasa_rev:    .asciz "brasa_rev"
L_fxn_churr:        .asciz "churrascada"
L_fxn_churr_rev:    .asciz "churrascada_rev"

L_si_0:  .asciz "assets/sprites/bosque/tree_standard.png"
L_si_1:  .asciz "assets/sprites/bosque/border_trees_overlay.png"
L_si_2:  .asciz "assets/sprites/bosque/rock.png"
L_si_3:  .asciz "assets/sprites/bosque/water_rock.png"
L_si_4:  .asciz "assets/sprites/bosque/log.png"
L_si_5:  .asciz "assets/sprites/bosque/fence.png"
L_si_6:  .asciz "assets/sprites/bosque/pier.png"
L_si_7:  .asciz "assets/sprites/vila/house.png"
L_si_8:  .asciz "assets/sprites/vila/lab.png"
L_si_9:  .asciz "assets/sprites/vila/pier.png"
L_si_10: .asciz "assets/sprites/vila/border_trees_overlay.png"
L_si_11: .asciz "assets/sprites/lab/prof_carvalho.png"
L_si_12: .asciz "assets/sprites/lab/prof_portrait.png"
L_si_13: .asciz "assets/sprites/lab/potted_tree.png"
L_si_14: .asciz "assets/sprites/casa/mae.png"
L_si_15: .asciz "assets/sprites/casa/mae_portrait.png"
L_si_16: .asciz "assets/sprites/casa/casa_tree_large.png"
L_si_17: .asciz "assets/sprites/casa/casa_floor_lamp.png"
L_si_18: .asciz "assets/sprites/casa/wardrobe_portal.png"
L_si_19: .asciz "assets/sprites/casa/giralolo_overworld.png"
L_si_20: .asciz "assets/sprites/casa/cave_wardrobe.png"
L_si_21: .asciz "assets/sprites/cidade/gym_leader.png"
L_si_22: .asciz "assets/sprites/cidade/gym_disciple_east.png"
L_si_23: .asciz "assets/sprites/cidade/gym_disciple_west.png"
L_si_24: .asciz "assets/sprites/cidade/gym_leader_portrait.png"
L_si_25: .asciz "assets/sprites/cidade/gym_disciple_portrait.png"
L_si_26: .asciz "assets/ui/title_cover.png"

L_cap_empty_0: .asciz "assets/sprites/lab/capsule_empty_planta.png"
L_cap_empty_1: .asciz "assets/sprites/lab/capsule_empty_fogo.png"
L_cap_empty_2: .asciz "assets/sprites/lab/capsule_empty_agua.png"
L_st_bg_0:     .asciz "assets/ui/starter_bg_planta.png"
L_st_bg_1:     .asciz "assets/ui/starter_bg_fogo.png"
L_st_bg_2:     .asciz "assets/ui/starter_bg_agua.png"

# Pointer tables (4-byte aligned)
.p2align 2
L_tbl_map_files:
    .long L_map_0, L_map_1, L_map_2, L_map_3, L_map_4
    .long L_map_5, L_map_6, L_map_7, L_map_8, L_map_9

L_tbl_genders:
    .long L_gen_m, L_gen_f

L_tbl_p_idle:
    .long L_pi_m_d2, L_pi_m_u0, L_pi_m_l2, L_pi_m_r2
    .long L_pi_f_d2, L_pi_f_u0, L_pi_f_l5, L_pi_f_r5

L_tbl_p_walk4:
    # g=0 (m): down, up, left, right
    .long L_pw_m_d1, L_pi_m_d2, L_pw_m_d3, L_pi_m_d2
    .long L_pw_m_u1, L_pi_m_u0, L_pw_m_u2, L_pi_m_u0
    .long L_pw_m_l1, L_pi_m_l2, L_pw_m_l3, L_pi_m_l2
    .long L_pw_m_r1, L_pi_m_r2, L_pw_m_r3, L_pi_m_r2
    # g=1 (f): down, up, left, right
    .long L_pw_f_d1, L_pi_f_d2, L_pw_f_d3, L_pi_f_d2
    .long L_pw_f_u1, L_pi_f_u0, L_pw_f_u2, L_pi_f_u0
    .long L_pw_f_l1, L_pi_f_l5, L_pw_f_l3, L_pi_f_l5
    .long L_pw_f_r1, L_pi_f_r5, L_pw_f_r3, L_pi_f_r5

L_tbl_p_run4:
    # g=0 (m): down, up, left, right
    .long L_pw_m_d1, L_pw_m_d1, L_pw_m_d3, L_pw_m_d3
    .long L_pr_m_ru0, L_pr_m_ru0, L_pr_m_ru1, L_pr_m_ru1
    .long L_pr_m_l4, L_pr_m_lpa, L_pr_m_l6, L_pr_m_lpb
    .long L_pr_m_r4, L_pr_m_rpa, L_pr_m_r6, L_pr_m_rpb
    # g=1 (f): down, up, left, right
    .long L_pw_f_d1, L_pw_f_d1, L_pw_f_d3, L_pw_f_d3
    .long L_pr_f_ru0, L_pr_f_ru0, L_pr_f_ru1, L_pr_f_ru1
    .long L_pr_f_l4, L_pr_f_lpa, L_pr_f_l6, L_pr_f_lpb
    .long L_pr_f_r4, L_pr_f_rpa, L_pr_f_r6, L_pr_f_rpb

# Effect table: { ctx_offset, name_ptr, num_frames } x 9
L_tbl_fx_list:
    .long CTX_fx_fire,            L_fxn_fire,      6
    .long CTX_fx_water,           L_fxn_water,     6
    .long CTX_fx_grass,           L_fxn_grass,     7
    .long CTX_fx_electric,        L_fxn_electric,  7
    .long CTX_fx_physical,        L_fxn_physical,  4
    .long CTX_fx_brasa,           L_fxn_brasa,     6
    .long CTX_fx_brasa_rev,       L_fxn_brasa_rev, 6
    .long CTX_fx_churrascada,     L_fxn_churr,     7
    .long CTX_fx_churrascada_rev, L_fxn_churr_rev, 7

# Single images table: { hbm_off, w_off, h_off, path_ptr } x 27
L_tbl_single_imgs:
    .long CTX_bosque_tree_hbm,            CTX_bosque_tree_w,            CTX_bosque_tree_h,            L_si_0
    .long CTX_bosque_border_trees_hbm,    CTX_bosque_border_trees_w,    CTX_bosque_border_trees_h,    L_si_1
    .long CTX_bosque_rock_hbm,            CTX_bosque_rock_w,            CTX_bosque_rock_h,            L_si_2
    .long CTX_bosque_water_rock_hbm,      CTX_bosque_water_rock_w,      CTX_bosque_water_rock_h,      L_si_3
    .long CTX_bosque_log_hbm,             CTX_bosque_log_w,             CTX_bosque_log_h,             L_si_4
    .long CTX_bosque_fence_hbm,           CTX_bosque_fence_w,           CTX_bosque_fence_h,           L_si_5
    .long CTX_bosque_pier_hbm,            CTX_bosque_pier_w,            CTX_bosque_pier_h,            L_si_6
    .long CTX_vila_house_hbm,             CTX_vila_house_w,             CTX_vila_house_h,             L_si_7
    .long CTX_vila_lab_hbm,               CTX_vila_lab_w,               CTX_vila_lab_h,               L_si_8
    .long CTX_vila_pier_hbm,              CTX_vila_pier_w,              CTX_vila_pier_h,              L_si_9
    .long CTX_vila_border_trees_hbm,      CTX_vila_border_trees_w,      CTX_vila_border_trees_h,      L_si_10
    .long CTX_lab_prof_hbm,               CTX_lab_prof_w,               CTX_lab_prof_h,               L_si_11
    .long CTX_lab_prof_portrait_hbm,      CTX_lab_prof_portrait_w,      CTX_lab_prof_portrait_h,      L_si_12
    .long CTX_lab_tree_hbm,               CTX_lab_tree_w,               CTX_lab_tree_h,               L_si_13
    .long CTX_casa_mae_hbm,               CTX_casa_mae_w,               CTX_casa_mae_h,               L_si_14
    .long CTX_casa_mae_portrait_hbm,      CTX_casa_mae_portrait_w,      CTX_casa_mae_portrait_h,      L_si_15
    .long CTX_casa_tree_large_hbm,        CTX_casa_tree_large_w,        CTX_casa_tree_large_h,        L_si_16
    .long CTX_casa_floor_lamp_hbm,        CTX_casa_floor_lamp_w,        CTX_casa_floor_lamp_h,        L_si_17
    .long CTX_quarto_wardrobe_portal_hbm, CTX_quarto_wardrobe_portal_w, CTX_quarto_wardrobe_portal_h, L_si_18
    .long CTX_caverna_giralolo_hbm,       CTX_caverna_giralolo_w,       CTX_caverna_giralolo_h,       L_si_19
    .long CTX_cave_wardrobe_hbm,          CTX_cave_wardrobe_w,          CTX_cave_wardrobe_h,          L_si_20
    .long CTX_gym_leader_hbm,             CTX_gym_leader_w,             CTX_gym_leader_h,             L_si_21
    .long CTX_gym_disciple_east_hbm,      CTX_gym_disciple_east_w,      CTX_gym_disciple_east_h,      L_si_22
    .long CTX_gym_disciple_west_hbm,      CTX_gym_disciple_west_w,      CTX_gym_disciple_west_h,      L_si_23
    .long CTX_gym_leader_portrait_hbm,    CTX_gym_leader_portrait_w,    CTX_gym_leader_portrait_h,    L_si_24
    .long CTX_gym_disciple_portrait_hbm,  CTX_gym_disciple_portrait_w,  CTX_gym_disciple_portrait_h,  L_si_25
    .long CTX_title_cover_hbm,            CTX_title_cover_w,            CTX_title_cover_h,            L_si_26

L_tbl_cap_empty:
    .long L_cap_empty_0, L_cap_empty_1, L_cap_empty_2

L_tbl_starter_bg:
    .long L_st_bg_0, L_st_bg_1, L_st_bg_2

# Cleanup single GDI object offsets (38 entries)
L_tbl_cleanup_objs:
    .long CTX_ui_bar_bitmap
    .long CTX_bosque_tree_hbm, CTX_bosque_border_trees_hbm, CTX_bosque_rock_hbm
    .long CTX_bosque_water_rock_hbm, CTX_bosque_log_hbm, CTX_bosque_fence_hbm, CTX_bosque_pier_hbm
    .long CTX_vila_house_hbm, CTX_vila_lab_hbm, CTX_vila_pier_hbm, CTX_vila_border_trees_hbm
    .long CTX_lab_prof_hbm, CTX_lab_prof_portrait_hbm, CTX_lab_tree_hbm, CTX_casa_mae_hbm
    .long CTX_casa_mae_portrait_hbm, CTX_casa_tree_large_hbm, CTX_casa_floor_lamp_hbm
    .long CTX_quarto_wardrobe_portal_hbm, CTX_caverna_giralolo_hbm, CTX_cave_wardrobe_hbm
    .long CTX_gym_leader_hbm, CTX_gym_disciple_east_hbm, CTX_gym_disciple_west_hbm
    .long CTX_gym_leader_portrait_hbm, CTX_gym_disciple_portrait_hbm, CTX_title_cover_hbm
    .long CTX_enemy_silhouette_black, CTX_enemy_silhouette_cyan, CTX_enemy_silhouette_red
    .long CTX_font_title, CTX_font_dialog, CTX_font_move_name, CTX_font_pokemon_name
    .long CTX_font_info, CTX_font_small_pixel, CTX_font_tiny_pixel

# Starter select tables
L_ss_accent_cols:
    .long (72 | (235 << 8) | (130 << 16))
    .long (255 | (135 << 8) | (45 << 16))
    .long (65 | (215 << 8) | (255 << 16))
L_ss_dark_fills:
    .long (18 | (86 << 8) | (48 << 16))
    .long (115 | (42 << 8) | (18 << 16))
    .long (18 | (78 << 8) | (122 << 16))
L_ss_headers:
    .long L_ss_hdr0, L_ss_hdr1, L_ss_hdr2
L_ss_roles:
    .long L_ss_role0, L_ss_role1, L_ss_role2
L_ss_strong:
    .long L_ss_str0, L_ss_str1, L_ss_str2
L_ss_weak:
    .long L_ss_wk0, L_ss_wk1, L_ss_wk2
L_ss_tips:
    .long L_ss_tip0, L_ss_tip1, L_ss_tip2

# Character select tables
L_cs_names:  .long L_cs_name_m, L_cs_name_f
L_cs_titles: .long L_cs_title_m, L_cs_title_f
L_cs_descs:  .long L_cs_desc_m, L_cs_desc_f
L_cs_cx:     .long 65, 425

# Title screen tables
L_ts_row_y0: .long 493, 516, 539
L_ts_row_cy: .long 504, 527, 550

# Move select / bag / team layout tables
L_mv_x:      .long 36, 216, 36, 216
L_mv_y:      .long 454, 454, 514, 514
L_itm_y:     .long 446, 488, 530
L_team_x:    .long 30, 208, 30, 208, 30, 208
L_team_y:    .long 436, 436, 484, 484, 532, 532

# ==============================================================================
# Text Section
# ==============================================================================
.section .text

# ------------------------------------------------------------------------------
# Private Helpers
# ------------------------------------------------------------------------------

# eax = 0x00RRGGBB -> eax = 0x00BBGGRR (Win32 COLORREF)
L_hex_to_colorref:
    mov edx, eax
    and edx, 0x0000FF00
    mov ecx, eax
    shr ecx, 16
    and ecx, 0xFF
    shl eax, 16
    and eax, 0x00FF0000
    or eax, edx
    or eax, ecx
    ret

# st(0) = x (>= 0) -> st(0) = fmod(x, 1.0)
L_fmod1:
    fld1
    fxch st(1)
L_fmod1_loop:
    fprem
    fnstsw ax
    test ah, 0x04
    jnz L_fmod1_loop
    fstp st(1)
    ret

# Uppercase ASCII string in-place: eax = char* s
L_str_to_upper:
    mov edx, eax
L_stu_loop:
    mov cl, BYTE PTR [edx]
    test cl, cl
    jz L_stu_done
    cmp cl, 'a'
    jb L_stu_next
    cmp cl, 'z'
    ja L_stu_next
    sub cl, 32
    mov BYTE PTR [edx], cl
L_stu_next:
    inc edx
    jmp L_stu_loop
L_stu_done:
    ret

# Get bg path pointer from BattleBackground enum in eax -> eax = const char*
L_get_bg_path:
    cmp eax, BG_LAKE
    je L_bg_p_lake
    cmp eax, BG_FOREST
    je L_bg_p_forest
    cmp eax, BG_MOUNTAIN
    je L_bg_p_mtn
    cmp eax, BG_CAVE
    je L_bg_p_cave
    cmp eax, BG_GYM
    je L_bg_p_gym
    lea eax, [L_bg_field]
    ret
L_bg_p_lake:
    lea eax, [L_bg_lake]
    ret
L_bg_p_forest:
    lea eax, [L_bg_forest]
    ret
L_bg_p_mtn:
    lea eax, [L_bg_mountain]
    ret
L_bg_p_cave:
    lea eax, [L_bg_cave]
    ret
L_bg_p_gym:
    lea eax, [L_bg_gym]
    ret

# ==============================================================================
# HBITMAP load_png_to_hbitmap(HDC hdc, const char* filepath, int* out_w, int* out_h)
# Pure IA-32 GDI+ Flat API implementation (premultiplied 32-bit BGRA DIBSection)
# Stack layout (below saved ebx/esi/edi at [ebp-4..-12]):
#   [ebp - 16]   = gpBitmap (void*)
#   [ebp - 20]   = w (UINT)
#   [ebp - 24]   = h (UINT)
#   [ebp - 28]   = pvBits (void*)
#   [ebp - 32]   = hbm (HBITMAP)
#   [ebp - 48]   = GpRect (16 B)
#   [ebp - 72]   = BitmapData (24 B)
#   [ebp - 116]  = BITMAPINFO (44 B)
#   [ebp - 380]  = rel_path[264]
#   [ebp - 908]  = wpath[264] (528 B)
# ==============================================================================
.globl _load_png_to_hbitmap
.def _load_png_to_hbitmap; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _load_png_to_hbitmap] Carregador de imagens PNG/JPG usando GDI+ Flat API (converte arquivo em HBITMAP Win32 com alpha)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_load_png_to_hbitmap:
    push ebp                
    mov ebp, esp
    push ebx
    push esi            # preserva-se registradores e estabelece referencia a pilha  atarves dos EBPs
    push edi
    sub esp, 912      # reservamos para armazenar os dados durante o carreg da imagem 

    # utiliza-se offsets negativos em relacao ao epb e inicializa-se os ponteiros e as dimensoes c 0 
    mov DWORD PTR [ebp - 16], 0     # gpBitmap = NULL
    mov DWORD PTR [ebp - 20], 0     # w = 0
    mov DWORD PTR [ebp - 24], 0     # h = 0
    mov DWORD PTR [ebp - 28], 0     # pvBits = NULL
    mov DWORD PTR [ebp - 32], 0     # hbm = NULL

    mov eax, DWORD PTR [ebp + 12]   # filepath
    test eax, eax
    jz L_png_ret_null

    # Resolve exe-relative path first
    push MAX_PATH
    lea edx, [ebp - 380]
    push edx
    push eax
    call _get_exe_rel_path
    add esp, 12

    # Convert rel_path -> UTF-16 wpath
    push MAX_PATH
    lea eax, [ebp - 908]
    push eax
    push -1
    lea eax, [ebp - 380]
    push eax
    push 0
    push CP_ACP
    call _MultiByteToWideChar@24

    lea eax, [ebp - 16]      // alcula o endereço de uma variável local e armazena esse endereço em EAX.
    push eax                // Coloca o endereço na pilha para ser utilizado como parâmetro de saída.
    lea eax, [ebp - 908]         
    push eax
    call _GdipCreateBitmapFromFile@8     // rmazena o endereço de retorno na pilha e transfere a execução para a função externa.
    cmp eax, GP_STATUS_OK
    je L_png_loaded

    # Fallback: try raw filepath directly
    push MAX_PATH
    lea eax, [ebp - 908]
    push eax
    push -1
    push DWORD PTR [ebp + 12]
    push 0
    push CP_ACP
    call _MultiByteToWideChar@24

    lea eax, [ebp - 16]
    push eax
    lea eax, [ebp - 908]
    push eax
    call _GdipCreateBitmapFromFile@8
    cmp eax, GP_STATUS_OK
    jne L_png_ret_null

L_png_loaded:
    mov ebx, DWORD PTR [ebp - 16]   # ebx = gpBitmap
    test ebx, ebx
    jz L_png_ret_null

    lea eax, [ebp - 20]
    push eax
    push ebx
    call _GdipGetImageWidth@8

    lea eax, [ebp - 24]
    push eax
    push ebx
    call _GdipGetImageHeight@8

    mov eax, DWORD PTR [ebp - 20]
    mov edx, DWORD PTR [ebp - 24]
    test eax, eax
    jz L_png_dispose_fail
    test edx, edx
    jz L_png_dispose_fail

    # GpRect = { 0, 0, w, h }
    mov DWORD PTR [ebp - 48 + GPRECT_X], 0
    mov DWORD PTR [ebp - 48 + GPRECT_Y], 0
    mov DWORD PTR [ebp - 48 + GPRECT_Width], eax
    mov DWORD PTR [ebp - 48 + GPRECT_Height], edx

    # Zero BitmapData (24 bytes)
    push BMPDATA_SIZE
    push 0
    lea eax, [ebp - 72]
    push eax
    call _memset
    add esp, 12

    # GdipBitmapLockBits(gpBitmap, &rect, ImageLockModeRead, PixelFormat32bppPARGB, &bmpData)
    lea eax, [ebp - 72]
    push eax
    push PixelFormat32bppPARGB
    push ImageLockModeRead
    lea eax, [ebp - 48]
    push eax
    push ebx
    call _GdipBitmapLockBits@20
    cmp eax, GP_STATUS_OK
    jne L_png_dispose_fail

    # Zero BITMAPINFO (44 bytes)
    push BMI_SIZE
    push 0
    lea eax, [ebp - 116]
    push eax
    call _memset
    add esp, 12

    mov eax, DWORD PTR [ebp - 20]   # w
    mov edx, DWORD PTR [ebp - 24]   # h
    neg edx                         # -h (top-down DIB)
    mov DWORD PTR [ebp - 116 + BMIH_biSize], BMIH_SIZE
    mov DWORD PTR [ebp - 116 + BMIH_biWidth], eax
    mov DWORD PTR [ebp - 116 + BMIH_biHeight], edx
    mov WORD PTR [ebp - 116 + BMIH_biPlanes], 1
    mov WORD PTR [ebp - 116 + BMIH_biBitCount], 32
    mov DWORD PTR [ebp - 116 + BMIH_biCompression], BI_RGB

    # CreateDIBSection(hdc, &bmi, DIB_RGB_COLORS, &pvBits, NULL, 0)
    push 0
    push 0
    lea eax, [ebp - 28]
    push eax
    push DIB_RGB_COLORS
    lea eax, [ebp - 116]
    push eax
    push DWORD PTR [ebp + 8]        # hdc
    call _CreateDIBSection@24
    mov DWORD PTR [ebp - 32], eax

    test eax, eax
    jz L_png_unlock
    mov edi, DWORD PTR [ebp - 28]   # pvBits
    test edi, edi
    jz L_png_unlock

    # Copy scanlines row by row (PARGB is already premultiplied BGRA!)
    mov esi, DWORD PTR [ebp - 72 + BMPDATA_Scan0]
    mov edx, DWORD PTR [ebp - 72 + BMPDATA_Stride]
    mov eax, DWORD PTR [ebp - 24]   # row counter = h
    cld
L_png_row_loop:
    push esi
    mov ecx, DWORD PTR [ebp - 20]   # w dwords
    rep movsd
    pop esi
    add esi, edx                    # next source scanline
    dec eax
    jnz L_png_row_loop

L_png_unlock:
    lea eax, [ebp - 72]
    push eax
    push ebx
    call _GdipBitmapUnlockBits@8

    push ebx
    call _GdipDisposeImage@4

    mov eax, DWORD PTR [ebp + 16]   # out_w
    test eax, eax
    jz L_png_skip_outw
    mov edx, DWORD PTR [ebp - 20]
    mov DWORD PTR [eax], edx
L_png_skip_outw:
    mov eax, DWORD PTR [ebp + 20]   # out_h
    test eax, eax
    jz L_png_skip_outh
    mov edx, DWORD PTR [ebp - 24]
    mov DWORD PTR [eax], edx
L_png_skip_outh:
    mov eax, DWORD PTR [ebp - 32]
    jmp L_png_done

L_png_dispose_fail:
    push ebx
    call _GdipDisposeImage@4
L_png_ret_null:
    xor eax, eax
L_png_done:
    add esp, 912
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void load_effect_anim(HDC hdc, EffectAnim* fx, const char* name, int num_frames)
# ==============================================================================
.globl _load_effect_anim
.def _load_effect_anim; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _load_effect_anim] Carrega sequencia de frames PNG de um efeito de golpe (fogo, agua, planta, eletrico, fisico)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_load_effect_anim:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 132                    # [ebp-144] = path[128]

    mov esi, DWORD PTR [ebp + 12]   # fx
    mov edi, DWORD PTR [ebp + 20]   # num_frames
    mov DWORD PTR [esi + FXANIM_NUM_FRAMES], edi

    xor ebx, ebx                    # i = 0
L_lfx_loop:
    cmp ebx, edi
    jge L_lfx_done

    push ebx
    push DWORD PTR [ebp + 16]       # name
    push OFFSET L_fmt_fx_path
    push 128
    lea eax, [ebp - 144]
    push eax
    call _snprintf
    add esp, 20

    lea eax, [esi + FXANIM_FRAME_H + ebx * 4]
    push eax
    lea eax, [esi + FXANIM_FRAME_W + ebx * 4]
    push eax
    lea eax, [ebp - 144]
    push eax
    push DWORD PTR [ebp + 8]        # hdc
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [esi + FXANIM_FRAMES + ebx * 4], eax

    inc ebx
    jmp L_lfx_loop

L_lfx_done:
    add esp, 132
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void free_effect_anim(EffectAnim* fx)
# ==============================================================================
.globl _free_effect_anim
.def _free_effect_anim; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _free_effect_anim] Libera da memoria os HBITMAPs de todos os frames de uma animacao de efeito
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_free_effect_anim:
    push ebp
    mov ebp, esp
    push ebx
    push esi

    mov esi, DWORD PTR [ebp + 8]    # fx
    xor ebx, ebx
L_ffx_loop:
    cmp ebx, DWORD PTR [esi + FXANIM_NUM_FRAMES]
    jge L_ffx_done
    mov eax, DWORD PTR [esi + FXANIM_FRAMES + ebx * 4]
    test eax, eax
    jz L_ffx_next
    push eax
    call _DeleteObject@4
    mov DWORD PTR [esi + FXANIM_FRAMES + ebx * 4], 0
L_ffx_next:
    inc ebx
    jmp L_ffx_loop

L_ffx_done:
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void draw_fill_rect(HDC hdc, int x, int y, int w, int h, COLORREF col)
# ==============================================================================
.globl _draw_fill_rect
.def _draw_fill_rect; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_fill_rect] Helper GDI: desenha retangulo preenchido com cor solida
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_fill_rect:
    push ebp
    mov ebp, esp
    push ebx
    sub esp, 16                     # [ebp-20] = RECT

    mov eax, DWORD PTR [ebp + 12]   # x
    mov edx, DWORD PTR [ebp + 16]   # y
    mov DWORD PTR [ebp - 20 + RECT_left], eax
    mov DWORD PTR [ebp - 20 + RECT_top], edx
    add eax, DWORD PTR [ebp + 20]   # x + w
    add edx, DWORD PTR [ebp + 24]   # y + h
    mov DWORD PTR [ebp - 20 + RECT_right], eax
    mov DWORD PTR [ebp - 20 + RECT_bottom], edx

    push DWORD PTR [ebp + 28]       # col
    call _CreateSolidBrush@4
    mov ebx, eax

    push ebx
    lea eax, [ebp - 20]
    push eax
    push DWORD PTR [ebp + 8]        # hdc
    call _FillRect@12

    push ebx
    call _DeleteObject@4

    add esp, 16
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void draw_round_box(HDC hdc, int x, int y, int w, int h, int r,
#                     COLORREF fill, COLORREF border, int pen_w)
# ==============================================================================
.globl _draw_round_box
.def _draw_round_box; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_round_box] Helper GDI: desenha caixa com bordas arredondadas, preenchimento e contorno
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_round_box:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 8                      # [ebp-16]=oldB, [ebp-20]=oldP

    mov edi, DWORD PTR [ebp + 8]    # hdc

    push DWORD PTR [ebp + 32]       # fill
    call _CreateSolidBrush@4
    mov ebx, eax                    # br

    push DWORD PTR [ebp + 36]       # border
    push DWORD PTR [ebp + 40]       # pen_w
    push PS_SOLID
    call _CreatePen@12
    mov esi, eax                    # pen

    push ebx
    push edi
    call _SelectObject@8
    mov DWORD PTR [ebp - 16], eax

    push esi
    push edi
    call _SelectObject@8
    mov DWORD PTR [ebp - 20], eax

    mov eax, DWORD PTR [ebp + 28]   # r
    push eax
    push eax
    mov eax, DWORD PTR [ebp + 16]   # y
    add eax, DWORD PTR [ebp + 24]   # y + h
    push eax
    mov eax, DWORD PTR [ebp + 12]   # x
    add eax, DWORD PTR [ebp + 20]   # x + w
    push eax
    push DWORD PTR [ebp + 16]       # y
    push DWORD PTR [ebp + 12]       # x
    push edi
    call _RoundRect@28

    push DWORD PTR [ebp - 16]
    push edi
    call _SelectObject@8

    push DWORD PTR [ebp - 20]
    push edi
    call _SelectObject@8

    push ebx
    call _DeleteObject@4
    push esi
    call _DeleteObject@4

    add esp, 8
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void draw_text_rect(HDC hdc, int x, int y, int w, int h,
#                     HFONT font, COLORREF col, const char* txt, UINT flags)
# ==============================================================================
.globl _draw_text_rect
.def _draw_text_rect; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_text_rect] Helper GDI: renderiza texto alinhado com fonte, cor e retangulo delimitador
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_text_rect:
    push ebp
    mov ebp, esp
    push ebx
    sub esp, 16                     # [ebp-20] = RECT

    mov ebx, DWORD PTR [ebp + 8]    # hdc

    push TRANSPARENT
    push ebx
    call _SetBkMode@8

    mov eax, DWORD PTR [ebp + 28]   # font
    test eax, eax
    jz L_dtr_no_font
    push eax
    push ebx
    call _SelectObject@8
L_dtr_no_font:
    push DWORD PTR [ebp + 32]       # col
    push ebx
    call _SetTextColor@8

    mov eax, DWORD PTR [ebp + 12]   # x
    mov edx, DWORD PTR [ebp + 16]   # y
    mov DWORD PTR [ebp - 20 + RECT_left], eax
    mov DWORD PTR [ebp - 20 + RECT_top], edx
    add eax, DWORD PTR [ebp + 20]   # x + w
    add edx, DWORD PTR [ebp + 24]   # y + h
    mov DWORD PTR [ebp - 20 + RECT_right], eax
    mov DWORD PTR [ebp - 20 + RECT_bottom], edx

    push DWORD PTR [ebp + 40]       # flags
    lea eax, [ebp - 20]
    push eax
    push -1
    push DWORD PTR [ebp + 36]       # txt
    push ebx
    call _DrawTextA@20

    add esp, 16
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void draw_ui_btn(HDC hdc, int x, int y, int w, int h, int r,
#                  COLORREF fill, COLORREF border, int pen_w,
#                  HFONT font, COLORREF col, const char* txt)
# ==============================================================================
.globl _draw_ui_btn
.def _draw_ui_btn; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_ui_btn] Helper GDI: desenha botao interativo estilizado com estado de selecao/foco
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_ui_btn:
    push ebp
    mov ebp, esp

    push DWORD PTR [ebp + 40]       # pen_w
    push DWORD PTR [ebp + 36]       # border
    push DWORD PTR [ebp + 32]       # fill
    push DWORD PTR [ebp + 28]       # r
    push DWORD PTR [ebp + 24]       # h
    push DWORD PTR [ebp + 20]       # w
    push DWORD PTR [ebp + 16]       # y
    push DWORD PTR [ebp + 12]       # x
    push DWORD PTR [ebp + 8]        # hdc
    call _draw_round_box
    add esp, 36

    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push DWORD PTR [ebp + 52]       # txt
    push DWORD PTR [ebp + 48]       # col
    push DWORD PTR [ebp + 44]       # font
    push DWORD PTR [ebp + 24]       # h
    push DWORD PTR [ebp + 20]       # w
    push DWORD PTR [ebp + 16]       # y
    push DWORD PTR [ebp + 12]       # x
    push DWORD PTR [ebp + 8]        # hdc
    call _draw_text_rect
    add esp, 36

    pop ebp
    ret

# ==============================================================================
# void draw_alpha_bitmap_rect(HDC hdcDest, int destX, int destY, int destW, int destH,
#                             HBITMAP hbmSrc, int srcX, int srcY, int srcW, int srcH)
# ==============================================================================
.globl _draw_alpha_bitmap_rect
.def _draw_alpha_bitmap_rect; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_alpha_bitmap_rect] Desenha HBITMAP com transparencia alfa (AlphaBlend) em retangulo arbitrario
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_alpha_bitmap_rect:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    mov eax, DWORD PTR [ebp + 28]   # hbmSrc
    test eax, eax
    jz L_dabr_ret
    cmp DWORD PTR [ebp + 20], 0     # destW <= 0
    jle L_dabr_ret
    cmp DWORD PTR [ebp + 24], 0     # destH <= 0
    jle L_dabr_ret
    cmp DWORD PTR [ebp + 40], 0     # srcW <= 0
    jle L_dabr_ret
    cmp DWORD PTR [ebp + 44], 0     # srcH <= 0
    jle L_dabr_ret

    # Clip negative destX
    mov ecx, DWORD PTR [ebp + 12]   # destX
    test ecx, ecx
    jns L_dabr_chk_y
    neg ecx                         # clip = -destX
    cmp ecx, DWORD PTR [ebp + 20]
    jge L_dabr_ret
    mov eax, ecx
    imul DWORD PTR [ebp + 40]       # edx:eax = clip * srcW
    idiv DWORD PTR [ebp + 20]       # eax = srcClip
    add DWORD PTR [ebp + 32], eax   # srcX += srcClip
    sub DWORD PTR [ebp + 40], eax   # srcW -= srcClip
    sub DWORD PTR [ebp + 20], ecx   # destW -= clip
    mov DWORD PTR [ebp + 12], 0     # destX = 0

L_dabr_chk_y:
    mov ecx, DWORD PTR [ebp + 16]   # destY
    test ecx, ecx
    jns L_dabr_chk_valid
    neg ecx                         # clip = -destY
    cmp ecx, DWORD PTR [ebp + 24]
    jge L_dabr_ret
    mov eax, ecx
    imul DWORD PTR [ebp + 44]       # edx:eax = clip * srcH
    idiv DWORD PTR [ebp + 24]       # eax = srcClip
    add DWORD PTR [ebp + 36], eax   # srcY += srcClip
    sub DWORD PTR [ebp + 44], eax   # srcH -= srcClip
    sub DWORD PTR [ebp + 24], ecx   # destH -= clip
    mov DWORD PTR [ebp + 16], 0     # destY = 0

L_dabr_chk_valid:
    cmp DWORD PTR [ebp + 20], 0
    jle L_dabr_ret
    cmp DWORD PTR [ebp + 24], 0
    jle L_dabr_ret
    cmp DWORD PTR [ebp + 40], 0
    jle L_dabr_ret
    cmp DWORD PTR [ebp + 44], 0
    jle L_dabr_ret

    push DWORD PTR [ebp + 8]
    call _CreateCompatibleDC@4
    mov ebx, eax                    # hdcMem

    push DWORD PTR [ebp + 28]       # hbmSrc
    push ebx
    call _SelectObject@8
    mov esi, eax                    # oldBmp

    push 0x01FF0000                 # BLENDFUNCTION { AC_SRC_OVER, 0, 255, AC_SRC_ALPHA }
    push DWORD PTR [ebp + 44]       # srcH
    push DWORD PTR [ebp + 40]       # srcW
    push DWORD PTR [ebp + 36]       # srcY
    push DWORD PTR [ebp + 32]       # srcX
    push ebx                        # hdcMem
    push DWORD PTR [ebp + 24]       # destH
    push DWORD PTR [ebp + 20]       # destW
    push DWORD PTR [ebp + 16]       # destY
    push DWORD PTR [ebp + 12]       # destX
    push DWORD PTR [ebp + 8]        # hdcDest
    call _AlphaBlend@44

    push esi
    push ebx
    call _SelectObject@8

    push ebx
    call _DeleteDC@4

L_dabr_ret:
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void draw_alpha_bitmap(HDC hdcDest, int x, int y, int w, int h,
#                        HBITMAP hbmSrc, int srcW, int srcH)
# ==============================================================================
.globl _draw_alpha_bitmap
.def _draw_alpha_bitmap; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_alpha_bitmap] Desenha HBITMAP com transparencia alfa (opacidade 100%)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_alpha_bitmap:
    push ebp
    mov ebp, esp

    push DWORD PTR [ebp + 36]       # srcH
    push DWORD PTR [ebp + 32]       # srcW
    push 0                          # srcY
    push 0                          # srcX
    push DWORD PTR [ebp + 28]       # hbmSrc
    push DWORD PTR [ebp + 24]       # h
    push DWORD PTR [ebp + 20]       # w
    push DWORD PTR [ebp + 16]       # y
    push DWORD PTR [ebp + 12]       # x
    push DWORD PTR [ebp + 8]        # hdcDest
    call _draw_alpha_bitmap_rect
    add esp, 40

    pop ebp
    ret

# ==============================================================================
# void draw_alpha_bitmap_with_opacity(HDC hdcDest, int x, int y, int w, int h,
#                                     HBITMAP hbmSrc, int srcW, int srcH, int alpha)
# ==============================================================================
.globl _draw_alpha_bitmap_with_opacity
.def _draw_alpha_bitmap_with_opacity; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_alpha_bitmap_with_opacity] Desenha HBITMAP com canal alfa multiplicado por fator de opacidade (fade/dissolve)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_alpha_bitmap_with_opacity:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 8                      # [ebp-16]=srcX, [ebp-20]=srcY

    mov eax, DWORD PTR [ebp + 28]   # hbmSrc
    test eax, eax
    jz L_dabwo_ret
    mov edx, DWORD PTR [ebp + 40]   # alpha
    test edx, edx
    jle L_dabwo_ret
    cmp edx, 255
    jle L_dabwo_alpha_ok
    mov edx, 255
    mov DWORD PTR [ebp + 40], edx
L_dabwo_alpha_ok:
    cmp DWORD PTR [ebp + 20], 0
    jle L_dabwo_ret
    cmp DWORD PTR [ebp + 24], 0
    jle L_dabwo_ret
    cmp DWORD PTR [ebp + 32], 0
    jle L_dabwo_ret
    cmp DWORD PTR [ebp + 36], 0
    jle L_dabwo_ret

    mov DWORD PTR [ebp - 16], 0     # srcX = 0
    mov DWORD PTR [ebp - 20], 0     # srcY = 0

    mov ecx, DWORD PTR [ebp + 12]   # destX
    test ecx, ecx
    jns L_dabwo_chk_y
    neg ecx
    cmp ecx, DWORD PTR [ebp + 20]
    jge L_dabwo_ret
    mov eax, ecx
    imul DWORD PTR [ebp + 32]
    idiv DWORD PTR [ebp + 20]
    add DWORD PTR [ebp - 16], eax
    sub DWORD PTR [ebp + 32], eax
    sub DWORD PTR [ebp + 20], ecx
    mov DWORD PTR [ebp + 12], 0

L_dabwo_chk_y:
    mov ecx, DWORD PTR [ebp + 16]   # destY
    test ecx, ecx
    jns L_dabwo_chk_valid
    neg ecx
    cmp ecx, DWORD PTR [ebp + 24]
    jge L_dabwo_ret
    mov eax, ecx
    imul DWORD PTR [ebp + 36]
    idiv DWORD PTR [ebp + 24]
    add DWORD PTR [ebp - 20], eax
    sub DWORD PTR [ebp + 36], eax
    sub DWORD PTR [ebp + 24], ecx
    mov DWORD PTR [ebp + 16], 0

L_dabwo_chk_valid:
    cmp DWORD PTR [ebp + 20], 0
    jle L_dabwo_ret
    cmp DWORD PTR [ebp + 24], 0
    jle L_dabwo_ret
    cmp DWORD PTR [ebp + 32], 0
    jle L_dabwo_ret
    cmp DWORD PTR [ebp + 36], 0
    jle L_dabwo_ret

    push DWORD PTR [ebp + 8]
    call _CreateCompatibleDC@4
    mov ebx, eax

    push DWORD PTR [ebp + 28]
    push ebx
    call _SelectObject@8
    mov esi, eax

    mov eax, DWORD PTR [ebp + 40]   # alpha
    and eax, 0xFF
    shl eax, 16
    or eax, 0x01000000              # AC_SRC_ALPHA << 24 | alpha << 16

    push eax
    push DWORD PTR [ebp + 36]       # srcH
    push DWORD PTR [ebp + 32]       # srcW
    push DWORD PTR [ebp - 20]       # srcY
    push DWORD PTR [ebp - 16]       # srcX
    push ebx
    push DWORD PTR [ebp + 24]       # destH
    push DWORD PTR [ebp + 20]       # destW
    push DWORD PTR [ebp + 16]       # destY
    push DWORD PTR [ebp + 12]       # destX
    push DWORD PTR [ebp + 8]        # hdcDest
    call _AlphaBlend@44

    push esi
    push ebx
    call _SelectObject@8
    push ebx
    call _DeleteDC@4

L_dabwo_ret:
    add esp, 8
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void draw_contact_shadow(HDC hdc, int cx, int cy, int rx, int ry, int max_alpha)
# ==============================================================================
.globl _draw_contact_shadow
.def _draw_contact_shadow; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_contact_shadow] Desenha sombra eliptica semitransparente sob os sprites em batalha
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_contact_shadow:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 68                     # [ebp-56]=bmi(44), [ebp-60]=pBits, [ebp-64]=sw, [ebp-68]=sh, [ebp-72]=hbm, [ebp-76]=oldBmp, [ebp-80]=oldBr

    mov eax, DWORD PTR [ebp + 20]   # rx
    shl eax, 1
    add eax, 4
    mov DWORD PTR [ebp - 64], eax   # sw

    mov edx, DWORD PTR [ebp + 24]   # ry
    shl edx, 1
    add edx, 4
    mov DWORD PTR [ebp - 68], edx   # sh

    push DWORD PTR [ebp + 8]
    call _CreateCompatibleDC@4
    mov ebx, eax                    # hdcMem

    push BMI_SIZE
    push 0
    lea eax, [ebp - 56]
    push eax
    call _memset
    add esp, 12

    mov eax, DWORD PTR [ebp - 64]   # sw
    mov edx, DWORD PTR [ebp - 68]   # sh
    neg edx
    mov DWORD PTR [ebp - 56 + BMIH_biSize], BMIH_SIZE
    mov DWORD PTR [ebp - 56 + BMIH_biWidth], eax
    mov DWORD PTR [ebp - 56 + BMIH_biHeight], edx
    mov WORD PTR [ebp - 56 + BMIH_biPlanes], 1
    mov WORD PTR [ebp - 56 + BMIH_biBitCount], 32
    mov DWORD PTR [ebp - 56 + BMIH_biCompression], BI_RGB

    mov DWORD PTR [ebp - 60], 0
    push 0
    push 0
    lea eax, [ebp - 60]
    push eax
    push DIB_RGB_COLORS
    lea eax, [ebp - 56]
    push eax
    push ebx
    call _CreateDIBSection@24
    mov DWORD PTR [ebp - 72], eax   # hbm
    test eax, eax
    jz L_dcs_cleanup_dc

    push eax
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 76], eax   # oldBmp

    push (15 | (18 << 8) | (25 << 16))
    call _CreateSolidBrush@4
    mov esi, eax                    # blackBrush

    push esi
    push ebx
    call _SelectObject@8
    mov DWORD PTR [ebp - 80], eax   # oldBr

    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8
    mov edi, eax                    # oldPen

    mov eax, DWORD PTR [ebp - 68]   # sh - 2
    sub eax, 2
    push eax
    mov eax, DWORD PTR [ebp - 64]   # sw - 2
    sub eax, 2
    push eax
    push 2
    push 2
    push ebx
    call _Ellipse@20

    push DWORD PTR [ebp - 80]
    push ebx
    call _SelectObject@8
    push edi
    push ebx
    call _SelectObject@8
    push esi
    call _DeleteObject@4

    mov edi, DWORD PTR [ebp - 60]   # pBits
    test edi, edi
    jz L_dcs_blit
    mov ecx, DWORD PTR [ebp - 64]
    imul ecx, DWORD PTR [ebp - 68]  # sw * sh
L_dcs_px_loop:
    mov eax, DWORD PTR [edi]
    test eax, 0x00FFFFFF
    jz L_dcs_px_next
    mov DWORD PTR [edi], 0xFF000000
L_dcs_px_next:
    add edi, 4
    dec ecx
    jnz L_dcs_px_loop

L_dcs_blit:
    mov eax, DWORD PTR [ebp + 28]   # max_alpha
    and eax, 0xFF
    shl eax, 16
    or eax, 0x01000000

    push eax                        # bf
    push DWORD PTR [ebp - 68]       # sh
    push DWORD PTR [ebp - 64]       # sw
    push 0
    push 0
    push ebx                        # hdcMem
    push DWORD PTR [ebp - 68]       # sh
    push DWORD PTR [ebp - 64]       # sw
    mov eax, DWORD PTR [ebp + 16]   # cy
    sub eax, DWORD PTR [ebp + 24]   # - ry
    sub eax, 2
    push eax
    mov eax, DWORD PTR [ebp + 12]   # cx
    sub eax, DWORD PTR [ebp + 20]   # - rx
    sub eax, 2
    push eax
    push DWORD PTR [ebp + 8]        # hdc
    call _AlphaBlend@44

    push DWORD PTR [ebp - 76]
    push ebx
    call _SelectObject@8
    push DWORD PTR [ebp - 72]
    call _DeleteObject@4
L_dcs_cleanup_dc:
    push ebx
    call _DeleteDC@4

    add esp, 68
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void reload_battle_sprites(void)
# ==============================================================================
.globl _reload_battle_sprites
.def _reload_battle_sprites; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _reload_battle_sprites] Recarrega sprites front/back dos Lolomons ativos na arena de combate
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_reload_battle_sprites:
    push ebp
    mov ebp, esp
    push ebx
    sub esp, 132                    # [ebp-136] = path_buf[128]

    push DWORD PTR [_g_hwnd]
    call _GetDC@4
    mov ebx, eax                    # hdcWin

    # Reload background
    mov eax, DWORD PTR [_g_ctx + CTX_bg_bitmap]
    test eax, eax
    jz L_rbs_load_bg
    push eax
    call _DeleteObject@4
L_rbs_load_bg:
    mov eax, DWORD PTR [_g_ctx + CTX_bg_type]
    call L_get_bg_path
    push OFFSET _g_ctx + CTX_bg_h
    push OFFSET _g_ctx + CTX_bg_w
    push eax
    push ebx
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_bg_bitmap], eax

    # Reload player sprite
    mov eax, DWORD PTR [_g_ctx + CTX_player_sprite]
    test eax, eax
    jz L_rbs_load_pl
    push eax
    call _DeleteObject@4
L_rbs_load_pl:
    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_SPRITE_ID]
    test eax, eax
    jg L_rbs_pl_id_ok
    mov eax, 1
L_rbs_pl_id_ok:
    push eax
    push OFFSET L_fmt_back_sprite
    push 128
    lea eax, [ebp - 136]
    push eax
    call _snprintf
    add esp, 16

    push OFFSET _g_ctx + CTX_player_sprite_h
    push OFFSET _g_ctx + CTX_player_sprite_w
    lea eax, [ebp - 136]
    push eax
    push ebx
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_player_sprite], eax

    # Reload enemy sprite
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_sprite]
    test eax, eax
    jz L_rbs_load_en
    push eax
    call _DeleteObject@4
L_rbs_load_en:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy + PKMN_SPRITE_ID]
    test eax, eax
    jg L_rbs_en_id_ok
    mov eax, 1
L_rbs_en_id_ok:
    push eax
    push OFFSET L_fmt_front_sprite
    push 128
    lea eax, [ebp - 136]
    push eax
    call _snprintf
    add esp, 16

    push OFFSET _g_ctx + CTX_enemy_sprite_h
    push OFFSET _g_ctx + CTX_enemy_sprite_w
    lea eax, [ebp - 136]
    push eax
    push ebx
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_enemy_sprite], eax

    push ebx
    push DWORD PTR [_g_hwnd]
    call _ReleaseDC@8

    add esp, 132
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void render_shutter_transition(HDC hdc, float progress)
# ==============================================================================
.globl _render_shutter_transition
.def _render_shutter_transition; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_shutter_transition] Renderiza animacao de transicao de tela (cortina/shutter) ao entrar em batalha ou trocar mapa
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_shutter_transition:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 40                     # [ebp-28]=rc(16), [ebp-32]=bBlack, [ebp-36]=bEdge, [ebp-40]=w/x, [ebp-44]=y1

    fld DWORD PTR [ebp + 12]        # progress
    fld DWORD PTR [L_f_0001]
    fucomip st(0), st(1)
    jae L_shutter_pop_ret

    fld DWORD PTR [L_f_0999]
    fucomip st(0), st(1)
    ja L_shutter_bands
    fstp st(0)

    push (10 | (12 << 8) | (18 << 16))
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push DWORD PTR [ebp + 8]
    call _draw_fill_rect
    add esp, 24
    jmp L_shutter_ret

L_shutter_pop_ret:
    fstp st(0)
    jmp L_shutter_ret

L_shutter_bands:
    # Compute w_px = (int)(800.0f * progress)
    fmul DWORD PTR [L_f_800]
    fistp DWORD PTR [ebp - 40]      # w_px

    push (12 | (15 << 8) | (22 << 16))
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 32], eax   # bBlack

    push (245 | (180 << 8) | (50 << 16))
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 36], eax   # bEdge

    xor ebx, ebx                    # b = 0..11
    mov esi, DWORD PTR [ebp + 8]    # hdc
L_shutter_loop:
    cmp ebx, 12
    jge L_shutter_cleanup

    imul eax, ebx, 50               # y1 = b * 50
    mov DWORD PTR [ebp - 44], eax
    lea edi, [eax + 50]             # y2 = y1 + 50

    test ebx, 1
    jnz L_shutter_odd

    # Even: left -> right
    mov ecx, DWORD PTR [ebp - 40]   # w
    test ecx, ecx
    jle L_shutter_next
    cmp ecx, 4
    jle L_shutter_even_edge
    mov DWORD PTR [ebp - 28 + RECT_left], 0
    mov eax, DWORD PTR [ebp - 44]
    mov DWORD PTR [ebp - 28 + RECT_top], eax
    lea edx, [ecx - 4]
    mov DWORD PTR [ebp - 28 + RECT_right], edx
    mov DWORD PTR [ebp - 28 + RECT_bottom], edi
    push DWORD PTR [ebp - 32]
    lea eax, [ebp - 28]
    push eax
    push esi
    call _FillRect@12
    mov ecx, DWORD PTR [ebp - 40]
L_shutter_even_edge:
    xor edx, edx
    cmp ecx, 4
    jle L_shutter_ee_ok
    lea edx, [ecx - 4]
L_shutter_ee_ok:
    mov DWORD PTR [ebp - 28 + RECT_left], edx
    mov eax, DWORD PTR [ebp - 44]
    mov DWORD PTR [ebp - 28 + RECT_top], eax
    mov DWORD PTR [ebp - 28 + RECT_right], ecx
    mov DWORD PTR [ebp - 28 + RECT_bottom], edi
    push DWORD PTR [ebp - 36]
    lea eax, [ebp - 28]
    push eax
    push esi
    call _FillRect@12
    jmp L_shutter_next

L_shutter_odd:
    # Odd: right -> left
    mov ecx, WINDOW_WIDTH
    sub ecx, DWORD PTR [ebp - 40]   # x = 800 - w
    cmp ecx, WINDOW_WIDTH
    jge L_shutter_next
    lea edx, [ecx + 4]
    cmp edx, WINDOW_WIDTH
    jge L_shutter_odd_edge
    mov DWORD PTR [ebp - 28 + RECT_left], edx
    mov eax, DWORD PTR [ebp - 44]
    mov DWORD PTR [ebp - 28 + RECT_top], eax
    mov DWORD PTR [ebp - 28 + RECT_right], WINDOW_WIDTH
    mov DWORD PTR [ebp - 28 + RECT_bottom], edi
    push DWORD PTR [ebp - 32]
    lea eax, [ebp - 28]
    push eax
    push esi
    call _FillRect@12
    mov ecx, WINDOW_WIDTH
    sub ecx, DWORD PTR [ebp - 40]
L_shutter_odd_edge:
    lea edx, [ecx + 4]
    cmp edx, WINDOW_WIDTH
    jle L_shutter_oe_ok
    mov edx, WINDOW_WIDTH
L_shutter_oe_ok:
    mov DWORD PTR [ebp - 28 + RECT_left], ecx
    mov eax, DWORD PTR [ebp - 44]
    mov DWORD PTR [ebp - 28 + RECT_top], eax
    mov DWORD PTR [ebp - 28 + RECT_right], edx
    mov DWORD PTR [ebp - 28 + RECT_bottom], edi
    push DWORD PTR [ebp - 36]
    lea eax, [ebp - 28]
    push eax
    push esi
    call _FillRect@12

L_shutter_next:
    inc ebx
    jmp L_shutter_loop

L_shutter_cleanup:
    push DWORD PTR [ebp - 32]
    call _DeleteObject@4
    push DWORD PTR [ebp - 36]
    call _DeleteObject@4

L_shutter_ret:
    add esp, 40
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# Private HUD Helpers (used by _draw_status_hud and _render_scene)
# ------------------------------------------------------------------------------

# L_draw_hp_badge(HDC hdc, int x, int y)
L_draw_hp_badge:
    push ebp
    mov ebp, esp
    push ebx
    push esi

    mov ebx, DWORD PTR [ebp + 8]    # hdc
    push (48 | (52 << 8) | (60 << 16))
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8

    push 4
    push 4
    mov eax, DWORD PTR [ebp + 16]
    add eax, 14
    push eax
    mov eax, DWORD PTR [ebp + 12]
    add eax, 28
    push eax
    push DWORD PTR [ebp + 16]
    push DWORD PTR [ebp + 12]
    push ebx
    call _RoundRect@28

    push esi
    call _DeleteObject@4

    push DWORD PTR [_g_ctx + CTX_font_tiny_pixel]
    push ebx
    call _SelectObject@8
    push TRANSPARENT
    push ebx
    call _SetBkMode@8
    push (255 | (204 << 8) | (0 << 16))
    push ebx
    call _SetTextColor@8

    push 2
    push OFFSET L_str_hp
    mov eax, DWORD PTR [ebp + 16]
    add eax, 2
    push eax
    mov eax, DWORD PTR [ebp + 12]
    add eax, 5
    push eax
    push ebx
    call _TextOutA@20

    pop esi
    pop ebx
    pop ebp
    ret

# L_draw_gba_hp_bar(HDC hdc, int x, int y, int w, int h, float current_hp, int max_hp)
L_draw_gba_hp_bar:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    sub esp, 16                     # [ebp-12]=ratio, [ebp-16]=fill_w, [ebp-20]=tmp

    mov ebx, DWORD PTR [ebp + 8]    # hdc

    # Clamp current_hp >= 0, max_hp >= 1
    fld DWORD PTR [ebp + 28]        # current_hp
    fldz
    fucomip st(0), st(1)
    jbe L_hpbar_chp_ok
    fstp st(0)
    fldz
L_hpbar_chp_ok:
    mov eax, DWORD PTR [ebp + 32]   # max_hp
    test eax, eax
    jg L_hpbar_mhp_ok
    mov eax, 1
    mov DWORD PTR [ebp + 32], eax
L_hpbar_mhp_ok:
    fidiv DWORD PTR [ebp + 32]      # ratio = current_hp / max_hp
    fld1
    fucomip st(0), st(1)
    jae L_hpbar_rat_ok
    fstp st(0)
    fld1
L_hpbar_rat_ok:
    fstp DWORD PTR [ebp - 12]       # ratio

    # Slot background
    push (65 | (70 << 8) | (78 << 16))
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8

    push 6
    push 6
    mov eax, DWORD PTR [ebp + 16]
    add eax, DWORD PTR [ebp + 24]
    push eax
    mov eax, DWORD PTR [ebp + 12]
    add eax, DWORD PTR [ebp + 20]
    push eax
    push DWORD PTR [ebp + 16]
    push DWORD PTR [ebp + 12]
    push ebx
    call _RoundRect@28
    push esi
    call _DeleteObject@4

    # fill_w = (int)((w - 4) * ratio)
    mov eax, DWORD PTR [ebp + 20]
    sub eax, 4
    mov DWORD PTR [ebp - 20], eax
    fild DWORD PTR [ebp - 20]
    fmul DWORD PTR [ebp - 12]
    fistp DWORD PTR [ebp - 16]
    mov eax, DWORD PTR [ebp - 16]
    test eax, eax
    jle L_hpbar_done

    # Pick bar color
    fld DWORD PTR [ebp - 12]
    fld DWORD PTR [L_f_050]
    fucomip st(0), st(1)
    jb L_hpbar_green
    fld DWORD PTR [L_f_020]
    fucomip st(0), st(1)
    jb L_hpbar_yellow
    fstp st(0)
    mov eax, (248 | (88 << 8) | (56 << 16))
    jmp L_hpbar_draw_fill
L_hpbar_green:
    fstp st(0)
    mov eax, (112 | (248 << 8) | (168 << 16))
    jmp L_hpbar_draw_fill
L_hpbar_yellow:
    fstp st(0)
    mov eax, (248 | (224 << 8) | (56 << 16))

L_hpbar_draw_fill:
    push eax
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8

    push 4
    push 4
    mov eax, DWORD PTR [ebp + 16]
    add eax, DWORD PTR [ebp + 24]
    sub eax, 2
    push eax
    mov eax, DWORD PTR [ebp + 12]
    add eax, 2
    add eax, DWORD PTR [ebp - 16]
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 2
    push eax
    mov eax, DWORD PTR [ebp + 12]
    add eax, 2
    push eax
    push ebx
    call _RoundRect@28

    push esi
    call _DeleteObject@4

L_hpbar_done:
    add esp, 16
    pop esi
    pop ebx
    pop ebp
    ret

# L_draw_exp_bar(HDC hdc, int x, int y, int w, int h, int cur_exp, int max_exp)
L_draw_exp_bar:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    sub esp, 12                     # [ebp-12]=ratio, [ebp-16]=fill_w, [ebp-20]=tmp

    mov ebx, DWORD PTR [ebp + 8]    # hdc
    mov eax, DWORD PTR [ebp + 32]   # max_exp
    test eax, eax
    jle L_exp_zero
    fild DWORD PTR [ebp + 28]
    fidiv DWORD PTR [ebp + 32]
    fld1
    fucomip st(0), st(1)
    jae L_exp_store
    fstp st(0)
    fld1
    jmp L_exp_store
L_exp_zero:
    fldz
L_exp_store:
    fstp DWORD PTR [ebp - 12]

    push (60 | (65 << 8) | (75 << 16))
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8

    push 2
    push 2
    mov eax, DWORD PTR [ebp + 16]
    add eax, DWORD PTR [ebp + 24]
    push eax
    mov eax, DWORD PTR [ebp + 12]
    add eax, DWORD PTR [ebp + 20]
    push eax
    push DWORD PTR [ebp + 16]
    push DWORD PTR [ebp + 12]
    push ebx
    call _RoundRect@28
    push esi
    call _DeleteObject@4

    mov eax, DWORD PTR [ebp + 20]
    sub eax, 2
    mov DWORD PTR [ebp - 20], eax
    fild DWORD PTR [ebp - 20]
    fmul DWORD PTR [ebp - 12]
    fistp DWORD PTR [ebp - 16]
    cmp DWORD PTR [ebp - 16], 0
    jle L_exp_done

    push (64 | (184 << 8) | (248 << 16))
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8

    push 2
    push 2
    mov eax, DWORD PTR [ebp + 16]
    add eax, DWORD PTR [ebp + 24]
    dec eax
    push eax
    mov eax, DWORD PTR [ebp + 12]
    inc eax
    add eax, DWORD PTR [ebp - 16]
    push eax
    mov eax, DWORD PTR [ebp + 16]
    inc eax
    push eax
    mov eax, DWORD PTR [ebp + 12]
    inc eax
    push eax
    push ebx
    call _RoundRect@28
    push esi
    call _DeleteObject@4

L_exp_done:
    add esp, 12
    pop esi
    pop ebx
    pop ebp
    ret

# L_draw_gender_symbol(HDC hdc, int x, int y, int gender_char)
L_draw_gender_symbol:
    push ebp
    mov ebp, esp
    push ebx

    mov ebx, DWORD PTR [ebp + 8]
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push ebx
    call _SelectObject@8
    push TRANSPARENT
    push ebx
    call _SetBkMode@8

    mov eax, DWORD PTR [ebp + 20]
    cmp eax, 'M'
    je L_dgs_male
    cmp eax, 'F'
    je L_dgs_female
    jmp L_dgs_done

L_dgs_male:
    push (48 | (120 << 8) | (240 << 16))
    push ebx
    call _SetTextColor@8
    push 1
    push OFFSET L_str_M
    push DWORD PTR [ebp + 16]
    push DWORD PTR [ebp + 12]
    push ebx
    call _TextOutA@20
    jmp L_dgs_done

L_dgs_female:
    push (240 | (72 << 8) | (144 << 16))
    push ebx
    call _SetTextColor@8
    push 1
    push OFFSET L_str_F
    push DWORD PTR [ebp + 16]
    push DWORD PTR [ebp + 12]
    push ebx
    call _TextOutA@20

L_dgs_done:
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void draw_status_hud(HDC hdc, const Pokemon* p, int x, int y, int is_player)
# ==============================================================================
.globl _draw_status_hud
.def _draw_status_hud; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_status_hud] Renderiza painel HUD de status em batalha (nome, nivel, barra de HP colorida e barra de XP)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_status_hud:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 124
    # [ebp-16]  = h (84 or 64)
    # [ebp-20]  = display_hp (float)
    # [ebp-28]  = SIZE name_sz (8 B)
    # [ebp-44]  = RECT rt2 (16 B)
    # [ebp-76]  = upper_name[32]
    # [ebp-92]  = lvl_num[16]
    # [ebp-124] = hp_num[32]

    mov ebx, DWORD PTR [ebp + 8]    # hdc
    mov esi, DWORD PTR [ebp + 12]   # p

    mov eax, DWORD PTR [ebp + 24]   # is_player
    test eax, eax
    jz L_hud_enemy_cfg
    mov DWORD PTR [ebp - 16], 84
    mov eax, DWORD PTR [_g_ctx + CTX_player_display_hp]
    mov DWORD PTR [ebp - 20], eax
    jmp L_hud_bg
L_hud_enemy_cfg:
    mov DWORD PTR [ebp - 16], 64
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_display_hp]
    mov DWORD PTR [ebp - 20], eax

L_hud_bg:
    # Outer dark rounded border
    push (42 | (45 << 8) | (52 << 16))
    call _CreateSolidBrush@4
    mov edi, eax
    push edi
    push ebx
    call _SelectObject@8
    push 10
    push 10
    mov eax, DWORD PTR [ebp + 20]
    add eax, DWORD PTR [ebp - 16]
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 270
    push eax
    push DWORD PTR [ebp + 20]
    push DWORD PTR [ebp + 16]
    push ebx
    call _RoundRect@28
    push edi
    call _DeleteObject@4

    # Inner cream fill
    push (232 | (232 << 8) | (220 << 16))
    call _CreateSolidBrush@4
    mov edi, eax
    push edi
    push ebx
    call _SelectObject@8
    push 6
    push 6
    mov eax, DWORD PTR [ebp + 20]
    add eax, DWORD PTR [ebp - 16]
    sub eax, 3
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 267
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 3
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 3
    push eax
    push ebx
    call _RoundRect@28
    push edi
    call _DeleteObject@4

    push TRANSPARENT
    push ebx
    call _SetBkMode@8

    # Uppercase name
    push 31
    lea eax, [esi + PKMN_NAME]
    push eax
    lea eax, [ebp - 76]
    push eax
    call _strncpy
    add esp, 12
    mov BYTE PTR [ebp - 76 + 31], 0
    lea eax, [ebp - 76]
    call L_str_to_upper

    push DWORD PTR [_g_ctx + CTX_font_pokemon_name]
    push ebx
    call _SelectObject@8

    lea eax, [ebp - 76]
    push eax
    call _strlen
    add esp, 4
    mov edi, eax                    # name_len

    # Shadow text
    push (200 | (200 << 8) | (190 << 16))
    push ebx
    call _SetTextColor@8
    push edi
    lea eax, [ebp - 76]
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 12
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 15
    push eax
    push ebx
    call _TextOutA@20

    # Main text
    push (32 | (32 << 8) | (32 << 16))
    push ebx
    call _SetTextColor@8
    push edi
    lea eax, [ebp - 76]
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 11
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 14
    push eax
    push ebx
    call _TextOutA@20

    # Measure text & draw gender
    lea eax, [ebp - 28]
    push eax
    push edi
    lea eax, [ebp - 76]
    push eax
    push ebx
    call _GetTextExtentPoint32A@16

    movsx eax, BYTE PTR [esi + PKMN_GENDER]
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 11
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 18
    add eax, DWORD PTR [ebp - 28]   # name_sz.cx
    push eax
    push ebx
    call L_draw_gender_symbol
    add esp, 16

    # Type 1 badge
    push DWORD PTR [esi + PKMN_TYPE1]
    call _get_type_color
    add esp, 4
    call L_hex_to_colorref
    push eax
    call _CreateSolidBrush@4
    mov edi, eax
    push edi
    push ebx
    call _SelectObject@8
    push 4
    push 4
    mov eax, DWORD PTR [ebp + 20]
    add eax, 25
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 185
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 10
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 125
    push eax
    push ebx
    call _RoundRect@28
    push edi
    call _DeleteObject@4

    push DWORD PTR [esi + PKMN_TYPE1]
    call _get_type_name
    add esp, 4
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_tiny_pixel]
    push 15
    push 60
    mov eax, DWORD PTR [ebp + 20]
    add eax, 10
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 125
    push eax
    push ebx
    call _draw_text_rect
    add esp, 36

    # Type 2 badge (if dual type)
    mov eax, DWORD PTR [esi + PKMN_TYPE2]
    cmp eax, TYPE_NONE
    je L_hud_level
    cmp eax, DWORD PTR [esi + PKMN_TYPE1]
    je L_hud_level

    push eax
    call _get_type_color
    add esp, 4
    call L_hex_to_colorref
    push eax
    call _CreateSolidBrush@4
    mov edi, eax
    push edi
    push ebx
    call _SelectObject@8
    push 4
    push 4
    mov eax, DWORD PTR [ebp + 20]
    add eax, 25
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 235
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 10
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 188
    push eax
    push ebx
    call _RoundRect@28
    push edi
    call _DeleteObject@4

    push DWORD PTR [esi + PKMN_TYPE2]
    call _get_type_name
    add esp, 4
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_tiny_pixel]
    push 15
    push 47
    mov eax, DWORD PTR [ebp + 20]
    add eax, 10
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 188
    push eax
    push ebx
    call _draw_text_rect
    add esp, 36

L_hud_level:
    push DWORD PTR [esi + PKMN_LEVEL]
    push OFFSET L_fmt_d
    push 16
    lea eax, [ebp - 92]
    push eax
    call _snprintf
    add esp, 16

    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push ebx
    call _SelectObject@8
    push (90 | (95 << 8) | (105 << 16))
    push ebx
    call _SetTextColor@8
    push 1
    push OFFSET L_str_L
    mov eax, DWORD PTR [ebp + 20]
    add eax, 13
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 215                    # w - 55
    push eax
    push ebx
    call _TextOutA@20

    push (32 | (32 << 8) | (32 << 16))
    push ebx
    call _SetTextColor@8
    lea eax, [ebp - 92]
    push eax
    call _strlen
    add esp, 4
    push eax
    lea eax, [ebp - 92]
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 13
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 230                    # w - 40
    push eax
    push ebx
    call _TextOutA@20

    # HP badge & bar
    mov eax, DWORD PTR [ebp + 20]
    add eax, 34
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 16
    push eax
    push ebx
    call L_draw_hp_badge
    add esp, 12

    push DWORD PTR [esi + PKMN_MAX_HP]
    push DWORD PTR [ebp - 20]       # display_hp
    push 14
    push 206                        # 270 - 64
    mov eax, DWORD PTR [ebp + 20]
    add eax, 34
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 50
    push eax
    push ebx
    call L_draw_gba_hp_bar
    add esp, 28

    # Player-only numeric HP & EXP bar
    cmp DWORD PTR [ebp + 24], 0
    je L_hud_done

    fld DWORD PTR [ebp - 20]
    sub esp, 4
    fistp DWORD PTR [esp]
    pop eax
    push DWORD PTR [esi + PKMN_MAX_HP]
    push eax
    push OFFSET L_fmt_hp_pair
    push 32
    lea eax, [ebp - 124]
    push eax
    call _snprintf
    add esp, 20

    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push ebx
    call _SelectObject@8
    lea eax, [ebp - 124]
    push eax
    call _strlen
    add esp, 4
    mov edi, eax

    push (200 | (200 << 8) | (190 << 16))
    push ebx
    call _SetTextColor@8
    push edi
    lea eax, [ebp - 124]
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 53
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 179                    # 270 - 91
    push eax
    push ebx
    call _TextOutA@20

    push (44 | (48 << 8) | (56 << 16))
    push ebx
    call _SetTextColor@8
    push edi
    lea eax, [ebp - 124]
    push eax
    mov eax, DWORD PTR [ebp + 20]
    add eax, 52
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 178                    # 270 - 92
    push eax
    push ebx
    call _TextOutA@20

    push DWORD PTR [esi + PKMN_MAX_EXP]
    push DWORD PTR [esi + PKMN_CURRENT_EXP]
    push 6
    push 206
    mov eax, DWORD PTR [ebp + 20]
    add eax, 70
    push eax
    mov eax, DWORD PTR [ebp + 16]
    add eax, 50
    push eax
    push ebx
    call L_draw_exp_bar
    add esp, 28

L_hud_done:
    add esp, 124
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# Private: L_draw_dialog_message(HDC hdc, const char* msg)
# ------------------------------------------------------------------------------
L_draw_dialog_message:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    sub esp, 40                     # [ebp-24]=rShadow(16), [ebp-40]=rText(16), [ebp-64]=pts[3](24) -> wait: 56 bytes!
    sub esp, 16

    mov esi, DWORD PTR [ebp + 12]   # msg
    test esi, esi
    jz L_ddm_done
    mov ebx, DWORD PTR [ebp + 8]    # hdc

    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push ebx
    call _SelectObject@8
    push TRANSPARENT
    push ebx
    call _SetBkMode@8

    mov DWORD PTR [ebp - 24 + RECT_left], 54
    mov DWORD PTR [ebp - 24 + RECT_top], 466
    mov DWORD PTR [ebp - 24 + RECT_right], 380
    mov DWORD PTR [ebp - 24 + RECT_bottom], 560

    mov DWORD PTR [ebp - 40 + RECT_left], 53
    mov DWORD PTR [ebp - 40 + RECT_top], 465
    mov DWORD PTR [ebp - 40 + RECT_right], 379
    mov DWORD PTR [ebp - 40 + RECT_bottom], 559

    push (200 | (200 << 8) | (190 << 16))
    push ebx
    call _SetTextColor@8
    push (DT_WORDBREAK | DT_LEFT | DT_NOPREFIX)
    lea eax, [ebp - 24]
    push eax
    push -1
    push esi
    push ebx
    call _DrawTextA@20

    push (32 | (32 << 8) | (32 << 16))
    push ebx
    call _SetTextColor@8
    push (DT_WORDBREAK | DT_LEFT | DT_NOPREFIX)
    lea eax, [ebp - 40]
    push eax
    push -1
    push esi
    push ebx
    call _DrawTextA@20

    # Blinking red advance triangle
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 30
    div ecx
    cmp edx, 18
    jge L_ddm_done

    mov DWORD PTR [ebp - 64], 360
    mov DWORD PTR [ebp - 60], 544
    mov DWORD PTR [ebp - 56], 374
    mov DWORD PTR [ebp - 52], 544
    mov DWORD PTR [ebp - 48], 367
    mov DWORD PTR [ebp - 44], 553

    push (220 | (40 << 8) | (40 << 16))
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8

    push 3
    lea eax, [ebp - 64]
    push eax
    push ebx
    call _Polygon@12

    push esi
    call _DeleteObject@4

L_ddm_done:
    add esp, 56
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# Private: L_draw_hud_button_hover(HDC hdc, int x, int y, int w, int h)
# ------------------------------------------------------------------------------
L_draw_hud_button_hover:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    sub esp, 24                     # [ebp-32] = pts[3] (24 B)

    mov ebx, DWORD PTR [ebp + 8]    # hdc
    push (255 | (255 << 8) | (230 << 16))
    push 2
    push PS_SOLID
    call _CreatePen@12
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    push NULL_BRUSH
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8

    push 10
    push 10
    mov eax, DWORD PTR [ebp + 16]
    add eax, DWORD PTR [ebp + 24]
    dec eax
    push eax
    mov eax, DWORD PTR [ebp + 12]
    add eax, DWORD PTR [ebp + 20]
    dec eax
    push eax
    mov eax, DWORD PTR [ebp + 16]
    inc eax
    push eax
    mov eax, DWORD PTR [ebp + 12]
    inc eax
    push eax
    push ebx
    call _RoundRect@28

    push esi
    call _DeleteObject@4

    # Triangle cursor
    mov eax, DWORD PTR [ebp + 12]   # x
    add eax, 10
    mov edx, DWORD PTR [ebp + 24]   # h
    shr edx, 1
    add edx, DWORD PTR [ebp + 16]   # y + h/2

    mov DWORD PTR [ebp - 32], eax
    lea ecx, [edx - 6]
    mov DWORD PTR [ebp - 28], ecx
    lea ecx, [eax + 8]
    mov DWORD PTR [ebp - 24], ecx
    mov DWORD PTR [ebp - 20], edx
    mov DWORD PTR [ebp - 16], eax
    lea ecx, [edx + 6]
    mov DWORD PTR [ebp - 12], ecx

    push 0x00FFFFFF
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8

    push 3
    lea eax, [ebp - 32]
    push eax
    push ebx
    call _Polygon@12

    push esi
    call _DeleteObject@4

    add esp, 24
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# Private GDI Shape Helpers for Attack & Capture VFX
# ------------------------------------------------------------------------------

# L_draw_filled_circle(HDC hdc, int cx, int cy, int rx, int ry, COLORREF col)
L_draw_filled_circle:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [ebp + 8]    # hdc
    push DWORD PTR [ebp + 28]       # col
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    mov edi, eax                    # oldB

    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8
    push eax                        # save oldP

    mov eax, DWORD PTR [ebp + 16]
    add eax, DWORD PTR [ebp + 24]
    push eax                        # cy + ry
    mov eax, DWORD PTR [ebp + 12]
    add eax, DWORD PTR [ebp + 20]
    push eax                        # cx + rx
    mov eax, DWORD PTR [ebp + 16]
    sub eax, DWORD PTR [ebp + 24]
    push eax                        # cy - ry
    mov eax, DWORD PTR [ebp + 12]
    sub eax, DWORD PTR [ebp + 20]
    push eax                        # cx - rx
    push ebx
    call _Ellipse@20

    # restore oldP & oldB
    pop eax
    push eax
    push ebx
    call _SelectObject@8
    push edi
    push ebx
    call _SelectObject@8
    push esi
    call _DeleteObject@4

    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# L_draw_line_pen(HDC hdc, int x1, int y1, int x2, int y2, int pen_w, COLORREF col)
L_draw_line_pen:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [ebp + 8]
    push DWORD PTR [ebp + 32]       # col
    push DWORD PTR [ebp + 28]       # pen_w
    push PS_SOLID
    call _CreatePen@12
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    mov edi, eax                    # oldP

    push 0
    push DWORD PTR [ebp + 16]       # y1
    push DWORD PTR [ebp + 12]       # x1
    push ebx
    call _MoveToEx@16

    push DWORD PTR [ebp + 24]       # y2
    push DWORD PTR [ebp + 20]       # x2
    push ebx
    call _LineTo@12

    push edi
    push ebx
    call _SelectObject@8
    push esi
    call _DeleteObject@4

    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# L_draw_ring(HDC hdc, int cx, int cy, int rx, int ry, int pen_w, COLORREF col)
L_draw_ring:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [ebp + 8]
    push DWORD PTR [ebp + 32]       # col
    push DWORD PTR [ebp + 28]       # pen_w
    push PS_SOLID
    call _CreatePen@12
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    mov edi, eax                    # oldP

    push NULL_BRUSH
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8
    push eax                        # save oldB

    mov eax, DWORD PTR [ebp + 16]
    add eax, DWORD PTR [ebp + 24]
    push eax
    mov eax, DWORD PTR [ebp + 12]
    add eax, DWORD PTR [ebp + 20]
    push eax
    mov eax, DWORD PTR [ebp + 16]
    sub eax, DWORD PTR [ebp + 24]
    push eax
    mov eax, DWORD PTR [ebp + 12]
    sub eax, DWORD PTR [ebp + 20]
    push eax
    push ebx
    call _Ellipse@20

    pop eax
    push eax
    push ebx
    call _SelectObject@8
    push edi
    push ebx
    call _SelectObject@8
    push esi
    call _DeleteObject@4

    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# Private: L_render_churrascada_flamethrower(HDC hdc, int ox, int oy, int tx, int ty, EffectAnim* cAnim)
# ------------------------------------------------------------------------------
L_render_churrascada_flamethrower:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 96
    # [ebp-16]=dx(f), [ebp-20]=dy(f), [ebp-24]=dist(f), [ebp-28]=ux(f), [ebp-32]=uy(f)
    # [ebp-36]=t_start(f), [ebp-40]=t_end(f), [ebp-44]=p1x, [ebp-48]=p1y, [ebp-52]=p2x, [ebp-56]=p2y
    # [ebp-60]=numPuffs, [ebp-64]=tmp_i, [ebp-68]=tmp_f, [ebp-72]=px, [ebp-76]=py, [ebp-80]=dw, [ebp-84]=dh
    # [ebp-88]=impScale(f), [ebp-92]=frame

    mov esi, DWORD PTR [ebp + 28]   # cAnim
    test esi, esi
    jz L_churr_ret
    cmp DWORD PTR [esi + FXANIM_NUM_FRAMES], 7
    jl L_churr_ret

    mov eax, DWORD PTR [_g_ctx + CTX_anim_frame]
    mov DWORD PTR [ebp - 92], eax
    test eax, eax
    js L_churr_ret
    cmp eax, 15
    jge L_churr_ret

    # dx, dy, dist
    mov eax, DWORD PTR [ebp + 20]
    sub eax, DWORD PTR [ebp + 12]
    mov DWORD PTR [ebp - 64], eax
    fild DWORD PTR [ebp - 64]
    fst DWORD PTR [ebp - 16]        # dx
    fmul st(0), st(0)

    mov eax, DWORD PTR [ebp + 24]
    sub eax, DWORD PTR [ebp + 16]
    mov DWORD PTR [ebp - 64], eax
    fild DWORD PTR [ebp - 64]
    fst DWORD PTR [ebp - 20]        # dy
    fmul st(0), st(0)
    faddp st(1), st(0)
    fsqrt
    fst DWORD PTR [ebp - 24]        # dist
    fld1
    fucomip st(0), st(1)
    jbe L_churr_dist_ok
    fstp st(0)
    jmp L_churr_ret
L_churr_dist_ok:
    fstp st(0)

    fld DWORD PTR [ebp - 16]
    fdiv DWORD PTR [ebp - 24]
    fstp DWORD PTR [ebp - 28]       # ux
    fld DWORD PTR [ebp - 20]
    fdiv DWORD PTR [ebp - 24]
    fstp DWORD PTR [ebp - 32]       # uy

    # Determine t_start, t_end from frame
    mov eax, DWORD PTR [ebp - 92]
    mov edx, DWORD PTR [L_f_0]
    mov ecx, DWORD PTR [L_f_1]
    cmp eax, 0
    jne L_ch_f1
    mov ecx, DWORD PTR [L_f_028]
    jmp L_ch_t_set
L_ch_f1:
    cmp eax, 1
    jne L_ch_f2
    mov ecx, DWORD PTR [L_f_058]
    jmp L_ch_t_set
L_ch_f2:
    cmp eax, 2
    jne L_ch_f9
    mov ecx, DWORD PTR [L_f_088]
    jmp L_ch_t_set
L_ch_f9:
    cmp eax, 9
    jle L_ch_t_set
    cmp eax, 10
    jne L_ch_f11
    mov edx, DWORD PTR [L_f_025]
    jmp L_ch_t_set
L_ch_f11:
    cmp eax, 11
    jne L_ch_f12
    mov edx, DWORD PTR [L_f_055]
    jmp L_ch_t_set
L_ch_f12:
    cmp eax, 12
    jne L_ch_f13
    mov edx, DWORD PTR [L_f_080]
    jmp L_ch_t_set
L_ch_f13:
    mov edx, DWORD PTR [L_f_1]
L_ch_t_set:
    mov DWORD PTR [ebp - 36], edx   # t_start
    mov DWORD PTR [ebp - 40], ecx   # t_end

    # 1. Core glow lines + embers if t_end > t_start + 0.05
    fld DWORD PTR [ebp - 36]
    fadd DWORD PTR [L_f_005]
    fld DWORD PTR [ebp - 40]
    fucomip st(0), st(1)
    fstp st(0)
    jbe L_ch_puffs

    fld DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 16]
    fiadd DWORD PTR [ebp + 12]
    fistp DWORD PTR [ebp - 44]      # p1x

    fld DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 20]
    fiadd DWORD PTR [ebp + 16]
    fistp DWORD PTR [ebp - 48]      # p1y

    fld DWORD PTR [ebp - 40]
    fmul DWORD PTR [ebp - 16]
    fiadd DWORD PTR [ebp + 12]
    fistp DWORD PTR [ebp - 52]      # p2x

    fld DWORD PTR [ebp - 40]
    fmul DWORD PTR [ebp - 20]
    fiadd DWORD PTR [ebp + 16]
    fistp DWORD PTR [ebp - 56]      # p2y

    push (255 | (95 << 8) | (10 << 16))
    push 20
    push DWORD PTR [ebp - 56]
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp + 8]
    call L_draw_line_pen
    add esp, 28

    push (255 | (240 << 8) | (100 << 16))
    push 8
    push DWORD PTR [ebp - 56]
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp + 8]
    call L_draw_line_pen
    add esp, 28

    # 6 Embers
    xor ebx, ebx
L_ch_emb_loop:
    cmp ebx, 6
    jge L_ch_puffs
    imul eax, ebx, 37
    imul edx, DWORD PTR [ebp - 92], 19
    add eax, edx
    xor edx, edx
    mov ecx, 100
    div ecx
    mov DWORD PTR [ebp - 64], edx
    fild DWORD PTR [ebp - 64]
    fdiv DWORD PTR [L_f_100]
    fld DWORD PTR [ebp - 40]
    fsub DWORD PTR [ebp - 36]
    fmulp st(1), st(0)
    fadd DWORD PTR [ebp - 36]
    fstp DWORD PTR [ebp - 68]       # et

    fld DWORD PTR [ebp - 68]
    fmul DWORD PTR [ebp - 16]
    fiadd DWORD PTR [ebp + 12]
    fistp DWORD PTR [ebp - 72]      # epx
    mov eax, 7
    test ebx, 1
    jnz L_ch_emb_x
    mov eax, -7
L_ch_emb_x:
    add DWORD PTR [ebp - 72], eax

    fld DWORD PTR [ebp - 68]
    fmul DWORD PTR [ebp - 20]
    fiadd DWORD PTR [ebp + 16]
    fistp DWORD PTR [ebp - 76]      # epy
    mov eax, ebx
    xor edx, edx
    mov ecx, 3
    div ecx
    mov eax, -6
    test edx, edx
    jnz L_ch_emb_y
    mov eax, 6
L_ch_emb_y:
    add DWORD PTR [ebp - 76], eax

    push (255 | (230 << 8) | (70 << 16))
    push 3
    push 3
    push DWORD PTR [ebp - 76]
    push DWORD PTR [ebp - 72]
    push DWORD PTR [ebp + 8]
    call L_draw_filled_circle
    add esp, 24

    inc ebx
    jmp L_ch_emb_loop

L_ch_puffs:
    # 2. Overlapping flame puffs along stream
    fld DWORD PTR [ebp - 40]
    fsub DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 24]
    fdiv DWORD PTR [L_f_46]
    fistp DWORD PTR [ebp - 60]
    inc DWORD PTR [ebp - 60]
    cmp DWORD PTR [ebp - 60], 8
    jle L_ch_puffs_ok
    mov DWORD PTR [ebp - 60], 8
L_ch_puffs_ok:
    xor ebx, ebx                    # p = 0..numPuffs
L_ch_puff_loop:
    cmp ebx, DWORD PTR [ebp - 60]
    jg L_ch_impact

    mov DWORD PTR [ebp - 64], ebx
    fild DWORD PTR [ebp - 64]
    fmul DWORD PTR [L_f_46]
    fld DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 24]
    faddp st(1), st(0)              # curD
    fld DWORD PTR [ebp - 40]
    fmul DWORD PTR [ebp - 24]
    fucomip st(0), st(1)
    jb L_ch_puff_break

    fdiv DWORD PTR [ebp - 24]       # t = curD / dist
    fld DWORD PTR [L_f_090]
    fucomip st(0), st(1)
    jb L_ch_puff_skip_pop

    fstp DWORD PTR [ebp - 68]       # t

    # wave = sin(p * 1.7 + frame * 1.4) * 6.0
    mov DWORD PTR [ebp - 64], ebx
    fild DWORD PTR [ebp - 64]
    fmul DWORD PTR [L_f_170]
    fild DWORD PTR [ebp - 92]
    fmul DWORD PTR [L_f_140]
    faddp st(1), st(0)
    fsin
    fmul DWORD PTR [L_f_6]          # st(0) = wave

    # px = origin_cx + t * dx - uy * wave
    fld st(0)
    fmul DWORD PTR [ebp - 32]
    fchs
    fld DWORD PTR [ebp - 68]
    fmul DWORD PTR [ebp - 16]
    faddp st(1), st(0)
    fiadd DWORD PTR [ebp + 12]
    fistp DWORD PTR [ebp - 72]      # px

    # py = origin_cy + t * dy + ux * wave
    fmul DWORD PTR [ebp - 28]
    fld DWORD PTR [ebp - 68]
    fmul DWORD PTR [ebp - 20]
    faddp st(1), st(0)
    fiadd DWORD PTR [ebp + 16]
    fistp DWORD PTR [ebp - 76]      # py

    # sIdx = (t < 0.28) ? 1 : 2
    mov edi, 2
    fld DWORD PTR [ebp - 68]
    fld DWORD PTR [L_f_028]
    fucomip st(0), st(1)
    fstp st(0)
    jbe L_ch_sidx_ok
    mov edi, 1
L_ch_sidx_ok:
    mov eax, DWORD PTR [esi + FXANIM_FRAMES + edi * 4]
    test eax, eax
    jz L_ch_puff_next
    mov ecx, DWORD PTR [esi + FXANIM_FRAME_W + edi * 4]
    mov edx, DWORD PTR [esi + FXANIM_FRAME_H + edi * 4]
    test ecx, ecx
    jle L_ch_puff_next
    test edx, edx
    jle L_ch_puff_next

    # pScale = 0.85 + t * 0.50
    fld DWORD PTR [ebp - 68]
    fmul DWORD PTR [L_f_050]
    fadd DWORD PTR [L_f_085]
    fld st(0)
    mov DWORD PTR [ebp - 64], ecx
    fimul DWORD PTR [ebp - 64]
    fistp DWORD PTR [ebp - 80]      # dw
    mov DWORD PTR [ebp - 64], edx
    fimul DWORD PTR [ebp - 64]
    fistp DWORD PTR [ebp - 84]      # dh

    push edx                        # fh
    push ecx                        # fw
    push eax                        # hbm
    push DWORD PTR [ebp - 84]       # dh
    push DWORD PTR [ebp - 80]       # dw
    mov eax, DWORD PTR [ebp - 84]
    sar eax, 1
    mov ecx, DWORD PTR [ebp - 76]
    sub ecx, eax
    push ecx
    mov eax, DWORD PTR [ebp - 80]
    sar eax, 1
    mov ecx, DWORD PTR [ebp - 72]
    sub ecx, eax
    push ecx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    jmp L_ch_puff_next

L_ch_puff_skip_pop:
    fstp st(0)
L_ch_puff_next:
    inc ebx
    jmp L_ch_puff_loop
L_ch_puff_break:
    fstp st(0)

L_ch_impact:
    # 3. Impact detonation if t_end >= 0.85
    fld DWORD PTR [ebp - 40]
    fld DWORD PTR [L_f_085]
    fucomip st(0), st(1)
    fstp st(0)
    ja L_churr_ret

    mov eax, DWORD PTR [ebp - 92]   # frame
    mov edi, 3
    cmp eax, 4
    jl L_ch_imp_idx_ok
    cmp eax, 9
    jg L_ch_imp_10
    test eax, 1
    jnz L_ch_imp_idx_ok
    mov edi, 4
    jmp L_ch_imp_idx_ok
L_ch_imp_10:
    cmp eax, 11
    jg L_ch_imp_12
    mov edi, 4
    jmp L_ch_imp_idx_ok
L_ch_imp_12:
    cmp eax, 12
    jne L_ch_imp_13
    mov edi, 5
    jmp L_ch_imp_idx_ok
L_ch_imp_13:
    mov edi, 6

L_ch_imp_idx_ok:
    mov eax, DWORD PTR [L_f_145]
    cmp edi, 4
    jne L_ch_impsc_ok
    mov eax, DWORD PTR [L_f_165]
L_ch_impsc_ok:
    mov DWORD PTR [ebp - 88], eax

    mov eax, DWORD PTR [esi + FXANIM_FRAMES + edi * 4]
    test eax, eax
    jz L_ch_imp_sparks
    mov ecx, DWORD PTR [esi + FXANIM_FRAME_W + edi * 4]
    mov edx, DWORD PTR [esi + FXANIM_FRAME_H + edi * 4]
    test ecx, ecx
    jle L_ch_imp_sparks
    test edx, edx
    jle L_ch_imp_sparks

    mov DWORD PTR [ebp - 64], ecx
    fild DWORD PTR [ebp - 64]
    fmul DWORD PTR [ebp - 88]
    fistp DWORD PTR [ebp - 80]      # idw
    mov DWORD PTR [ebp - 64], edx
    fild DWORD PTR [ebp - 64]
    fmul DWORD PTR [ebp - 88]
    fistp DWORD PTR [ebp - 84]      # idh

    push edx
    push ecx
    push eax
    push DWORD PTR [ebp - 84]
    push DWORD PTR [ebp - 80]
    mov eax, DWORD PTR [ebp - 84]
    sar eax, 1
    mov ecx, DWORD PTR [ebp + 24]
    sub ecx, eax
    push ecx
    mov eax, DWORD PTR [ebp - 80]
    sar eax, 1
    mov ecx, DWORD PTR [ebp + 20]
    sub ecx, eax
    push ecx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

L_ch_imp_sparks:
    mov eax, DWORD PTR [ebp - 92]
    cmp eax, 3
    jl L_churr_ret
    cmp eax, 11
    jg L_churr_ret

    mov ecx, 72
    cmp eax, 6
    jg L_ch_glow_r_ok
    mov ecx, 58
L_ch_glow_r_ok:
    push (255 | (210 << 8) | (40 << 16))
    push 2
    push ecx
    push ecx
    push DWORD PTR [ebp + 24]
    push DWORD PTR [ebp + 20]
    push DWORD PTR [ebp + 8]
    call L_draw_ring
    add esp, 28

    mov edi, 68
    test DWORD PTR [ebp - 92], 1
    jnz L_ch_sdist_ok
    mov edi, 55
L_ch_sdist_ok:
    mov DWORD PTR [ebp - 60], edi   # sDist
    xor ebx, ebx                    # a = 0..7
L_ch_sp_loop:
    cmp ebx, 8
    jge L_churr_ret
    mov DWORD PTR [ebp - 64], ebx
    fild DWORD PTR [ebp - 64]
    fmul DWORD PTR [L_f_0785398]
    fild DWORD PTR [ebp - 92]
    fmul DWORD PTR [L_f_025]
    faddp st(1), st(0)
    fsincos                         # st(0)=cos, st(1)=sin
    fimul DWORD PTR [ebp - 60]
    fiadd DWORD PTR [ebp + 20]
    fistp DWORD PTR [ebp - 72]      # sx
    fimul DWORD PTR [ebp - 60]
    fiadd DWORD PTR [ebp + 24]
    fistp DWORD PTR [ebp - 76]      # sy

    push (255 | (235 << 8) | (80 << 16))
    push 3
    push 3
    push DWORD PTR [ebp - 76]
    push DWORD PTR [ebp - 72]
    push DWORD PTR [ebp + 8]
    call L_draw_filled_circle
    add esp, 24

    inc ebx
    jmp L_ch_sp_loop

L_churr_ret:
    add esp, 96
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void render_attack_effect(HDC hdc)
# ==============================================================================
.globl _render_attack_effect
.def _render_attack_effect; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_attack_effect] Renderizador de efeitos visuais dos golpes em batalha (Churrascada, Fogo/Brasa, Agua, Planta, Eletrico, Fisico)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_attack_effect:
    push ebp
    mov ebp, esp
    push ebx                         #verifica-se se tem alguma animação ativa. caso contrario, encerra-se a funcao
    push esi
    push edi
    sub esp, 64
    # [ebp-16]=origin_cx, [ebp-20]=origin_cy, [ebp-24]=target_cx, [ebp-28]=target_cy
    # [ebp-32]=cur_cx, [ebp-36]=cur_cy, [ebp-40]=is_fire, [ebp-44]=ndx(f), [ebp-48]=ndy(f)
    # [ebp-52]=t(f), [ebp-56]=tmp_i, [ebp-60]=draw_w, [ebp-64]=draw_h

    cmp DWORD PTR [_g_ctx + CTX_anim_active], 0
    je L_rae_ret

    # Compute enemy & player centers from bg_type
    mov eax, DWORD PTR [_g_ctx + CTX_bg_type]
    mov ecx, 510
    mov edx, 22
    mov esi, 130
    mov edi, 160                    # registrador eax armazena o identificador de efeito, e CMP e JE seleciona o bloco responsavel pela animacao correspondente
    cmp eax, BG_FIELD
    jne L_rae_chk_for               # equivalente a logica switch-case em linguagem de alto nivel 
    mov ecx, 444
    mov edx, 63
    mov esi, 158
    mov edi, 152
    jmp L_rae_centers
L_rae_chk_for:
    cmp eax, BG_FOREST
    jne L_rae_chk_gym
    mov ecx, 468
    mov edx, 60
    mov esi, 180
    mov edi, 152
    jmp L_rae_centers
L_rae_chk_gym:
    cmp eax, BG_GYM
    jne L_rae_centers
    mov ecx, 495
    mov edx, 12
    mov esi, 130
    mov edi, 150

L_rae_centers:
    add ecx, 90                     # enemy_cx
    add edx, 90                     # enemy_cy
    add esi, 105                    # player_cx
    add edi, 105                    # player_cy

    cmp DWORD PTR [_g_ctx + CTX_anim_target], 1
    jne L_rae_enemy_atk
    lea eax, [esi + 40]
    mov DWORD PTR [ebp - 16], eax   # origin_cx
    lea eax, [edi - 25]
    mov DWORD PTR [ebp - 20], eax   # origin_cy
    mov DWORD PTR [ebp - 24], ecx   # target_cx
    mov DWORD PTR [ebp - 28], edx   # target_cy
    jmp L_rae_dispatch
L_rae_enemy_atk:
    lea eax, [ecx - 40]
    mov DWORD PTR [ebp - 16], eax
    lea eax, [edx + 25]
    mov DWORD PTR [ebp - 20], eax
    mov DWORD PTR [ebp - 24], esi
    mov DWORD PTR [ebp - 28], edi

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rae_dispatch] SUB-BLOCO [Combate -> Golpe de Fogo Especial]: Despacho do golpe Churrascada (lanca-chamas animado)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rae_dispatch:
    mov eax, DWORD PTR [_g_ctx + CTX_anim_effect]
    cmp eax, FX_CHURRASCADA
    jne L_rae_not_churr
    lea ecx, [_g_ctx + CTX_fx_churrascada]
    cmp DWORD PTR [_g_ctx + CTX_anim_target], 1
    je L_rae_call_churr
    lea ecx, [_g_ctx + CTX_fx_churrascada_rev]
L_rae_call_churr:
    push ecx
    push DWORD PTR [ebp - 28]
    push DWORD PTR [ebp - 24]
    push DWORD PTR [ebp - 20]
    push DWORD PTR [ebp - 16]
    push DWORD PTR [ebp + 8]
    call L_render_churrascada_flamethrower
    add esp, 24
    jmp L_rae_ret

L_rae_not_churr:
    mov DWORD PTR [ebp - 40], 0     # is_fire = 0
    cmp eax, FX_BRASA
    je L_rae_is_fire
    cmp eax, FX_FIRE
    je L_rae_is_fire
    cmp eax, FX_WATER
    je L_rae_water
    cmp eax, FX_GRASS
    je L_rae_grass
    cmp eax, FX_ELECTRIC
    je L_rae_elec
    cmp eax, FX_PHYSICAL
    je L_rae_phys
    jmp L_rae_ret

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rae_is_fire] SUB-BLOCO [Combate -> Golpe de Fogo]: Renderizacao de efeitos de Fogo e Brasa (FX_FIRE / FX_BRASA)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rae_is_fire:
    mov DWORD PTR [ebp - 40], 1
    lea esi, [_g_ctx + CTX_fx_brasa]
    cmp DWORD PTR [_g_ctx + CTX_anim_target], 1
    je L_rae_anim_ok
    lea esi, [_g_ctx + CTX_fx_brasa_rev]
    jmp L_rae_anim_ok
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rae_water] SUB-BLOCO [Combate -> Golpe de Agua]: Seleciona sprites animados do efeito FX_WATER
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rae_water:
    lea esi, [_g_ctx + CTX_fx_water]
    jmp L_rae_anim_ok
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rae_grass] SUB-BLOCO [Combate -> Golpe de Planta]: Seleciona sprites animados do efeito FX_GRASS
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rae_grass:
    lea esi, [_g_ctx + CTX_fx_grass]
    jmp L_rae_anim_ok
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rae_elec] SUB-BLOCO [Combate -> Golpe Eletrico]: Seleciona sprites animados do efeito FX_ELECTRIC
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rae_elec:
    lea esi, [_g_ctx + CTX_fx_electric]
    jmp L_rae_anim_ok
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rae_phys] SUB-BLOCO [Combate -> Golpe Fisico]: Seleciona sprites animados do efeito FX_PHYSICAL
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rae_phys:
    lea esi, [_g_ctx + CTX_fx_physical]

L_rae_anim_ok:
    mov ebx, DWORD PTR [_g_ctx + CTX_anim_frame]
    test ebx, ebx
    js L_rae_ret
    cmp ebx, DWORD PTR [esi + FXANIM_NUM_FRAMES]
    jge L_rae_ret

    mov eax, DWORD PTR [esi + FXANIM_FRAMES + ebx * 4]
    test eax, eax
    jz L_rae_ret
    cmp DWORD PTR [esi + FXANIM_FRAME_W + ebx * 4], 0
    jle L_rae_ret
    cmp DWORD PTR [esi + FXANIM_FRAME_H + ebx * 4], 0
    jle L_rae_ret

    mov eax, DWORD PTR [ebp - 24]
    mov DWORD PTR [ebp - 32], eax   # cur_cx = target_cx
    mov eax, DWORD PTR [ebp - 28]
    mov DWORD PTR [ebp - 36], eax   # cur_cy = target_cy

    cmp DWORD PTR [ebp - 40], 0
    je L_rae_draw_frame

    # Fire projectile trajectory
    mov eax, DWORD PTR [L_f_1]
    cmp ebx, 0
    jne L_rae_ft1
    mov eax, DWORD PTR [L_f_015]
    jmp L_rae_ft_ok
L_rae_ft1:
    cmp ebx, 1
    jne L_rae_ft2
    mov eax, DWORD PTR [L_f_052]
    jmp L_rae_ft_ok
L_rae_ft2:
    cmp ebx, 2
    jne L_rae_ft_ok
    mov eax, DWORD PTR [L_f_088]
L_rae_ft_ok:
    mov DWORD PTR [ebp - 52], eax

    # utilizamos unidade de ponto flutuante x87 do processador 
    mov eax, DWORD PTR [ebp - 24]
    sub eax, DWORD PTR [ebp - 16]
    mov DWORD PTR [ebp - 56], eax
    fild DWORD PTR [ebp - 56]      # valores inteiros 
    fmul DWORD PTR [ebp - 52]      # realizar a mult 
    fiadd DWORD PTR [ebp - 16]     # somar a posicao inicial 
    fistp DWORD PTR [ebp - 32]      # cur_cx    #converter o resultado em uma coordenada

    mov eax, DWORD PTR [ebp - 28]
    sub eax, DWORD PTR [ebp - 20]
    mov DWORD PTR [ebp - 56], eax
    fild DWORD PTR [ebp - 56]
    fmul DWORD PTR [ebp - 52]
    fiadd DWORD PTR [ebp - 20]
    fistp DWORD PTR [ebp - 36]      # cur_cy

    cmp ebx, 2
    jg L_rae_fire_impact

    # Tail sparks (s = 1..4)
    mov eax, DWORD PTR [ebp - 24]
    sub eax, DWORD PTR [ebp - 16]
    mov DWORD PTR [ebp - 56], eax
    fild DWORD PTR [ebp - 56]
    fst DWORD PTR [ebp - 44]
    fmul st(0), st(0)

    mov eax, DWORD PTR [ebp - 28]
    sub eax, DWORD PTR [ebp - 20]
    mov DWORD PTR [ebp - 56], eax
    fild DWORD PTR [ebp - 56]
    fst DWORD PTR [ebp - 48]
    fmul st(0), st(0)
    faddp st(1), st(0)
    fsqrt
    fld1
    fucomip st(0), st(1)
    ja L_rae_pop_dlen
    fld DWORD PTR [ebp - 44]
    fdiv st(0), st(1)
    fstp DWORD PTR [ebp - 44]       # ndx
    fld DWORD PTR [ebp - 48]
    fdiv st(0), st(1)
    fstp DWORD PTR [ebp - 48]       # ndy
    fstp st(0)

    mov edi, 1                      # s = 1..4
L_rae_sp_loop:
    cmp edi, 4
    jg L_rae_draw_frame
    imul eax, edi, 14
    mov DWORD PTR [ebp - 56], eax
    fild DWORD PTR [ebp - 56]
    fmul DWORD PTR [ebp - 44]
    fistp DWORD PTR [ebp - 56]
    mov ecx, DWORD PTR [ebp - 32]
    sub ecx, DWORD PTR [ebp - 56]
    mov eax, 5
    test edi, 1
    jnz L_rae_spx
    mov eax, -4
L_rae_spx:
    add ecx, eax                    # spx

    imul eax, edi, 14
    mov DWORD PTR [ebp - 56], eax
    fild DWORD PTR [ebp - 56]
    fmul DWORD PTR [ebp - 48]
    fistp DWORD PTR [ebp - 56]
    mov edx, DWORD PTR [ebp - 36]
    sub edx, DWORD PTR [ebp - 56]
    mov eax, -4
    test edi, 1
    jnz L_rae_spy
    mov eax, 4
L_rae_spy:
    add edx, eax                    # spy

    mov eax, (255 | (245 << 8) | (120 << 16))
    push 4
    cmp edi, 2
    jle L_rae_sp_draw
    pop eax
    mov eax, (255 | (130 << 8) | (20 << 16))
    push 3
L_rae_sp_draw:
    pop DWORD PTR [ebp - 56]        # srad
    push eax                        # col
    push DWORD PTR [ebp - 56]
    push DWORD PTR [ebp - 56]
    push edx
    push ecx
    push DWORD PTR [ebp + 8]
    call L_draw_filled_circle
    add esp, 24

    inc edi
    jmp L_rae_sp_loop

L_rae_pop_dlen:
    fstp st(0)
    jmp L_rae_draw_frame

L_rae_fire_impact:
    cmp ebx, 3
    je L_rae_imp_ring
    cmp ebx, 4
    jne L_rae_draw_frame
L_rae_imp_ring:
    mov ecx, 48
    cmp ebx, 3
    jne L_rae_imp_r_ok
    mov ecx, 38
L_rae_imp_r_ok:
    push (255 | (210 << 8) | (50 << 16))
    push 2
    push ecx
    push ecx
    push DWORD PTR [ebp - 28]
    push DWORD PTR [ebp - 24]
    push DWORD PTR [ebp + 8]
    call L_draw_ring
    add esp, 28

L_rae_draw_frame:
    mov ecx, DWORD PTR [esi + FXANIM_FRAME_W + ebx * 4]
    mov edx, DWORD PTR [esi + FXANIM_FRAME_H + ebx * 4]
    mov DWORD PTR [ebp - 56], ecx
    fild DWORD PTR [ebp - 56]
    fmul DWORD PTR [L_f_135]
    fistp DWORD PTR [ebp - 60]      # draw_w
    mov DWORD PTR [ebp - 56], edx
    fild DWORD PTR [ebp - 56]
    fmul DWORD PTR [L_f_135]
    fistp DWORD PTR [ebp - 64]      # draw_h

    push edx
    push ecx
    push DWORD PTR [esi + FXANIM_FRAMES + ebx * 4]
    push DWORD PTR [ebp - 64]
    push DWORD PTR [ebp - 60]
    mov eax, DWORD PTR [ebp - 64]
    sar eax, 1      # calcular a metade das dimensoes da imagem atraves do deslcoamento de bits 
    mov ecx, DWORD PTR [ebp - 36]
    sub ecx, eax
    push ecx
    mov eax, DWORD PTR [ebp - 60]
    sar eax, 1
    mov ecx, DWORD PTR [ebp - 32]
    sub ecx, eax
    push ecx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

L_rae_ret:
    add esp, 64
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void render_capture_effect(HDC hdc)
# ==============================================================================
.globl _render_capture_effect
.def _render_capture_effect; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_capture_effect] Renderizador completo das 9 fases visuais de captura com Pokebola (usa coprocessador x87)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_capture_effect:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 112
    # [ebp-16]=enemy_x, [ebp-20]=enemy_y, [ebp-24]=enemy_cx, [ebp-28]=enemy_cy
    # [ebp-32]=t/p(f), [ebp-36]=tmp_i, [ebp-40]=x1, [ebp-44]=y1, [ebp-48]=x2, [ebp-52]=y2
    # [ebp-56]=alpha, [ebp-60]=rim_alpha, [ebp-64]=jx, [ebp-68]=jy
    # [ebp-72]=cos_r(f), [ebp-76]=sin_r(f), [ebp-100]=pts[3](24 B), [ebp-104]=redCore, [ebp-108]=redMid

    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    je L_rce_ret

    mov eax, DWORD PTR [_g_ctx + CTX_bg_type]
    mov ecx, 510
    mov edx, 22
    cmp eax, BG_FIELD
    jne L_rce_chk_for
    mov ecx, 444
    mov edx, 63
    jmp L_rce_pos_ok
L_rce_chk_for:
    cmp eax, BG_FOREST
    jne L_rce_chk_gym
    mov ecx, 468
    mov edx, 60
    jmp L_rce_pos_ok
L_rce_chk_gym:
    cmp eax, BG_GYM
    jne L_rce_pos_ok
    mov ecx, 495
    mov edx, 12

L_rce_pos_ok:
    mov DWORD PTR [ebp - 16], ecx   # enemy_x
    mov DWORD PTR [ebp - 20], edx   # enemy_y
    add ecx, 90
    add edx, 90
    mov DWORD PTR [ebp - 24], ecx   # enemy_cx
    mov DWORD PTR [ebp - 28], edx   # enemy_cy


    #utiliza as instrucoes cmp e je para identificar a fase atual e direcionar a execucao p o bloco correspondente 
    # arremesso - fpu x87 para calculos em ponto flutuante 
    mov esi, DWORD PTR [ebp + 8]    # hdc
    mov eax, DWORD PTR [_g_ctx + CTX_capture_phase]

    cmp eax, CAP_PHASE_THROW
    je L_rce_throw
    cmp eax, CAP_PHASE_BEAM_EXTEND
    je L_rce_beam_ext
    cmp eax, CAP_PHASE_SILHOUETTE_DISSOLVE
    je L_rce_dissolve
    cmp eax, CAP_PHASE_BEAM_RETRACT
    je L_rce_retract
    cmp eax, CAP_PHASE_CLOSE
    je L_rce_close
    cmp eax, CAP_PHASE_WOBBLE
    je L_rce_wobble
    cmp eax, CAP_PHASE_SUCCESS
    je L_rce_success
    cmp eax, CAP_PHASE_FAIL_RED_BEAM
    je L_rce_fail_beam
    cmp eax, CAP_PHASE_FAIL_SHATTER
    je L_rce_fail_shatter
    jmp L_rce_ret

# --- CAP_PHASE_THROW ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_throw] SUB-BLOCO [Captura Fase 1]: Arremesso parabolico da Pokebola (calculo em ponto flutuante x87)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_throw:
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fdiv DWORD PTR [L_f_24]
    fld1
    fucomip st(0), st(1)
    jae L_rce_th_t_ok
    fstp st(0)
    fld1
L_rce_th_t_ok:
    fstp DWORD PTR [ebp - 32]       # t

    # cur_x = 150 + 290 * t
    mov DWORD PTR [ebp - 36], 290
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    mov DWORD PTR [ebp - 36], 150
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 40]      # cur_x

    # cur_ground_y = 310 - 40 * t
    mov DWORD PTR [ebp - 36], -40
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    mov DWORD PTR [ebp - 36], 310
    fiadd DWORD PTR [ebp - 36]
    fist DWORD PTR [ebp - 48]       # cur_ground_y
    fld DWORD PTR [ebp - 32]
    fmul DWORD PTR [L_f_314159265]
    fsin         # trajetoria em arco 
    fmul DWORD PTR [L_f_85]
    fsubp st(1), st(0)
    fistp DWORD PTR [ebp - 44]      # cur_y

    push 85
    push 6
    push 18
    mov eax, DWORD PTR [ebp - 48]
    add eax, 14
    push eax
    push DWORD PTR [ebp - 40]
    push esi
    call _draw_contact_shadow
    add esp, 24

    # 3 trail sparks
    mov ebx, 1
L_rce_th_sp:
    cmp ebx, 3
    jg L_rce_th_box
    mov DWORD PTR [ebp - 36], ebx
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [L_f_005]
    fld DWORD PTR [ebp - 32]
    fsubrp st(1), st(0)             # trail_t = t - k*0.05
    fldz
    fucomip st(0), st(1)
    jae L_rce_th_sp_pop

    fst DWORD PTR [ebp - 64]        # trail_t
    mov DWORD PTR [ebp - 36], 290
    fimul DWORD PTR [ebp - 36]
    mov DWORD PTR [ebp - 36], 150
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 52]      # tx

    mov DWORD PTR [ebp - 36], -40
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 64]
    mov DWORD PTR [ebp - 36], 310
    fiadd DWORD PTR [ebp - 36]
    fld DWORD PTR [ebp - 64]
    fmul DWORD PTR [L_f_314159265]
    fsin
    fmul DWORD PTR [L_f_85]
    fsubp st(1), st(0)
    fistp DWORD PTR [ebp - 56]      # ty

    mov eax, 4
    sub eax, ebx
    cmp eax, 1
    jge L_rce_th_r_ok
    mov eax, 1
L_rce_th_r_ok:
    push (60 | (200 << 8) | (255 << 16))
    push eax
    push eax
    push DWORD PTR [ebp - 56]
    push DWORD PTR [ebp - 52]
    push esi
    call L_draw_filled_circle
    add esp, 24
    jmp L_rce_th_sp_next
L_rce_th_sp_pop:
    fstp st(0)
L_rce_th_sp_next:
    inc ebx
    jmp L_rce_th_sp

L_rce_th_box:
    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites]
    test eax, eax
    jz L_rce_ret
    push DWORD PTR [_g_ctx + CTX_capture_h]
    push DWORD PTR [_g_ctx + CTX_capture_w]
    push eax
    push 52
    push 52
    mov ecx, DWORD PTR [ebp - 44]
    sub ecx, 26
    push ecx
    mov ecx, DWORD PTR [ebp - 40]
    sub ecx, 26
    push ecx
    push esi
    call _draw_alpha_bitmap
    add esp, 32
    jmp L_rce_ret

# --- CAP_PHASE_BEAM_EXTEND ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_beam_ext] SUB-BLOCO [Captura Fase 2]: Abertura da Pokebola e expansao do feixe de luz
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_beam_ext:
    push 120
    push 7
    push 22
    push 286                        # 270 + 16
    push 440
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites + 4]
    test eax, eax
    jz L_rce_be_beam
    push DWORD PTR [_g_ctx + CTX_capture_h + 4]
    push DWORD PTR [_g_ctx + CTX_capture_w + 4]
    push eax
    push 52
    push 52
    push 244                        # 270 - 26
    push 414                        # 440 - 26
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rce_be_beam:
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fdiv DWORD PTR [L_f_18]
    fld1
    fucomip st(0), st(1)
    jae L_rce_be_p_ok
    fstp st(0)
    fld1
L_rce_be_p_ok:
    fstp DWORD PTR [ebp - 32]       # p

    mov eax, DWORD PTR [ebp - 24]
    sub eax, 440
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    mov DWORD PTR [ebp - 36], 440
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 40]      # tip_x

    mov eax, DWORD PTR [ebp - 28]
    sub eax, 258
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    mov DWORD PTR [ebp - 36], 258
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 44]      # tip_y

    # 3-layer blue beam (emitter = 440, 258)
    push (25 | (120 << 8) | (230 << 16))
    push 14
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    push (70 | (215 << 8) | (255 << 16))
    push 7
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    push (240 | (255 << 8) | (255 << 16))
    push 3
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    push (110 | (235 << 8) | (255 << 16))
    push 4
    push 8
    push 258
    push 440
    push esi
    call L_draw_filled_circle
    add esp, 24

    # 4 energy wave dots
    xor ebx, ebx
L_rce_be_dots:
    cmp ebx, 4
    jge L_rce_be_dome
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_012]
    mov DWORD PTR [ebp - 36], ebx
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [L_f_025]
    faddp st(1), st(0)
    call L_fmod1
    fld DWORD PTR [ebp - 32]
    fucomip st(0), st(1)
    jb L_rce_be_dot_pop

    fstp DWORD PTR [ebp - 64]       # flow_t
    mov eax, DWORD PTR [ebp - 24]
    sub eax, 440
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 64]
    mov DWORD PTR [ebp - 36], 440
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 48]

    mov eax, DWORD PTR [ebp - 28]
    sub eax, 258
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 64]
    mov DWORD PTR [ebp - 36], 258
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 52]

    push (210 | (250 << 8) | (255 << 16))
    push 3
    push 3
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push esi
    call L_draw_filled_circle
    add esp, 24
    jmp L_rce_be_dot_next
L_rce_be_dot_pop:
    fstp st(0)
L_rce_be_dot_next:
    inc ebx
    jmp L_rce_be_dots

L_rce_be_dome:
    fld DWORD PTR [ebp - 32]
    fld DWORD PTR [L_f_060]
    fucomip st(0), st(1)
    ja L_rce_be_dome_pop
    fsub DWORD PTR [L_f_060]
    fdiv DWORD PTR [L_f_040]
    fmul DWORD PTR [L_f_92]
    fistp DWORD PTR [ebp - 36]
    push (70 | (220 << 8) | (255 << 16))
    push 3
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 28]
    push DWORD PTR [ebp - 24]
    push esi
    call L_draw_ring
    add esp, 28
    jmp L_rce_ret
L_rce_be_dome_pop:
    fstp st(0)
    jmp L_rce_ret

# --- CAP_PHASE_SILHOUETTE_DISSOLVE ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_dissolve] SUB-BLOCO [Captura Fase 3]: Dissolucao da silhueta do Lolomon sendo absorvido
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_dissolve:
    push 120
    push 7
    push 22
    push 286
    push 440
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites + 4]
    test eax, eax
    jz L_rce_dis_beam
    push DWORD PTR [_g_ctx + CTX_capture_h + 4]
    push DWORD PTR [_g_ctx + CTX_capture_w + 4]
    push eax
    push 52
    push 52
    push 244
    push 414
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rce_dis_beam:
    push (25 | (120 << 8) | (230 << 16))
    push 12
    push DWORD PTR [ebp - 28]
    push DWORD PTR [ebp - 24]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    push (70 | (215 << 8) | (255 << 16))
    push 6
    push DWORD PTR [ebp - 28]
    push DWORD PTR [ebp - 24]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    push (240 | (255 << 8) | (255 << 16))
    push 2
    push DWORD PTR [ebp - 28]
    push DWORD PTR [ebp - 24]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    push (140 | (240 << 8) | (255 << 16))
    push 5
    push 9
    push 258
    push 440
    push esi
    call L_draw_filled_circle
    add esp, 24

    # Pulsing energy domes
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_040]
    fsin
    fmul DWORD PTR [L_f_6]
    mov DWORD PTR [ebp - 36], 90
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 36]
    push (50 | (180 << 8) | (255 << 16))
    push 3
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 28]
    push DWORD PTR [ebp - 24]
    push esi
    call L_draw_ring
    add esp, 28

    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_035]
    fcos
    fmul DWORD PTR [L_f_6]
    mov DWORD PTR [ebp - 36], 82
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 36]
    push (140 | (240 << 8) | (255 << 16))
    push 2
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 28]
    push DWORD PTR [ebp - 24]
    push esi
    call L_draw_ring
    add esp, 28

    # diss = min(timer / 34.0, 1.0)
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fdiv DWORD PTR [L_f_34]
    fld1
    fucomip st(0), st(1)
    jae L_rce_dis_ok
    fstp st(0)
    fld1
L_rce_dis_ok:
    fst DWORD PTR [ebp - 32]
    fmul DWORD PTR [L_f_090]
    fld1
    fsubrp st(1), st(0)
    fmul DWORD PTR [L_f_255]
    fistp DWORD PTR [ebp - 56]      # alpha

    fld DWORD PTR [ebp - 32]
    fmul DWORD PTR [L_f_085]
    fld1
    fsubrp st(1), st(0)
    fmul DWORD PTR [L_f_150f]
    fistp DWORD PTR [ebp - 60]      # rim_alpha

    # Cyan outline silhouette
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan]
    test eax, eax
    jz L_rce_dis_black
    cmp DWORD PTR [ebp - 60], 5
    jle L_rce_dis_black

    push DWORD PTR [ebp - 60]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push eax
    push 180
    push 180
    push DWORD PTR [ebp - 20]
    mov ecx, DWORD PTR [ebp - 16]
    sub ecx, 2
    push ecx
    push esi
    call _draw_alpha_bitmap_with_opacity
    add esp, 36

    push DWORD PTR [ebp - 60]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan]
    push 180
    push 180
    push DWORD PTR [ebp - 20]
    mov ecx, DWORD PTR [ebp - 16]
    add ecx, 2
    push ecx
    push esi
    call _draw_alpha_bitmap_with_opacity
    add esp, 36

    push DWORD PTR [ebp - 60]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan]
    push 180
    push 180
    mov ecx, DWORD PTR [ebp - 20]
    sub ecx, 2
    push ecx
    push DWORD PTR [ebp - 16]
    push esi
    call _draw_alpha_bitmap_with_opacity
    add esp, 36

    push DWORD PTR [ebp - 60]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push DWORD PTR [_g_ctx + CTX_enemy_silhouette_cyan]
    push 180
    push 180
    mov ecx, DWORD PTR [ebp - 20]
    add ecx, 2
    push ecx
    push DWORD PTR [ebp - 16]
    push esi
    call _draw_alpha_bitmap_with_opacity
    add esp, 36

L_rce_dis_black:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_silhouette_black]
    test eax, eax
    jz L_rce_dis_scan
    cmp DWORD PTR [ebp - 56], 5
    jle L_rce_dis_scan
    push DWORD PTR [ebp - 56]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push eax
    push 180
    push 180
    push DWORD PTR [ebp - 20]
    push DWORD PTR [ebp - 16]
    push esi
    call _draw_alpha_bitmap_with_opacity
    add esp, 36

L_rce_dis_scan:
    # 3 digital scan lines
    xor ebx, ebx
L_rce_scan_loop:
    cmp ebx, 3
    jge L_rce_dis_part
    imul eax, DWORD PTR [_g_ctx + CTX_capture_timer], 9
    imul edx, ebx, 45
    add eax, edx
    xor edx, edx
    mov ecx, 150                    # enemy_h - 30
    div ecx
    add edx, DWORD PTR [ebp - 20]
    add edx, 15                     # sly

    push (130 | (235 << 8) | (255 << 16))
    push 2
    push edx
    mov ecx, DWORD PTR [ebp - 16]
    add ecx, 160
    push ecx
    push edx
    mov ecx, DWORD PTR [ebp - 16]
    add ecx, 20
    push ecx
    push esi
    call L_draw_line_pen
    add esp, 28
    inc ebx
    jmp L_rce_scan_loop

L_rce_dis_part:
    # 28 dissolving particles
    xor ebx, ebx
L_rce_part_loop:
    cmp ebx, 28
    jge L_rce_dis_flow

    # p_age = fmod(timer * 0.05 + sp * 0.07, 1.0)
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_005]
    mov DWORD PTR [ebp - 36], ebx
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [L_f_007]
    faddp st(1), st(0)
    call L_fmod1
    fst DWORD PTR [ebp - 64]        # p_age

    # sin(p_age * 6.28 + sp) * 9.0
    fmul DWORD PTR [L_f_628]
    fiadd DWORD PTR [ebp - 36]
    fsin
    fmul DWORD PTR [L_f_9]
    fistp DWORD PTR [ebp - 40]      # dx_sin

    imul eax, ebx, 47
    add eax, 19
    xor edx, edx
    mov ecx, 150
    div ecx
    add edx, 15
    add edx, DWORD PTR [ebp - 16]
    add edx, DWORD PTR [ebp - 40]
    mov DWORD PTR [ebp - 48], edx   # px

    fld DWORD PTR [ebp - 64]
    fmul DWORD PTR [L_f_60]
    fistp DWORD PTR [ebp - 44]      # dy_up
    imul eax, ebx, 61
    add eax, 11
    xor edx, edx
    mov ecx, 150
    div ecx
    add edx, 15
    add edx, DWORD PTR [ebp - 20]
    sub edx, DWORD PTR [ebp - 44]
    mov DWORD PTR [ebp - 52], edx   # py

    mov eax, ebx
    xor edx, edx
    mov ecx, 3
    div ecx
    mov ecx, (70 | (220 << 8) | (255 << 16))
    test edx, edx
    jnz L_rce_pcol_ok
    mov ecx, (230 | (255 << 8) | (255 << 16))
L_rce_pcol_ok:
    mov eax, 2
    test ebx, 3
    jnz L_rce_psz_ok
    mov eax, 3
L_rce_psz_ok:
    push ecx
    push eax
    push eax
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push esi
    call L_draw_filled_circle
    add esp, 24

    inc ebx
    jmp L_rce_part_loop

L_rce_dis_flow:
    xor ebx, ebx
L_rce_fl_loop:
    cmp ebx, 6
    jge L_rce_ret
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_007]
    mov DWORD PTR [ebp - 36], ebx
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [L_f_016]
    faddp st(1), st(0)
    call L_fmod1
    fstp DWORD PTR [ebp - 64]

    mov eax, 440
    sub eax, DWORD PTR [ebp - 24]
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 64]
    fiadd DWORD PTR [ebp - 24]
    fistp DWORD PTR [ebp - 48]

    mov eax, 258
    sub eax, DWORD PTR [ebp - 28]
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 64]
    fiadd DWORD PTR [ebp - 28]
    fistp DWORD PTR [ebp - 52]

    push (180 | (245 << 8) | (255 << 16))
    push 3
    push 3
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push esi
    call L_draw_filled_circle
    add esp, 24

    inc ebx
    jmp L_rce_fl_loop

# --- CAP_PHASE_BEAM_RETRACT ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_retract] SUB-BLOCO [Captura Fase 4]: Retracao do feixe para dentro da Pokebola
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_retract:
    push 120
    push 7
    push 22
    push 286
    push 440
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites + 4]
    test eax, eax
    jz L_rce_ret_beam
    push DWORD PTR [_g_ctx + CTX_capture_h + 4]
    push DWORD PTR [_g_ctx + CTX_capture_w + 4]
    push eax
    push 52
    push 52
    push 244
    push 414
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rce_ret_beam:
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fdiv DWORD PTR [L_f_18]
    fld1
    fucomip st(0), st(1)
    jae L_rce_ret_p_ok
    fstp st(0)
    fld1
L_rce_ret_p_ok:
    fstp DWORD PTR [ebp - 32]

    mov eax, 440
    sub eax, DWORD PTR [ebp - 24]
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    fiadd DWORD PTR [ebp - 24]
    fistp DWORD PTR [ebp - 40]      # far_x

    mov eax, 258
    sub eax, DWORD PTR [ebp - 28]
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    fiadd DWORD PTR [ebp - 28]
    fistp DWORD PTR [ebp - 44]      # far_y

    push (25 | (120 << 8) | (230 << 16))
    push 10
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    push (70 | (215 << 8) | (255 << 16))
    push 5
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    push (240 | (255 << 8) | (255 << 16))
    push 2
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push 258
    push 440
    push esi
    call L_draw_line_pen
    add esp, 28

    # Vortex ring
    mov DWORD PTR [ebp - 36], 8
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    fistp DWORD PTR [ebp - 36]
    mov eax, 14
    sub eax, DWORD PTR [ebp - 36]
    cmp eax, 4
    jge L_rce_vort_ok
    mov eax, 4
L_rce_vort_ok:
    mov edx, eax
    sar edx, 1
    push (120 | (240 << 8) | (255 << 16))
    push 2
    push edx
    push eax
    push 258
    push 440
    push esi
    call L_draw_ring
    add esp, 28

    # 5 sucked particles
    xor ebx, ebx
L_rce_ret_fl:
    cmp ebx, 5
    jge L_rce_ret
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_012]
    mov DWORD PTR [ebp - 36], ebx
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [L_f_020]
    faddp st(1), st(0)
    call L_fmod1
    fstp DWORD PTR [ebp - 64]

    mov eax, 440
    sub eax, DWORD PTR [ebp - 40]
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 64]
    fiadd DWORD PTR [ebp - 40]
    fistp DWORD PTR [ebp - 48]

    mov eax, 258
    sub eax, DWORD PTR [ebp - 44]
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 64]
    fiadd DWORD PTR [ebp - 44]
    fistp DWORD PTR [ebp - 52]

    push (190 | (250 << 8) | (255 << 16))
    push 2
    push 2
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push esi
    call L_draw_filled_circle
    add esp, 24

    inc ebx
    jmp L_rce_ret_fl

# --- CAP_PHASE_CLOSE ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_close] SUB-BLOCO [Captura Fase 5]: Fechamento da Pokebola e queda no chao
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_close:
    push 120
    push 7
    push 22
    push 286
    push 440
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites]
    test eax, eax
    jz L_rce_cl_ring
    push DWORD PTR [_g_ctx + CTX_capture_h]
    push DWORD PTR [_g_ctx + CTX_capture_w]
    push eax
    push 52
    push 52
    push 244
    push 414
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rce_cl_ring:
    imul eax, DWORD PTR [_g_ctx + CTX_capture_timer], 5
    mov edx, eax
    sar edx, 1
    push (80 | (220 << 8) | (255 << 16))
    push 2
    push edx
    push eax
    push 270
    push 440
    push esi
    call L_draw_ring
    add esp, 28
    jmp L_rce_ret

# --- CAP_PHASE_WOBBLE ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_wobble] SUB-BLOCO [Captura Fase 6]: Balanco de suspense da Pokebola (3 oscilacoes)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_wobble:
    push 120
    push 7
    push 22
    push 286
    push 440
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_timer]
    xor edx, edx
    mov ecx, 24
    div ecx
    mov ebx, edx                    # sub = timer % 24

    xor edi, edi                    # sprite idx = 0
    cmp ebx, 6
    jge L_rce_wob_chk2
    mov edi, 2
    jmp L_rce_wob_draw
L_rce_wob_chk2:
    cmp ebx, 12
    jl L_rce_wob_draw
    cmp ebx, 18
    jge L_rce_wob_draw
    mov edi, 3

L_rce_wob_draw:
    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites + edi * 4]
    test eax, eax
    jz L_rce_wob_glow
    push DWORD PTR [_g_ctx + CTX_capture_h + edi * 4]
    push DWORD PTR [_g_ctx + CTX_capture_w + edi * 4]
    push eax
    push 52
    push 52
    push 244
    push 414
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rce_wob_glow:
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_025]
    fsin
    fmul DWORD PTR [L_f_2]
    mov DWORD PTR [ebp - 36], 4
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 36]
    push (90 | (220 << 8) | (255 << 16))
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 36]
    push 270
    push 440
    push esi
    call L_draw_filled_circle
    add esp, 24

    cmp ebx, 0
    je L_rce_wob_ring
    cmp ebx, 12
    jne L_rce_ret
L_rce_wob_ring:
    push (180 | (220 << 8) | (255 << 16))
    push 1
    push 9
    push 28
    push 285                        # 270 + 15
    push 440
    push esi
    call L_draw_ring
    add esp, 28
    jmp L_rce_ret

# --- CAP_PHASE_SUCCESS ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_success] SUB-BLOCO [Captura Fase 7]: Estrelas douradas e brilho de captura concluida com sucesso
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_success:
    push 120
    push 7
    push 22
    push 286
    push 440
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites + 16]
    test eax, eax
    jz L_rce_suc_sp
    push DWORD PTR [_g_ctx + CTX_capture_h + 16]
    push DWORD PTR [_g_ctx + CTX_capture_w + 16]
    push eax
    push 52
    push 52
    push 244
    push 414
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rce_suc_sp:
    xor ebx, ebx
L_rce_suc_loop:
    cmp ebx, 8
    jge L_rce_ret

    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_160]
    fadd DWORD PTR [L_f_22]
    fstp DWORD PTR [ebp - 32]       # dist

    mov DWORD PTR [ebp - 36], ebx
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [L_f_0785398]
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fmul DWORD PTR [L_f_008]
    faddp st(1), st(0)
    fsincos                         # st(0)=cos, st(1)=sin
    fmul DWORD PTR [ebp - 32]
    mov DWORD PTR [ebp - 36], 440
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 48]      # sx

    fmul DWORD PTR [ebp - 32]
    fmul DWORD PTR [L_f_070]
    mov DWORD PTR [ebp - 36], 270
    fiadd DWORD PTR [ebp - 36]
    fistp DWORD PTR [ebp - 52]      # sy

    mov ecx, (255 | (220 << 8) | (50 << 16))
    mov eax, 4
    test ebx, 1
    jz L_rce_suc_draw
    mov ecx, (80 | (235 << 8) | (255 << 16))
    mov eax, 3
L_rce_suc_draw:
    push ecx
    push eax
    push eax
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push esi
    call L_draw_filled_circle
    add esp, 24

    inc ebx
    jmp L_rce_suc_loop

# --- CAP_PHASE_FAIL_RED_BEAM ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_fail_beam] SUB-BLOCO [Captura Fase 8]: Feixe vermelho indicando escape do Lolomon
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_fail_beam:
    call _rand
    xor edx, edx
    mov ecx, 9
    div ecx
    sub edx, 4
    mov DWORD PTR [ebp - 64], edx   # jx

    call _rand
    xor edx, edx
    mov ecx, 5
    div ecx
    sub edx, 2
    mov DWORD PTR [ebp - 68], edx   # jy

    push 120
    push 7
    push 22
    push 286
    push 440
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites + 4]
    test eax, eax
    jz L_rce_fb_beam
    push DWORD PTR [_g_ctx + CTX_capture_h + 4]
    push DWORD PTR [_g_ctx + CTX_capture_w + 4]
    push eax
    push 52
    push 52
    mov ecx, 244
    add ecx, DWORD PTR [ebp - 68]
    push ecx
    mov ecx, 414
    add ecx, DWORD PTR [ebp - 64]
    push ecx
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rce_fb_beam:
    mov eax, 440
    add eax, DWORD PTR [ebp - 64]
    mov DWORD PTR [ebp - 40], eax   # box_emitter_x
    mov eax, 258
    add eax, DWORD PTR [ebp - 68]
    mov DWORD PTR [ebp - 44], eax   # box_emitter_y

    mov eax, DWORD PTR [_g_ctx + CTX_capture_timer]
    and eax, 3
    cmp eax, 2
    jl L_rce_fb_blink1
    mov DWORD PTR [ebp - 104], (255 | (30 << 8) | (40 << 16))
    mov DWORD PTR [ebp - 108], (220 | (20 << 8) | (30 << 16))
    jmp L_rce_fb_p
L_rce_fb_blink1:
    mov DWORD PTR [ebp - 104], (255 | (240 << 8) | (240 << 16))
    mov DWORD PTR [ebp - 108], (255 | (70 << 8) | (80 << 16))

L_rce_fb_p:
    mov eax, DWORD PTR [_g_ctx + CTX_capture_timer]
    cmp eax, 6
    jl L_rce_fb_pfrac
    mov eax, DWORD PTR [L_f_1]
    mov DWORD PTR [ebp - 32], eax
    jmp L_rce_fb_tip
L_rce_fb_pfrac:
    fild DWORD PTR [_g_ctx + CTX_capture_timer]
    fdiv DWORD PTR [L_f_6]
    fstp DWORD PTR [ebp - 32]

L_rce_fb_tip:
    mov eax, DWORD PTR [ebp - 24]
    sub eax, DWORD PTR [ebp - 40]
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    fiadd DWORD PTR [ebp - 40]
    fistp DWORD PTR [ebp - 48]      # cur_tip_x

    mov eax, DWORD PTR [ebp - 28]
    sub eax, DWORD PTR [ebp - 44]
    mov DWORD PTR [ebp - 36], eax
    fild DWORD PTR [ebp - 36]
    fmul DWORD PTR [ebp - 32]
    fiadd DWORD PTR [ebp - 44]
    fistp DWORD PTR [ebp - 52]      # cur_tip_y

    push (170 | (0 << 8) | (15 << 16))
    push 14
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push esi
    call L_draw_line_pen
    add esp, 28

    push DWORD PTR [ebp - 108]
    push 7
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push esi
    call L_draw_line_pen
    add esp, 28

    push DWORD PTR [ebp - 104]
    push 3
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push esi
    call L_draw_line_pen
    add esp, 28

    push DWORD PTR [ebp - 104]
    push 6
    push 10
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push esi
    call L_draw_filled_circle
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_timer]
    xor edx, edx
    mov ecx, 6
    div ecx
    lea eax, [edx * 4 + 10]
    mov edx, eax
    sar edx, 1
    push (255 | (40 << 8) | (40 << 16))
    push 2
    push edx
    push eax
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push esi
    call L_draw_ring
    add esp, 28
    jmp L_rce_ret

# --- CAP_PHASE_FAIL_SHATTER ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: L_rce_fail_shatter] SUB-BLOCO [Captura Fase 9]: Estilhacos da Pokebola quebrada quando falha a captura
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
L_rce_fail_shatter:
    push 120
    push 7
    push 22
    push 286
    push 440
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [_g_ctx + CTX_capture_sprites + 4]
    test eax, eax
    jz L_rce_fs_smoke
    push DWORD PTR [_g_ctx + CTX_capture_h + 4]
    push DWORD PTR [_g_ctx + CTX_capture_w + 4]
    push eax
    push 52
    push 52
    push 244
    push 414
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rce_fs_smoke:
    xor ebx, ebx
L_rce_sm_loop:
    cmp ebx, 3
    jge L_rce_fs_shards
    imul eax, ebx, 6
    add eax, 434                    # 440 + sm*6 - 6
    mov ecx, 258
    sub ecx, DWORD PTR [_g_ctx + CTX_capture_timer]
    imul edx, ebx, 4
    sub ecx, edx
    push (90 | (95 << 8) | (105 << 16))
    push 3
    push 4
    push ecx
    push eax
    push esi
    call L_draw_filled_circle
    add esp, 24
    inc ebx
    jmp L_rce_sm_loop

L_rce_fs_shards:
    xor ebx, ebx
L_rce_sh_loop:
    cmp ebx, DWORD PTR [_g_ctx + CTX_capture_shard_count]
    jge L_rce_fs_reconst

    imul edi, ebx, SHARD_SIZEOF
    lea edi, [_g_ctx + CTX_capture_shards + edi]

    # Physics update
    fld DWORD PTR [edi + SHARD_X]
    fadd DWORD PTR [edi + SHARD_VX]
    fstp DWORD PTR [edi + SHARD_X]

    fld DWORD PTR [edi + SHARD_Y]
    fadd DWORD PTR [edi + SHARD_VY]
    fstp DWORD PTR [edi + SHARD_Y]

    fld DWORD PTR [edi + SHARD_VY]
    fadd DWORD PTR [L_f_022]
    fstp DWORD PTR [edi + SHARD_VY]

    fld DWORD PTR [edi + SHARD_VX]
    fmul DWORD PTR [L_f_096]
    fstp DWORD PTR [edi + SHARD_VX]

    fld DWORD PTR [edi + SHARD_ROT]
    fadd DWORD PTR [edi + SHARD_VROT]
    fst DWORD PTR [edi + SHARD_ROT]

    fmul DWORD PTR [L_f_deg2rad]
    fsincos
    fstp DWORD PTR [ebp - 72]       # cos_r
    fstp DWORD PTR [ebp - 76]       # sin_r

    # pts[0]
    fild DWORD PTR [edi + SHARD_SIZE]
    fmul DWORD PTR [ebp - 72]
    fchs
    fadd DWORD PTR [edi + SHARD_X]
    fistp DWORD PTR [ebp - 100]

    fild DWORD PTR [edi + SHARD_SIZE]
    fmul DWORD PTR [ebp - 76]
    fchs
    fadd DWORD PTR [edi + SHARD_Y]
    fistp DWORD PTR [ebp - 96]

    # pts[1]
    fild DWORD PTR [edi + SHARD_SIZE]
    fmul DWORD PTR [L_f_150]
    fmul DWORD PTR [ebp - 72]
    fild DWORD PTR [edi + SHARD_SIZE]
    fmul DWORD PTR [L_f_050]
    fmul DWORD PTR [ebp - 76]
    fsubp st(1), st(0)
    fadd DWORD PTR [edi + SHARD_X]
    fistp DWORD PTR [ebp - 92]

    fild DWORD PTR [edi + SHARD_SIZE]
    fmul DWORD PTR [L_f_150]
    fmul DWORD PTR [ebp - 76]
    fild DWORD PTR [edi + SHARD_SIZE]
    fmul DWORD PTR [L_f_050]
    fmul DWORD PTR [ebp - 72]
    faddp st(1), st(0)
    fadd DWORD PTR [edi + SHARD_Y]
    fistp DWORD PTR [ebp - 88]

    # pts[2]
    fild DWORD PTR [edi + SHARD_SIZE]
    fmul DWORD PTR [L_f_050]
    fmul DWORD PTR [ebp - 76]
    fchs
    fadd DWORD PTR [edi + SHARD_X]
    fistp DWORD PTR [ebp - 84]

    fild DWORD PTR [edi + SHARD_SIZE]
    fmul DWORD PTR [L_f_050]
    fmul DWORD PTR [ebp - 72]
    fadd DWORD PTR [edi + SHARD_Y]
    fistp DWORD PTR [ebp - 80]

    # Color by i % 3
    mov eax, ebx
    xor edx, edx
    mov ecx, 3
    div ecx
    mov eax, (220 | (20 << 8) | (40 << 16))
    cmp edx, 0
    jne L_rce_shc1
    mov eax, (255 | (60 << 8) | (70 << 16))
    jmp L_rce_shc_ok
L_rce_shc1:
    cmp edx, 1
    jne L_rce_shc_ok
    mov eax, (255 | (130 << 8) | (40 << 16))
L_rce_shc_ok:
    push eax
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 48], eax
    push (255 | (230 << 8) | (200 << 16))
    push 1
    push PS_SOLID
    call _CreatePen@12
    mov DWORD PTR [ebp - 52], eax

    push DWORD PTR [ebp - 48]
    push esi
    call _SelectObject@8
    push DWORD PTR [ebp - 52]
    push esi
    call _SelectObject@8

    push 3
    lea eax, [ebp - 100]
    push eax
    push esi
    call _Polygon@12

    push DWORD PTR [ebp - 48]
    call _DeleteObject@4
    push DWORD PTR [ebp - 52]
    call _DeleteObject@4

    inc ebx
    jmp L_rce_sh_loop

L_rce_fs_reconst:
    mov eax, DWORD PTR [_g_ctx + CTX_capture_timer]
    cmp eax, 14
    jge L_rce_fs_fade

    mov ecx, DWORD PTR [_g_ctx + CTX_enemy_silhouette_red]
    test ecx, ecx
    jz L_rce_fs_arcs
    push 235
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push ecx
    push 180
    push 180
    push DWORD PTR [ebp - 20]
    push DWORD PTR [ebp - 16]
    push esi
    call _draw_alpha_bitmap_with_opacity
    add esp, 36

L_rce_fs_arcs:
    xor ebx, ebx
L_rce_arc_loop:
    cmp ebx, 4
    jge L_rce_ret
    call _rand
    xor edx, edx
    mov ecx, 180
    div ecx
    add edx, DWORD PTR [ebp - 16]
    mov DWORD PTR [ebp - 40], edx
    call _rand
    xor edx, edx
    mov ecx, 180
    div ecx
    add edx, DWORD PTR [ebp - 20]
    mov DWORD PTR [ebp - 44], edx
    call _rand
    xor edx, edx
    mov ecx, 30
    div ecx
    sub edx, 15
    add edx, DWORD PTR [ebp - 40]
    mov DWORD PTR [ebp - 48], edx
    call _rand
    xor edx, edx
    mov ecx, 30
    div ecx
    sub edx, 15
    add edx, DWORD PTR [ebp - 44]
    mov DWORD PTR [ebp - 52], edx

    push (255 | (120 << 8) | (100 << 16))
    push 2
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    push esi
    call L_draw_line_pen
    add esp, 28
    inc ebx
    jmp L_rce_arc_loop

L_rce_fs_fade:
    mov ecx, DWORD PTR [_g_ctx + CTX_enemy_sprite]
    test ecx, ecx
    jz L_rce_fs_fade2
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push ecx
    push 180
    push 180
    push DWORD PTR [ebp - 20]
    push DWORD PTR [ebp - 16]
    push esi
    call _draw_alpha_bitmap
    add esp, 32
L_rce_fs_fade2:
    mov eax, 23
    sub eax, DWORD PTR [_g_ctx + CTX_capture_timer]
    test eax, eax
    jle L_rce_ret
    imul eax, eax, 25
    mov ecx, DWORD PTR [_g_ctx + CTX_enemy_silhouette_red]
    test ecx, ecx
    jz L_rce_ret
    push eax
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push ecx
    push 180
    push 180
    push DWORD PTR [ebp - 20]
    push DWORD PTR [ebp - 16]
    push esi
    call _draw_alpha_bitmap_with_opacity
    add esp, 36

L_rce_ret:
    add esp, 112
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void render_scene(HDC hdc)
# ==============================================================================
.globl _render_scene
.def _render_scene; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_scene] Renderizador principal da cena de combate (cenario, sprites, HUDs, efeitos, captura e menus de luta)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_scene:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 240
    # [ebp-16]=enemy_x, [ebp-20]=enemy_y, [ebp-24]=enemy_sh_x, [ebp-28]=enemy_sh_y
    # [ebp-32]=enemy_sh_rx, [ebp-36]=enemy_sh_ry
    # [ebp-40]=player_x, [ebp-44]=player_y, [ebp-48]=player_sh_x, [ebp-52]=player_sh_y
    # [ebp-56]=enemy_shake_x, [ebp-60]=player_shake_x, [ebp-64]=enemy_vis, [ebp-68]=player_vis
    # [ebp-72..ebp-240] = scratch strings / RECTs / POINTs

    mov esi, DWORD PTR [ebp + 8]    # hdc

    # 1. Battle background
    mov eax, DWORD PTR [_g_ctx + CTX_bg_bitmap]
    test eax, eax
    jz L_rs_bg_fallback
    push esi
    call _CreateCompatibleDC@4
    mov ebx, eax
    push DWORD PTR [_g_ctx + CTX_bg_bitmap]
    push ebx
    call _SelectObject@8
    mov edi, eax
    push COLORONCOLOR
    push esi
    call _SetStretchBltMode@8
    push SRCCOPY
    push DWORD PTR [_g_ctx + CTX_bg_h]
    push DWORD PTR [_g_ctx + CTX_bg_w]
    push 0
    push 0
    push ebx
    push 420
    push WINDOW_WIDTH
    push 0
    push 0
    push esi
    call _StretchBlt@44
    push edi
    push ebx
    call _SelectObject@8
    push ebx
    call _DeleteDC@4
    jmp L_rs_platforms

L_rs_bg_fallback:
    push (175 | (215 << 8) | (245 << 16))
    push 420
    push WINDOW_WIDTH
    push 0
    push 0
    push esi
    call _draw_fill_rect
    add esp, 24

L_rs_platforms:
    # 2. Platform coordinates
    mov DWORD PTR [ebp - 16], 510
    mov DWORD PTR [ebp - 20], 22
    mov DWORD PTR [ebp - 24], 600
    mov DWORD PTR [ebp - 28], 190
    mov DWORD PTR [ebp - 32], 60
    mov DWORD PTR [ebp - 36], 14
    mov DWORD PTR [ebp - 40], 130
    mov DWORD PTR [ebp - 44], 160
    mov DWORD PTR [ebp - 48], 235
    mov DWORD PTR [ebp - 52], 360

    mov eax, DWORD PTR [_g_ctx + CTX_bg_type]
    cmp eax, BG_FIELD
    jne L_rs_bg_for
    mov DWORD PTR [ebp - 16], 444
    mov DWORD PTR [ebp - 20], 63
    mov DWORD PTR [ebp - 24], 534
    mov DWORD PTR [ebp - 28], 227
    mov DWORD PTR [ebp - 40], 158
    mov DWORD PTR [ebp - 44], 152
    mov DWORD PTR [ebp - 48], 263
    mov DWORD PTR [ebp - 52], 345
    jmp L_rs_shake
L_rs_bg_for:
    cmp eax, BG_FOREST
    jne L_rs_bg_gym
    mov DWORD PTR [ebp - 16], 468
    mov DWORD PTR [ebp - 20], 60
    mov DWORD PTR [ebp - 24], 558
    mov DWORD PTR [ebp - 28], 225
    mov DWORD PTR [ebp - 40], 180
    mov DWORD PTR [ebp - 44], 152
    mov DWORD PTR [ebp - 48], 285
    mov DWORD PTR [ebp - 52], 345
    jmp L_rs_shake
L_rs_bg_gym:
    cmp eax, BG_GYM
    jne L_rs_shake
    mov DWORD PTR [ebp - 16], 495
    mov DWORD PTR [ebp - 20], 12
    mov DWORD PTR [ebp - 24], 585
    mov DWORD PTR [ebp - 28], 172
    mov DWORD PTR [ebp - 32], 62
    mov DWORD PTR [ebp - 36], 15
    mov DWORD PTR [ebp - 40], 130
    mov DWORD PTR [ebp - 44], 150
    mov DWORD PTR [ebp - 48], 235
    mov DWORD PTR [ebp - 52], 350

L_rs_shake:
    mov DWORD PTR [ebp - 56], 0
    mov DWORD PTR [ebp - 60], 0
    mov DWORD PTR [ebp - 64], 1
    mov DWORD PTR [ebp - 68], 1

    mov eax, DWORD PTR [_g_ctx + CTX_shake_timer]
    test eax, eax
    jle L_rs_shadows
    mov edx, eax
    and edx, 3
    mov ecx, -8
    cmp edx, 2
    jge L_rs_sh_off_ok
    mov ecx, 8
L_rs_sh_off_ok:
    xor eax, eax
    test edx, edx
    setne al
    cmp DWORD PTR [_g_ctx + CTX_shake_target], 1
    jne L_rs_sh_chk2
    mov DWORD PTR [ebp - 56], ecx
    mov DWORD PTR [ebp - 64], eax
    jmp L_rs_shadows
L_rs_sh_chk2:
    cmp DWORD PTR [_g_ctx + CTX_shake_target], 2
    jne L_rs_shadows
    mov DWORD PTR [ebp - 60], ecx
    mov DWORD PTR [ebp - 68], eax

L_rs_shadows:
    # 3. Contact shadows
    push OFFSET _g_ctx + CTX_enemy
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz L_rs_sh_pl
    push 120
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 32]
    push DWORD PTR [ebp - 28]
    mov eax, DWORD PTR [ebp - 24]
    add eax, DWORD PTR [ebp - 56]
    push eax
    push esi
    call _draw_contact_shadow
    add esp, 24

L_rs_sh_pl:
    push OFFSET _g_ctx + CTX_player
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz L_rs_sprites
    push 130
    push 18
    push 75
    push DWORD PTR [ebp - 52]
    mov eax, DWORD PTR [ebp - 48]
    add eax, DWORD PTR [ebp - 60]
    push eax
    push esi
    call _draw_contact_shadow
    add esp, 24

L_rs_sprites:
    # 4. Enemy & Player sprites
    cmp DWORD PTR [ebp - 64], 0
    je L_rs_sp_pl
    cmp DWORD PTR [_g_ctx + CTX_capture_enemy_hidden], 0
    jne L_rs_sp_pl
    push OFFSET _g_ctx + CTX_enemy
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz L_rs_sp_pl

    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    je L_rs_draw_en
    mov eax, DWORD PTR [_g_ctx + CTX_capture_phase]
    cmp eax, CAP_PHASE_SILHOUETTE_DISSOLVE
    je L_rs_sp_pl
    cmp eax, CAP_PHASE_FAIL_SHATTER
    je L_rs_sp_pl

L_rs_draw_en:
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_h]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite_w]
    push DWORD PTR [_g_ctx + CTX_enemy_sprite]
    push 180
    push 180
    push DWORD PTR [ebp - 20]
    mov eax, DWORD PTR [ebp - 16]
    add eax, DWORD PTR [ebp - 56]
    push eax
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rs_sp_pl:
    cmp DWORD PTR [ebp - 68], 0
    je L_rs_vfx
    push OFFSET _g_ctx + CTX_player
    call _is_fainted
    add esp, 4
    test eax, eax
    jnz L_rs_vfx
    push DWORD PTR [_g_ctx + CTX_player_sprite_h]
    push DWORD PTR [_g_ctx + CTX_player_sprite_w]
    push DWORD PTR [_g_ctx + CTX_player_sprite]
    push 210
    push 210
    push DWORD PTR [ebp - 44]
    mov eax, DWORD PTR [ebp - 40]
    add eax, DWORD PTR [ebp - 60]
    push eax
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rs_vfx:
    # 5. Active attack & capture VFX
    push esi
    call _render_attack_effect
    add esp, 4

    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    je L_rs_huds
    push esi
    call _render_capture_effect
    add esp, 4

L_rs_huds:
    # 6. Status HUDs
    push 0
    push 30
    push 35
    push OFFSET _g_ctx + CTX_enemy
    push esi
    call _draw_status_hud
    add esp, 20

    push 1
    push 318
    push 470
    push OFFSET _g_ctx + CTX_player
    push esi
    call _draw_status_hud
    add esp, 20

    # 7. Bottom UI bar (y=420..600)
    mov eax, DWORD PTR [_g_ctx + CTX_ui_bar_bitmap]
    test eax, eax
    jz L_rs_bar_fb
    push esi
    call _CreateCompatibleDC@4
    mov ebx, eax
    push DWORD PTR [_g_ctx + CTX_ui_bar_bitmap]
    push ebx
    call _SelectObject@8
    mov edi, eax
    push COLORONCOLOR
    push esi
    call _SetStretchBltMode@8
    push SRCCOPY
    push DWORD PTR [_g_ctx + CTX_ui_bar_h]
    push DWORD PTR [_g_ctx + CTX_ui_bar_w]
    push 0
    push 0
    push ebx
    push 180
    push WINDOW_WIDTH
    push 420
    push 0
    push esi
    call _StretchBlt@44
    push edi
    push ebx
    call _SelectObject@8
    push ebx
    call _DeleteDC@4
    jmp L_rs_state

L_rs_bar_fb:
    push (30 | (32 << 8) | (40 << 16))
    push 180
    push WINDOW_WIDTH
    push 420
    push 0
    push esi
    call _draw_fill_rect
    add esp, 24

L_rs_state:
    # 8. State-dependent bottom bar UI
    cmp DWORD PTR [_g_ctx + CTX_capture_active], 0
    jne L_rs_st_capture

    mov eax, DWORD PTR [_g_ctx + CTX_state]
    cmp eax, GUI_STATE_INTRO
    je L_rs_st_intro
    cmp eax, GUI_STATE_MAIN_MENU
    je L_rs_st_main
    cmp eax, GUI_STATE_MOVE_SELECT
    je L_rs_st_moves
    cmp eax, GUI_STATE_BAG_MENU
    je L_rs_st_bag
    cmp eax, GUI_STATE_TEAM_MENU
    je L_rs_st_team
    cmp eax, GUI_STATE_MESSAGE
    je L_rs_st_msg
    cmp eax, GUI_STATE_BATTLE_OVER
    je L_rs_st_over
    jmp L_rs_done

# --- Capture Status Panel ---
L_rs_st_capture:
    lea ebx, [L_cap_title_def]      # cap_title
    lea edi, [L_cap_sub_dots]       # cap_sub
    mov eax, DWORD PTR [_g_ctx + CTX_capture_phase]
    cmp eax, CAP_PHASE_THROW
    jne L_rsc_2
    lea edi, [L_cap_sub_throw]
    jmp L_rsc_draw
L_rsc_2:
    cmp eax, CAP_PHASE_BEAM_EXTEND
    jne L_rsc_3
    lea edi, [L_cap_sub_ext]
    jmp L_rsc_draw
L_rsc_3:
    cmp eax, CAP_PHASE_SILHOUETTE_DISSOLVE
    jne L_rsc_4
    lea edi, [L_cap_sub_diss]
    jmp L_rsc_draw
L_rsc_4:
    cmp eax, CAP_PHASE_BEAM_RETRACT
    jne L_rsc_5
    lea edi, [L_cap_sub_ret]
    jmp L_rsc_draw
L_rsc_5:
    cmp eax, CAP_PHASE_CLOSE
    jne L_rsc_6
    lea edi, [L_cap_sub_close]
    jmp L_rsc_draw
L_rsc_6:
    cmp eax, CAP_PHASE_WOBBLE
    jne L_rsc_7
    mov ecx, DWORD PTR [_g_ctx + CTX_capture_timer]
    shr ecx, 3
    and ecx, 3
    lea edi, [L_cap_sub_wob0]
    cmp ecx, 0
    je L_rsc_draw
    lea edi, [L_cap_sub_wob1]
    cmp ecx, 1
    je L_rsc_draw
    lea edi, [L_cap_sub_wob2]
    cmp ecx, 2
    je L_rsc_draw
    lea edi, [L_cap_sub_wob3]
    jmp L_rsc_draw
L_rsc_7:
    cmp eax, CAP_PHASE_SUCCESS
    jne L_rsc_8
    lea ebx, [L_cap_title_ok]
    lea edi, [L_cap_sub_ok]
    jmp L_rsc_draw
L_rsc_8:
    cmp eax, CAP_PHASE_FAIL_RED_BEAM
    jne L_rsc_9
    lea ebx, [L_cap_title_fail1]
    lea edi, [L_cap_sub_fail1]
    jmp L_rsc_draw
L_rsc_9:
    cmp eax, CAP_PHASE_FAIL_SHATTER
    jne L_rsc_draw
    lea ebx, [L_cap_title_fail2]
    lea edi, [L_cap_sub_fail2]

L_rsc_draw:
    # Shadow + Title
    push (DT_LEFT | DT_TOP | DT_SINGLELINE)
    push ebx
    push (200 | (200 << 8) | (190 << 16))
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 30
    push 326
    push 468
    push 54
    push esi
    call _draw_text_rect
    add esp, 36

    mov eax, DWORD PTR [_g_ctx + CTX_capture_phase]
    mov ecx, (32 | (32 << 8) | (32 << 16))
    mov edx, (40 | (60 << 8) | (90 << 16))
    cmp eax, CAP_PHASE_FAIL_RED_BEAM
    je L_rsc_col_red
    cmp eax, CAP_PHASE_FAIL_SHATTER
    je L_rsc_col_red
    cmp eax, CAP_PHASE_SUCCESS
    jne L_rsc_col_ok
    mov ecx, (25 | (140 << 8) | (60 << 16))
    mov edx, (20 | (120 << 8) | (50 << 16))
    jmp L_rsc_col_ok
L_rsc_col_red:
    mov ecx, (220 | (30 << 8) | (30 << 16))
    mov edx, (190 | (20 << 8) | (20 << 16))
L_rsc_col_ok:
    push edx                        # save subColor
    push (DT_LEFT | DT_TOP | DT_SINGLELINE)
    push ebx
    push ecx
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 30
    push 326
    push 467
    push 53
    push esi
    call _draw_text_rect
    add esp, 36

    push (DT_LEFT | DT_TOP | DT_WORDBREAK)
    push edi
    push (210 | (210 << 8) | (200 << 16))
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 56
    push 306
    push 503
    push 54
    push esi
    call _draw_text_rect
    add esp, 36

    pop edx                         # subColor
    push (DT_LEFT | DT_TOP | DT_WORDBREAK)
    push edi
    push edx
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 56
    push 306
    push 502
    push 53
    push esi
    call _draw_text_rect
    add esp, 36

    # Blinking pulse dot
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 20
    div ecx
    cmp edx, 12
    jge L_rs_done
    mov eax, DWORD PTR [_g_ctx + CTX_capture_phase]
    mov ecx, (45 | (180 << 8) | (240 << 16))
    cmp eax, CAP_PHASE_FAIL_RED_BEAM
    je L_rsc_dot_red
    cmp eax, CAP_PHASE_FAIL_SHATTER
    je L_rsc_dot_red
    cmp eax, CAP_PHASE_SUCCESS
    jne L_rsc_dot_draw
    mov ecx, (40 | (180 << 8) | (80 << 16))
    jmp L_rsc_dot_draw
L_rsc_dot_red:
    mov ecx, (230 | (40 << 8) | (40 << 16))
L_rsc_dot_draw:
    push ecx
    push 6
    push 6
    push 544
    push 368
    push esi
    call L_draw_filled_circle
    add esp, 24
    jmp L_rs_done

# --- GUI_STATE_INTRO ---
L_rs_st_intro:
    push OFFSET _g_ctx + CTX_enemy + PKMN_NAME
    push OFFSET L_fmt_um_s
    push 64
    lea eax, [ebp - 140]            # p1[64]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [ebp - 140]
    call L_str_to_upper

    lea edi, [L_str_trn_app]
    cmp DWORD PTR [_g_ctx + CTX_is_wild], 0
    je L_rsi_draw
    lea edi, [L_str_wild_app]
L_rsi_draw:
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push esi
    call _SelectObject@8
    push TRANSPARENT
    push esi
    call _SetBkMode@8

    lea eax, [ebp - 140]
    push eax
    call _strlen
    add esp, 4
    mov ebx, eax                    # len(p1)

    push edi
    call _strlen
    add esp, 4
    mov DWORD PTR [ebp - 72], eax   # len(p2)

    push (200 | (200 << 8) | (190 << 16))
    push esi
    call _SetTextColor@8
    push ebx
    lea eax, [ebp - 140]
    push eax
    push 477
    push 56
    push esi
    call _TextOutA@20
    push DWORD PTR [ebp - 72]
    push edi
    push 511
    push 56
    push esi
    call _TextOutA@20

    push (32 | (32 << 8) | (32 << 16))
    push esi
    call _SetTextColor@8
    push ebx
    lea eax, [ebp - 140]
    push eax
    push 476
    push 55
    push esi
    call _TextOutA@20
    push DWORD PTR [ebp - 72]
    push edi
    push 510
    push 55
    push esi
    call _TextOutA@20

    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push esi
    call _SelectObject@8
    push (120 | (120 << 8) | (120 << 16))
    push esi
    call _SetTextColor@8
    push 28
    push OFFSET L_str_press_a
    push 540
    push 55
    push esi
    call _TextOutA@20

    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rs_done
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    mov DWORD PTR [_g_ctx + CTX_battle_menu_cursor], 0
    jmp L_rs_done

# --- GUI_STATE_MAIN_MENU ---
L_rs_st_main:
    push 31
    push OFFSET _g_ctx + CTX_player + PKMN_NAME
    lea eax, [ebp - 112]            # upper_pname[32]
    push eax
    call _strncpy
    add esp, 12
    mov BYTE PTR [ebp - 112 + 31], 0
    lea eax, [ebp - 112]
    call L_str_to_upper

    lea eax, [ebp - 112]
    push eax
    push OFFSET L_fmt_oque_s
    push 64
    lea eax, [ebp - 180]            # line1[64]
    push eax
    call _snprintf
    add esp, 16

    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push esi
    call _SelectObject@8
    push TRANSPARENT
    push esi
    call _SetBkMode@8
    lea eax, [ebp - 180]
    push eax
    call _strlen
    add esp, 4
    mov ebx, eax

    push (200 | (200 << 8) | (190 << 16))
    push esi
    call _SetTextColor@8
    push ebx
    lea eax, [ebp - 180]
    push eax
    push 481
    push 56
    push esi
    call _TextOutA@20
    push 10
    push OFFSET L_str_vai_fazer
    push 516
    push 56
    push esi
    call _TextOutA@20

    push (32 | (32 << 8) | (32 << 16))
    push esi
    call _SetTextColor@8
    push ebx
    lea eax, [ebp - 180]
    push eax
    push 480
    push 55
    push esi
    call _TextOutA@20
    push 10
    push OFFSET L_str_vai_fazer
    push 515
    push 55
    push esi
    call _TextOutA@20

    # Hit test 4 buttons: 0=(422,445,168,60), 1=(605,445,164,60), 2=(422,514,168,61), 3=(605,514,164,61)
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    mov edx, DWORD PTR [_g_ctx + CTX_mouse_y]
    mov edi, -1                     # hovered btn index (-1 = none)

    cmp eax, 422
    jl L_rsm_chk1
    cmp eax, 590
    jg L_rsm_chk1
    cmp edx, 445
    jl L_rsm_chk1
    cmp edx, 505
    jg L_rsm_chk1
    mov edi, 0
    jmp L_rsm_hov_done
L_rsm_chk1:
    cmp eax, 605
    jl L_rsm_chk2
    cmp eax, 769
    jg L_rsm_chk2
    cmp edx, 445
    jl L_rsm_chk2
    cmp edx, 505
    jg L_rsm_chk2
    mov edi, 1
    jmp L_rsm_hov_done
L_rsm_chk2:
    cmp eax, 422
    jl L_rsm_chk3
    cmp eax, 590
    jg L_rsm_chk3
    cmp edx, 514
    jl L_rsm_chk3
    cmp edx, 575
    jg L_rsm_chk3
    mov edi, 2
    jmp L_rsm_hov_done
L_rsm_chk3:
    cmp eax, 605
    jl L_rsm_hov_done
    cmp eax, 769
    jg L_rsm_hov_done
    cmp edx, 514
    jl L_rsm_hov_done
    cmp edx, 575
    jg L_rsm_hov_done
    mov edi, 3

L_rsm_hov_done:
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rsm_draw_cur
    test edi, edi
    js L_rsm_draw_cur
    mov DWORD PTR [_g_ctx + CTX_battle_menu_cursor], edi

L_rsm_draw_cur:
    mov eax, DWORD PTR [_g_ctx + CTX_battle_menu_cursor]
    cmp eax, 0
    jne L_rsm_c1
    push 60
    push 168
    push 445
    push 422
    push esi
    call L_draw_hud_button_hover
    add esp, 20
    jmp L_rsm_click
L_rsm_c1:
    cmp eax, 1
    jne L_rsm_c2
    push 60
    push 164
    push 445
    push 605
    push esi
    call L_draw_hud_button_hover
    add esp, 20
    jmp L_rsm_click
L_rsm_c2:
    cmp eax, 2
    jne L_rsm_c3
    push 61
    push 168
    push 514
    push 422
    push esi
    call L_draw_hud_button_hover
    add esp, 20
    jmp L_rsm_click
L_rsm_c3:
    cmp eax, 3
    jne L_rsm_click
    push 61
    push 164
    push 514
    push 605
    push esi
    call L_draw_hud_button_hover
    add esp, 20

L_rsm_click:
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rs_done
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    test edi, edi
    js L_rs_done
    mov DWORD PTR [_g_ctx + CTX_battle_menu_cursor], edi
    call _execute_battle_menu_action
    jmp L_rs_done

# --- GUI_STATE_MOVE_SELECT ---
L_rs_st_moves:
    xor ebx, ebx                    # i = 0..num_moves-1
L_rsmv_loop:
    cmp ebx, DWORD PTR [_g_ctx + CTX_player + PKMN_NUM_MOVES]
    jge L_rsmv_panel

    imul edi, ebx, MOVE_SIZE
    lea edi, [_g_ctx + CTX_player + PKMN_MOVES + edi]   # m

    push DWORD PTR [_g_ctx + CTX_player + PKMN_LEVEL]
    push edi
    call _is_move_unlocked
    add esp, 8
    mov DWORD PTR [ebp - 72], eax   # unlocked

    push DWORD PTR [_g_ctx + CTX_player + PKMN_LEVEL]
    push edi
    call _can_use_move
    add esp, 8
    mov DWORD PTR [ebp - 76], eax   # usable

    mov eax, DWORD PTR [L_mv_x + ebx * 4]
    mov edx, DWORD PTR [L_mv_y + ebx * 4]
    mov DWORD PTR [ebp - 80], eax   # mx
    mov DWORD PTR [ebp - 84], edx   # my

    # hover check
    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], eax
    jl L_rsmv_hov_ok
    lea eax, [eax + 172]
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], eax
    jg L_rsmv_hov_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], edx
    jl L_rsmv_hov_ok
    lea edx, [edx + 50]
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], edx
    jg L_rsmv_hov_ok
    mov ecx, 1
L_rsmv_hov_ok:
    mov DWORD PTR [ebp - 88], ecx   # hover
    test ecx, ecx
    jz L_rsmv_act
    cmp DWORD PTR [ebp - 72], 0
    je L_rsmv_act
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rsmv_act
    mov DWORD PTR [_g_ctx + CTX_hovered_move_idx], ebx

L_rsmv_act:
    xor eax, eax
    cmp DWORD PTR [_g_ctx + CTX_hovered_move_idx], ebx
    sete al
    mov DWORD PTR [ebp - 92], eax   # is_active

    # Colors & pen_w
    mov ecx, (215 | (215 << 8) | (215 << 16))
    mov edx, (160 | (160 << 8) | (160 << 16))
    cmp DWORD PTR [ebp - 72], 0
    je L_rsmv_box_draw
    mov ecx, (244 | (244 << 8) | (236 << 16))
    mov edx, (140 | (140 << 8) | (130 << 16))
    test eax, eax
    jz L_rsmv_box_draw
    mov ecx, (255 | (255 << 8) | (240 << 16))
    mov edx, (220 | (60 << 8) | (40 << 16))
L_rsmv_box_draw:
    mov eax, 2
    cmp DWORD PTR [ebp - 92], 0
    je L_rsmv_pen_ok
    mov eax, 3
L_rsmv_pen_ok:
    push eax                        # pen_w
    push edx                        # border
    push ecx                        # fill
    push 8
    push 50
    push 172
    push DWORD PTR [ebp - 84]
    push DWORD PTR [ebp - 80]
    push esi
    call _draw_round_box
    add esp, 36

    # Pick font based on strlen(m->name) >= 14
    lea eax, [edi + MOVE_NAME]
    push eax
    call _strlen
    add esp, 4
    mov ecx, DWORD PTR [_g_ctx + CTX_font_move_name]
    cmp eax, 14
    jl L_rsmv_fnt_ok
    mov ecx, DWORD PTR [_g_ctx + CTX_font_info]
L_rsmv_fnt_ok:
    mov DWORD PTR [ebp - 96], ecx   # name_font

    cmp DWORD PTR [ebp - 72], 0
    jne L_rsmv_unlocked

    # Locked move
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX)
    lea eax, [edi + MOVE_NAME]
    push eax
    push (120 | (120 << 8) | (120 << 16))
    push DWORD PTR [ebp - 96]
    push 22
    push 156
    mov eax, DWORD PTR [ebp - 84]
    add eax, 6
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, 10
    push eax
    push esi
    call _draw_text_rect
    add esp, 36

    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_str_locked_lv7
    push (180 | (50 << 8) | (50 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 156
    mov eax, DWORD PTR [ebp - 84]
    add eax, 28
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, 10
    push eax
    push esi
    call _draw_text_rect
    add esp, 36
    jmp L_rsmv_next

L_rsmv_unlocked:
    cmp DWORD PTR [ebp - 92], 0
    je L_rsmv_no_arrow
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_str_gt
    push (220 | (40 << 8) | (40 << 16))
    push DWORD PTR [_g_ctx + CTX_font_move_name]
    push 22
    push 12
    mov eax, DWORD PTR [ebp - 84]
    add eax, 6
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, 4
    push eax
    push esi
    call _draw_text_rect
    add esp, 36

L_rsmv_no_arrow:
    mov edx, 10
    cmp DWORD PTR [ebp - 92], 0
    je L_rsmv_xoff_ok
    mov edx, 16
L_rsmv_xoff_ok:
    mov DWORD PTR [ebp - 100], edx  # x_off
    mov ecx, (140 | (140 << 8) | (140 << 16))
    cmp DWORD PTR [ebp - 76], 0
    je L_rsmv_ncol_ok
    mov ecx, (32 | (32 << 8) | (32 << 16))
L_rsmv_ncol_ok:
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX)
    lea eax, [edi + MOVE_NAME]
    push eax
    push ecx
    push DWORD PTR [ebp - 96]
    push 22
    mov eax, 166
    sub eax, edx
    push eax
    mov eax, DWORD PTR [ebp - 84]
    add eax, 6
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, edx
    push eax
    push esi
    call _draw_text_rect
    add esp, 36

    cmp DWORD PTR [edi + MOVE_INFINITE_PP], 0
    je L_rsmv_pp_norm
    lea eax, [L_str_pp_inf]
    mov ecx, (30 | (130 << 8) | (60 << 16))
    jmp L_rsmv_pp_draw
L_rsmv_pp_norm:
    push DWORD PTR [edi + MOVE_MAX_PP]
    push DWORD PTR [edi + MOVE_CURRENT_PP]
    push OFFSET L_fmt_pp
    push 24
    lea eax, [ebp - 132]
    push eax
    call _snprintf
    add esp, 20
    lea eax, [ebp - 132]
    mov ecx, (90 | (95 << 8) | (105 << 16))
L_rsmv_pp_draw:
    mov edx, DWORD PTR [ebp - 100]
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push eax
    push ecx
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    mov eax, 166
    sub eax, edx
    push eax
    mov eax, DWORD PTR [ebp - 84]
    add eax, 28
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, edx
    push eax
    push esi
    call _draw_text_rect
    add esp, 36

    cmp DWORD PTR [ebp - 88], 0
    je L_rsmv_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rsmv_next
    push ebx
    call _execute_battle_move_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rsmv_next:
    inc ebx
    jmp L_rsmv_loop

L_rsmv_panel:
    # Right panel (408, 432, 376, 152)
    push 2
    push (224 | (144 << 8) | (40 << 16))
    push (24 | (34 << 8) | (52 << 16))
    push 10
    push 152
    push 376
    push 432
    push 408
    push esi
    call _draw_round_box
    add esp, 36

    mov eax, DWORD PTR [_g_ctx + CTX_hovered_move_idx]
    test eax, eax
    js L_rsmv_back
    cmp eax, DWORD PTR [_g_ctx + CTX_player + PKMN_NUM_MOVES]
    jge L_rsmv_back

    imul edi, eax, MOVE_SIZE
    lea edi, [_g_ctx + CTX_player + PKMN_MOVES + edi]

    push DWORD PTR [edi + MOVE_TYPE]
    call _get_type_color
    add esp, 4
    call L_hex_to_colorref
    push 1
    push 0x00FFFFFF
    push eax
    push 6
    push 24
    push 112
    push 446
    push 426
    push esi
    call _draw_round_box
    add esp, 36

    push DWORD PTR [edi + MOVE_TYPE]
    call _get_type_name
    add esp, 4
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 24
    push 112
    push 446
    push 426
    push esi
    call _draw_text_rect
    add esp, 36

    cmp DWORD PTR [edi + MOVE_INFINITE_PP], 0
    je L_rsmv_ipp_num
    lea eax, [L_str_info_pp_inf]
    jmp L_rsmv_ipp_draw
L_rsmv_ipp_num:
    push DWORD PTR [edi + MOVE_MAX_PP]
    push DWORD PTR [edi + MOVE_CURRENT_PP]
    push OFFSET L_fmt_info_pp
    push 32
    lea eax, [ebp - 140]
    push eax
    call _snprintf
    add esp, 20
    lea eax, [ebp - 140]
L_rsmv_ipp_draw:
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX)
    push eax
    push (255 | (230 << 8) | (80 << 16))
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 24
    push 104
    push 446
    push 546
    push esi
    call _draw_text_rect
    add esp, 36

    cmp DWORD PTR [edi + MOVE_POWER], 0
    jle L_rsmv_pow_stat
    push DWORD PTR [edi + MOVE_POWER]
    push OFFSET L_fmt_poder
    push 48
    lea eax, [ebp - 192]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [ebp - 192]
    jmp L_rsmv_pow_draw
L_rsmv_pow_stat:
    lea eax, [L_str_status_agi]
L_rsmv_pow_draw:
    push (DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX)
    push eax
    push (230 | (235 << 8) | (245 << 16))
    push 0
    push 24
    push 124
    push 446
    push 644
    push esi
    call _draw_text_rect
    add esp, 36

    push (DT_WORDBREAK | DT_LEFT)
    lea eax, [edi + MOVE_DESCRIPTION]
    push eax
    push (180 | (200 << 8) | (220 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 44
    push 336
    push 480
    push 428
    push esi
    call _draw_text_rect
    add esp, 36

L_rsmv_back:
    # Back button (506, 534, 180, 38)
    xor ebx, ebx
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 506
    jl L_rsmv_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 686
    jg L_rsmv_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], 534
    jl L_rsmv_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], 572
    jg L_rsmv_bh_ok
    mov ebx, 1
L_rsmv_bh_ok:
    test ebx, ebx
    jz L_rsmv_bdraw
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rsmv_bdraw
    mov DWORD PTR [_g_ctx + CTX_hovered_move_idx], 4
L_rsmv_bdraw:
    mov ecx, (48 | (60 << 8) | (82 << 16))
    mov edx, (100 | (115 << 8) | (135 << 16))
    mov edi, 2
    lea eax, [L_str_voltar]
    cmp DWORD PTR [_g_ctx + CTX_hovered_move_idx], 4
    jne L_rsmv_bui
    mov ecx, (70 | (85 << 8) | (110 << 16))
    mov edx, (255 | (240 << 8) | (120 << 16))
    mov edi, 3
    lea eax, [L_str_voltar_foc]
L_rsmv_bui:
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push edi
    push edx
    push ecx
    push 8
    push 38
    push 180
    push 534
    push 506
    push esi
    call _draw_ui_btn
    add esp, 48

    test ebx, ebx
    jz L_rs_done
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rs_done
    push 4
    call _execute_battle_move_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rs_done

# --- GUI_STATE_BAG_MENU ---
L_rs_st_bag:
    xor ebx, ebx
L_rsb_loop:
    cmp ebx, ITEM_TOTAL_TYPES
    jge L_rsb_panel

    imul edi, ebx, ITEM_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_BAG + edi]
    mov edx, DWORD PTR [L_itm_y + ebx * 4]
    mov DWORD PTR [ebp - 84], edx   # iy

    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 44
    jl L_rsb_hov_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 372
    jg L_rsb_hov_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], edx
    jl L_rsb_hov_ok
    lea eax, [edx + 36]
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], eax
    jg L_rsb_hov_ok
    mov ecx, 1
L_rsb_hov_ok:
    mov DWORD PTR [ebp - 88], ecx
    test ecx, ecx
    jz L_rsb_foc
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rsb_foc
    mov DWORD PTR [_g_ctx + CTX_hovered_bag_idx], ebx

L_rsb_foc:
    mov ecx, (244 | (244 << 8) | (236 << 16))
    mov edx, (140 | (140 << 8) | (130 << 16))
    cmp DWORD PTR [_g_ctx + CTX_hovered_bag_idx], ebx
    jne L_rsb_box
    mov ecx, (255 | (255 << 8) | (240 << 16))
    mov edx, (220 | (60 << 8) | (40 << 16))
L_rsb_box:
    push 2
    push edx
    push ecx
    push 6
    push 36
    push 328
    push DWORD PTR [ebp - 84]
    push 44
    push esi
    call _draw_round_box
    add esp, 36

    push TRANSPARENT
    push esi
    call _SetBkMode@8
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push esi
    call _SelectObject@8

    cmp DWORD PTR [_g_ctx + CTX_hovered_bag_idx], ebx
    jne L_rsb_name
    push (220 | (40 << 8) | (40 << 16))
    push esi
    call _SetTextColor@8
    push 1
    push OFFSET L_str_gt
    mov eax, DWORD PTR [ebp - 84]
    add eax, 8
    push eax
    push 50
    push esi
    call _TextOutA@20

L_rsb_name:
    mov eax, (150 | (150 << 8) | (150 << 16))
    cmp DWORD PTR [edi + ITEM_COUNT], 0
    jle L_rsb_nc_ok
    mov eax, (32 | (32 << 8) | (32 << 16))
L_rsb_nc_ok:
    push eax
    push esi
    call _SetTextColor@8

    lea eax, [edi + ITEM_NAME]
    push eax
    call _strlen
    add esp, 4
    push eax
    lea eax, [edi + ITEM_NAME]
    push eax
    mov eax, DWORD PTR [ebp - 84]
    add eax, 8
    push eax
    push 66
    push esi
    call _TextOutA@20

    push DWORD PTR [edi + ITEM_COUNT]
    push OFFSET L_fmt_xd
    push 16
    lea eax, [ebp - 120]
    push eax
    call _snprintf
    add esp, 16

    lea eax, [ebp - 120]
    push eax
    call _strlen
    add esp, 4
    push eax
    lea eax, [ebp - 120]
    push eax
    mov eax, DWORD PTR [ebp - 84]
    add eax, 8
    push eax
    push 317                        # 44 + 328 - 55
    push esi
    call _TextOutA@20

    cmp DWORD PTR [ebp - 88], 0
    je L_rsb_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rsb_next
    push ebx
    call _execute_battle_bag_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rsb_next:
    inc ebx
    jmp L_rsb_loop

L_rsb_panel:
    push 2
    push (224 | (144 << 8) | (40 << 16))
    push (24 | (34 << 8) | (52 << 16))
    push 10
    push 152
    push 376
    push 432
    push 408
    push esi
    call _draw_round_box
    add esp, 36

    mov eax, DWORD PTR [_g_ctx + CTX_hovered_bag_idx]
    test eax, eax
    js L_rsb_back
    cmp eax, ITEM_TOTAL_TYPES
    jge L_rsb_back

    imul edi, eax, ITEM_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_BAG + edi]

    push DWORD PTR [_g_ctx + CTX_font_title]
    push esi
    call _SelectObject@8
    push TRANSPARENT
    push esi
    call _SetBkMode@8
    push (255 | (230 << 8) | (80 << 16))
    push esi
    call _SetTextColor@8
    lea eax, [edi + ITEM_NAME]
    push eax
    call _strlen
    add esp, 4
    push eax
    lea eax, [edi + ITEM_NAME]
    push eax
    push 448
    push 428
    push esi
    call _TextOutA@20

    push (DT_WORDBREAK | DT_LEFT)
    lea eax, [edi + ITEM_DESCRIPTION]
    push eax
    push (220 | (225 << 8) | (235 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 42
    push 336
    push 480
    push 428
    push esi
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [_g_ctx + CTX_player_state + PS_CREDITS]
    push DWORD PTR [edi + ITEM_PRICE]
    push OFFSET L_fmt_price_bal
    push 64
    lea eax, [ebp - 180]
    push eax
    call _snprintf
    add esp, 20

    push (180 | (200 << 8) | (220 << 16))
    push esi
    call _SetTextColor@8
    lea eax, [ebp - 180]
    push eax
    call _strlen
    add esp, 4
    push eax
    lea eax, [ebp - 180]
    push eax
    push 506
    push 428
    push esi
    call _TextOutA@20

L_rsb_back:
    xor ebx, ebx
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 506
    jl L_rsb_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 686
    jg L_rsb_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], 534
    jl L_rsb_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], 572
    jg L_rsb_bh_ok
    mov ebx, 1
L_rsb_bh_ok:
    test ebx, ebx
    jz L_rsb_bdraw
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rsb_bdraw
    mov DWORD PTR [_g_ctx + CTX_hovered_bag_idx], 3
L_rsb_bdraw:
    mov ecx, (48 | (60 << 8) | (82 << 16))
    mov edx, (100 | (115 << 8) | (135 << 16))
    lea eax, [L_str_voltar]
    cmp DWORD PTR [_g_ctx + CTX_hovered_bag_idx], 3
    jne L_rsb_bui
    mov ecx, (70 | (85 << 8) | (110 << 16))
    mov edx, (255 | (240 << 8) | (120 << 16))
    lea eax, [L_str_voltar_foc]
L_rsb_bui:
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push edx
    push ecx
    push 8
    push 38
    push 180
    push 534
    push 506
    push esi
    call _draw_ui_btn
    add esp, 48

    test ebx, ebx
    jz L_rs_done
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rs_done
    push 3
    call _execute_battle_bag_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rs_done

# --- GUI_STATE_TEAM_MENU ---
L_rs_st_team:
    xor ebx, ebx
L_rst_loop:
    cmp ebx, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge L_rst_panel

    imul edi, ebx, PKMN_SIZE
    lea edi, [_g_ctx + CTX_player_state + PS_TEAM + edi]

    xor eax, eax
    cmp ebx, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    sete al
    mov DWORD PTR [ebp - 72], eax   # is_active

    push edi
    call _is_fainted
    add esp, 4
    mov DWORD PTR [ebp - 76], eax   # fainted

    mov eax, DWORD PTR [L_team_x + ebx * 4]
    mov edx, DWORD PTR [L_team_y + ebx * 4]
    mov DWORD PTR [ebp - 80], eax   # tx
    mov DWORD PTR [ebp - 84], edx   # ty

    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], eax
    jl L_rst_hov_ok
    lea eax, [eax + 170]
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], eax
    jg L_rst_hov_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], edx
    jl L_rst_hov_ok
    lea edx, [edx + 46]
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], edx
    jg L_rst_hov_ok
    mov ecx, 1
L_rst_hov_ok:
    mov DWORD PTR [ebp - 88], ecx
    test ecx, ecx
    jz L_rst_box
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rst_box
    mov DWORD PTR [_g_ctx + CTX_hovered_team_idx], ebx

L_rst_box:
    mov ecx, (244 | (244 << 8) | (236 << 16))
    mov edx, (140 | (140 << 8) | (130 << 16))
    cmp DWORD PTR [ebp - 72], 0
    je L_rst_chk_foc
    mov ecx, (230 | (245 << 8) | (230 << 16))
    mov edx, (40 | (180 << 8) | (60 << 16))
    jmp L_rst_draw_box
L_rst_chk_foc:
    cmp DWORD PTR [_g_ctx + CTX_hovered_team_idx], ebx
    jne L_rst_draw_box
    mov ecx, (255 | (255 << 8) | (240 << 16))
    mov edx, (220 | (60 << 8) | (40 << 16))
L_rst_draw_box:
    push 2
    push edx
    push ecx
    push 6
    push 46
    push 170
    push DWORD PTR [ebp - 84]
    push DWORD PTR [ebp - 80]
    push esi
    call _draw_round_box
    add esp, 36

    # Icon
    mov eax, DWORD PTR [edi + PKMN_SPRITE_ID]
    cmp eax, 1
    jl L_rst_sid1
    cmp eax, 11
    jle L_rst_sid_ok
L_rst_sid1:
    mov eax, 1
L_rst_sid_ok:
    mov ecx, DWORD PTR [_g_ctx + CTX_icon_sprites + eax * 4]
    test ecx, ecx
    jz L_rst_txt
    push DWORD PTR [_g_ctx + CTX_icon_h + eax * 4]
    push DWORD PTR [_g_ctx + CTX_icon_w + eax * 4]
    push ecx
    push 38
    push 38
    mov edx, DWORD PTR [ebp - 84]
    add edx, 4
    push edx
    mov edx, DWORD PTR [ebp - 80]
    add edx, 3
    push edx
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rst_txt:
    push TRANSPARENT
    push esi
    call _SetBkMode@8
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push esi
    call _SelectObject@8
    push (32 | (32 << 8) | (32 << 16))
    push esi
    call _SetTextColor@8

    lea eax, [edi + PKMN_NAME]
    push eax
    call _strlen
    add esp, 4
    push eax
    lea eax, [edi + PKMN_NAME]
    push eax
    mov eax, DWORD PTR [ebp - 84]
    add eax, 4
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, 44
    push eax
    push esi
    call _TextOutA@20

    push DWORD PTR [edi + PKMN_LEVEL]
    push OFFSET L_fmt_lv
    push 16
    lea eax, [ebp - 120]
    push eax
    call _snprintf
    add esp, 16
    push (100 | (100 << 8) | (100 << 16))
    push esi
    call _SetTextColor@8
    lea eax, [ebp - 120]
    push eax
    call _strlen
    add esp, 4
    push eax
    lea eax, [ebp - 120]
    push eax
    mov eax, DWORD PTR [ebp - 84]
    add eax, 4
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, 128                    # t_w - 42
    push eax
    push esi
    call _TextOutA@20

    push DWORD PTR [edi + PKMN_MAX_HP]
    push DWORD PTR [edi + PKMN_CURRENT_HP]
    push OFFSET L_fmt_hp_team
    push 32
    lea eax, [ebp - 156]
    push eax
    call _snprintf
    add esp, 20
    mov eax, (40 | (120 << 8) | (40 << 16))
    cmp DWORD PTR [ebp - 76], 0
    je L_rst_hpc_ok
    mov eax, (200 | (40 << 8) | (40 << 16))
L_rst_hpc_ok:
    push eax
    push esi
    call _SetTextColor@8
    lea eax, [ebp - 156]
    push eax
    call _strlen
    add esp, 4
    push eax
    lea eax, [ebp - 156]
    push eax
    mov eax, DWORD PTR [ebp - 84]
    add eax, 18
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, 44
    push eax
    push esi
    call _TextOutA@20

    cmp DWORD PTR [ebp - 72], 0
    je L_rst_chk_fnt
    push (30 | (140 << 8) | (40 << 16))
    push esi
    call _SetTextColor@8
    push 10
    push OFFSET L_str_em_campo
    mov eax, DWORD PTR [ebp - 84]
    add eax, 30
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, 44
    push eax
    push esi
    call _TextOutA@20
    jmp L_rst_click

L_rst_chk_fnt:
    cmp DWORD PTR [ebp - 76], 0
    je L_rst_click
    push (220 | (30 << 8) | (30 << 16))
    push esi
    call _SetTextColor@8
    push 11
    push OFFSET L_str_desmaiado
    mov eax, DWORD PTR [ebp - 84]
    add eax, 30
    push eax
    mov eax, DWORD PTR [ebp - 80]
    add eax, 44
    push eax
    push esi
    call _TextOutA@20

L_rst_click:
    cmp DWORD PTR [ebp - 88], 0
    je L_rst_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rst_next
    cmp DWORD PTR [ebp - 72], 0
    jne L_rst_next
    cmp DWORD PTR [ebp - 76], 0
    jne L_rst_next
    push ebx
    call _switch_player_active_pokemon
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rst_next:
    inc ebx
    jmp L_rst_loop

L_rst_panel:
    push 2
    push (224 | (144 << 8) | (40 << 16))
    push (24 | (34 << 8) | (52 << 16))
    push 10
    push 152
    push 376
    push 432
    push 408
    push esi
    call _draw_round_box
    add esp, 36

    push DWORD PTR [_g_ctx + CTX_font_title]
    push esi
    call _SelectObject@8
    push TRANSPARENT
    push esi
    call _SetBkMode@8
    push (255 | (230 << 8) | (80 << 16))
    push esi
    call _SetTextColor@8
    push 17
    push OFFSET L_str_equipe_hdr
    push 448
    push 428
    push esi
    call _TextOutA@20

    push (DT_WORDBREAK | DT_LEFT)
    push OFFSET L_str_equipe_desc
    push (220 | (225 << 8) | (235 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 44
    push 336
    push 478
    push 428
    push esi
    call _draw_text_rect
    add esp, 36

    xor ebx, ebx
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 506
    jl L_rst_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 686
    jg L_rst_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], 534
    jl L_rst_bh_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], 572
    jg L_rst_bh_ok
    mov ebx, 1
L_rst_bh_ok:
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    test ebx, ebx
    jz L_rst_bdraw
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rst_bdraw
    mov DWORD PTR [_g_ctx + CTX_hovered_team_idx], eax
L_rst_bdraw:
    mov ecx, (48 | (60 << 8) | (82 << 16))
    mov edx, (100 | (115 << 8) | (135 << 16))
    lea edi, [L_str_voltar]
    cmp DWORD PTR [_g_ctx + CTX_hovered_team_idx], eax
    jne L_rst_bui
    mov ecx, (70 | (85 << 8) | (110 << 16))
    mov edx, (255 | (240 << 8) | (120 << 16))
    lea edi, [L_str_voltar_foc]
L_rst_bui:
    push edi
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 2
    push edx
    push ecx
    push 8
    push 38
    push 180
    push 534
    push 506
    push esi
    call _draw_ui_btn
    add esp, 48

    test ebx, ebx
    jz L_rs_done
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rs_done
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_state], GUI_STATE_MAIN_MENU
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rs_done

# --- GUI_STATE_MESSAGE ---
L_rs_st_msg:
    mov eax, DWORD PTR [_g_ctx + CTX_current_message_idx]
    cmp eax, DWORD PTR [_g_ctx + CTX_message_count]
    jge L_rsmg_click
    imul eax, eax, BMSG_SIZE
    lea eax, [_g_ctx + CTX_messages + eax + BMSG_TEXT]
    push eax
    push esi
    call L_draw_dialog_message
    add esp, 8
L_rsmg_click:
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rs_done
    call _advance_message
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rs_done

# --- GUI_STATE_BATTLE_OVER ---
L_rs_st_over:
    cmp DWORD PTR [_g_ctx + CTX_captured], 0
    je L_rso_chk_fled
    lea ebx, [L_cap_title_ok]
    lea edi, [L_str_bo_cap_sub]
    mov ecx, (180 | (240 << 8) | (200 << 16))
    mov edx, (20 | (150 << 8) | (80 << 16))
    jmp L_rso_draw
L_rso_chk_fled:
    cmp DWORD PTR [_g_ctx + CTX_fled], 0
    je L_rso_chk_win
    lea ebx, [L_str_bo_fuga]
    lea edi, [L_str_bo_fuga_sub]
    mov ecx, (190 | (210 << 8) | (240 << 16))
    mov edx, (40 | (100 << 8) | (180 << 16))
    jmp L_rso_draw
L_rso_chk_win:
    push OFFSET _g_ctx + CTX_enemy
    call _is_fainted
    add esp, 4
    test eax, eax
    jz L_rso_defeat
    lea ebx, [L_str_bo_vit]
    lea edi, [L_str_bo_vit_sub]
    mov ecx, (180 | (220 << 8) | (180 << 16))
    mov edx, (30 | (140 << 8) | (60 << 16))
    jmp L_rso_draw
L_rso_defeat:
    lea ebx, [L_str_bo_der]
    lea edi, [L_str_bo_der_sub]
    mov ecx, (240 | (180 << 8) | (180 << 16))
    mov edx, (200 | (40 << 8) | (40 << 16))

L_rso_draw:
    push edx
    push (DT_LEFT | DT_TOP | DT_SINGLELINE)
    push ebx
    push ecx
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 30
    push 326
    push 468
    push 54
    push esi
    call _draw_text_rect
    add esp, 36

    pop edx
    push (DT_LEFT | DT_TOP | DT_SINGLELINE)
    push ebx
    push edx
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 30
    push 326
    push 467
    push 53
    push esi
    call _draw_text_rect
    add esp, 36

    push (DT_LEFT | DT_TOP)
    push edi
    push (200 | (200 << 8) | (190 << 16))
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 54
    push 326
    push 504
    push 54
    push esi
    call _draw_text_rect
    add esp, 36

    push (DT_LEFT | DT_TOP)
    push edi
    push (32 | (32 << 8) | (32 << 16))
    push DWORD PTR [_g_ctx + CTX_font_dialog]
    push 54
    push 326
    push 503
    push 53
    push esi
    call _draw_text_rect
    add esp, 36

    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rs_done
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne L_rso_clr_clk
    mov DWORD PTR [_g_ctx + CTX_map_transition_active], 1
    mov DWORD PTR [_g_ctx + CTX_map_transition_frame], 0
    mov DWORD PTR [_g_ctx + CTX_map_transition_dir], 1
L_rso_clr_clk:
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rs_done:
    add esp, 240
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void render_title_screen(HDC hdc)
# ==============================================================================
.globl _render_title_screen
.def _render_title_screen; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_title_screen] Renderiza a tela de titulo / capa principal do jogo com botoes Continuar e Novo Jogo
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_title_screen:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 40                     # [ebp-36]=tri[3](24 B), [ebp-40]=hover, [ebp-44]=row_y0, [ebp-48]=row_cy

    mov esi, DWORD PTR [ebp + 8]    # hdc

    mov eax, DWORD PTR [_g_ctx + CTX_title_cover_hbm]
    test eax, eax
    jz L_rts_bg_fb

    push esi
    call _CreateCompatibleDC@4
    mov ebx, eax
    push DWORD PTR [_g_ctx + CTX_title_cover_hbm]
    push ebx
    call _SelectObject@8
    mov edi, eax
    push COLORONCOLOR
    push esi
    call _SetStretchBltMode@8
    push SRCCOPY
    push DWORD PTR [_g_ctx + CTX_title_cover_h]
    push DWORD PTR [_g_ctx + CTX_title_cover_w]
    push 0
    push 0
    push ebx
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push esi
    call _StretchBlt@44
    push edi
    push ebx
    call _SelectObject@8
    push ebx
    call _DeleteDC@4
    jmp L_rts_rows

L_rts_bg_fb:
    push (14 | (18 << 8) | (28 << 16))
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push esi
    call _draw_fill_rect
    add esp, 24

L_rts_rows:
    xor ebx, ebx                    # i = 0..2
L_rts_row_loop:
    cmp ebx, 3
    jge L_rts_notice

    mov eax, DWORD PTR [L_ts_row_y0 + ebx * 4]
    mov edx, DWORD PTR [L_ts_row_cy + ebx * 4]
    mov DWORD PTR [ebp - 44], eax   # y0
    mov DWORD PTR [ebp - 48], edx   # cy

    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 308
    jl L_rts_hov_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], 494   # 308 + 186
    jg L_rts_hov_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], eax
    jl L_rts_hov_ok
    lea edx, [eax + 22]
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], edx
    jg L_rts_hov_ok
    mov ecx, 1
L_rts_hov_ok:
    mov DWORD PTR [ebp - 40], ecx   # hover
    test ecx, ecx
    jz L_rts_chk_foc
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rts_chk_foc
    mov DWORD PTR [_g_ctx + CTX_title_cursor], ebx

L_rts_chk_foc:
    cmp DWORD PTR [_g_ctx + CTX_title_cursor], ebx
    jne L_rts_chk_click

    # Cyan underline
    mov eax, DWORD PTR [ebp - 44]
    add eax, 20                     # row_y0 + 22 - 2
    push (95 | (225 << 8) | (255 << 16))
    push 1
    push eax
    push 480
    push eax
    push 333
    push esi
    call L_draw_line_pen
    add esp, 28

    # Pulsing cyan triangle cursor
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 14
    div ecx
    mov ecx, 319
    test eax, 1
    jz L_rts_tx_ok
    add ecx, 2
L_rts_tx_ok:
    mov edx, DWORD PTR [ebp - 48]   # cy
    mov DWORD PTR [ebp - 36], ecx
    lea eax, [edx - 6]
    mov DWORD PTR [ebp - 32], eax
    lea eax, [ecx + 9]
    mov DWORD PTR [ebp - 28], eax
    mov DWORD PTR [ebp - 24], edx
    mov DWORD PTR [ebp - 20], ecx
    lea eax, [edx + 6]
    mov DWORD PTR [ebp - 16], eax

    push (115 | (238 << 8) | (255 << 16))
    call _CreateSolidBrush@4
    mov edi, eax
    push (225 | (252 << 8) | (255 << 16))
    push 1
    push PS_SOLID
    call _CreatePen@12
    push eax                        # save triPen

    push edi
    push esi
    call _SelectObject@8
    push eax                        # save oldB

    mov eax, DWORD PTR [esp + 4]    # triPen
    push eax
    push esi
    call _SelectObject@8
    push eax                        # save oldP

    push 3
    lea eax, [ebp - 36]
    push eax
    push esi
    call _Polygon@12

    pop eax                         # oldP
    push eax
    push esi
    call _SelectObject@8
    pop eax                         # oldB
    push eax
    push esi
    call _SelectObject@8
    pop eax                         # triPen
    push eax
    call _DeleteObject@4
    push edi
    call _DeleteObject@4

L_rts_chk_click:
    cmp DWORD PTR [ebp - 40], 0
    je L_rts_row_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rts_row_next
    mov DWORD PTR [_g_ctx + CTX_title_cursor], ebx
    call _execute_title_screen_action
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rts_row_next:
    inc ebx
    jmp L_rts_row_loop

L_rts_notice:
    cmp DWORD PTR [_g_ctx + CTX_title_notice_timer], 0
    jle L_rts_ret
    dec DWORD PTR [_g_ctx + CTX_title_notice_timer]

    push 2
    push (240 | (110 << 8) | (95 << 16))
    push (22 | (28 << 8) | (44 << 16))
    push 8
    push 24
    push 320
    push 569
    push 240
    push esi
    call _draw_round_box
    add esp, 36

    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push OFFSET _g_ctx + CTX_title_notice
    push (255 | (210 << 8) | (195 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 24
    push 320
    push 569
    push 240
    push esi
    call _draw_text_rect
    add esp, 36

L_rts_ret:
    add esp, 40
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void render_character_select(HDC hdc)
# ==============================================================================
.globl _render_character_select
.def _render_character_select; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_character_select] Renderiza a tela de selecao de personagem jogavel (treinador/treinadora)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_character_select:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 112
    # [ebp-16]=cx, [ebp-20]=hover, [ebp-24]=is_foc, [ebp-28]=port_w, [ebp-32]=port_x
    # [ebp-36]=tmp_i, [ebp-40]=prev_w, [ebp-44]=pw, [ebp-48]=ph, [ebp-112]=choose_str[64]

    mov esi, DWORD PTR [ebp + 8]    # hdc

    push (18 | (26 << 8) | (38 << 16))
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push esi
    call _draw_fill_rect
    add esp, 24

    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_cs_title
    push (255 | (220 << 8) | (60 << 16))
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 36
    push WINDOW_WIDTH
    push 20
    push 0
    push esi
    call _draw_text_rect
    add esp, 36

    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_cs_sub
    push (190 | (215 << 8) | (240 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 26
    push WINDOW_WIDTH
    push 56
    push 0
    push esi
    call _draw_text_rect
    add esp, 36

    xor ebx, ebx                    # i = 0..1
L_rcs_loop:
    cmp ebx, 2
    jge L_rcs_footer

    mov edi, DWORD PTR [L_cs_cx + ebx * 4]
    mov DWORD PTR [ebp - 16], edi   # cx

    xor ecx, ecx
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], edi
    jl L_rcs_hov_ok
    lea eax, [edi + 310]
    cmp DWORD PTR [_g_ctx + CTX_mouse_x], eax
    jg L_rcs_hov_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], 90
    jl L_rcs_hov_ok
    cmp DWORD PTR [_g_ctx + CTX_mouse_y], 520
    jg L_rcs_hov_ok
    mov ecx, 1
L_rcs_hov_ok:
    mov DWORD PTR [ebp - 20], ecx
    test ecx, ecx
    jz L_rcs_foc
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rcs_foc
    mov DWORD PTR [_g_ctx + CTX_char_select_cursor], ebx

L_rcs_foc:
    xor eax, eax
    cmp DWORD PTR [_g_ctx + CTX_char_select_cursor], ebx
    sete al
    mov DWORD PTR [ebp - 24], eax

    # Card box
    mov ecx, (24 | (34 << 8) | (50 << 16))
    mov edx, (65 | (90 << 8) | (125 << 16))
    push 2
    test eax, eax
    jz L_rcs_card_draw
    pop eax
    mov ecx, (32 | (48 << 8) | (70 << 16))
    mov edx, (255 | (230 << 8) | (80 << 16))
    push 3
L_rcs_card_draw:
    push edx
    push ecx
    push 14
    push 430
    push 310
    push 90
    push edi
    push esi
    call _draw_round_box
    add esp, 36

    # Card name & title
    mov ecx, 0x00FFFFFF
    cmp DWORD PTR [ebp - 24], 0
    je L_rcs_nm_col
    mov ecx, (255 | (240 << 8) | (120 << 16))
L_rcs_nm_col:
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push DWORD PTR [L_cs_names + ebx * 4]
    push ecx
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 26
    push 310
    push 102
    push edi
    push esi
    call _draw_text_rect
    add esp, 36

    mov ecx, (140 | (185 << 8) | (210 << 16))
    cmp DWORD PTR [ebp - 24], 0
    je L_rcs_tt_col
    mov ecx, (140 | (230 << 8) | (160 << 16))
L_rcs_tt_col:
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push DWORD PTR [L_cs_titles + ebx * 4]
    push ecx
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 310
    push 128
    push edi
    push esi
    call _draw_text_rect
    add esp, 36

    # Portrait
    mov eax, DWORD PTR [_g_ctx + CTX_portrait_gender + ebx * 4]
    test eax, eax
    jz L_rcs_walk_prev

    mov ecx, 100
    cmp DWORD PTR [_g_ctx + CTX_portrait_h + ebx * 4], 0
    jle L_rcs_pw_ok
    mov DWORD PTR [ebp - 36], 170
    fild DWORD PTR [ebp - 36]
    fimul DWORD PTR [_g_ctx + CTX_portrait_w + ebx * 4]
    fidiv DWORD PTR [_g_ctx + CTX_portrait_h + ebx * 4]
    fistp DWORD PTR [ebp - 28]
    mov ecx, DWORD PTR [ebp - 28]
L_rcs_pw_ok:
    mov DWORD PTR [ebp - 28], ecx   # port_w
    mov eax, 310
    sub eax, ecx
    sar eax, 1
    add eax, edi
    mov DWORD PTR [ebp - 32], eax   # port_x

    mov edx, ecx
    sar edx, 1
    push 90
    push 8
    lea eax, [edx - 6]
    push eax
    push 314                        # 90 + 58 + 170 - 4
    mov eax, DWORD PTR [ebp - 32]
    add eax, edx
    push eax
    push esi
    call _draw_contact_shadow
    add esp, 24

    push DWORD PTR [_g_ctx + CTX_portrait_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_portrait_w + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_portrait_gender + ebx * 4]
    push 170
    push DWORD PTR [ebp - 28]
    push 148                        # 90 + 58
    push DWORD PTR [ebp - 32]
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rcs_walk_prev:
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 6
    div ecx
    and eax, 7                      # walk_frame = (frame/6) % 8
    # index = ((ebx * 4 + DIR_DOWN) * 8 + eax) * 4 = (ebx * 32 + eax) * 4
    mov edx, ebx
    shl edx, 5
    add edx, eax
    mov ecx, DWORD PTR [_g_ctx + CTX_player_walk_sprites + edx * 4]
    test ecx, ecx
    jz L_rcs_desc

    mov eax, DWORD PTR [_g_ctx + CTX_player_walk_w + edx * 4]
    mov DWORD PTR [ebp - 44], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_walk_h + edx * 4]
    mov DWORD PTR [ebp - 48], eax

    mov eax, 40
    cmp DWORD PTR [ebp - 48], 0
    jle L_rcs_prw_ok
    mov DWORD PTR [ebp - 36], 68
    fild DWORD PTR [ebp - 36]
    fimul DWORD PTR [ebp - 44]
    fidiv DWORD PTR [ebp - 48]
    fistp DWORD PTR [ebp - 40]
    mov eax, DWORD PTR [ebp - 40]
L_rcs_prw_ok:
    mov DWORD PTR [ebp - 40], eax   # prev_w

    push ecx                        # save hPrev
    push 110
    push 6
    push 18
    push 387                        # 90 + 242 + 55
    lea eax, [edi + 44]             # cx + 24 + 20
    push eax
    push esi
    call _draw_contact_shadow
    add esp, 24
    pop ecx                         # hPrev

    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp - 44]
    push ecx
    push 68
    push DWORD PTR [ebp - 40]
    push 324                        # 90 + 242 + 60 - 68
    mov eax, 40
    sub eax, DWORD PTR [ebp - 40]
    sar eax, 1
    add eax, edi
    add eax, 24
    push eax
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rcs_desc:
    push (DT_LEFT | DT_WORDBREAK)
    push DWORD PTR [L_cs_descs + ebx * 4]
    push (200 | (220 << 8) | (240 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 106
    push 220
    push 332
    lea eax, [edi + 74]
    push eax
    push esi
    call _draw_text_rect
    add esp, 36

    # Choose button
    lea eax, [L_cs_fmt_norm]
    mov ecx, (32 | (130 << 8) | (58 << 16))
    cmp DWORD PTR [ebp - 24], 0
    je L_rcs_btn_fmt
    lea eax, [L_cs_fmt_foc]
    mov ecx, (45 | (185 << 8) | (80 << 16))
L_rcs_btn_fmt:
    push ecx
    push DWORD PTR [L_cs_names + ebx * 4]
    push eax
    push 64
    lea eax, [ebp - 112]
    push eax
    call _snprintf
    add esp, 16
    pop ecx

    lea eax, [ebp - 112]
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 2
    push 0x00FFFFFF
    push ecx
    push 8
    push 44
    push 260
    push 450                        # 90 + 360
    lea eax, [edi + 25]
    push eax
    push esi
    call _draw_ui_btn
    add esp, 48

    cmp DWORD PTR [ebp - 20], 0
    je L_rcs_next
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rcs_next
    mov DWORD PTR [_g_ctx + CTX_char_select_cursor], ebx
    push ebx
    call _execute_character_select_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rcs_next:
    inc ebx
    jmp L_rcs_loop

L_rcs_footer:
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_cs_footer
    push (210 | (225 << 8) | (240 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 30
    push WINDOW_WIDTH
    push 545
    push 0
    push esi
    call _draw_text_rect
    add esp, 36

    add esp, 112
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# Private: L_draw_stat_bar_row(HDC hdc, const char* label, int value, int max_val,
#                              int x, int y, COLORREF fill_col)
# ------------------------------------------------------------------------------
L_draw_stat_bar_row:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    sub esp, 28                     # [ebp-12]=fw, [ebp-16]=tmp, [ebp-32]=val_str[16]

    mov ebx, DWORD PTR [ebp + 8]    # hdc

    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push DWORD PTR [ebp + 12]       # label
    push (185 | (205 << 8) | (225 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 46
    push DWORD PTR [ebp + 28]       # y
    push DWORD PTR [ebp + 24]       # x
    push ebx
    call _draw_text_rect
    add esp, 36

    # Slot rounded box (x+48, y+2, 248, 14)
    push 1
    push (46 | (62 << 8) | (82 << 16))
    push (14 | (22 << 8) | (32 << 16))
    push 6
    push 14
    push 248
    mov eax, DWORD PTR [ebp + 28]
    add eax, 2
    push eax
    mov eax, DWORD PTR [ebp + 24]
    add eax, 48
    push eax
    push ebx
    call _draw_round_box
    add esp, 36

    # fw = clamp((int)(244 * clamp(value/max_val, 0.05, 1.0)), 6, 244)
    mov eax, DWORD PTR [ebp + 20]   # max_val
    test eax, eax
    jle L_dsbr_min
    fild DWORD PTR [ebp + 16]       # value
    fidiv DWORD PTR [ebp + 20]
    fld1
    fucomip st(0), st(1)
    jae L_dsbr_chk_lo
    fstp st(0)
    fld1
L_dsbr_chk_lo:
    fld DWORD PTR [L_f_005]
    fucomip st(0), st(1)
    jbe L_dsbr_mul
    fstp st(0)
    fld DWORD PTR [L_f_005]
L_dsbr_mul:
    mov DWORD PTR [ebp - 16], 244
    fimul DWORD PTR [ebp - 16]
    fistp DWORD PTR [ebp - 12]
    cmp DWORD PTR [ebp - 12], 6
    jge L_dsbr_fill
L_dsbr_min:
    mov DWORD PTR [ebp - 12], 6

L_dsbr_fill:
    push DWORD PTR [ebp + 32]       # fill_col
    call _CreateSolidBrush@4
    mov esi, eax
    push esi
    push ebx
    call _SelectObject@8
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push ebx
    call _SelectObject@8

    push 4
    push 4
    mov eax, DWORD PTR [ebp + 28]
    add eax, 14
    push eax
    mov eax, DWORD PTR [ebp + 24]
    add eax, 50
    add eax, DWORD PTR [ebp - 12]
    push eax
    mov eax, DWORD PTR [ebp + 28]
    add eax, 4
    push eax
    mov eax, DWORD PTR [ebp + 24]
    add eax, 50
    push eax
    push ebx
    call _RoundRect@28
    push esi
    call _DeleteObject@4

    push DWORD PTR [ebp + 16]
    push OFFSET L_fmt_d
    push 16
    lea eax, [ebp - 32]
    push eax
    call _snprintf
    add esp, 16

    push (DT_RIGHT | DT_VCENTER | DT_SINGLELINE)
    lea eax, [ebp - 32]
    push eax
    push (245 | (250 << 8) | (255 << 16))
    push 0
    push 18
    push 48
    push DWORD PTR [ebp + 28]
    mov eax, DWORD PTR [ebp + 24]
    add eax, 302                    # 48 + 248 + 6
    push eax
    push ebx
    call _draw_text_rect
    add esp, 36

    add esp, 28
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void render_starter_select(HDC hdc)
# ==============================================================================
.globl _render_starter_select
.def _render_starter_select; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_starter_select] Renderiza a tela de escolha do Lolomon inicial no Laboratorio
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_starter_select:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 960
    # [ebp - 744] = Pokemon p (732 B)
    # [ebp - 748] = idx
    # [ebp - 752] = accent
    # [ebp - 756] = float_dy
    # [ebp - 760] = hov0, [ebp - 764] = hov1
    # [ebp - 800] = upper_name[32]
    # [ebp - 832] = num_tag[32]
    # [ebp - 864] = mstats[32]
    # [ebp - 940] = lv7_buf / btn0_lbl (76 B)

    mov esi, DWORD PTR [ebp + 8]    # hdc
    mov eax, DWORD PTR [_g_ctx + CTX_starter_inspect_idx]
    test eax, eax
    js L_rss_idx0
    cmp eax, 2
    jle L_rss_idx_ok
L_rss_idx0:
    xor eax, eax
L_rss_idx_ok:
    mov DWORD PTR [ebp - 748], eax  # idx

    # Create starter Pokemon (id = idx + 1, level = 5)
    push 5
    inc eax
    push eax
    lea edi, [ebp - 744]            # &p
    push edi
    call _create_creature_by_id
    add esp, 12

    mov ebx, DWORD PTR [ebp - 748]  # idx
    mov eax, DWORD PTR [L_ss_accent_cols + ebx * 4]
    mov DWORD PTR [ebp - 752], eax  # accent

    # 1. Background
    mov eax, DWORD PTR [_g_ctx + CTX_starter_bg_hbm + ebx * 4]
    test eax, eax
    jz L_rss_bg_fb
    push DWORD PTR [_g_ctx + CTX_starter_bg_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_starter_bg_w + ebx * 4]
    push eax
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push esi
    call _draw_alpha_bitmap
    add esp, 32
    jmp L_rss_particles

L_rss_bg_fb:
    push DWORD PTR [L_ss_dark_fills + ebx * 4]
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push esi
    call _draw_fill_rect
    add esp, 24

L_rss_particles:
    # 2. 12 animated elemental particles
    mov eax, (145 | (240 << 8) | (255 << 16))
    cmp ebx, 0
    jne L_rss_pc1
    mov eax, (130 | (255 << 8) | (165 << 16))
    jmp L_rss_pc_ok
L_rss_pc1:
    cmp ebx, 1
    jne L_rss_pc_ok
    mov eax, (255 | (190 << 8) | (80 << 16))
L_rss_pc_ok:
    mov DWORD PTR [ebp - 760], eax  # pcol
    xor ebx, ebx                    # pt = 0..11
L_rss_pt_loop:
    cmp ebx, 12
    jge L_rss_header

    mov ecx, ebx
    and ecx, 1
    add ecx, 2                      # (pt % 2) + 2
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    div ecx
    imul ecx, ebx, 29
    add eax, ecx
    xor edx, edx
    mov ecx, 290
    div ecx
    lea eax, [edx + 48]             # px
    push eax                        # save px

    mov ecx, ebx
    and ecx, 1
    inc ecx                         # 1 + (pt % 2)
    imul eax, DWORD PTR [_g_ctx + CTX_frame_count], 1
    imul eax, ecx
    imul ecx, ebx, 31
    add eax, ecx
    xor edx, edx
    mov ecx, 275
    div ecx
    mov eax, 368
    sub eax, edx                    # py

    mov ecx, ebx
    and ecx, 1
    add ecx, 2                      # pr
    pop edx                         # px

    push DWORD PTR [ebp - 760]      # pcol
    push ecx
    push ecx
    push eax
    push edx
    push esi
    call L_draw_filled_circle
    add esp, 24

    inc ebx
    jmp L_rss_pt_loop

L_rss_header:
    mov ebx, DWORD PTR [ebp - 748]  # idx
    # 3. Top header
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push DWORD PTR [L_ss_headers + ebx * 4]
    push (248 | (252 << 8) | (255 << 16))
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 42
    push 608
    push 10
    push 96
    push esi
    call _draw_text_rect
    add esp, 36

    # 4. Left stage: floating front sprite + shadow
    fild DWORD PTR [_g_ctx + CTX_frame_count]
    fmul DWORD PTR [L_f_0085]
    fsin
    fmul DWORD PTR [L_f_45]
    fistp DWORD PTR [ebp - 756]     # float_dy

    push 110
    push 12
    push 56
    push 344
    push 195
    push esi
    call _draw_contact_shadow
    add esp, 24

    mov eax, DWORD PTR [edi + PKMN_SPRITE_ID]
    mov ecx, DWORD PTR [_g_ctx + CTX_front_sprites + eax * 4]
    test ecx, ecx
    jz L_rss_pedestal
    push DWORD PTR [_g_ctx + CTX_front_h + eax * 4]
    push DWORD PTR [_g_ctx + CTX_front_w + eax * 4]
    push ecx
    push 192
    push 192
    mov edx, 144
    add edx, DWORD PTR [ebp - 756]
    push edx
    push 99
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rss_pedestal:
    push 31
    lea eax, [edi + PKMN_NAME]
    push eax
    lea eax, [ebp - 800]
    push eax
    call _strncpy
    add esp, 12
    mov BYTE PTR [ebp - 800 + 31], 0
    lea eax, [ebp - 800]
    call L_str_to_upper

    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    lea eax, [ebp - 800]
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 32
    push 322
    push 412
    push 34
    push esi
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [edi + PKMN_TYPE1]
    call _get_type_color
    add esp, 4
    call L_hex_to_colorref
    push 1
    push (245 | (250 << 8) | (255 << 16))
    push eax
    push 8
    push 26
    push 114
    push 450
    push 72
    push esi
    call _draw_round_box
    add esp, 36

    push DWORD PTR [edi + PKMN_TYPE1]
    call _get_type_name
    add esp, 4
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 26
    push 114
    push 450
    push 72
    push esi
    call _draw_text_rect
    add esp, 36

    push 1
    push DWORD PTR [ebp - 752]      # accent
    push (22 | (34 << 8) | (52 << 16))
    push 8
    push 26
    push 118
    push 450
    push 198
    push esi
    call _draw_round_box
    add esp, 36

    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_ss_lv5
    push (255 | (230 << 8) | (110 << 16))
    push 0
    push 26
    push 118
    push 450
    push 198
    push esi
    call _draw_text_rect
    add esp, 36

    # 5. Right Dossier Panel
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_ss_dossier
    push DWORD PTR [ebp - 752]
    push DWORD PTR [_g_ctx + CTX_font_info]
    push 20
    push 192
    push 96
    push 400
    push esi
    call _draw_text_rect
    add esp, 36

    lea eax, [ebx + 1]
    push eax
    push OFFSET L_ss_fmt_tag
    push 24
    lea eax, [ebp - 832]
    push eax
    call _snprintf
    add esp, 16

    push (DT_RIGHT | DT_VCENTER | DT_SINGLELINE)
    lea eax, [ebp - 832]
    push eax
    push (180 | (200 << 8) | (220 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 20
    push 156
    push 96
    push 596
    push esi
    call _draw_text_rect
    add esp, 36

    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push DWORD PTR [L_ss_roles + ebx * 4]
    push (220 | (234 << 8) | (248 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 18
    push 352
    push 120
    push 400
    push esi
    call _draw_text_rect
    add esp, 36

    # 4 stat bar rows
    push (88 | (230 << 8) | (132 << 16))
    push 148
    push 400
    push 46
    push DWORD PTR [edi + PKMN_MAX_HP]
    push OFFSET L_str_hp
    push esi
    call L_draw_stat_bar_row
    add esp, 28

    push (255 | (124 << 8) | (68 << 16))
    push 174
    push 400
    push 13
    push DWORD PTR [edi + PKMN_ATTACK]
    push OFFSET L_ss_atq
    push esi
    call L_draw_stat_bar_row
    add esp, 28

    push (92 | (178 << 8) | (255 << 16))
    push 200
    push 400
    push 13
    push DWORD PTR [edi + PKMN_DEFENSE]
    push OFFSET L_ss_def
    push esi
    call L_draw_stat_bar_row
    add esp, 28

    push (248 | (212 << 8) | (72 << 16))
    push 226
    push 400
    push 13
    push DWORD PTR [edi + PKMN_AGILITY]
    push OFFSET L_ss_agi
    push esi
    call L_draw_stat_bar_row
    add esp, 28

    # Initial moves header + 2 cards
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_ss_moves_hdr
    push (165 | (190 << 8) | (215 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 16
    push 352
    push 250
    push 400
    push esi
    call _draw_text_rect
    add esp, 36

    xor ebx, ebx                    # m = 0..1
L_rss_mv_loop:
    cmp ebx, 2
    jge L_rss_lv7

    mov eax, 400
    test ebx, ebx
    jz L_rss_mx_ok
    mov eax, 580
L_rss_mx_ok:
    mov DWORD PTR [ebp - 760], eax  # mx
    imul eax, ebx, MOVE_SIZE
    lea eax, [edi + PKMN_MOVES + eax]
    mov DWORD PTR [ebp - 764], eax  # mv

    push DWORD PTR [eax + MOVE_TYPE]
    call _get_type_color
    add esp, 4
    call L_hex_to_colorref
    push eax                        # save m_col

    push 1
    push eax
    push (18 | (28 << 8) | (42 << 16))
    push 8
    push 58
    push 172
    push 268
    push DWORD PTR [ebp - 760]
    push esi
    call _draw_round_box
    add esp, 36

    mov ecx, DWORD PTR [ebp - 764]
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    lea eax, [ecx + MOVE_NAME]
    push eax
    push (248 | (252 << 8) | (255 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 20
    push 156
    push 274
    mov eax, DWORD PTR [ebp - 760]
    add eax, 8
    push eax
    push esi
    call _draw_text_rect
    add esp, 36

    pop eax                         # m_col
    push 1
    push eax
    push eax
    push 5
    push 19
    push 62
    push 299
    mov eax, DWORD PTR [ebp - 760]
    add eax, 8
    push eax
    push esi
    call _draw_round_box
    add esp, 36

    mov ecx, DWORD PTR [ebp - 764]
    push DWORD PTR [ecx + MOVE_TYPE]
    call _get_type_name
    add esp, 4
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 19
    push 62
    push 299
    mov eax, DWORD PTR [ebp - 760]
    add eax, 8
    push eax
    push esi
    call _draw_text_rect
    add esp, 36

    mov ecx, DWORD PTR [ebp - 764]
    push DWORD PTR [ecx + MOVE_MAX_PP]
    push DWORD PTR [ecx + MOVE_POWER]
    push OFFSET L_ss_fmt_mstats
    push 32
    lea eax, [ebp - 864]
    push eax
    call _snprintf
    add esp, 20

    push (DT_RIGHT | DT_VCENTER | DT_SINGLELINE)
    lea eax, [ebp - 864]
    push eax
    push (215 | (228 << 8) | (240 << 16))
    push 0
    push 19
    push 92
    push 299
    mov eax, DWORD PTR [ebp - 760]
    add eax, 74
    push eax
    push esi
    call _draw_text_rect
    add esp, 36

    inc ebx
    jmp L_rss_mv_loop

L_rss_lv7:
    mov ebx, DWORD PTR [ebp - 748]  # idx
    lea eax, [edi + PKMN_MOVES + 2 * MOVE_SIZE]
    push DWORD PTR [eax + MOVE_POWER]
    lea edx, [eax + MOVE_NAME]
    push edx
    push OFFSET L_ss_fmt_lv7
    push 72
    lea eax, [ebp - 940]
    push eax
    call _snprintf
    add esp, 20

    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    lea eax, [ebp - 940]
    push eax
    push DWORD PTR [ebp - 752]
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 19
    push 352
    push 329
    push 400
    push esi
    call _draw_text_rect
    add esp, 36

    # Forte / Fraco rows
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_ss_forte
    push (120 | (245 << 8) | (165 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 20
    push 60
    push 353
    push 400
    push esi
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [L_ss_strong + ebx * 4]
    push (230 | (255 << 8) | (238 << 16))
    push 0
    push 1
    push (80 | (220 << 8) | (130 << 16))
    push (22 | (82 << 8) | (52 << 16))
    push 6
    push 20
    push 200
    push 353
    push 462
    push esi
    call _draw_ui_btn
    add esp, 48

    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_ss_fraco
    push (255 | (150 << 8) | (120 << 16))
    push 0
    push 20
    push 60
    push 377
    push 400
    push esi
    call _draw_text_rect
    add esp, 36

    push DWORD PTR [L_ss_weak + ebx * 4]
    push (255 | (228 << 8) | (228 << 16))
    push 0
    push 1
    push (235 | (105 << 8) | (105 << 16))
    push (88 | (32 << 8) | (36 << 16))
    push 6
    push 20
    push 200
    push 377
    push 462
    push esi
    call _draw_ui_btn
    add esp, 48

    # Prof. Carvalho tip box
    push 1
    push (58 | (86 << 8) | (118 << 16))
    push (14 | (22 << 8) | (34 << 16))
    push 10
    push 77
    push 352
    push 405
    push 400
    push esi
    call _draw_round_box
    add esp, 36

    mov eax, DWORD PTR [_g_ctx + CTX_lab_prof_portrait_hbm]
    test eax, eax
    jz L_rss_prof_txt
    push DWORD PTR [_g_ctx + CTX_lab_prof_portrait_h]
    push DWORD PTR [_g_ctx + CTX_lab_prof_portrait_w]
    push eax
    push 58
    push 58
    push 414
    push 408
    push esi
    call _draw_alpha_bitmap
    add esp, 32

L_rss_prof_txt:
    push (DT_LEFT | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_ss_prof_hdr
    push (255 | (215 << 8) | (95 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 16
    push 270
    push 410
    push 474
    push esi
    call _draw_text_rect
    add esp, 36

    push (DT_LEFT | DT_WORDBREAK)
    push DWORD PTR [L_ss_tips + ebx * 4]
    push (220 | (232 << 8) | (245 << 16))
    push 0
    push 50
    push 270
    push 428
    push 474
    push esi
    call _draw_text_rect
    add esp, 36

    # 6. Dock buttons (76..458, 523..566) and (478..724, 523..566)
    mov DWORD PTR [ebp - 760], 0    # hov0
    mov DWORD PTR [ebp - 764], 0    # hov1
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je L_rss_btns
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 523
    jl L_rss_btns
    cmp eax, 566
    jg L_rss_btns
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 76
    jl L_rss_chk_h1
    cmp eax, 458
    jg L_rss_chk_h1
    mov DWORD PTR [ebp - 760], 1
    mov DWORD PTR [_g_ctx + CTX_starter_btn_cursor], 0
    jmp L_rss_btns
L_rss_chk_h1:
    cmp eax, 478
    jl L_rss_btns
    cmp eax, 724
    jg L_rss_btns
    mov DWORD PTR [ebp - 764], 1
    mov DWORD PTR [_g_ctx + CTX_starter_btn_cursor], 1

L_rss_btns:
    # Button 0 fill color
    cmp DWORD PTR [_g_ctx + CTX_starter_btn_cursor], 0
    je L_rss_b0_foc
    mov ecx, (28 | (128 << 8) | (188 << 16))
    cmp ebx, 0
    jne L_rss_b0_n1
    mov ecx, (34 | (148 << 8) | (78 << 16))
    jmp L_rss_b0_n_ok
L_rss_b0_n1:
    cmp ebx, 1
    jne L_rss_b0_n_ok
    mov ecx, (192 | (74 << 8) | (28 << 16))
L_rss_b0_n_ok:
    lea eax, [L_ss_fmt_btn0]
    mov edx, DWORD PTR [ebp - 752]
    mov edi, 1
    jmp L_rss_b0_draw

L_rss_b0_foc:
    mov ecx, (36 | (154 << 8) | (222 << 16))
    cmp ebx, 0
    jne L_rss_b0_f1
    mov ecx, (44 | (178 << 8) | (94 << 16))
    jmp L_rss_b0_f_ok
L_rss_b0_f1:
    cmp ebx, 1
    jne L_rss_b0_f_ok
    mov ecx, (222 | (92 << 8) | (36 << 16))
L_rss_b0_f_ok:
    lea eax, [L_ss_fmt_btn0_foc]
    mov edx, (255 | (230 << 8) | (90 << 16))
    mov edi, 3

L_rss_b0_draw:
    push edi
    push edx
    push ecx
    lea ecx, [ebp - 800]
    push ecx
    push eax
    push 64
    lea eax, [ebp - 940]
    push eax
    call _snprintf
    add esp, 16
    pop ecx
    pop edx
    pop edi

    lea eax, [ebp - 940]
    push eax
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_info]
    push edi
    push edx
    push ecx
    push 10
    push 43
    push 382
    push 523
    push 76
    push esi
    call _draw_ui_btn
    add esp, 48

    # Button 1: VOLTAR
    cmp DWORD PTR [_g_ctx + CTX_starter_btn_cursor], 1
    je L_rss_b1_foc
    push OFFSET L_str_voltar
    push (205 | (218 << 8) | (235 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 1
    push (95 | (118 << 8) | (145 << 16))
    push (28 | (38 << 8) | (54 << 16))
    jmp L_rss_b1_draw
L_rss_b1_foc:
    push OFFSET L_str_voltar_foc
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 3
    push (255 | (230 << 8) | (90 << 16))
    push (56 | (74 << 8) | (98 << 16))
L_rss_b1_draw:
    push 10
    push 43
    push 246
    push 523
    push 478
    push esi
    call _draw_ui_btn
    add esp, 48

    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je L_rss_footer
    cmp DWORD PTR [ebp - 760], 0
    je L_rss_chk_c1
    mov DWORD PTR [_g_ctx + CTX_starter_btn_cursor], 0
    push ebx
    call _execute_starter_select_action
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    jmp L_rss_footer
L_rss_chk_c1:
    cmp DWORD PTR [ebp - 764], 0
    je L_rss_footer
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_starter_btn_cursor], 1
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

L_rss_footer:
    push (DT_CENTER | DT_VCENTER | DT_SINGLELINE)
    push OFFSET L_ss_footer
    push (170 | (192 << 8) | (215 << 16))
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 21
    push WINDOW_WIDTH
    push 574
    push 0
    push esi
    call _draw_text_rect
    add esp, 36

    add esp, 960
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void init_common_window_and_assets(int initial_bg)
# ==============================================================================
.globl _init_common_window_and_assets
.def _init_common_window_and_assets; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _init_common_window_and_assets] Inicializa GDI+, fontes, buffers de Double Buffering e carrega todos os ~279 sprites/fundos
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_init_common_window_and_assets:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 260
    # [ebp-28]  = GdiplusStartupInput (16 B)
    # [ebp-68]  = WNDCLASSA (40 B)
    # [ebp-84]  = RECT wr (16 B)
    # [ebp-88]  = hInstance
    # [ebp-92]  = hdcWin
    # [ebp-96]  = font_face
    # [ebp-100] = loop var g / p
    # [ebp-104] = loop var d
    # [ebp-240] = path_buf[128]

    # 1. Start GDI+
    mov DWORD PTR [ebp - 28 + GDSI_GdiplusVersion], 1
    mov DWORD PTR [ebp - 28 + GDSI_DebugEventCallback], 0
    mov DWORD PTR [ebp - 28 + GDSI_SuppressBackgroundThread], 0
    mov DWORD PTR [ebp - 28 + GDSI_SuppressExternalCodecs], 0
    push 0
    lea eax, [ebp - 28]
    push eax
    push OFFSET g_gdip_token
    call _GdiplusStartup@12

    # 2. Register Win32 Window Class
    push 0
    call _GetModuleHandleA@4
    mov DWORD PTR [ebp - 88], eax   # hInstance

    push WC_SIZE
    push 0
    lea eax, [ebp - 68]
    push eax
    call _memset
    add esp, 12

    mov DWORD PTR [ebp - 68 + WC_lpfnWndProc], OFFSET _WndProc@16
    mov eax, DWORD PTR [ebp - 88]
    mov DWORD PTR [ebp - 68 + WC_hInstance], eax
    mov DWORD PTR [ebp - 68 + WC_lpszClassName], OFFSET L_win_class

    push IDC_ARROW
    push 0
    call _LoadCursorA@8
    mov DWORD PTR [ebp - 68 + WC_hCursor], eax

    push IDI_APPLICATION
    push 0
    call _LoadIconA@8
    mov DWORD PTR [ebp - 68 + WC_hIcon], eax

    lea eax, [ebp - 68]
    push eax
    call _RegisterClassA@4

    # 3. AdjustWindowRect & CreateWindowExA
    mov DWORD PTR [ebp - 84 + RECT_left], 0
    mov DWORD PTR [ebp - 84 + RECT_top], 0
    mov DWORD PTR [ebp - 84 + RECT_right], WINDOW_WIDTH
    mov DWORD PTR [ebp - 84 + RECT_bottom], WINDOW_HEIGHT

    push 0
    push WS_MAIN_FIXED
    lea eax, [ebp - 84]
    push eax
    call _AdjustWindowRect@12

    mov eax, DWORD PTR [ebp - 84 + RECT_bottom]
    sub eax, DWORD PTR [ebp - 84 + RECT_top]
    mov edx, DWORD PTR [ebp - 84 + RECT_right]
    sub edx, DWORD PTR [ebp - 84 + RECT_left]

    push 0
    push DWORD PTR [ebp - 88]
    push 0
    push 0
    push eax                        # height
    push edx                        # width
    push CW_USEDEFAULT
    push CW_USEDEFAULT
    push WS_MAIN_FIXED
    push OFFSET L_win_title
    push OFFSET L_win_class
    push 0
    call _CreateWindowExA@48
    mov DWORD PTR [_g_hwnd], eax
    test eax, eax
    jnz L_init_win_ok

    push OFFSET L_err_win
    call _printf
    add esp, 4
    jmp L_init_ret

L_init_win_ok:
    mov DWORD PTR [_g_ctx + CTX_mouse_x], -1
    mov DWORD PTR [_g_ctx + CTX_mouse_y], -1
    mov DWORD PTR [_g_ctx + CTX_mouse_active], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_tracking], 0
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

    push DWORD PTR [_g_hwnd]
    call _GetDC@4
    mov DWORD PTR [ebp - 92], eax   # hdcWin
    mov esi, eax                    # keep hdcWin in esi

    # 4. Load pixel font (exe-relative with fallback)
    push MAX_PATH
    push OFFSET g_font_rel_path
    push OFFSET L_font_file
    call _get_exe_rel_path
    add esp, 12

    push 0
    push FR_PRIVATE
    push OFFSET g_font_rel_path
    call _AddFontResourceExA@12
    test eax, eax
    jg L_init_fnt_loaded
    push 0
    push FR_PRIVATE
    push OFFSET L_font_file
    call _AddFontResourceExA@12
L_init_fnt_loaded:
    mov DWORD PTR [_g_ctx + CTX_font_loaded], eax
    lea edx, [L_font_segoe]
    test eax, eax
    jle L_init_fnt_face
    lea edx, [L_font_press_start]
L_init_fnt_face:
    mov DWORD PTR [ebp - 96], edx   # font_face

    # Create 7 fonts
    # font_title (18, CLEARTYPE)
    push edx
    push DEFAULT_PITCH
    push CLEARTYPE_QUALITY
    push CLIP_DEFAULT_PRECIS
    push OUT_DEFAULT_PRECIS
    push DEFAULT_CHARSET
    push 0
    push 0
    push 0
    push FW_NORMAL
    push 0
    push 0
    push 0
    push 18
    call _CreateFontA@56
    mov DWORD PTR [_g_ctx + CTX_font_title], eax

    # font_dialog (16, CLEARTYPE)
    push DWORD PTR [ebp - 96]
    push DEFAULT_PITCH
    push CLEARTYPE_QUALITY
    push CLIP_DEFAULT_PRECIS
    push OUT_DEFAULT_PRECIS
    push DEFAULT_CHARSET
    push 0
    push 0
    push 0
    push FW_NORMAL
    push 0
    push 0
    push 0
    push 16
    call _CreateFontA@56
    mov DWORD PTR [_g_ctx + CTX_font_dialog], eax

    # font_move_name (15, CLEARTYPE)
    push DWORD PTR [ebp - 96]
    push DEFAULT_PITCH
    push CLEARTYPE_QUALITY
    push CLIP_DEFAULT_PRECIS
    push OUT_DEFAULT_PRECIS
    push DEFAULT_CHARSET
    push 0
    push 0
    push 0
    push FW_NORMAL
    push 0
    push 0
    push 0
    push 15
    call _CreateFontA@56
    mov DWORD PTR [_g_ctx + CTX_font_move_name], eax

    # font_pokemon_name (16, CLEARTYPE)
    push DWORD PTR [ebp - 96]
    push DEFAULT_PITCH
    push CLEARTYPE_QUALITY
    push CLIP_DEFAULT_PRECIS
    push OUT_DEFAULT_PRECIS
    push DEFAULT_CHARSET
    push 0
    push 0
    push 0
    push FW_NORMAL
    push 0
    push 0
    push 0
    push 16
    call _CreateFontA@56
    mov DWORD PTR [_g_ctx + CTX_font_pokemon_name], eax

    # font_info (13, CLEARTYPE)
    push DWORD PTR [ebp - 96]
    push DEFAULT_PITCH
    push CLEARTYPE_QUALITY
    push CLIP_DEFAULT_PRECIS
    push OUT_DEFAULT_PRECIS
    push DEFAULT_CHARSET
    push 0
    push 0
    push 0
    push FW_NORMAL
    push 0
    push 0
    push 0
    push 13
    call _CreateFontA@56
    mov DWORD PTR [_g_ctx + CTX_font_info], eax

    # font_small_pixel (11, NONANTIALIASED)
    push DWORD PTR [ebp - 96]
    push DEFAULT_PITCH
    push NONANTIALIASED_QUALITY
    push CLIP_DEFAULT_PRECIS
    push OUT_DEFAULT_PRECIS
    push DEFAULT_CHARSET
    push 0
    push 0
    push 0
    push FW_NORMAL
    push 0
    push 0
    push 0
    push 11
    call _CreateFontA@56
    mov DWORD PTR [_g_ctx + CTX_font_small_pixel], eax

    # font_tiny_pixel (9, NONANTIALIASED)
    push DWORD PTR [ebp - 96]
    push DEFAULT_PITCH
    push NONANTIALIASED_QUALITY
    push CLIP_DEFAULT_PRECIS
    push OUT_DEFAULT_PRECIS
    push DEFAULT_CHARSET
    push 0
    push 0
    push 0
    push FW_NORMAL
    push 0
    push 0
    push 0
    push 9
    call _CreateFontA@56
    mov DWORD PTR [_g_ctx + CTX_font_tiny_pixel], eax

    # 5. Initial battle background + player/enemy sprites
    mov eax, DWORD PTR [ebp + 8]    # initial_bg
    call L_get_bg_path
    push OFFSET _g_ctx + CTX_bg_h
    push OFFSET _g_ctx + CTX_bg_w
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_bg_bitmap], eax

    mov eax, DWORD PTR [_g_ctx + CTX_player + PKMN_SPRITE_ID]
    test eax, eax
    jg L_init_ps_ok
    mov eax, 1
L_init_ps_ok:
    push eax
    push OFFSET L_fmt_back_sprite
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    push OFFSET _g_ctx + CTX_player_sprite_h
    push OFFSET _g_ctx + CTX_player_sprite_w
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_player_sprite], eax

    mov eax, DWORD PTR [_g_ctx + CTX_enemy + PKMN_SPRITE_ID]
    test eax, eax
    jg L_init_es_ok
    mov eax, 1
L_init_es_ok:
    push eax
    push OFFSET L_fmt_front_sprite
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    push OFFSET _g_ctx + CTX_enemy_sprite_h
    push OFFSET _g_ctx + CTX_enemy_sprite_w
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_enemy_sprite], eax

    # 6. Icon & Front sprites (1..11)
    mov ebx, 1
L_init_mon_loop:
    cmp ebx, 11
    jg L_init_maps

    push ebx
    push OFFSET L_fmt_icon_sprite
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_icon_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_icon_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_icon_sprites + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_front_sprite
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_front_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_front_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_front_sprites + ebx * 4], eax

    inc ebx
    jmp L_init_mon_loop

L_init_maps:
    # 7. Overworld Maps (0..MAP_COUNT-1)
    xor ebx, ebx
L_init_map_loop:
    cmp ebx, MAP_COUNT
    jge L_init_player_sprites

    lea eax, [_g_ctx + CTX_map_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_map_w + ebx * 4]
    push eax
    push DWORD PTR [L_tbl_map_files + ebx * 4]
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_map_bitmaps + ebx * 4], eax

    inc ebx
    jmp L_init_map_loop

L_init_player_sprites:
    # 8. Player idle/walk/run sprites + portraits
    mov DWORD PTR [ebp - 100], 0    # g = 0..1
L_init_g_loop:
    cmp DWORD PTR [ebp - 100], 2
    jge L_init_uibar

    mov DWORD PTR [ebp - 104], 0    # d = 0..3
L_init_d_loop:
    cmp DWORD PTR [ebp - 104], 4
    jge L_init_portrait

    # idle idx = g*4 + d
    mov edi, DWORD PTR [ebp - 100]
    shl edi, 2
    add edi, DWORD PTR [ebp - 104]

    push DWORD PTR [L_tbl_p_idle + edi * 4]
    push OFFSET L_fmt_player_upd
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16

    lea eax, [_g_ctx + CTX_player_idle_h + edi * 4]
    push eax
    lea eax, [_g_ctx + CTX_player_idle_w + edi * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_player_idle_sprites + edi * 4], eax

    # f = 0..7
    xor ebx, ebx
L_init_f_loop:
    cmp ebx, PLAYER_WALK_FRAMES
    jge L_init_d_next

    # src4 idx = (g*4 + d)*4 + (f >> 1)
    mov eax, edi
    shl eax, 2
    mov edx, ebx
    shr edx, 1
    add eax, edx
    push eax                        # save src4 idx

    # dst8 idx = (g*4 + d)*8 + f
    mov ecx, edi
    shl ecx, 3
    add ecx, ebx
    push ecx                        # save dst8 idx

    # walk
    push DWORD PTR [L_tbl_p_walk4 + eax * 4]
    push OFFSET L_fmt_player_upd
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16

    mov ecx, DWORD PTR [esp]        # dst8
    lea eax, [_g_ctx + CTX_player_walk_h + ecx * 4]
    push eax
    lea eax, [_g_ctx + CTX_player_walk_w + ecx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov ecx, DWORD PTR [esp]
    mov DWORD PTR [_g_ctx + CTX_player_walk_sprites + ecx * 4], eax

    # run
    mov eax, DWORD PTR [esp + 4]    # src4
    push DWORD PTR [L_tbl_p_run4 + eax * 4]
    push OFFSET L_fmt_player_upd
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16

    mov ecx, DWORD PTR [esp]        # dst8
    lea eax, [_g_ctx + CTX_player_run_h + ecx * 4]
    push eax
    lea eax, [_g_ctx + CTX_player_run_w + ecx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    pop ecx                         # dst8
    add esp, 4                      # pop src4
    mov DWORD PTR [_g_ctx + CTX_player_run_sprites + ecx * 4], eax

    inc ebx
    jmp L_init_f_loop

L_init_d_next:
    inc DWORD PTR [ebp - 104]
    jmp L_init_d_loop

L_init_portrait:
    mov ebx, DWORD PTR [ebp - 100]
    push DWORD PTR [L_tbl_genders + ebx * 4]
    push OFFSET L_fmt_portrait
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16

    lea eax, [_g_ctx + CTX_portrait_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_portrait_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_portrait_gender + ebx * 4], eax

    inc DWORD PTR [ebp - 100]
    jmp L_init_g_loop

L_init_uibar:
    # 9. UI bottom bar
    push OFFSET _g_ctx + CTX_ui_bar_h
    push OFFSET _g_ctx + CTX_ui_bar_w
    push OFFSET L_ui_bar_path
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_ui_bar_bitmap], eax

    # 10. 9 Attack Effect animations
    xor ebx, ebx
L_init_fx_loop:
    cmp ebx, 9
    jge L_init_cap_sprites
    imul edi, ebx, 12
    push DWORD PTR [L_tbl_fx_list + edi + 8]
    push DWORD PTR [L_tbl_fx_list + edi + 4]
    mov eax, DWORD PTR [L_tbl_fx_list + edi]
    lea eax, [_g_ctx + eax]
    push eax
    push esi
    call _load_effect_anim
    add esp, 16
    inc ebx
    jmp L_init_fx_loop

L_init_cap_sprites:
    # 11. 5 Capture sprites
    xor ebx, ebx
L_init_cap_loop:
    cmp ebx, 5
    jge L_init_single_imgs
    push ebx
    push OFFSET L_fmt_capture_fx
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_capture_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_capture_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_capture_sprites + ebx * 4], eax
    inc ebx
    jmp L_init_cap_loop

L_init_single_imgs:
    # 12. 27 Single static images (table-driven)
    xor ebx, ebx
L_init_si_loop:
    cmp ebx, 27
    jge L_init_grass_patches
    mov edi, ebx
    shl edi, 4                      # * 16 bytes per entry
    mov eax, DWORD PTR [L_tbl_single_imgs + edi + 8]
    lea eax, [_g_ctx + eax]
    push eax
    mov eax, DWORD PTR [L_tbl_single_imgs + edi + 4]
    lea eax, [_g_ctx + eax]
    push eax
    push DWORD PTR [L_tbl_single_imgs + edi + 12]
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov edx, DWORD PTR [L_tbl_single_imgs + edi]
    mov DWORD PTR [_g_ctx + edx], eax
    inc ebx
    jmp L_init_si_loop

L_init_grass_patches:
    # 13. Bosque grass patches [4][4]
    mov DWORD PTR [ebp - 100], 0    # p = 0..3
L_init_gp_p:
    cmp DWORD PTR [ebp - 100], 4
    jge L_init_4frames
    xor ebx, ebx                    # f = 0..3
L_init_gp_f:
    cmp ebx, 4
    jge L_init_gp_p_next
    mov edi, DWORD PTR [ebp - 100]
    push ebx
    lea eax, [edi + 1]
    push eax
    push OFFSET L_fmt_grass_patch
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 20
    lea eax, [_g_ctx + CTX_bosque_grass_patch_h + edi * 4]
    push eax
    lea eax, [_g_ctx + CTX_bosque_grass_patch_w + edi * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    shl edi, 2
    add edi, ebx
    mov DWORD PTR [_g_ctx + CTX_bosque_grass_patch_hbm + edi * 4], eax
    inc ebx
    jmp L_init_gp_f
L_init_gp_p_next:
    inc DWORD PTR [ebp - 100]
    jmp L_init_gp_p

L_init_4frames:
    # 14. 4-frame Bosque & Vila animations
    xor ebx, ebx
L_init_4f_loop:
    cmp ebx, 4
    jge L_init_doors

    push ebx
    push OFFSET L_fmt_grass_fg
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    push OFFSET _g_ctx + CTX_bosque_grass_fg_h
    push OFFSET _g_ctx + CTX_bosque_grass_fg_w
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_bosque_grass_fg_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_grass_step
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    push OFFSET _g_ctx + CTX_bosque_grass_stepped_h
    push OFFSET _g_ctx + CTX_bosque_grass_stepped_w
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_bosque_grass_stepped_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_grass_rustle
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    push OFFSET _g_ctx + CTX_bosque_grass_rustle_h
    push OFFSET _g_ctx + CTX_bosque_grass_rustle_w
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_bosque_grass_rustle_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_wind_leaf
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    push OFFSET _g_ctx + CTX_bosque_wind_leaf_h
    push OFFSET _g_ctx + CTX_bosque_wind_leaf_w
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_bosque_wind_leaf_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_b_lake1
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    push OFFSET _g_ctx + CTX_bosque_water_lake1_h
    push OFFSET _g_ctx + CTX_bosque_water_lake1_w
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_bosque_water_lake1_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_b_lake2
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    push OFFSET _g_ctx + CTX_bosque_water_lake2_h
    push OFFSET _g_ctx + CTX_bosque_water_lake2_w
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_bosque_water_lake2_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_v_lake
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_vila_water_lake_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_vila_water_lake_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_vila_water_lake_hbm + ebx * 4], eax

    inc ebx
    jmp L_init_4f_loop

L_init_doors:
    # 15. 6-frame Doors (Vila & Cidade)
    xor ebx, ebx
L_init_dr_loop:
    cmp ebx, VILA_DOOR_FRAMES
    jge L_init_fountain

    push ebx
    push OFFSET L_fmt_v_hdoor
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_vila_house_door_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_vila_house_door_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_vila_house_door_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_v_ldoor
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_vila_lab_door_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_vila_lab_door_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_vila_lab_door_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_c_sdoor
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_cidade_store_door_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_cidade_store_door_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_cidade_store_door_hbm + ebx * 4], eax

    push ebx
    push OFFSET L_fmt_c_cdoor
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_cidade_center_door_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_cidade_center_door_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_cidade_center_door_hbm + ebx * 4], eax

    inc ebx
    jmp L_init_dr_loop

L_init_fountain:
    # 16. 8-frame Cidade Fountain
    xor ebx, ebx
L_init_fntn_loop:
    cmp ebx, CIDADE_FOUNTAIN_FRAMES
    jge L_init_starters
    push ebx
    push OFFSET L_fmt_c_fountain
    push 128
    lea eax, [ebp - 240]
    push eax
    call _snprintf
    add esp, 16
    lea eax, [_g_ctx + CTX_cidade_fountain_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_cidade_fountain_w + ebx * 4]
    push eax
    lea eax, [ebp - 240]
    push eax
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_cidade_fountain_hbm + ebx * 4], eax
    inc ebx
    jmp L_init_fntn_loop

L_init_starters:
    # 17. Lab empty capsules & Starter UI backgrounds (0..2)
    xor ebx, ebx
L_init_st_loop:
    cmp ebx, 3
    jge L_init_audio
    lea eax, [_g_ctx + CTX_lab_capsule_empty_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_lab_capsule_empty_w + ebx * 4]
    push eax
    push DWORD PTR [L_tbl_cap_empty + ebx * 4]
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_lab_capsule_empty_hbm + ebx * 4], eax

    lea eax, [_g_ctx + CTX_starter_bg_h + ebx * 4]
    push eax
    lea eax, [_g_ctx + CTX_starter_bg_w + ebx * 4]
    push eax
    push DWORD PTR [L_tbl_starter_bg + ebx * 4]
    push esi
    call _load_png_to_hbitmap
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_starter_bg_hbm + ebx * 4], eax
    inc ebx
    jmp L_init_st_loop

L_init_audio:
    call _audio_engine_init
    push esi
    push DWORD PTR [_g_hwnd]
    call _ReleaseDC@8

L_init_ret:
    add esp, 260
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# void cleanup_window_and_assets(void)
# ==============================================================================
# Private helper: delete array of N HGDIOBJs at [eax]
L_del_obj_array:
    # eax = base ptr, ecx = count
    push ebx
    push esi
    mov esi, eax
    mov ebx, ecx
L_doa_loop:
    test ebx, ebx
    jle L_doa_done
    mov eax, DWORD PTR [esi]
    test eax, eax
    jz L_doa_next
    push eax
    call _DeleteObject@4
    mov DWORD PTR [esi], 0
L_doa_next:
    add esi, 4
    dec ebx
    jmp L_doa_loop
L_doa_done:
    pop esi
    pop ebx
    ret

.globl _cleanup_window_and_assets
.def _cleanup_window_and_assets; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _cleanup_window_and_assets] Libera todos os HBITMAPs, fontes, DCs e encerra GDI+ ao fechar o jogo
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_cleanup_window_and_assets:
    push ebp
    mov ebp, esp
    push ebx
    push esi

    # Battle bg & sprites
    mov eax, DWORD PTR [_g_ctx + CTX_bg_bitmap]
    test eax, eax
    jz L_cln_1
    push eax
    call _DeleteObject@4
L_cln_1:
    mov eax, DWORD PTR [_g_ctx + CTX_player_sprite]
    test eax, eax
    jz L_cln_2
    push eax
    call _DeleteObject@4
L_cln_2:
    mov eax, DWORD PTR [_g_ctx + CTX_enemy_sprite]
    test eax, eax
    jz L_cln_3
    push eax
    call _DeleteObject@4
L_cln_3:
    # icon_sprites[1..11], front_sprites[1..11]
    lea eax, [_g_ctx + CTX_icon_sprites + 4]
    mov ecx, 11
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_front_sprites + 4]
    mov ecx, 11
    call L_del_obj_array

    # map_bitmaps[0..9]
    lea eax, [_g_ctx + CTX_map_bitmaps]
    mov ecx, MAP_COUNT
    call L_del_obj_array

    # player idle (8), walk (64), run (64), portraits (2)
    lea eax, [_g_ctx + CTX_player_idle_sprites]
    mov ecx, 8
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_player_walk_sprites]
    mov ecx, 64
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_player_run_sprites]
    mov ecx, 64
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_portrait_gender]
    mov ecx, 2
    call L_del_obj_array

    # 9 EffectAnims
    xor ebx, ebx
L_cln_fx:
    cmp ebx, 9
    jge L_cln_arrays
    imul esi, ebx, 12
    mov eax, DWORD PTR [L_tbl_fx_list + esi]
    lea eax, [_g_ctx + eax]
    push eax
    call _free_effect_anim
    add esp, 4
    inc ebx
    jmp L_cln_fx

L_cln_arrays:
    lea eax, [_g_ctx + CTX_capture_sprites]
    mov ecx, 5
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_bosque_grass_patch_hbm]
    mov ecx, 16
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_bosque_grass_fg_hbm]
    mov ecx, 4
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_bosque_grass_stepped_hbm]
    mov ecx, 4
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_bosque_grass_rustle_hbm]
    mov ecx, 4
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_bosque_wind_leaf_hbm]
    mov ecx, 4
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_bosque_water_lake1_hbm]
    mov ecx, 4
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_bosque_water_lake2_hbm]
    mov ecx, 4
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_vila_water_lake_hbm]
    mov ecx, 4
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_vila_house_door_hbm]
    mov ecx, VILA_DOOR_FRAMES
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_vila_lab_door_hbm]
    mov ecx, VILA_DOOR_FRAMES
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_cidade_store_door_hbm]
    mov ecx, VILA_DOOR_FRAMES
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_cidade_center_door_hbm]
    mov ecx, VILA_DOOR_FRAMES
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_cidade_fountain_hbm]
    mov ecx, CIDADE_FOUNTAIN_FRAMES
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_lab_capsule_empty_hbm]
    mov ecx, 3
    call L_del_obj_array
    lea eax, [_g_ctx + CTX_starter_bg_hbm]
    mov ecx, 3
    call L_del_obj_array

    # 38 single GDI objects & fonts
    xor ebx, ebx
L_cln_singles:
    cmp ebx, 38
    jge L_cln_font
    mov edx, DWORD PTR [L_tbl_cleanup_objs + ebx * 4]
    mov eax, DWORD PTR [_g_ctx + edx]
    test eax, eax
    jz L_cln_s_next
    push eax
    call _DeleteObject@4
    mov edx, DWORD PTR [L_tbl_cleanup_objs + ebx * 4]
    mov DWORD PTR [_g_ctx + edx], 0
L_cln_s_next:
    inc ebx
    jmp L_cln_singles

L_cln_font:
    cmp DWORD PTR [_g_ctx + CTX_font_loaded], 0
    jle L_cln_audio
    push 0
    push FR_PRIVATE
    push OFFSET g_font_rel_path
    call _RemoveFontResourceExA@12
    push 0
    push FR_PRIVATE
    push OFFSET L_font_file
    call _RemoveFontResourceExA@12

L_cln_audio:
    call _audio_engine_shutdown

    mov eax, DWORD PTR [g_gdip_token]
    test eax, eax
    jz L_cln_ret
    push eax
    call _GdiplusShutdown@4
    mov DWORD PTR [g_gdip_token], 0

L_cln_ret:
    pop esi
    pop ebx
    pop ebp
    ret
