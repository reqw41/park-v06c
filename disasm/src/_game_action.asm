; _game_action.asm: 0x60ad+
ActionsToNextPhase:
	ld de,0x157b
	ld hl,0x1530
	inc (hl)
	ld a,(hl)
	and 0x07
	inc hl
	jp nz,l60bf
	inc (hl)
	ex de,hl
	inc (hl)
	ex de,hl
l60bf:
	inc hl
	inc (hl)
	ld a,(hl)
	cp 0x0a
	jp nz,l60d2
	xor a
	ld (hl),a
	inc hl
	inc (hl)
	ex de,hl
	inc hl
	inc (hl)
	inc hl
	inc (hl)
	inc hl
	inc (hl)
l60d2:
	ld hl,0x154c
	inc (hl)
	ld a,(hl)
	cp 0x09
	jp nz,l60e3
	xor a
	ld (hl),a
	inc hl
	inc (hl)
	jp l60e4
l60e3:
	inc hl
l60e4:
	inc hl
	inc (hl)
	ld a,(hl)
	cp 0x0b
	jp nz,l60f0
	xor a
	ld (hl),a
	inc hl
	inc (hl)
l60f0:
	ld hl,0x1576
	inc (hl)
	inc hl
	inc (hl)
	inc hl
	inc (hl)
	ld b,0x04
	ld hl,0x1581
l60fd:
	ld a,(hl)
	or a
	jp z,l6103
	dec (hl)
l6103:
	inc hl
	dec b
	jp nz,l60fd
	ret
doRope:
	ld a,(0x1556)
	and 0x02
	ret z
	ld de,0x38ca
	ld a,(0x1531)
	call l61bc
	ld hl,0x1540
	ld (hl),b
	inc hl
	ld (hl),c
	ld de,0x38d6
	ld a,(0x1533)
	call l61bc
	ld hl,0x1542
	ld (hl),b
	inc hl
	ld (hl),d
	ret
doFountain:
	ld a,(0x1556)
	and 0x08
	ret z
	ld a, (0x1548)		; высота первой струи 0 (InitPlayerVars) — сцена построена заново
	ld hl, 0xf300
	or a
	call z, fo_rst
	ld a, 11
	ld (fo_on), a
	ld hl, fo_t		; фонтан с тем же рисунком, что в прошлый раз, — пропустить (26.12)
fo_l:
	ld d, 0x39
	ld e, (hl)		; DE — карта имён, верх струи
	inc hl
	ld b, 0x15
	ld c, (hl)
	inc hl
	ld a, (bc)		; фаза
	ld c, (hl)		; BC — высота площадки
	inc hl
	and 0x1f
	cp 0x12
	jp c, fo_c
	cpl
	add a, 2
	and 0x1f
fo_c:
	cp (hl)
	ld (hl), a
	push hl
	jp z, fo_n
	push bc
	ld hl,l5576
	rlca
	call add_a_hl
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	ld bc,0x0603
	call l65a8
	ld a,(hl)
	pop bc
	ld (bc),a
fo_n:
	pop hl
	inc hl
	ld a, l
	cp fo_te & 0xff
	jp nz, fo_l
	xor a
	ld (fo_on), a
	ld a, (0x3a32)		; вода и основания (последняя клетка) уже стоят
	cp 0xcc
	ret z
	ld hl,l6187
	call l442d
	ld a,0xcb
	ld de,0x3a29
	call xf_11bf
	ld de,0x3a36
	call xf_11bf
	ld a,0xcc
	ld de,0x3a2d
	call xf_11bf
	ld de,0x3a32
	jp xf_11bf
l6187:
	db 0x08,0x3a,0x07,0xcd,0xc6,0xc6,0xc7,0xce,0xc7,0xc7,0xc7,0xc7,0xce,0xc7,0xc6,0xc6
	db 0xcd,0x07,0xff
fo_t:				; низ адреса струи, фаза, высота (15xx), прошлый рисунок
	db 0x48,0x31,0x48,0xff
	db 0x51,0x4d,0x4a,0xff
	db 0x4c,0x33,0x49,0xff
	db 0x55,0x4f,0x4b,0xff
fo_te:
	ds (fo_t >> 8) - ((fo_te) >> 8)	; ошибка сборки, если fo_t и конец не в одной странице
l61bc:
	and 0x0f
	cp 0x09
	jp c,l61c8
	cpl
	add a,0x01
	and 0x0f
l61c8:
	ld hl,l53f4
	rlca
	call add_a_hl
	push de
	ld e,(hl)
	inc hl
	ld d,(hl)
	ex de,hl
	pop de
l61d5:
	jp xp_strip	; StripPaint плотным циклом (_fastput.asm); было push de/ld a,(hl)/inc hl, ниже — мёртвый хвост
; --- список спрайтов опубликован (l56f7, под di): очки (записи 23–26) на сценах с полем и небом —
; синей плоскостью: XOR с тёмно-зелёным полем даёт жёлтый (жёлтая давала синий по зелёному).
; Выше поля (Y < 80: холмы, чёрная полоса, дальний край поля) — жёлтой, как в лесу. Слоты игры не меняются.
; Камень вулкана (запись 22, цвет 6) над зелёным полем (Y 52–119, сцена 42) — тоже синей: красная даёт
; зелёное по зелёному, синяя — коричневое и жёлтое. Вход: CF = лес (сравнение в l56f7).
; Катящийся камень (14–15, цвет 8), каштаны (16–18, цвет 15) и пчела (20, цвет 11) над полем (Y 76–119) —
; тоже синей (жёлтый по тёмно-зелёному); на дороге и выше поля — своим цветом ---
pt_col:
	jp c, pt_x
	ld a, (0x391b)
	ld l, 0x5c
					; строка 8, столбец 27: 0A — светлое поле
	cp 0x0a
	jp nz, pt_l
	dec hl			; цвет записи 22
	ld a, (0x3b58)
	sub 120
	cp 256 - 68		; CF — вне 52..119
	jp pt_c
pt_l:
	ld a, (hl)
	cp 80
	inc hl
	inc hl
	inc hl
pt_c:	jp c, pt_n
	ld a, (hl)
	and 4			; 15, 6 → 4, скрытая (0) → 0
	ld (hl), a
pt_n:
	inc hl
	ld a, l
	cp 0x6c
	jp nz, pt_l
pt_x:
	jp xo_pt
; лишние сохранения A вокруг проверок сняты — место отдано pb_l; l62ad и дальше на прежних адресах
doBALL:
	ld a,(saved_enimy)
	and 0x07
	ret z
	ld a,(0x1564)
	ld b,a
	ld hl,(0x1560)
	ex de,hl
	ld hl,0x14e8
	ld c,0x01
	call l62d4
	ld (0x1560),hl
	ld (0x1564),a
	ld a,(0x14e9)
	ld (0x15ac),a
	inc a
	jp nz,l6237
	ld a,0x05
	ld (0x159c),a
l6237:
	ld a,b
	and 0x01
	ld hl,0x14e8
	call nz,l629f
l6248:
	ld a,(0x1451)
	cp 0x03
	ret c
	ld hl,0x1587
	inc (hl)
	ld b,0x74		; MSX: 40h. Счётчик — старший байт указателя 0x1586 (MSX E5h, здесь 19h), начало на 34h больше
	and 0x04
	jp nz,l6260
	ld b,0x54		; MSX: 20h; иначе второй шар выкатывался почти сразу за первым
l6260:
	ld a,(hl)
	inc hl
	cp b
	jp nz,l6268
	ld (hl),0x01
l6268:
	ld a,(hl)
	and 0x01
	ret z
	ld a,(0x1565)
	ld b,a
	ld hl,(0x1562)
	ex de,hl
	ld hl,0x14ec
	ld c,0x01
	call l62d4
	ld (0x1562),hl
	ld (0x1565),a
	ld a,(0x14ed)
	ld (0x15ad),a
	inc a
	jp nz,l6293
	ld a,0x05
	ld (0x159d),a
l6293:
	ld a,b
	and 0x01
	ret z
	ld hl,0x14ec
l629f:
	ld (hl),0x7e
	inc hl
	inc hl
	ld (hl),0xc4
	inc hl
	ld (hl),0x0e		; MSX 08: у нас — xb_e
	ld a,0x08
	jp SelectMUSIC_A
l62ad:
	ld (l62b3+1),a
	ld a,c
	and 0x80
l62b3:
	ld a,0x00
	jp z,l62f9
	ld (l62be+1),a
	ld a,c
	and 0x02
l62be:
	ld a,0x00
	jp z,l62d0
	ld (l62c9+1),a
	ld a,c
	and 0x04
l62c9:
	ld a,0x00
	jp z,l62cf
	inc (hl)
l62cf:
	inc (hl)
l62d0:
	inc (hl)
	jp l6312
l62d4:
	ld (l62da+1),a
	ld a,b
	and 0x01
l62da:
	ld a,0x00
	ld a,(de)
	jp nz,l62e3
	cpl
	add a,0x01
l62e3:
	add a,(hl)
	ld (hl),a
	ld (l62eb+1),a
	ld a,c
	and 0x01
l62eb:
	ld a,0x00
	jp z,l6312
	inc hl
	call dir_l
	jp nz,l62ad
l62f9:
	ld (l62ff+1),a
	ld a,c
	and 0x02
l62ff:
	ld a,0x00
	jp z,l6311
	ld (l630a+1),a
	ld a,c
	and 0x04
l630a:
	ld a,0x00
	jp z,l6310
	dec (hl)
l6310:
	dec (hl)
l6311:
	dec (hl)
l6312:
	ex de,hl
	ld (l6319+1),a
	ld a,b
	and 0x01
l6319:
	ld a,0x00
	jp nz,l6322
	inc hl
	jp l6323
l6322:
	dec hl
l6323:
	ld a,(hl)
	inc a
	jp nz,l632e
	dec hl
	dec hl
	inc a
l632b:
	ld b,0x00
	ret
l632e:
	inc a
	ld a,b
	jp nz,l632b
	inc hl
	xor a
	ld b,0x01
	ret
doFISH:
	ld a,(LevelEnimy)
	and 0x10
	ret z
	ld a,(0x1556)
	and 0x81
	ret z
	ld a,(0x1576)
	cp 0x1f
	jp c,l638d
	ld a,(0x156f)
	ld b,a
	ex de,hl
	ld hl,(0x1569)
	ex de,hl
	ld hl,0x14dc
	ld c,0x00
	call l62d4
	ld (0x1569),hl
	ld (0x156f),a
	ld (l6369+1),a
	ld a,b
	and 0x01
l6369:
	ld a,0x00
	jp z,l6377
	ld hl,0x1576
	ld de,0x14dc
	call l641e
l6377:
	or a
	ld b,0xb8
	jp z,l637f
	ld b,0xbc
l637f:
	ld a,(0x14dc)
	cp 0x34
	jp nc,l6389
	ld b,0xc0
l6389:
	ld hl,0x14de
	ld (hl),b
l638d:
	ld a,(0x1577)
	cp 0x1f
	jp c,l63d6
	ld a,(0x1570)
	ld b,a
	ex de,hl
	ld hl,(0x156b)
	ex de,hl
	ld hl,0x14e0
	ld c,0x00
	call l62d4
	ld (0x156b),hl
	ld (0x1570),a
	ld (l63b2+1),a
	ld a,b
	and 0x01
l63b2:
	ld a,0x00
	jp z,l63c0
	ld hl,0x1577
	ld de,0x14e0
	call l641e
l63c0:
	or a
	ld b,0xb8
	jp z,l63c8
	ld b,0xbc
l63c8:
	ld a,(0x14e0)
	cp 0x34
	jp nc,l63d2
	ld b,0xc0
l63d2:
	ld hl,0x14e2
	ld (hl),b
l63d6:
	ld a,(0x1578)
	cp 0x1f
	ret c
	ld a,(0x1571)
	ld b,a
	ex de,hl
	ld hl,(0x156d)
	ex de,hl
	ld hl,0x14e4
	ld c,0x00
	call l62d4
	ld (0x156d),hl
	ld (0x1571),a
	ld (l63f9+1),a
	ld a,b
	and 0x01
l63f9:
	ld a,0x00
	jp z,l6407
	ld hl,0x1578
	ld de,0x14e4
	call l641e
l6407:
	or a
	ld b,0xb8
	jp z,l640f
	ld b,0xbc
l640f:
	ld a,(0x14e4)
	cp 0x34
	jp nc,l6419
	ld b,0xc0
l6419:
	ld hl,0x14e6
	ld (hl),b
	ret
l641e:
	ld (hl),0x00
	ex de,hl
	ld (hl),0x8c
	inc hl
	ld de,l643e
	ld a,(0x13db)
	inc a
	ld (0x13db),a
	and 0x07
	call add_a_de
	ld a,(de)
	ld (hl),a
	inc hl
	inc hl
	ld (hl),0x0e		; MSX 09: рыба у нас — xf_e
	ld a,0x07
	jp SelectMUSIC_A
l643e:
	db 0x38,0x58,0x58,0x78,0x78,0x98,0x98,0xb8
doBomba:
	ld a,(LevelEnimy)
	and 0x40
	ret z
	ld hl,0x1403
	ld (l6455+1),a
	ld a,(hl)
	and 0x01
l6455:
	ld a,0x00
	ret z
	ld a,(0x1575)
	ld b,a
	ex de,hl
	ld hl,(0x1573)
	ex de,hl
	ld hl,0x1508
	ld a,(0x1572)
	ld c,a
	push af
	ld a,c
	or 0x80
	ld c,a
	pop af
	call l62d4
	ld (0x1573),hl
	ld (0x1575),a
	ld hl,0x150a
	ld (hl),0xc8
	inc hl
	ld (hl),0x06
	ld (l6485+1),a
	ld a,b
	and 0x01
l6485:
	ld a,0x00
	ret z
	ld a,(0x13db)
	inc a
	ld (0x13db),a
	ld (0x1572),a
	call dir_l
	ld a,0xd0
	jp z,l649e
	ld a,0x20
l649e:
	ld hl,0x1509
	ld (hl),a
	ld a,0x04
	jp SelectMUSIC_A
doFallingKashtan:
	ld a,(LevelEnimy)
	and 0x08
	ret z
	ld hl,0x14f0
	ld a,(0x157c)
	cp 0x08
	jp z,l64ca
	call l6517
	jp c,l64cf
	xor a
	ld (0x157c),a
	ld a,0x90
	ld (0x14f0),a
	jp l64cf
l64ca:
	ld a,0x58
	call l650c
l64cf:
	ld hl,0x14f4
	ld a,(0x157d)
	cp 0x08
	jp z,l64ec
	call l6517
	jp c,l64f1
	xor a
	ld (0x157d),a
	ld a,0x90
	ld (0x14f4),a
	jp l64f1
l64ec:
	ld a,0x78
	call l650c
l64f1:
	ld hl,0x14f8
	ld a,(0x157e)
	cp 0x08
	jp z,l650a
	call l6517
	ret c
	xor a
	ld (0x157e),a
	ld a,0x90
	ld (0x14f8),a
	ret
l650a:
	ld a,0x98
l650c:
	ld (hl),0x28
	inc hl
	ld (hl),a
	inc hl
	ld (hl),0xcc
	inc hl
	ld (hl),0x0f
	ret
l6517:
	cp 0x0f
	jp c,l6522
	inc (hl)
	inc (hl)
	ld a,(hl)
	cp 0x8c
	ret
l6522:
	inc hl
	ld (l6528+1),a
	and 0x01
l6528:
	ld a,0x00
	jp z,l6530
	inc (hl)
	scf
	ret
l6530:
	dec (hl)
	scf
	ret
	db 0xfe
l6534:
	db 0x06,0x05,0x05,0x05,0x04,0x04,0x03,0x03,0x03,0x03,0x02,0x02,0x02,0x01,0x00,0x00
	db 0xff,0xfe
l6546:
	db 0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x00
	db 0xff,0xfe
l6558:
	db 0x00,0x08,0x08,0x08,0x08,0x08,0x08,0x07,0x07,0x05,0x05,0x04
l6564:
	db 0x04,0x03,0x03,0x02,0x01,0x01,0x01,0x01,0x01,0x01,0x01,0x01,0x00,0x00,0xff
doFire:
	ld a,(0x1556)
	and 0x40
	ret z
	ld a,(0x154f)
	ld (l6581+1),a
	and 0x01
l6581:
	ld a,0x00
	ld hl,l65a0
	jp nz,l658c
	ld hl,l65a4
l658c:
	ld de,0x3a1a
	call dir_l
	jp z,l659a
	ld de,0x3a04
l659a:
	ld bc,0x0202
	jp l65a8
l65a0:
	db 0xe6,0xe7,0xe8,0xe9
l65a4:
	db 0xea,0xeb,0xe8,0xe9
l65a8:
	jp xr_rect	; PutRect со сравнением в цикле (_fastput.asm); было push bc/push de/ld a,(hl)
; --- клетка под героем (hxc_hit): герой на экране остаётся (обмен с буфером, _workspace.asm). Список
; спрайтов выключен (экран гаснет или строится) — только копия в буфер, как раньше ---
hx_sw:
	ld a, (XS_NEW)
	sub 0xd0
	jp z, hsw_0		; 00 — nop
	ld a, 0x77		; ld (hl), a
hsw_0:
	ld (hcc_w), a
	jp hx_ccopy
be_d4:				; (be_d2)
	push hl
	push de
	jp be_d5
doBEE:
	ld a,(LevelEnimy)
	and 0x80
	ret z
	ld hl,0x1500
	ld a,(0x157b)
	cp 0x08
	jp z,l6618
	call l662a
	jp nc,l65fb
	ld a,0x06
	call SelectMUSIC_A
	xor a
	ld (0x157b),a
	ld a,0xc8
	ld (0x1500),a
	ld a,(0x1451)
	cp 0x02
	ld a,0x00
	jp z,l65f8
	ld a,(0x13db)
	inc a
	ld (0x13db),a
	and 0x03
l65f8:
	ld (0x1579),a
l65fb:
	ld hl,0x1500
	ld de,0x1504
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	ld a,(hl)
	ld (de),a
	ld (0x15ae),a
	inc hl
	inc de
	ld (hl),0xd8
	inc hl
	ld (hl),0x0b
	ex de,hl
	ld (hl),0xdc
	inc hl
	ld (hl),0x01
	ret
l6618:
	ld a,0x10
	ld (0x159e),a
	ld (hl),0x28
	inc hl
	ld (hl),0xd8
	ld a,0x05
	call SelectMUSIC_A
	jp l65fb
l662a:
	ld a,0xc8
	cp (hl)
	jp z,l6647
	ld a,(0x1579)
	ld de,l6649
	call add_a_de
	ld a,(de)
	cp (hl)
	jp nc,l6645
	inc hl
	dec (hl)
	dec (hl)
	ld a,(hl)
	cp 0x08
	ret
l6645:
	inc (hl)
	inc (hl)
l6647:
	or a
	ret
l6649:
	db 0x38,0x48,0x58,0x72
doBridge:
	ld a,(LevelEnimy)
	and 0x20
	ret z
	ld a,(0x1556)
	and 0x08
	ret nz
	ld hl,0x1403
	ld (l6662+1),a
	ld a,(hl)
	and 0x01
l6662:
	ld a,0x00
	ret z
	ld a,(WalkMode)
	cp 0x0f
	ret z
	cp 0x05
	ld a,(0x157a)
	ld b,a
	jp nz,l6680
	ld hl,PlayerX
	or a
	jp nz,l667f
	dec (hl)
	jp l6680
l667f:
	inc (hl)
l6680:
	ld hl,0x14d5
	ld a,b
	or a
	jp nz,l668c
	dec (hl)
	jp l668d
l668c:
	inc (hl)
l668d:
	ld a,(hl)
	add a,0x10
	ld (0x14d9),a
	cp 0x58
	jp nz,l669e
	ld a,0x01
l669a:
	ld (0x157a),a
	ret
l669e:
	cp 0xa8
	ret nz
	xor a
	jp l669a
; захват верёвки: у MSX — квадрат 16x16 у её конца, здесь на ROPE_T точек шире с каждой стороны
ROPE_T equ 6
l66a5:
	ld de,PlayerY
	ld a,(de)
	add a,0x08 + ROPE_T
	sub (hl)
	jp c,l66c2
	cp 0x10 + 2*ROPE_T
	jp nc,l66c2
	inc de
	inc hl
	ld a,(de)
	add a,ROPE_T
	sub (hl)
	jp c,l66c2
	cp 0x10 + 2*ROPE_T
	jp nc,l66c2
	or a
	ret
l66c2:
	scf
	ret
l66c4:
	ld de,0x1548
	ld hl,PlayerY
	ld a,(PlayerX)
	ld b,a
	cp 0x38
	jp c,l66e7
	cp 0x51
	jp nc,l66e7
	ld a,(de)
	add a,0x04
	sub (hl)
	jp c,l66e7
	cp 0x09
	jp nc,l66e7
	jp l6735
l66e7:
	inc de
	ld a,b
	cp 0x58
	jp c,l6702
	cp 0x71
	jp nc,l6702
	ld a,(de)
	add a,0x04
	sub (hl)
	jp c,l6702
	cp 0x09
	jp nc,l6702
	jp l6735
l6702:
	inc de
	ld a,b
	cp 0x80
	jp c,l671d
	cp 0x99
	jp nc,l671d
	ld a,(de)
	add a,0x04
	sub (hl)
	jp c,l671d
	cp 0x09
	jp nc,l671d
	jp l6735
l671d:
	inc de
	ld a,b
	cp 0xa0
	jp c,l6748
	cp 0xb9
	jp nc,l6748
	ld a,(de)
	add a,0x04
	sub (hl)
	jp c,l6748
	cp 0x09
	jp nc,l6748
l6735:
	ld a,0x04
	ld (WalkMode),a
	ld a,(PlayerY)
	ld hl,DeathFloorY
	sub 0x10
	cp (hl)
	jp c,l6748
	scf
	ret
l6748:
	or a
	ret
; --- конец шага (xl_c): герой, отложенный кадром вывода. hx_pend: 2 — ждал луч, 1 — в кадре
; вывода был без изменений (шаг ещё шёл): сверить по итогу шага ---
xc_p:
	ld a, (hx_pend)
	cp 2
	jp z, xc_w
	ld b, a
	ld a, (hx_hstep)
	or a
	jp nz, xl_c2
	or b
	ret z
	ld a, (XS_NEW)
	cp 0xd0
	ret z			; список выключен
	call hx_frame
	ld a, (hx_pend)
	cp 2
	jp nz, xl_0a		; нарисован или без изменений — часы (пропущенный кадр)
xc_w:
	call hx_bpw		; луч обычно уже прошёл: шаг логики занял ожидание
	jp xl_c2
fr_sync:
	jp fr_sy3		; _gfx_data.asm
be_d5:
	push de
	jp xs_d8
kv_cheat:	db 1		; 0 — игра начата по F1+F3: жизни не убывают, N — следующий экран
CheckTimeNearEnd:
	ld hl,0x1455
	ld a,(hl)
	ld c,a
	cp 0x10
	jp nc,l679b
	ld a,0xf8
	call l6894
	ld a,c
	cp 0x02
	ret z
	ld a,(0x1403)
	and 0x3f
	jp nz,l679b
	ld a,0x0d
	call SelectMUSIC_A
l679b:
	ld a,(0x1403)
	and 0xff
	ret nz
l67a1:
	ld hl,0x1455
	ld a,(hl)
	cp 0x02
	ret z
l67a8:
	ex de,hl
	ld hl,(scrScene)
	ex de,hl
	ld a,(hl)
	and 0x03
	add a,0x11
	cp 0x13
	jp nz,l67b8
	dec de
l67b8:
	call xf_11bf
	dec (hl)
	ex de,hl
	ld (scrScene),hl
	ex de,hl
	push de
	ld a,0x3d
	sub e
	jp z,l67d3
	ld b,a
l67c9:
	inc de
	ld a,0x14
	call xf_11bf
	dec b
	jp nz,l67c9
l67d3:
	pop de
	ld a,e
	sub 0x30
	ret z
	ld b,a
l67d9:
	dec de
	ld a,0x2f
	call xf_11bf
	dec b
	jp nz,l67d9
	ret
l67e4:
	ld hl,0x1455
	ld a,(hl)
	cp 0x02
	jp nz,l67a8
	ld de,0x3830
	ld b,0x0e
l67f2:
	ld a,0x14
	call xf_11bf
	inc de
	dec b
	jp nz,l67f2
	ret
l67fd:
	call dir_l
	jp nz,l6813
l6805:
	ld a,(PlayerX)
	cp (hl)
	call nc,l6821
	inc c
	inc hl
	dec b
	jp nz,l6805
	ret
l6813:
	ld a,(PlayerX)
	cp (hl)
	call c,l6821
	inc c
	inc hl
	dec b
	jp nz,l6813
	ret
l6821:
	push hl
	push bc
	ld a,c
	ld hl,0x158c
	call add_a_hl
	ld a,(hl)
	or a
	jp z,l6891
	ld e,0x00
	ld (hl),e
	rra
	ld (l6839+1),a
	ld a,e
	rra
	ld e,a
l6839:
	ld a,0x00
	rra
	ld (l6842+1),a
	ld a,e
	rra
	ld e,a
l6842:
	ld a,0x00
	rra
	ld (l684b+1),a
	ld a,e
	rra
	ld e,a
l684b:
	ld a,0x00
	rra
	ld (l6854+1),a
	ld a,e
	rra
	ld e,a
l6854:
	ld a,0x00
	ld d,a
	push de
	call l448c
	pop de
	ld b,0x04
	ld c,0x00
	ld hl,0x1581
l6863:
	ld a,(hl)
	or a
	jp z,l686e
	inc c
	inc hl
	dec b
	jp nz,l6863
l686e:
	push hl
	ld a,c
	add a,a
	add a,a
	ld hl,0x150c
	call add_a_hl
	ld bc,0x1534
	ld a,(bc)
	sub 0x10
	ld (hl),a
	inc hl
	inc bc
	ld a,(bc)
	ld (hl),a
	inc hl
	ld a,d
	add a,a
	add a,a
	add a,0xe0
	ld (hl),a
	inc hl
	ld (hl),0x0f
	ld a,0x1e
	pop hl
	ld (hl),a
l6891:
	pop bc
	pop hl
	ret
l6894:
	ld b,0x04
	ld hl,0x151e
l6899:
	ld (hl),a
	inc hl
	inc hl
	inc hl
	inc hl
	dec b
	jp nz,l6899
	ret
