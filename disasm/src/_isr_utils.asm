; _isr_utils.asm: 0x0f6c+
v0f6c:	push de
	ld a,l
	cpl
	and 0x10
	rrca
	rrca
	rrca
	rrca
	ld e,a
	ld a,0x0f
	and l
	rlca
	or e
	ld e,a
	ld a,0xe0
	and l
	or e
	pop de
	ld l,a
	pop af
	ld (hl),a
	pop hl
	ret
	jp vec_tile_r	; ЦВЕТНОЙ рендер тайла (треть из H тени)
; LUT MSX-цвет (0-15) -> 3-бит код (бит2=план0, бит1=план1, бит0=план2);
; коды: 0 чёрн, 1 зелёный, 2 жёлтый, 3 белый, 4 красный, 5 голубой, 6 корич, 7 серый
vec_clut:
; v4 на титуле (бутер). PrepareSceneGfx → vec_pal_game ставит v5.
; 3=зелёный, 5=голубой(TIME), 6=белый, 7=св-зелёный; кора=красный с волосами.
	db 0,0,3,7,2,2,4,5,4,4,1,1,3,4,6,6
vtr_ph:	db 0
vtr_y:	db 0
vtr_y0:	db 0		; lo первой строки столбца (для гашения P3)
vtr_fg:	db 0
vtr_bg:	db 0
vtr_m:	db 0
vtr_t:	db 0
vtr_b0:	db 0
vtr_b1:	db 0
vtr_b2:	db 0
; --- служебные ячейки стек-рендера ---
vtr_sp:	dw 0			; SP на время рендера тайла
vtr_hlt: dw 0			; временное HL
vtr_ei:	db 1			; 1=main-контекст (ei на выходе), 0=ISR
vtr_cc:	db 0			; кэш цветового байта строки (slow-путь)
	.include "_hero_u0.asm"
; --- xl_0…xl_5: перерисовка героя в главном цикле идёт под DI и бывает дольше кадра — кадровое
; прерывание теряется, и шаг ждал следующего (простой до кадра на каждой смене фазы верёвки).
; По часам луча (канал 2 ВИ53, только режим AY): прошло больше кадра с шапки ISR — шаг и тик
; звука сразу (hsn_1), отметки кадра hx_t0 и hxs_prev — на кадр позже (hx_sndn не посчитает
; этот кадр второй раз, hx_bchk считает луч от настоящего начала кадра). Код — по дырам.
xl_0:
	call hx_mshow
xl_0a:
	jp fr_poll
fr_sy2:				; (fr_sync) hxs_prev = таймер прерывания + FR_M
	ld (hxs_prev), hl
	jp xs_main
pal_y1:				; фон построен: лес (карта тайлов, строка 3: 02) — коричневый остаётся, поле (1C, 8C) — жёлтый
	ld a, (0x3865)
	rrca
	jp pal_y2
	ds 0x0fca-$
	jp vec_tile_r
	.include "_hero_u1.asm"
vx4_p:				; клетка готова (ещё под di): кадр прошёл — такт плеера
	call fr_poll
	jp vtr_exit4
	ds 0x100e-$
	; ВАЖНО: 0x101d = вход банка NT 0x3A (jp vec_tile_r). Не сдвигать.
v100e:	push hl
	push af
	ld l,e
	ld h,d
	ld a,d
	cp 0x38
	jp z, l100e_38		; HUD-клип в зазоре 0x1020..
	cp 0x39
	jp z,vec_tile_r
	ds 0x101d-$
	jp vec_tile_r		; банк 0x3A
l100e_38:
	; StripPaint: rows 0-1 (E<0x40) = HUD, как MSX с StreamPaint@0x3840
	ld a,e
	cp 0x40
	jp c, l100e_hud
	jp vec_tile_r
l100e_hud:
	pop af
	pop hl
	ret
	.include "_hero_u2.asm"
xl_c2:
	xor a
	ld (hx_hstep), a
	jp xl_0
	ds 0x1061-$
v1061:	pop hl
	ret
; (1063–107Ch: была запись регистра AY беты — никто не зовёт) ---
xr_0:				; D = 80h + столбец, E = строка экрана
	ld a, d
	ld (xr_h0 + 1), a	; красная плоскость
	add a, 0x20
	ld (xr_h1 + 1), a	; синяя
	add a, 0x20
	ld (xr_h2 + 1), a	; жёлтая
	jp xr_1
be_d3:				; (be_d) шаг на 2 точки влево: разницей, без стирания
	ld a, BE_D
	jp be_d2
	ds 0x107d - $
	jp vec_wrreg	; ПАТЧ: было out (0x15),a / ret (зеркало+режимы)
	jp kv_wrdat	; ПАТЧ: было out (0x14),a / ret (kv_wrdat: УС глушит музыку)
	db 0x3e,0xff,0xc9,0xaf,0xc9	; RDPSG-заглушка (честный джойстик идёт через vec_gtstck)
v1088:	push bc
	push de
	push hl
	ld hl,0x10c6
	ld (hl),0xff
	and 0x0f
	ld l,a
	ld h,0x00
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,0x10c7
	add hl,de
	ld b,0x08
	ld c,0xfe
	ld d,0x00
v10a3:	ld e,(hl)
	push hl
	ld hl,0x0e5a
	add hl,de
	ld a,(hl)
	pop hl
	inc hl
	and (hl)
	jp nz,v10b7
	ld a,(0x10c6)
	and c
	ld (0x10c6),a
v10b7:	inc hl
	ld a,c
	rlca
	ld c,a
	dec b
	jp nz,v10a3
	pop hl
	pop de
	pop bc
	ld a,(0x10c6)
	ret
; Таблица клавиш MSX (10C7h + 16 × ряд): игра спрашивает только ряды 0, 7 и 8 (три вызова 1088h ниже),
; на месте рядов 1–6 и 9–10 — вывод пчелы на поле (xr_*)
	db 0xff,0x02,0x01,0x02,0x02,0x02,0x04,0x02,0x08,0x02,0x10,0x02,0x20,0x02,0x40,0x02
	db 0x80
; --- пчела на поле (LUT E0h): сплошная белая на любом фоне без буфера. Строки фона там повторяются по
; горизонтали, поэтому фон строки берём из столбца 31 (пчела правее X = 231 не бывает): XOR маски с
; (фон ^ белый) даёт белый, второй такой же XOR — снова фон. Красная (80h, xr_r), синяя, жёлтая плоскости ---
; Маски уже сдвинуты (be_gen): страница BE_M — узор, BE_D — разница с положением на 2 точки правее.
; Блок = сдвиг X & 6 (по 64 Б), строка = 4 байта: столбцы 0, 1, 2 и пусто
xr_1:
	ld hl, xs_rows
	ld a, e
	sub (hl)
	ld (xr_lm + 1), a	; строка, на которой кончить
	ld a, (xs_pat)
	and 0x1f
	add a, a
	ld l, a			; первая строка (окно, шторка)
	ld a, (xs_x)
	and 6
	rrca
	rrca
	rrca
	add a, l
	ld l, a
xr_pg:
	ld h, BE_M		; самомод: BE_D на один вывод (be_d)
	ld sp, hl
	ld a, BE_M
	ld (xr_pg + 1), a
	ex de, hl
xr_l:
	jp xr_r			; маски строки и красная плоскость
xr_b:
	ld h, BE_BB		; фон (столбец 31, копия be_gen), синяя плоскость
	ld a, (hl)
	cpl
	ld d, a
xr_h1:
	ld h, 0
	and c
	xor (hl)
	ld (hl), a
	inc h
	ld a, d
	and b
	xor (hl)
	ld (hl), a
	inc h
	ld a, d
	and e
	xor (hl)
	ld (hl), a
	ld h, BE_BY		; фон, жёлтая плоскость
	ld a, (hl)
	or a
	jp z, xr_n
	ld d, a
xr_h2:
	ld h, 0
	and c
	xor (hl)
	ld (hl), a
	inc h
	ld a, d
	and b
	xor (hl)
	ld (hl), a
	inc h
	ld a, d
	and e
	xor (hl)
	ld (hl), a
xr_n:				; следующая строка
	dec l
	ld a, l
xr_lm:
	cp 0
	jp nz, xr_l
	jp xs_ret
be_d2:				; (be_d) без стирания: новая — разницей
	ld (xr_pg + 1), a
	jp be_d4
	ds 0x1137 - $
	db 0x01,0x40,0x01,0x80,0x01,0x04,0x00,0x01,0x00,0xff,0x00,0x08,0x00,0xff,0x00,0x04
	db 0x07,0x80,0x01,0x01,0x00,0xff,0x00,0xff,0x00,0x10,0x00,0x20,0x00,0x80,0x00,0x40
xs_dr2:				; (xs_draw, SP сохранён) пчела на поле — своим циклом
	ld a, d
	cp 0xe0
	jp nc, xo_ent
	ld a, (xo_rec)
	cp 0x21
	jp xr_8
be_u:				; A = X пчелы: NZ — фон строки одинаков (поле; лес левее ствола), Z — через буфер XO
	cp 193
	ret c
	ld a, (xo_bf)
	or a
	ret
be_g0:
	ld a, (XS_OLD + 0x50)	; пчела появилась (нарисованная скрыта) — построить таблицы
	cp 0xbf
	ret c
	push hl
	jp be_gen
	ds 0x1177 - $
v1177:	ex de,hl
	ld (0x117d),hl
	ex de,hl
	ret
	db 0x00,0x00
v117f:	push hl
	push af
	ld hl,(0x117d)
	inc hl
	ld (0x117d),hl
	dec hl
	ld a,0x3f
	and h
	cp 0x18
	jp c,vec_col_st1
	cp 0x20
vw_put:				; HL — место, A = старший байт, CF — узоры спрайтов
	ld h,a
	jp c,vec_swz	; свизл-запись: база 0x18xx -> 0xF8xx
	sub 0x38
	cp 3
	jp c,vec_tile_r		; карта тайлов 38h–3Ah
	pop af
	ld (hl),a
	pop hl
	ret
	jp vec_col_st1	; ПАТЧ: дроп цветов -> склад (поточная)
; (11AD–11BE: было MSX-чтение VRAM со счётчиком 117Dh — никто не зовёт, 09.12)
xr_8:				; (xs_dr2) Z — запись 8, красная (hr_9); остальные — обычный XOR
	ld a, (xs_x)
	jp z, hr_9
	and 7
	jp xs_dr3
kvl_e:				; (_edge.asm)
	ld hl, 0x1450
	jp l4185_s		; без лишней жизни
	ds 0x11bf - $
	jp xf_11bf	; 0x11BF: отсев «тот же тайл» (_fastput.asm), полный путь — 0x11C2
v11c2:	cp 0x18
	jp c,vec_col_st2
	cp 0x20
	ld l,e
	jp vw_put
	ds 0x11e1-$		; свободно
	jp vec_col_st2	; ПАТЧ: дроп цветов -> склад (byDE)
v11e4:	ld a,(de)
	ret
add_a_hl:
	add a,l
	ld l,a
	ret nc
	inc h
	ret
add_a_de:
	add a,e
	ld e,a
	ret nc
	inc d
	ret
INT_Handler:
	push af
	push bc
	push de
	push hl
	push hl
	ld hl,(vreg_IX)
	ex (sp),hl
	di
	in a,(0x99)
	nop			; звук тикает в хвосте блиттер-ISR (vec_irq_snd)
	nop
	nop
	ld hl,isr_reentry_flag
	ld (0x1209),a
	ld a,(hl)
	and 0x01
	ld a,0x00
	jp nz,v122b
	ld (hl),0x01
	ei
	ld a,(0x1402)
	and 0x40
	call nz,v126b
	call MainGameLoop
	di
	ex (sp),hl
	ld (vreg_IX),hl
	pop hl
	pop hl
	pop de
	pop bc
	xor a
	ld (isr_reentry_flag),a
	pop af
	ei
	ret
v122b:	ex (sp),hl
	ld (vreg_IX),hl
	pop hl
	pop hl
	pop de
	pop bc
	pop af
	ei
	ret
v1236:	di
	ld sp,0x1800
	ld hl,0x1400
	ld de,0x1401
	ld bc,0x03ff
	xor (hl)
v1244:	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	dec bc
	ld a,b
	or c
	jp nz,v1244
	ld a,0x01
	ld (isr_reentry_flag),a
	call l431f
	call l446f
	xor a
	ld (isr_reentry_flag),a
	ei
	jp vec_main		; halt + INT_Handler вне IRQ
jp_CASE_A:
	add a,a
	pop hl
	call add_a_hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	ex de,hl
	jp (hl)
v126b:	ld a,(0x1402)
	ld (0x1274),a
	and 0x10
	ld a,0x00
	jp nz,v1283
	call vec_gtstck	; ПАТЧ: было xor a/and 0x3f — джойстик-ввод был заглушен
v127b:	ld hl,0x1409
	ld c,(hl)
	ld (hl),a
	dec hl
	ld (hl),c
	ret
v1283:	ld bc,0x57aa
	ld a,b
	call v1088
	cpl
	rrca
	and 0x20
	ld e,a
	inc b
	ld a,b
	call v1088
	cpl
	rrca
	rrca
	ld b,a
	and 0x04
	or e
	ld c,a
	ld a,b
	rrca
	rrca
	ld b,a
	and 0x18
	or c
	ld c,a
	ld a,b
	rrca
	and 0x03
	or c
	jp v127b
v12ac:	ld a,0x50
	call v1088
	cpl
	and 0x1e
	rra
	dec a
	cp 0x08
	ret nc
	ld hl,0x12d4
	call add_a_hl
	ld a,(hl)
	cp 0xff
	ret z
	ld (0x1402),a
	xor a
	ld (0x1401),a
	ld a,0x08
	ld (0x1400),a
	call st_key		; l444d; запомнить, что старт — с живой клавиши
	pop hl
	ret
	db 0x00,0x20,0xff,0x10,0xff,0xff,0xff,0x30
MainGameLoop:
	ld hl,0x1403
	inc (hl)
	ld a,(0x1402)
	and 0x40
	call nz,l459f
	ld a,(0x1400)
	ld c,a
	cp 0x12
	jp nc,v12f6
	cp 0x08
	jp nc,v12f9
v12f6:	call v12ac
v12f9:	ld a,c
	call jp_CASE_A
	dw 0x1325
	dw 0x1328
	dw 0x133d
	dw 0x134f
	dw 0x135a
	dw 0x136d
	dw 0x1375
	dw 0x1388
	dw 0x13a9
	dw l4052
	dw l409c
	dw l40c0
	dw l40e1
	dw l411e
	dw l4136
	dw l4157
	dw l41bb
	dw l4201
	dw l41bb
	dw l4210
l1325:
	jp l41b6
l1328:
	ld a,(0x140b)
	or a
	jp z,v1337
	call l43bf
	ret p
	xor a
	ld (0x140b),a
v1337:	call l49d6
	jp l41b6
l133d:				; ML_2 (прокрутка KONAMI) не наступает: l49d6 ставит фазу 3
	jp l41b1
; --- лишний кадр по часам ВИ53 (hx_sndn): звук + ещё один шаг логики (xs_tick — счётчик) ---
kvn_c:				; чит, N на замке (kvf_n)
	ld a, 0xf0
	ld (PlayerX), a
	ret
	ds 1
xl_c:				; из xm_go: была клетка под героем — перерисовать (xl_c2, xl_0)
	jp xc_p			; и перекладка, отложенная кадром вывода
pal_y2:				; (pal_y1)
	rrca
	ret c			; лес
	jp pal_y3
	ds 0x134f-$
l134f:
	ld hl,0x1404
	dec (hl)
	ret nz
	call l4614
	jp l41b6
l135a:
	ld a,0xff
	ld (0x140f),a
	call l464c
	ret c
	ld hl,l4919
	call ti_on		; l442d; титул готов — включить цвета
	xor a
	jp l41b3
l136d:
	ld hl,0x1404
	dec (hl)
	ret nz
	jp l41b1
l1375:
	ld a,0xff
	ld (0x140f),a
	call l43bf
	ret p
	call l5841
	xor a
	ld (0x140f),a
	jp l41b6
l1388:
	call l5850
	ld hl,0x140c
	xor a
	cp (hl)
	jp nz,v139c
	inc hl
	inc hl
	cp (hl)
	ret z
	ld a,0x11
	jp v13a3
v139c:	ld a,0x01
	ld (0x140b),a
	xor a
	ld (hl),a
v13a3:	ld (0x1400),a
	jp l41b1
l13a9:
	ld a,(0x1401)
	call jp_CASE_A
	dw st_go		; с клавиши — сразу в игру; иначе l13b3 (титул ещё раз, как MSX)
	dw l4000
l13b3:
	ld a,0x50
	ld (0x1404),a
v13b8:	call l43bf
	jp p,v13b8
	call l4614
	call l4033
	ld a,0x9c
	call SelectMUSIC_A
	ld a,0x50
	ld (0x1404),a
	ld hl,0x1401
	inc (hl)
	ret
