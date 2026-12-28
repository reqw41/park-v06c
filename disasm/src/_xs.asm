; ===================================================================
; XS — спрайты XOR (этап 1, docs/PLAN_KV10.md, схема King's Valley 1.0)
; Живёт на месте развёрнутых процедур сдвига старого блиттера 0x02E5–0x0D33.
;
; Список игры 0x3B00 (32 × [Y,X,P,цвет], публикует l56f7) сравнивается с
; нарисованным XS_OLD (0x0D00): изменилась запись — стереть старую тем же XOR и
; нарисовать новую. Неподвижные не стоят ничего, порядок не важен, фон не
; сохраняется (просвечивает сквозь спрайт — решение владельца 08.12).
; Запись видима: список включён (0x3B00 ≠ D0), Y < 0xBF, цвет ≥ 2.
; Плоскость — по цвету (LUT 0x0E72), сдвиг X&7, строка = ~(Y+0x18)−1
; (HUD +24), паттерн 16×16 из свизла F800+ (как у старого блиттера).
;
; Фон под спрайтами перерисовывает только отрисовка клетки (vtr_body);
; она снимает (XOR) задевающие клетку спрайты до записи и возвращает после
; (xs_vin / xs_vout), так что XOR на экране всегда сходится.
; ===================================================================
XS_NEW	equ 0x3b00

; --- кадровый вход из ISR (0x020A), прерывания закрыты ---
xs_frame:			; SP уже сохранён в 0x0E4F (0x0207); кадр посчитан (fr_isr)
	ld a, (xs_bdirty)
	or a
	call nz, xs_bclr	; паттерны переписаны: забыть границы строк
	ld a, (xs_init)
	or a
	jp nz, xs_go
	inc a
	ld (xs_init), a		; первый кадр: ничего не нарисовано (бут копирует 3B00 в 0E82)
	ld hl, XS_OLD
	ld b, 32
xi_lp:
	ld (hl), 0xd0
	inc hl
	inc hl
	inc hl
	inc hl
	dec b
	jp nz, xi_lp
	call xs_cnt0
xs_go:
	ds 2			; свободно
	ld a, (XS_NEW)
	cp 0xd0
	jp z, xs_off
	call xs_dck		; шторка сдвинулась — xs_off
	call hx_frame0		; волосы жизней — face_ov; непрозрачный герой (записи 4–7) — до цикла XOR
	jp xs_end		; записи разобрал xs_top (_xs_top.asm); перекладка героя, если отложена
; --- одна запись: HL = новая, DE = нарисованная (L = E): стереть, нарисовать, запомнить ---
xs_d0:
	push hl
	push de
	ex de, hl
	push hl
	call xs_draw		; стереть старую (если видима)
xs_d8:
	pop hl
	ld b, 0xff
	call xs_cnt		; её столбцы: −1
	pop de
	pop hl
	push hl
	push de
	push hl
	call xo_new		; нарисовать новую (если видима)
	pop hl
	ld b, 1
	call xs_cnt		; её столбцы: +1
	pop de
	pop hl
	ld b, 4
xs_cp:
	ld a, (hl)
	ld (de), a
	inc l
	inc e
	dec b
	jp nz, xs_cp
	ret

	.include "_xs_pass.asm"

; --- список выключен (постройка сцены): стереть всё нарисованное ---
xs_off:
	call hx_hide_all	; герой: фон под ним назад
	ld a, 0xd0
	ld (XS_OLD + 0x10), a	; записи 4–7 — не нарисованы (цикл ниже их пропустит)
	ld (XS_OLD + 0x14), a
	ld (XS_OLD + 0x18), a
	ld (XS_OLD + 0x1c), a
	ld hl, XS_OLD
	ld c, 32
	ld b, 0			; B = была нарисована хоть одна (иначе таблицы уже чистые)
xo_lp:
	ld a, (hl)
	cp 0xd0
	jp z, xo_nx		; уже стёрта
	inc b
	push bc
	push hl
	call xs_draw
	pop hl
	pop bc
	ld (hl), 0xd0		; больше не нарисована
xo_nx:
	inc hl
	inc hl
	inc hl
	inc hl
	dec c
	jp nz, xo_lp
	ld a, b
	or a
	call nz, xs_cnt0	; маски и счётчики — только если было что стирать
	ld a, (xs_cdn)		; шторка — новая (xs_dck)
	ld (xs_cd), a
	jp v0e4e

; --- главный цикл: шаг логики, как только наступил новый кадр ---
; Шаг длиннее кадра не теряет следующий кадр (как было с halt после шага):
; счётчик уже взведён — следующий шаг идёт сразу. Прерывание ставит 1, а за кадры,
; потерянные длинным прерыванием, hx_sndn добавляет ещё (до 3): темп 1 шаг на кадр.
xs_main:
	di
	call fr_poll		; кадр, чьё прерывание потерялось под di внутри шага
	ld a, (xs_tick)
	or a
	jp nz, xm_go
	ei
	halt			; ei+halt: прерывание примется только на halt
	jp fr_sync
xm_go:
	dec a			; счётчик кадров: пропущенное прерывание (hx_sndn, xl_*) даёт лишний шаг
	cp 3
	jp c, xm_g0
	ld a, 2			; в запасе до двух шагов (выбор владельца: с тремя на верёвку труднее
xm_g0:				; запрыгнуть — рывки догона); после постройки экрана — не больше двух подряд
	ld (xs_tick), a
	ei
	ld a, (kv_pause)	; пауза (ВК): шага нет; АР2 — выход на титул
	or a
	jp nz, xm_pz
	call INT_Handler	; логика; палитра — в ISR (pal_isr_gate)
	di
	call xs_hpub		; герой — сразу по итогу шага (в лад с тайлами, напр. верёвкой)
	call xl_c		; клетка под героем в этом шаге (hx_hstep) — перерисовать по итогу шага
	ei
	jp xs_main
xm_pz:
	ld a, (kv_quit)
	or a
	call nz, kvl_q		; kv_quit_do или L (_edge.asm)
	jp xs_main

; --- XOR одной записи. HL = [Y,X,P,цвет]; невидимую пропускает ---
; Клоббер: всё. SP восстанавливается (рисование — pop из паттерна).
xs_draw:
	ld a, (hl)
	cp 0xbf
	ret nc
	add a, 0x18		; HUD на строку выше (+24), как старый блиттер
	cpl
	dec a
	ld e, a			; верхняя строка экрана
	inc hl
	ld a, (hl)
	ld (xs_x), a
	ld (xo_rec), hl
	inc hl
	ld b, (hl)		; паттерн
	inc hl
	ld a, (hl)
	and 0x0f
	cp 2
	ret c
	add a, 0x72		; LUT цвет -> плоскость (0x0E72)
	ld l, a
	ld h, 0x0e
	ld a, (xs_x)
	and 0xf8
	rrca
	rrca
	rrca
	add a, (hl)
	ld d, a			; плоскость + столбец
	ld a, b			; адрес паттерна: свизл F800+ (как 0x02C5–0x02D4)
	and 0xfc
	rlca
	rlca
	rlca
	ld h, a
	and 0xe0
	ld l, a
	ld a, h
	sub l
	add a, 0xf8
	ld h, a
	ld (xs_pat), hl
	ld a, b			; границы непустых строк паттерна (кэш xs_bnd)
	and 0xfc
	rrca			; номер*2
	add a, xs_bnd & 0xff
	ld l, a
	ld a, xs_bnd >> 8
	adc a, 0
	ld h, a
	ld a, (hl)
	cp 0xff
	call z, xs_bcalc
	ld a, (hl)		; первая непустая строка
	inc hl
	ld c, (hl)		; число строк
	inc c
	dec c
	ret z			; пустой паттерн: нечего рисовать
	ld b, a
	ld a, e
	sub b
	ld e, a			; экранная строка первой непустой
	ld a, b
	add a, a
	ld hl, (xs_pat)
	add a, l
	ld l, a
	ld a, h
	adc a, 0
	ld h, a
	ld (xs_pat), hl
	call xs_clip		; шторка MSX; ставит xs_rows
	ld hl, 0
	add hl, sp
	ld (xs_sp), hl
	jp xs_dr2		; пчела на поле — xr_0; остальным A = X & 7
xs_dr3:
	jp nz, xs_sh
	ld hl, (xs_pat)
	ld sp, hl
	ld a, (xs_rows)
	ld b, a
x0_lp:				; X&7 = 0: два столбца
	pop hl			; H = левый байт, L = правый
	ld a, (de)
	xor h
	ld (de), a
	inc d
	ld a, (de)
	xor l
	ld (de), a
	dec d
	dec e
	dec b
	jp nz, x0_lp
	jp xs_ret
xs_sh:				; X&7 = s: три столбца, сдвиг влево на 8−s
	dec a
	add a, a
	ld c, a
	ld b, 0
	ld hl, xs_ch
	add hl, bc		; вход в цепочку: 2×(s−1) байт
	ld (xs_jp+1), hl
	ld hl, (xs_pat)
	ld sp, hl
	ld a, (xs_rows)
	ld b, a
xs_rw:
	pop hl
	xor a
xs_jp:
	jp xs_ch		; самомод
xs_ch:
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	add hl, hl
	rla
	ld c, a			; A:H:L = столбцы d, d+1, d+2
	ld a, (de)
	xor c
	ld (de), a
	inc d
	ld a, (de)
	xor h
	ld (de), a
	inc d
	ld a, (de)
	xor l
	ld (de), a
	dec d
	dec d
	dec e
	dec b
	jp nz, xs_rw
xs_ret:
	ld hl, (xs_sp)
	ld sp, hl
	ret

; --- клетка фона: XOR всех нарисованных спрайтов, задевающих клетку ---
; HL = тень NT (0x38xx–0x3Axx), как у vtr_body. Сохраняет все регистры.
xs_tile:
	push af
	push bc
	push de
	push hl
	xor a
	ld (xs_hit), a
	ld a, l
	and 0x1f
	ld e, a
	add a, xs_cnt_t & 0xff
	ld c, a
	ld a, xs_cnt_t >> 8
	adc a, 0
	ld b, a
	ld a, (bc)
	or a
	jp z, xt_end		; в столбце нет нарисованных спрайтов (счётчик)
	ld a, l
	and 0xe0
	rrca
	rrca
	ld c, a			; строка*8
	ld a, h
	sub 0x38
	rrca
	rrca			; треть*0x40
	add a, c
	sub 16
	ld (xs_ty), a		; 8R−16: спрайт (строки Y+1..Y+16) задевает клетку, если Y − это ≤ 22
	ld d, XS_MASK >> 8	; DE = маска k=0 (E = столбец)
	ld hl, XS_OLD
xt_k4:				; 4 группы по 8 записей
	ld a, (de)
	call xt_scan
	ld a, e
	add a, 64
	ld e, a
	ld a, l
	add a, 32
	ld l, a
	cp 0x80
	jp nz, xt_k4
	jp xt_end

; --- спрайты 8k..8k+7 по маске A (HL = XS_OLD + 32k): задевающие клетку по Y — XOR ---
; Сохраняет DE, HL.
xt_scan:
	or a
	ret z
	push de
	push hl
	ld b, a
	call xt_set		; C = 8R−16; окно строк для xs_clip (_boot_vec.asm)
	ld a, b
	or a			; CY = 0
xt_lp:
	rra			; CY = бит записи (бит в маске — только у записей с Y < BFh)
	ld b, a
	jp nc, xt_nx
	ld a, (hl)
	sub c
xt_thr:	cp 23			; ширина окна по Y (hx_box ставит 31)
	jp nc, xt_nx		; по Y клетку не задевает
	push bc
	push hl
	call xs_draw
	pop hl
	pop bc
	ld a, 32
	ld (xs_hit), a		; было что снимать (32 — и бит строк для hd_lo): xs_vout повторит проверку
xt_nx:
	inc l
	inc l
	inc l
	inc l
	ld a, b
	or a
	jp nz, xt_lp
	jp xt_rst
xt_end:
	pop hl
	pop de
	pop bc
	pop af
	ret

; --- границы непустых строк паттерна: HL = ячейка [первая, число] ---
; Считает по (xs_pat); сохраняет HL, DE.
xs_bcalc:
	push de
	push hl
	ld hl, (xs_pat)
	ld c, 0			; строка
	ld d, 0xff		; первая непустая (нет)
	ld e, 0			; последняя непустая + 1
xb_l:
	ld a, (hl)
	inc hl
	or (hl)
	inc hl
	jp z, xb_n
	ld a, d
	cp 0xff
	jp nz, xb_s
	ld d, c
xb_s:
	ld a, c
	inc a
	ld e, a
xb_n:
	inc c
	ld a, c
	cp 16
	jp nz, xb_l
	pop hl
	ld a, d
	cp 0xff
	jp nz, xb_ok
	xor a
	ld d, a
	ld e, a
xb_ok:
	ld (hl), a		; первая
	inc hl
	ld a, e
	sub d
	ld (hl), a		; число
	dec hl
	pop de
	ret
xs_swz:				; бывший vec_swz: запись паттерна спрайта (свизл в F8xx)
	ld a, 1
	ld (xs_bdirty), a
	ld a, h
	or 0xe0
	ld h, a
	jp v0f6c
xs_bclr:
	xor a
	ld (xs_bdirty), a
	ld hl, xs_bnd
	ld b, 128
	ld a, 0xff
xbc_l:
	ld (hl), a
	inc hl
	dec b
	jp nz, xbc_l
	ret

; --- маски столбцов: B = 1 поставить / FF снять бит видимой записи HL = [Y,X,P,цвет] ---
; HL указывает в XS_OLD или XS_NEW (страницы выровнены: L = 4*номер). Бит номера i — в
; XS_MASK + (i>>3)*64 + столбец, столбцы X>>3, +1 и +2 при X&7 (как рисует xs_draw).
xs_cnt:
	ld a, (hl)
	cp 0xbf
	ret nc
	ld a, l
	rrca
	rrca
	ld e, a			; номер записи 0..31
	inc hl
	ld c, (hl)		; X
	inc hl
	inc hl
	ld a, (hl)
	and 0x0f
	cp 2
	ret c
	ld a, e
	and 0x18
	rlca
	rlca
	rlca			; (i>>3)*64
	ld d, a
	ld a, c
	rrca
	rrca
	rrca
	and 0x1f
	add a, d
	ld l, a
	push hl
	ld a, c			; счётчики столбцов (быстрый отсев в xs_tile)
	rrca
	rrca
	rrca
	and 0x1f
	add a, xs_cnt_t & 0xff
	ld l, a
	ld a, xs_cnt_t >> 8
	adc a, 0
	ld h, a
	ld a, (hl)
	add a, b
	ld (hl), a
	inc hl
	ld a, (hl)
	add a, b
	ld (hl), a
	ld a, c
	and 7
	jp z, xc_m
	inc hl
	ld a, (hl)
	add a, b
	ld (hl), a
xc_m:
	pop hl
	ld h, XS_MASK >> 8
	ld a, e
	and 7
	add a, xs_bit & 0xff
	ld e, a
	ld d, xs_bit >> 8
	ld a, (de)		; маска бита
	inc b
	jp z, xc_clr		; B было FF
	ld e, a
	or (hl)
	ld (hl), a
	inc l
	ld a, e
	or (hl)
	ld (hl), a
	ld a, c
	and 7
	ret z
	inc l
	ld a, e
	or (hl)
	ld (hl), a
	ret
xc_clr:
	cpl
	ld e, a
	and (hl)
	ld (hl), a
	inc l
	ld a, e
	and (hl)
	ld (hl), a
	ld a, c
	and 7
	ret z
	inc l
	ld a, e
	and (hl)
	ld (hl), a
	ret
xs_bit:	db 1, 2, 4, 8, 16, 32, 64, 128
xs_cnt0:
	ld hl, xs_cnt_t
	ld b, 34
	xor a
xc0_t:
	ld (hl), a
	inc hl
	dec b
	jp nz, xc0_t
	jp xs_cnt0m

; --- врезки в отрисовку клетки (вместо 3/4 байт, размер сохранён) ---
xs_vin:				; вместо «di / push de / push bc» в vtr_body
	di
	push hl
	ld hl, vs_cv		; кэш цвета строки — только внутри клетки
	ld (hl), 0
	pop hl
	call xs_tile
	call hx_cell		; клетка под героем: герой — в буфер, до xs_vout (_hero_box.asm)
	push de
	push bc
	jp vtr_body3
xs_vout:			; вместо «ld hl,(vtr_sp) / ld sp,hl» в vtr_exit
	ld hl, (vtr_sp)
	ld sp, hl
	ld hl, (vtr_hlt)
	call hx_cpchk		; клетка под героем — в буфер фона (до возврата XOR-спрайтов)
	ld a, (xs_hit)		; xs_vin не нашёл спрайтов на клетке — возвращать нечего
	or a
	call nz, xs_tile
	jp vx4_p

	.include "_kvkeys.asm"	; управление как в KV 1.0
	.include "_fastput.asm"	; отсев повторной записи тайла

xs_init:	db 0
xs_bdirty:	db 1		; 1 = кэш границ недействителен (vec_swz, hero_mirror)
xs_rows:	db 0
hx_hstep:	db 0
hx_cpbc:	dw 0		; клетка под героем: B = 8R − 16, C = столбец (hx_cell)
hx_cpchk:
	ld a, (hx_cp)
	or a
	ret z
	xor a
	ld (hx_cp), a
	push hl
	call hx_ccopy
	pop hl
	ret
hd_bt:				; ярус 1 (32 строки, в рамке есть спрайты)
	ld a, 1
	call dt_p
	ld hl, (hx_ylo)
	push hl
	ld a, (hx_gn + 6)
	ld (hx_ylo), a
	call hx_ubx		; спрайты строк нижнего яруса — на место
	pop hl
	ld a, (hx_gn)
	ld h, a			; рамка остатка: до низа верхнего яруса
	ld (hx_ylo), hl
	jp hd_t0
	ds 0x0840-$		; данные и герой — на прежних адресах
xs_tick:	db 0
xs_x:	db 0
xs_tc:	db 0
xs_hit:	db 0		; xs_tile снял хоть один спрайт
xs_ty:	db 0
xs_sp:	dw 0
xs_pat:	dw 0
xs_cnt_t: ds 34		; число нарисованных спрайтов, задевающих столбец 0..33 (быстрый отсев)

xs_bnd:	ds 128		; по паттерну (P>>2): первая непустая строка, число строк; FF = не считано

	.include "_hero_draw.asm"	; вывод яруса героя, часть 1
	ds 0x0980-$		; (если отрицательно — код XS дорос до буфера героя)
	ds 128			; буфер фона героя, плоскость 0 (HX_P0, см. _hero.asm)
	.include "_hero_draw2.asm"	; 0A00–0A7F
	ds 0x0a80-$
	ds 128			; буфер фона героя, плоскость 1 (HX_P1)
XS_MASK:			; маски столбцов: бит записи i в (i>>3)*64 + столбец (0..33);
	ds 34			; столбцы 34–63 каждого блока не нужны — там код
; --- шторка для XOR-спрайтов (из xs_draw): E = верхняя строка, C = строк. Над полосой —
; только строки выше неё; начало в полосе — спрайт не виден (низ ниже полосы не рисуем) ---
xs_clip:
	ld a, (xs_cd)
	or a
	jp z, xcl_s
	sub e			; D − E
	jp nc, xcl_in
	cpl
	inc a			; E − D: строк выше полосы
	cp c
	jp nc, xcl_s
	ld c, a
xcl_s:
	jp xs_wcl		; окно строк xt_scan (_boot_vec.asm)
xcl_in:
	cp 16
	jp nc, xcl_s		; ниже полосы
	pop hl			; в полосе: не рисовать (выход из xs_draw)
	ret
	ds 64 - ($ - XS_MASK)
	ds 34
; --- шторка MSX (кадр, xs_go; A = Y записи 0): записи 0–3 на одной высоте Y (80h ≤ Y < BFh)
; прячут спрайты 4+ на строках Y+1…Y+16. Сдвинулась — всё стереть по старой (xs_off),
; со следующего кадра рисовать по новой ---
xs_dck:
	ld c, 0
	cp 0xbf
	jp nc, xd_1
	cp 0x80
	jp c, xd_1
	cpl
	add a, 0xe7
	ld c, a
xd_1:
	ld hl, xs_cd
	ld a, c
	cp (hl)
	ret z
	inc hl
	ld (hl), a		; xs_cdn
	pop hl
	jp xs_off
	ds 128 - ($ - XS_MASK)
	ds 34
xs_cnt0m:			; маски: только столбцы 0–33 каждого блока
	ld hl, XS_MASK
xc0_k:
	ld b, 34
xc0_l:
	ld (hl), 0
	inc l
	dec b
	jp nz, xc0_l
	ld a, l
	add a, 30
	ld l, a
	jp nc, xc0_k
	ret
xf_p:
	call hx_xf
	jp fr_poll
be_k2:
	inc bc
	jp be_k3
	ds 192 - ($ - XS_MASK)
	ds 34
hx_c2p:				; (hx_sbs) лёжа: RN = 8 + 8 (коробка 16 строк), столбец 2 — мимо
	ld a, 8
	ld (hx_gn + 5), a
	ld (hx_gn + 11), a
	ld hl, 0xc3 | ((hd_rz & 0xff) << 8)	; jp hd_rz
	ld a, hd_rz >> 8
	jp hcp
hx_c2u:				; столбец 2 на место: ld a, c / or b / ld c, a
	ld hl, 0xb079
	ld a, 0x4f
hcp:
	ld (hx_c2 + 1), hl
	ld (hx_c2 + 3), a
	ret
	ds 256 - ($ - XS_MASK)
	.include "_hero_prep.asm"	; 0C00–0C7F
	ds 0x0c80-$
	ds 128			; буфер фона героя, плоскость 2 (HX_P2)
XS_OLD:	ds 128			; нарисованный список (32 × [Y,X,P,цвет]), страница как у 3B00

; --- мёртвые входы старого блиттера (sv_rest, vec_hero_pre, hs_rfm не вызываются):
; ловушка, если туда кто-то попадёт ---
sv_skpd:
rgo:
rcalc:
	di
	halt
