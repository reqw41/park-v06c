; _hero_prep.asm — подготовка вывода яруса (0C00–0C7F; см. _hero.asm)
; --- вывод яруса A (новая геометрия): параметры → код, строки ---
hx_dt:
	ld (hx_t), a
	call hx_gptr
	ld de, 5
	add hl, de
	ld a, (hl)		; RN (16 или 0)
	or a
	ret z
	dec hl
	ld b, (hl)		; R0
	dec hl
	dec hl
	dec hl
	ld a, (hl)		; E
	sub b
	ld (hx_row), a
	ld a, 16
	ld (hx_cnt), a
	call hx_vptr
	ld de, hx_par
	ld b, 8
	call hx_cpb
	ld a, (hx_s)		; входы сдвига: 2·s
	add a, a
	ld c, a
	ld b, 0
	ld hl, hd_ac
	add hl, bc
	ld (hx_ja + 1), hl
	ld a, (hx_h0)		; буфер: 80h | (столбец & 3) << 5
	ld b, a
	call hpr_q
	ld (hx_q0 + 1), a
	inc b
	call hpr_q
	ld (hx_q1 + 1), a
	inc b
	call hpr_q
	ld (hx_q2 + 1), a
	call hx_wf
	jp hx_draw		; (кэш сдвинутого верха снят 09.12: темп тот же, место — дизерингу)
hpr_q:
	ld a, b
	and 3
	rrca
	rrca
	rrca
	or 0x80
	ret
; --- цикл переноса столбца плоскости (начало — hbf_p в _hero_cb.asm): B строк отрезка ---
hxb_0:	ld a, (de)		; 2 байта направления ставят hx_rect и hx_fix
	ld (hl), a
	dec l
	dec e
	dec b
	jp nz, hxb_0
	ld a, c
	or a
	jp z, hbf_e
	ld a, e			; заворот: E = база − 1 → база + 1Fh
	add a, 0x20
	ld e, a
	jp hbf_r
hbf_e:
	pop bc
	ld a, h
	add a, 0x20
	ld h, a
	ret
wf_1:				; (hx_wf) синяя плоскость фона: 0 — дорога
	ld l, a
	ld h, HX_P1
	xor a
	or (hl)
	jp wf_2
