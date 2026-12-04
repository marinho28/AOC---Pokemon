# ==================== INDICE DE BLOCOS: lolomon_defs.inc ====================
# Modulo: Constantes Compartilhadas, Enums, Offsets de Structs e BattleContext
# Responsabilidade: Define o layout exato de memoria (bytes) de Pokemon, Move,
#   PlayerState, SaveFileData, BattleContext (~16 KB) e constantes Win32/GDI+.
#   Usado por todos os 8 arquivos .s via .include "lolomon_defs.inc".
# ==================== FIM DO INDICE ====================

# ==============================================================================
# lolomon_defs.inc — Shared Constants, Enums, Struct Offsets & BattleContext
# Target: mingw32 (32-bit IA-32, GNU as 2.28, .intel_syntax noprefix)
# NOTE: Do NOT mark .equ symbols .globl (to avoid duplicate symbol errors).
# ==============================================================================

# ------------------------------------------------------------------------------
# 1. types.h — PokemonType Enum & Aliases
# ------------------------------------------------------------------------------
.equ TYPE_NONE,                 0
.equ TYPE_NORMAL,               1
.equ TYPE_PLANTA,               2
.equ TYPE_FOGO,                 3
.equ TYPE_AGUA,                 4
.equ TYPE_TERRA,                5
.equ TYPE_ELETRICO,             6
.equ TYPE_LENDARIO,             7
.equ TYPE_COUNT,                8

.equ TYPE_GRASS,                TYPE_PLANTA
.equ TYPE_FIRE,                 TYPE_FOGO
.equ TYPE_WATER,                TYPE_AGUA
.equ TYPE_GROUND,               TYPE_TERRA
.equ TYPE_ELECTRIC,             TYPE_ELETRICO

# ------------------------------------------------------------------------------
# 2. pokemon.h — Limits, MoveEffect, ItemType
# ------------------------------------------------------------------------------
.equ MAX_MOVES,                 4
.equ MAX_TEAM,                  6
.equ MAX_LEVEL,                 12
.equ INITIAL_LEVEL,             5
.equ GIRALOLO_MAX_LEVEL,        13

# MoveEffect
.equ EFFECT_NONE,               0
.equ EFFECT_BOOST_AGILITY_SELF, 1
.equ EFFECT_DROP_AGILITY_TARGET,2

# ItemType
.equ ITEM_POKEBOLA,             0
.equ ITEM_POCAO,                1
.equ ITEM_REVIVE,               2
.equ ITEM_TOTAL_TYPES,          3

# ------------------------------------------------------------------------------
# 3. gui_battle.h — BattleBackground
# ------------------------------------------------------------------------------
.equ BG_FIELD,                  0
.equ BG_LAKE,                   1
.equ BG_FOREST,                 2
.equ BG_MOUNTAIN,               3
.equ BG_CAVE,                   4
.equ BG_GYM,                    5
.equ BG_COUNT,                  6

# ------------------------------------------------------------------------------
# 4. gui_battle.c — Window, Map, Animation, Audio & Menu Limits
# ------------------------------------------------------------------------------
.equ WINDOW_WIDTH,              800
.equ WINDOW_HEIGHT,             600
.equ MAP_COLS,                  20
.equ MAP_ROWS,                  15
.equ TILE_SIZE,                 40

.equ MAX_FX_FRAMES,             8
.equ MAX_MESSAGES,              16
.equ VILA_DOOR_FRAMES,          6
.equ CIDADE_FOUNTAIN_FRAMES,    8
.equ PLAYER_WALK_FRAMES,        8
.equ PLAYER_RUN_FRAMES,         8
.equ LEARN_POOL_SIZE,           15
.equ BOSQUE_INTERIOR_TREES_COUNT, 17
.equ VILA_INTERIOR_TREES_COUNT,   6
.equ CAPTURE_SHARD_CAP,         36

# Audio Engine Constants
.equ AUDIO_SR,                  44100
.equ AUDIO_BUF_FRAMES,          512
.equ AUDIO_NUM_BUFS,            3
.equ AUDIO_MAX_VOICES,          8

# AppMode
.equ APP_MODE_TITLE,            0
.equ APP_MODE_CHARACTER_SELECT, 1
.equ APP_MODE_STARTER_SELECT,   2
.equ APP_MODE_OVERWORLD,        3
.equ APP_MODE_BATTLE,           4

# PlayerGender
.equ GENDER_MALE,               0
.equ GENDER_FEMALE,             1

# OverworldMapId
.equ MAP_VILA,                  0
.equ MAP_CASA,                  1
.equ MAP_LABORATORIO,           2
.equ MAP_BOSQUE,                3
.equ MAP_CIDADE,                4
.equ MAP_GINASIO,               5
.equ MAP_QUARTO,                6
.equ MAP_CAVERNA,               7
.equ MAP_LOLOCENTER,            8
.equ MAP_LOLOSTORE,             9
.equ MAP_COUNT,                 10

# PlayerDir
.equ DIR_DOWN,                  0
.equ DIR_UP,                    1
.equ DIR_LEFT,                  2
.equ DIR_RIGHT,                 3

# OverworldSubState
.equ OVW_SUB_NONE,              0
.equ OVW_SUB_DIALOG,            1
.equ OVW_SUB_POKECENTER,        2
.equ OVW_SUB_START_MENU,        3
.equ OVW_SUB_TEAM_MENU,         4
.equ OVW_SUB_CARE_MENU,         5
.equ OVW_SUB_BAG_MENU,          6
.equ OVW_SUB_SAVE_MENU,         7
.equ OVW_SUB_PROFILE_MENU,      8
.equ OVW_SUB_EXIT_CONFIRM,      9

# GuiBattleState
.equ GUI_STATE_INTRO,           0
.equ GUI_STATE_MAIN_MENU,       1
.equ GUI_STATE_MOVE_SELECT,     2
.equ GUI_STATE_BAG_MENU,        3
.equ GUI_STATE_TEAM_MENU,       4
.equ GUI_STATE_MESSAGE,         5
.equ GUI_STATE_BATTLE_OVER,     6

# EffectType
.equ FX_NONE,                   0
.equ FX_FIRE,                   1
.equ FX_BRASA,                  2
.equ FX_CHURRASCADA,            3
.equ FX_WATER,                  4
.equ FX_GRASS,                  5
.equ FX_ELECTRIC,               6
.equ FX_PHYSICAL,               7

# CapturePhase
.equ CAP_PHASE_NONE,                0
.equ CAP_PHASE_THROW,               1
.equ CAP_PHASE_BEAM_EXTEND,         2
.equ CAP_PHASE_SILHOUETTE_DISSOLVE, 3
.equ CAP_PHASE_BEAM_RETRACT,        4
.equ CAP_PHASE_CLOSE,               5
.equ CAP_PHASE_WOBBLE,              6
.equ CAP_PHASE_SUCCESS,             7
.equ CAP_PHASE_FAIL_RED_BEAM,       8
.equ CAP_PHASE_FAIL_SHATTER,        9

# SfxId
.equ SFX_NONE,                  0
.equ SFX_CLICK,                 1
.equ SFX_HIT_NORMAL,            2
.equ SFX_HIT_CRIT,              3
.equ SFX_HIT_WEAK,              4
.equ SFX_HIT_SUPER,             5
.equ SFX_DOOR,                  6
.equ SFX_STEP_L,                7
.equ SFX_STEP_R,                8
.equ SFX_CAPTURE_SUCCESS,       9
.equ SFX_COUNT,                 10

# BgmId
.equ BGM_NONE,                  0
.equ BGM_TITLE,                 1
.equ BGM_OVERWORLD,             2
.equ BGM_BATTLE,                3

# VilaDoorPhase
.equ DOOR_PHASE_NONE,           0
.equ DOOR_PHASE_OPENING,        1
.equ DOOR_PHASE_WALK_IN,        2
.equ DOOR_PHASE_FADE_OUT,       3
.equ DOOR_PHASE_EXIT_WALK_OUT,  4
.equ DOOR_PHASE_EXIT_CLOSING,   5

# LabIntroPhase
.equ LAB_INTRO_NONE,            0
.equ LAB_INTRO_WAIT_FADE,       1
.equ LAB_INTRO_EXCLAMATION,     2
.equ LAB_INTRO_WALK_TO_PROF,    3
.equ LAB_INTRO_CHATTING,        4

# Save File Constants
.equ SAVE_MAGIC_U32,            0x50434F41  # "AOCP" little-endian
.equ SAVE_VERSION,              5

# ------------------------------------------------------------------------------
# 5. Game Struct Sizes & Field Offsets (32-bit mingw32)
# ------------------------------------------------------------------------------

# Move (160 bytes, align 4)
.equ MOVE_ID,                   0
.equ MOVE_NAME,                 4
.equ MOVE_TYPE,                 36
.equ MOVE_POWER,                40
.equ MOVE_CURRENT_PP,           44
.equ MOVE_MAX_PP,               48
.equ MOVE_INFINITE_PP,          52
.equ MOVE_LEARN_LEVEL,          56
.equ MOVE_EFFECT,               60
.equ MOVE_DESCRIPTION,          64
.equ MOVE_SIZE,                 160

# Pokemon (732 bytes, align 4; 3-byte padding at +49..+51 after gender)
.equ PKMN_ID,                   0
.equ PKMN_NAME,                 4
.equ PKMN_TYPE1,                36
.equ PKMN_TYPE2,                40
.equ PKMN_LEVEL,                44
.equ PKMN_GENDER,               48
.equ PKMN_MAX_HP,               52
.equ PKMN_CURRENT_HP,           56
.equ PKMN_ATTACK,               60
.equ PKMN_DEFENSE,              64
.equ PKMN_AGILITY,              68
.equ PKMN_BATTLE_AGILITY,       72
.equ PKMN_CURRENT_EXP,          76
.equ PKMN_MAX_EXP,              80
.equ PKMN_MOVES,                84
.equ PKMN_NUM_MOVES,            724
.equ PKMN_SPRITE_ID,            728
.equ PKMN_SIZE,                 732

# Item (108 bytes, align 4)
.equ ITEM_TYPE,                 0
.equ ITEM_NAME,                 4
.equ ITEM_DESCRIPTION,          36
.equ ITEM_COUNT,                100
.equ ITEM_PRICE,                104
.equ ITEM_SIZE,                 108

# PlayerState (4,728 bytes, align 4)
.equ PS_TEAM,                   0
.equ PS_TEAM_COUNT,             4392
.equ PS_ACTIVE_IDX,             4396
.equ PS_CREDITS,                4400
.equ PS_BAG,                    4404
.equ PS_SIZE,                   4728

# CareStats (12 bytes, align 4)
.equ CARE_HUNGER,               0
.equ CARE_HYGIENE,              4
.equ CARE_AFFECTION,            8
.equ CARE_SIZE,                 12

# CaptureShard (32 bytes, align 4)
.equ SHARD_X,                   0
.equ SHARD_Y,                   4
.equ SHARD_VX,                  8
.equ SHARD_VY,                  12
.equ SHARD_ROT,                 16
.equ SHARD_VROT,                20
.equ SHARD_SIZE,                24
.equ SHARD_SHAPE,               28
.equ SHARD_SIZEOF,              32

# EffectAnim (100 bytes, align 4)
.equ FXANIM_FRAMES,             0
.equ FXANIM_FRAME_W,            32
.equ FXANIM_FRAME_H,            64
.equ FXANIM_NUM_FRAMES,         96
.equ FXANIM_SIZE,               100

# BattleMessage (152 bytes, align 4)
.equ BMSG_TEXT,                 0
.equ BMSG_SHAKE_TARGET,         128
.equ BMSG_UPDATE_HP_TARGET,     132
.equ BMSG_NEW_HP,               136
.equ BMSG_EFFECT,               140
.equ BMSG_EFFECT_TARGET,        144
.equ BMSG_SFX_ID,               148
.equ BMSG_SIZE,                 152

# SaveGameData (4,856 bytes under #pragma pack(push, 1))
.equ SAVE_MAGIC,                0
.equ SAVE_VERSION_OFF,          4
.equ SAVE_TOTAL_PLAY_TIME_SECONDS, 8
.equ SAVE_CURRENT_MAP,          12
.equ SAVE_PLAYER_TX,            16
.equ SAVE_PLAYER_TY,            20
.equ SAVE_PLAYER_DIR,           24
.equ SAVE_FIXED_BOSQUE_DONE,    28
.equ SAVE_GYM_TRAINER1_DONE,    32
.equ SAVE_GYM_TRAINER2_DONE,    36
.equ SAVE_GYM_LEADER_DEFEATED,  40
.equ SAVE_HAS_EARTH_BADGE,      44
.equ SAVE_PLAYER_STATE,         48
.equ SAVE_PLAYER_GENDER,        4776
.equ SAVE_GIRALOLO_DONE,        4780
.equ SAVE_CARE_STATS,           4784
.equ SAVE_SIZE,                 4856

# SfxVoice (16 bytes, align 4)
.equ SFXV_DATA,                 0
.equ SFXV_LEN,                  4
.equ SFXV_POS,                  8
.equ SFXV_ACTIVE,               12
.equ SFXV_SIZE,                 16

# TreePos (8 bytes, align 4)
.equ TREE_WORLD_X,              0
.equ TREE_WORLD_Y,              4
.equ TREE_POS_SIZE,             8

# ------------------------------------------------------------------------------
# 6. BattleContext (_g_ctx) Layout — All 321 Fields (CTX_TOTAL_SIZE = 20,332)
# ------------------------------------------------------------------------------
.equ CTX_app_mode,                   0
.equ CTX_game_started,               4
.equ CTX_current_map,                8
.equ CTX_player_tx,                  12
.equ CTX_player_ty,                  16
.equ CTX_player_dir,                 20
.equ CTX_ovw_sub,                    24
.equ CTX_ovw_dialog,                 28
.equ CTX_ovw_pending_battle,         284
.equ CTX_fixed_bosque_done,          288
.equ CTX_gym_trainer1_done,          292
.equ CTX_gym_trainer2_done,          296
.equ CTX_gym_leader_defeated,        300
.equ CTX_has_earth_badge,            304
.equ CTX_giralolo_done,              308
.equ CTX_active_battle_tag,          312
.equ CTX_session_start_time,         316
.equ CTX_total_play_time_seconds,    320
.equ CTX_save_success_flag,          324
.equ CTX_map_bitmaps,                328
.equ CTX_map_w,                      368
.equ CTX_map_h,                      408
.equ CTX_bosque_tree_hbm,            448
.equ CTX_bosque_tree_w,              452
.equ CTX_bosque_tree_h,              456
.equ CTX_bosque_border_trees_hbm,    460
.equ CTX_bosque_border_trees_w,      464
.equ CTX_bosque_border_trees_h,      468
.equ CTX_bosque_rock_hbm,            472
.equ CTX_bosque_rock_w,              476
.equ CTX_bosque_rock_h,              480
.equ CTX_bosque_water_rock_hbm,      484
.equ CTX_bosque_water_rock_w,        488
.equ CTX_bosque_water_rock_h,        492
.equ CTX_bosque_log_hbm,             496
.equ CTX_bosque_log_w,               500
.equ CTX_bosque_log_h,               504
.equ CTX_bosque_fence_hbm,           508
.equ CTX_bosque_fence_w,             512
.equ CTX_bosque_fence_h,             516
.equ CTX_bosque_pier_hbm,            520
.equ CTX_bosque_pier_w,              524
.equ CTX_bosque_pier_h,              528
.equ CTX_bosque_grass_patch_hbm,     532
.equ CTX_bosque_grass_patch_w,       596
.equ CTX_bosque_grass_patch_h,       612
.equ CTX_bosque_grass_fg_hbm,        628
.equ CTX_bosque_grass_fg_w,          644
.equ CTX_bosque_grass_fg_h,          648
.equ CTX_bosque_grass_stepped_hbm,   652
.equ CTX_bosque_grass_stepped_w,     668
.equ CTX_bosque_grass_stepped_h,     672
.equ CTX_bosque_grass_rustle_hbm,    676
.equ CTX_bosque_grass_rustle_w,      692
.equ CTX_bosque_grass_rustle_h,      696
.equ CTX_bosque_wind_leaf_hbm,       700
.equ CTX_bosque_wind_leaf_w,         716
.equ CTX_bosque_wind_leaf_h,         720
.equ CTX_bosque_water_lake1_hbm,     724
.equ CTX_bosque_water_lake1_w,       740
.equ CTX_bosque_water_lake1_h,       744
.equ CTX_bosque_water_lake2_hbm,     748
.equ CTX_bosque_water_lake2_w,       764
.equ CTX_bosque_water_lake2_h,       768
.equ CTX_vila_house_hbm,             772
.equ CTX_vila_house_w,               776
.equ CTX_vila_house_h,               780
.equ CTX_vila_lab_hbm,               784
.equ CTX_vila_lab_w,                 788
.equ CTX_vila_lab_h,                 792
.equ CTX_vila_pier_hbm,              796
.equ CTX_vila_pier_w,                800
.equ CTX_vila_pier_h,                804
.equ CTX_vila_border_trees_hbm,      808
.equ CTX_vila_border_trees_w,        812
.equ CTX_vila_border_trees_h,        816
.equ CTX_vila_water_lake_hbm,        820
.equ CTX_vila_water_lake_w,          836
.equ CTX_vila_water_lake_h,          852
.equ CTX_vila_house_door_hbm,        868
.equ CTX_vila_house_door_w,          892
.equ CTX_vila_house_door_h,          916
.equ CTX_vila_lab_door_hbm,          940
.equ CTX_vila_lab_door_w,            964
.equ CTX_vila_lab_door_h,            988
.equ CTX_vila_door_anim_active,      1012
.equ CTX_vila_door_phase,            1016
.equ CTX_vila_door_frame,            1020
.equ CTX_vila_door_timer,            1024
.equ CTX_vila_door_walk_frame,       1028
.equ CTX_vila_door_fade_alpha,       1032
.equ CTX_overworld_fade_in_alpha,    1036
.equ CTX_player_render_alpha,        1040
.equ CTX_vila_door_entry_tx,         1044
.equ CTX_vila_door_target_map,       1048
.equ CTX_lab_prof_hbm,               1052
.equ CTX_lab_prof_w,                 1056
.equ CTX_lab_prof_h,                 1060
.equ CTX_lab_prof_portrait_hbm,      1064
.equ CTX_lab_prof_portrait_w,        1068
.equ CTX_lab_prof_portrait_h,        1072
.equ CTX_lab_tree_hbm,               1076
.equ CTX_lab_tree_w,                 1080
.equ CTX_lab_tree_h,                 1084
.equ CTX_lab_capsule_empty_hbm,      1088
.equ CTX_lab_capsule_empty_w,        1100
.equ CTX_lab_capsule_empty_h,        1112
.equ CTX_starter_bg_hbm,             1124
.equ CTX_starter_bg_w,               1136
.equ CTX_starter_bg_h,               1148
.equ CTX_lab_prof_chat_done,         1160
.equ CTX_lab_chosen_starter,         1164
.equ CTX_lab_intro_phase,            1168
.equ CTX_lab_intro_timer,            1172
.equ CTX_lab_intro_walk_steps_left,  1176
.equ CTX_starter_inspect_idx,        1180
.equ CTX_starter_btn_cursor,         1184
.equ CTX_ovw_dialog_queue,           1188
.equ CTX_ovw_dialog_speaker,         3236
.equ CTX_ovw_dialog_queue_count,     3268
.equ CTX_ovw_dialog_queue_idx,       3272
.equ CTX_ovw_dialog_on_complete,     3276
.equ CTX_casa_mae_hbm,               3280
.equ CTX_casa_mae_w,                 3284
.equ CTX_casa_mae_h,                 3288
.equ CTX_casa_mae_portrait_hbm,      3292
.equ CTX_casa_mae_portrait_w,        3296
.equ CTX_casa_mae_portrait_h,        3300
.equ CTX_casa_tree_large_hbm,        3304
.equ CTX_casa_tree_large_w,          3308
.equ CTX_casa_tree_large_h,          3312
.equ CTX_casa_floor_lamp_hbm,        3316
.equ CTX_casa_floor_lamp_w,          3320
.equ CTX_casa_floor_lamp_h,          3324
.equ CTX_quarto_wardrobe_portal_hbm, 3328
.equ CTX_quarto_wardrobe_portal_w,   3332
.equ CTX_quarto_wardrobe_portal_h,   3336
.equ CTX_caverna_giralolo_hbm,       3340
.equ CTX_caverna_giralolo_w,         3344
.equ CTX_caverna_giralolo_h,         3348
.equ CTX_cave_wardrobe_hbm,          3352
.equ CTX_cave_wardrobe_w,            3356
.equ CTX_cave_wardrobe_h,            3360
.equ CTX_cidade_store_door_hbm,      3364
.equ CTX_cidade_store_door_w,        3388
.equ CTX_cidade_store_door_h,        3412
.equ CTX_cidade_center_door_hbm,     3436
.equ CTX_cidade_center_door_w,       3460
.equ CTX_cidade_center_door_h,       3484
.equ CTX_cidade_fountain_hbm,        3508
.equ CTX_cidade_fountain_w,          3540
.equ CTX_cidade_fountain_h,          3572
.equ CTX_gym_leader_hbm,             3604
.equ CTX_gym_leader_w,               3608
.equ CTX_gym_leader_h,               3612
.equ CTX_gym_disciple_east_hbm,      3616
.equ CTX_gym_disciple_east_w,        3620
.equ CTX_gym_disciple_east_h,        3624
.equ CTX_gym_disciple_west_hbm,      3628
.equ CTX_gym_disciple_west_w,        3632
.equ CTX_gym_disciple_west_h,        3636
.equ CTX_gym_leader_portrait_hbm,    3640
.equ CTX_gym_leader_portrait_w,      3644
.equ CTX_gym_leader_portrait_h,      3648
.equ CTX_gym_disciple_portrait_hbm,  3652
.equ CTX_gym_disciple_portrait_w,    3656
.equ CTX_gym_disciple_portrait_h,    3660
.equ CTX_learn_stage,                3664
.equ CTX_learn_mon_idx,              3668
.equ CTX_learn_slot_cursor,          3672
.equ CTX_learn_move_cursor,          3676
.equ CTX_learn_msg,                  3680
.equ CTX_care_stats,                 3776
.equ CTX_care_mon_idx,               3848
.equ CTX_care_cursor,                3852
.equ CTX_care_anim_type,             3856
.equ CTX_care_anim_timer,            3860
.equ CTX_care_step_accum,            3864
.equ CTX_care_feedback,              3868
.equ CTX_stair_exit_steps_left,      3996
.equ CTX_stair_exit_dir,             4000
.equ CTX_player_gender,              4004
.equ CTX_player_walk_frame,          4008
.equ CTX_char_select_cursor,         4012
.equ CTX_player_moving,              4016
.equ CTX_player_screen_x,            4020
.equ CTX_player_screen_y,            4024
.equ CTX_player_start_tx,            4028
.equ CTX_player_start_ty,            4032
.equ CTX_player_target_tx,           4036
.equ CTX_player_target_ty,           4040
.equ CTX_move_step_frame,            4044
.equ CTX_max_step_frames,            4048
.equ CTX_walk_anim_cycle,            4052
.equ CTX_is_running,                 4056
.equ CTX_cam_x,                      4060
.equ CTX_cam_y,                      4064
.equ CTX_player_idle_sprites,        4068
.equ CTX_player_idle_w,              4100
.equ CTX_player_idle_h,              4132
.equ CTX_player_walk_sprites,        4164
.equ CTX_player_walk_w,              4420
.equ CTX_player_walk_h,              4676
.equ CTX_player_run_sprites,         4932
.equ CTX_player_run_w,               5188
.equ CTX_player_run_h,               5444
.equ CTX_portrait_gender,            5700
.equ CTX_portrait_w,                 5708
.equ CTX_portrait_h,                 5716
.equ CTX_front_sprites,              5724
.equ CTX_front_w,                    5788
.equ CTX_front_h,                    5852
.equ CTX_player,                     5916
.equ CTX_enemy,                      6648
.equ CTX_enemy_queue,                7380
.equ CTX_enemy_queue_count,          8844
.equ CTX_player_state,               8848
.equ CTX_is_wild,                    13576
.equ CTX_captured,                   13580
.equ CTX_fled,                       13584
.equ CTX_player_display_hp,          13588
.equ CTX_enemy_display_hp,           13592
.equ CTX_shake_timer,                13596
.equ CTX_shake_target,               13600
.equ CTX_fx_fire,                    13604
.equ CTX_fx_brasa,                   13704
.equ CTX_fx_brasa_rev,               13804
.equ CTX_fx_churrascada,             13904
.equ CTX_fx_churrascada_rev,         14004
.equ CTX_fx_water,                   14104
.equ CTX_fx_grass,                   14204
.equ CTX_fx_electric,                14304
.equ CTX_fx_physical,                14404
.equ CTX_anim_active,                14504
.equ CTX_anim_effect,                14508
.equ CTX_anim_target,                14512
.equ CTX_anim_frame,                 14516
.equ CTX_anim_tick,                  14520
.equ CTX_anim_total_frames,          14524
.equ CTX_bg_bitmap,                  14528
.equ CTX_bg_w,                       14532
.equ CTX_bg_h,                       14536
.equ CTX_bg_type,                    14540
.equ CTX_player_sprite,              14544
.equ CTX_player_sprite_w,            14548
.equ CTX_player_sprite_h,            14552
.equ CTX_enemy_sprite,               14556
.equ CTX_enemy_sprite_w,             14560
.equ CTX_enemy_sprite_h,             14564
.equ CTX_icon_sprites,               14568
.equ CTX_icon_w,                     14632
.equ CTX_icon_h,                     14696
.equ CTX_ui_bar_bitmap,              14760
.equ CTX_ui_bar_w,                   14764
.equ CTX_ui_bar_h,                   14768
.equ CTX_messages,                   14772
.equ CTX_message_count,              17204
.equ CTX_current_message_idx,        17208
.equ CTX_state,                      17212
.equ CTX_mouse_x,                    17216
.equ CTX_mouse_y,                    17220
.equ CTX_mouse_clicked,              17224
.equ CTX_mouse_active,               17228
.equ CTX_mouse_tracking,             17232
.equ CTX_hovered_move_idx,           17236
.equ CTX_hovered_bag_idx,            17240
.equ CTX_hovered_team_idx,           17244
.equ CTX_exit_target_mode,           17248
.equ CTX_release_confirm_idx,        17252
.equ CTX_release_msg,                17256
.equ CTX_title_cursor,               17384
.equ CTX_start_menu_cursor,          17388
.equ CTX_pokecenter_cursor,          17392
.equ CTX_team_menu_cursor,           17396
.equ CTX_team_lib_focus,             17400
.equ CTX_release_modal_cursor,       17404
.equ CTX_bag_ovw_cursor,             17408
.equ CTX_save_cursor,                17412
.equ CTX_exit_cursor,                17416
.equ CTX_battle_menu_cursor,         17420
.equ CTX_battle_over_timer,          17424
.equ CTX_map_transition_active,      17428
.equ CTX_map_transition_frame,       17432
.equ CTX_map_transition_dir,         17436
.equ CTX_battle_transition_pending,  17440
.equ CTX_pending_enemy1,             17444
.equ CTX_pending_enemy2,             18176
.equ CTX_pending_has_enemy2,         18908
.equ CTX_pending_bg,                 18912
.equ CTX_pending_is_wild,            18916
.equ CTX_pending_battle_tag,         18920
.equ CTX_capture_active,             18924
.equ CTX_capture_phase,              18928
.equ CTX_capture_timer,              18932
.equ CTX_capture_wobble_count,       18936
.equ CTX_capture_will_succeed,       18940
.equ CTX_capture_fail_reaction,      18944
.equ CTX_capture_enemy_hidden,       18948
.equ CTX_capture_sprites,            18952
.equ CTX_capture_w,                  18972
.equ CTX_capture_h,                  18992
.equ CTX_enemy_silhouette_black,     19012
.equ CTX_enemy_silhouette_cyan,      19016
.equ CTX_enemy_silhouette_red,       19020
.equ CTX_capture_shards,             19024
.equ CTX_capture_shard_count,        20176
.equ CTX_font_title,                 20180
.equ CTX_font_dialog,                20184
.equ CTX_font_move_name,             20188
.equ CTX_font_pokemon_name,          20192
.equ CTX_font_info,                  20196
.equ CTX_font_small_pixel,           20200
.equ CTX_font_tiny_pixel,            20204
.equ CTX_font_loaded,                20208
.equ CTX_title_cover_hbm,            20212
.equ CTX_title_cover_w,              20216
.equ CTX_title_cover_h,              20220
.equ CTX_title_notice_timer,         20224
.equ CTX_title_notice,               20228
.equ CTX_current_bgm,                20324
.equ CTX_frame_count,                20328
.equ CTX_TOTAL_SIZE,                 20332

# ------------------------------------------------------------------------------
# 7. Win32 / GDI / GDI+ / WinMM Constants & Struct Layouts
# ------------------------------------------------------------------------------

# GDI+ Flat API
.equ GP_STATUS_OK,                   0
.equ ImageLockModeRead,              1
.equ PixelFormat32bppPARGB,          0x000E200B

# Code Page (MultiByteToWideChar)
.equ CP_ACP,                         0
.equ CP_UTF8,                        65001

# Window Styles & ShowWindow
.equ WS_OVERLAPPED,                  0x00000000
.equ WS_CAPTION,                     0x00C00000
.equ WS_SYSMENU,                     0x00080000
.equ WS_MINIMIZEBOX,                 0x00020000
.equ WS_MAIN_FIXED,                  0x00CA0000  # WS_OVERLAPPED|WS_CAPTION|WS_SYSMENU|WS_MINIMIZEBOX
.equ CW_USEDEFAULT,                  0x80000000
.equ SW_SHOW,                        5
.equ IDC_ARROW,                      32512
.equ IDI_APPLICATION,                32512

# Window Messages & Input
.equ WM_DESTROY,                     0x0002
.equ WM_ACTIVATE,                    0x0006
.equ WM_KILLFOCUS,                   0x0008
.equ WM_QUIT,                        0x0012
.equ WM_KEYDOWN,                     0x0100
.equ WM_MOUSEMOVE,                   0x0200
.equ WM_LBUTTONDOWN,                 0x0201
.equ WM_LBUTTONUP,                   0x0202
.equ WM_RBUTTONUP,                   0x0205
.equ WM_MOUSELEAVE,                  0x02A3
.equ PM_REMOVE,                      1
.equ WA_INACTIVE,                    0
.equ TME_LEAVE,                      0x00000002

# Virtual Keys
.equ VK_BACK,                        0x08
.equ VK_TAB,                         0x09
.equ VK_RETURN,                      0x0D
.equ VK_SHIFT,                       0x10
.equ VK_ESCAPE,                      0x1B
.equ VK_SPACE,                       0x20
.equ VK_LEFT,                        0x25
.equ VK_UP,                          0x26
.equ VK_RIGHT,                       0x27
.equ VK_DOWN,                        0x28

# GDI / AlphaBlend / DIB / DrawText / Fonts
.equ AC_SRC_OVER,                    0x00
.equ AC_SRC_ALPHA,                   0x01
.equ BI_RGB,                         0
.equ DIB_RGB_COLORS,                 0
.equ SRCCOPY,                        0x00CC0020
.equ TRANSPARENT,                    1
.equ PS_SOLID,                       0
.equ NULL_BRUSH,                     5
.equ NULL_PEN,                       8
.equ COLORONCOLOR,                   3
.equ FR_PRIVATE,                     0x10

.equ DT_TOP,                         0x0000
.equ DT_LEFT,                        0x0000
.equ DT_CENTER,                      0x0001
.equ DT_RIGHT,                       0x0002
.equ DT_VCENTER,                     0x0004
.equ DT_WORDBREAK,                   0x0010
.equ DT_SINGLELINE,                  0x0020
.equ DT_NOPREFIX,                    0x0800
.equ DT_END_ELLIPSIS,                0x8000

.equ FW_NORMAL,                      400
.equ DEFAULT_CHARSET,                1
.equ OUT_DEFAULT_PRECIS,             0
.equ CLIP_DEFAULT_PRECIS,            0
.equ CLEARTYPE_QUALITY,              5
.equ NONANTIALIASED_QUALITY,         3
.equ DEFAULT_PITCH,                  0

# WinMM (waveOut)
.equ WAVE_FORMAT_PCM,                1
.equ WAVE_MAPPER,                    0xFFFFFFFF
.equ CALLBACK_EVENT,                 0x00050000
.equ MMSYSERR_NOERROR,               0
.equ WHDR_DONE,                      0x00000001

# File / CRT
.equ MAX_PATH,                       260
.equ SEEK_SET,                       0
.equ SEEK_END,                       2
.equ MOVEFILE_REPLACE_EXISTING,      0x00000001
.equ MOVEFILE_WRITE_THROUGH,         0x00000008

# GdiplusStartupInput (16 B)
.equ GDSI_GdiplusVersion,            0
.equ GDSI_DebugEventCallback,        4
.equ GDSI_SuppressBackgroundThread,  8
.equ GDSI_SuppressExternalCodecs,    12
.equ GDSI_SIZE,                      16

# GpRect / Gdiplus::Rect (16 B)
.equ GPRECT_X,                       0
.equ GPRECT_Y,                       4
.equ GPRECT_Width,                   8
.equ GPRECT_Height,                  12
.equ GPRECT_SIZE,                    16

# BitmapData (24 B)
.equ BMPDATA_Width,                  0
.equ BMPDATA_Height,                 4
.equ BMPDATA_Stride,                 8
.equ BMPDATA_PixelFormat,            12
.equ BMPDATA_Scan0,                  16
.equ BMPDATA_Reserved,               20
.equ BMPDATA_SIZE,                   24

# BITMAPINFOHEADER (40 B) / BITMAPINFO (44 B)
.equ BMIH_biSize,                    0
.equ BMIH_biWidth,                   4
.equ BMIH_biHeight,                  8
.equ BMIH_biPlanes,                  12  # WORD (2 B)
.equ BMIH_biBitCount,                14  # WORD (2 B)
.equ BMIH_biCompression,             16
.equ BMIH_SIZE,                      40
.equ BMI_SIZE,                       44

# BITMAP (24 B) & DIBSECTION (84 B)
.equ BM_bmType,                      0
.equ BM_bmWidth,                     4
.equ BM_bmHeight,                    8
.equ BM_bmWidthBytes,                12
.equ BM_bmBitsPixel,                 18  # WORD (2 B)
.equ BM_bmBits,                      20
.equ BM_SIZE,                        24
.equ DIB_dsBm,                       0
.equ DIB_dsBmih,                     24
.equ DIB_SIZE,                       84

# BLENDFUNCTION (4 B packed)
.equ BF_BlendOp,                     0   # BYTE
.equ BF_BlendFlags,                  1   # BYTE
.equ BF_SourceConstantAlpha,         2   # BYTE
.equ BF_AlphaFormat,                 3   # BYTE
.equ BF_SIZE,                        4

# WNDCLASSA (40 B)
.equ WC_style,                       0
.equ WC_lpfnWndProc,                 4
.equ WC_hInstance,                   16
.equ WC_hIcon,                       20
.equ WC_hCursor,                     24
.equ WC_lpszClassName,               36
.equ WC_SIZE,                        40

# MSG (28 B)
.equ MSG_hwnd,                       0
.equ MSG_message,                    4
.equ MSG_wParam,                     8
.equ MSG_lParam,                     12
.equ MSG_time,                       16
.equ MSG_pt,                         20  # POINT (8 B)
.equ MSG_SIZE,                       28

# RECT (16 B) & POINT (8 B)
.equ RECT_left,                      0
.equ RECT_top,                       4
.equ RECT_right,                     8
.equ RECT_bottom,                    12
.equ RECT_SIZE,                      16
.equ POINT_SIZE,                     8

# TRACKMOUSEEVENT (16 B)
.equ TME_cbSize,                     0
.equ TME_dwFlags,                    4
.equ TME_hwndTrack,                  8
.equ TME_dwHoverTime,                12
.equ TME_SIZE,                       16

# WAVEFORMATEX (18 B)
.equ WFX_wFormatTag,                 0   # WORD
.equ WFX_nChannels,                  2   # WORD
.equ WFX_nSamplesPerSec,             4   # DWORD
.equ WFX_nAvgBytesPerSec,            8   # DWORD
.equ WFX_nBlockAlign,                12  # WORD
.equ WFX_wBitsPerSample,             14  # WORD
.equ WFX_cbSize,                     16  # WORD
.equ WFX_SIZE,                       18

# WAVEHDR (32 B)
.equ WHDR_lpData,                    0
.equ WHDR_dwBufferLength,            4
.equ WHDR_dwBytesRecorded,           8
.equ WHDR_dwUser,                    12
.equ WHDR_dwFlags,                   16
.equ WHDR_dwLoops,                   20
.equ WHDR_lpNext,                    24
.equ WHDR_reserved,                  28
.equ WHDR_SIZE,                      32

# CRITICAL_SECTION (24 B)
.equ CS_SIZE,                        24
