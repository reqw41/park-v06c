; _hero_cpy.asm — перенос фона героя экран ↔ буфер (бывшая зона RFM; см. _hero.asm)
; A = 0: буфер → экран (вернуть), 1: экран → буфер (сохранить). HL = геометрия, байты коробки
; которой переносятся; DE = геометрия-исключение (её байты не трогаются).
; Коробка = прямоугольник: строки непустых ярусов подряд (ярус 1 под ярусом 0), общие столбцы.
hxf_m:				; маска столбцов источника вне столбцов исключения
	ld a, (hx_rs + 3)
	ld b, a
	ld a, (hx_rs + 2)
	ld d, a
	ld e, 0
	ld c, 1
hxf_ml:
	ld a, (hx_re + 2)
	ld h, a
	ld a, d
	sub h
	ld h, a
	ld a, (hx_re + 3)
	cp h
	jp z, hxf_mo		; столбец − C' ≥ N' (без знака): вне
	jp c, hxf_mo
	jp hxf_mn
hxf_mo:
	ld a, e
	or c
	ld e, a
hxf_mn:
	ld a, c
	add a, a
	ld c, a
	inc d
	dec b
	jp nz, hxf_ml
	ld a, e
	ld (hx_rq), a
	ld a, (hx_re + 1)
	or a
	jp z, hxf_all		; исключения нет
	ld a, (hx_rs)		; полоса пересечения строк: от min(T, T') до max(низов)
	ld hl, hx_re
	cp (hl)
	jp c, hb_1
	ld a, (hl)
hb_1:
	ld (hx_ot), a
	ld a, (hx_rs + 1)
	ld b, a
	ld a, (hx_rs)
	sub b
	inc a
	ld (hx_bs), a		; низ источника
	ld a, (hx_re + 1)
	ld b, a
	ld a, (hx_re)
	sub b
	inc a			; низ исключения
	ld hl, hx_bs
	cp (hl)
	jp nc, hb_2
	ld a, (hl)
hb_2:
	ld (hx_ob), a
	ld b, a
	ld a, (hx_ot)
	cp b
	jp c, hxf_all		; строки не пересекаются
	ld b, a			; над пересечением: T .. ot+1, все столбцы
	ld a, (hx_rs)
	sub b
	ld c, a
	ld a, (hx_rs)
	ld b, a
	ld e, 0x0f
	call hx_bnd
	ld a, (hx_ob)		; пересечение: столбцы вне исключения
	ld b, a
	ld a, (hx_ot)
	sub b
	inc a
	ld c, a
	ld a, (hx_ot)
	ld b, a
	ld a, (hx_rq)
	ld e, a
	call hx_bnd
	ld a, (hx_bs)		; под пересечением: ob−1 .. низ, все столбцы
	ld b, a
	ld a, (hx_ob)
	sub b
	ld c, a
	ld a, (hx_ob)
	dec a
	ld b, a
	ld e, 0x0f
	jp hx_bnd
hxf_all:
	ld a, (hx_rs)
	ld b, a
	ld a, (hx_rs + 1)
	ld c, a
	ld e, 0x0f

	jp hx_bnd

