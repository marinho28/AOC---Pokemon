# ==================== INDICE DE BLOCOS: audio.s ====================
# Modulo: Motor de Audio Multithread (Mixer Polifonico 8 Vozes waveOut + BGM via MCI + Parser WAV)
# Navegacao rapida: cada intervalo abaixo aponta o bloco responsavel no codigo.
# ------------------------------------------------------------------------------
#  Linhas   131 a   198 | _get_exe_rel_path: Resolve caminho absoluto de arquivos de audio relativo a pasta do executavel
#  Linhas   200 a   494 | _load_wav_pcm_mono16: Parser binario de arquivo WAV (cabecalho RIFF/fmt/data) carregando PCM 16-bit mono na memoria
#  Linhas   496 a   621 | _audio_engine_init: Inicializa motor de audio: CriticalSection, pre-carrega SFX, abre waveOut e cria thread do mixer
#  Linhas   623 a   649 | _bgm_stop: Interrompe a musica de fundo (BGM) atual via comandos MCI do Windows
#  Linhas   651 a   767 | _bgm_play: Carrega e toca musica de fundo em loop via mciSendStringA com controle de volume
#  Linhas   769 a   805 | _update_bgm_for_current_mode: Troca automaticamente a trilha sonora conforme o mapa ou modo (Titulo, Vila, Caverna, Batalha)
#  Linhas   807 a   899 | _audio_engine_shutdown: Encerra thread do mixer, fecha dispositivo waveOut, libera buffers WAV e destroi CriticalSection
#  Linhas   901 a   953 | _play_sfx: Dispara efeito sonoro polifonico (ate 8 vozes simultaneas) protegido por EnterCriticalSection
# ==================== FIM DO INDICE ====================

.intel_syntax noprefix
.include "lolomon_defs.inc"

# ==============================================================================
# audio.s — Native Win32 Audio Engine (Polyphonic waveOut SFX Mixer + MCI BGM)
# Target: mingw32 (32-bit IA-32, GNU as, .intel_syntax noprefix)
# ==============================================================================

.globl _get_exe_rel_path
.globl _load_wav_pcm_mono16
.globl _audio_engine_init
.globl _audio_engine_shutdown
.globl _play_sfx
.globl _bgm_stop
.globl _bgm_play
.globl _update_bgm_for_current_mode

# ==============================================================================
# Read-Only Data
# ==============================================================================
.section .rdata,"dr"

fmt_s_s:
    .asciz "%s%s"
fmt_s:
    .asciz "%s"
mode_rb:
    .asciz "rb"

sfx_path_click:
    .asciz "assets/audio/sfx_click.wav"
sfx_path_hit_normal:
    .asciz "assets/audio/sfx_hit_normal.wav"
sfx_path_hit_crit:
    .asciz "assets/audio/sfx_hit_crit.wav"
sfx_path_hit_weak:
    .asciz "assets/audio/sfx_hit_weak.wav"
sfx_path_hit_super:
    .asciz "assets/audio/sfx_hit_super.wav"
sfx_path_door:
    .asciz "assets/audio/sfx_door.wav"
sfx_path_step_l:
    .asciz "assets/audio/sfx_step_l.wav"
sfx_path_step_r:
    .asciz "assets/audio/sfx_step_r.wav"
sfx_path_capture_success:
    .asciz "assets/audio/sfx_capture_success.wav"

.balign 4
sfx_path_table:
    .long sfx_path_click
    .long sfx_path_hit_normal
    .long sfx_path_hit_crit
    .long sfx_path_hit_weak
    .long sfx_path_hit_super
    .long sfx_path_door
    .long sfx_path_step_l
    .long sfx_path_step_r
    .long sfx_path_capture_success

mci_stop:
    .asciz "stop bgm_cur"
mci_close:
    .asciz "close bgm_cur"
bgm_path_title:
    .asciz "assets\\audio\\bgm_title.wav"
bgm_path_overworld:
    .asciz "assets\\audio\\bgm_overworld.wav"
bgm_path_battle:
    .asciz "assets\\audio\\bgm_battle.mp3"
fmt_mci_open:
    .asciz "open \"%s\" type mpegvideo alias bgm_cur"
fmt_mci_vol:
    .asciz "setaudio bgm_cur volume to %d"
mci_play_repeat:
    .asciz "play bgm_cur repeat"

# ==============================================================================
# Uninitialized Data (.bss)
# ==============================================================================
.section .bss
.balign 4

g_sfx_pcm:
    .space SFX_COUNT * 4
g_sfx_len:
    .space SFX_COUNT * 4
g_sfx_voices:
    .space AUDIO_MAX_VOICES * SFXV_SIZE
g_hwo:
    .space 4
g_whdr:
    .space AUDIO_NUM_BUFS * WHDR_SIZE
g_mix_buf:
    .space AUDIO_NUM_BUFS * AUDIO_BUF_FRAMES * 2
g_audio_event:
    .space 4
g_audio_thread:
    .space 4
g_audio_cs:
    .space CS_SIZE
g_audio_running:
    .space 4

# ==============================================================================
# Code (.text)
# ==============================================================================
.section .text

# ------------------------------------------------------------------------------
# void get_exe_rel_path(const char* rel, char* out, size_t out_sz)
#   [ebp+8]  = rel
#   [ebp+12] = out
#   [ebp+16] = out_sz
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _get_exe_rel_path] Resolve caminho absoluto de arquivos de audio relativo a pasta do executavel
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_get_exe_rel_path:
    push ebp
    mov ebp, esp
    sub esp, 264                        # [ebp-264]: char exe_path[MAX_PATH]

    push MAX_PATH
    lea eax, [ebp-264]
    push eax
    push 0
    call _GetModuleFileNameA@12

    test eax, eax
    jz .L_erp_fallback
    cmp eax, MAX_PATH
    jae .L_erp_fallback

    push 0x5C                           # '\\'
    lea eax, [ebp-264]
    push eax
    call _strrchr
    add esp, 8
    test eax, eax
    jnz .L_erp_trim

    push 0x2F                           # '/'
    lea eax, [ebp-264]
    push eax
    call _strrchr
    add esp, 8
    test eax, eax
    jz .L_erp_join

.L_erp_trim:
    mov byte ptr [eax+1], 0

.L_erp_join:
    push dword ptr [ebp+8]              # rel
    lea eax, [ebp-264]
    push eax                            # exe_path
    push offset fmt_s_s
    push dword ptr [ebp+16]             # out_sz
    push dword ptr [ebp+12]             # out
    call _snprintf
    add esp, 20
    jmp .L_erp_done

.L_erp_fallback:
    push dword ptr [ebp+8]              # rel
    push offset fmt_s
    push dword ptr [ebp+16]             # out_sz
    push dword ptr [ebp+12]             # out
    call _snprintf
    add esp, 16

.L_erp_done:
    mov esp, ebp
    pop ebp
    ret

# ------------------------------------------------------------------------------
# int load_wav_pcm_mono16(const char* rel_path, int16_t** out_pcm, int* out_len)
#   [ebp+8]  = rel_path
#   [ebp+12] = out_pcm
#   [ebp+16] = out_len
#   returns 1 on success, 0 on failure
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _load_wav_pcm_mono16] Parser binario de arquivo WAV (cabecalho RIFF/fmt/data) carregando PCM 16-bit mono na memoria
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_load_wav_pcm_mono16:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 264                        # [ebp-276]: char full[MAX_PATH]

    mov eax, dword ptr [ebp+12]
    mov dword ptr [eax], 0
    mov eax, dword ptr [ebp+16]
    mov dword ptr [eax], 0

    push MAX_PATH
    lea eax, [ebp-276]
    push eax
    push dword ptr [ebp+8]
    call _get_exe_rel_path
    add esp, 12

    push offset mode_rb
    lea eax, [ebp-276]
    push eax
    call _fopen
    add esp, 8
    test eax, eax
    jnz .L_wav_opened

    push offset mode_rb
    push dword ptr [ebp+8]
    call _fopen
    add esp, 8
    test eax, eax
    jz .L_wav_ret0

.L_wav_opened:
    mov ebx, eax                        # ebx = FILE* f

    push SEEK_END
    push 0
    push ebx
    call _fseek
    add esp, 12
    test eax, eax
    jnz .L_wav_close_ret0

    push ebx
    call _ftell
    add esp, 4
    cmp eax, 44
    jle .L_wav_close_ret0
    mov esi, eax                        # esi = long sz

    push SEEK_SET
    push 0
    push ebx
    call _fseek
    add esp, 12

    push esi
    call _malloc
    add esp, 4
    test eax, eax
    jz .L_wav_close_ret0
    mov edi, eax                        # edi = unsigned char* raw

    push ebx
    push esi
    push 1
    push edi
    call _fread
    add esp, 16
    cmp eax, esi
    jne .L_wav_free_close_ret0

    push ebx
    call _fclose
    add esp, 4

    # Validate "RIFF" (0x46464952) and "WAVE" (0x45564157)
    cmp dword ptr [edi], 0x46464952
    jne .L_wav_free_ret0
    cmp dword ptr [edi+8], 0x45564157
    jne .L_wav_free_ret0

    mov ebx, 12                         # ebx = long pos
.L_wav_chunk_loop:
    lea eax, [ebx+8]
    cmp eax, esi
    jg .L_wav_free_ret0

    mov ecx, dword ptr [edi+ebx+4]      # ecx = uint32_t csz
    cmp dword ptr [edi+ebx], 0x61746164 # "data"
    jne .L_wav_next_chunk

    lea eax, [ebx+8]
    add eax, ecx
    cmp eax, esi
    jg .L_wav_next_chunk

    shr ecx, 1                          # ecx = int samples = csz / 2
    lea eax, [ecx*2]                    # eax = samples * sizeof(int16_t)
    push ecx                            # save samples
    push eax                            # save byte_len
    push eax
    call _malloc
    add esp, 4
    pop edx                             # edx = byte_len
    pop ecx                             # ecx = samples
    test eax, eax
    jz .L_wav_free_ret0

    push eax                            # save pcm
    push ecx                            # save samples
    push edx                            # byte_len
    lea edx, [edi+ebx+8]                # raw + pos + 8
    push edx
    push eax                            # pcm
    call _memcpy
    add esp, 12
    pop ecx                             # ecx = samples
    pop eax                             # eax = pcm

    mov edx, dword ptr [ebp+12]
    mov dword ptr [edx], eax            # *out_pcm = pcm
    mov edx, dword ptr [ebp+16]
    mov dword ptr [edx], ecx            # *out_len = samples

    push edi
    call _free
    add esp, 4
    mov eax, 1
    jmp .L_wav_ret

.L_wav_next_chunk:
    mov eax, ecx
    and eax, 1
    add ebx, 8
    add ebx, ecx
    add ebx, eax
    jmp .L_wav_chunk_loop

.L_wav_free_close_ret0:
    push edi
    call _free
    add esp, 4
.L_wav_close_ret0:
    push ebx
    call _fclose
    add esp, 4
.L_wav_ret0:
    xor eax, eax
    jmp .L_wav_ret

.L_wav_free_ret0:
    push edi
    call _free
    add esp, 4
    xor eax, eax

.L_wav_ret:
    add esp, 264
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# static void fill_mix_buffer(int16_t* dst)
#   [ebp+8] = dst
# ------------------------------------------------------------------------------
fill_mix_buffer:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 4                          # [ebp-16]: remaining sample count

    push offset g_audio_cs
    call _EnterCriticalSection@4

    mov edi, dword ptr [ebp+8]          # edi = dst
    mov dword ptr [ebp-16], AUDIO_BUF_FRAMES

.L_fmb_sample_loop:
    xor ecx, ecx                        # ecx = int acc = 0
    mov ebx, offset g_sfx_voices
    mov esi, AUDIO_MAX_VOICES

.L_fmb_voice_loop:
    cmp dword ptr [ebx + SFXV_ACTIVE], 0
    je .L_fmb_voice_next

    mov eax, dword ptr [ebx + SFXV_POS]
    mov edx, dword ptr [ebx + SFXV_DATA]
    movsx edx, word ptr [edx + eax*2]
    add ecx, edx
    inc eax
    mov dword ptr [ebx + SFXV_POS], eax
    cmp eax, dword ptr [ebx + SFXV_LEN]
    jl .L_fmb_voice_next
    mov dword ptr [ebx + SFXV_ACTIVE], 0

.L_fmb_voice_next:
    add ebx, SFXV_SIZE
    dec esi
    jnz .L_fmb_voice_loop

    cmp ecx, 32767
    jle .L_fmb_chk_min
    mov ecx, 32767
    jmp .L_fmb_store

.L_fmb_chk_min:
    cmp ecx, -32768
    jge .L_fmb_store
    mov ecx, -32768

.L_fmb_store:
    mov word ptr [edi], cx
    add edi, 2
    dec dword ptr [ebp-16]
    jnz .L_fmb_sample_loop

    push offset g_audio_cs
    call _LeaveCriticalSection@4

    add esp, 4
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# static DWORD WINAPI audio_mixer_thread(LPVOID param)  [stdcall -> ret 4]
# ------------------------------------------------------------------------------
audio_mixer_thread:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi

.L_amt_while:
    cmp dword ptr [g_audio_running], 0
    je .L_amt_exit

    push 20
    push dword ptr [g_audio_event]
    call _WaitForSingleObject@8

    cmp dword ptr [g_audio_running], 0
    je .L_amt_exit

    xor ebx, ebx                        # i = 0
    mov esi, offset g_whdr
    mov edi, offset g_mix_buf

.L_amt_for:
    test dword ptr [esi + WHDR_dwFlags], WHDR_DONE
    jz .L_amt_next

    push edi
    call fill_mix_buffer
    add esp, 4

    push WHDR_SIZE
    push esi
    push dword ptr [g_hwo]
    call _waveOutWrite@12

.L_amt_next:
    add esi, WHDR_SIZE
    add edi, AUDIO_BUF_FRAMES * 2
    inc ebx
    cmp ebx, AUDIO_NUM_BUFS
    jl .L_amt_for
    jmp .L_amt_while

.L_amt_exit:
    xor eax, eax
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret 4

# ------------------------------------------------------------------------------
# void audio_engine_init(void)
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _audio_engine_init] Inicializa motor de audio: CriticalSection, pre-carrega SFX, abre waveOut e cria thread do mixer
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_audio_engine_init:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 24                         # [ebp-36]: WAVEFORMATEX wfx (18 B)

    push offset g_audio_cs
    call _InitializeCriticalSection@4

    push AUDIO_MAX_VOICES * SFXV_SIZE
    push 0
    push offset g_sfx_voices
    call _memset
    add esp, 12

    # Load all 9 SFX WAVs (SFX_CLICK..SFX_CAPTURE_SUCCESS = 1..9)
    mov ebx, 1
.L_aei_load_loop:
    lea eax, [g_sfx_len + ebx*4]
    push eax
    lea eax, [g_sfx_pcm + ebx*4]
    push eax
    mov eax, dword ptr [sfx_path_table + ebx*4 - 4]
    push eax
    call _load_wav_pcm_mono16
    add esp, 12

    inc ebx
    cmp ebx, SFX_COUNT
    jl .L_aei_load_loop

    # Configure WAVEFORMATEX (44100 Hz, 16-bit, mono PCM)
    push WFX_SIZE
    push 0
    lea eax, [ebp-36]
    push eax
    call _memset
    add esp, 12

    mov word ptr  [ebp-36 + WFX_wFormatTag],      WAVE_FORMAT_PCM
    mov word ptr  [ebp-36 + WFX_nChannels],       1
    mov dword ptr [ebp-36 + WFX_nSamplesPerSec],  AUDIO_SR
    mov word ptr  [ebp-36 + WFX_wBitsPerSample],  16
    mov word ptr  [ebp-36 + WFX_nBlockAlign],     2
    mov dword ptr [ebp-36 + WFX_nAvgBytesPerSec], AUDIO_SR * 2

    push 0
    push 0
    push 0
    push 0
    call _CreateEventA@16
    mov dword ptr [g_audio_event], eax

    push CALLBACK_EVENT
    push 0
    push eax                            # g_audio_event
    lea eax, [ebp-36]                   # &wfx
    push eax
    push WAVE_MAPPER
    push offset g_hwo
    call _waveOutOpen@24
    cmp eax, MMSYSERR_NOERROR
    jne .L_aei_done

    mov dword ptr [g_audio_running], 1

    xor ebx, ebx
    mov esi, offset g_whdr
    mov edi, offset g_mix_buf

.L_aei_prep_loop:
    push AUDIO_BUF_FRAMES * 2
    push 0
    push edi
    call _memset
    add esp, 12

    push WHDR_SIZE
    push 0
    push esi
    call _memset
    add esp, 12

    mov dword ptr [esi + WHDR_lpData], edi
    mov dword ptr [esi + WHDR_dwBufferLength], AUDIO_BUF_FRAMES * 2

    push WHDR_SIZE
    push esi
    push dword ptr [g_hwo]
    call _waveOutPrepareHeader@12

    push WHDR_SIZE
    push esi
    push dword ptr [g_hwo]
    call _waveOutWrite@12

    add esi, WHDR_SIZE
    add edi, AUDIO_BUF_FRAMES * 2
    inc ebx
    cmp ebx, AUDIO_NUM_BUFS
    jl .L_aei_prep_loop

    push 0
    push 0
    push 0
    push offset audio_mixer_thread
    push 0
    push 0
    call _CreateThread@24
    mov dword ptr [g_audio_thread], eax

.L_aei_done:
    add esp, 24
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# void bgm_stop(void)
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _bgm_stop] Interrompe a musica de fundo (BGM) atual via comandos MCI do Windows
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_bgm_stop:
    push ebp
    mov ebp, esp

    push 0
    push 0
    push 0
    push offset mci_stop
    call _mciSendStringA@16

    push 0
    push 0
    push 0
    push offset mci_close
    call _mciSendStringA@16

    mov dword ptr [_g_ctx + CTX_current_bgm], BGM_NONE

    pop ebp
    ret

# ------------------------------------------------------------------------------
# void bgm_play(int bgm_id)
#   [ebp+8] = id
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _bgm_play] Carrega e toca musica de fundo em loop via mciSendStringA com controle de volume
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_bgm_play:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 620                        # [ebp-276]: full[260], [ebp-632]: cmd[356]

    mov ebx, dword ptr [ebp+8]
    cmp ebx, dword ptr [_g_ctx + CTX_current_bgm]
    je .L_bp_done

    call _bgm_stop

    cmp ebx, BGM_NONE
    je .L_bp_done

    cmp ebx, BGM_TITLE
    jne .L_bp_chk_ovw
    mov esi, offset bgm_path_title
    mov edi, 640
    jmp .L_bp_have_track

.L_bp_chk_ovw:
    cmp ebx, BGM_OVERWORLD
    jne .L_bp_chk_battle
    mov esi, offset bgm_path_overworld
    mov edi, 700
    jmp .L_bp_have_track

.L_bp_chk_battle:
    cmp ebx, BGM_BATTLE
    jne .L_bp_done
    mov esi, offset bgm_path_battle
    mov edi, 480

.L_bp_have_track:
    push MAX_PATH
    lea eax, [ebp-276]
    push eax
    push esi
    call _get_exe_rel_path
    add esp, 12

    lea eax, [ebp-276]
    push eax
    push offset fmt_mci_open
    push MAX_PATH + 96
    lea eax, [ebp-632]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp-632]
    push eax
    call _mciSendStringA@16
    test eax, eax
    jz .L_bp_opened

    # Fallback to relative path
    push esi
    push offset fmt_mci_open
    push MAX_PATH + 96
    lea eax, [ebp-632]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp-632]
    push eax
    call _mciSendStringA@16
    test eax, eax
    jnz .L_bp_done

.L_bp_opened:
    push edi                            # vol
    push offset fmt_mci_vol
    push MAX_PATH + 96
    lea eax, [ebp-632]
    push eax
    call _snprintf
    add esp, 16

    push 0
    push 0
    push 0
    lea eax, [ebp-632]
    push eax
    call _mciSendStringA@16

    push 0
    push 0
    push 0
    push offset mci_play_repeat
    call _mciSendStringA@16

    mov dword ptr [_g_ctx + CTX_current_bgm], ebx

.L_bp_done:
    add esp, 620
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# void update_bgm_for_current_mode(void)
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _update_bgm_for_current_mode] Troca automaticamente a trilha sonora conforme o mapa ou modo (Titulo, Vila, Caverna, Batalha)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_update_bgm_for_current_mode:
    push ebp
    mov ebp, esp

    mov eax, dword ptr [_g_ctx + CTX_app_mode]
    cmp eax, APP_MODE_BATTLE
    jne .L_ubm_chk_title
    mov ecx, BGM_BATTLE
    jmp .L_ubm_apply

.L_ubm_chk_title:
    cmp eax, APP_MODE_TITLE
    je .L_ubm_title
    cmp eax, APP_MODE_CHARACTER_SELECT
    je .L_ubm_title
    mov ecx, BGM_OVERWORLD
    jmp .L_ubm_apply

.L_ubm_title:
    mov ecx, BGM_TITLE

.L_ubm_apply:
    cmp ecx, dword ptr [_g_ctx + CTX_current_bgm]
    je .L_ubm_done
    push ecx
    call _bgm_play
    add esp, 4

.L_ubm_done:
    pop ebp
    ret

# ------------------------------------------------------------------------------
# void audio_engine_shutdown(void)
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _audio_engine_shutdown] Encerra thread do mixer, fecha dispositivo waveOut, libera buffers WAV e destroi CriticalSection
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_audio_engine_shutdown:
    push ebp
    mov ebp, esp
    push ebx
    push esi

    call _bgm_stop

    cmp dword ptr [g_audio_running], 0
    je .L_aes_hwo

    mov dword ptr [g_audio_running], 0

    mov eax, dword ptr [g_audio_event]
    test eax, eax
    jz .L_aes_thread
    push eax
    call _SetEvent@4

.L_aes_thread:
    mov eax, dword ptr [g_audio_thread]
    test eax, eax
    jz .L_aes_hwo
    push 500
    push eax
    call _WaitForSingleObject@8
    push dword ptr [g_audio_thread]
    call _CloseHandle@4
    mov dword ptr [g_audio_thread], 0

.L_aes_hwo:
    mov eax, dword ptr [g_hwo]
    test eax, eax
    jz .L_aes_event

    push eax
    call _waveOutReset@4

    xor ebx, ebx
    mov esi, offset g_whdr
.L_aes_unprep_loop:
    push WHDR_SIZE
    push esi
    push dword ptr [g_hwo]
    call _waveOutUnprepareHeader@12
    add esi, WHDR_SIZE
    inc ebx
    cmp ebx, AUDIO_NUM_BUFS
    jl .L_aes_unprep_loop

    push dword ptr [g_hwo]
    call _waveOutClose@4
    mov dword ptr [g_hwo], 0

.L_aes_event:
    mov eax, dword ptr [g_audio_event]
    test eax, eax
    jz .L_aes_cs
    push eax
    call _CloseHandle@4
    mov dword ptr [g_audio_event], 0

.L_aes_cs:
    push offset g_audio_cs
    call _DeleteCriticalSection@4

    mov ebx, 1
.L_aes_free_loop:
    mov eax, dword ptr [g_sfx_pcm + ebx*4]
    test eax, eax
    jz .L_aes_free_next
    push eax
    call _free
    add esp, 4
    mov dword ptr [g_sfx_pcm + ebx*4], 0
    mov dword ptr [g_sfx_len + ebx*4], 0

.L_aes_free_next:
    inc ebx
    cmp ebx, SFX_COUNT
    jl .L_aes_free_loop

    pop esi
    pop ebx
    pop ebp
    ret

# ------------------------------------------------------------------------------
# void play_sfx(int sfx_id)
#   [ebp+8] = id
# ------------------------------------------------------------------------------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# [BLOCO: _play_sfx] Dispara efeito sonoro polifonico (ate 8 vozes simultaneas) protegido por EnterCriticalSection
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
_play_sfx:
    push ebp
    mov ebp, esp
    push ebx
    push esi

    mov ebx, dword ptr [ebp+8]
    cmp ebx, SFX_NONE
    jle .L_psfx_done
    cmp ebx, SFX_COUNT
    jge .L_psfx_done

    cmp dword ptr [g_sfx_pcm + ebx*4], 0
    je .L_psfx_done
    cmp dword ptr [g_sfx_len + ebx*4], 0
    jle .L_psfx_done
    cmp dword ptr [g_audio_running], 0
    je .L_psfx_done

    push offset g_audio_cs
    call _EnterCriticalSection@4

    xor ecx, ecx
    mov esi, offset g_sfx_voices
.L_psfx_find_loop:
    cmp dword ptr [esi + SFXV_ACTIVE], 0
    je .L_psfx_found
    add esi, SFXV_SIZE
    inc ecx
    cmp ecx, AUDIO_MAX_VOICES
    jl .L_psfx_find_loop

    # All 8 voices busy: steal slot 0
    mov esi, offset g_sfx_voices

.L_psfx_found:
    mov eax, dword ptr [g_sfx_pcm + ebx*4]
    mov dword ptr [esi + SFXV_DATA], eax
    mov eax, dword ptr [g_sfx_len + ebx*4]
    mov dword ptr [esi + SFXV_LEN], eax
    mov dword ptr [esi + SFXV_POS], 0
    mov dword ptr [esi + SFXV_ACTIVE], 1

    push offset g_audio_cs
    call _LeaveCriticalSection@4

.L_psfx_done:
    pop esi
    pop ebx
    pop ebp
    ret
