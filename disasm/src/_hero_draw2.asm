; _hero_draw2.asm — вывод яруса героя, часть 2 (0A00–0A7F; см. _hero.asm)
hd_r:
	pop bc			; C = b, B = a (столбец 0)
	ld a, c
	or b
	ld c, a			; C = m
	ld a, l
	and 0x1f
hx_q0:	or 0x80
	ld e, a
	ld d, HX_P0
hx_h00:	ld h, 0
	ld a, (de)
	or c
hx_o00:	xor c
	or b
	ld (hl), a
	ld d, HX_P1
hx_h01:	ld h, 0
	ld a, (de)
	or c
hx_o01:	xor c
	or b
	ld (hl), a
	ld d, HX_P2
hx_h02:	ld h, 0
	ld a, (de)
	or c
hx_o02:	xor c
	or b
	ld (hl), a
	pop bc			; C = b, B = a (столбец 1)
	ld a, c
	or b
	ld c, a			; C = m
	ld a, l
	and 0x1f
hx_q1:	or 0x80
	ld e, a
	ld d, HX_P0
hx_h10:	ld h, 0
	ld a, (de)
	or c
hx_o10:	xor c
	or b
	ld (hl), a
	ld d, HX_P1
hx_h11:	ld h, 0
	ld a, (de)
	or c
hx_o11:	xor c
	or b
	ld (hl), a
	ld d, HX_P2
hx_h12:	ld h, 0
	ld a, (de)
	or c
hx_o12:	xor c
	or b
	ld (hl), a
hx_c2:	pop bc			; C = b, B = a (столбец 2); лёжа: jp hd_rz (hx_sbs)
	ld a, c
	or b
	ld c, a			; C = m
	ld a, l
	and 0x1f
hx_q2:	or 0x80
	ld e, a
	ld d, HX_P0
hx_h20:	ld h, 0
	ld a, (de)
	or c
hx_o20:	xor c
	or b
	ld (hl), a
	ld d, HX_P1
hx_h21:	ld h, 0
	ld a, (de)
	or c
hx_o21:	xor c
	or b
	ld (hl), a
	ld d, HX_P2
hx_h22:	ld h, 0
	ld a, (de)
	or c
hx_o22:	xor c
	or b
	ld (hl), a
hd_rz:	dec l
	ld a, (hx_cnt)
	dec a
	ld (hx_cnt), a
	jp nz, hd_r
	ld hl, (hx_ssp)
	ld sp, hl
	ret
