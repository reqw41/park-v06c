; _hero_pre.asm — была: кэш сдвинутого верхнего яруса героя (снят 09.12 — темп тот же);
; теперь здесь дизеринг тёмно-зелёного (MSX 12) в рендере тайла и звук 50 Гц.
; --- строка с дизерингом (медленный путь, vs_dj): C = узор, HL = план 0, L = строка ---
vs_dith:
	call vd_core
	jp vr2w			; план 2: запись и хвост строки (_boot_vec)
; --- однородный цвет тайла с дизерингом (vtc_d): 8 строк ядром ---
vtc_fd:
	ld a, (vtr_bg)
	call vs_dset
	ld a, (vtr_ph)
	ld h, a
	ld a, (vtr_y)
	ld l, a
vfd_r:
	ld a, (de)
	ld c, a
	push hl
	call vd_core
	ld (hl), a
	pop hl
	dec l
	inc de
	ld a, e
	and 7
	jp nz, vfd_r
	jp vtr_exit
; --- ядро: C = узор, HL = план 0 (L — строка) → планы 0, 1; A = байт плана 2, HL — план 2 ---
vd_core:
	ld a, l
	rrca
	sbc a, a
	xor 0xaa		; клетки без цвета (шахматка, как vp_ffd)
	ld b, a
vd_s:	nop			; dsel: P / ~P / FF (стороны с дизерингом) — vs_dset
	nop
	and b
	cpl
	ld b, a			; M
vd_0:	nop
	nop
	and b
	ld (hl), a
	ld a, h
	add a, 0x20
	ld h, a
vd_1:	nop
	nop
	and b
	ld (hl), a
	ld a, h
	add a, 0x20
	ld h, a
vd_2:	nop
	nop
	and b
	ret
; --- продолжение xs_bwd0 (_hero_ws.asm): A = Y верха записи. Строка экрана Y+33; срок —
; луч на Y+52 (+HX_MA): ниже записи (16 строк и сдвиг); оценка C = 10: стереть+нарисовать запись
; ≈ 7,5 тыс. тактов (замер flick, сцена 46), запас до верха записи ≈ 4,3 тыс. отсчётов ---
xs_bw1:
	cpl
	add a, 0xd4		; строка ОЗУ = VSCROLL − (Y + 52)
	ld b, a
	ld c, 10
	call xo_bw		; hbp_r; для камня вулкана C больше
	call hx_bwait
	pop de
	pop hl
	jp xs_sk		; рисовать или отложить (_gfx_data.asm)
hx_bpw:				; xs_end: срок героя заново и ждать
	call hx_bprep
	jp hx_bwait
; --- звук 50 Гц без потерь: кадровое прерывание теряется, если ISR длиннее кадра. По часам
; луча (hx_t0 — канал 2 ВИ53 в шапке ISR) прошло ≥ 1,5 кадра — плеер тикает дважды.
; Только режим AY (в режиме ВИ53 канал 2 играет музыку — один тик, как раньше). ---
; --- кадры по сетке таймера (24.12): hxs_prev — отметка сетки (на FR_M отсчётов раньше
; прерывания), шаг ровно 29952. Каждый кадр считается один раз, принято прерывание или нет:
; такт плеера, шаг логики, чётность вывода; hx_t0 = начало кадра. Зовут под di: шапка ISR,
; хвост ISR, между частями перекладки героя (xf_p, dt_p) ---
FR_M	equ 0x0100
fr_isr:
	ld a, (vec_snd_mode)
	or a
	jp nz, fr_cnt		; режим ВИ53 — таймер занят музыкой: кадр = прерывание
fr_poll:
	ld a, (vec_snd_mode)
	or a
	ret nz
	ld a, 0x80
	out (0x08), a
	in a, (0x09)
	ld e, a
	in a, (0x09)
	ld d, a
	ld hl, (hxs_prev)
	ld a, l
	sub e
	ld a, h
	sbc a, d
	cp 0x75			; 7500h = кадр
	ret c
	ld a, h
	sub 0x75
	ld h, a
	ld (hxs_prev), hl
	dec h			; − FR_M
	ld (hx_t0), hl
	call fr_cnt
	jp fr_poll
