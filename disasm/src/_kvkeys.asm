; ============================================================================
; _kvkeys.asm — схема управления как в King's Valley 1.0 (kvalley-v06c, ветка 3p)
;   курсоры + пробел, джойстик в порту 0Eh и джойстик «П» (ППИ2, порт 06h) — склейка AND;
;   ПРОБЕЛ / огонь на титуле и в демо — старт «1P» (клавиша «3»: режим клавиатуры,
;     джойстики подмешаны в буфер клавиатуры, поэтому работают оба);
;   ВК — пауза (логика и звук стоят), АР2 во время паузы — выход на титул (как конец игры);
;   F1+F3 на титуле и в демо — старт с читом: жизни не убывают, N — следующий экран,
;     L — следующая стадия;
;   УС — музыка вкл/выкл, эффекты звучат всегда. Чип (AY / ВИ53) — проба на старте.
; Клавиши читаются из буфера скана ISR (0x0E5A+, active-low): ВК = ряд 0 бит 2,
; АР2 = ряд 1 бит 2; УС — порт 01h бит 6 (верх порта C ППИ1, читается в режиме 8Ah).
; ============================================================================

; --- УС: читается в скане клавиатуры ISR, пока ППИ1 ещё в режиме 8Ah ---
kv_us:
	in a, (0x01)
	ld (kv_usraw), a
	ld a, 0x88		; вытесненное: ППИ1 обратно (B — выход)
	out (0x00), a
	ret

; --- оба джойстика, active-high (1 = нажато). Клоббер: только A ---
joy_rd:
	push bc
	in a, (0x06)		; «П» (ППИ2 порт B)
	ld b, a
	in a, (0x0e)		; штатный порт джойстика
	and b
	cpl
	pop bc
	ret

; --- хвост ISR (вместо call vec_irq_snd): клавиши ВК/АР2/УС, пауза, звук ---
kv_frame:
	ld a, (kv_inited)
	or a
	jp nz, kvf_keys
	inc a
	ld (kv_inited), a
	ld a, 0x93		; ППИ2: A, B, низ C — вход, верх C — выход (как KV)
	out (0x04), a
	ld a, 0x9f		; выбор устройства «П»
	out (0x05), a
kvf_keys:
	ld a, (0x0e5b)		; ряд 1: АР2 = бит 2 -> 0x08
	rlca
	or 0xff-0x08
	ld b, a
	ld a, (0x0e5a)		; ряд 0: ВК = бит 2
	or 0xff-0x04
	and b
	ld b, a
	ld a, (kv_usraw)	; УС = 0x40
	or 0xff-0x40
	and b
	cpl
	ld b, a			; B = нажато сейчас
	ld hl, kv_prev
	ld a, (hl)
	cpl
	and b
	ld (hl), b
	ld c, a			; C = свежие нажатия
	and 0x40		; --- УС: музыка вкл/выкл ---
	jp z, kvf_pz
	inc hl			; kv_mus (сразу за kv_prev)
	ld a, (hl)
	xor 1
	ld (hl), a
	call nz, kv_mute	; выключили: погасить звучащие ноты музыки сразу
kvf_pz:
	ld a, c			; --- ВК: пауза ---
	and 0x04
	jp z, kvf_st
	ld hl, kv_pause
	ld a, (hl)
	xor 1
	ld (hl), a
	jp z, kvf_res
	call vec_snd_hush	; вход: тишина (плеер стоит, нота тянулась бы)
	jp kvf_st
kvf_res:
	call vec_snd_apply	; выход: поднять выбранный источник
kvf_st:
	ld a, (kv_pause)
	or a
	jp z, kvf_run
	ld a, c			; пауза: АР2 — выход на титул (делает xs_main между шагами)
	and 0x08
	ret z
	ld (kv_quit), a
	ret
kvf_run:
	call fr_poll		; звук кадра (с догоном потерянного прерывания) + джойстик
	ld a, (0x1400)		; титул и демо (шаг < 8): пробел = «3», старт 1P
	cp 8
	jp nc, kvf_n		; игра: чит, N — следующий экран
	ld a, (0x0e5b)		; ряд 1: F1 = бит 3, F3 = бит 5; вместе — старт с читом
	and 0x28
	ld (kv_cheat), a	; 0 = чит; обычный старт его снимает
	jp z, kvf_go
	ld a, (0x0e61)		; ряд 7: пробел = бит 7
	add a, a
	jp nc, kvf_go
	ret

; --- запись данных AY (вместо vec_wrdat в 0x1080): музыка выкл -> громкость 0 ---
; Канал музыки — бит 7 в SoundCHn+2 (0x1412/0x141C/0x1426: формат нот). Громкость
; канала n — регистр 8+n. A и флаги сохраняются, как у штатного out/ret.
kv_wrdat:
	push af
	ld a, (kv_mus)
	or a
	jp z, kwd_go
	ld a, (vec_reg)
	and 0x0f
	sub 8
	jp c, kwd_go
	cp 3
	jp nc, kwd_go
	push hl
	push bc
	ld hl, 0x1412
	ld bc, 10
kwd_ch:
	or a
	jp z, kwd_t
	add hl, bc
	dec a
	jp kwd_ch
kwd_t:
	ld a, (hl)
	pop bc
	pop hl
	and 0x80
	jp z, kwd_go
	xor a
	call vec_wrdat
	pop af
	ret
kwd_go:
	pop af
	jp vec_wrdat

; --- погасить громкость каналов, где сейчас музыка ---
kv_mute:
	push bc
	ld hl, 0x1412
	ld b, 8
kvm_l:
	ld a, (hl)
	and 0x80
	jp z, kvm_n
	ld a, b
	call vec_wrreg
	xor a
	call vec_wrdat
kvm_n:
	ld de, 10
	add hl, de
	inc b
	ld a, b
	cp 11
	jp c, kvm_l
	pop bc
	ret

; --- выход на титул (из xs_main, между шагами): как ML_14 в конце игры ---
kv_quit_do:
	di
	xor a
	ld (kv_quit), a
	ld (kv_pause), a
	ld (0x1412), a		; каналы звука свободны
	ld (0x141c), a
	ld (0x1426), a
	ld (0x140c), a
	ld (0x140f), a
	ld (0x1400), a		; MainLoopStepCounter = 0 -> Konami
	ld a, 0x50
	ld (0x1404), a		; _ml_delay
	ld (0x140b), a		; RequireClear: ML_1 сначала гасит экран
	ld hl, 0x1402		; g_Flags: снять «идёт игра»
	ld a, (hl)
	and 0xbf
	ld (hl), a
	ld b, 8			; громкости в зеркале и в чипе — 0
kvq_v:
	ld a, b
	call vec_wrreg
	xor a
	call vec_wrdat
	inc b
	ld a, b
	cp 11
	jp c, kvq_v
	call vec_snd_apply
	ei
	ret

kv_inited:	db 0
kv_usraw:	db 0xff
kv_prev:	db 0
kv_mus:		db 0		; 1 = музыка выключена
kv_pause:	db 0
kv_quit:	db 0
