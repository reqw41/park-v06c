; _hero_u2.asm — рамка героя, часть 2 (дыра 102C–1060; см. _hero.asm)
; + ярусы записей HL (4 записи героя): видимые слои, 3 столбца
hx_unew:
	ld b, 4
hun_l:
	push bc
	push hl
	ld a, (hl)
	cp 0xbf
	jp nc, hun_n
	ld b, a
	inc hl
	ld a, (hl)
	rrca
	rrca
	rrca
	and 0x1f
	ld c, a
	inc hl
	inc hl
	ld a, (hl)
	and 0x0f
	cp 2
	jp c, hun_n
	ld d, 3
	call hx_uadd
hun_n:
	pop hl
	pop bc
	ld a, l
	add a, 4
	ld l, a
	dec b
	jp nz, hun_l
	ret

