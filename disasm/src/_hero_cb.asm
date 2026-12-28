; _hero_cb.asm — перенос фона героя экран ↔ буфер (см. _hero_cpy.asm)
; Направление — 2 байта в hxb_0 (ставят hx_rect и hx_fix): 1A 77 — буфер → экран,
; 7E 12 — экран → буфер. Было: подпрограмма на каждые 3 байта (~140 тактов на байт);
; потом столбец плоскости одним циклом (~60 тактов на байт); теперь отрезками без заворота
; на каждом байте (~39 тактов на байт).
; --- полоса строк: B = верхняя строка, C = строк, E = маска столбцов коробки (бит k — столбец
; hx_rs+2 + k, k < hx_rs+3): перенести 3 байта каждого отмеченного столбца ---
hx_bnd:
	ld a, c
	or a
	ret z
	ld (hbf_n + 1), a
	ld a, b
	ld (hbf_t + 1), a
	ld a, (hx_rs + 3)
	ld c, a			; C = столбцов
	ld a, (hx_rs + 2)
	ld b, a			; B = столбец
hbf_c:
	ld a, e
	rrca
	ld e, a
	jp nc, hbf_s
	push de
	push bc
	ld a, b
	add a, 0x80
	ld h, a			; экран: 80h + столбец
	ld a, b
	and 3
	rrca
	rrca
	rrca
	or 0x80
	ld b, a			; буфер: 80h | (столбец & 3) << 5 | (строка & 1Fh)
	ld d, HX_P0
	call hbf_p
	ld d, HX_P1
	call hbf_p
	ld d, HX_P2
	call hbf_p
	pop bc
	pop de
hbf_s:
	inc b
	dec c
	jp nz, hbf_c
	ret
hbf_p:				; столбец одной плоскости; H — плоскость экрана, после — следующая
	push bc			; B (база буфера) нужен следующим плоскостям
hbf_t:	ld l, 0
	ld a, l
	and 0x1f
	or b
	ld e, a
hbf_n:	ld c, 0
hbf_r:				; отрезок до заворота буфера (строка & 1Fh = 0) или до конца
	ld a, e
	and 0x1f
	inc a
	cp c
	jp c, hbf_k
	ld a, c
hbf_k:
	ld b, a			; B = строк в отрезке
	ld a, c
	sub b
	ld c, a			; C = останется после
	jp hxb_0		; цикл и хвост — в _hero_prep.asm (0C63)
; --- ждать, пока hx_bchk не разрешит (не больше 255 опросов) ---
hx_bwait:			; срок и оценку уже посчитал hx_bprep в hx_frame
	ld b, 0
hbw_l:
	push bc
	call hx_bchk
	pop bc
	ret nc
	dec b
	jp nz, hbw_l
	ret
	ds 0x1b4a-$
