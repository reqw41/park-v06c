; _boot_vec.asm: 0x0100+
	di
	xor a
	out (0x10),a
	ld sp,0x0100
	ld hl,0xc3f3
	ld (0x0000),hl
	ld hl,0x0100
	ld (0x0002),hl
	ld hl,int_vector_target
	ld (0x0039),hl
	ld hl,0x8000
	xor a
v011d:	ld (hl),a
	inc hl
	cp h
	jp nz,v011d
	ld hl,0x13dc
	ld a,0x18	; ПАТЧ: чистим только 0x13DC-0x17FF (0x1800+ = код-зона _edge;
			; 0x1E00-0x3AFF в образе нули, постройка сцен всё переписывает)
	ld c,0x00
v012a:	ld (hl),c
	inc hl
	cp h
	jp nz,v012a
	ld hl,0x0e82
	ld de,0x3b00
	ld b,0x80
	call memcpy_b
	ld a,0xc9
	ld (0x0038),a
	ei
	halt
	ld e,0x0f
	ld hl,pal_blk+15	; экран чёрный, пока титул не готов (ti_on)
v0147:	ld a,e
	out (0x02),a
	ld a,(hl)
	out (0x0c),a
	ex (sp),hl
	ex (sp),hl
	dec hl
	dec e
	out (0x0c),a
	jp p,v0147
	ld a,0xc3
	ld (0x0038),a
	ld (0x0008),a		; RST8/16 → opaque punch (ровно 18Б как ds9+ds9)
	ld hl, spr_punch_de
	ld (0x0009), hl
	ld (0x0010), a
	ld hl, spr_punch_hl
	ld (0x0011), hl
	ld a,0x88
	out (0x04),a
	jp v1236
; --- ярусы героя рядом (лёжа, удар о камень): записи 6–7 на той же высоте, на 16 точек
; правее или левее 4–5. Коробка — 16 строк и 4 столбца от левого яруса; сдвиг обоих ярусов 0
; (герой лёжа — по байту, до 4 точек от MSX), у яруса только 2 столбца (заплата hx_c2).
; Вход из hx_gall: A = Y1, B = Y0 + 16. (На месте мёртвого unpack_stream.) ---
hx_sbs:
	sub b
	cp 0xf0
	jp nz, hcl_x		; не на одной высоте
	ld hl, hx_gn + 2
	ld a, (hx_gn + 8)
	sub (hl)		; C1 − C0
	cp 2
	jp z, sbs_r
	cp 0xfe
	jp nz, hcl_x
	ld a, (hx_gn + 8)
	ld (hl), a		; ярус 1 левее: коробка от него
sbs_r:
	inc hl
	ld (hl), 4		; столбцов коробки
	ld a, (hx_v + 4)	; X & 7
	jp sbs_1		; _gfx_data.asm: округлить столбец, сдвиги — 0
be_k1:
	call z, be_k
	jp be_k2
	ds 42 - ($ - hx_sbs)
memcpy_b:
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	dec b
	jp nz,memcpy_b
	ret
VSCROLL	equ 0x07		; прокрутка экрана (порт 03); часы луча считают строку как VSCROLL − строка ОЗУ
int_vector_target:
	push hl
	push de
	push bc
	push af
	jp pal_isr_gate	; палитра в начале ISR (KV), потом реентри-гейт
xs_cd:	db 0		; шторка MSX: верхняя строка памяти полосы (E6h − Y записи 0), 0 — нет
xs_cdn:	db 0		; новая (xs_dck), ставится после стирания по старой
	ld a,0xfe
	out (0x03),a
	in a,(0x02)
	ld (0x0e5a),a
	ld a,0xfd
	out (0x03),a
	in a,(0x02)
	ld (0x0e5b),a
	ld a,0xfb
	out (0x03),a
	in a,(0x02)
	ld (0x0e5c),a
	ld a,0xf7
	out (0x03),a
	in a,(0x02)
	ld (0x0e5d),a
	ld a,0xef
	out (0x03),a
	in a,(0x02)
	ld (0x0e5e),a
	ld a,0xdf
	out (0x03),a
	in a,(0x02)
	ld (0x0e5f),a
	ld a,0xbf
	out (0x03),a
	in a,(0x02)
	ld (0x0e60),a
	ld a,0x7f
	out (0x03),a
	in a,(0x02)
	ld (0x0e61),a
	call kv_us		; УС (порт 01) + ППИ1 в 88h
	nop
	; ScrollStart (порт 03 = ВВ55 PA): VSCROLL ставит поле MSX 192 строки посередине
	; 256 строк Вектора (32 сверху, 32 снизу). Было 0x2F — нижняя строка HUD уезжала наверх.
	ld a,VSCROLL
	out (0x03),a
	xor a
	out (0x02),a
	ld hl,0x0000
	add hl,sp
	ld (0x0e4f),hl		; хвост ISR 0x0E4E вернёт SP
	jp xs_frame25		; XOR-спрайты через кадр — 25 Гц вывода (_hero_pre_t.asm)
; --- сброс map/аллокатора (сцена строится) ---
sv_reset:
	jp xs_frame
; --- ранний реентри-гейт: кадр уже обрабатывается -> пропустить ЦЕЛИКОМ ---
; (без гейта при EI в MainGameLoop вложенные ISR лавиной жрут стек → подвисание)
sv_gate:			; гейт снят (XS): логика вне ISR (xs_main), вложенности нет,
	jp sv_gate_go		; а пропуск кадра во время шага ронял темп вдвое
	nop
	nop
	nop
	nop
	jp sv_gsnd
sv_gret:
	pop af
	pop bc
	pop de
	pop hl
	ei
	ret
sv_gate_go:
	ld a, 0x8a		; вытесненное: ППА-режим для скана клавиатуры
	out (0x00), a
	jp xs_cdn
; --- slow-рендер: план 2 + шаг строки (хвост vtr_row из sv_zone) ---
vr_p2:
	ld a, (vtr_fg)		; --- план 2 (бит 1) ---
	and 1
	ld a, 0
	jp z, vr2f
	ld a, c
vr2f:
	ld b, a
	ld a, (vtr_bg)
	and 1
	ld a, b
	jp z, vr2w
	ld a, c
	cpl
	or b
vr2w:
	ld (hl), a
	ld a, (vtr_t)
	sub 0x15
	cp 4
	call c, face_ov		; F4: красный код4 (как волосы героя)
	inc de
	ld a, e
	and 7			; 8 строк паттерна кончились?
	jp nz, vtr_row
	jp fo_end		; jp vtr_exit; клетку фонтана — запомнить (_edge.asm)
face_off:
	db 0, 8, 16, 24		; F4: 16L затем 16R (MSX), не пары
face_ov_ex:
	ld a, b
	cpl
	and (hl)
	ld (hl), a		; план1 ANDN
	ld a, h
	sub 0x20
	ld h, a
	ld a, b
	or (hl)			; план0 OR → код 4 красный героя
	ld (hl), a
	pop de
	ret
xb_p:				; XOR-запись и, если кадр прошёл, такт плеера
	call xs_bwd0
	jp fr_poll
	ds 0x026d-$
	.include "_xs.asm"	; XOR-спрайты (этап 1); старый блиттер 0x026D–0x0E4D — в истории git (9f7b71f)
	.include "_hero_box.asm"	; 0D82–0E4D (свободно за XS_OLD)
hbd_4:				; шторка (hx_band, _edge.asm)
	ld (hxb_0), hl
	jp hbd_1
kvf_go:				; старт 1P = «3»
	ld a, 0xff-0x08
	ld (0x0e5c), a
	ret
	ds 0x0e4e-$
v0e4e:	ld sp,0x0000
	call kv_frame		; клавиши KV, пауза; звук 50 Гц (vec_irq_snd)
v0e54:	pop af
	pop bc
	pop de
	pop hl
	ei
	ret
	; ПАЛИТРА v4 на первом титуле (индексы 0..15, пары): чёрн, жёлт, синий,
	; зел, красн, cyan(TIME), белый, св-зел. v5 грузим в PrepareSceneGfx.
	db 0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0x00,0x00,0x76,0x76,0xc9,0xc9,0x31,0x31
	db 0x57,0x57,0xf2,0xf2,0xff,0xff,0x7b,0x7b,0xc0,0xc0,0xc0,0xc0,0xa0,0xa0,0x80,0xa0
	db 0x80,0x80,0xc0,0xc0,0xc0,0x80,0xe0,0xc0,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00
	db 0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00
	db 0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00
	db 0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00
	db 0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00
	db 0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00
	db 0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00
	db 0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00
	db 0xd0,0x00,0x00,0x00,0xd0,0x00,0x00,0x00,0xe5,0x02,0x2a,0x0a,0x83,0x0b,0x96,0x08
	db 0x22,0x07,0xce,0x05,0x9a,0x04,0x86,0x03
; (0F12–0F6B: были MSX-входы чтения/записи VRAM и регистра VDP — никто не зовёт, 09.12)
; --- окно строк для XOR из xt_scan (клетка фона, коробка героя): спрайт снимается и
; возвращается только в строках окна, вне окна его не трогаем — луч не застанет дыру ---
xs_wt:	db 0xff			; верхняя строка ОЗУ окна (FF — окна нет)
xs_wb:	db 0			; нижняя
xt_set:				; xt_scan: C = xs_ty; окно — MSX-строки xs_ty+16 … xs_ty+порог
	ld a, (xs_ty)
	ld c, a
	ld a, 0xd7
	sub c
	ld (xs_wt), a
	ld a, (xt_thr + 1)
	add a, c
	cpl
	add a, 0xe8		; 0E7h − (xs_ty + порог)
	ld (xs_wb), a
	ret
xt_rst:				; конец xt_scan: окна нет
	ld hl, 0x00ff
	ld (xs_wt), hl
	pop hl
	pop de
	ret
xs_wcl:				; xs_clip: E = верхняя строка ОЗУ, C = строк (≥ 1)
	ld hl, (xs_wt)		; L = верх окна, H = низ
	ld a, l
	sub e
	jp nc, xw_b		; верх спрайта не выше окна
	add a, c		; строк от верха окна
	jp z, xw_n
	jp m, xw_n
	ld b, a
	ld a, c
	sub b			; k — срезать сверху
	ld c, b
	ld e, l
	push hl
	ld hl, (xs_pat)
	add a, a
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld (xs_pat), hl
	pop hl
xw_b:
	ld a, e
	sub h
	jp c, xw_n		; спрайт ниже окна
	inc a
	cp c
	jp nc, xw_s
	ld c, a
xw_s:
	ld a, c
	ld (xs_rows), a
	ret
xw_n:
	pop hl			; не рисовать (выход из xs_draw)
	ret
sc_next:			; новая сцена (старая ещё гаснет): номер и коричневый код 5
	call l4239
	jp pal_br
	ds 0x0f6c-$
