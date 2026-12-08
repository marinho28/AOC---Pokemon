# ==================== INDICE DE BLOCOS: overworld.s ====================
# Modulo: Motor de Exploracao (10 Mapas), Matrizes de Colisao, Camera, Movimento 60 FPS e NPCs
# Navegacao rapida: cada intervalo abaixo aponta o bloco responsavel no codigo.
# ------------------------------------------------------------------------------
#  Linhas    79 a   115 | CAVERNA_GRID: Mapa de colisao binario 20x15 da Caverna de Cristal (0=andavel, 1=parede/cristal)
#  Linhas   117 a   405 | BOSQUE_GRID: Mapa de colisao e grama alta do Bosque (define caminhos livres, arvores e mato de encontro)
#  Linhas   407 a   423 | _get_map_title: Retorna o nome exibido no banner do mapa atual (Vila, Bosque, Caverna, Cidade, Ginasio, etc.)
#  Linhas   425 a   448 | _get_map_cols: Retorna a largura em tiles (colunas) do mapa atual
#  Linhas   450 a   473 | _get_map_rows: Retorna a altura em tiles (linhas) do mapa atual
#  Linhas   475 a   533 | _is_tall_grass_tile: Verifica se a coordenada (x, y) no Bosque e grama alta (pode disparar Lolomon selvagem)
#  Linhas   535 a  1398 | _is_tile_walkable: Motor de colisao dos 10 mapas do jogo (verifica limites, obstaculos e grids de mapa)
#    -> Linhas   589 a   702 | .L_itw_vila: SUB-BLOCO [Colisao Mapa 1]: Regras de colisao da Vila Inicial
#    -> Linhas   704 a   790 | .L_itw_casa: SUB-BLOCO [Colisao Mapa 2]: Regras de colisao da Casa (sala + NPC Mae)
#    -> Linhas   792 a   881 | .L_itw_quarto: SUB-BLOCO [Colisao Mapa 3]: Regras de colisao do Quarto do Jogador
#    -> Linhas   883 a   988 | .L_itw_lab: SUB-BLOCO [Colisao Mapa 4]: Regras de colisao do Laboratorio do Professor
#    -> Linhas   990 a  1000 | .L_itw_bosque: SUB-BLOCO [Colisao Mapa 5]: Consulta a matriz BOSQUE_GRID para colisao
#    -> Linhas  1002 a  1018 | .L_itw_caverna: SUB-BLOCO [Colisao Mapa 6]: Consulta a matriz CAVERNA_GRID (Caverna do Giralolo)
#    -> Linhas  1020 a  1100 | .L_itw_cidade: SUB-BLOCO [Colisao Mapa 7]: Regras de colisao da Cidade
#    -> Linhas  1102 a  1201 | .L_itw_ginasio: SUB-BLOCO [Colisao Mapa 8]: Regras de colisao do Ginasio
#    -> Linhas  1203 a  1296 | .L_itw_center: SUB-BLOCO [Colisao Mapa 9]: Regras de colisao do Lolo Center
#    -> Linhas  1298 a  1398 | .L_itw_store: SUB-BLOCO [Colisao Mapa 10]: Regras de colisao da Lolo Store
#  Linhas  1400 a  1535 | _update_camera: Centraliza e limita a camera (viewport) seguindo o jogador nos mapas maiores que a tela
#  Linhas  1537 a  1590 | _sync_player_screen_pos: Converte coordenadas logicas em tiles do jogador para pixels na tela
#  Linhas  1592 a  1669 | _start_lab_intro_chat: Dispara dialogo introdutorio do Professor ao entrar no Laboratorio pela primeira vez
#  Linhas  1671 a  1708 | _start_vila_door_entry: Inicia animacao de abertura de porta e transicao de mapa na Vila
#  Linhas  1710 a  2118 | _check_overworld_tile_triggers: Verifica portais/portas/escadas entre os 10 mapas e encontros aleatorios na grama alta
#  Linhas  2120 a  2330 | _start_player_step: Inicia deslocamento suave de 1 tile na direcao escolhida se o destino for andavel
#  Linhas  2332 a  2426 | _check_continuous_input: Le teclas direcionais (WASD / Setas) e Shift (corrida) para movimento continuo
#  Linhas  2428 a  3048 | _update_overworld_movement: Atualiza interpolacao de passo (andar/correr), animacao de caminhada e transicoes de mapa a 60 FPS
#  Linhas  3050 a  3067 | _move_overworld_player: Wrapper de entrada para mover o jogador no Overworld
#  Linhas  3069 a  4355 | _trigger_overworld_interaction: Trata tecla de interacao (E/Enter/Espaco): conversa com NPCs, placa, Professor, Mae, Lolo Center e Giralolo
#  Linhas  4357 a  4565 | _draw_player_sprite: Desenha o sprite direcional animado do jogador (parado, andando ou correndo)
#  Linhas  4567 a  6594 | _render_overworld_scene: Renderiza o cenario completo do Overworld (fundo do mapa, NPCs, Giralolo, jogador, banner e overlays)
# ==================== FIM DO INDICE ====================

# ==============================================================================
# overworld.s — Overworld 2D Engine: Maps, Collision, Camera, Movement,
#               Door/Lab/Stair Cutscenes, NPC/Object Interactions & Renderer
# Target: mingw32 (32-bit IA-32, GNU as, .intel_syntax noprefix)
# ==============================================================================

.intel_syntax noprefix
.include "lolomon_defs.inc"

# ==============================================================================
# .rdata — Read-Only Data: Map Titles, Collision Grids, Tree Tables, Strings,
#          and Floating-Point Constants
# ==============================================================================
.section .rdata,"dr"

# Map titles
str_map_vila:        .asciz "VILA INICIAL"
str_map_casa:        .asciz "CASA DA MAE - SALA"
str_map_quarto:      .asciz "MEU QUARTO (2o ANDAR)"
str_map_lab:         .asciz "LABORATORIO DO PROF. CARVALHO"
str_map_bosque:      .asciz "BOSQUE SELVAGEM"
str_map_cidade:      .asciz "CIDADE DO GINASIO"
str_map_ginasio:     .asciz "GINASIO OFICIAL DE TERRA"
str_map_lolocenter:  .asciz "LOLO CENTER - CURA 24H"
str_map_lolostore:   .asciz "LOLO STORE - LOJA DE ITENS"
str_map_caverna:     .asciz "CAVERNA SECRETA DO GIRALOLO"
str_map_default:     .asciz "MAPA"

.align 4
MAP_TITLE_TABLE:
    .long str_map_vila        # 0: MAP_VILA
    .long str_map_casa        # 1: MAP_CASA
    .long str_map_lab         # 2: MAP_LABORATORIO
    .long str_map_bosque      # 3: MAP_BOSQUE
    .long str_map_cidade      # 4: MAP_CIDADE
    .long str_map_ginasio     # 5: MAP_GINASIO
    .long str_map_quarto      # 6: MAP_QUARTO
    .long str_map_caverna     # 7: MAP_CAVERNA
    .long str_map_lolocenter  # 8: MAP_LOLOCENTER
    .long str_map_lolostore   # 9: MAP_LOLOSTORE

# Collision Grid: Caverna Secreta do Giralolo (32 rows x 25 bytes)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: CAVERNA_GRID] Mapa de colisao binario 20x15 da Caverna de Cristal (0=andavel, 1=parede/cristal)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# utiliza matris binaaria de 20 por 15, totalizando 300 posicoes 
# cada regiao ossui um valor zero ou um, indicando se aquela regiao esta bloqueada ou nao 


CAVERNA_GRID:
    .asciz "########################" # 00
    .asciz "########################" # 01
    .asciz "########################" # 02
    .asciz "########################" # 03
    .asciz "########........########" # 04
    .asciz "########...GG...########" # 05
    .asciz "########........########" # 06
    .asciz "###########..###########" # 07
    .asciz "###########..###########" # 08
    .asciz "##########............##" # 09
    .asciz "##########........######" # 10
    .asciz "########........########" # 11
    .asciz "######.........#########" # 12
    .asciz "#####.........##########" # 13
    .asciz "###..........###########" # 14
    .asciz "###.........############" # 15
    .asciz "##......################" # 16
    .asciz "###.....################" # 17
    .asciz "##........#...#..#######" # 18
    .asciz "##....................##" # 19
    .asciz "#####.................##" # 20
    .asciz "#########.............##" # 21
    .asciz "#########..........#.###" # 22
    .asciz "#########.....######..##" # 23
    .asciz "########......######..##" # 24
    .asciz "########......#####...##" # 25
    .asciz "########........#.....##" # 26
    .asciz "#######..............###" # 27
    .asciz "###..................###" # 28
    .asciz "##..................####" # 29
    .asciz "##########WWWW##########" # 30
    .asciz "##########WWWW##########" # 31

# Collision Grid: Bosque Selvagem (32 rows x 25 bytes)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: BOSQUE_GRID] Mapa de colisao e grama alta do Bosque (define caminhos livres, arvores e mato de encontro)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
BOSQUE_GRID:
    .asciz "###########..###########" # 00
    .asciz "###########..###########" # 01
    .asciz "#########.......#.....##" # 02
    .asciz "###########...........##" # 03
    .asciz "#############..#########" # 04
    .asciz "###########gg.........##" # 05
    .asciz "###########gg.......####" # 06
    .asciz "##################..####" # 07
    .asciz "###########.....##....##" # 08
    .asciz "############....##....##" # 09
    .asciz "############........####" # 10
    .asciz "#########...........####" # 11
    .asciz "############........####" # 12
    .asciz "####...ggg.......##.####" # 13
    .asciz "#######ggg.......##...##" # 14
    .asciz "#######ggg.....###....##" # 15
    .asciz "######.........##...####" # 16
    .asciz "##.##........###########" # 17
    .asciz "#####........##.gggg####" # 18
    .asciz "######..........gggg####" # 19
    .asciz "######..............####" # 20
    .asciz "###....##...##........##" # 21
    .asciz "##.....##...##........##" # 22
    .asciz "####....#...######....##" # 23
    .asciz "##############gggggg..##" # 24
    .asciz "###########...gggggg..##" # 25
    .asciz "###########...........##" # 26
    .asciz "###########....##...####" # 27
    .asciz "###########....##...####" # 28
    .asciz "############...##...####" # 29
    .asciz "####.########..#########" # 30
    .asciz "#############..#########" # 31

.align 4
BOSQUE_INTERIOR_TREES:
    .long 352,  104
    .long 352,  204
    .long 800,  208
    .long 644,  276
    .long 228,  304
    .long 400,  340
    .long 296,  376
    .long 808,  404
    .long 660,  508
    .long 596,  576
    .long 784,  612
    .long 516,  644
    .long 280,  836
    .long 456,  832
    .long 360,  980
    .long 604, 1088
    .long 804, 1096

.align 4
VILA_INTERIOR_TREES:
    .long 100, 230
    .long 480, 160
    .long 520, 220
    .long 720,  80
    .long 720, 170
    .long 720, 240

.align 4
BOSQUE_PATCH_COORDS:
    .long 440, 200
    .long 280, 520
    .long 640, 720
    .long 560, 960

.align 4
LAB_CAP_RECTS:
    .long 295, 123, 56, 72
    .long 375, 123, 56, 72
    .long 454, 123, 57, 72

# Floating-point constants
.align 4
flt_zero:      .float 0.0
flt_one:       .float 1.0
flt_half:      .float 0.5
flt_0_15:      .float 0.15
flt_0_25:      .float 0.25
flt_0_35:      .float 0.35
flt_0_45:      .float 0.45
flt_0_55:      .float 0.55
flt_0_70:      .float 0.70
flt_0_75:      .float 0.75
flt_0_85:      .float 0.85
flt_4:         .float 4.0
flt_8:         .float 8.0
flt_16:        .float 16.0
flt_18:        .float 18.0
flt_20:        .float 20.0
flt_30:        .float 30.0
flt_neg32:     .float -32.0
flt_68:        .float 68.0
flt_86:        .float 86.0
flt_175:       .float 175.0
flt_225:       .float 225.0
flt_300:       .float 300.0
flt_302:       .float 302.0
flt_305:       .float 305.0
flt_344:       .float 344.0
flt_400:       .float 400.0
flt_981:       .float 981.0

.align 8
dbl_pi_div_12: .double 0.26179916666666667
dbl_7:         .double 7.0
dbl_0_14:      .double 0.14
dbl_2_5:       .double 2.5
dbl_0_09:      .double 0.09
dbl_1_57:      .double 1.57
dbl_18:        .double 18.0
dbl_26:        .double 26.0
dbl_0_11:      .double 0.11
dbl_3:         .double 3.0

# Dialog & UI Strings
str_fmt_s:           .asciz "%s"
str_bruno:           .asciz "Bruno"
str_bianca:          .asciz "Bianca"
str_champ_m:         .asciz "do meu campeao"
str_champ_f:         .asciz "da minha campea"
str_excl:            .asciz "!"
str_menu_btn:        .asciz "MENU [ENTER]"

str_cap_planta:      .asciz "PLANTA"
str_cap_fogo:        .asciz "FOGO"
str_cap_agua:        .asciz "AGUA"
str_mon_bearso:      .asciz "Bearso"
str_mon_lavitite:    .asciz "Lavitite"
str_mon_tubarina:    .asciz "Tubarina"

.align 4
CAP_LABELS:
    .long str_cap_planta, str_cap_fogo, str_cap_agua
MON_NAMES:
    .long str_mon_bearso, str_mon_lavitite, str_mon_tubarina

str_vila_no_mon:
    .asciz "PROF. CARVALHO: Espere! E muito perigoso entrar na grama alta sem um Lolomon! Va ao Laboratorio ao lado e escolha seu primeiro parceiro!"
str_bosque_no_mon:
    .asciz "PROF. CARVALHO: E perigoso ficar na grama alta sem um Lolomon! Va ao Laboratorio!"

str_lab_intro_0:
    .asciz "Ola, %s! Que alegria receber voce no meu Laboratorio! Hoje finalmente comeca a sua jornada pelo mundo dos Lolomons!"
str_lab_intro_1:
    .asciz "Oi, Prof. Carvalho! Eu esperei muito por esse dia! Quais Lolomons o senhor trouxe para a escolha?"
str_lab_intro_2:
    .asciz "Logo atras de mim estao tres especies raras em estase: PLANTA (esquerda), FOGO (centro) e AGUA (direita)."
str_lab_intro_3:
    .asciz "Incrivel! Posso passar ai pelo lado e observar cada capsula de perto antes de decidir qual levar?"
str_lab_intro_4:
    .asciz "Claro! Contorne aqui, chegue em PLANTA, FOGO ou AGUA na bancada e aperte [ESPACO/ENTER] para analisar um por um!"

str_vila_placa_casa:
    .asciz "PLACA: Casa da Mae - Entre pela porta para descansar e recuperar o HP e PP do seu time!"
str_vila_placa_lab:
    .asciz "PLACA: Laboratorio Lolomon do Prof. Carvalho - Pesquisa dos 11 Lolomons Oficiais AOC."
str_vila_morador:
    .asciz "MORADOR: Siga pela estrada ao NORTE para entrar no Bosque! La voce encontra criaturas selvagens e chega na Cidade!"
str_vila_lago:
    .asciz "LAGO DA VILA: As aguas calmas e cristalinas refletem o ceu azul. Pequenas criaturas aquaticas descansam sobre as vitorias-regias."
str_vila_jan1:
    .asciz "JANELA DO LABORATORIO: Da para ver os computadores e instrumentos de analise do Prof. Carvalho!"
str_vila_jan2:
    .asciz "JANELA DO LABORATORIO: Diversas pocoes, antidotos e livros de biologia estao organizados nas prateleiras."

str_casa_mae_champ:
    .asciz "Que orgulho %s do Ginasio de Terra! Todos os seus Lolomons foram restaurados a 100%% de HP e PP! Alias... ouvi uma ventania estranha vindo do guarda-roupa la em cima!"
str_casa_mae_heal:
    .asciz "Descanse um pouco, meu amor! Pronto: todos os seus Lolomons estao com 100%% de HP e PP restaurados!"
str_casa_mae_nomon:
    .asciz "Boa sorte no Laboratorio do Prof. Carvalho, %s! Ele fica logo a direita aqui na Vila e esta com os tres primeiros Lolomons te esperando!"
str_casa_tv:
    .asciz "TV DA SALA: Passa um documentario sobre mestres Lolomon na televisao! Hora de construir sua propria lenda!"
str_casa_estante:
    .asciz "ESTANTE DA SALA: Albuns de fotos da familia e enciclopedias ilustradas dos Lolomons da regiao."
str_casa_cozinha:
    .asciz "COZINHA: O cheirinho da comida caseira da sua mae deixa qualquer treinador pronto para outra!"
str_casa_geladeira:
    .asciz "GELADEIRA: Sucos naturais, frutas frescas e agua gelada para voce e seus Lolomons."
str_casa_sofa:
    .asciz "SALA DE ESTAR: O sofa azul e o tapete deixam a casa super aconchegante."
str_casa_mesa:
    .asciz "MESA DE JANTAR: Uma refeicao fresquinha acabou de ser preparada aqui!"

str_quarto_wardrobe_locked:
    .asciz "GUARDA-ROUPA MISTERIOSO: As portas estao seladas por uma estranha energia... Derrote o Lider do Ginasio de Terra primeiro para desvendar esse segredo!"
str_quarto_cama_heal:
    .asciz "SUA CAMA: Voce tirou um cochilo revigorante! Todos os seus Lolomons recuperaram 100%% de HP e PP!"
str_quarto_cama_nomon:
    .asciz "SUA CAMA: Lencois estrelados bem arrumados. Desca as escadas a esquerda para explorar a Vila e visitar o Laboratorio!"
str_quarto_pc:
    .asciz "PC DO QUARTO: Projeto Lolomon - AOC rodando firme! Salve seu progresso pelo MENU [ENTER] sempre que quiser."
str_quarto_aquario:
    .asciz "AQUARIO: Peixinhos coloridos nadam em paz iluminando o canto do quarto."
str_quarto_gamer:
    .asciz "CANTINHO GAMER: TV, pufs confortaveis e dois controles prontos para jogar com os amigos!"
str_quarto_estante:
    .asciz "ESTANTE DE LIVROS: Colecao de manuais sobre Lolomons selvagens e taticas de batalha."
str_quarto_bau:
    .asciz "BAU E BOLA DE FUTEBOL: Lembrancas e equipamentos esportivos organizados ao lado da cama."

str_caverna_giralolo:
    .asciz "GIRALOLO! O lendario sabio mistico da Caverna dos Cristais despertou com poder maximo (Nivel 13)! Prepare suas Capsulas AOC para captura-lo!"

str_lab_talk_first:
    .asciz "Venha conversar comigo aqui na frente antes de abrir as capsulas da bancada!"
str_lab_cap_empty:
    .asciz "CAPSULA %s (VAZIA): %s ja esta na sua equipe pronto para a aventura!"
str_lab_cap_other:
    .asciz "CAPSULA %s: %s continua em estase, reservado para futuros pesquisadores."
str_lab_prof_choose:
    .asciz "Contorne aqui pelo lado e va ate a bancada! PLANTA (esquerda), FOGO (centro) ou AGUA (direita). Analise cada um com calma!"
str_lab_prof_tip:
    .asciz "Cuide muito bem do seu parceiro! Capsulas AOC capturam sem falha quando HP_atual * 4 < HP_max! No Bosque ao norte ha Lolomons selvagens!"
str_lab_estante:
    .asciz "ESTANTE DE PESQUISA: Livros de anatomia Lolomon, ecologia do Bosque e registros sobre o Ginasio de Terra."
str_lab_terminal:
    .asciz "TERMINAL DO LAB: Graficos de bioestase em tempo real. As tres capsulas iniciais operam com 100%% de estabilidade!"
str_lab_bebedouro:
    .asciz "BEBEDOURO: Agua mineral geladinha para os pesquisadores da UNIFESP."
str_lab_tanque:
    .asciz "TANQUE BIO-NUTRITIVO: Solucao regeneradora onde as amostras de DNA do laboratorio sao preservadas."
str_lab_bebidas:
    .asciz "MAQUINA DE BEBIDAS: Refrescos e energeticos gelados! (Use o Lolocenter & Lolostore da Cidade para itens de batalha.)"
str_lab_prancheta:
    .asciz "PRANCHETA DE NOTAS: 'Lembrete - Planta vence Agua e Terra; Fogo vence Planta; Agua vence Fogo e Terra.'"
str_lab_bancada:
    .asciz "BANCADA DE ANALISE: Microscopios, pipetas e reagentes organizados para estudos geneticos."

str_cidade_fonte:
    .asciz "FONTE CENTRAL: Aguas cristalinas jorram sem parar no coracao da Cidade do Ginasio!"
str_cidade_gym:
    .asciz "GINASIO DE TERRA: Entre pelo arco de pedra central para desafiar os discipulos e o Lider da Terra!"

str_gym_disc1:
    .asciz "Ninguem passa pelo Ginasio de Terra sem enfrentar meu Rocky (Nivel 6)!"
str_gym_disc2:
    .asciz "Sinta o peso da terra! Vamos batalhar com meu Rocky (Nivel 7)!"
str_gym_leader:
    .asciz "Eu sou o Mestre da Terra! Enfrente minha dupla suprema: Rocky (Nv.8) e Richterino (Nv.9)!"

str_center_heal:
    .asciz "LOLO CENTER (CURA 24H): Bem-vindo! Seus Lolomons descansaram e estao com 100%% de HP e PP restaurados gratuitamente!"
str_center_sofa:
    .asciz "AREA DE DESCANSO: Um gatinho laranja cochila no sofa rosa enquanto os Lolomons recuperam as energias."
str_center_term:
    .asciz "TERMINAIS MEDICOS: Monitoramento 24h de saude e vitalidade para todos os Lolomons da regiao."
str_center_suco:
    .asciz "MAQUINA DE SUCO: Bebidas geladinhas! Para comprar Capsulas AOC, Pocoes e Revives, visite a Lolo Store a esquerda da praca."

str_store_estoque:
    .asciz "ESTOQUE DA LOJA: O gatinho preto mascote da Lolo Store vigia atentamente as caixas de suprimentos!"
str_store_geladeira:
    .asciz "GELADEIRA: Sucos e energeticos gelados! Fale no balcao azul ou nas prateleiras para comprar itens de batalha."

# ==============================================================================
# .text — Code Section
# ==============================================================================
.section .text

# ------------------------------------------------------------------------------
# Internal helper: .L_f2i_trunc — pops st(0) and returns (int)st(0) in eax
# Preserves all registers except eax.
# ------------------------------------------------------------------------------
.L_f2i_trunc:
    sub esp, 8
    fnstcw WORD PTR [esp]
    movzx eax, WORD PTR [esp]
    or eax, 0x0C00
    mov WORD PTR [esp + 2], ax
    fldcw WORD PTR [esp + 2]
    fistp DWORD PTR [esp + 4]
    fldcw WORD PTR [esp]
    mov eax, DWORD PTR [esp + 4]
    add esp, 8
    ret

# ==============================================================================
# 1. const char* _get_map_title(int map_id)
# ==============================================================================
.globl _get_map_title
.def _get_map_title; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_map_title] Retorna o nome exibido no banner do mapa atual (Vila, Bosque, Caverna, Cidade, Ginasio, etc.)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_map_title:
    mov eax, DWORD PTR [esp + 4]
    cmp eax, MAP_COUNT
    jae .L_gmt_def
    mov eax, DWORD PTR [MAP_TITLE_TABLE + eax * 4]
    ret
.L_gmt_def:
    mov eax, OFFSET FLAT:str_map_default
    ret

# ==============================================================================
# 2. int _get_map_cols(int map_id)
# ==============================================================================
.globl _get_map_cols
.def _get_map_cols; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_map_cols] Retorna a largura em tiles (colunas) do mapa atual
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_map_cols:
    mov eax, DWORD PTR [esp + 4]
    cmp eax, MAP_VILA
    je .L_gmc_32
    cmp eax, MAP_BOSQUE
    je .L_gmc_24
    cmp eax, MAP_CAVERNA
    je .L_gmc_24
    mov eax, MAP_COLS
    ret
.L_gmc_32:
    mov eax, 32
    ret
.L_gmc_24:
    mov eax, 24
    ret

# ==============================================================================
# 3. int _get_map_rows(int map_id)
# ==============================================================================
.globl _get_map_rows
.def _get_map_rows; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_map_rows] Retorna a altura em tiles (linhas) do mapa atual
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_map_rows:
    mov eax, DWORD PTR [esp + 4]
    cmp eax, MAP_VILA
    je .L_gmr_24
    cmp eax, MAP_BOSQUE
    je .L_gmr_32
    cmp eax, MAP_CAVERNA
    je .L_gmr_32
    mov eax, MAP_ROWS
    ret
.L_gmr_24:
    mov eax, 24
    ret
.L_gmr_32:
    mov eax, 32
    ret

# ==============================================================================
# 4. int _is_tall_grass_tile(int map_id, int tx, int ty)
# ==============================================================================
.globl _is_tall_grass_tile
.def _is_tall_grass_tile; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _is_tall_grass_tile] Verifica se a coordenada (x, y) no Bosque e grama alta (pode disparar Lolomon selvagem)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_is_tall_grass_tile:
    mov eax, DWORD PTR [esp + 4]
    cmp eax, MAP_BOSQUE
    jne .L_itg_no
    mov ecx, DWORD PTR [esp + 8]    # tx
    mov edx, DWORD PTR [esp + 12]   # ty
    # Patch 1: tx 11..12, ty 5..6
    cmp ecx, 11
    jl .L_itg_p2
    cmp ecx, 12
    jg .L_itg_p2
    cmp edx, 5
    jl .L_itg_p2
    cmp edx, 6
    jle .L_itg_yes
.L_itg_p2:
    # Patch 2: tx 7..9, ty 13..15
    cmp ecx, 7
    jl .L_itg_p3
    cmp ecx, 9
    jg .L_itg_p3
    cmp edx, 13
    jl .L_itg_p3
    cmp edx, 15
    jle .L_itg_yes
.L_itg_p3:
    # Patch 3: tx 16..19, ty 18..19
    cmp ecx, 16
    jl .L_itg_p4
    cmp ecx, 19
    jg .L_itg_p4
    cmp edx, 18
    jl .L_itg_p4
    cmp edx, 19
    jle .L_itg_yes
.L_itg_p4:
    # Patch 4: tx 14..19, ty 24..25
    cmp ecx, 14
    jl .L_itg_no
    cmp ecx, 19
    jg .L_itg_no
    cmp edx, 24
    jl .L_itg_no
    cmp edx, 25
    jle .L_itg_yes
.L_itg_no:
    xor eax, eax
    ret
.L_itg_yes:
    mov eax, 1
    ret

# ==============================================================================
# 5. int _is_tile_walkable(int map_id, int tx, int ty)
# ==============================================================================
.globl _is_tile_walkable
.def _is_tile_walkable; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _is_tile_walkable] Motor de colisao dos 10 mapas do jogo (verifica limites, obstaculos e grids de mapa)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# verifica se a posicao para a qual o jogador quer se movimentar e acessivel 
#calcula se o deslocamento de uma posicao utilizando a coordenada Y pela largura da matriz somada a coordenada X


_is_tile_walkable:
    push ebx
    push esi
    push edi

    mov ebx, DWORD PTR [esp + 16]   # map_id
    mov esi, DWORD PTR [esp + 20]   # tx
    mov edi, DWORD PTR [esp + 24]   # ty

    # Bounds check
    test esi, esi
    jl .L_itw_0
    test edi, edi
    jl .L_itw_0

    push ebx
    call _get_map_cols
    add esp, 4
    cmp esi, eax
    jge .L_itw_0

    push ebx
    call _get_map_rows
    add esp, 4
    cmp edi, eax
    jge .L_itw_0

    # Switch on map_id
    cmp ebx, MAP_VILA
    je .L_itw_vila
    cmp ebx, MAP_CASA
    je .L_itw_casa
    cmp ebx, MAP_QUARTO
    je .L_itw_quarto
    cmp ebx, MAP_LABORATORIO
    je .L_itw_lab
    cmp ebx, MAP_BOSQUE
    je .L_itw_bosque
    cmp ebx, MAP_CAVERNA
    je .L_itw_caverna
    cmp ebx, MAP_CIDADE
    je .L_itw_cidade
    cmp ebx, MAP_GINASIO
    je .L_itw_ginasio
    cmp ebx, MAP_LOLOCENTER
    je .L_itw_center
    cmp ebx, MAP_LOLOSTORE
    je .L_itw_store
    jmp .L_itw_1

# --- MAP_VILA ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_vila] SUB-BLOCO [Colisao Mapa 1]: Regras de colisao da Vila Inicial
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_vila:
    cmp edi, 1
    jg .L_itw_vila_2
    cmp esi, 15
    je .L_itw_1
    cmp esi, 16
    je .L_itw_1
    jmp .L_itw_0
.L_itw_vila_2:
    cmp esi, 2
    jle .L_itw_0
    cmp esi, 29
    jge .L_itw_0
    # tx == 3 && (ty == 7 || ty == 8)
    cmp esi, 3
    jne .L_itw_vila_t2
    cmp edi, 7
    je .L_itw_0
    cmp edi, 8
    je .L_itw_0
.L_itw_vila_t2:
    # tx 12..14 && ty 5..8
    cmp esi, 12
    jl .L_itw_vila_t3
    cmp esi, 14
    jg .L_itw_vila_t3
    cmp edi, 5
    jl .L_itw_vila_t3
    cmp edi, 8
    jle .L_itw_0
.L_itw_vila_t3:
    # tx == 18 && (ty == 3 || ty == 4)
    cmp esi, 18
    jne .L_itw_vila_t4
    cmp edi, 3
    je .L_itw_0
    cmp edi, 4
    je .L_itw_0
.L_itw_vila_t4:
    # tx == 19 && ty 3..8
    cmp esi, 19
    jne .L_itw_vila_house
    cmp edi, 3
    jl .L_itw_vila_house
    cmp edi, 8
    jle .L_itw_0
.L_itw_vila_house:
    # Casa: tx 5..11 && ty 4..8
    cmp esi, 5
    jl .L_itw_vila_hfence
    cmp esi, 11
    jg .L_itw_vila_hfence
    cmp edi, 4
    jl .L_itw_vila_hfence
    cmp edi, 8
    jle .L_itw_0
.L_itw_vila_hfence:
    # ty == 9 && ((tx 5..7) || (tx 9..11))
    cmp edi, 9
    jne .L_itw_vila_lab
    cmp esi, 5
    jl .L_itw_vila_lfence
    cmp esi, 7
    jle .L_itw_0
    cmp esi, 9
    jl .L_itw_vila_lfence
    cmp esi, 11
    jle .L_itw_0
.L_itw_vila_lfence:
    # ty == 9 && ((tx 20..23) || (tx 26..28))
    cmp esi, 20
    jl .L_itw_vila_lab
    cmp esi, 23
    jle .L_itw_0
    cmp esi, 26
    jl .L_itw_vila_lab
    cmp esi, 28
    jle .L_itw_0
.L_itw_vila_lab:
    # Lab: tx 20..28 && ty 3..8
    cmp esi, 20
    jl .L_itw_vila_ty12
    cmp esi, 28
    jg .L_itw_vila_ty12
    cmp edi, 3
    jl .L_itw_vila_ty12
    cmp edi, 8
    jle .L_itw_0
.L_itw_vila_ty12:
    cmp edi, 12
    jne .L_itw_vila_ty13
    cmp esi, 3
    jle .L_itw_0
    cmp esi, 28
    jge .L_itw_0
    cmp esi, 14
    je .L_itw_0
    cmp esi, 17
    je .L_itw_0
    jmp .L_itw_1
.L_itw_vila_ty13:
    cmp edi, 13
    jl .L_itw_1
    cmp edi, 15
    jg .L_itw_0
    cmp esi, 15
    je .L_itw_1
    cmp esi, 16
    je .L_itw_1
    jmp .L_itw_0

# --- MAP_CASA ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_casa] SUB-BLOCO [Colisao Mapa 2]: Regras de colisao da Casa (sala + NPC Mae)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_casa:
    cmp esi, 0
    jle .L_itw_0
    cmp esi, 19
    jge .L_itw_0
    cmp edi, 3
    jle .L_itw_0
    cmp edi, 13
    jl .L_itw_casa_in
    cmp edi, 13
    jne .L_itw_0
    cmp esi, 9
    je .L_itw_1
    cmp esi, 10
    je .L_itw_1
    jmp .L_itw_0
.L_itw_casa_in:
    # tx <= 2 && ty == 4
    cmp edi, 4
    jne .L_itw_casa_c2
    cmp esi, 2
    jle .L_itw_0
    # tx >= 3 && ty == 4 && tx != 8 && tx != 9
    cmp esi, 8
    je .L_itw_casa_c2
    cmp esi, 9
    je .L_itw_casa_c2
    jmp .L_itw_0
.L_itw_casa_c2:
    # tx == 3 && ty 4..7
    cmp esi, 3
    jne .L_itw_casa_c3
    cmp edi, 4
    jl .L_itw_casa_c3
    cmp edi, 7
    jle .L_itw_0
.L_itw_casa_c3:
    # (tx == 6 || tx == 7) && ty == 7
    cmp edi, 7
    jne .L_itw_casa_c4
    cmp esi, 6
    je .L_itw_0
    cmp esi, 7
    je .L_itw_0
.L_itw_casa_c4:
    # tx 5..8 && ty == 8
    cmp edi, 8
    jne .L_itw_casa_c5
    cmp esi, 5
    jl .L_itw_casa_c5
    cmp esi, 8
    jle .L_itw_0
.L_itw_casa_c5:
    # tx == 10 && ty == 9
    cmp esi, 10
    jne .L_itw_casa_c6
    cmp edi, 9
    je .L_itw_0
.L_itw_casa_c6:
    # tx == 11 && ty == 6
    cmp esi, 11
    jne .L_itw_casa_c7
    cmp edi, 6
    je .L_itw_0
.L_itw_casa_c7:
    # tx 13..16 && ty 8..10
    cmp esi, 13
    jl .L_itw_casa_c8
    cmp esi, 16
    jg .L_itw_casa_c8
    cmp edi, 8
    jl .L_itw_casa_c8
    cmp edi, 10
    jle .L_itw_0
.L_itw_casa_c8:
    # (tx == 1 || tx == 18) && ty == 12
    cmp edi, 12
    jne .L_itw_1
    cmp esi, 1
    je .L_itw_0
    cmp esi, 18
    je .L_itw_0
    jmp .L_itw_1

# --- MAP_QUARTO ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_quarto] SUB-BLOCO [Colisao Mapa 3]: Regras de colisao do Quarto do Jogador
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_quarto:
    cmp esi, 0
    jle .L_itw_0
    cmp esi, 19
    jge .L_itw_0
    cmp edi, 3
    jle .L_itw_0
    cmp edi, 14
    jge .L_itw_0
    # tx == 3 && ty 5..7
    cmp esi, 3
    jne .L_itw_q2
    cmp edi, 5
    jl .L_itw_q2
    cmp edi, 7
    jle .L_itw_0
.L_itw_q2:
    # (tx == 1 || tx == 2) && (ty == 6 || ty == 7)
    cmp esi, 1
    jl .L_itw_q3
    cmp esi, 2
    jg .L_itw_q3
    cmp edi, 6
    je .L_itw_0
    cmp edi, 7
    je .L_itw_0
.L_itw_q3:
    # tx 5..18 && ty == 4
    cmp edi, 4
    jne .L_itw_q4
    cmp esi, 5
    jl .L_itw_q4
    cmp esi, 18
    jle .L_itw_0
.L_itw_q4:
    # tx >= 16 && ty 4..7
    cmp esi, 16
    jl .L_itw_q5
    cmp edi, 4
    jl .L_itw_q5
    cmp edi, 7
    jle .L_itw_0
.L_itw_q5:
    # tx 7..10 && ty == 7
    cmp edi, 7
    jne .L_itw_q6
    cmp esi, 7
    jl .L_itw_q6
    cmp esi, 10
    jle .L_itw_0
.L_itw_q6:
    # tx >= 17 && (ty == 8 || ty == 9)
    cmp esi, 17
    jl .L_itw_q7
    cmp edi, 8
    je .L_itw_0
    cmp edi, 9
    je .L_itw_0
.L_itw_q7:
    # tx == 16 && ty == 9
    cmp esi, 16
    jne .L_itw_q8
    cmp edi, 9
    je .L_itw_0
.L_itw_q8:
    # tx 1..6 && ty >= 11
    cmp edi, 11
    jl .L_itw_1
    cmp esi, 1
    jl .L_itw_q9
    cmp esi, 6
    jle .L_itw_0
.L_itw_q9:
    # (tx == 7 || tx == 8) && ty >= 12
    cmp edi, 12
    jl .L_itw_1
    cmp esi, 7
    je .L_itw_0
    cmp esi, 8
    je .L_itw_0
    # tx >= 17 && ty >= 13
    cmp edi, 13
    jl .L_itw_1
    cmp esi, 17
    jge .L_itw_0
    jmp .L_itw_1

# --- MAP_LABORATORIO ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_lab] SUB-BLOCO [Colisao Mapa 4]: Regras de colisao do Laboratorio do Professor
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_lab:
    cmp esi, 0
    jle .L_itw_0
    cmp esi, 19
    jge .L_itw_0
    cmp edi, 3
    jle .L_itw_0
    cmp edi, 13
    jl .L_itw_lab_in
    cmp edi, 13
    jne .L_itw_0
    cmp esi, 9
    je .L_itw_1
    cmp esi, 10
    je .L_itw_1
    jmp .L_itw_0
.L_itw_lab_in:
    # tx 1..4 && ty == 4
    cmp edi, 4
    jne .L_itw_lab2
    cmp esi, 1
    jl .L_itw_lab2
    cmp esi, 4
    jle .L_itw_0
    cmp esi, 14
    jl .L_itw_lab2
    cmp esi, 18
    jle .L_itw_0
.L_itw_lab2:
    # tx 7..12 && (ty == 4 || ty == 5)
    cmp edi, 4
    je .L_itw_lab2_chk
    cmp edi, 5
    jne .L_itw_lab3
.L_itw_lab2_chk:
    cmp esi, 7
    jl .L_itw_lab3
    cmp esi, 12
    jle .L_itw_0
.L_itw_lab3:
    # tx 1..4 && ty 7..9
    cmp edi, 7
    jl .L_itw_lab5
    cmp edi, 9
    jg .L_itw_lab5
    cmp esi, 1
    jl .L_itw_lab4
    cmp esi, 4
    jle .L_itw_0
.L_itw_lab4:
    # tx 15..18 && ty 7..9
    cmp esi, 15
    jl .L_itw_lab5
    cmp esi, 18
    jle .L_itw_0
.L_itw_lab5:
    # (tx == 2 || tx == 3 || tx == 17) && ty == 10
    cmp edi, 10
    jne .L_itw_lab6
    cmp esi, 2
    je .L_itw_0
    cmp esi, 3
    je .L_itw_0
    cmp esi, 17
    je .L_itw_0
.L_itw_lab6:
    # tx 1..2 && ty >= 11
    cmp edi, 11
    jl .L_itw_lab8
    cmp esi, 1
    jl .L_itw_lab7
    cmp esi, 2
    jle .L_itw_0
.L_itw_lab7:
    # (tx == 17 || tx == 18) && ty >= 11
    cmp esi, 17
    je .L_itw_0
    cmp esi, 18
    je .L_itw_0
.L_itw_lab8:
    # ty == 12 && (tx == 3 || tx == 5 || tx == 6 || tx == 13 || tx == 14)
    cmp edi, 12
    jne .L_itw_lab9
    cmp esi, 3
    je .L_itw_0
    cmp esi, 5
    je .L_itw_0
    cmp esi, 6
    je .L_itw_0
    cmp esi, 13
    je .L_itw_0
    cmp esi, 14
    je .L_itw_0
.L_itw_lab9:
    # (tx == 9 || tx == 10) && ty == 9
    cmp edi, 9
    jne .L_itw_1
    cmp esi, 9
    je .L_itw_0
    cmp esi, 10
    je .L_itw_0
    jmp .L_itw_1

# --- MAP_BOSQUE ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_bosque] SUB-BLOCO [Colisao Mapa 5]: Consulta a matriz BOSQUE_GRID para colisao
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_bosque:
    imul eax, edi, 25
    add eax, esi
    movzx eax, BYTE PTR [BOSQUE_GRID + eax]
    cmp eax, '#'
    je .L_itw_0
    jmp .L_itw_1

# --- MAP_CAVERNA ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_caverna] SUB-BLOCO [Colisao Mapa 6]: Consulta a matriz CAVERNA_GRID (Caverna do Giralolo)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_caverna:
    imul eax, edi, 25
    add eax, esi
    movzx eax, BYTE PTR [CAVERNA_GRID + eax]
    cmp eax, '#'
    je .L_itw_0
    cmp eax, 'W'
    je .L_itw_0
    cmp eax, 'G'
    jne .L_itw_1
    cmp DWORD PTR [_g_ctx + CTX_giralolo_done], 0
    je .L_itw_0
    jmp .L_itw_1

# --- MAP_CIDADE ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_cidade] SUB-BLOCO [Colisao Mapa 7]: Regras de colisao da Cidade
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_cidade:
    cmp esi, 0
    jle .L_itw_0
    cmp esi, 19
    jge .L_itw_0
    cmp edi, 2
    jle .L_itw_0
    # ty >= 13 && !(tx == 9 || tx == 10)
    cmp edi, 13
    jl .L_itw_cid2
    cmp esi, 9
    je .L_itw_cid2
    cmp esi, 10
    je .L_itw_cid2
    jmp .L_itw_0
.L_itw_cid2:
    # tx <= 4 && ty <= 4
    cmp edi, 4
    jg .L_itw_cid4
    cmp esi, 4
    jle .L_itw_0
    cmp esi, 15
    jge .L_itw_0
    # tx 5..14 && ty 1..4 -> only (tx 9..10 && ty == 4)
    cmp edi, 4
    jne .L_itw_0
    cmp esi, 9
    je .L_itw_1
    cmp esi, 10
    je .L_itw_1
    jmp .L_itw_0
.L_itw_cid4:
    # Lolo Store: tx 1..5 && ty 6..8
    cmp edi, 6
    jl .L_itw_cid6
    cmp edi, 8
    jg .L_itw_cid6
    cmp esi, 1
    jl .L_itw_cid5
    cmp esi, 5
    jle .L_itw_0
.L_itw_cid5:
    # Lolo Center: tx 14..18 && ty 6..8
    cmp esi, 14
    jl .L_itw_cid6
    cmp esi, 18
    jle .L_itw_0
.L_itw_cid6:
    # Fountain: (tx == 9 || tx == 10) && (ty == 8 || ty == 9)
    cmp edi, 8
    je .L_itw_cid_fnt
    cmp edi, 9
    jne .L_itw_cid7
.L_itw_cid_fnt:
    cmp esi, 9
    je .L_itw_0
    cmp esi, 10
    je .L_itw_0
.L_itw_cid7:
    # Decorative bushes/rocks
    cmp esi, 4
    jne .L_itw_cid8
    cmp edi, 10
    je .L_itw_0
.L_itw_cid8:
    cmp esi, 1
    jne .L_itw_cid9
    cmp edi, 12
    je .L_itw_0
.L_itw_cid9:
    cmp esi, 18
    jne .L_itw_1
    cmp edi, 11
    je .L_itw_0
    cmp edi, 12
    je .L_itw_0
    jmp .L_itw_1

# --- MAP_GINASIO ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_ginasio] SUB-BLOCO [Colisao Mapa 8]: Regras de colisao do Ginasio
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_ginasio:
    cmp esi, 0
    jle .L_itw_0
    cmp esi, 19
    jge .L_itw_0
    cmp edi, 3
    jle .L_itw_0
    cmp edi, 14
    jl .L_itw_gym2
    cmp edi, 14
    jne .L_itw_0
    cmp esi, 9
    je .L_itw_1
    cmp esi, 10
    je .L_itw_1
    jmp .L_itw_0
.L_itw_gym2:
    # Altar: tx 7..12 && ty <= 5
    cmp edi, 5
    jg .L_itw_gym3
    cmp esi, 7
    jl .L_itw_gym2b
    cmp esi, 12
    jle .L_itw_0
.L_itw_gym2b:
    # Braziers: (tx == 5 || tx == 14) && (ty == 4 || ty == 5)
    cmp esi, 5
    je .L_itw_0
    cmp esi, 14
    je .L_itw_0
.L_itw_gym3:
    # 4 Pillars: (tx == 3 || tx == 16) && (ty == 5 || 6 || 9 || 10)
    cmp esi, 3
    je .L_itw_gym_pil
    cmp esi, 16
    jne .L_itw_gym4
.L_itw_gym_pil:
    cmp edi, 5
    je .L_itw_0
    cmp edi, 6
    je .L_itw_0
    cmp edi, 9
    je .L_itw_0
    cmp edi, 10
    je .L_itw_0
.L_itw_gym4:
    # Obelisks: (tx == 8 || tx == 11) && (ty == 12 || ty == 13)
    cmp esi, 8
    je .L_itw_gym_ob
    cmp esi, 11
    jne .L_itw_gym5
.L_itw_gym_ob:
    cmp edi, 12
    je .L_itw_0
    cmp edi, 13
    je .L_itw_0
.L_itw_gym5:
    # (tx <= 2 || tx >= 17) && ty == 4
    cmp edi, 4
    jne .L_itw_gym6
    cmp esi, 2
    jle .L_itw_0
    cmp esi, 17
    jge .L_itw_0
.L_itw_gym6:
    # tx == 1 && (ty == 8 || ty == 10 || ty == 13)
    cmp esi, 1
    jne .L_itw_gym7
    cmp edi, 8
    je .L_itw_0
    cmp edi, 10
    je .L_itw_0
    cmp edi, 13
    je .L_itw_0
.L_itw_gym7:
    # tx >= 17 && (ty == 8 || ty == 9 || ty == 13)
    cmp esi, 17
    jl .L_itw_gym8
    cmp edi, 8
    je .L_itw_0
    cmp edi, 9
    je .L_itw_0
    cmp edi, 13
    je .L_itw_0
.L_itw_gym8:
    # Disciple 1 (6,8) & Disciple 2 (13,10)
    cmp esi, 6
    jne .L_itw_gym9
    cmp edi, 8
    je .L_itw_0
.L_itw_gym9:
    cmp esi, 13
    jne .L_itw_1
    cmp edi, 10
    je .L_itw_0
    jmp .L_itw_1

# --- MAP_LOLOCENTER ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_center] SUB-BLOCO [Colisao Mapa 9]: Regras de colisao do Lolo Center
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_center:
    cmp esi, 0
    jle .L_itw_0
    cmp esi, 19
    jge .L_itw_0
    cmp edi, 3
    jle .L_itw_0
    cmp edi, 14
    jl .L_itw_ctr2
    cmp edi, 14
    jne .L_itw_0
    cmp esi, 9
    je .L_itw_1
    cmp esi, 10
    je .L_itw_1
    jmp .L_itw_0
.L_itw_ctr2:
    # Counter: tx 6..13 && (ty == 4 || ty == 5)
    cmp edi, 4
    je .L_itw_ctr_top
    cmp edi, 5
    jne .L_itw_ctr3
    cmp esi, 6
    jl .L_itw_ctr3
    cmp esi, 13
    jle .L_itw_0
    jmp .L_itw_ctr3
.L_itw_ctr_top:
    cmp esi, 4
    jle .L_itw_0
    cmp esi, 6
    jl .L_itw_ctr3
    cmp esi, 13
    jle .L_itw_0
.L_itw_ctr3:
    # Computers right: tx 15..18 && ty 4..6
    cmp esi, 15
    jl .L_itw_ctr4
    cmp esi, 18
    jg .L_itw_ctr4
    cmp edi, 4
    jl .L_itw_ctr4
    cmp edi, 6
    jle .L_itw_0
.L_itw_ctr4:
    # Sofas: tx 2..5 && ty 7..10
    cmp esi, 2
    jl .L_itw_ctr5
    cmp esi, 5
    jg .L_itw_ctr5
    cmp edi, 7
    jl .L_itw_ctr5
    cmp edi, 10
    jle .L_itw_0
.L_itw_ctr5:
    # Waiting benches: tx 14..16 && ty 8..11
    cmp esi, 14
    jl .L_itw_ctr6
    cmp esi, 16
    jg .L_itw_ctr6
    cmp edi, 8
    jl .L_itw_ctr6
    cmp edi, 11
    jle .L_itw_0
.L_itw_ctr6:
    # Juice machine: tx 17..18 && ty 7..9
    cmp esi, 17
    jl .L_itw_ctr7
    cmp esi, 18
    jg .L_itw_ctr7
    cmp edi, 7
    jl .L_itw_ctr7
    cmp edi, 9
    jle .L_itw_0
.L_itw_ctr7:
    # Corner trees: (tx == 1 || tx == 18) && ty >= 12
    cmp edi, 12
    jl .L_itw_1
    cmp esi, 1
    je .L_itw_0
    cmp esi, 18
    je .L_itw_0
    # Entrance plants: (tx == 8 || tx == 11) && ty == 13
    cmp edi, 13
    jne .L_itw_1
    cmp esi, 8
    je .L_itw_0
    cmp esi, 11
    je .L_itw_0
    jmp .L_itw_1

# --- MAP_LOLOSTORE ---
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: .L_itw_store] SUB-BLOCO [Colisao Mapa 10]: Regras de colisao da Lolo Store
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
.L_itw_store:
    cmp esi, 0
    jle .L_itw_0
    cmp esi, 19
    jge .L_itw_0
    cmp edi, 3
    jle .L_itw_0
    cmp edi, 14
    jl .L_itw_st2
    cmp edi, 14
    jne .L_itw_0
    cmp esi, 9
    je .L_itw_1
    cmp esi, 10
    je .L_itw_1
    jmp .L_itw_0
.L_itw_st2:
    # Counter: tx 1..5 && (ty == 5 || ty == 6)
    cmp esi, 1
    jl .L_itw_st3
    cmp esi, 5
    jg .L_itw_st3
    cmp edi, 5
    je .L_itw_0
    cmp edi, 6
    je .L_itw_0
.L_itw_st3:
    # Shelves left (7..9) & right (12..16) at ty 6,7,9,10
    cmp edi, 6
    je .L_itw_st_sh
    cmp edi, 7
    je .L_itw_st_sh
    cmp edi, 9
    je .L_itw_st_sh
    cmp edi, 10
    jne .L_itw_st4
.L_itw_st_sh:
    cmp esi, 7
    jl .L_itw_st4
    cmp esi, 9
    jle .L_itw_0
    cmp esi, 12
    jl .L_itw_st4
    cmp esi, 16
    jle .L_itw_0
.L_itw_st4:
    # Left tree: tx == 1 && ty 7..9
    cmp esi, 1
    jne .L_itw_st5
    cmp edi, 7
    jl .L_itw_st5
    cmp edi, 9
    jle .L_itw_0
.L_itw_st5:
    # Boxes with cat: tx 1..4 && ty 11..13
    cmp esi, 1
    jl .L_itw_st6
    cmp esi, 4
    jg .L_itw_st6
    cmp edi, 11
    jl .L_itw_st6
    cmp edi, 13
    jle .L_itw_0
.L_itw_st6:
    # Right plants: tx == 18 && (ty == 5 || ty == 6 || ty >= 11)
    cmp esi, 18
    jne .L_itw_st7
    cmp edi, 5
    je .L_itw_0
    cmp edi, 6
    je .L_itw_0
    cmp edi, 11
    jge .L_itw_0
.L_itw_st7:
    # Red basket: tx == 12 && ty == 13
    cmp esi, 12
    jne .L_itw_1
    cmp edi, 13
    je .L_itw_0
    jmp .L_itw_1

.L_itw_0:
    xor eax, eax
    pop edi
    pop esi
    pop ebx
    ret
.L_itw_1:
    mov eax, 1
    pop edi
    pop esi
    pop ebx
    ret

# ==============================================================================
# 6. void _update_camera(void)
# ==============================================================================
.globl _update_camera
.def _update_camera; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _update_camera] Centraliza e limita a camera (viewport) seguindo o jogador nos mapas maiores que a tela
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_update_camera:
    push ebx
    push esi
    sub esp, 16                     # [esp+0]=world_w, [esp+4]=world_h, [esp+8]=tmp1, [esp+12]=tmp2

    mov ebx, DWORD PTR [_g_ctx + CTX_current_map]
    push ebx
    call _get_map_cols
    add esp, 4
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [esp + 0], eax    # world_w

    push ebx
    call _get_map_rows
    add esp, 4
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [esp + 4], eax    # world_h

    # if (world_w > WINDOW_WIDTH || world_h > WINDOW_HEIGHT)
    cmp DWORD PTR [esp + 0], WINDOW_WIDTH
    jg .L_uc_scroll
    cmp DWORD PTR [esp + 4], WINDOW_HEIGHT
    jg .L_uc_scroll

    # Small map: cam_x = 0.0f
    mov eax, DWORD PTR [flt_zero]
    mov DWORD PTR [_g_ctx + CTX_cam_x], eax

    # if (player_screen_y < 16.0f) { offset = player_screen_y - 16.0f; if (offset < -32.0f) offset = -32.0f; cam_y = offset; }
    fld DWORD PTR [_g_ctx + CTX_player_screen_y]
    fcomp DWORD PTR [flt_16]
    fnstsw ax
    sahf
    jae .L_uc_small_zero

    fld DWORD PTR [_g_ctx + CTX_player_screen_y]
    fsub DWORD PTR [flt_16]
    fcom DWORD PTR [flt_neg32]
    fnstsw ax
    sahf
    jae .L_uc_small_store
    fstp st(0)
    fld DWORD PTR [flt_neg32]
.L_uc_small_store:
    fstp DWORD PTR [_g_ctx + CTX_cam_y]
    jmp .L_uc_clamp_head

.L_uc_small_zero:
    mov eax, DWORD PTR [flt_zero]
    mov DWORD PTR [_g_ctx + CTX_cam_y], eax
    jmp .L_uc_clamp_head

.L_uc_scroll:
    # max_cx = world_w - 800
    mov eax, DWORD PTR [esp + 0]
    sub eax, WINDOW_WIDTH
    mov DWORD PTR [esp + 8], eax
    # target_cx = player_screen_x + 20.0f - 400.0f
    fld DWORD PTR [_g_ctx + CTX_player_screen_x]
    fadd DWORD PTR [flt_20]
    fsub DWORD PTR [flt_400]
    # clamp >= 0.0f
    fcom DWORD PTR [flt_zero]
    fnstsw ax
    sahf
    jae .L_uc_cx_hi
    fstp st(0)
    fld DWORD PTR [flt_zero]
.L_uc_cx_hi:
    fild DWORD PTR [esp + 8]        # st0=max_cx, st1=target_cx
    fxch st(1)                      # st0=target_cx, st1=max_cx
    fcom st(1)
    fnstsw ax
    sahf
    jbe .L_uc_cx_done
    fstp st(0)                      # st0=max_cx
    jmp .L_uc_cx_store
.L_uc_cx_done:
    fstp st(1)                      # st0=target_cx
.L_uc_cx_store:
    fstp DWORD PTR [_g_ctx + CTX_cam_x]

    # max_cy = world_h - 600
    mov eax, DWORD PTR [esp + 4]
    sub eax, WINDOW_HEIGHT
    mov DWORD PTR [esp + 12], eax
    # target_cy = player_screen_y + 30.0f - 300.0f
    fld DWORD PTR [_g_ctx + CTX_player_screen_y]
    fadd DWORD PTR [flt_30]
    fsub DWORD PTR [flt_300]
    # clamp >= -32.0f
    fcom DWORD PTR [flt_neg32]
    fnstsw ax
    sahf
    jae .L_uc_cy_hi
    fstp st(0)
    fld DWORD PTR [flt_neg32]
.L_uc_cy_hi:
    fild DWORD PTR [esp + 12]       # st0=max_cy, st1=target_cy
    fxch st(1)
    fcom st(1)
    fnstsw ax
    sahf
    jbe .L_uc_cy_done
    fstp st(0)
    jmp .L_uc_cy_store
.L_uc_cy_done:
    fstp st(1)
.L_uc_cy_store:
    fstp DWORD PTR [_g_ctx + CTX_cam_y]

.L_uc_clamp_head:
    # max_allowed_cam_y = player_screen_y - 16.0f
    # if (cam_y > max_allowed_cam_y) cam_y = max_allowed_cam_y
    fld DWORD PTR [_g_ctx + CTX_player_screen_y]
    fsub DWORD PTR [flt_16]         # st0 = max_allowed
    fld DWORD PTR [_g_ctx + CTX_cam_y] # st0 = cam_y, st1 = max_allowed
    fcomip st(0), st(1)
    jbe .L_uc_end_pop
    fstp DWORD PTR [_g_ctx + CTX_cam_y]
    jmp .L_uc_ret
.L_uc_end_pop:
    fstp st(0)
.L_uc_ret:
    add esp, 16
    pop esi
    pop ebx
    ret

# ==============================================================================
# 7. void _sync_player_screen_pos(void)
# ==============================================================================
.globl _sync_player_screen_pos
.def _sync_player_screen_pos; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _sync_player_screen_pos] Converte coordenadas logicas em tiles do jogador para pixels na tela
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_sync_player_screen_pos:
    sub esp, 4
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [esp], eax
    fild DWORD PTR [esp]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_x]

    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    imul eax, eax, TILE_SIZE
    sub eax, 16
    mov DWORD PTR [esp], eax
    fild DWORD PTR [esp]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_y]

    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_move_step_frame], 0
    add esp, 4
    call _update_camera
    ret

# ==============================================================================
# 8. int _is_lab_cutscene_locking_input(void)
# ==============================================================================
.globl _is_lab_cutscene_locking_input
.def _is_lab_cutscene_locking_input; .scl 2; .type 32; .endef
_is_lab_cutscene_locking_input:
    cmp DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_OVERWORLD
    jne .L_ilc_no
    cmp DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    jg .L_ilc_yes
    cmp DWORD PTR [_g_ctx + CTX_current_map], MAP_LABORATORIO
    jne .L_ilc_no
    mov eax, DWORD PTR [_g_ctx + CTX_lab_intro_phase]
    cmp eax, LAB_INTRO_WAIT_FADE
    je .L_ilc_yes
    cmp eax, LAB_INTRO_EXCLAMATION
    je .L_ilc_yes
    cmp eax, LAB_INTRO_WALK_TO_PROF
    je .L_ilc_yes
.L_ilc_no:
    xor eax, eax
    ret
.L_ilc_yes:
    mov eax, 1
    ret

# ==============================================================================
# 9. void _start_lab_intro_chat(void)
# ==============================================================================
.globl _start_lab_intro_chat
.def _start_lab_intro_chat; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _start_lab_intro_chat] Dispara dialogo introdutorio do Professor ao entrar no Laboratorio pela primeira vez
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_start_lab_intro_chat:
    push ebx
    mov ebx, OFFSET FLAT:str_bianca
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_MALE
    jne .L_slic_gok
    mov ebx, OFFSET FLAT:str_bruno
.L_slic_gok:
    # memset(ovw_dialog_speaker, 0, 32)
    push 32
    push 0
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_speaker
    call _memset
    add esp, 12

    # Queue 0
    push ebx
    push OFFSET FLAT:str_lab_intro_0
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_queue + 0
    call _snprintf
    add esp, 16
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 0], 1

    # Queue 1
    push OFFSET FLAT:str_lab_intro_1
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_queue + 256
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 4], 2

    # Queue 2
    push OFFSET FLAT:str_lab_intro_2
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_queue + 512
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 8], 1

    # Queue 3
    push OFFSET FLAT:str_lab_intro_3
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_queue + 768
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 12], 2

    # Queue 4
    push OFFSET FLAT:str_lab_intro_4
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_queue + 1024
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 16], 1

    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 5
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 0

    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_queue + 0
    push OFFSET FLAT:str_fmt_s
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 16

    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    pop ebx
    ret

# ==============================================================================
# 10. void _start_vila_door_entry(int door_type, int target_map, int entry_tx)
# ==============================================================================
.globl _start_vila_door_entry
.def _start_vila_door_entry; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _start_vila_door_entry] Inicia animacao de abertura de porta e transicao de mapa na Vila
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_start_vila_door_entry:
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    jne .L_svde_ret

    push SFX_DOOR
    call _play_sfx
    add esp, 4

    mov eax, DWORD PTR [esp + 4]    # door_type
    mov ecx, DWORD PTR [esp + 8]    # target_map
    mov edx, DWORD PTR [esp + 12]   # entry_tx

    mov DWORD PTR [_g_ctx + CTX_vila_door_anim_active], eax
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_OPENING
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_entry_tx], edx
    mov DWORD PTR [_g_ctx + CTX_vila_door_target_map], ecx
    mov DWORD PTR [_g_ctx + CTX_player_tx], edx
    mov DWORD PTR [_g_ctx + CTX_player_ty], 9
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_is_running], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 255
    call _sync_player_screen_pos
.L_svde_ret:
    ret

# ==============================================================================
# 11. int _check_overworld_tile_triggers(void)
# ==============================================================================
.globl _check_overworld_tile_triggers
.def _check_overworld_tile_triggers; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _check_overworld_tile_triggers] Verifica portais/portas/escadas entre os 10 mapas e encontros aleatorios na grama alta
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_check_overworld_tile_triggers:
    push ebx
    push esi
    push edi
    sub esp, PKMN_SIZE + 16         # local Pokemon wild_mon at [esp]

    mov esi, DWORD PTR [_g_ctx + CTX_player_tx]  # ntx
    mov edi, DWORD PTR [_g_ctx + CTX_player_ty]  # nty
    mov ebx, DWORD PTR [_g_ctx + CTX_current_map]

    cmp ebx, MAP_VILA
    je .L_cott_vila
    cmp ebx, MAP_CASA
    je .L_cott_casa
    cmp ebx, MAP_QUARTO
    je .L_cott_quarto
    cmp ebx, MAP_CAVERNA
    je .L_cott_caverna
    cmp ebx, MAP_LABORATORIO
    je .L_cott_lab
    cmp ebx, MAP_BOSQUE
    je .L_cott_bosque
    cmp ebx, MAP_CIDADE
    je .L_cott_cidade
    cmp ebx, MAP_GINASIO
    je .L_cott_ginasio
    cmp ebx, MAP_LOLOSTORE
    je .L_cott_store
    cmp ebx, MAP_LOLOCENTER
    je .L_cott_center
    jmp .L_cott_0

# --- MAP_VILA ---
.L_cott_vila:
    cmp edi, 1
    jg .L_cott_0
    cmp esi, 15
    je .L_cott_vila_n
    cmp esi, 16
    jne .L_cott_0
.L_cott_vila_n:
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne .L_cott_vila_go_bosque
    push OFFSET FLAT:str_vila_no_mon
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    mov DWORD PTR [_g_ctx + CTX_player_ty], 2
    call _sync_player_screen_pos
    jmp .L_cott_1
.L_cott_vila_go_bosque:
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_BOSQUE
    mov eax, 14
    cmp esi, 15
    jne .L_cott_vb_tx
    mov eax, 13
.L_cott_vb_tx:
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], 29
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    call _sync_player_screen_pos
    jmp .L_cott_1

# --- MAP_CASA ---
.L_cott_casa:
    cmp edi, 5
    jne .L_cott_casa_exit
    cmp esi, 1
    je .L_cott_casa_up
    cmp esi, 2
    jne .L_cott_casa_exit
.L_cott_casa_up:
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_QUARTO
    mov DWORD PTR [_g_ctx + CTX_player_tx], esi
    mov DWORD PTR [_g_ctx + CTX_player_ty], 6
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_stair_exit_dir], DIR_UP
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 2
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 255
    jmp .L_cott_1
.L_cott_casa_exit:
    cmp edi, 13
    jne .L_cott_0
    cmp esi, 9
    je .L_cott_casa_out
    cmp esi, 10
    jne .L_cott_0
.L_cott_casa_out:
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_VILA
    mov DWORD PTR [_g_ctx + CTX_player_tx], 8
    mov DWORD PTR [_g_ctx + CTX_player_ty], 8
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 1
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_EXIT_WALK_OUT
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], VILA_DOOR_FRAMES - 1
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_entry_tx], 8
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov DWORD PTR [_g_ctx + CTX_is_running], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 80
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 220
    jmp .L_cott_1

# --- MAP_QUARTO ---
.L_cott_quarto:
    cmp edi, 5
    jne .L_cott_0
    cmp esi, 1
    je .L_cott_q_down
    cmp esi, 2
    jne .L_cott_0
.L_cott_q_down:
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_CASA
    mov DWORD PTR [_g_ctx + CTX_player_tx], esi
    mov DWORD PTR [_g_ctx + CTX_player_ty], 5
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_stair_exit_dir], DIR_DOWN
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 3
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 255
    jmp .L_cott_1

# --- MAP_CAVERNA ---
.L_cott_caverna:
    imul eax, edi, 25
    add eax, esi
    cmp BYTE PTR [CAVERNA_GRID + eax], 'W'
    jne .L_cott_0
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_QUARTO
    mov DWORD PTR [_g_ctx + CTX_player_tx], 11
    mov DWORD PTR [_g_ctx + CTX_player_ty], 5
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 255
    jmp .L_cott_1

# --- MAP_LABORATORIO ---
.L_cott_lab:
    cmp edi, 13
    jne .L_cott_0
    cmp esi, 9
    je .L_cott_lab_out
    cmp esi, 10
    jne .L_cott_0
.L_cott_lab_out:
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_VILA
    mov DWORD PTR [_g_ctx + CTX_player_tx], 24
    mov DWORD PTR [_g_ctx + CTX_player_ty], 8
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov eax, DWORD PTR [flt_981]
    mov DWORD PTR [_g_ctx + CTX_player_screen_x], eax
    call _update_camera
    mov DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 2
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_EXIT_WALK_OUT
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], VILA_DOOR_FRAMES - 1
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_entry_tx], 24
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov DWORD PTR [_g_ctx + CTX_is_running], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 80
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 220
    jmp .L_cott_1

# --- MAP_BOSQUE ---
.L_cott_bosque:
    cmp edi, 1
    jg .L_cott_bos_s
    cmp esi, 11
    je .L_cott_bos_cid
    cmp esi, 12
    jne .L_cott_bos_s
.L_cott_bos_cid:
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_CIDADE
    mov eax, 10
    cmp esi, 11
    jne .L_cott_bc_tx
    mov eax, 9
.L_cott_bc_tx:
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], 13
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    call _sync_player_screen_pos
    jmp .L_cott_1

.L_cott_bos_s:
    cmp edi, 30
    jl .L_cott_bos_grass
    cmp esi, 13
    je .L_cott_bos_vila
    cmp esi, 14
    jne .L_cott_bos_grass
.L_cott_bos_vila:
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_VILA
    mov eax, 16
    cmp esi, 13
    jne .L_cott_bv_tx
    mov eax, 15
.L_cott_bv_tx:
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], 2
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    jmp .L_cott_1

.L_cott_bos_grass:
    push edi
    push esi
    push MAP_BOSQUE
    call _is_tall_grass_tile
    add esp, 12
    test eax, eax
    jz .L_cott_0
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne .L_cott_bos_roll
    push OFFSET FLAT:str_bosque_no_mon
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_cott_1

.L_cott_bos_roll:
    call _rand
    and eax, 3
    jnz .L_cott_0
    call _roll_wild_grass_pokemon
    mov ebx, eax                    # wild_id
    call _rand
    and eax, 1
    add eax, 5                      # lvl = 5 + (rand() % 2)
    lea ecx, [esp]                  # &wild_mon
    push eax
    push ebx
    push ecx
    call _create_creature_by_id
    add esp, 12
    lea ecx, [esp]
    push 1                          # battle_tag = 1
    push 1                          # is_wild = 1
    push BG_FOREST
    push 0                          # enemy2_opt = NULL
    push ecx                        # &wild_mon
    call _start_overworld_battle_ptr
    add esp, 20
    jmp .L_cott_1

# --- MAP_CIDADE ---
.L_cott_cidade:
    cmp edi, 4
    jne .L_cott_cid_s
    cmp esi, 9
    je .L_cott_cid_gym
    cmp esi, 10
    jne .L_cott_cid_s
.L_cott_cid_gym:
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_GINASIO
    mov DWORD PTR [_g_ctx + CTX_player_tx], esi
    mov DWORD PTR [_g_ctx + CTX_player_ty], 12
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 220
    jmp .L_cott_1

.L_cott_cid_s:
    cmp edi, 14
    jne .L_cott_0
    cmp esi, 9
    je .L_cott_cid_bos
    cmp esi, 10
    jne .L_cott_0
.L_cott_cid_bos:
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_BOSQUE
    mov eax, 12
    cmp esi, 9
    jne .L_cott_cb_tx
    mov eax, 11
.L_cott_cb_tx:
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], 2
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    jmp .L_cott_1

# --- MAP_GINASIO ---
.L_cott_ginasio:
    cmp edi, 14
    jne .L_cott_0
    cmp esi, 9
    je .L_cott_gym_out
    cmp esi, 10
    jne .L_cott_0
.L_cott_gym_out:
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_CIDADE
    mov DWORD PTR [_g_ctx + CTX_player_tx], esi
    mov DWORD PTR [_g_ctx + CTX_player_ty], 5
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 220
    jmp .L_cott_1

# --- MAP_LOLOSTORE ---
.L_cott_store:
    cmp edi, 14
    jne .L_cott_0
    cmp esi, 9
    je .L_cott_st_out
    cmp esi, 10
    jne .L_cott_0
.L_cott_st_out:
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_CIDADE
    mov DWORD PTR [_g_ctx + CTX_player_tx], 2
    mov DWORD PTR [_g_ctx + CTX_player_ty], 8
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 3
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_EXIT_WALK_OUT
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], VILA_DOOR_FRAMES - 1
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_entry_tx], 2
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov DWORD PTR [_g_ctx + CTX_is_running], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 80
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 220
    jmp .L_cott_1

# --- MAP_LOLOCENTER ---
.L_cott_center:
    cmp edi, 14
    jne .L_cott_0
    cmp esi, 9
    je .L_cott_ctr_out
    cmp esi, 10
    jne .L_cott_0
.L_cott_ctr_out:
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_CIDADE
    mov DWORD PTR [_g_ctx + CTX_player_tx], 17
    mov DWORD PTR [_g_ctx + CTX_player_ty], 8
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 4
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_EXIT_WALK_OUT
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], VILA_DOOR_FRAMES - 1
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_entry_tx], 17
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov DWORD PTR [_g_ctx + CTX_is_running], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 80
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 220
    jmp .L_cott_1

.L_cott_0:
    xor eax, eax
    add esp, PKMN_SIZE + 16
    pop edi
    pop esi
    pop ebx
    ret
.L_cott_1:
    mov eax, 1
    add esp, PKMN_SIZE + 16
    pop edi
    pop esi
    pop ebx
    ret

# ==============================================================================
# 12. int _start_player_step(int dx, int dy, int new_dir)
# ==============================================================================
.globl _start_player_step
.def _start_player_step; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _start_player_step] Inicia deslocamento suave de 1 tile na direcao escolhida se o destino for andavel
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_start_player_step:
    push ebx
    push esi
    push edi

    mov esi, DWORD PTR [esp + 16]   # dx
    mov edi, DWORD PTR [esp + 20]   # dy
    mov ebx, DWORD PTR [esp + 24]   # new_dir

    cmp DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jne .L_sps_0
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne .L_sps_0
    cmp DWORD PTR [_g_ctx + CTX_battle_transition_pending], 0
    jne .L_sps_0
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    jg .L_sps_0
    cmp DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 120
    jg .L_sps_0
    call _is_lab_cutscene_locking_input
    test eax, eax
    jnz .L_sps_0
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    jne .L_sps_0

    mov DWORD PTR [_g_ctx + CTX_player_dir], ebx

    mov eax, DWORD PTR [_g_ctx + CTX_current_map]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_tx]
    mov edx, DWORD PTR [_g_ctx + CTX_player_ty]

    # Vila doors: dy == -1 && player_ty == 9
    cmp eax, MAP_VILA
    jne .L_sps_chk_cidade
    cmp edi, -1
    jne .L_sps_walk
    cmp edx, 9
    jne .L_sps_walk
    cmp ecx, 8
    jne .L_sps_vila_lab
    push 8
    push MAP_CASA
    push 1
    call _start_vila_door_entry
    add esp, 12
    jmp .L_sps_1
.L_sps_vila_lab:
    cmp ecx, 24
    je .L_sps_vila_lab_go
    cmp ecx, 25
    jne .L_sps_walk
.L_sps_vila_lab_go:
    push ecx
    push MAP_LABORATORIO
    push 2
    call _start_vila_door_entry
    add esp, 12
    jmp .L_sps_1

.L_sps_chk_cidade:
    cmp eax, MAP_CIDADE
    jne .L_sps_chk_quarto
    cmp edi, -1
    jne .L_sps_walk
    cmp edx, 9
    jne .L_sps_walk
    cmp ecx, 2
    jne .L_sps_cid_ctr
    push 2
    push MAP_LOLOSTORE
    push 3
    call _start_vila_door_entry
    add esp, 12
    jmp .L_sps_1
.L_sps_cid_ctr:
    cmp ecx, 17
    jne .L_sps_walk
    push 17
    push MAP_LOLOCENTER
    push 4
    call _start_vila_door_entry
    add esp, 12
    jmp .L_sps_1

.L_sps_chk_quarto:
    cmp eax, MAP_QUARTO
    jne .L_sps_chk_caverna
    cmp DWORD PTR [_g_ctx + CTX_gym_leader_defeated], 0
    je .L_sps_walk
    cmp edi, -1
    jne .L_sps_walk
    cmp edx, 5
    jne .L_sps_walk
    cmp ecx, 11
    je .L_sps_q_portal
    cmp ecx, 12
    jne .L_sps_walk
.L_sps_q_portal:
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_CAVERNA
    mov DWORD PTR [_g_ctx + CTX_player_tx], 11
    mov DWORD PTR [_g_ctx + CTX_player_ty], 28
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 255
    jmp .L_sps_1

.L_sps_chk_caverna:
    cmp eax, MAP_CAVERNA
    jne .L_sps_walk
    cmp edi, 1
    jne .L_sps_walk
    cmp edx, 29
    jne .L_sps_walk
    cmp ecx, 10
    jl .L_sps_walk
    cmp ecx, 13
    jg .L_sps_walk
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_QUARTO
    mov DWORD PTR [_g_ctx + CTX_player_tx], 11
    mov DWORD PTR [_g_ctx + CTX_player_ty], 5
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 255
    jmp .L_sps_1

.L_sps_walk:
    add esi, ecx                    # ntx = player_tx + dx
    add edi, edx                    # nty = player_ty + dy
    push edi
    push esi
    push eax
    call _is_tile_walkable
    add esp, 12
    test eax, eax
    jnz .L_sps_begin
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    jmp .L_sps_0

.L_sps_begin:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov eax, SFX_STEP_L
    test DWORD PTR [_g_ctx + CTX_walk_anim_cycle], 1
    jz .L_sps_sfx
    mov eax, SFX_STEP_R
.L_sps_sfx:
    push eax
    call _play_sfx
    add esp, 4

    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_ty]
    mov DWORD PTR [_g_ctx + CTX_player_start_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_start_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_player_target_tx], esi
    mov DWORD PTR [_g_ctx + CTX_player_target_ty], edi
    mov DWORD PTR [_g_ctx + CTX_move_step_frame], 0

    # Check running: Shift, 'X', 'K'
    xor ebx, ebx
    push VK_SHIFT
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_sps_run_yes
    push 'X'
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_sps_run_yes
    push 'K'
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jz .L_sps_run_set
.L_sps_run_yes:
    mov ebx, 1
.L_sps_run_set:
    mov DWORD PTR [_g_ctx + CTX_is_running], ebx
    mov eax, 20
    test ebx, ebx
    jz .L_sps_msf
    mov eax, 10
.L_sps_msf:
    mov DWORD PTR [_g_ctx + CTX_max_step_frames], eax
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0

.L_sps_1:
    mov eax, 1
    pop edi
    pop esi
    pop ebx
    ret
.L_sps_0:
    xor eax, eax
    pop edi
    pop esi
    pop ebx
    ret

# ==============================================================================
# 13. void _check_continuous_input(void)
# ==============================================================================
.globl _check_continuous_input
.def _check_continuous_input; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _check_continuous_input] Le teclas direcionais (WASD / Setas) e Shift (corrida) para movimento continuo
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_check_continuous_input:
    cmp DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jne .L_cci_ret
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne .L_cci_ret
    cmp DWORD PTR [_g_ctx + CTX_battle_transition_pending], 0
    jne .L_cci_ret
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    jg .L_cci_ret
    cmp DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 120
    jg .L_cci_ret
    call _is_lab_cutscene_locking_input
    test eax, eax
    jnz .L_cci_ret
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    jne .L_cci_ret

    # UP / W
    push VK_UP
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_cci_up
    push 'W'
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_cci_up

    # DOWN / S
    push VK_DOWN
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_cci_down
    push 'S'
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_cci_down

    # LEFT / A
    push VK_LEFT
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_cci_left
    push 'A'
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_cci_left

    # RIGHT / D
    push VK_RIGHT
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_cci_right
    push 'D'
    call _GetAsyncKeyState@4
    test ax, 0x8000
    jnz .L_cci_right
    ret

.L_cci_up:
    push DIR_UP
    push -1
    push 0
    call _start_player_step
    add esp, 12
    ret
.L_cci_down:
    push DIR_DOWN
    push 1
    push 0
    call _start_player_step
    add esp, 12
    ret
.L_cci_left:
    push DIR_LEFT
    push 0
    push -1
    call _start_player_step
    add esp, 12
    ret
.L_cci_right:
    push DIR_RIGHT
    push 0
    push 1
    call _start_player_step
    add esp, 12
.L_cci_ret:
    ret

# ==============================================================================
# 14. void _update_overworld_movement(void)
# ==============================================================================
.globl _update_overworld_movement
.def _update_overworld_movement; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _update_overworld_movement] Atualiza interpolacao de passo (andar/correr), animacao de caminhada e transicoes de mapa a 60 FPS
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# funcao responsavel pela atualizacao das coordenadas do personagem / interpolacao entre origem e destino 

_update_overworld_movement:
    push ebx
    push esi
    push edi
    sub esp, 24                     # [esp+0..20] scratch floats/ints

    # Fade-in update
    mov eax, DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha]
    test eax, eax
    jle .L_uom_chk_door
    sub eax, 22
    jns .L_uom_fade_ok
    xor eax, eax
.L_uom_fade_ok:
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], eax

.L_uom_chk_door:
    mov eax, DWORD PTR [_g_ctx + CTX_current_map]
    cmp eax, MAP_VILA
    je .L_uom_door_map
    cmp eax, MAP_CIDADE
    jne .L_uom_chk_lab
.L_uom_door_map:
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    jle .L_uom_chk_lab

    mov ebx, DWORD PTR [_g_ctx + CTX_vila_door_phase]
    cmp ebx, DOOR_PHASE_OPENING
    je .L_uom_d_open
    cmp ebx, DOOR_PHASE_WALK_IN
    je .L_uom_d_walkin
    cmp ebx, DOOR_PHASE_FADE_OUT
    je .L_uom_d_fadeout
    cmp ebx, DOOR_PHASE_EXIT_WALK_OUT
    je .L_uom_d_walkout
    cmp ebx, DOOR_PHASE_EXIT_CLOSING
    je .L_uom_d_close
    jmp .L_uom_ret

.L_uom_d_open:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 255
    inc DWORD PTR [_g_ctx + CTX_vila_door_timer]
    cmp DWORD PTR [_g_ctx + CTX_vila_door_frame], VILA_DOOR_FRAMES - 1
    jge .L_uom_d_open_wait
    cmp DWORD PTR [_g_ctx + CTX_vila_door_timer], 3
    jl .L_uom_ret
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    inc DWORD PTR [_g_ctx + CTX_vila_door_frame]
    jmp .L_uom_ret
.L_uom_d_open_wait:
    cmp DWORD PTR [_g_ctx + CTX_vila_door_timer], 4
    jl .L_uom_ret
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_WALK_IN
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    jmp .L_uom_ret

.L_uom_d_walkin:
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], VILA_DOOR_FRAMES - 1
    inc DWORD PTR [_g_ctx + CTX_vila_door_walk_frame]
    # t = vila_door_walk_frame / 18.0f, clamped to 1.0f -> [esp+0]
    fild DWORD PTR [_g_ctx + CTX_vila_door_walk_frame]
    fdiv DWORD PTR [flt_18]
    fcom DWORD PTR [flt_one]
    fnstsw ax
    sahf
    jbe .L_uom_wi_t
    fstp st(0)
    fld DWORD PTR [flt_one]
.L_uom_wi_t:
    fstp DWORD PTR [esp + 0]        # t

    # start_x = vila_door_entry_tx * 40 -> [esp+4]
    mov eax, DWORD PTR [_g_ctx + CTX_vila_door_entry_tx]
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [esp + 16], eax
    fild DWORD PTR [esp + 16]
    fst DWORD PTR [esp + 4]         # start_x
    # target_x = (anim_active == 2) ? 981.0f : start_x
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 2
    jne .L_uom_wi_tx_same
    fstp st(0)
    fld DWORD PTR [flt_981]
.L_uom_wi_tx_same:
    fstp DWORD PTR [esp + 8]        # target_x

    # t_center = (t < 0.7f) ? (t / 0.7f) : 1.0f
    fld DWORD PTR [esp + 0]
    fcom DWORD PTR [flt_0_70]
    fnstsw ax
    sahf
    jae .L_uom_wi_tc1
    fdiv DWORD PTR [flt_0_70]
    jmp .L_uom_wi_tc_ok
.L_uom_wi_tc1:
    fstp st(0)
    fld DWORD PTR [flt_one]
.L_uom_wi_tc_ok:
    # player_screen_x = start_x + (target_x - start_x) * t_center
    fld DWORD PTR [esp + 8]
    fsub DWORD PTR [esp + 4]
    fmulp st(1), st(0)
    fadd DWORD PTR [esp + 4]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_x]

    # player_screen_y = 344.0f + (target_y - 344.0f) * t
    fld DWORD PTR [flt_305]
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 2
    jne .L_uom_wi_ty_ok
    fstp st(0)
    fld DWORD PTR [flt_302]
.L_uom_wi_ty_ok:
    fsub DWORD PTR [flt_344]
    fmul DWORD PTR [esp + 0]
    fadd DWORD PTR [flt_344]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_y]

    call _update_camera

    # anim_f = clamp((int)(t * 8.0f), 0, 7)
    fld DWORD PTR [esp + 0]
    fmul DWORD PTR [flt_8]
    call .L_f2i_trunc
    test eax, eax
    jns .L_uom_wi_af1
    xor eax, eax
.L_uom_wi_af1:
    cmp eax, 7
    jle .L_uom_wi_af2
    mov eax, 7
.L_uom_wi_af2:
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], eax

    # alpha fade if t > 0.45f
    fld DWORD PTR [esp + 0]
    fcomp DWORD PTR [flt_0_45]
    fnstsw ax
    sahf
    jbe .L_uom_wi_a255
    fld DWORD PTR [esp + 0]
    fsub DWORD PTR [flt_0_45]
    fdiv DWORD PTR [flt_0_55]
    fmul DWORD PTR [flt_225]
    call .L_f2i_trunc
    mov ecx, 255
    sub ecx, eax
    cmp ecx, 30
    jge .L_uom_wi_astore
    mov ecx, 30
.L_uom_wi_astore:
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], ecx
    jmp .L_uom_wi_endchk
.L_uom_wi_a255:
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 255
.L_uom_wi_endchk:
    cmp DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 18
    jl .L_uom_ret
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_FADE_OUT
    mov DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 0
    jmp .L_uom_ret

.L_uom_d_fadeout:
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 0
    add DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 26
    cmp DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 255
    jl .L_uom_ret
    mov ebx, DWORD PTR [_g_ctx + CTX_vila_door_target_map]
    mov DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_NONE
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 255
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 255

    cmp ebx, MAP_CASA
    je .L_uom_fo_std
    cmp ebx, MAP_LOLOSTORE
    je .L_uom_fo_std
    cmp ebx, MAP_LOLOCENTER
    je .L_uom_fo_std
    cmp ebx, MAP_LABORATORIO
    jne .L_uom_ret

    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_LABORATORIO
    mov DWORD PTR [_g_ctx + CTX_player_tx], 9
    mov DWORD PTR [_g_ctx + CTX_player_ty], 12
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    push 32
    push 0
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_speaker
    call _memset
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne .L_uom_fo_lab_none
    cmp DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], 0
    jne .L_uom_fo_lab_none
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_WAIT_FADE
    mov DWORD PTR [_g_ctx + CTX_lab_intro_timer], 0
    mov DWORD PTR [_g_ctx + CTX_lab_intro_walk_steps_left], 0
    jmp .L_uom_ret
.L_uom_fo_lab_none:
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_NONE
    jmp .L_uom_ret

.L_uom_fo_std:
    mov DWORD PTR [_g_ctx + CTX_current_map], ebx
    mov DWORD PTR [_g_ctx + CTX_player_tx], 9
    mov DWORD PTR [_g_ctx + CTX_player_ty], 12
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    call _sync_player_screen_pos
    jmp .L_uom_ret

.L_uom_d_walkout:
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], VILA_DOOR_FRAMES - 1
    inc DWORD PTR [_g_ctx + CTX_vila_door_walk_frame]
    fild DWORD PTR [_g_ctx + CTX_vila_door_walk_frame]
    fdiv DWORD PTR [flt_18]
    fcom DWORD PTR [flt_one]
    fnstsw ax
    sahf
    jbe .L_uom_wo_t
    fstp st(0)
    fld DWORD PTR [flt_one]
.L_uom_wo_t:
    fstp DWORD PTR [esp + 0]        # t

    mov eax, DWORD PTR [_g_ctx + CTX_vila_door_entry_tx]
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [esp + 16], eax
    fild DWORD PTR [esp + 16]
    fst DWORD PTR [esp + 8]         # target_x
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 2
    jne .L_uom_wo_sx
    fstp st(0)
    fld DWORD PTR [flt_981]
.L_uom_wo_sx:
    fstp DWORD PTR [esp + 4]        # start_x

    # player_screen_x = start_x + (target_x - start_x) * t
    fld DWORD PTR [esp + 8]
    fsub DWORD PTR [esp + 4]
    fmul DWORD PTR [esp + 0]
    fadd DWORD PTR [esp + 4]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_x]

    # start_y = (anim_active == 2) ? 302.0f : 305.0f; target_y = 344.0f
    fld DWORD PTR [flt_305]
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 2
    jne .L_uom_wo_sy
    fstp st(0)
    fld DWORD PTR [flt_302]
.L_uom_wo_sy:
    fst DWORD PTR [esp + 12]        # start_y
    fsubr DWORD PTR [flt_344]       # 344 - start_y
    fmul DWORD PTR [esp + 0]
    fadd DWORD PTR [esp + 12]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_y]

    call _update_camera

    fld DWORD PTR [esp + 0]
    fmul DWORD PTR [flt_8]
    call .L_f2i_trunc
    test eax, eax
    jns .L_uom_wo_af1
    xor eax, eax
.L_uom_wo_af1:
    cmp eax, 7
    jle .L_uom_wo_af2
    mov eax, 7
.L_uom_wo_af2:
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], eax

    fld DWORD PTR [esp + 0]
    fcomp DWORD PTR [flt_0_45]
    fnstsw ax
    sahf
    jae .L_uom_wo_a255
    fld DWORD PTR [esp + 0]
    fmul DWORD PTR [flt_175]
    fdiv DWORD PTR [flt_0_45]
    call .L_f2i_trunc
    add eax, 80
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], eax
    jmp .L_uom_wo_endchk
.L_uom_wo_a255:
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 255
.L_uom_wo_endchk:
    cmp DWORD PTR [_g_ctx + CTX_vila_door_walk_frame], 18
    jl .L_uom_ret
    mov eax, DWORD PTR [_g_ctx + CTX_vila_door_entry_tx]
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], 9
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 255
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_EXIT_CLOSING
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    jmp .L_uom_ret

.L_uom_d_close:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_render_alpha], 255
    inc DWORD PTR [_g_ctx + CTX_vila_door_timer]
    cmp DWORD PTR [_g_ctx + CTX_vila_door_timer], 3
    jl .L_uom_ret
    mov DWORD PTR [_g_ctx + CTX_vila_door_timer], 0
    dec DWORD PTR [_g_ctx + CTX_vila_door_frame]
    cmp DWORD PTR [_g_ctx + CTX_vila_door_frame], 0
    jg .L_uom_ret
    mov DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    mov DWORD PTR [_g_ctx + CTX_vila_door_phase], DOOR_PHASE_NONE
    mov DWORD PTR [_g_ctx + CTX_vila_door_frame], 0
    jmp .L_uom_ret

# --- Lab Intro Cutscene ---
.L_uom_chk_lab:
    cmp DWORD PTR [_g_ctx + CTX_current_map], MAP_LABORATORIO
    jne .L_uom_chk_stair
    mov ebx, DWORD PTR [_g_ctx + CTX_lab_intro_phase]
    cmp ebx, LAB_INTRO_WAIT_FADE
    je .L_uom_lab_wf
    cmp ebx, LAB_INTRO_EXCLAMATION
    je .L_uom_lab_ex
    cmp ebx, LAB_INTRO_WALK_TO_PROF
    je .L_uom_lab_wk
    jmp .L_uom_chk_stair

.L_uom_lab_wf:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    cmp DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 60
    jg .L_uom_ret
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_EXCLAMATION
    mov DWORD PTR [_g_ctx + CTX_lab_intro_timer], 0
    jmp .L_uom_ret

.L_uom_lab_ex:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    inc DWORD PTR [_g_ctx + CTX_lab_intro_timer]
    cmp DWORD PTR [_g_ctx + CTX_lab_intro_timer], 34
    jl .L_uom_ret
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_WALK_TO_PROF
    mov DWORD PTR [_g_ctx + CTX_lab_intro_walk_steps_left], 2
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    mov DWORD PTR [_g_ctx + CTX_is_running], 0
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_ty]
    mov DWORD PTR [_g_ctx + CTX_player_start_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_start_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_player_target_tx], eax
    dec ecx
    mov DWORD PTR [_g_ctx + CTX_player_target_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_move_step_frame], 0
    mov DWORD PTR [_g_ctx + CTX_max_step_frames], 14
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    jmp .L_uom_ret

.L_uom_lab_wk:
    call .L_uom_interp_step
    mov eax, DWORD PTR [_g_ctx + CTX_move_step_frame]
    cmp eax, DWORD PTR [_g_ctx + CTX_max_step_frames]
    jl .L_uom_ret
    mov eax, DWORD PTR [_g_ctx + CTX_player_target_tx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_target_ty]
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], ecx
    call _sync_player_screen_pos
    inc DWORD PTR [_g_ctx + CTX_walk_anim_cycle]
    dec DWORD PTR [_g_ctx + CTX_lab_intro_walk_steps_left]
    cmp DWORD PTR [_g_ctx + CTX_lab_intro_walk_steps_left], 0
    jle .L_uom_lab_done
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_ty]
    mov DWORD PTR [_g_ctx + CTX_player_start_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_start_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_player_target_tx], eax
    dec ecx
    mov DWORD PTR [_g_ctx + CTX_player_target_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_move_step_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    jmp .L_uom_ret
.L_uom_lab_done:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_CHATTING
    call _start_lab_intro_chat
    jmp .L_uom_ret

# --- Stair Auto-Exit ---
.L_uom_chk_stair:
    mov eax, DWORD PTR [_g_ctx + CTX_current_map]
    cmp eax, MAP_CASA
    je .L_uom_st_m
    cmp eax, MAP_QUARTO
    jne .L_uom_chk_sub
.L_uom_st_m:
    cmp DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    jle .L_uom_chk_sub
    cmp DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 100
    jle .L_uom_st_go
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    jmp .L_uom_ret
.L_uom_st_go:
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    jne .L_uom_st_step
    mov edx, -1
    cmp DWORD PTR [_g_ctx + CTX_stair_exit_dir], DIR_DOWN
    jne .L_uom_st_dy1
    mov edx, 1
.L_uom_st_dy1:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov eax, DWORD PTR [_g_ctx + CTX_stair_exit_dir]
    mov DWORD PTR [_g_ctx + CTX_player_dir], eax
    mov DWORD PTR [_g_ctx + CTX_is_running], 0
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_ty]
    mov DWORD PTR [_g_ctx + CTX_player_start_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_start_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_player_target_tx], eax
    add ecx, edx
    mov DWORD PTR [_g_ctx + CTX_player_target_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_move_step_frame], 0
    mov DWORD PTR [_g_ctx + CTX_max_step_frames], 14
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    jmp .L_uom_ret
.L_uom_st_step:
    call .L_uom_interp_step
    mov eax, DWORD PTR [_g_ctx + CTX_move_step_frame]
    cmp eax, DWORD PTR [_g_ctx + CTX_max_step_frames]
    jl .L_uom_ret
    mov eax, DWORD PTR [_g_ctx + CTX_player_target_tx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_target_ty]
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], ecx
    call _sync_player_screen_pos
    inc DWORD PTR [_g_ctx + CTX_walk_anim_cycle]
    dec DWORD PTR [_g_ctx + CTX_stair_exit_steps_left]
    cmp DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    jle .L_uom_st_done
    mov edx, -1
    cmp DWORD PTR [_g_ctx + CTX_stair_exit_dir], DIR_DOWN
    jne .L_uom_st_dy2
    mov edx, 1
.L_uom_st_dy2:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 1
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_ty]
    mov DWORD PTR [_g_ctx + CTX_player_start_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_start_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_player_target_tx], eax
    add ecx, edx
    mov DWORD PTR [_g_ctx + CTX_player_target_ty], ecx
    mov DWORD PTR [_g_ctx + CTX_move_step_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    jmp .L_uom_ret
.L_uom_st_done:
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    jmp .L_uom_ret

# --- Normal Movement ---
.L_uom_chk_sub:
    cmp DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jne .L_uom_sub_stop
    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne .L_uom_sub_stop
    cmp DWORD PTR [_g_ctx + CTX_battle_transition_pending], 0
    je .L_uom_normal
.L_uom_sub_stop:
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    je .L_uom_ret
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    jmp .L_uom_ret

.L_uom_normal:
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    je .L_uom_idle
    call .L_uom_interp_step
    mov eax, DWORD PTR [_g_ctx + CTX_move_step_frame]
    cmp eax, DWORD PTR [_g_ctx + CTX_max_step_frames]
    jl .L_uom_ret

    mov eax, DWORD PTR [_g_ctx + CTX_player_target_tx]
    mov ecx, DWORD PTR [_g_ctx + CTX_player_target_ty]
    mov DWORD PTR [_g_ctx + CTX_player_tx], eax
    mov DWORD PTR [_g_ctx + CTX_player_ty], ecx
    call _sync_player_screen_pos
    inc DWORD PTR [_g_ctx + CTX_walk_anim_cycle]
    inc DWORD PTR [_g_ctx + CTX_care_step_accum]
    cmp DWORD PTR [_g_ctx + CTX_care_step_accum], 12
    jl .L_uom_care_done
    mov DWORD PTR [_g_ctx + CTX_care_step_accum], 0
    xor esi, esi
.L_uom_care_loop:
    cmp esi, DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT]
    jge .L_uom_care_done
    cmp esi, MAX_TEAM
    jge .L_uom_care_done
    imul eax, esi, CARE_SIZE
    lea edi, [_g_ctx + CTX_care_stats + eax]
    cmp DWORD PTR [edi + CARE_HUNGER], 15
    jle .L_uom_c1
    dec DWORD PTR [edi + CARE_HUNGER]
.L_uom_c1:
    cmp DWORD PTR [edi + CARE_HYGIENE], 15
    jle .L_uom_c2
    dec DWORD PTR [edi + CARE_HYGIENE]
.L_uom_c2:
    cmp DWORD PTR [edi + CARE_AFFECTION], 15
    jle .L_uom_c3
    dec DWORD PTR [edi + CARE_AFFECTION]
.L_uom_c3:
    inc esi
    jmp .L_uom_care_loop

.L_uom_care_done:
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], 0
    mov DWORD PTR [_g_ctx + CTX_player_moving], 0
    call _check_overworld_tile_triggers
    test eax, eax
    jnz .L_uom_ret
    call _check_continuous_input
    jmp .L_uom_ret

.L_uom_idle:
    call _check_continuous_input
.L_uom_ret:
    add esp, 24
    pop edi
    pop esi
    pop ebx
    ret

# Local helper: interpolates 1 frame of tile-to-tile step
.L_uom_interp_step:
    sub esp, 16
    inc DWORD PTR [_g_ctx + CTX_move_step_frame]
    fild DWORD PTR [_g_ctx + CTX_move_step_frame]
    fidiv DWORD PTR [_g_ctx + CTX_max_step_frames]
    fcom DWORD PTR [flt_one]
    fnstsw ax
    sahf
    jbe .L_uis_t
    fstp st(0)
    fld DWORD PTR [flt_one]
.L_uis_t:
    fstp DWORD PTR [esp + 0]        # t

    mov eax, DWORD PTR [_g_ctx + CTX_player_start_tx]
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [esp + 4], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_target_tx]
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [esp + 8], eax
    fild DWORD PTR [esp + 8]
    fisub DWORD PTR [esp + 4]
    fmul DWORD PTR [esp + 0]
    fiadd DWORD PTR [esp + 4]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_x]

    mov eax, DWORD PTR [_g_ctx + CTX_player_start_ty]
    imul eax, eax, TILE_SIZE
    sub eax, 16
    mov DWORD PTR [esp + 4], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_target_ty]
    imul eax, eax, TILE_SIZE
    sub eax, 16
    mov DWORD PTR [esp + 8], eax
    fild DWORD PTR [esp + 8]
    fisub DWORD PTR [esp + 4]
    fmul DWORD PTR [esp + 0]
    fiadd DWORD PTR [esp + 4]
    fstp DWORD PTR [_g_ctx + CTX_player_screen_y]

    call _update_camera

    fld DWORD PTR [esp + 0]
    fmul DWORD PTR [flt_8]
    call .L_f2i_trunc
    test eax, eax
    jns .L_uis_af1
    xor eax, eax
.L_uis_af1:
    cmp eax, 7
    jle .L_uis_af2
    mov eax, 7
.L_uis_af2:
    mov DWORD PTR [_g_ctx + CTX_player_walk_frame], eax
    add esp, 16
    ret

# ==============================================================================
# 15. void _move_overworld_player(int dx, int dy, int new_dir)
# ==============================================================================
.globl _move_overworld_player
.def _move_overworld_player; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _move_overworld_player] Wrapper de entrada para mover o jogador no Overworld
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_move_overworld_player:
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    jne .L_mop_ret
    push DWORD PTR [esp + 12]
    push DWORD PTR [esp + 12]
    push DWORD PTR [esp + 12]
    call _start_player_step
    add esp, 12
.L_mop_ret:
    ret

# ==============================================================================
# 16. void _trigger_overworld_interaction(void)
# ==============================================================================
.globl _trigger_overworld_interaction
.def _trigger_overworld_interaction; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _trigger_overworld_interaction] Trata tecla de interacao (E/Enter/Espaco): conversa com NPCs, placa, Professor, Mae, Lolo Center e Giralolo
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_trigger_overworld_interaction:
    push ebx
    push esi
    push edi

    cmp DWORD PTR [_g_ctx + CTX_map_transition_active], 0
    jne .L_toi_ret
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    jne .L_toi_ret
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    jg .L_toi_ret
    cmp DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 120
    jg .L_toi_ret
    call _is_lab_cutscene_locking_input
    test eax, eax
    jnz .L_toi_ret

    # Dialog advance?
    cmp DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jne .L_toi_not_dlg

    mov eax, DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count]
    test eax, eax
    jle .L_toi_dlg_end
    mov ecx, DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx]
    inc ecx
    cmp ecx, eax
    jge .L_toi_dlg_end
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], ecx
    shl ecx, 8
    lea eax, [_g_ctx + CTX_ovw_dialog_queue + ecx]
    push eax
    push OFFSET FLAT:str_fmt_s
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 16
    jmp .L_toi_ret

.L_toi_dlg_end:
    mov ebx, DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete]
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    push 32
    push 0
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog_speaker
    call _memset
    add esp, 12
    cmp ebx, 1
    jne .L_toi_dlg_pb
    mov DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], 1
    mov DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_NONE
.L_toi_dlg_pb:
    mov eax, DWORD PTR [_g_ctx + CTX_ovw_pending_battle]
    test eax, eax
    jle .L_toi_dlg_close
    push eax
    call _launch_pending_overworld_battle
    add esp, 4
    jmp .L_toi_ret
.L_toi_dlg_close:
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jmp .L_toi_ret

.L_toi_not_dlg:
    cmp DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jne .L_toi_ret

    # Compute front tile (ftx in esi, fty in edi)
    mov esi, DWORD PTR [_g_ctx + CTX_player_tx]
    mov edi, DWORD PTR [_g_ctx + CTX_player_ty]
    mov eax, DWORD PTR [_g_ctx + CTX_player_dir]
    cmp eax, DIR_UP
    jne .L_toi_d1
    dec edi
    jmp .L_toi_dir_ok
.L_toi_d1:
    cmp eax, DIR_DOWN
    jne .L_toi_d2
    inc edi
    jmp .L_toi_dir_ok
.L_toi_d2:
    cmp eax, DIR_LEFT
    jne .L_toi_d3
    dec esi
    jmp .L_toi_dir_ok
.L_toi_d3:
    cmp eax, DIR_RIGHT
    jne .L_toi_dir_ok
    inc esi
.L_toi_dir_ok:

    mov ebx, DWORD PTR [_g_ctx + CTX_current_map]
    cmp ebx, MAP_VILA
    je .L_toi_vila
    cmp ebx, MAP_CASA
    je .L_toi_casa
    cmp ebx, MAP_QUARTO
    je .L_toi_quarto
    cmp ebx, MAP_CAVERNA
    je .L_toi_caverna
    cmp ebx, MAP_LABORATORIO
    je .L_toi_lab
    cmp ebx, MAP_CIDADE
    je .L_toi_cidade
    cmp ebx, MAP_GINASIO
    je .L_toi_ginasio
    cmp ebx, MAP_LOLOCENTER
    je .L_toi_center
    cmp ebx, MAP_LOLOSTORE
    je .L_toi_store
    jmp .L_toi_ret

# Helper: set simple dialog string in eax and show OVW_SUB_DIALOG
.L_toi_show_str:
    push eax
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret

# --- MAP_VILA ---
.L_toi_vila:
    # House door: ftx==8 && (fty==7||fty==8) && player_ty==9
    cmp DWORD PTR [_g_ctx + CTX_player_ty], 9
    jne .L_toi_v_signs
    cmp edi, 7
    je .L_toi_v_dchk
    cmp edi, 8
    jne .L_toi_v_signs
.L_toi_v_dchk:
    cmp esi, 8
    jne .L_toi_v_dlab
    push 8
    push MAP_CASA
    push 1
    call _start_vila_door_entry
    add esp, 12
    jmp .L_toi_ret
.L_toi_v_dlab:
    cmp esi, 24
    je .L_toi_v_dlab_go
    cmp esi, 25
    jne .L_toi_v_signs
.L_toi_v_dlab_go:
    push DWORD PTR [_g_ctx + CTX_player_tx]
    push MAP_LABORATORIO
    push 2
    call _start_vila_door_entry
    add esp, 12
    jmp .L_toi_ret

.L_toi_v_signs:
    cmp edi, 9
    jne .L_toi_v_npc
    cmp esi, 7
    je .L_toi_v_scasa
    cmp esi, 8
    je .L_toi_v_scasa
    cmp esi, 22
    je .L_toi_v_slab
    cmp esi, 23
    je .L_toi_v_slab
    jmp .L_toi_v_npc
.L_toi_v_scasa:
    mov eax, OFFSET FLAT:str_vila_placa_casa
    jmp .L_toi_show_str
.L_toi_v_slab:
    mov eax, OFFSET FLAT:str_vila_placa_lab
    jmp .L_toi_show_str

.L_toi_v_npc:
    # abs(player_tx - 17) + abs(player_ty - 10) <= 1
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    sub eax, 17
    cdq
    xor eax, edx
    sub eax, edx
    mov ecx, eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    sub eax, 10
    cdq
    xor eax, edx
    sub eax, edx
    add eax, ecx
    cmp eax, 1
    jg .L_toi_v_lake
    mov eax, OFFSET FLAT:str_vila_morador
    jmp .L_toi_show_str

.L_toi_v_lake:
    mov ecx, DWORD PTR [_g_ctx + CTX_player_ty]
    cmp ecx, 12
    jne .L_toi_v_lake2
    cmp edi, 13
    jl .L_toi_v_lake2
    cmp esi, 4
    jl .L_toi_v_lake2
    cmp esi, 27
    jle .L_toi_v_lake_yes
.L_toi_v_lake2:
    cmp ecx, 12
    jl .L_toi_v_win
    cmp ecx, 15
    jg .L_toi_v_win
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    cmp eax, 15
    je .L_toi_v_lake2b
    cmp eax, 16
    jne .L_toi_v_win
.L_toi_v_lake2b:
    cmp edi, 16
    jge .L_toi_v_lake_yes
    cmp esi, 14
    jle .L_toi_v_lake_yes
    cmp esi, 17
    jl .L_toi_v_win
.L_toi_v_lake_yes:
    mov eax, OFFSET FLAT:str_vila_lago
    jmp .L_toi_show_str

.L_toi_v_win:
    cmp edi, 7
    je .L_toi_v_wchk
    cmp edi, 8
    jne .L_toi_ret
.L_toi_v_wchk:
    cmp esi, 21
    jne .L_toi_v_w2
    mov eax, OFFSET FLAT:str_vila_jan1
    jmp .L_toi_show_str
.L_toi_v_w2:
    cmp esi, 26
    jne .L_toi_ret
    mov eax, OFFSET FLAT:str_vila_jan2
    jmp .L_toi_show_str

# --- MAP_CASA ---
.L_toi_casa:
    # Mother at (11, 6)
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    sub eax, 11
    cdq
    xor eax, edx
    sub eax, edx
    mov ecx, eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    sub eax, 6
    cdq
    xor eax, edx
    sub eax, edx
    add eax, ecx
    cmp eax, 1
    jg .L_toi_casa_obj

    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jle .L_toi_casa_nomon
    push OFFSET FLAT:_g_ctx + CTX_player_state
    call _heal_player_team
    add esp, 4
    # Sync active mon to g_ctx.player
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    mov edi, OFFSET FLAT:_g_ctx + CTX_player
    mov ecx, 183
    cld
    rep movsd

    cmp DWORD PTR [_g_ctx + CTX_gym_leader_defeated], 0
    je .L_toi_casa_heal_norm
    mov eax, OFFSET FLAT:str_champ_m
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_FEMALE
    jne .L_toi_casa_cf
    mov eax, OFFSET FLAT:str_champ_f
.L_toi_casa_cf:
    push eax
    push OFFSET FLAT:str_casa_mae_champ
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 16
    jmp .L_toi_casa_mae_end
.L_toi_casa_heal_norm:
    push OFFSET FLAT:str_casa_mae_heal
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    jmp .L_toi_casa_mae_end
.L_toi_casa_nomon:
    mov eax, OFFSET FLAT:str_bianca
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_MALE
    jne .L_toi_casa_nm
    mov eax, OFFSET FLAT:str_bruno
.L_toi_casa_nm:
    push eax
    push OFFSET FLAT:str_casa_mae_nomon
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 16
.L_toi_casa_mae_end:
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 0], 3
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret

.L_toi_casa_obj:
    cmp edi, 4
    jne .L_toi_casa_o2
    cmp esi, 5
    jl .L_toi_casa_est
    cmp esi, 7
    jg .L_toi_casa_coz
    mov eax, OFFSET FLAT:str_casa_tv
    jmp .L_toi_show_str
.L_toi_casa_est:
    cmp esi, 3
    jl .L_toi_casa_o2
    mov eax, OFFSET FLAT:str_casa_estante
    jmp .L_toi_show_str
.L_toi_casa_coz:
    cmp esi, 11
    jl .L_toi_casa_o2
    cmp esi, 16
    jg .L_toi_casa_gel
    mov eax, OFFSET FLAT:str_casa_cozinha
    jmp .L_toi_show_str
.L_toi_casa_gel:
    cmp esi, 17
    jl .L_toi_casa_o2
    cmp esi, 18
    jg .L_toi_casa_o2
    mov eax, OFFSET FLAT:str_casa_geladeira
    jmp .L_toi_show_str
.L_toi_casa_o2:
    # Sofa/lamp
    cmp esi, 10
    jne .L_toi_casa_sofa
    cmp edi, 9
    je .L_toi_casa_sofa_yes
.L_toi_casa_sofa:
    cmp esi, 5
    jl .L_toi_casa_mesa
    cmp esi, 8
    jg .L_toi_casa_mesa
    cmp edi, 7
    je .L_toi_casa_sofa_yes
    cmp edi, 8
    jne .L_toi_casa_mesa
.L_toi_casa_sofa_yes:
    mov eax, OFFSET FLAT:str_casa_sofa
    jmp .L_toi_show_str
.L_toi_casa_mesa:
    cmp esi, 13
    jl .L_toi_ret
    cmp esi, 16
    jg .L_toi_ret
    cmp edi, 8
    jl .L_toi_ret
    cmp edi, 10
    jg .L_toi_ret
    mov eax, OFFSET FLAT:str_casa_mesa
    jmp .L_toi_show_str

# --- MAP_QUARTO ---
.L_toi_quarto:
    # Wardrobe (11..12, 4)
    cmp edi, 4
    jne .L_toi_q_bed
    cmp esi, 11
    je .L_toi_q_ward
    cmp esi, 12
    jne .L_toi_q_bed
.L_toi_q_ward:
    cmp DWORD PTR [_g_ctx + CTX_gym_leader_defeated], 0
    je .L_toi_q_wlock
    push SFX_DOOR
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_CAVERNA
    mov DWORD PTR [_g_ctx + CTX_player_tx], 11
    mov DWORD PTR [_g_ctx + CTX_player_ty], 28
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_UP
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 255
    jmp .L_toi_ret
.L_toi_q_wlock:
    mov eax, OFFSET FLAT:str_quarto_wardrobe_locked
    jmp .L_toi_show_str

.L_toi_q_bed:
    cmp esi, 16
    jl .L_toi_q_pc
    cmp esi, 18
    jg .L_toi_q_pc
    cmp edi, 4
    jl .L_toi_q_pc
    cmp edi, 7
    jg .L_toi_q_pc
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jle .L_toi_q_bed_nomon
    push OFFSET FLAT:_g_ctx + CTX_player_state
    call _heal_player_team
    add esp, 4
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    mov edi, OFFSET FLAT:_g_ctx + CTX_player
    mov ecx, 183
    cld
    rep movsd
    mov eax, OFFSET FLAT:str_quarto_cama_heal
    jmp .L_toi_show_str
.L_toi_q_bed_nomon:
    mov eax, OFFSET FLAT:str_quarto_cama_nomon
    jmp .L_toi_show_str

.L_toi_q_pc:
    cmp edi, 11
    jl .L_toi_q_gam
    cmp esi, 1
    jl .L_toi_q_gam
    cmp esi, 3
    jg .L_toi_q_aq
    mov eax, OFFSET FLAT:str_quarto_pc
    jmp .L_toi_show_str
.L_toi_q_aq:
    cmp esi, 6
    jg .L_toi_q_gam
    mov eax, OFFSET FLAT:str_quarto_aquario
    jmp .L_toi_show_str
.L_toi_q_gam:
    cmp esi, 7
    jl .L_toi_q_est
    cmp esi, 10
    jg .L_toi_q_est
    cmp edi, 4
    je .L_toi_q_gam_yes
    cmp edi, 7
    jne .L_toi_q_est
.L_toi_q_gam_yes:
    mov eax, OFFSET FLAT:str_quarto_gamer
    jmp .L_toi_show_str
.L_toi_q_est:
    cmp edi, 4
    jne .L_toi_q_bau
    cmp esi, 5
    je .L_toi_q_est_yes
    cmp esi, 6
    jne .L_toi_q_bau
.L_toi_q_est_yes:
    mov eax, OFFSET FLAT:str_quarto_estante
    jmp .L_toi_show_str
.L_toi_q_bau:
    cmp esi, 16
    jl .L_toi_ret
    cmp esi, 18
    jg .L_toi_ret
    cmp edi, 8
    je .L_toi_q_bau_yes
    cmp edi, 9
    jne .L_toi_ret
.L_toi_q_bau_yes:
    mov eax, OFFSET FLAT:str_quarto_bau
    jmp .L_toi_show_str

# --- MAP_CAVERNA ---
.L_toi_caverna:
    # in_cav_bounds in ebx
    xor ebx, ebx
    test esi, esi
    js .L_toi_cav_b0
    cmp esi, 24
    jge .L_toi_cav_b0
    test edi, edi
    js .L_toi_cav_b0
    cmp edi, 32
    jge .L_toi_cav_b0
    mov ebx, 1
.L_toi_cav_b0:
    cmp DWORD PTR [_g_ctx + CTX_giralolo_done], 0
    jne .L_toi_cav_w
    test ebx, ebx
    jz .L_toi_cav_g2
    imul eax, edi, 25
    add eax, esi
    cmp BYTE PTR [CAVERNA_GRID + eax], 'G'
    je .L_toi_cav_gira
.L_toi_cav_g2:
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    sub eax, 11
    cdq
    xor eax, edx
    sub eax, edx
    mov ecx, eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    sub eax, 5
    cdq
    xor eax, edx
    sub eax, edx
    add eax, ecx
    cmp eax, 1
    jle .L_toi_cav_gira
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    sub eax, 12
    cdq
    xor eax, edx
    sub eax, edx
    mov ecx, eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    sub eax, 5
    cdq
    xor eax, edx
    sub eax, edx
    add eax, ecx
    cmp eax, 1
    jg .L_toi_cav_w
.L_toi_cav_gira:
    push OFFSET FLAT:str_caverna_giralolo
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 7
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret

.L_toi_cav_w:
    test ebx, ebx
    jz .L_toi_ret
    imul eax, edi, 25
    add eax, esi
    cmp BYTE PTR [CAVERNA_GRID + eax], 'W'
    jne .L_toi_ret
    mov DWORD PTR [_g_ctx + CTX_current_map], MAP_QUARTO
    mov DWORD PTR [_g_ctx + CTX_player_tx], 11
    mov DWORD PTR [_g_ctx + CTX_player_ty], 5
    mov DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    call _sync_player_screen_pos
    mov DWORD PTR [_g_ctx + CTX_stair_exit_steps_left], 0
    mov DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha], 255
    jmp .L_toi_ret

# --- MAP_LABORATORIO ---
.L_toi_lab:
    # Check is_starter_table
    cmp edi, 5
    jne .L_toi_lab_st2
    cmp esi, 7
    jl .L_toi_lab_st2
    cmp esi, 12
    jle .L_toi_lab_table
.L_toi_lab_st2:
    cmp esi, 7
    jne .L_toi_lab_st3
    cmp DWORD PTR [_g_ctx + CTX_player_dir], DIR_RIGHT
    jne .L_toi_lab_st3
    cmp edi, 4
    je .L_toi_lab_table
    cmp edi, 5
    je .L_toi_lab_table
.L_toi_lab_st3:
    cmp esi, 12
    jne .L_toi_lab_prof
    cmp DWORD PTR [_g_ctx + CTX_player_dir], DIR_LEFT
    jne .L_toi_lab_prof
    cmp edi, 4
    je .L_toi_lab_table
    cmp edi, 5
    jne .L_toi_lab_prof

.L_toi_lab_table:
    # cap_idx = (ftx <= 8) ? 0 : (ftx <= 10 ? 1 : 2)
    xor ebx, ebx
    cmp esi, 8
    jle .L_toi_lt_idx
    mov ebx, 1
    cmp esi, 10
    jle .L_toi_lt_idx
    mov ebx, 2
.L_toi_lt_idx:
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne .L_toi_lt_hasmon
    cmp DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], 0
    jne .L_toi_lt_inspect
    push OFFSET FLAT:str_lab_talk_first
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 0], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret
.L_toi_lt_inspect:
    mov DWORD PTR [_g_ctx + CTX_starter_inspect_idx], ebx
    mov DWORD PTR [_g_ctx + CTX_starter_btn_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_app_mode], APP_MODE_STARTER_SELECT
    jmp .L_toi_ret
.L_toi_lt_hasmon:
    mov eax, OFFSET FLAT:str_lab_cap_other
    cmp ebx, DWORD PTR [_g_ctx + CTX_lab_chosen_starter]
    jne .L_toi_lt_fmt
    mov eax, OFFSET FLAT:str_lab_cap_empty
.L_toi_lt_fmt:
    push DWORD PTR [MON_NAMES + ebx * 4]
    push DWORD PTR [CAP_LABELS + ebx * 4]
    push eax
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 20
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret

.L_toi_lab_prof:
    cmp edi, 9
    jne .L_toi_lab_obj
    cmp esi, 9
    je .L_toi_lp_go
    cmp esi, 10
    jne .L_toi_lab_obj
.L_toi_lp_go:
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne .L_toi_lp_tip
    cmp DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], 0
    jne .L_toi_lp_choose
    call _start_lab_intro_chat
    jmp .L_toi_ret
.L_toi_lp_choose:
    mov eax, OFFSET FLAT:str_lab_prof_choose
    jmp .L_toi_lp_dlg
.L_toi_lp_tip:
    mov eax, OFFSET FLAT:str_lab_prof_tip
.L_toi_lp_dlg:
    push eax
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 0], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret

.L_toi_lab_obj:
    cmp edi, 4
    jne .L_toi_lo2
    cmp esi, 1
    jl .L_toi_lo2
    cmp esi, 4
    jg .L_toi_lo_term
    mov eax, OFFSET FLAT:str_lab_estante
    jmp .L_toi_show_str
.L_toi_lo_term:
    cmp esi, 14
    jl .L_toi_lo2
    cmp esi, 17
    jg .L_toi_lo_beb
    mov eax, OFFSET FLAT:str_lab_terminal
    jmp .L_toi_show_str
.L_toi_lo_beb:
    cmp esi, 18
    jne .L_toi_lo2
    mov eax, OFFSET FLAT:str_lab_bebedouro
    jmp .L_toi_show_str
.L_toi_lo2:
    cmp edi, 11
    jl .L_toi_lo3
    cmp esi, 2
    jg .L_toi_lo_vend
    mov eax, OFFSET FLAT:str_lab_tanque
    jmp .L_toi_show_str
.L_toi_lo_vend:
    cmp esi, 17
    jl .L_toi_lo3
    mov eax, OFFSET FLAT:str_lab_bebidas
    jmp .L_toi_show_str
.L_toi_lo3:
    # Clipboard at (5, 9..10)
    cmp esi, 5
    jne .L_toi_lo3b
    cmp edi, 9
    je .L_toi_lo_clip
    cmp edi, 10
    je .L_toi_lo_clip
.L_toi_lo3b:
    cmp DWORD PTR [_g_ctx + CTX_player_tx], 5
    jne .L_toi_lo4
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    cmp eax, 9
    je .L_toi_lo_clip
    cmp eax, 10
    jne .L_toi_lo4
.L_toi_lo_clip:
    mov eax, OFFSET FLAT:str_lab_prancheta
    jmp .L_toi_show_str
.L_toi_lo4:
    cmp edi, 7
    jl .L_toi_ret
    cmp edi, 9
    jg .L_toi_ret
    cmp esi, 1
    jl .L_toi_lo4b
    cmp esi, 4
    jle .L_toi_lo_banc
.L_toi_lo4b:
    cmp esi, 15
    jl .L_toi_ret
    cmp esi, 18
    jg .L_toi_ret
.L_toi_lo_banc:
    mov eax, OFFSET FLAT:str_lab_bancada
    jmp .L_toi_show_str

# --- MAP_CIDADE ---
.L_toi_cidade:
    cmp DWORD PTR [_g_ctx + CTX_player_ty], 9
    jne .L_toi_cid_fnt
    cmp edi, 8
    jne .L_toi_cid_fnt
    cmp DWORD PTR [_g_ctx + CTX_player_tx], 2
    jne .L_toi_cid_d2
    cmp esi, 2
    jne .L_toi_cid_fnt
    push 2
    push MAP_LOLOSTORE
    push 3
    call _start_vila_door_entry
    add esp, 12
    jmp .L_toi_ret
.L_toi_cid_d2:
    cmp DWORD PTR [_g_ctx + CTX_player_tx], 17
    jne .L_toi_cid_fnt
    cmp esi, 17
    jne .L_toi_cid_fnt
    push 17
    push MAP_LOLOCENTER
    push 4
    call _start_vila_door_entry
    add esp, 12
    jmp .L_toi_ret

.L_toi_cid_fnt:
    cmp esi, 9
    je .L_toi_cid_fy
    cmp esi, 10
    jne .L_toi_cid_gym
.L_toi_cid_fy:
    cmp edi, 8
    je .L_toi_cid_fyes
    cmp edi, 9
    jne .L_toi_cid_gym
.L_toi_cid_fyes:
    mov eax, OFFSET FLAT:str_cidade_fonte
    jmp .L_toi_show_str
.L_toi_cid_gym:
    cmp edi, 4
    jne .L_toi_ret
    cmp esi, 6
    jl .L_toi_ret
    cmp esi, 13
    jg .L_toi_ret
    cmp esi, 9
    je .L_toi_ret
    cmp esi, 10
    je .L_toi_ret
    mov eax, OFFSET FLAT:str_cidade_gym
    jmp .L_toi_show_str

# --- MAP_GINASIO ---
.L_toi_ginasio:
    # Disciple 1 at (6, 8)
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    sub eax, 6
    cdq
    xor eax, edx
    sub eax, edx
    mov ecx, eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    sub eax, 8
    cdq
    xor eax, edx
    sub eax, edx
    add eax, ecx
    cmp eax, 1
    jg .L_toi_gym_d2
    push OFFSET FLAT:str_gym_disc1
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 0], 5
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 3
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret

.L_toi_gym_d2:
    # Disciple 2 at (13, 10)
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    sub eax, 13
    cdq
    xor eax, edx
    sub eax, edx
    mov ecx, eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    sub eax, 10
    cdq
    xor eax, edx
    sub eax, edx
    add eax, ecx
    cmp eax, 1
    jg .L_toi_gym_lead
    push OFFSET FLAT:str_gym_disc2
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 0], 5
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 4
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret

.L_toi_gym_lead:
    cmp DWORD PTR [_g_ctx + CTX_player_ty], 6
    jg .L_toi_ret
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    cmp eax, 8
    jl .L_toi_ret
    cmp eax, 11
    jg .L_toi_ret
    push OFFSET FLAT:str_gym_leader
    push 256
    push OFFSET FLAT:_g_ctx + CTX_ovw_dialog
    call _snprintf
    add esp, 12
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_count], 1
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_queue_idx], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_speaker + 0], 4
    mov DWORD PTR [_g_ctx + CTX_ovw_dialog_on_complete], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_pending_battle], 5
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_DIALOG
    jmp .L_toi_ret

# --- MAP_LOLOCENTER ---
.L_toi_center:
    cmp edi, 5
    jne .L_toi_ctr_chk2
    cmp esi, 6
    jl .L_toi_ctr_chk2
    cmp esi, 13
    jle .L_toi_ctr_heal
.L_toi_ctr_chk2:
    cmp DWORD PTR [_g_ctx + CTX_player_ty], 6
    jne .L_toi_ctr_obj
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    cmp eax, 8
    jl .L_toi_ctr_obj
    cmp eax, 11
    jg .L_toi_ctr_obj
.L_toi_ctr_heal:
    push OFFSET FLAT:_g_ctx + CTX_player_state
    call _heal_player_team
    add esp, 4
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jle .L_toi_ctr_msg
    mov eax, DWORD PTR [_g_ctx + CTX_player_state + PS_ACTIVE_IDX]
    imul eax, eax, PKMN_SIZE
    lea esi, [_g_ctx + CTX_player_state + PS_TEAM + eax]
    mov edi, OFFSET FLAT:_g_ctx + CTX_player
    mov ecx, 183
    cld
    rep movsd
.L_toi_ctr_msg:
    mov eax, OFFSET FLAT:str_center_heal
    jmp .L_toi_show_str

.L_toi_ctr_obj:
    cmp esi, 2
    jl .L_toi_ctr_o2
    cmp esi, 5
    jg .L_toi_ctr_o2
    cmp edi, 7
    jl .L_toi_ctr_o2
    cmp edi, 10
    jg .L_toi_ctr_o2
    mov eax, OFFSET FLAT:str_center_sofa
    jmp .L_toi_show_str
.L_toi_ctr_o2:
    cmp esi, 15
    jl .L_toi_ctr_o3
    cmp esi, 18
    jg .L_toi_ctr_o3
    cmp edi, 4
    jl .L_toi_ctr_o3
    cmp edi, 6
    jg .L_toi_ctr_o3
    mov eax, OFFSET FLAT:str_center_term
    jmp .L_toi_show_str
.L_toi_ctr_o3:
    cmp esi, 17
    jl .L_toi_ret
    cmp esi, 18
    jg .L_toi_ret
    cmp edi, 7
    jl .L_toi_ret
    cmp edi, 9
    jg .L_toi_ret
    mov eax, OFFSET FLAT:str_center_suco
    jmp .L_toi_show_str

# --- MAP_LOLOSTORE ---
.L_toi_store:
    # Open shop menu on counter/shelves
    cmp edi, 6
    jne .L_toi_st_c2
    cmp esi, 1
    jl .L_toi_st_c2
    cmp esi, 5
    jle .L_toi_st_open
.L_toi_st_c2:
    cmp esi, 5
    jne .L_toi_st_c3
    cmp edi, 5
    je .L_toi_st_open
    cmp edi, 6
    je .L_toi_st_open
.L_toi_st_c3:
    cmp edi, 3
    jne .L_toi_st_c4
    cmp esi, 8
    jl .L_toi_st_c4
    cmp esi, 16
    jle .L_toi_st_open
.L_toi_st_c4:
    cmp edi, 6
    je .L_toi_st_sh
    cmp edi, 7
    je .L_toi_st_sh
    cmp edi, 9
    je .L_toi_st_sh
    cmp edi, 10
    jne .L_toi_st_obj
.L_toi_st_sh:
    cmp esi, 7
    jl .L_toi_st_obj
    cmp esi, 9
    jle .L_toi_st_open
    cmp esi, 12
    jl .L_toi_st_obj
    cmp esi, 16
    jg .L_toi_st_obj
.L_toi_st_open:
    mov DWORD PTR [_g_ctx + CTX_pokecenter_cursor], 0
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_POKECENTER
    jmp .L_toi_ret

.L_toi_st_obj:
    cmp esi, 1
    jl .L_toi_st_gel
    cmp esi, 4
    jg .L_toi_st_gel
    cmp edi, 11
    jl .L_toi_st_gel
    cmp edi, 13
    jg .L_toi_st_gel
    mov eax, OFFSET FLAT:str_store_estoque
    jmp .L_toi_show_str
.L_toi_st_gel:
    cmp edi, 3
    jne .L_toi_ret
    cmp esi, 16
    jl .L_toi_ret
    cmp esi, 18
    jg .L_toi_ret
    mov eax, OFFSET FLAT:str_store_geladeira
    jmp .L_toi_show_str

.L_toi_ret:
    pop edi
    pop esi
    pop ebx
    ret

# ==============================================================================
# Internal helper: _draw_subtle_wind_streak(HDC hdc, int x, int y, int w, int h, int max_alpha)
# ==============================================================================
_draw_subtle_wind_streak:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 68                     # [ebp-56]=bmi(44), [ebp-60]=pvBits, [ebp-64]=hdcMem, [ebp-68]=hbm, [ebp-72]=half_w, [ebp-76]=py, [ebp-80]=row_shift

    mov eax, DWORD PTR [ebp + 20]   # w
    test eax, eax
    jle .L_dsws_ret
    mov ecx, DWORD PTR [ebp + 24]   # h
    test ecx, ecx
    jle .L_dsws_ret

    mov edx, DWORD PTR [ebp + 12]   # x
    add eax, edx
    test eax, eax
    js .L_dsws_ret
    cmp edx, WINDOW_WIDTH
    jge .L_dsws_ret

    mov edx, DWORD PTR [ebp + 16]   # y
    add ecx, edx
    test ecx, ecx
    js .L_dsws_ret
    cmp edx, WINDOW_HEIGHT
    jge .L_dsws_ret

    # Zero bmi (44 bytes at [ebp-56])
    push 44
    push 0
    lea eax, [ebp - 56]
    push eax
    call _memset
    add esp, 12

    mov DWORD PTR [ebp - 56 + BMIH_biSize], BMIH_SIZE
    mov eax, DWORD PTR [ebp + 20]
    mov DWORD PTR [ebp - 56 + BMIH_biWidth], eax
    mov eax, DWORD PTR [ebp + 24]
    neg eax
    mov DWORD PTR [ebp - 56 + BMIH_biHeight], eax
    mov WORD PTR [ebp - 56 + BMIH_biPlanes], 1
    mov WORD PTR [ebp - 56 + BMIH_biBitCount], 32
    mov DWORD PTR [ebp - 56 + BMIH_biCompression], BI_RGB

    mov DWORD PTR [ebp - 60], 0
    push DWORD PTR [ebp + 8]        # hdc
    call _CreateCompatibleDC@4
    mov DWORD PTR [ebp - 64], eax   # hdcMem

    push 0
    push 0
    lea ecx, [ebp - 60]
    push ecx
    push DIB_RGB_COLORS
    lea ecx, [ebp - 56]
    push ecx
    push eax
    call _CreateDIBSection@24
    mov DWORD PTR [ebp - 68], eax   # hbm
    test eax, eax
    jz .L_dsws_deldc
    mov edi, DWORD PTR [ebp - 60]   # px = pvBits
    test edi, edi
    jz .L_dsws_delbmp

    # half_w = (float)w * 0.5f -> [ebp-72]
    fild DWORD PTR [ebp + 20]
    fmul DWORD PTR [flt_half]
    fstp DWORD PTR [ebp - 72]

    xor esi, esi                    # py = 0
.L_dsws_py_loop:
    cmp esi, DWORD PTR [ebp + 24]
    jge .L_dsws_blit
    mov eax, DWORD PTR [ebp + 24]
    dec eax
    sub eax, esi
    imul eax, eax, 3
    mov DWORD PTR [ebp - 80], eax   # row_shift

    xor ebx, ebx                    # ix = 0
.L_dsws_ix_loop:
    cmp ebx, DWORD PTR [ebp + 20]
    jge .L_dsws_py_next
    mov eax, ebx
    sub eax, DWORD PTR [ebp - 80]
    mov DWORD PTR [ebp - 76], eax
    fild DWORD PTR [ebp - 76]
    fsub DWORD PTR [ebp - 72]       # dist
    fabs
    fdiv DWORD PTR [ebp - 72]       # dist / half_w
    fsubr DWORD PTR [flt_one]       # norm = 1.0 - dist/half_w
    fcom DWORD PTR [flt_zero]
    fnstsw ax
    sahf
    jbe .L_dsws_px_zero
    fmul st(0), st(0)               # norm * norm
    fild DWORD PTR [ebp + 28]       # max_alpha
    fmulp st(1), st(0)
    call .L_f2i_trunc
    cmp eax, 255
    jle .L_dsws_aok
    mov eax, 255
.L_dsws_aok:
    mov ecx, eax                    # a
    # r = (220 * a) / 255
    imul eax, ecx, 220
    xor edx, edx
    push ecx
    mov ecx, 255
    div ecx
    mov edx, eax                    # r
    pop ecx
    push edx
    # b = (230 * a) / 255
    imul eax, ecx, 230
    xor edx, edx
    push ecx
    mov ecx, 255
    div ecx
    mov edx, eax                    # b
    pop ecx
    pop eax                         # r
    # pixel = (a << 24) | (r << 16) | (a << 8) | b
    shl eax, 16
    or eax, edx
    mov edx, ecx
    shl edx, 8
    or eax, edx
    shl ecx, 24
    or eax, ecx
    mov DWORD PTR [edi], eax
    jmp .L_dsws_ix_next

.L_dsws_px_zero:
    fstp st(0)
    mov DWORD PTR [edi], 0
.L_dsws_ix_next:
    add edi, 4
    inc ebx
    jmp .L_dsws_ix_loop

.L_dsws_py_next:
    inc esi
    jmp .L_dsws_py_loop

.L_dsws_blit:
    push DWORD PTR [ebp - 68]
    push DWORD PTR [ebp - 64]
    call _SelectObject@8
    mov esi, eax                    # old

    push 0x01FF0000                 # BLENDFUNCTION {AC_SRC_OVER, 0, 255, AC_SRC_ALPHA}
    push DWORD PTR [ebp + 24]       # h
    push DWORD PTR [ebp + 20]       # w
    push 0
    push 0
    push DWORD PTR [ebp - 64]       # hdcMem
    push DWORD PTR [ebp + 24]       # h
    push DWORD PTR [ebp + 20]       # w
    push DWORD PTR [ebp + 16]       # y
    push DWORD PTR [ebp + 12]       # x
    push DWORD PTR [ebp + 8]        # hdc
    call _AlphaBlend@44

    push esi
    push DWORD PTR [ebp - 64]
    call _SelectObject@8
.L_dsws_delbmp:
    push DWORD PTR [ebp - 68]
    call _DeleteObject@4
.L_dsws_deldc:
    push DWORD PTR [ebp - 64]
    call _DeleteDC@4
.L_dsws_ret:
    mov esp, ebp
    sub esp, 12
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# Internal helper: _draw_screen_fade_overlay(HDC hdc, int alpha)
# ==============================================================================
_draw_screen_fade_overlay:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    sub esp, 60                     # [ebp-52]=bmi(44), [ebp-56]=pBits, [ebp-60]=hdcMem, [ebp-64]=hbm

    mov ebx, DWORD PTR [ebp + 12]   # alpha
    test ebx, ebx
    jle .L_dsfo_ret
    cmp ebx, 255
    jle .L_dsfo_aok
    mov ebx, 255
.L_dsfo_aok:
    push 44
    push 0
    lea eax, [ebp - 52]
    push eax
    call _memset
    add esp, 12

    mov DWORD PTR [ebp - 52 + BMIH_biSize], BMIH_SIZE
    mov DWORD PTR [ebp - 52 + BMIH_biWidth], 1
    mov DWORD PTR [ebp - 52 + BMIH_biHeight], -1
    mov WORD PTR [ebp - 52 + BMIH_biPlanes], 1
    mov WORD PTR [ebp - 52 + BMIH_biBitCount], 32
    mov DWORD PTR [ebp - 52 + BMIH_biCompression], BI_RGB

    push DWORD PTR [ebp + 8]
    call _CreateCompatibleDC@4
    mov DWORD PTR [ebp - 60], eax

    mov DWORD PTR [ebp - 56], 0
    push 0
    push 0
    lea ecx, [ebp - 56]
    push ecx
    push DIB_RGB_COLORS
    lea ecx, [ebp - 52]
    push ecx
    push eax
    call _CreateDIBSection@24
    mov DWORD PTR [ebp - 64], eax
    test eax, eax
    jz .L_dsfo_deldc
    mov ecx, DWORD PTR [ebp - 56]
    test ecx, ecx
    jz .L_dsfo_delbmp
    mov DWORD PTR [ecx], 0

    push eax
    push DWORD PTR [ebp - 60]
    call _SelectObject@8
    mov esi, eax

    shl ebx, 16                     # BLENDFUNCTION {AC_SRC_OVER, 0, alpha, 0}
    push ebx
    push 1
    push 1
    push 0
    push 0
    push DWORD PTR [ebp - 60]
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push DWORD PTR [ebp + 8]
    call _AlphaBlend@44

    push esi
    push DWORD PTR [ebp - 60]
    call _SelectObject@8
.L_dsfo_delbmp:
    push DWORD PTR [ebp - 64]
    call _DeleteObject@4
.L_dsfo_deldc:
    push DWORD PTR [ebp - 60]
    call _DeleteDC@4
.L_dsfo_ret:
    mov esp, ebp
    sub esp, 8
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 17. void _draw_player_sprite(HDC hdc)
# ==============================================================================
.globl _draw_player_sprite
.def _draw_player_sprite; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _draw_player_sprite] Desenha o sprite direcional animado do jogador (parado, andando ou correndo)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_draw_player_sprite:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 32                     # [ebp-16]=render_alpha, [ebp-20]=px, [ebp-24]=base_py, [ebp-28]=hPlayer, [ebp-32]=sp_w, [ebp-36]=sp_h, [ebp-40]=draw_w

    mov eax, 255
    cmp DWORD PTR [_g_ctx + CTX_vila_door_anim_active], 0
    jle .L_dps_ra
    mov eax, DWORD PTR [_g_ctx + CTX_player_render_alpha]
.L_dps_ra:
    test eax, eax
    jle .L_dps_ret
    mov DWORD PTR [ebp - 16], eax   # render_alpha

    fld DWORD PTR [_g_ctx + CTX_player_screen_x]
    fsub DWORD PTR [_g_ctx + CTX_cam_x]
    call .L_f2i_trunc
    mov DWORD PTR [ebp - 20], eax   # px

    fld DWORD PTR [_g_ctx + CTX_player_screen_y]
    fsub DWORD PTR [_g_ctx + CTX_cam_y]
    call .L_f2i_trunc
    mov DWORD PTR [ebp - 24], eax   # base_py

    xor ebx, ebx                    # g = 0
    cmp DWORD PTR [_g_ctx + CTX_player_gender], GENDER_FEMALE
    jne .L_dps_gok
    mov ebx, 1
.L_dps_gok:
    mov esi, DWORD PTR [_g_ctx + CTX_player_dir]
    cmp esi, 3
    jbe .L_dps_dok
    xor esi, esi
.L_dps_dok:
    mov edi, DWORD PTR [_g_ctx + CTX_player_walk_frame]
    cmp edi, PLAYER_WALK_FRAMES
    jb .L_dps_fok
    xor edi, edi
.L_dps_fok:
    # idx_gd = g*4 + d; idx_gdf = (g*4 + d)*8 + f
    shl ebx, 2
    add ebx, esi                    # g*4 + d
    mov ecx, ebx
    shl ecx, 3
    add ecx, edi                    # (g*4 + d)*8 + f

    mov DWORD PTR [ebp - 28], 0
    mov DWORD PTR [ebp - 32], 0
    mov DWORD PTR [ebp - 36], 0

    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    je .L_dps_idle

    cmp DWORD PTR [_g_ctx + CTX_is_running], 0
    je .L_dps_walk_sp
    mov eax, DWORD PTR [_g_ctx + CTX_player_run_sprites + ecx * 4]
    mov DWORD PTR [ebp - 28], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_run_w + ecx * 4]
    mov DWORD PTR [ebp - 32], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_run_h + ecx * 4]
    mov DWORD PTR [ebp - 36], eax
    cmp DWORD PTR [ebp - 28], 0
    jne .L_dps_draw
.L_dps_walk_sp:
    mov eax, DWORD PTR [_g_ctx + CTX_player_walk_sprites + ecx * 4]
    mov DWORD PTR [ebp - 28], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_walk_w + ecx * 4]
    mov DWORD PTR [ebp - 32], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_walk_h + ecx * 4]
    mov DWORD PTR [ebp - 36], eax
    jmp .L_dps_draw

.L_dps_idle:
    mov eax, DWORD PTR [_g_ctx + CTX_player_idle_sprites + ebx * 4]
    mov DWORD PTR [ebp - 28], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_idle_w + ebx * 4]
    mov DWORD PTR [ebp - 32], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_idle_h + ebx * 4]
    mov DWORD PTR [ebp - 36], eax
    cmp DWORD PTR [ebp - 28], 0
    jne .L_dps_draw
    shl ebx, 3
    mov eax, DWORD PTR [_g_ctx + CTX_player_walk_sprites + ebx * 4]
    mov DWORD PTR [ebp - 28], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_walk_w + ebx * 4]
    mov DWORD PTR [ebp - 32], eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_walk_h + ebx * 4]
    mov DWORD PTR [ebp - 36], eax

.L_dps_draw:
    cmp DWORD PTR [ebp - 28], 0
    je .L_dps_ret

    # draw_w = (sp_h > 0) ? (int)(68.0f * (sp_w / sp_h) + 0.5f) : 40
    mov eax, 40
    cmp DWORD PTR [ebp - 36], 0
    jle .L_dps_dw_ok
    fild DWORD PTR [ebp - 32]
    fidiv DWORD PTR [ebp - 36]
    fmul DWORD PTR [flt_68]
    fadd DWORD PTR [flt_half]
    call .L_f2i_trunc
.L_dps_dw_ok:
    mov DWORD PTR [ebp - 40], eax   # draw_w

    # draw_x = px + (40 - draw_w) / 2
    mov ecx, TILE_SIZE
    sub ecx, eax
    mov eax, ecx
    cdq
    sub eax, edx
    sar eax, 1
    add eax, DWORD PTR [ebp - 20]
    mov esi, eax                    # draw_x

    # draw_y = base_py + 55 - 68 = base_py - 13
    mov edi, DWORD PTR [ebp - 24]
    sub edi, 13
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    jne .L_dps_dy_clamp
    cmp DWORD PTR [_g_ctx + CTX_player_dir], DIR_DOWN
    jne .L_dps_dy_clamp
    inc edi
.L_dps_dy_clamp:
    test edi, edi
    jns .L_dps_dy_ok
    xor edi, edi
.L_dps_dy_ok:
    mov ebx, DWORD PTR [ebp - 16]   # render_alpha
    cmp ebx, 255
    jge .L_dps_opaque

    # shadow_a = (110 * render_alpha) / 255
    imul eax, ebx, 110
    xor edx, edx
    mov ecx, 255
    div ecx
    cmp eax, 4
    jle .L_dps_op_bmp
    push eax
    push 6
    push 18
    mov eax, DWORD PTR [ebp - 24]
    add eax, 54
    push eax
    mov eax, DWORD PTR [ebp - 20]
    add eax, 20
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_contact_shadow
    add esp, 24
.L_dps_op_bmp:
    push ebx
    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 32]
    push DWORD PTR [ebp - 28]
    push 68
    push DWORD PTR [ebp - 40]
    push edi
    push esi
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap_with_opacity
    add esp, 36
    jmp .L_dps_ret

.L_dps_opaque:
    push 110
    push 6
    push 18
    mov eax, DWORD PTR [ebp - 24]
    add eax, 54
    push eax
    mov eax, DWORD PTR [ebp - 20]
    add eax, 20
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_contact_shadow
    add esp, 24

    push DWORD PTR [ebp - 36]
    push DWORD PTR [ebp - 32]
    push DWORD PTR [ebp - 28]
    push 68
    push DWORD PTR [ebp - 40]
    push edi
    push esi
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_dps_ret:
    mov esp, ebp
    sub esp, 12
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ==============================================================================
# 18. void _render_overworld_scene(HDC hdc)
# ==============================================================================
.globl _render_overworld_scene
.def _render_overworld_scene; .scl 2; .type 32; .endef
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _render_overworld_scene] Renderiza o cenario completo do Overworld (fundo do mapa, NPCs, Giralolo, jogador, banner e overlays)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_render_overworld_scene:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 96
    # Local stack slots:
    # [ebp-16] = cam_ix
    # [ebp-20] = cam_iy
    # [ebp-24] = player_base_world_y
    # [ebp-28] = scratch1 (water_f / grass_f / prof_w / etc.)
    # [ebp-32] = scratch2 (step_prog float / prof_dx / etc.)
    # [ebp-36] = scratch3 (prof_dy / hover / ff / etc.)
    # [ebp-40] = scratch4 (in_start_grass / lw / etc.)
    # [ebp-44] = scratch5 (in_target_grass / lh / etc.)
    # [ebp-48] = scratch6 (dw1 / etc.)
    # [ebp-52] = scratch7 (dh1 / etc.)
    # [ebp-56] = scratch8 (dw2 / etc.)
    # [ebp-60] = scratch9 (dh2 / etc.)
    # [ebp-84..-61] = POINT tri[3] (24 bytes)

    # 0. Clear background RGB(15, 20, 30) = 0x001E140F
    push 0x001E140F
    push WINDOW_HEIGHT
    push WINDOW_WIDTH
    push 0
    push 0
    push DWORD PTR [ebp + 8]
    call _draw_fill_rect
    add esp, 24

    # Precompute cam_ix, cam_iy, player_base_world_y
    fld DWORD PTR [_g_ctx + CTX_cam_x]
    call .L_f2i_trunc
    mov DWORD PTR [ebp - 16], eax   # cam_ix

    fld DWORD PTR [_g_ctx + CTX_cam_y]
    call .L_f2i_trunc
    mov DWORD PTR [ebp - 20], eax   # cam_iy

    fld DWORD PTR [_g_ctx + CTX_player_screen_y]
    call .L_f2i_trunc
    add eax, 54
    mov DWORD PTR [ebp - 24], eax   # player_base_world_y

    # 1. Draw current map bitmap
    mov ebx, DWORD PTR [_g_ctx + CTX_current_map]
    mov esi, DWORD PTR [_g_ctx + CTX_map_bitmaps + ebx * 4]
    test esi, esi
    jz .L_ros_layers

    push ebx
    call _get_map_cols
    add esp, 4
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [ebp - 28], eax   # world_w

    push ebx
    call _get_map_rows
    add esp, 4
    imul eax, eax, TILE_SIZE
    mov DWORD PTR [ebp - 32], eax   # world_h

    push DWORD PTR [ebp + 8]
    call _CreateCompatibleDC@4
    mov edi, eax                    # hdcMemMap

    push esi
    push edi
    call _SelectObject@8
    mov DWORD PTR [ebp - 36], eax   # oldBmp

    push COLORONCOLOR
    push DWORD PTR [ebp + 8]
    call _SetStretchBltMode@8

    push SRCCOPY
    push DWORD PTR [_g_ctx + CTX_map_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_map_w + ebx * 4]
    push 0
    push 0
    push edi
    push DWORD PTR [ebp - 32]
    push DWORD PTR [ebp - 28]
    mov eax, DWORD PTR [ebp - 20]
    neg eax
    push eax
    mov eax, DWORD PTR [ebp - 16]
    neg eax
    push eax
    push DWORD PTR [ebp + 8]
    call _StretchBlt@44

    # if (cam_y < 0.0f) stretch top 2px edge
    fld DWORD PTR [_g_ctx + CTX_cam_y]
    fcomp DWORD PTR [flt_zero]
    fnstsw ax
    sahf
    jae .L_ros_map_done
    mov eax, DWORD PTR [ebp - 20]
    neg eax                         # top_gap = -cam_iy
    push SRCCOPY
    push 2
    push DWORD PTR [_g_ctx + CTX_map_w + ebx * 4]
    push 0
    push 0
    push edi
    push eax
    push DWORD PTR [ebp - 28]
    push 0
    mov ecx, DWORD PTR [ebp - 16]
    neg ecx
    push ecx
    push DWORD PTR [ebp + 8]
    call _StretchBlt@44

.L_ros_map_done:
    push DWORD PTR [ebp - 36]
    push edi
    call _SelectObject@8
    push edi
    call _DeleteDC@4

    # 2. Per-map world layers + Y-sorting + player
.L_ros_layers:
    mov ebx, DWORD PTR [_g_ctx + CTX_current_map]
    cmp ebx, MAP_BOSQUE
    je .L_ros_bosque
    cmp ebx, MAP_VILA
    je .L_ros_vila
    cmp ebx, MAP_LABORATORIO
    je .L_ros_lab
    cmp ebx, MAP_CASA
    je .L_ros_casa
    cmp ebx, MAP_QUARTO
    je .L_ros_quarto
    cmp ebx, MAP_CAVERNA
    je .L_ros_caverna
    cmp ebx, MAP_CIDADE
    je .L_ros_cidade
    cmp ebx, MAP_GINASIO
    je .L_ros_ginasio

    # Default maps: just draw player
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4
    jmp .L_ros_menu_btn

# ==============================================================================
# MAP_BOSQUE Layers
# ==============================================================================
.L_ros_bosque:
    # water_f = (frame_count / 15) % 4
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 15
    div ecx
    and eax, 3
    mov ebx, eax

    mov esi, DWORD PTR [_g_ctx + CTX_bosque_water_lake1_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_b_l2
    push DWORD PTR [_g_ctx + CTX_bosque_water_lake1_h]
    push DWORD PTR [_g_ctx + CTX_bosque_water_lake1_w]
    push esi
    push 480
    push 320
    mov eax, 80
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 80
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_l2:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_water_lake2_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_b_gp
    push DWORD PTR [_g_ctx + CTX_bosque_water_lake2_h]
    push DWORD PTR [_g_ctx + CTX_bosque_water_lake2_w]
    push esi
    push 280
    push 360
    mov eax, 960
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 80
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_b_gp:
    # grass_f = (frame_count / 12) % 4 -> [ebp-28]
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 12
    div ecx
    and eax, 3
    mov DWORD PTR [ebp - 28], eax

    xor edi, edi                    # p = 0..3
.L_ros_b_gp_loop:
    cmp edi, 4
    jge .L_ros_b_stepped
    mov eax, edi
    shl eax, 2
    add eax, DWORD PTR [ebp - 28]
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_grass_patch_hbm + eax * 4]
    test esi, esi
    jz .L_ros_b_gp_next
    push DWORD PTR [_g_ctx + CTX_bosque_grass_patch_h + edi * 4]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_patch_w + edi * 4]
    push esi
    push DWORD PTR [_g_ctx + CTX_bosque_grass_patch_h + edi * 4]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_patch_w + edi * 4]
    mov eax, DWORD PTR [BOSQUE_PATCH_COORDS + edi * 8 + 4]
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [BOSQUE_PATCH_COORDS + edi * 8 + 0]
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_gp_next:
    inc edi
    jmp .L_ros_b_gp_loop

.L_ros_b_stepped:
    mov ebx, DWORD PTR [ebp - 28]   # grass_f
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_grass_stepped_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_b_props
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    je .L_ros_b_st_idle

    # step_prog = (max_step_frames > 0) ? move_step_frame / max_step_frames : 0
    mov eax, DWORD PTR [flt_zero]
    mov DWORD PTR [ebp - 32], eax
    cmp DWORD PTR [_g_ctx + CTX_max_step_frames], 0
    jle .L_ros_b_st_m1
    fild DWORD PTR [_g_ctx + CTX_move_step_frame]
    fidiv DWORD PTR [_g_ctx + CTX_max_step_frames]
    fstp DWORD PTR [ebp - 32]
.L_ros_b_st_m1:
    fld DWORD PTR [ebp - 32]
    fcomp DWORD PTR [flt_0_75]
    fnstsw ax
    sahf
    jae .L_ros_b_st_m2
    push DWORD PTR [_g_ctx + CTX_player_start_ty]
    push DWORD PTR [_g_ctx + CTX_player_start_tx]
    push MAP_BOSQUE
    call _is_tall_grass_tile
    add esp, 12
    test eax, eax
    jz .L_ros_b_st_m2
    push DWORD PTR [_g_ctx + CTX_bosque_grass_stepped_h]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_stepped_w]
    push esi
    push 40
    push 40
    mov eax, DWORD PTR [_g_ctx + CTX_player_start_ty]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_start_tx]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_st_m2:
    fld DWORD PTR [ebp - 32]
    fcomp DWORD PTR [flt_0_25]
    fnstsw ax
    sahf
    jb .L_ros_b_props
    push DWORD PTR [_g_ctx + CTX_player_target_ty]
    push DWORD PTR [_g_ctx + CTX_player_target_tx]
    push MAP_BOSQUE
    call _is_tall_grass_tile
    add esp, 12
    test eax, eax
    jz .L_ros_b_props
    push DWORD PTR [_g_ctx + CTX_bosque_grass_stepped_h]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_stepped_w]
    push esi
    push 40
    push 40
    mov eax, DWORD PTR [_g_ctx + CTX_player_target_ty]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_target_tx]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    jmp .L_ros_b_props

.L_ros_b_st_idle:
    push DWORD PTR [_g_ctx + CTX_player_ty]
    push DWORD PTR [_g_ctx + CTX_player_tx]
    push MAP_BOSQUE
    call _is_tall_grass_tile
    add esp, 12
    test eax, eax
    jz .L_ros_b_props
    push DWORD PTR [_g_ctx + CTX_bosque_grass_stepped_h]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_stepped_w]
    push esi
    push 40
    push 40
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_b_props:
    # Pier
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_pier_hbm]
    test esi, esi
    jz .L_ros_b_wrock
    push DWORD PTR [_g_ctx + CTX_bosque_pier_h]
    push DWORD PTR [_g_ctx + CTX_bosque_pier_w]
    push esi
    push 96
    push 80
    mov eax, 246
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 76
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_wrock:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_water_rock_hbm]
    test esi, esi
    jz .L_ros_b_wrock_fb
    push DWORD PTR [_g_ctx + CTX_bosque_water_rock_h]
    push DWORD PTR [_g_ctx + CTX_bosque_water_rock_w]
    push esi
    push 48
    push 48
    mov eax, 1112
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 124
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    jmp .L_ros_b_rock
.L_ros_b_wrock_fb:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_rock_hbm]
    test esi, esi
    jz .L_ros_b_rock
    push DWORD PTR [_g_ctx + CTX_bosque_rock_h]
    push DWORD PTR [_g_ctx + CTX_bosque_rock_w]
    push esi
    push 48
    push 48
    mov eax, 1112
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 124
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_rock:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_rock_hbm]
    test esi, esi
    jz .L_ros_b_log
    push DWORD PTR [_g_ctx + CTX_bosque_rock_h]
    push DWORD PTR [_g_ctx + CTX_bosque_rock_w]
    push esi
    push 48
    push 48
    mov eax, 776
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 806
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_log:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_log_hbm]
    test esi, esi
    jz .L_ros_b_fence
    push DWORD PTR [_g_ctx + CTX_bosque_log_h]
    push DWORD PTR [_g_ctx + CTX_bosque_log_w]
    push esi
    push 42
    push 80
    mov eax, 514
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 796
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_fence:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_fence_hbm]
    test esi, esi
    jz .L_ros_b_border
    push DWORD PTR [_g_ctx + CTX_bosque_fence_h]
    push DWORD PTR [_g_ctx + CTX_bosque_fence_w]
    push esi
    push 40
    push 80
    mov eax, 1200
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 432
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    push DWORD PTR [_g_ctx + CTX_bosque_fence_h]
    push DWORD PTR [_g_ctx + CTX_bosque_fence_w]
    push esi
    push 40
    push 80
    mov eax, 1200
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 564
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_border:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_border_trees_hbm]
    test esi, esi
    jz .L_ros_b_trees1
    push DWORD PTR [_g_ctx + CTX_bosque_border_trees_h]
    push DWORD PTR [_g_ctx + CTX_bosque_border_trees_w]
    push esi
    push 1280
    push 960
    mov eax, DWORD PTR [ebp - 20]
    neg eax
    push eax
    mov eax, DWORD PTR [ebp - 16]
    neg eax
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_b_trees1:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_tree_hbm]
    test esi, esi
    jz .L_ros_b_player
    xor edi, edi
.L_ros_b_t1_loop:
    cmp edi, BOSQUE_INTERIOR_TREES_COUNT
    jge .L_ros_b_player
    mov eax, DWORD PTR [BOSQUE_INTERIOR_TREES + edi * 8 + 4]
    lea ecx, [eax + 110]
    cmp ecx, DWORD PTR [ebp - 24]
    jg .L_ros_b_t1_next
    push DWORD PTR [_g_ctx + CTX_bosque_tree_h]
    push DWORD PTR [_g_ctx + CTX_bosque_tree_w]
    push esi
    push 120
    push 80
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [BOSQUE_INTERIOR_TREES + edi * 8 + 0]
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_t1_next:
    inc edi
    jmp .L_ros_b_t1_loop

.L_ros_b_player:
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4

    # Grass foreground immersion + rustle
    mov ebx, DWORD PTR [ebp - 28]   # grass_f
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_grass_fg_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_b_trees2
    cmp DWORD PTR [_g_ctx + CTX_player_moving], 0
    je .L_ros_b_fg_idle

    mov eax, DWORD PTR [flt_zero]
    mov DWORD PTR [ebp - 32], eax
    cmp DWORD PTR [_g_ctx + CTX_max_step_frames], 0
    jle .L_ros_b_fg_chk
    fild DWORD PTR [_g_ctx + CTX_move_step_frame]
    fidiv DWORD PTR [_g_ctx + CTX_max_step_frames]
    fstp DWORD PTR [ebp - 32]
.L_ros_b_fg_chk:
    push DWORD PTR [_g_ctx + CTX_player_start_ty]
    push DWORD PTR [_g_ctx + CTX_player_start_tx]
    push MAP_BOSQUE
    call _is_tall_grass_tile
    add esp, 12
    mov DWORD PTR [ebp - 40], eax   # in_start_grass

    push DWORD PTR [_g_ctx + CTX_player_target_ty]
    push DWORD PTR [_g_ctx + CTX_player_target_tx]
    push MAP_BOSQUE
    call _is_tall_grass_tile
    add esp, 12
    mov DWORD PTR [ebp - 44], eax   # in_target_grass

    # draw_start_fg
    cmp DWORD PTR [ebp - 40], 0
    je .L_ros_b_fg_tgt
    mov eax, DWORD PTR [_g_ctx + CTX_player_dir]
    fld DWORD PTR [ebp - 32]
    cmp eax, DIR_DOWN
    jne .L_ros_b_fgs_up
    fcomp DWORD PTR [flt_0_45]
    jmp .L_ros_b_fgs_cmp
.L_ros_b_fgs_up:
    cmp eax, DIR_UP
    jne .L_ros_b_fgs_lr
    fcomp DWORD PTR [flt_0_75]
    jmp .L_ros_b_fgs_cmp
.L_ros_b_fgs_lr:
    fcomp DWORD PTR [flt_0_85]
.L_ros_b_fgs_cmp:
    fnstsw ax
    sahf
    jae .L_ros_b_fg_tgt
    push DWORD PTR [_g_ctx + CTX_bosque_grass_fg_h]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_fg_w]
    push esi
    push 40
    push 40
    mov eax, DWORD PTR [_g_ctx + CTX_player_start_ty]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_start_tx]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_b_fg_tgt:
    cmp DWORD PTR [ebp - 44], 0
    je .L_ros_b_rustle
    mov eax, DWORD PTR [_g_ctx + CTX_player_dir]
    fld DWORD PTR [ebp - 32]
    cmp eax, DIR_UP
    jne .L_ros_b_fgt_15
    fcomp DWORD PTR [flt_0_35]
    jmp .L_ros_b_fgt_cmp
.L_ros_b_fgt_15:
    fcomp DWORD PTR [flt_0_15]
.L_ros_b_fgt_cmp:
    fnstsw ax
    sahf
    jb .L_ros_b_rustle
    push DWORD PTR [_g_ctx + CTX_bosque_grass_fg_h]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_fg_w]
    push esi
    push 40
    push 40
    mov eax, DWORD PTR [_g_ctx + CTX_player_target_ty]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_target_tx]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_b_rustle:
    mov eax, DWORD PTR [ebp - 40]
    or eax, DWORD PTR [ebp - 44]
    jz .L_ros_b_trees2
    fld DWORD PTR [ebp - 32]
    fmul DWORD PTR [flt_4]
    call .L_f2i_trunc
    test eax, eax
    jns .L_ros_b_rf1
    xor eax, eax
.L_ros_b_rf1:
    cmp eax, 3
    jle .L_ros_b_rf2
    mov eax, 3
.L_ros_b_rf2:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_grass_rustle_hbm + eax * 4]
    test esi, esi
    jz .L_ros_b_trees2
    fld DWORD PTR [_g_ctx + CTX_player_screen_x]
    fsub DWORD PTR [_g_ctx + CTX_cam_x]
    call .L_f2i_trunc
    sub eax, 4
    mov ebx, eax
    fld DWORD PTR [_g_ctx + CTX_player_screen_y]
    fsub DWORD PTR [_g_ctx + CTX_cam_y]
    call .L_f2i_trunc
    add eax, 18
    push DWORD PTR [_g_ctx + CTX_bosque_grass_rustle_h]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_rustle_w]
    push esi
    push 48
    push 48
    push eax
    push ebx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    jmp .L_ros_b_trees2

.L_ros_b_fg_idle:
    push DWORD PTR [_g_ctx + CTX_player_ty]
    push DWORD PTR [_g_ctx + CTX_player_tx]
    push MAP_BOSQUE
    call _is_tall_grass_tile
    add esp, 12
    test eax, eax
    jz .L_ros_b_trees2
    push DWORD PTR [_g_ctx + CTX_bosque_grass_fg_h]
    push DWORD PTR [_g_ctx + CTX_bosque_grass_fg_w]
    push esi
    push 40
    push 40
    mov eax, DWORD PTR [_g_ctx + CTX_player_ty]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [_g_ctx + CTX_player_tx]
    imul eax, eax, TILE_SIZE
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_b_trees2:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_tree_hbm]
    test esi, esi
    jz .L_ros_b_wind
    xor edi, edi
.L_ros_b_t2_loop:
    cmp edi, BOSQUE_INTERIOR_TREES_COUNT
    jge .L_ros_b_wind
    mov eax, DWORD PTR [BOSQUE_INTERIOR_TREES + edi * 8 + 4]
    lea ecx, [eax + 110]
    cmp ecx, DWORD PTR [ebp - 24]
    jle .L_ros_b_t2_next
    push DWORD PTR [_g_ctx + CTX_bosque_tree_h]
    push DWORD PTR [_g_ctx + CTX_bosque_tree_w]
    push esi
    push 120
    push 80
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [BOSQUE_INTERIOR_TREES + edi * 8 + 0]
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_t2_next:
    inc edi
    jmp .L_ros_b_t2_loop

.L_ros_b_wind:
    # 5 wind streaks
    xor edi, edi                    # w = 0..4
.L_ros_b_w_loop:
    cmp edi, 5
    jge .L_ros_b_leaves
    mov ecx, edi
    and ecx, 1
    add ecx, 3                      # speed
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    imul eax, ecx
    imul ecx, edi, 215
    add eax, ecx
    cdq
    mov ecx, 980
    idiv ecx
    sub edx, 120
    mov ebx, edx                    # wx

    fild DWORD PTR [ebp - 20]
    fmul DWORD PTR [flt_0_25]
    call .L_f2i_trunc
    mov esi, eax
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    cdq
    mov ecx, 3
    idiv ecx
    add esi, eax
    imul ecx, edi, 118
    add esi, ecx
    mov eax, esi
    cdq
    mov ecx, 560
    idiv ecx
    add edx, 16
    mov esi, edx                    # wy

    mov eax, edi
    xor edx, edx
    mov ecx, 3
    div ecx
    imul edx, edx, 18
    add edx, 72                     # ww

    push 30
    push 3
    push edx
    push esi
    push ebx
    push DWORD PTR [ebp + 8]
    call _draw_subtle_wind_streak
    add esp, 24
    inc edi
    jmp .L_ros_b_w_loop

.L_ros_b_leaves:
    xor edi, edi                    # lf = 0..5
.L_ros_b_lf_loop:
    cmp edi, 6
    jge .L_ros_menu_btn
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 10
    div ecx
    add eax, edi
    and eax, 3
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_wind_leaf_hbm + eax * 4]
    test esi, esi
    jz .L_ros_b_lf_next

    mov ecx, edi
    and ecx, 1
    add ecx, 2
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    imul eax, ecx
    imul ecx, edi, 165
    add eax, ecx
    cdq
    mov ecx, 920
    idiv ecx
    sub edx, 60
    mov ebx, edx                    # lx

    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    shr eax, 3
    imul ecx, edi, 3
    add eax, ecx
    and eax, 7
    sub eax, 4
    mov DWORD PTR [ebp - 36], eax   # wave_y

    fild DWORD PTR [ebp - 20]
    fmul DWORD PTR [flt_0_35]
    call .L_f2i_trunc
    neg eax
    add eax, 1200
    mov ecx, DWORD PTR [_g_ctx + CTX_frame_count]
    shr ecx, 1
    add eax, ecx
    imul ecx, edi, 96
    add eax, ecx
    cdq
    mov ecx, 580
    idiv ecx
    add edx, DWORD PTR [ebp - 36]   # ly

    push DWORD PTR [_g_ctx + CTX_bosque_wind_leaf_h]
    push DWORD PTR [_g_ctx + CTX_bosque_wind_leaf_w]
    push esi
    push 16
    push 16
    push edx
    push ebx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_b_lf_next:
    inc edi
    jmp .L_ros_b_lf_loop

# ==============================================================================
# MAP_VILA Layers
# ==============================================================================
.L_ros_vila:
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 15
    div ecx
    and eax, 3
    mov esi, DWORD PTR [_g_ctx + CTX_vila_water_lake_hbm + eax * 4]
    test esi, esi
    jz .L_ros_v_pier
    push DWORD PTR [_g_ctx + CTX_vila_water_lake_h + eax * 4]
    push DWORD PTR [_g_ctx + CTX_vila_water_lake_w + eax * 4]
    push esi
    push 380
    push 840
    mov eax, 500
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 260
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_v_pier:
    mov esi, DWORD PTR [_g_ctx + CTX_vila_pier_hbm]
    test esi, esi
    jz .L_ros_v_house
    push DWORD PTR [_g_ctx + CTX_vila_pier_h]
    push DWORD PTR [_g_ctx + CTX_vila_pier_w]
    push esi
    push 298
    push 166
    mov eax, 450
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 567
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_v_house:
    mov esi, DWORD PTR [_g_ctx + CTX_vila_house_hbm]
    test esi, esi
    jz .L_ros_v_lab
    push DWORD PTR [_g_ctx + CTX_vila_house_h]
    push DWORD PTR [_g_ctx + CTX_vila_house_w]
    push esi
    push 200
    push 282
    mov eax, 160
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 198
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_v_lab:
    mov esi, DWORD PTR [_g_ctx + CTX_vila_lab_hbm]
    test esi, esi
    jz .L_ros_v_door
    push DWORD PTR [_g_ctx + CTX_vila_lab_h]
    push DWORD PTR [_g_ctx + CTX_vila_lab_w]
    push esi
    push 219
    push 412
    mov eax, 142
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 784
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_v_door:
    mov eax, DWORD PTR [_g_ctx + CTX_vila_door_anim_active]
    mov ebx, DWORD PTR [_g_ctx + CTX_vila_door_frame]
    cmp ebx, VILA_DOOR_FRAMES
    jae .L_ros_v_fences
    cmp eax, 1
    jne .L_ros_v_door2
    mov esi, DWORD PTR [_g_ctx + CTX_vila_house_door_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_v_fences
    push DWORD PTR [_g_ctx + CTX_vila_house_door_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_vila_house_door_w + ebx * 4]
    push esi
    push 65
    push 40
    mov eax, 293
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 316
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    jmp .L_ros_v_fences
.L_ros_v_door2:
    cmp eax, 2
    jne .L_ros_v_fences
    mov esi, DWORD PTR [_g_ctx + CTX_vila_lab_door_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_v_fences
    push DWORD PTR [_g_ctx + CTX_vila_lab_door_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_vila_lab_door_w + ebx * 4]
    push esi
    push 71
    push 80
    mov eax, 289
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 961
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_v_fences:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_fence_hbm]
    test esi, esi
    jz .L_ros_v_border
    # 8 fences at y=360: x = 200, 240, 360, 400, 840, 880, 1040, 1080
    mov edi, 360
    sub edi, DWORD PTR [ebp - 20]
    mov ebx, 200
    call .L_ros_v_draw_fence
    mov ebx, 240
    call .L_ros_v_draw_fence
    mov ebx, 360
    call .L_ros_v_draw_fence
    mov ebx, 400
    call .L_ros_v_draw_fence
    mov ebx, 840
    call .L_ros_v_draw_fence
    mov ebx, 880
    call .L_ros_v_draw_fence
    mov ebx, 1040
    call .L_ros_v_draw_fence
    mov ebx, 1080
    call .L_ros_v_draw_fence
    jmp .L_ros_v_border

.L_ros_v_draw_fence:
    push DWORD PTR [_g_ctx + CTX_bosque_fence_h]
    push DWORD PTR [_g_ctx + CTX_bosque_fence_w]
    push esi
    push 40
    push 80
    push edi
    sub ebx, DWORD PTR [ebp - 16]
    push ebx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

.L_ros_v_border:
    mov esi, DWORD PTR [_g_ctx + CTX_vila_border_trees_hbm]
    test esi, esi
    jz .L_ros_v_trees1
    push DWORD PTR [_g_ctx + CTX_vila_border_trees_h]
    push DWORD PTR [_g_ctx + CTX_vila_border_trees_w]
    push esi
    push 960
    push 1280
    mov eax, DWORD PTR [ebp - 20]
    neg eax
    push eax
    mov eax, DWORD PTR [ebp - 16]
    neg eax
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_v_trees1:
    mov esi, DWORD PTR [_g_ctx + CTX_bosque_tree_hbm]
    test esi, esi
    jz .L_ros_v_player
    xor edi, edi
.L_ros_v_t1_loop:
    cmp edi, VILA_INTERIOR_TREES_COUNT
    jge .L_ros_v_player
    mov eax, DWORD PTR [VILA_INTERIOR_TREES + edi * 8 + 4]
    lea ecx, [eax + 110]
    cmp ecx, DWORD PTR [ebp - 24]
    jg .L_ros_v_t1_next
    push DWORD PTR [_g_ctx + CTX_bosque_tree_h]
    push DWORD PTR [_g_ctx + CTX_bosque_tree_w]
    push esi
    push 120
    push 80
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [VILA_INTERIOR_TREES + edi * 8 + 0]
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_v_t1_next:
    inc edi
    jmp .L_ros_v_t1_loop

.L_ros_v_player:
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4

    mov esi, DWORD PTR [_g_ctx + CTX_bosque_tree_hbm]
    test esi, esi
    jz .L_ros_menu_btn
    xor edi, edi
.L_ros_v_t2_loop:
    cmp edi, VILA_INTERIOR_TREES_COUNT
    jge .L_ros_menu_btn
    mov eax, DWORD PTR [VILA_INTERIOR_TREES + edi * 8 + 4]
    lea ecx, [eax + 110]
    cmp ecx, DWORD PTR [ebp - 24]
    jle .L_ros_v_t2_next
    push DWORD PTR [_g_ctx + CTX_bosque_tree_h]
    push DWORD PTR [_g_ctx + CTX_bosque_tree_w]
    push esi
    push 120
    push 80
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [VILA_INTERIOR_TREES + edi * 8 + 0]
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_v_t2_next:
    inc edi
    jmp .L_ros_v_t2_loop

# ==============================================================================
# MAP_LABORATORIO Layers
# ==============================================================================
.L_ros_lab:
    mov ebx, DWORD PTR [_g_ctx + CTX_lab_chosen_starter]
    cmp ebx, 2
    ja .L_ros_l_prof_calc
    mov esi, DWORD PTR [_g_ctx + CTX_lab_capsule_empty_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_l_prof_calc
    mov ecx, ebx
    shl ebx, 4                      # cs * 16
    push DWORD PTR [_g_ctx + CTX_lab_capsule_empty_h + ecx * 4]
    push DWORD PTR [_g_ctx + CTX_lab_capsule_empty_w + ecx * 4]
    push esi
    push DWORD PTR [LAB_CAP_RECTS + ebx + 12]
    push DWORD PTR [LAB_CAP_RECTS + ebx + 8]
    mov eax, DWORD PTR [LAB_CAP_RECTS + ebx + 4]
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [LAB_CAP_RECTS + ebx + 0]
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_l_prof_calc:
    # prof_w = (lab_prof_h > 0) ? (int)(86.0f * (w/h) + 0.5f) : 33
    mov eax, 33
    cmp DWORD PTR [_g_ctx + CTX_lab_prof_h], 0
    jle .L_ros_l_pw_ok
    fild DWORD PTR [_g_ctx + CTX_lab_prof_w]
    fidiv DWORD PTR [_g_ctx + CTX_lab_prof_h]
    fmul DWORD PTR [flt_86]
    fadd DWORD PTR [flt_half]
    call .L_f2i_trunc
.L_ros_l_pw_ok:
    mov DWORD PTR [ebp - 28], eax   # prof_w
    shr eax, 1
    mov ecx, 400
    sub ecx, eax
    mov DWORD PTR [ebp - 32], ecx   # prof_dx
    mov DWORD PTR [ebp - 36], 308   # prof_dy = 394 - 86

    # Pass 1: prof (394 <= player_base_world_y), trees (550 <= player_base_world_y)
    cmp DWORD PTR [_g_ctx + CTX_lab_prof_hbm], 0
    je .L_ros_l_t1
    cmp DWORD PTR [ebp - 24], 394
    jl .L_ros_l_t1
    call .L_ros_l_draw_prof
.L_ros_l_t1:
    cmp DWORD PTR [_g_ctx + CTX_lab_tree_hbm], 0
    je .L_ros_l_pl
    cmp DWORD PTR [ebp - 24], 550
    jl .L_ros_l_pl
    call .L_ros_l_draw_trees
.L_ros_l_pl:
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4
    # Pass 2
    cmp DWORD PTR [_g_ctx + CTX_lab_prof_hbm], 0
    je .L_ros_l_t2
    cmp DWORD PTR [ebp - 24], 394
    jge .L_ros_l_t2
    call .L_ros_l_draw_prof
.L_ros_l_t2:
    cmp DWORD PTR [_g_ctx + CTX_lab_tree_hbm], 0
    je .L_ros_l_excl
    cmp DWORD PTR [ebp - 24], 550
    jge .L_ros_l_excl
    call .L_ros_l_draw_trees

.L_ros_l_excl:
    mov eax, DWORD PTR [_g_ctx + CTX_lab_intro_phase]
    cmp eax, LAB_INTRO_EXCLAMATION
    je .L_ros_l_ex_go
    cmp eax, LAB_INTRO_NONE
    jne .L_ros_menu_btn
    cmp DWORD PTR [_g_ctx + CTX_player_state + PS_TEAM_COUNT], 0
    jne .L_ros_menu_btn
    cmp DWORD PTR [_g_ctx + CTX_lab_prof_chat_done], 0
    jne .L_ros_menu_btn
.L_ros_l_ex_go:
    cmp DWORD PTR [_g_ctx + CTX_lab_intro_phase], LAB_INTRO_EXCLAMATION
    jne .L_ros_l_ex_b2
    cmp DWORD PTR [_g_ctx + CTX_lab_intro_timer], 12
    jge .L_ros_l_ex_b2
    fild DWORD PTR [_g_ctx + CTX_lab_intro_timer]
    fmul QWORD PTR [dbl_pi_div_12]
    fsin
    fmul QWORD PTR [dbl_7]
    call .L_f2i_trunc
    jmp .L_ros_l_ex_pos
.L_ros_l_ex_b2:
    fild DWORD PTR [_g_ctx + CTX_frame_count]
    fmul QWORD PTR [dbl_0_14]
    fsin
    fmul QWORD PTR [dbl_2_5]
    call .L_f2i_trunc
.L_ros_l_ex_pos:
    mov esi, 400
    sub esi, DWORD PTR [ebp - 16]   # bx
    mov edi, DWORD PTR [ebp - 36]
    sub edi, 26
    sub edi, eax
    sub edi, DWORD PTR [ebp - 20]   # by
    cmp edi, 14
    jge .L_ros_l_ex_draw
    mov edi, 14
.L_ros_l_ex_draw:
    push 0x00F0FCFF                 # RGB(255, 252, 240)
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 40], eax   # bubBg
    push 0x0030221C                 # RGB(28, 34, 48)
    push 2
    push PS_SOLID
    call _CreatePen@12
    mov DWORD PTR [ebp - 44], eax   # bubPen

    push DWORD PTR [ebp - 40]
    push DWORD PTR [ebp + 8]
    call _SelectObject@8
    mov DWORD PTR [ebp - 48], eax   # oldB
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp + 8]
    call _SelectObject@8
    mov DWORD PTR [ebp - 52], eax   # oldP

    push 8
    push 8
    lea eax, [edi + 12]
    push eax
    lea eax, [esi + 13]
    push eax
    lea eax, [edi - 14]
    push eax
    lea eax, [esi - 13]
    push eax
    push DWORD PTR [ebp + 8]
    call _RoundRect@28

    # POINT tri[3] at [ebp-84]
    lea eax, [esi - 5]
    mov DWORD PTR [ebp - 84], eax
    lea eax, [edi + 11]
    mov DWORD PTR [ebp - 80], eax
    lea eax, [esi + 5]
    mov DWORD PTR [ebp - 76], eax
    lea eax, [edi + 11]
    mov DWORD PTR [ebp - 72], eax
    mov DWORD PTR [ebp - 68], esi
    lea eax, [edi + 18]
    mov DWORD PTR [ebp - 64], eax

    push 3
    lea eax, [ebp - 84]
    push eax
    push DWORD PTR [ebp + 8]
    call _Polygon@12

    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp + 8]
    call _SelectObject@8
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp + 8]
    call _SelectObject@8
    push DWORD PTR [ebp - 40]
    call _DeleteObject@4
    push DWORD PTR [ebp - 44]
    call _DeleteObject@4

    push TRANSPARENT
    push DWORD PTR [ebp + 8]
    call _SetBkMode@8

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET FLAT:str_excl
    push 0x002A20D7                 # RGB(215, 32, 42)
    push DWORD PTR [_g_ctx + CTX_font_title]
    push 26
    push 24
    lea eax, [edi - 14]
    push eax
    lea eax, [esi - 12]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_text_rect
    add esp, 36
    jmp .L_ros_menu_btn

.L_ros_l_draw_prof:
    push 110
    push 5
    push 17
    mov eax, 394
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 400
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_contact_shadow
    add esp, 24

    push DWORD PTR [_g_ctx + CTX_lab_prof_h]
    push DWORD PTR [_g_ctx + CTX_lab_prof_w]
    push DWORD PTR [_g_ctx + CTX_lab_prof_hbm]
    push 86
    push DWORD PTR [ebp - 28]
    mov eax, DWORD PTR [ebp - 36]
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [ebp - 32]
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

.L_ros_l_draw_trees:
    push DWORD PTR [_g_ctx + CTX_lab_tree_h]
    push DWORD PTR [_g_ctx + CTX_lab_tree_w]
    push DWORD PTR [_g_ctx + CTX_lab_tree_hbm]
    push 117
    push 61
    mov eax, 439
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 212
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

    push DWORD PTR [_g_ctx + CTX_lab_tree_h]
    push DWORD PTR [_g_ctx + CTX_lab_tree_w]
    push DWORD PTR [_g_ctx + CTX_lab_tree_hbm]
    push 117
    push 63
    mov eax, 439
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 525
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

# ==============================================================================
# MAP_CASA Layers
# ==============================================================================
.L_ros_casa:
    # Pass 1
    cmp DWORD PTR [_g_ctx + CTX_casa_mae_hbm], 0
    je .L_ros_c_l1
    cmp DWORD PTR [ebp - 24], 274
    jl .L_ros_c_l1
    call .L_ros_c_draw_mae
.L_ros_c_l1:
    cmp DWORD PTR [_g_ctx + CTX_casa_floor_lamp_hbm], 0
    je .L_ros_c_t1
    cmp DWORD PTR [ebp - 24], 374
    jl .L_ros_c_t1
    call .L_ros_c_draw_lamp
.L_ros_c_t1:
    cmp DWORD PTR [_g_ctx + CTX_casa_tree_large_hbm], 0
    je .L_ros_c_pl
    cmp DWORD PTR [ebp - 24], 548
    jl .L_ros_c_pl
    call .L_ros_c_draw_trees
.L_ros_c_pl:
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4
    # Pass 2
    cmp DWORD PTR [_g_ctx + CTX_casa_mae_hbm], 0
    je .L_ros_c_l2
    cmp DWORD PTR [ebp - 24], 274
    jge .L_ros_c_l2
    call .L_ros_c_draw_mae
.L_ros_c_l2:
    cmp DWORD PTR [_g_ctx + CTX_casa_floor_lamp_hbm], 0
    je .L_ros_c_t2
    cmp DWORD PTR [ebp - 24], 374
    jge .L_ros_c_t2
    call .L_ros_c_draw_lamp
.L_ros_c_t2:
    cmp DWORD PTR [_g_ctx + CTX_casa_tree_large_hbm], 0
    je .L_ros_menu_btn
    cmp DWORD PTR [ebp - 24], 548
    jge .L_ros_menu_btn
    call .L_ros_c_draw_trees
    jmp .L_ros_menu_btn

.L_ros_c_draw_mae:
    push 110
    push 5
    push 15
    mov eax, 274
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 460
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_contact_shadow
    add esp, 24
    push DWORD PTR [_g_ctx + CTX_casa_mae_h]
    push DWORD PTR [_g_ctx + CTX_casa_mae_w]
    push DWORD PTR [_g_ctx + CTX_casa_mae_hbm]
    push 76
    push 31
    mov eax, 198
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 445
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

.L_ros_c_draw_lamp:
    push DWORD PTR [_g_ctx + CTX_casa_floor_lamp_h]
    push DWORD PTR [_g_ctx + CTX_casa_floor_lamp_w]
    push DWORD PTR [_g_ctx + CTX_casa_floor_lamp_hbm]
    push 90
    push 30
    mov eax, 289
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 398
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

.L_ros_c_draw_trees:
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_h]
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_w]
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_hbm]
    push 118
    push 64
    mov eax, 435
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 34
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_h]
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_w]
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_hbm]
    push 118
    push 64
    mov eax, 435
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 701
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

# ==============================================================================
# MAP_QUARTO Layers
# ==============================================================================
.L_ros_quarto:
    cmp DWORD PTR [_g_ctx + CTX_gym_leader_defeated], 0
    je .L_ros_q_t1
    mov esi, DWORD PTR [_g_ctx + CTX_quarto_wardrobe_portal_hbm]
    test esi, esi
    jz .L_ros_q_t1
    push DWORD PTR [_g_ctx + CTX_quarto_wardrobe_portal_h]
    push DWORD PTR [_g_ctx + CTX_quarto_wardrobe_portal_w]
    push esi
    push 140
    push 138
    mov eax, 61
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 409
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

    # 4 orbiting sparkles
    xor edi, edi
.L_ros_q_sp_loop:
    cmp edi, 4
    jge .L_ros_q_t1
    mov DWORD PTR [ebp - 28], edi
    fild DWORD PTR [_g_ctx + CTX_frame_count]
    fmul QWORD PTR [dbl_0_09]
    fild DWORD PTR [ebp - 28]
    fmul QWORD PTR [dbl_1_57]
    faddp st(1), st(0)
    fsincos                         # st0=cos(ang), st1=sin(ang)
    fmul QWORD PTR [dbl_18]
    call .L_f2i_trunc
    add eax, 478
    sub eax, DWORD PTR [ebp - 16]
    mov esi, eax                    # sx
    fmul QWORD PTR [dbl_26]
    call .L_f2i_trunc
    add eax, 140
    sub eax, DWORD PTR [ebp - 20]
    mov ebx, eax                    # sy

    mov eax, 0x00FFF596             # RGB(150, 245, 255)
    test edi, 1
    jz .L_ros_q_sp_col
    mov eax, 0x00FFA0D7             # RGB(215, 160, 255)
.L_ros_q_sp_col:
    push eax
    call _CreateSolidBrush@4
    mov DWORD PTR [ebp - 40], eax   # spBr
    push eax
    push DWORD PTR [ebp + 8]
    call _SelectObject@8
    mov DWORD PTR [ebp - 44], eax   # oldB
    push NULL_PEN
    call _GetStockObject@4
    push eax
    push DWORD PTR [ebp + 8]
    call _SelectObject@8
    mov DWORD PTR [ebp - 48], eax   # oldP

    lea eax, [ebx + 3]
    push eax
    lea eax, [esi + 3]
    push eax
    lea eax, [ebx - 2]
    push eax
    lea eax, [esi - 2]
    push eax
    push DWORD PTR [ebp + 8]
    call _Ellipse@20

    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp + 8]
    call _SelectObject@8
    push DWORD PTR [ebp - 48]
    push DWORD PTR [ebp + 8]
    call _SelectObject@8
    push DWORD PTR [ebp - 40]
    call _DeleteObject@4
    inc edi
    jmp .L_ros_q_sp_loop

.L_ros_q_t1:
    cmp DWORD PTR [_g_ctx + CTX_casa_tree_large_hbm], 0
    je .L_ros_q_pl
    cmp DWORD PTR [ebp - 24], 548
    jl .L_ros_q_pl
    call .L_ros_q_draw_tree
.L_ros_q_pl:
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4
    cmp DWORD PTR [_g_ctx + CTX_casa_tree_large_hbm], 0
    je .L_ros_menu_btn
    cmp DWORD PTR [ebp - 24], 548
    jge .L_ros_menu_btn
    call .L_ros_q_draw_tree
    jmp .L_ros_menu_btn

.L_ros_q_draw_tree:
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_h]
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_w]
    push DWORD PTR [_g_ctx + CTX_casa_tree_large_hbm]
    push 118
    push 64
    mov eax, 435
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 701
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

# ==============================================================================
# MAP_CAVERNA Layers
# ==============================================================================
.L_ros_caverna:
    fild DWORD PTR [_g_ctx + CTX_frame_count]
    fmul QWORD PTR [dbl_0_11]
    fsin
    fmul QWORD PTR [dbl_3]
    call .L_f2i_trunc
    mov DWORD PTR [ebp - 36], eax   # hover

    xor ebx, ebx                    # show_gira
    cmp DWORD PTR [_g_ctx + CTX_giralolo_done], 0
    jne .L_ros_cav_sg
    cmp DWORD PTR [_g_ctx + CTX_caverna_giralolo_hbm], 0
    je .L_ros_cav_sg
    mov ebx, 1
.L_ros_cav_sg:
    test ebx, ebx
    jz .L_ros_cav_pl
    cmp DWORD PTR [ebp - 24], 222
    jl .L_ros_cav_pl
    call .L_ros_cav_draw_gira
.L_ros_cav_pl:
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4
    test ebx, ebx
    jz .L_ros_cav_ward
    cmp DWORD PTR [ebp - 24], 222
    jge .L_ros_cav_ward
    call .L_ros_cav_draw_gira
.L_ros_cav_ward:
    mov esi, DWORD PTR [_g_ctx + CTX_cave_wardrobe_hbm]
    test esi, esi
    jz .L_ros_menu_btn
    push DWORD PTR [_g_ctx + CTX_cave_wardrobe_h]
    push DWORD PTR [_g_ctx + CTX_cave_wardrobe_w]
    push esi
    push 145
    push 130
    mov eax, 1135
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 415
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    jmp .L_ros_menu_btn

.L_ros_cav_draw_gira:
    push DWORD PTR [_g_ctx + CTX_caverna_giralolo_h]
    push DWORD PTR [_g_ctx + CTX_caverna_giralolo_w]
    push DWORD PTR [_g_ctx + CTX_caverna_giralolo_hbm]
    push 90
    push 72
    mov eax, 132
    add eax, DWORD PTR [ebp - 36]
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 444
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

# ==============================================================================
# MAP_CIDADE Layers
# ==============================================================================
.L_ros_cidade:
    # ff = (frame_count / 6) % 8 -> [ebp-36]
    mov eax, DWORD PTR [_g_ctx + CTX_frame_count]
    xor edx, edx
    mov ecx, 6
    div ecx
    and eax, 7
    mov DWORD PTR [ebp - 36], eax

    # Animated doors (3=Store, 4=Center)
    mov eax, DWORD PTR [_g_ctx + CTX_vila_door_anim_active]
    mov ebx, DWORD PTR [_g_ctx + CTX_vila_door_frame]
    cmp ebx, VILA_DOOR_FRAMES
    jae .L_ros_cid_f1
    cmp eax, 3
    jne .L_ros_cid_d4
    mov esi, DWORD PTR [_g_ctx + CTX_cidade_store_door_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_cid_f1
    push DWORD PTR [_g_ctx + CTX_cidade_store_door_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_cidade_store_door_w + ebx * 4]
    push esi
    push 57
    push 40
    mov eax, 303
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 80
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    jmp .L_ros_cid_f1
.L_ros_cid_d4:
    cmp eax, 4
    jne .L_ros_cid_f1
    mov esi, DWORD PTR [_g_ctx + CTX_cidade_center_door_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_cid_f1
    push DWORD PTR [_g_ctx + CTX_cidade_center_door_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_cidade_center_door_w + ebx * 4]
    push esi
    push 57
    push 40
    mov eax, 303
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 680
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32

.L_ros_cid_f1:
    mov ebx, DWORD PTR [ebp - 36]
    mov esi, DWORD PTR [_g_ctx + CTX_cidade_fountain_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_cid_pl
    cmp DWORD PTR [ebp - 24], 398
    jl .L_ros_cid_pl
    push DWORD PTR [_g_ctx + CTX_cidade_fountain_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_cidade_fountain_w + ebx * 4]
    push esi
    push 110
    push 120
    mov eax, 290
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 340
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
.L_ros_cid_pl:
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4
    mov ebx, DWORD PTR [ebp - 36]
    mov esi, DWORD PTR [_g_ctx + CTX_cidade_fountain_hbm + ebx * 4]
    test esi, esi
    jz .L_ros_menu_btn
    cmp DWORD PTR [ebp - 24], 398
    jge .L_ros_menu_btn
    push DWORD PTR [_g_ctx + CTX_cidade_fountain_h + ebx * 4]
    push DWORD PTR [_g_ctx + CTX_cidade_fountain_w + ebx * 4]
    push esi
    push 110
    push 120
    mov eax, 290
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 340
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    jmp .L_ros_menu_btn

# ==============================================================================
# MAP_GINASIO Layers
# ==============================================================================
.L_ros_ginasio:
    mov eax, DWORD PTR [_g_ctx + CTX_gym_leader_w]
    test eax, eax
    jg .L_ros_g_lw
    mov eax, 54
.L_ros_g_lw:
    mov DWORD PTR [ebp - 40], eax
    mov eax, DWORD PTR [_g_ctx + CTX_gym_leader_h]
    test eax, eax
    jg .L_ros_g_lh
    mov eax, 88
.L_ros_g_lh:
    mov DWORD PTR [ebp - 44], eax
    mov eax, DWORD PTR [_g_ctx + CTX_gym_disciple_east_w]
    test eax, eax
    jg .L_ros_g_dw1
    mov eax, 31
.L_ros_g_dw1:
    mov DWORD PTR [ebp - 48], eax
    mov eax, DWORD PTR [_g_ctx + CTX_gym_disciple_east_h]
    test eax, eax
    jg .L_ros_g_dh1
    mov eax, 78
.L_ros_g_dh1:
    mov DWORD PTR [ebp - 52], eax
    mov eax, DWORD PTR [_g_ctx + CTX_gym_disciple_west_w]
    test eax, eax
    jg .L_ros_g_dw2
    mov eax, 31
.L_ros_g_dw2:
    mov DWORD PTR [ebp - 56], eax
    mov eax, DWORD PTR [_g_ctx + CTX_gym_disciple_west_h]
    test eax, eax
    jg .L_ros_g_dh2
    mov eax, 78
.L_ros_g_dh2:
    mov DWORD PTR [ebp - 60], eax

    # Pass 1
    cmp DWORD PTR [_g_ctx + CTX_gym_leader_hbm], 0
    je .L_ros_g_d1_p1
    cmp DWORD PTR [ebp - 24], 232
    jl .L_ros_g_d1_p1
    call .L_ros_g_draw_lead
.L_ros_g_d1_p1:
    cmp DWORD PTR [_g_ctx + CTX_gym_disciple_east_hbm], 0
    je .L_ros_g_d2_p1
    cmp DWORD PTR [ebp - 24], 356
    jl .L_ros_g_d2_p1
    call .L_ros_g_draw_d1
.L_ros_g_d2_p1:
    cmp DWORD PTR [_g_ctx + CTX_gym_disciple_west_hbm], 0
    je .L_ros_g_pl
    cmp DWORD PTR [ebp - 24], 436
    jl .L_ros_g_pl
    call .L_ros_g_draw_d2
.L_ros_g_pl:
    push DWORD PTR [ebp + 8]
    call _draw_player_sprite
    add esp, 4
    # Pass 2
    cmp DWORD PTR [_g_ctx + CTX_gym_leader_hbm], 0
    je .L_ros_g_d1_p2
    cmp DWORD PTR [ebp - 24], 232
    jge .L_ros_g_d1_p2
    call .L_ros_g_draw_lead
.L_ros_g_d1_p2:
    cmp DWORD PTR [_g_ctx + CTX_gym_disciple_east_hbm], 0
    je .L_ros_g_d2_p2
    cmp DWORD PTR [ebp - 24], 356
    jge .L_ros_g_d2_p2
    call .L_ros_g_draw_d1
.L_ros_g_d2_p2:
    cmp DWORD PTR [_g_ctx + CTX_gym_disciple_west_hbm], 0
    je .L_ros_menu_btn
    cmp DWORD PTR [ebp - 24], 436
    jge .L_ros_menu_btn
    call .L_ros_g_draw_d2
    jmp .L_ros_menu_btn

.L_ros_g_draw_lead:
    push 115
    push 6
    push 24
    mov eax, 232
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 400
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_contact_shadow
    add esp, 24
    push DWORD PTR [_g_ctx + CTX_gym_leader_h]
    push DWORD PTR [_g_ctx + CTX_gym_leader_w]
    push DWORD PTR [_g_ctx + CTX_gym_leader_hbm]
    push DWORD PTR [ebp - 44]
    push DWORD PTR [ebp - 40]
    mov eax, 232
    sub eax, DWORD PTR [ebp - 44]
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [ebp - 40]
    sar eax, 1
    mov ecx, 400
    sub ecx, eax
    sub ecx, DWORD PTR [ebp - 16]
    push ecx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

.L_ros_g_draw_d1:
    push 110
    push 5
    push 15
    mov eax, 356
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 260
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_contact_shadow
    add esp, 24
    push DWORD PTR [_g_ctx + CTX_gym_disciple_east_h]
    push DWORD PTR [_g_ctx + CTX_gym_disciple_east_w]
    push DWORD PTR [_g_ctx + CTX_gym_disciple_east_hbm]
    push DWORD PTR [ebp - 52]
    push DWORD PTR [ebp - 48]
    mov eax, 356
    sub eax, DWORD PTR [ebp - 52]
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [ebp - 48]
    sar eax, 1
    mov ecx, 260
    sub ecx, eax
    sub ecx, DWORD PTR [ebp - 16]
    push ecx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

.L_ros_g_draw_d2:
    push 110
    push 5
    push 15
    mov eax, 436
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, 540
    sub eax, DWORD PTR [ebp - 16]
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_contact_shadow
    add esp, 24
    push DWORD PTR [_g_ctx + CTX_gym_disciple_west_h]
    push DWORD PTR [_g_ctx + CTX_gym_disciple_west_w]
    push DWORD PTR [_g_ctx + CTX_gym_disciple_west_hbm]
    push DWORD PTR [ebp - 60]
    push DWORD PTR [ebp - 56]
    mov eax, 436
    sub eax, DWORD PTR [ebp - 60]
    sub eax, DWORD PTR [ebp - 20]
    push eax
    mov eax, DWORD PTR [ebp - 56]
    sar eax, 1
    mov ecx, 540
    sub ecx, eax
    sub ecx, DWORD PTR [ebp - 16]
    push ecx
    push DWORD PTR [ebp + 8]
    call _draw_alpha_bitmap
    add esp, 32
    ret

# ==============================================================================
# 3. Floating MENU [ENTER] Button
# ==============================================================================
.L_ros_menu_btn:
    cmp DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_NONE
    jne .L_ros_submenus
    call _is_lab_cutscene_locking_input
    test eax, eax
    jnz .L_ros_submenus

    xor ebx, ebx                    # h_s = 0
    cmp DWORD PTR [_g_ctx + CTX_mouse_active], 0
    je .L_ros_mb_draw
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_x]
    cmp eax, 665
    jl .L_ros_mb_draw
    cmp eax, 785
    jg .L_ros_mb_draw
    mov eax, DWORD PTR [_g_ctx + CTX_mouse_y]
    cmp eax, 12
    jl .L_ros_mb_draw
    cmp eax, 44
    jg .L_ros_mb_draw
    mov ebx, 1

.L_ros_mb_draw:
    mov ecx, 0x00302016             # RGB(22, 32, 48)
    mov edx, 0x0028A0E0             # RGB(224, 160, 40)
    test ebx, ebx
    jz .L_ros_mb_col
    mov ecx, 0x00B97337             # RGB(55, 115, 185)
    mov edx, 0x0078F0FF             # RGB(255, 240, 120)
.L_ros_mb_col:
    push 2
    push edx
    push ecx
    push 8
    push 32
    push 120
    push 12
    push 665
    push DWORD PTR [ebp + 8]
    call _draw_round_box
    add esp, 36

    push DT_CENTER | DT_VCENTER | DT_SINGLELINE
    push OFFSET FLAT:str_menu_btn
    push 0x00FFFFFF
    push DWORD PTR [_g_ctx + CTX_font_small_pixel]
    push 32
    push 120
    push 12
    push 665
    push DWORD PTR [ebp + 8]
    call _draw_text_rect
    add esp, 36

    test ebx, ebx
    jz .L_ros_submenus
    cmp DWORD PTR [_g_ctx + CTX_mouse_clicked], 0
    je .L_ros_submenus
    push SFX_CLICK
    call _play_sfx
    add esp, 4
    mov DWORD PTR [_g_ctx + CTX_ovw_sub], OVW_SUB_START_MENU
    mov DWORD PTR [_g_ctx + CTX_mouse_clicked], 0

# ==============================================================================
# 4..11. Overworld Submenus (Dialog, Store, Start, Team, Care, Bag, Save, etc.)
# ==============================================================================
.L_ros_submenus:
    push DWORD PTR [ebp + 8]
    call _render_overworld_menus
    add esp, 4

# ==============================================================================
# 12. Fade-Out / Fade-In Overlay
# ==============================================================================
    mov eax, DWORD PTR [_g_ctx + CTX_vila_door_fade_alpha]
    mov ecx, DWORD PTR [_g_ctx + CTX_overworld_fade_in_alpha]
    cmp ecx, eax
    jle .L_ros_fade_chk
    mov eax, ecx
.L_ros_fade_chk:
    test eax, eax
    jle .L_ros_ret
    push eax
    push DWORD PTR [ebp + 8]
    call _draw_screen_fade_overlay
    add esp, 8

.L_ros_ret:
    mov esp, ebp
    sub esp, 12
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret
