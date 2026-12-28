; ============================================================================
; _fastput.asm — запись тайла, который на экране уже стоит, не идёт через soft-VDP.
; Игра (как MSX) каждый шаг заново пишет верёвки (PutRect 3×6 ×4, основания CB/CC),
; островок и струи (StripPaint), полосу TIME; почти все записи — тот же тайл, и
; отсев «тот же» стоял в самом конце пути (vec_tile_r: cp (hl)), ~190 тактов на запись.
; Для вирт-адреса >= 3800h данные лежат по самому адресу (тень карты имён 3800h–3AFFh,
; дальше прямая запись), поэтому «(DE) = A -> не писать» точно равно исходному поведению.
; ============================================================================

; --- вход 0x11BF (запись A по вирт DE): ранний отсев ---
xf_11bf:
	push hl
	ld l, a
	ld a, d
	cp 0x38
	jp c, xf_go		; цвета, паттерны, спрайты — как было
	ld a, (de)
	cp l
	jp nz, xf_go
	ld a, l			; тот же тайл: ничего не делать
	pop hl
	ret
xf_go:
	ld a, l
	pop hl
xf_full:			; A = тайл, полный путь soft-VDP без отсева
	push hl			; вытесненное «push hl / push af / ld a,d» входа 0x11BF
	push af
	ld a, d
	jp v11c2

; --- PutRect (l65a8): B строк × C столбцов, HL источник, DE вирт; сравнение в цикле ---
xr_rect:
	ld a, d
	cp 0x38
	jp c, xr_slow
xr_row:
	push bc
	push de
xr_col:
	ld a, (de)
	cp (hl)
	jp z, xr_same
	ld a, (hl)
	call xf_full		; мимо отсева: уже знаем, что тайл другой
xr_same:
	inc hl
	inc de
	dec c
	jp nz, xr_col
	pop de
	ld a, 0x20
	call add_a_de
	pop bc
	dec b
	jp nz, xr_row
	ret
xr_slow:			; вирт < 3800h — исходный цикл
	push bc
	push de
xr_sc:
	ld a, (hl)
	call xf_11bf
	inc hl
	inc de
	dec c
	jp nz, xr_sc
	pop de
	ld a, 0x20
	call add_a_de
	pop bc
	dec b
	jp nz, xr_slow
	ret

; --- StripPaint (l61fc): A = тайл, DE в карте имён; B — scratch художника ---
xs_strip:
	ld b, a
	ld a, (de)
	cp b
	ld a, b
	ret z
	jp v100e

; --- StripPaint целиком (вместо l61d5): поток [тайл | FC/FD/FE = новая строка +21h/+20h/+1Fh
; от начала прошлой | FF = конец, дальше B, C, D]. Тайл, который уже стоит, — мимо (~50 т),
; новый — через 0x100E (там же клип HUD). Выход как у исходника: B, C, D из потока, E = E
; начала строки, A = FFh, Z = 1.
xp_strip:
	push de			; начало строки
xp_lp:
	ld a, (hl)
	inc hl
	cp 0xfc
	jp nc, xp_sp
	ex de, hl
	cp (hl)
	ex de, hl
	jp z, xp_same
	call v100e
xp_same:
	inc de
	jp xp_lp
xp_sp:
	cp 0xff
	jp z, xp_end
	cpl			; FE -> 1, FD -> 2, FC -> 3
	add a, 0x1e		; -> 1Fh, 20h, 21h
	pop de
	call add_a_de
	jp xp_strip
xp_end:
	pop de
	ld b, (hl)
	inc hl
	ld c, (hl)
	inc hl
	ld d, (hl)
	ret

; (Кэш фаз верёвок пробовали 08.12: сброс по любой перерисовке промахивался всегда, адресный
; сброс в xs_vin стоил ~2,5 тыс. тактов на шаг — дороже, чем экономил отсев в xr_rect. Снят.)

; --- медленный путь отрисовки клетки (пёстрый тайл), строка паттерна (вместо vtr_row) ---
; Тот же расчёт, но: face_remap зовётся только для лиц 15h–18h (было — на каждой строке),
; цвет строки, равный цвету прошлой строки той же клетки, не пересчитывается через CLUT
; (vs_cv сбрасывает xs_vin на каждую клетку: кэш между клетками давал дыры A9/AA).
vs_row:
	ld a, d			; цвет = паттерн + 0xC000 (склад E000)
	add a, 0xc0
	ld h, a
	ld l, e
	ld a, (hl)
	ld c, a
	ld a, (vs_cv)
	or a
	jp z, vs_new
	ld a, (vs_cc)
	cp c
	jp z, vs_same
vs_new:
	ld a, c
	ld (vs_cc), a
	ld a, 1
	ld (vs_cv), a
	ld a, (vtr_t)
	sub 0x15
	cp 4
	ld a, c
	call c, face_remap	; лица — цвет по строке (face_cols)
	ld c, a
	rrca
	rrca
	rrca
	rrca
	and 0x0f
	add a, vec_clut & 0xff
	ld l, a
	ld h, vec_clut >> 8
	ld a, (hl)
	ld (vtr_fg), a
	ld a, c
	and 0x0f
	add a, vec_clut & 0xff
	ld l, a
	ld a, (hl)
	call vs_dset		; vtr_bg; дизеринг — строки через vs_dith
	ld a, (vtr_t)		; у лиц цвет зависит от строки — кэш не годится
	sub 0x15
	cp 4
	jp nc, vs_same
	xor a
	ld (vs_cv), a
vs_same:
	ld a, (de)
	ld c, a			; C = байт паттерна
	ld a, (vtr_ph)
	ld h, a
	ld a, (vtr_y)
	ld l, a
	dec a
	ld (vtr_y), a
vs_dj:	jp vs_p0		; самомод: vs_p0 или vs_dith (vs_dset)
vs_p0:
	ld a, (vtr_fg)		; --- план 0 (бит 4) ---
	and 4
	ld a, 0
	jp z, vs0f
	ld a, c
vs0f:
	ld b, a
	ld a, (vtr_bg)
	and 4
	ld a, b
	jp z, vs0w
	ld a, c
	cpl
	or b
vs0w:
	ld (hl), a
	ld a, h
	add a, 0x20
	ld h, a
	ld a, (vtr_fg)		; --- план 1 (бит 2) ---
	and 2
	ld a, 0
	jp z, vs1f
	ld a, c
vs1f:
	ld b, a
	ld a, (vtr_bg)
	and 2
	ld a, b
	jp z, vs1w
	ld a, c
	cpl
	or b
vs1w:
	ld (hl), a
	ld a, h
	add a, 0x20
	ld h, a
	jp vr_p2		; план 2 + шаг строки (там jp nz, vtr_row -> сюда)

vs_cc:	db 0
vs_cv:	db 0
