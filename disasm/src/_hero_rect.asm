hx_xf:
	push de
	ld de, hx_rs
	call hx_rect
	pop hl
	ld de, hx_re
	call hx_rect
	or a
	ld hl, 0x771a		; ld a, (de) / ld (hl), a
	jp z, hxf_p
	ld hl, 0x127e		; ld a, (hl) / ld (de), a
hxf_p:
	ld (hxb_0), hl
	ld a, (hx_rs + 1)
	or a
	ret z			; источника нет
	ld hl, hx_rs		; тот же прямоугольник — переносить нечего
	ld de, hx_re
	ld b, 4
hxf_q:
	ld a, (de)
	cp (hl)
	jp nz, hxf_m
	inc hl
	inc de
	dec b
	jp nz, hxf_q
	ret
; _hero_rect.asm — прямоугольник коробки героя (см. _hero_cpy.asm)
; --- HL = геометрия → (DE) = [верх, строк, столбец, столбцов] (строк 0 — пусто). A сохраняет ---
hx_rect:
	push af
	push hl
	ld bc, 5
	add hl, bc
	ld a, (hl)		; RN0
	ld c, 6
	add hl, bc
	ld c, (hl)		; RN1
	pop hl
	or a
	jp nz, hrc_0
	ld a, c			; яруса 0 нет — ярус 1
	or a
	jp z, hrc_e
	ld bc, 6
	add hl, bc
	ld b, 16
	jp hrc_s
hrc_0:				; строк = RN0 + RN1 (16 + 16 друг под другом, 8 + 8 рядом)
	add a, c
	ld b, a
hrc_s:				; HL = верхний ярус, B = строк
	inc hl
	ld a, (hl)		; E (R0 = 0)
	ld (de), a
	inc de
	ld a, b
	ld (de), a
	inc de
	inc hl
	ld a, (hl)		; C
	ld (de), a
	inc de
	inc hl
	ld a, (hl)		; N
	ld (de), a
	pop af
	ret
hrc_e:
	inc de
	xor a
	ld (de), a
	pop af
	ret

; --- ярусы героя. В рамке есть XOR-спрайты и герой в два яруса (32 строки): сначала нижний, и
; спрайты его строк сразу на место (островок у ног), потом верхний; иначе сверху вниз ---
hd_lo:
	ld a, (hx_rs + 1)
	ld hl, xs_hit
	and (hl)
	jp nz, hd_bt		; _xs.asm
	call dt_p		; A = 0
	ld a, 1
	jp hx_dt
hbd_5:				; шторка (hx_band, _edge.asm)
	ld b, d
	call hx_bnd
	jp hx_ubx
; --- копия B байт (HL) → (DE) ---
hx_cpb:
	ld a, (hl)
	ld (de), a
	inc hl
	inc de
	dec b
	jp nz, hx_cpb
	ret
; HL = параметры вывода яруса hx_t
hx_vptr:
	ld a, (hx_t)
	add a, a
	add a, a
	add a, a
	add a, hx_v & 0xff
	ld l, a
	ld a, hx_v >> 8
	adc a, 0
	ld h, a
	ret

