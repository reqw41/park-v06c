; _hero_bw.asm — часы луча для перекладки героя (см. _hero.asm)
; Канал 2 ВИ53 в режиме AY свободен: считает с периодом 65536 (режим 2, hx_clk_on), шапка ISR
; снимает показание hx_t0; прошло отсчётов = hx_t0 − сейчас (отсчёт = 2 такта).
; Строка экрана r (строка памяти lo = (2Fh − r) & 255) проходит лучом через HX_BT0 + 96·r
; отсчётов от шапки (как в King's Valley: 3818 + 96·r от запроса IRQ, минус путь до шапки).
HX_BT0	equ 3818 - 60
HX_BK0	equ 1500		; оценка перекладки: постоянная часть, отсчёты
HX_BKR	equ 448			; и на строку (умножение сдвигами: 384 + 64) (сумма RN старого и нового)
HX_M	equ 150			; запас по лучу
HX_MA	equ 250			; старт после луча: верх героя + 5 строк
; --- срок луча и оценка; CY — ждать нечем (часов нет, героя нет) ---
hx_bprep:
	ld a, (vec_snd_mode)
	or a
	scf
	ret nz
	ld bc, 0		; B = верхняя строка памяти (наибольшая), C = строк
	ld hl, hx_g
	call hbp_t
	ld hl, hx_g + 6
	call hbp_t
	ld hl, hx_gn
	call hbp_t
	ld hl, hx_gn + 6
	call hbp_t
	ld a, b
	or a
	scf
	ret z
hbp_r:				; вход xs_bwd: B = строка ОЗУ, C = «строк» оценки
	ld a, VSCROLL		; строка экрана = прокрутка − строка ОЗУ
	sub b
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld d, h
	ld e, l
	add hl, hl
	add hl, de		; 96·r
	ld de, HX_BT0 + HX_MA
	add hl, de
	ld (hx_bt), hl		; срок: луч на 5 строк ниже верха
	ld l, c			; оценка = постоянная + 448·строк (было циклом по строкам)
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld d, h
	ld e, l			; 64·C
	add hl, hl
	add hl, de
	add hl, hl
	add hl, de		; 448·C
	ld de, HX_BK0 + HX_M + HX_MA
	add hl, de
	ld (hx_bw), hl
	or a
	ret
hbp_t:				; HL = ярус: B = max(B, E − R0), C += RN
	inc hl
	ld a, (hl)
	inc hl
	inc hl
	inc hl
	sub (hl)
	inc hl
	ld e, a
	ld a, (hl)
	or a
	ret z
	add a, c
	ld c, a
	ld a, e
	cp b
	ret c
	ld b, a
	ret
; --- NC — можно сейчас (луч уже ниже верха героя или работа успеет до него), CY — ждать ---
hx_bchk:
	ld a, 0x80		; защёлка канала 2
	out (0x08), a
	in a, (0x09)
	ld e, a
	in a, (0x09)
	ld d, a
	ld hl, (hx_t0)
	ld a, l
	sub e
	ld e, a
	ld a, h
	sbc a, d
	call hx_mod		; DE = прошло (по модулю кадра), HL = (hx_bt)
	ds 1
	ld a, l
	sub e
	ld l, a
	ld a, h
	sbc a, d
	ld h, a			; HL = срок − прошло
	jp c, hbc_go		; луч уже ниже верха героя (+5 строк)
	ex de, hl
	ld hl, (hx_bw)
	ld a, e
	sub l
	ld a, d
	sbc a, h
	ret
hbc_go:
	or a
	ret
