; _hero_ws.asm — часть героя в 1E00–1FFF (см. _hero.asm)
	.include "_hero_hset.asm"
	.include "_hero_bw.asm"

; --- HL = новая геометрия яруса hx_t: [Y, E (строка экрана строки 0), C (столбец),
; N (столбцов), R0 (первая непустая строка), RN (строк; 0 — яруса нет)] ---
hx_gptr:
	ld a, (hx_t)
	or a
	ld hl, hx_gn
	ret z
	ld hl, hx_gn + 6
	ret


; --- переменные ---
hx_drawn: db 0		; бит 0 — ярус 0 нарисован, бит 1 — ярус 1
hx_hid:	db 0		; герой снят отрисовкой клетки: нарисовать в конце шага / в кадре
hx_pend: db 0		; перекладка отложена на конец цикла XS (ждёт луч)
hx_t:	db 0
hx_g:	ds 12		; нарисованная геометрия (RN = 0 — яруса нет)
hx_gn:	ds 12		; новая
hx_v:	ds 16		; параметры вывода ярусов (копии hx_par)
hx_par:			; --- параметры вывода яруса (8 байт подряд) ---
hx_pa:	dw 0		; паттерн слоя A на строке R0 (0 — слоя нет)
hx_pb:	dw 0
hx_s:	db 0		; X & 7
hx_pa_pl: db 0		; плоскость слоя A (80/A0/C0, 0 — нет)
hx_pb_pl: db 0
hx_h0:	db 0		; 80h + столбец
hx_er:	dw 0
hx_row:	db 0
hx_cnt:	db 0
hx_ssp:	dw 0
hx_n:	db 0		; столбцов рамки (hx_ubx)
hx_t0:	dw 0		; показание канала 2 ВИ53 в шапке ISR
hx_bt:	dw 0		; срок луча у верха героя, отсчёты от шапки
hx_bw:	dw 0		; оценка перекладки + запас, отсчёты
hx_rs:	ds 4		; прямоугольник источника: верх (строка памяти), строк, столбец, столбцов
hx_re:	ds 4		; исключения
hx_rq:	db 0		; маска столбцов вне исключения
hx_ot:	db 0
hx_ob:	db 0
hx_bs:	db 0
; --- после ярусов: коробка в 4 столбца, у яруса 3 своих — четвёртый из буфера (фон).
; hx_rs = коробка новой геометрии (её оставил hx_xf сохранения) ---
hx_fix:				; оба яруса есть, столбцы (hx_h0) отличаются на 1
	ld hl, 0x771a		; ld a, (de) / ld (hl), a: буфер → экран
	ld (hxb_0), hl
	ld a, (hx_v + 15)
	ld hl, hx_v + 7
	sub (hl)		; h0(1) − h0(0) = 1 или FF
	rrca
	ret nc			; лёжа (ярусы рядом, разница ±2): свободных столбцов нет
	ds 2
	and 7
	inc a			; ярус 1 правее — свободен его левый (1), иначе правый (8)
	ld d, a
	xor 9
	ld e, a			; у яруса 0 наоборот
	push de
	ld a, (hx_gn + 1)
	ld b, a
	ld c, 16
	call hx_bnd
	pop de
	ld e, d
	ld a, (hx_gn + 7)
	ld b, a
	ld c, 16
	jp hx_bnd
; --- дизеринг тёмно-зелёного: смена цвета строки (vs_new, vtc_fd). Код с битом 3 (0Fh) —
; цвет 7 на клетках шахматки, 0 на остальных. Ядро vd_core: M = ~(нечёт-клетки & dsel(узор)),
; план p = op_p(узор) & M; op и dsel — 2 байта кода (0 / ~P / P / FF) по битам fg/bg ---
vs_dset:
	ld (vtr_bg), a
	ld b, a
	ld a, (vtr_fg)
	ld c, a
	or b
	and 8
	ld hl, vs_p0
	jp z, vds_x
	push de
	ld de, vd_s
	ld a, 8
	call vds_g
	ld de, vd_0
	ld a, 4
	call vds_g
	ld de, vd_1
	ld a, 2
	call vds_g
	ld de, vd_2
	ld a, 1
	call vds_g
	pop de
	ld hl, vs_dith
vds_x:
	ld (vs_dj + 1), hl
	ret
vds_g:				; (DE) ← код по биту A у fg (C) и bg (B)
	ld l, vd_ops & 0xff
	ld h, a
	and c
	jp z, vg_1
	ld l, (vd_ops + 4) & 0xff
vg_1:
	ld a, h
	and b
	jp z, vg_2
	inc l
	inc l
vg_2:
	ld h, vd_ops >> 8
	ld a, (hl)
	ld (de), a
	inc hl
	inc de
	ld a, (hl)
	ld (de), a
	ret
vd_ops:	db 0xaf, 0x00, 0x79, 0x2f, 0x79, 0x00, 0x3e, 0xff	; xor a / ld a,c:cpl / ld a,c / ld a,FFh
; --- XOR-запись (xt_pass): HL = новая, DE = нарисованная. Если луч попадёт между стиранием и
; рисованием — ждать, пока он не уйдёт ниже записи (часы героя: hx_bt/hx_bw через hbp_r) ---
xs_bwd0:
	ld a, (vec_snd_mode)
	or a
	jp nz, xs_d0		; режим ВИ53 — часов луча нет
	push hl
	push de
	ld a, (de)
	cp (hl)
	jp c, xs_bw1
	ld a, (hl)		; A = верх (меньший Y; скрытая ≥ BFh не мешает)
	jp xs_bw1		; _hero_pre.asm
hd_t0:
	xor a			; верхний ярус
	jp dt_p
fr_raw:	dw 0		; таймер в шапке ISR
	ds 0x2000-$
; HX_RB — буфер строк яруса 96 Б (_gfx_data.asm)
