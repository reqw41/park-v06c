; _xs_pass.asm — полосы разбора списка XS (см. _xs_top.asm)
xt_pass:
	ld (xt_lim + 1), a
	ld hl, HX_RB
xt_pl:
	ld a, (hl)
	cp 0x80
	ret z
	inc hl
	ld a, (hl)
xt_lim:	cp 0
	jp nc, xt_ps		; не эта полоса или уже нарисована (FFh)
	push hl
	dec hl
	ld a, (hl)
	ld l, a
	ld e, a
	ld h, XS_NEW >> 8
	ld d, XS_OLD >> 8
	call xb_p		; луч не пройдёт между стиранием и рисованием (_hero_ws.asm)
	pop hl
	ld (hl), 0xff
xt_ps:
	inc hl
	jp xt_pl
