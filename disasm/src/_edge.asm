SILBUF	equ 0xfd00		; 96Б силуэта в свободном хвосте плана 3
HSRAW	equ 0xfd60		; 64Б: несдвинутая заготовка силуэта (OR 4 паттернов)
; Тень blit НЕ в F800+: pat B4 = 0xFDA0 (правая половина островка).
; 0x1700..0x17FF — бут-очистка до код-зоны _edge @0x1800.
SPR_SHADOW equ 0x1700		; 64Б тень паттерна (RST портит только её)
pp_ret	equ 0x1740
pp_hl	equ 0x1742
pp_de	equ 0x1744
pp_cont	equ 0x1746
pp_a	equ 0x1748
pp_mask	equ 0x1749

; --- тик звука из реентри-гейта / хвоста ISR (IX плеер не портим) ---
vec_irq_snd:
	ld hl, (0x13d9)
	push hl
	call vec_snd_frame
	pop hl
	ld (0x13d9), hl
	ret
sv_gsnd:
	call vec_irq_snd
	jp sv_gret
; --- main: 1× логика за кадр ПОСЛЕ блиттера, не внутри IRQ ---
vec_main:
	jp xs_main		; шаг логики по флагу кадра (_xs.asm)
	nop
	nop
	nop
	nop
; --- только bg: инверсная копия паттерна в столбец (стеком) ---
vp_inv:
	inc hl
	ld sp, hl		; SP = верх столбца + 1
	ld a, (de)
	cpl
	ld h, a
	inc de
	ld a, (de)
	cpl
	ld l, a
	inc de
	push hl
	ld a, (de)
	cpl
	ld h, a
	inc de
	ld a, (de)
	cpl
	ld l, a
	inc de
	push hl
	ld a, (de)
	cpl
	ld h, a
	inc de
	ld a, (de)
	cpl
	ld l, a
	inc de
	push hl
	ld a, (de)
	cpl
	ld h, a
	inc de
	ld a, (de)
	cpl
	ld l, a
	inc de
	push hl
	ld hl, 0xffff
	add hl, sp		; HL = верх-8 (как ждёт хвост: он прибавит 8)
	jp vp_nextc

	.include "_hero.asm"	; непрозрачный герой (на месте старого)
	.include "_hero_rect.asm"
	.include "_hero_cb.asm"

; (1B4A–1BDD: было зеркало левых узоров героя. Загрузчик (l59c6) сам даёт верные, как на MSX, а зеркало
; после первой загрузки портило их таблицей, уже затёртой узорами FE00+)
; --- чит, L: следующая стадия (этап). kvf_l — из kvf_n (хвост ISR): только заявка, работу делает
; главный цикл между шагами (xm_pz → kvl_q → kvl_do): сцена = первая после замка этапа, дальше
; как конец этапа (l4185): этап +1, время заново, фаза 8 ---
kvf_l:
	ld hl, kv_cheat
	ld a, (hl)
	or a
	ret nz			; обычная игра
	ld a, (0x0e5f)		; ряд 5: L = бит 4, N = бит 6
	and 0x10
	jp nz, kvf_nk
	ld a, 2
	ld (kv_quit), a
	ld (kv_pause), a
	ret
kvl_q:				; (xm_pz) A = kv_quit: 2 — L, иначе выход на титул
	cp 2
	jp nz, kv_quit_do
	di
	xor a
	ld (kv_quit), a
	ld (kv_pause), a
	ld (0x1453), a		; счёт сцен — вправо
	ld h, a
	ld l, a
	ld (0x140c), hl
	ld (0x140e), a
	ld a, 8
	ld (0x1458), a		; вход слева
kvl_s:
	ld hl, Scene
	inc (hl)
	call l4239		; 0x1459 = номер сцены (BCD)
	ld a, (0x145a)		; замок этапа (десятки)
	inc a
	ld hl, 0x1459
	cp (hl)
	jp nz, kvl_s
	call pal_br		; новая сцена: коричневый код 5
	call kvl_e
	ei
	ret
xo_pt:				; (pt_col, список публикуется) сплошные спрайты — цвет 14
	ld hl, 0x2000		; белый: пчела и каштаны (с камнем вулкана вместе не бывают)
	ld (xo_pl), hl
	call xf_pt		; рыба; затем камень вулкана: красный, на закате в полёте — жёлтый
	jp c, xo_p1
	ld (hl), 0x0e
	ld hl, 0x3000
	ld a, (0x3865)
	cp 0x8c
	jp nz, xo_pr
	ld a, (0x3b58)
	cp 120
	jp nc, xo_pr
	ld l, 0x20
xo_pr:
	ld (xo_pl), hl
xo_p1:
	ld a, (0x3b50)		; пчела: белая. Видна ли — по Y: у скрытой цвет остаётся
	cp 0xbf
	jp nc, xo_p2
	ld hl, 0x3b53
	call be_g0
	ld (hl), 0x0e
	ld a, (0x3865)
	cp 3
	sbc a, a
	cpl
	ld (xo_bf), a
	jp xo_p2
	ds 0x1bde - $		; свободно

hbd_1:				; коробка: верх R (строка памяти) не ниже полосы
	ld hl, hx_rs
	ld a, (hl)
	cp d
	jp c, hx_ubx
	jp hbd_2
	ds 11 - ($ - hbd_1)

; --- вход блиттера: HL=паттерн F800 → копия в SPR_SHADOW, SP=тень ---
; Ещё на real SP. Сначала снять ret call'а, потом замерить SP (как раньше
; до call) — иначе 0x0d35 указывает на ret и footer сносит кадр.
; Только 8080 (нет LDIR / EX (SP),HL).
; RST 8/16 (opaque punch) больше не вызываются: вход — ловушка
spr_punch_de:
spr_punch_hl:
	di
	halt

; --- конец шага: записи героя 4–7 из слотов игры — в список сразу (l56f7 опубликует те же
; байты в начале следующего шага). Кадр вывода и возврат снятого клеткой героя рисуют его
; по итогу шага, в лад с тайлами этого шага (на верёвке отставал на 3–5 кадров) ---
xs_hpub:
	ld hl, SpriteSlots + 0x10
	ld de, XS_NEW + 0x10
	ld b, 16
	jp hx_cpb
dt_p:
	call hx_dt
	jp fr_poll
be_k:
	ld a, 0xf0
	ld (bc), a
	ret
	ds 0x1c00-$		; ВЫРАВНИВАНИЕ на страницу (H=table>>8,L=tile -> адрес)
ct_flat_val:
	; тайл 2 = PGC 0x02 ср.зелёный — плотная крона/трава (небо = тайл 0).
	db 0x00,0x01,0x02,0x04,0x06,0xff,0xff,0x0a,0x0c,0xff,0x33,0xc1,0x3c,0xff,0xff,0xff
	db 0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff
	db 0x16,0x16,0x16,0x16,0x16,0x16,0x16,0x16,0x16,0x16,0x16,0x16,0x16,0x16,0x6c,0x70
	; 30–E4: vtr_chk этот диапазон обходит (цвет — из склада), место занято кодом: фонтан, кромка под мячом
; --- полосатые клетки струи (B2–BC) — готовыми байтами: первый показ в сцене идёт обычным путём и
; запоминается с экрана в F300 (таблицы пчелы, у фонтанов её нет), дальше — три плоскости по pop ---
fo_adr:				; CF — клетка струи, HL — её 24 байта
	ld a, (vtr_t)
	sub 0xb2
fo_on	equ $ + 1
	cp 0			; самомод: 11, пока рисует doFountain, иначе 0
	ret nc
	rlca
	rlca
	rlca
	ld c, a
	ld b, 0
	ld l, a
	ld h, 0xf3
	add hl, bc
	add hl, bc
	scf
	ret
fo_slow:			; пёстрая клетка (вместо vtr_slow)
	call fo_adr
	jp nc, vtr_slow
	ld a, (hl)		; верх красной плоскости у всех 11 клеток 0; FF — ещё не запомнена
	or a
	jp nz, vtr_slow
	ld sp, hl
	ld a, (vtr_ph)
	ld h, a
fo_p:
	ld a, (vtr_y)
	ld l, a
	ld b, 4
fo_q:
	pop de
	ld (hl), e
	dec l
	ld (hl), d
	dec l
	dec b
	jp nz, fo_q
	ld a, h
	add a, 0x20
	ld h, a
	cp 0xe0
	jp c, fo_p
	jp vtr_exit
fo_end:				; медленный путь кончил клетку: запомнить
	call fo_adr
	jp nc, vtr_exit
	ex de, hl
	ld a, (vtr_ph)
	ld h, a
fo_u:
	ld a, (vtr_y)
	add a, 8
	ld l, a
	ld b, 8
fo_v:
	ld a, (hl)
	ld (de), a
	inc de
	dec l
	dec b
	jp nz, fo_v
	ld a, h
	add a, 0x20
	ld h, a
	cp 0xe0
	jp c, fo_u
	jp vtr_exit
fo_rst:				; HL = F300: клетки не запомнены, рисунок струй неизвестен
	ld de, 24
	ld a, 11
	call fo_r
	ld hl, fo_t + 3
	ld e, 4
	ld a, e
fo_r:
	ld (hl), 0xff
	add hl, de
	dec a
	jp nz, fo_r
	ret
xb_r:				; (xb_e, поле) мяч на кромке травы (MSX 120–127): светлые травинки (7) дали бы белый —
	pop de			; красная = узор кромки И жёлтая (под травой она сплошная, под мячом 0); D — синяя
	ld a, e
	sub 0x68
	cp 0x17
	jp nc, xb_g		; кромку не задевает
	push de
	ld a, d
	sub 0x20
	ld b, a
	add a, 0x40
	ld h, a
	call xb_c
	call xb_c
	call xb_c
	pop de
	jp xb_g
xb_c:				; B — красная, H — жёлтая: столбец, затем следующий
	ld a, b
	cp 0xa0
	ret nc			; за правым краем
	ld l, 0x6f
	ld c, l
	ld de, 0x2860		; узор тайла 0C (кромка), средняя треть
xb_k:
	ld a, (de)
	and (hl)
	ld (bc), a
	inc de
	dec c
	dec l
	ld a, l
	cp 0x67
	jp nz, xb_k
	inc b
	inc h
	ret
	ds 0x1ce5 - $
	db 0xad,0x8a,0x8a,0x1a,0x1a,0x8a,0x8a,0x1a,0xff,0xff,0x41
	; F7/F8/F9 — теневая половина синей/зелёной/красной тумбы: только цвет, узора нет (24.12)
	db 0xff,0xff,0x21,0xff,0xff,0x81,0xff,0x55,0x99,0xdd,0xff,0xff,0xff,0xff,0xff,0xff

; иконки жизней (0x15-0x18): MSX PGC только B1/BF (жёлтый/белки).
; Красный (волосы/зрачки/рот) — face_ov по паттерну F4 → код 4 как герой.
face_cols:
	db 0xb1,0xb1,0xb1,0xb1,0xb1,0xb1,0xbf,0xbf	; 0x15 TL
	db 0xbf,0xbf,0xbf,0xb1,0xb1,0xb1,0xb1,0xb1	; 0x16 BL
	db 0xb1,0xb1,0xb1,0xb1,0xb1,0xb1,0xbf,0xbf	; 0x17 TR
	db 0xbf,0xbf,0xbf,0xb1,0xb1,0xb1,0xb1,0xb1	; 0x18 BR
; A=цвет из PGC, DE=паттерн; выход A=цвет.
; Лица 0x15-0x18 → face_cols.
; 1C→C2 ТОЛЬКО для тайла AB (кромка кроны). Глобальный remap ломал 9B/A9/AA
; (PCT ESL: 1C = чёрный/зелёный на коре) и давал «квадраты» на верёвках (doRope→9B).
face_remap:
	push bc
	ld c, a
	ld a, (vtr_t)
	sub 0x15
	cp 4
	jp c, fr_face
	ld a, c			; цвет как в MSX PCT (подмена 1C->C2 у кромки кроны AB снята
	pop bc			; 08.12: у MSX там чёрный зубчатый край)
	ret
fr_face:
	push de
	push hl
	ld a, (vtr_t)
	sub 0x15
	add a, a
	add a, a
	add a, a
	ld c, a
	ld a, e
	and 7
	add a, c
	ld e, a
	ld d, 0
	ld hl, face_cols
	add hl, de
	ld a, (hl)
	pop hl
	pop de
	pop bc
	ret

; --- шторка MSX: у VDP на строке не больше 4 спрайтов, а записи 0–3 игра держит на одной
; высоте Y (прозрачные): над озером Y = 144, в яме — 140; на строках Y+1…Y+16 спрайты 4+ не
; видны — так герой тонет и проваливается. Здесь: после перекладки строки коробки героя в этой
; полосе — из буфера фона. Код по дырам: hx_band (здесь, было hs_prev) → hbd_4 (0E48) →
; hbd_1 (_edge, было is_zero32) → hbd_2 (_xs) → hbd_3 (_sndvec, было rfm_*) → hbd_5 (_hero_ws) ---
hx_band:
	ld a, (xs_cd)		; верх полосы (0 — шторки нет)
	or a
	jp z, hx_ubx
	ld d, a
	ld e, 0x0f		; все столбцы коробки
	ld hl, 0x771a		; ld a, (de) / ld (hl), a: буфер → экран
	jp hbd_4

; v5: CLUT сразу (RAM). RGB — в начале ISR (pal_isr_gate), не после halt.
; pal_via_copy: тот же размер вызова, что CopyHLtoDEbc (якорь l5a8c @5A8C).
pal_need: db 0
pal_via_copy:
	call CopyHLtoDEbc
pal_game:
	ld hl, pal_clut5
	ld de, vec_clut
	ld b, 16
pg_cl:
	ld a, (hl)
	ld (de), a
	inc hl
	inc de
	dec b
	jp nz, pg_cl
; Код 5 (синяя + красная) в фоне — только стволы и кирпич. На поле он не занят, там он жёлтый: спрайты
; синей плоскостью (pt_col) жёлтые по обоим зелёным. Коричневый — с перехода на новую сцену (sc_next)
; и в начале игры, жёлтый — когда поле построено (pal_y1)
pal_br:
	ld a, 0x14		; коричневый
pal_c5:				; A — цвет кода 5 (не 0); загрузит ближайшее прерывание
	ld (pal_rgb5 + 10), a
	ld (pal_rgb5 + 11), a
	ld (pal_need), a
	ret
; Палитра ТОЛЬКО в начале кадрового ISR (как kv vsp_load), не после halt:
; halt будит уже ПОСЛЕ блиттера — запись mid-frame латчит цвета в чужие слоты.
pal_isr_gate:
	ld a, 0x80		; часы луча: показание канала 2 ВИ53 в шапке ISR (_hero_bw.asm)
	out (0x08), a
	in a, (0x09)
	ld (fr_raw), a
	in a, (0x09)
	ld (fr_raw + 1), a
	ld a, (pal_need)
	or a
	jp z, sv_gate
	xor a
	ld (pal_need), a
	ld hl, pal_rgb5+15	; чёрная на время постройки — pal_off
pal_src	equ $-2
	ld de, 0x100F
pg_rgb:
	ld a, e
	out (0x02), a
	ld a, (hl)
	out (0x0c), a
	out (0x0c), a
	out (0x0c), a
	out (0x0c), a
	out (0x0c), a
	out (0x0c), a
	out (0x0c), a
	out (0x0c), a
	ex (sp), hl		; ~38т паузы: цвет догоняет луч до смены индекса
	ex (sp), hl
	dec hl
	dec e
	dec d
	jp nz, pg_rgb
	jp sv_gate
pal_clut5:
	; MSX→clut (3 плана → 8 цветов). 2/3→7 крона; 12→3 тёмн-зел; 6→5 кирпич/кора; 11→1 лицо;
	; 10 (путь) → 1, сплошной; лицо лежащего героя на ней белое (hx_wf; 26.12, владелец)
	; 14 (серый) → 0Eh: шахматка 6/0 — камень с травой (1A/1B); верх тумб — 10, как дорога (26.12, владелец); в логотипе,
	; замке, холмах и закате серый в данных заменён на 15 (тот же сплошной кремовый) (24.12, владелец)
	; 5, 9, 13 → 0Ah, 0Fh, 0Ch: синий, зелёный, красный шахматкой с чёрным — тени тумб; в остальных
	; данных 5 заменён на 4, 9 — на 8 (те же сплошные цвета), 13 в фоне нет (24.12, владелец)
	db 0,0,7,7,2,0x0a,5,2,4,0x0f,1,1,3,0x0c,0x0e,6
pal_rgb5:
	; RRRGGGBB = R|(G<<3)|(B<<6). Кора/кирпич MSX6: ~#D4524D → R6 G2 B1 = 0x56.
	; clut3/idx6: MSX12 тёмн-зел ~#21B03B → R1 G4 B1 = 0x61 (не 0x29: без B
	; край A9/AA сливался с чёрным). Крона MSX2 остаётся 0x69 (светлее).
	db 0x00,0x00,0x76,0x76,0xc9,0xc9,0x61,0x61
	db 0x5f,0x5f,0x14,0x14,0xff,0xff,0x69,0x69	; код 5 — коричневый R4 G2 B0 (стволы, кирпич, полосы заката; 09.12)
; F4 = face_f4pat (MSX 16L+16R), не свизл @0xFFA0.
; OR план0, ANDN план2+план1 → код 4 = красный героя (волосы/глаза/рот), не кора.
face_ov:
	push de
	push hl
	ld a, (vtr_t)
	sub 0x15
	ld hl, face_off
	add a, l
	ld l, a
	ld a, (hl)
	ld l, a
	ld a, e
	and 7
	add a, l			; +row (не *2: столбец байт подряд)
	ld e, a
	ld d, 0
	ld hl, face_f4pat
	add hl, de
	ld a, (hl)
	ld b, a
	pop hl
	ld a, b
	cpl
	and (hl)			; план2 ANDN (убрать коричневый)
	ld (hl), a
	ld a, h
	sub 0x20
	ld h, a
	jp face_ov_ex
