; _hero_u1.asm — рамка героя, часть 1 (дыра 0FCD–100D; см. _hero.asm)
; --- рамка XOR-спрайтов героя (hx_ubx — в _hero_box.asm) ---
; + ярус (B = Y, C = столбец, D = столбцов)
hx_uadd:
	ld hl, hx_ylo
	ld a, b
	cp (hl)
	jp nc, hua_1
	ld (hl), a
hua_1:
	inc hl			; hx_yhi
	cp (hl)
	jp c, hua_2
	ld (hl), a
hua_2:
	inc hl			; hx_clo
	ld a, c
	cp (hl)
	jp nc, hua_3
	ld (hl), a
hua_3:
	inc hl			; hx_chi
	add a, d
	cp (hl)
	ret c
	ld (hl), a
	ret
; + нарисованные ярусы (геометрия hx_g)
hx_uold:
	ld a, (hx_drawn)
	and 1
	ld hl, hx_g
	call nz, huo_t
	ld a, (hx_drawn)
	and 2
	ret z
	ld hl, hx_g + 6
huo_t:
	ld b, (hl)
	inc hl
	inc hl
	ld c, (hl)
	inc hl
	ld d, (hl)
	jp hx_uadd
