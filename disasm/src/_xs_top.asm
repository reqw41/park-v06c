; _xs_top.asm — разбор списка XS за ОДИН проход (было: две полосы + основной цикл, три
; прохода по 32 записям). Изменившиеся записи — в список [L, ключ] в HX_RB (буфер героя
; свободен: герой рисуется до или после), ключ = меньшая из Y новой и нарисованной.
; Потом рисуем по полосам: ключ < 30h, < 60h, остальные — верх поля раньше луча.
xs_top:
	ld hl, XS_NEW
	ld de, XS_OLD
	ld bc, HX_RB
xt_l:
	ld a, (de)
	cp (hl)
	jp nz, xt_ch
	cp 0xbf
	jp nc, xt_n		; скрыта и была скрыта
	inc l
	inc e
	ld a, (de)
	cp (hl)
	jp nz, xt_ch
	inc l
	inc e
	ld a, (de)
	cp (hl)
	jp nz, xt_ch
	inc l
	inc e
	ld a, (de)
	cp (hl)
	jp nz, xt_ch
xt_n:
	ld a, l
	and 0xfc
	add a, 4
	ld l, a
	ld e, a
	cp 0x80
	jp nz, xt_l
	ld (bc), a		; конец списка: L = 80h
	call xt_e
	ld a, 1			; сперва всё, чему луч не мешает, — вместо ожидания у верхней записи
	call xt_a
	xor a
	jp xt_a			; _gfx_data.asm
xt_ch:
	ld a, l
	and 0xfc
	ld l, a
	ld e, a
	ld (bc), a
	inc bc
	ld a, (de)
	cp (hl)
	jp c, xt_k
	ld a, (hl)
xt_k:
	ld (bc), a
	ld a, l
	and 0xf8
	cp 0x50
	jp xt_df		; пчела и полоски (20, 21) — последними: камни внизу успевают до луча
be_k3	equ xt_n
