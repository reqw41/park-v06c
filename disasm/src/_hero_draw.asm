; _hero_draw.asm — вывод яруса героя, часть 1 (зона XS до 0980h; см. _hero.asm)
; (1) слои сдвигаются в буфер строк HX_RB: [b0,a0,b1,a1,b2,a2] × 16 (узор — через SP);
; (2) столбцы: плоскость = ((фон | m) ^ m) | a, (фон | m) ^ a (B без A), (фон | m) ^ m или
; фон | m (оба слоя в ней); m = a | b, фон — из буфера фона. Строки сверху вниз. di.
hx_draw:
	ld hl, 0
	add hl, sp
	ld (hx_ssp), hl
	ld de, HX_RB + 1	; слой A → байты 1,3,5
	ld hl, (hx_pa)
hd_l:				; HL = узор слоя (0 — слоя нет), DE — куда
	ld a, h
	or l
	jp z, hd_z
	ld sp, hl
	ld b, 16
hd_al:
	pop hl			; L = правый, H = левый
	xor a
hx_ja:	jp hd_ac		; вход в сдвиг: hd_ac + 2·s (A:H:L <<= 8 − s)
hd_ac:
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	ld (de), a
	inc e
	inc e
	ld a, h
	ld (de), a
	inc e
	inc e
	ld a, l
	ld (de), a
	inc e
	inc e
	dec b
	jp nz, hd_al
hd_e:				; слой готов: после A (E нечётный) — B в байты 0,2,4
	ld a, e
	rrca
	jp nc, hd_w
	ld de, HX_RB
	ld hl, (hx_pb)
	jp hd_l
hd_z:				; слоя нет: нули
	ld b, 48
hd_zl:
	ld (de), a
	inc e
	inc e
	dec b
	jp nz, hd_zl
	jp hd_e
hd_w:				; операнд SP — буфер строк (hxc_go ставит блок кэша)
	ld sp, HX_RB
	ld a, (hx_row)
	ld l, a
	jp hd_r
wf_3:				; (hx_wf) слой B: синяя и красная плоскости — белый
	ld a, 0xa0
	ld (hx_pb_pl), a
	call hx_hset
	ld l, h			; HL = 0 (H = 0 из hpr_op) — красная: оба слоя
	ld (hx_o00), hl
	ld (hx_o10), hl
	ret
; --- запись 8 — нижний ряд волос лежащего героя: красный. На дороге XOR в красную и жёлтую
; плоскости (1 ^ 5 = 4), на камне в синюю (6 ^ 2 = 4); выбор — при рисовании, стирание — тем же.
; X — к ближайшему столбцу, как у лежащего героя (sbs_1) ---
hr_9:				; (xr_8) A = X записи
	and 4
	jp z, hr_8
	inc d
hr_8:
	xor a
	ld (xs_x), a
	ld a, (xo_m)
	or a
	jp z, hr_p
	ld h, d
	ld l, e
	ld a, h
	add a, 0x20
	ld h, a
	ld a, (hl)
	ld (hr_p + 1), a
hr_p:	ld a, 0
	or a
	call z, hr_s		; красная; D → синяя
	ld a, d
	add a, 0x20
	ld d, a
	jp xo_a1
