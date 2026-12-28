; _hero_hset.asm — старшие байты и операции плоскостей вывода яруса (см. _hero.asm)
hx_hset:
	ld a, (hx_h0)
	ld (hx_h00 + 1), a
	add a, 0x20
	ld (hx_h01 + 1), a
	add a, 0x20
	ld (hx_h02 + 1), a
	sub 0x3f
	ld (hx_h10 + 1), a
	add a, 0x20
	ld (hx_h11 + 1), a
	add a, 0x20
	ld (hx_h12 + 1), a
	sub 0x3f
	ld (hx_h20 + 1), a
	add a, 0x20
	ld (hx_h21 + 1), a
	add a, 0x20
	ld (hx_h22 + 1), a
	ld a, (hx_pa_pl)
	ld b, a
	ld a, (hx_pb_pl)
	ld c, a
	ld d, 0x80
	call hpr_op
	ld (hx_o00), hl
	ld (hx_o10), hl
	ld (hx_o20), hl
	ld d, 0xa0
	call hpr_op
	ld (hx_o01), hl
	ld (hx_o11), hl
	ld (hx_o21), hl
	ld d, 0xc0
	call hpr_op
	ld (hx_o02), hl
	ld (hx_o12), hl
	ld (hx_o22), hl
	ret
; D = плоскость, B = плоскость слоя A, C = слоя B → HL = 2 байта кода после or c
hpr_op:
	ld a, d
	cp b
	jp nz, hpo_1
	cp c
	ld hl, 0		; оба слоя: фон | m
	ret z
	ld hl, 0xb0a9		; xor c / or b: A
	ret
hpo_1:
	cp c
	ld hl, 0x00a8		; xor b: B без A
	ret z
	ld hl, 0x00a9		; xor c: пусто
	ret
