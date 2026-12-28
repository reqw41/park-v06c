; _hero_box.asm — клетка под героем и коробка XOR-спрайтов (бывшая зона RFM; см. _hero.asm)
; --- клетка HL (тень 38xx–3Axx) задевает нарисованного героя? тогда снять его до конца шага ---
; Зовётся из xs_vin (di). Сохраняет все регистры.
hx_cell:
	push af
	ld a, (hx_drawn)
	or a
	jp z, hxc_a
	push bc
	push de
	push hl
	ld a, l			; C = столбец клетки
	and 0x1f
	ld c, a
	ld a, l			; B = 8R − 16 (R — строка знакомест)
	and 0xe0
	rrca
	rrca
	ld b, a
	ld a, h
	sub 0x38
	rrca
	rrca
	add a, b
	sub 16
	ld b, a
	ld a, (hx_drawn)	; ярус 0
	and 1
	jp z, hxc_1
	ld hl, hx_g
	call hxc_t
	jp z, hxc_hit
hxc_1:
	ld a, (hx_drawn)	; ярус 1
	and 2
	jp z, hxc_x
	ld hl, hx_g + 6
	call hxc_t
	jp z, hxc_hit
hxc_x:
	pop hl
	pop de
	pop bc
hxc_a:
	pop af
	ret
hxc_hit:			; героя не снимаем: клетку после записи — в буфер (hx_ccopy), конец шага перерисует
	ld h, b
	ld l, c
	ld (hx_cpbc), hl
	call hx_sw		; герой клетки — в буфер (обмен); после записи xs_vout меняет обратно
	ld a, 1
	ld (hx_cp), a
	ld (hx_hstep), a	; (hx_hid не ставим: кадр вывода посреди шага рисовал бы по старым записям)
	jp hxc_x
; --- рамка XOR-спрайтов: строки MSX от hx_ylo+1 до hx_yhi+16, столбцы hx_clo..hx_chi−1 ---
; XOR всех нарисованных спрайтов, задевающих рамку. Дважды подряд — тождество.
hx_ubx:
	ld a, (hx_ylo)
	cp 0xff
	ret z			; рамка пуста
	ld a, (hx_chi)		; в столбцах рамки нет XOR-спрайтов — нечего снимать
	ld hl, hx_clo
	sub (hl)
	ld b, a
	ld (hx_n), a
	ld e, (hl)		; E = первый столбец
	ld a, e
	add a, xs_cnt_t & 0xff
	ld l, a
	ld a, xs_cnt_t >> 8
	adc a, 0
	ld h, a
	xor a
hbx_c:
	or (hl)
	inc hl
	dec b
	jp nz, hbx_c
	or a
	ret z
	ld a, (hx_ylo)
	sub 15
	ld (xs_ty), a		; Ys − (Ylo−15) < Yhi − Ylo + 31
	ld b, a
	ld a, (hx_yhi)
	add a, 16
	sub b
	ld (xt_thr+1), a
	ld d, XS_MASK >> 8
	ld hl, XS_OLD
hbx_4:
	call hx_bk
	ld a, l
	add a, 32
	ld l, a
	cp 0x80
	jp nz, hbx_4
	ld a, 23
	ld (xt_thr+1), a
	ret
hx_bk:				; DE = маска первого столбца группы k, HL = XS_OLD + 32k
	push de
	ld a, (hx_n)
	ld b, a
	xor a
hbk_l:
	ex de, hl
	or (hl)
	ex de, hl
	inc e
	dec b
	jp nz, hbk_l
	pop de
	call xt_scan		; сохраняет DE, HL
	ld a, e
	add a, 64
	ld e, a
	ret
hx_ylo:	db 0
hx_yhi:	db 0
hx_clo:	db 0
hx_chi:	db 0
