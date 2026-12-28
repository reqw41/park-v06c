; _hero.asm — непрозрачный герой (решение владельца 08.12: герой без наложения на фон).
; Записи 4–7 списка (3B10–3B1F): ярус 0 = записи 4 (сверху) и 5, ярус 1 = 6 (сверху) и 7
; (ярус 1 всегда на 16 строк ниже — иначе ярус 1 не рисуется, hx_clip).
; Слой — одна плоскость (LUT 0E72h). Пиксели записи 4/6 закрывают 5/7 (приоритет MSX).
; Фон под героем — в буфере по МЕСТУ на экране: плоскость p, байт (строка & 31, столбец & 3)
; → страница HX_Pp, младший 80h | (столбец & 3) << 5 | (строка & 31). Герой не выше 32 строк и
; не шире 4 столбцов, поэтому перекладка идёт на месте: (1) фон назад там, где герой был и не
; будет; (2) фон в буфер там, где героя не было; (3) ярусы из буфера с маской, сверху вниз.
; Пустой фон на месте героя не появляется ни на миг. Вывод сверху вниз медленнее луча: если
; начать, когда луч уже ниже верха героя (или успеть до его прихода), разрыва нет — часы
; луча по ВИ53 (_hero_bw.asm). Чужие XOR-спрайты рамки на время перекладки снимаются (hx_ubx).
; Клетка фона под героем (xs_vin) снимает героя (hx_hid), конец шага рисует его снова.
HX_LUT	equ 0x0e72
HX_P0	equ 0x09		; страницы буфера фона (младшие 80h–FFh): плоскости 0, 1, 2
HX_P1	equ 0x0a
HX_P2	equ 0x0c

; --- кадр (xs_go, до цикла XS): герой сменился или снят — записи в XS_OLD, перекладка ---
hx_frame:
	call hf_set		; hx_pend = 1: после шага сверить ещё раз; NZ — герой снят
	ds 1
	jp nz, hxf_go
	ld hl, XS_NEW + 0x10
	ld de, XS_OLD + 0x10
	ld b, 16
hxf_c:
	ld a, (de)
	cp (hl)
	jp nz, hxf_go
	inc l
	inc e
	dec b
	jp nz, hxf_c
	ret
hxf_go:
	ld hl, XS_NEW + 0x10	; цикл XS записи 4–7 пропустит
	ld de, XS_OLD + 0x10
	ld b, 16
	call hx_cpb
	call hx_gall
	call hx_bprep
	jp c, hx_doit		; часов луча нет — сразу
	call hx_bchk
	jp nc, hx_doit		; успеваем до луча или луч уже ниже верха героя
	ld a, 2
	ld (hx_pend), a		; иначе — в основном цикле после шага логики (xc_p)
	ret

; --- конец цикла XS (вместо jp 0E4Eh): отложенная перекладка ---
xs_end:				; отложенного героя рисует основной цикл после шага (xl_c); здесь — только на паузе
	ld a, (kv_pause)
	or a
	jp z, v0e4e
	xor a
	ld (hx_pend), a
	call kv_frame		; звук и клавиши — пока луч идёт к герою (хвост ISR их пропустит)
	call hx_bpw		; срок героя заново (xs_bwd0 его занимал) и ждать луч
	call hx_doit
	ld hl, (0x0e4f)
	ld sp, hl
	jp v0e54		; хвост ISR после call kv_frame

; --- конец шага, герой снят клеткой (xm_go, di): нарисовать по свежему списку ---
hx_mshow:
	ld a, (XS_NEW)
	cp 0xd0
	ret z			; список выключен — героя нет
	ld hl, XS_NEW + 0x10
	ld de, XS_OLD + 0x10
	ld b, 16
	call hx_cpb
; --- нарисовать героя по XS_OLD+10h ---
hx_show_all:
	call hx_gall
; --- перекладка: нарисованный (hx_g) → новый (hx_gn) ---
hx_doit:
	call hx_u0
	call hx_uold
	ld hl, XS_OLD + 0x10
	call hx_unew
	call hx_ubx		; XOR-спрайты рамки долой
	ld hl, hx_g		; (1) фон назад: был и не будет
	ld de, hx_gn
	xor a
	call hx_xf
	ld hl, hx_gn		; (2) фон в буфер: будет и не был
	ld de, hx_g
	ld a, 1
	call xf_p		; и такт плеера, если кадр прошёл
	ld a, (hx_rs + 3)
	cp 4
	call z, hx_fix		; коробка в 4 столбца: свободный столбец яруса — фон
	call hd_lo		; (3) ярусы из буфера
	ld hl, hx_gn
	ld de, hx_g
	ld b, 12
	call hx_cpb		; B = 0
	ld a, (hx_g + 5)
	or a
	jp z, hsa_1
	inc b
hsa_1:
	ld a, (hx_g + 11)
	or a
	jp z, hsa_2
	inc b
	inc b
hsa_2:
	ld a, b
	ld (hx_drawn), a
	call hd_end
	jp hx_band		; шторка MSX (строки 145–160), затем спрайты рамки на место

; --- снять нарисованного героя (xs_off, клетка под героем) ---
hx_hide_all:
	ld a, (hx_drawn)
	or a
	ret z
	call hx_u0
	call hx_uold
	call hx_ubx
	xor a
	ld (hx_gn + 5), a	; нового нет: весь фон назад
	ld (hx_gn + 11), a
	ld hl, hx_g
	ld de, hx_gn
	call hx_xf
	xor a
	ld (hx_drawn), a
	ld (hx_g + 5), a
	ld (hx_g + 11), a
	jp hx_ubx

; --- новая геометрия обоих ярусов (hx_gn) и параметры вывода (hx_v) ---
hx_gall:
	call hx_c2u		; столбец 2 вывода яруса — на место (лёжа его снимает hx_sbs)
	xor a
	call hx_gnew
	ld a, 1
	call hx_gnew
; ярус 1 — ровно под ярусом 0 и не дальше столбца от него (иначе не рисуется);
; столбцы коробки у ярусов общие: от меньшего, 3 или 4
	ld a, (hx_gn + 5)
	or a
	ret z
	ld a, (hx_gn + 11)
	or a
	ret z
	ld a, (hx_gn)
	add a, 16
	ld b, a
	ld a, (hx_gn + 6)
	cp b
	jp nz, hx_sbs		; не друг под другом — может быть, рядом (лёжа)
	ld a, (hx_gn + 8)
	ld b, a
	ld a, (hx_gn + 2)	; C0
	sub b			; C0 − C1
	ret z
	ld c, 4
	inc a
	jp z, hcl_1		; C0 = C1 − 1: коробка от C0
	cp 2
	jp nz, hcl_x
	ld a, b			; C0 = C1 + 1: коробка от C1
	ld (hx_gn + 2), a
	jp hcl_2
hcl_1:
	ld a, (hx_gn + 2)
	ld (hx_gn + 8), a
hcl_2:
	ld a, c
	ld (hx_gn + 3), a
	ld (hx_gn + 9), a
	ret
hcl_x:
	xor a
	ld (hx_gn + 11), a
	ret
hx_gnew:
	ld (hx_t), a
	call hx_gptr
	ld de, 5
	add hl, de
	ld (hl), 0		; RN = 0, пока ярус не посчитан
	call hx_geo
	ret c
	call hx_vptr
	ex de, hl
	ld hl, hx_par
	ld b, 8
	jp hx_cpb
; ярус по геометрии HL: Z = задевает клетку (Y − (8R−16) ≤ 22 и столбец в [C, C+N))
hxc_t:
	ld a, (hl)		; Y
	sub b
	cp 23
	jp nc, hxc_no
	inc hl
	inc hl
	ld a, c
	sub (hl)		; столбец − C
	inc hl
	cp (hl)			; < N ?
	jp nc, hxc_no
	xor a			; Z
	ret
hxc_no:
	or 1			; NZ
	ret

; --- слой: HL = запись [Y,X,P,цвет] → A = плоскость (80/A0/C0), HL = паттерн (свизл F800+,
; как xs_draw); A = 0, HL = 0, Z — слоя нет (скрыт или цвет < 2) ---
hx_lay:
	ld a, (hl)
	cp 0xbf
	jp nc, hl_no
	inc hl
	inc hl
	ld b, (hl)		; паттерн
	inc hl
	ld a, (hl)
	and 0x0f
	cp 2
	jp c, hl_no
	add a, HX_LUT & 0xff
	ld l, a
	ld h, HX_LUT >> 8
	ld c, (hl)
	ld a, b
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
	ld a, c
	or a
	ret
hl_no:
	xor a
	ld h, a
	ld l, a
	ret

; --- геометрия яруса hx_t (записи XS_OLD+10h+8t: A, +4: B) → hx_gn, hx_par. CY — ярус пуст.
; Коробка яруса — все 16 строк, 3 столбца (при смене позы на месте фон не переносится) ---
hx_geo:
	ld a, (hx_t)
	add a, a
	add a, a
	add a, a
	add a, 0x14
	ld l, a
	ld h, XS_OLD >> 8
	push hl
	call hx_lay		; слой B
	ld (hx_pb), hl
	ld (hx_pb_pl), a
	pop hl
	jp z, hg_a
	ld (hx_er), hl		; опорная — B, если A нет
hg_a:
	ld a, l
	sub 4
	ld l, a
	push hl
	call hx_lay		; слой A
	ld (hx_pa), hl
	ld (hx_pa_pl), a
	pop hl
	jp z, hg_b
	ld (hx_er), hl
	jp hg_go
hg_b:
	ld a, (hx_pb_pl)
	or a
	scf
	ret z			; нет ни одного слоя
hg_go:				; геометрия: Y, E, C, N = 3, R0 = 0, RN = 16
	call hx_gptr
	ex de, hl
	ld hl, (hx_er)
	ld a, (hl)		; Y
	ld (de), a
	inc de
	ld b, a
	ld a, 0xe6
	sub b
	ld (de), a		; E (как xs_draw: ~(Y+18h)−1)
	inc de
	inc hl
	ld a, (hl)		; X
	ld c, a
	rrca
	rrca
	rrca
	and 0x1f
	ld (de), a		; C
	inc de
	add a, 0x80
	ld (hx_h0), a
	ld a, 3
	ld (de), a
	inc de
	xor a
	ld (de), a
	inc de
	ld a, 16
	ld (de), a
	ld a, c
	and 7
	ld (hx_s), a		; CY = 0
	ret


