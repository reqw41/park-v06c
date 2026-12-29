; _scene_build.asm: 0x5651+
	db 0x00,0xbd,0x00,0x00,0xbd,0x00,0x42
l5658:
	db 0x00,0x00,0x00,0xb6,0xb6,0xb6,0xba,0xbb,0xbc,0xcd,0xce,0xcf,0x00,0xbd,0x00,0x00
	db 0xbd,0x00,0x3e
l566b:
	db 0x00,0x00,0x00,0xb6,0xb6,0xb6,0xb7,0xb8,0xb9,0xc8,0xc9,0xca,0x00,0xbd,0x00,0x00
	db 0xbd,0x00,0x3e
l567e:
	db 0x00,0x00,0x00,0xb3,0xb4,0xb5,0xc3,0xc4,0xc5,0x00,0xbd,0x00,0x00,0xbd,0x00,0x00
	db 0xbd,0x00,0x3a
l5691:
	db 0x00,0x00,0x00,0xb2,0xb2,0xb2,0xbf,0xbe,0xc0,0x00,0xbd,0x00,0x00,0xbd,0x00,0x00
	db 0xbd,0x00,0x3a
l56a4:
	db 0xb6,0xb6,0xb6,0xba,0xbb,0xbc,0xcd,0xce,0xcf,0x00,0xbd,0x00,0x00,0xbd,0x00,0x00
	db 0xbd,0x00,0x36
l56b7:
	db 0xb6,0xb6,0xb6,0xb7,0xb8,0xb9,0xc8,0xc9,0xca,0xcb,0xbd,0xcc,0x00,0xbd,0x00,0x00
	db 0xbd,0x00,0x36
l56ca:
	db 0xb3,0xb4,0xb5,0xc3,0xc4,0xc5,0xc6,0xbd,0xc7,0x00,0xbd,0x00,0x00,0xbd,0x00,0x00
	db 0xbd,0x00,0x32
l56dd:
	db 0xb2,0xb2,0xb2,0xbf,0xbe,0xc0,0xc2,0xbd,0xc1,0x00,0xbd,0x00,0x00,0xbd,0x00,0x00
	db 0xbd,0x00,0x32
main_loop_dispatch:
	call InitPlayerVars
	jp l5b35
f25_d:				; логика в долгу — вывод на кадр позже, но не дольше LIM кадров
	cp 4
	jp nc, f25_g
	ld a, (xs_tick)
	cp 2			; этот кадр уже посчитан (fr_isr)
	jp nc, f25_n
f25_g:
	ld (hl), 0
	jp xs_frame
hf_set:
	ld hl, hx_pend
	ld (hl), 1
	dec hl			; hx_hid
	ld a, (hl)
	or a
	ret
hd_end:				; герой нарисован: hx_hid = hx_pend = 0
	ld hl, 0
	ld (hx_hid), hl
	ret
; --- 0x5724-0x5801: бывшая зона RFM (старый блиттер) — часть непрозрачного героя ---
; медленный путь клетки — vs_row (_fastput.asm), хвост план 2 — vr_p2 (_boot_vec.asm)
vtr_slow:
vtr_row:
	jp vs_row
	.include "_hero_cpy.asm"
; --- клетка под героем переписана (xs_vout → hx_cpchk): новый тайл — в буфер фона героя по
; строкам клетки внутри коробки нарисованного героя; героя не снимаем — конец шага его
; перерисует (hx_hid), без полного возврата и сохранения фона (на верёвке ~50 тыс. тактов) ---
hx_ccopy:
	ld hl, hx_g
	ld de, hx_re
	call hx_rect		; коробка: [верх, строк, столбец, столбцов]
	ld hl, (hx_cpbc)	; B = 8R − 16, C = столбец (hx_cell)
	ld b, h
	ld c, l
	ld a, c
	ld hl, hx_re + 2
	sub (hl)
	inc hl
	cp (hl)
	ret nc			; столбец вне коробки
	ld a, c
	or 0x80
	ld (hx_cph), a
	and 3
	rrca
	rrca
	rrca
	or 0x80
	ld c, a			; C = 80h | (столбец & 3) << 5
	ld a, 0xd7
	sub b
	ld b, a			; B = строка памяти верха клетки: E7h − 8R
	ld a, 8
	ld (hx_cp), a		; счётчик строк (в конце — 0: флаг снят)
	jp hcc_r
game_move_items:
	ld a,(stepInsideScene)
	cp 0x18
	jp nz,l5814
	ld hl,LevelEnimy
	ld a,(hl)
	inc hl
	ld (hl),a
l5814:
	ld a,(WalkMode)
	cp 0x07
	jp nc,l583d
	call CheckTimeNearEnd
	call ActionsToNextPhase
	call doRope
	call doFountain
	call doBALL
	call doFISH
	call doFire
	call doBomba
	call doFallingKashtan
	call doBEE
	call doBridge
l583d:
	jp do_player_move
l5841:				; демо: сцена появляется готовой
	call pal_off
	call l446f
	call PrepareSceneGfx
	call l42d3
	call l451c
	call main_loop_dispatch
	jp pal_on
l5850:
	ld a,(Scene)
	or a
	jp nz,l5872
	ld hl,0x1409
	ld a,0x08
	ld (hl),a
	ld a,(PlayerX)
	cp 0x38
	jp z,l586a
	cp 0x80
	jp nz,l586f
l586a:
	ld (hl),0x38
	dec hl
	ld (hl),0x00
l586f:
	jp l58cc
l5872:
	dec a
	jp nz,l58cc
	ld hl,PlayerX
	ld a,(WalkMode)
	or a
	jp z,l5890
	dec a
	jp z,l58cc
	dec a
	jp z,l58cf
	cp 0x03
	jp z,l58da
	jp l58cc
l5890:
	ld a,(hl)
	cp 0xb0
	jp nc,l58c6
	sub 0x04
	cp 0x2a
	jp c,l58c6
	ld a,(0x1403)
	and 0x03
	jp z,dm_pre		; ИИ демо: случайность из таблицы (_gfx_data.asm)
	ld a,(0x1539)
	xor 0x0c
l58aa:
	ld (0x1409),a
	jp l58cc
l58b0:
	ld a,(0x13db)
	inc a
	ld (0x13db),a
	and 0x7f
	ld (0x1403),a
	ld hl,0x1408
	ld (hl),0x00
	ld a,0x30
	jp l58aa
l58c6:
	ld a,(0x1539)
	jp l58aa
l58cc:
	jp l56f7
l58cf:
	ld a,(0x1403)
	and 0x7f
	jp z,l58ea
	jp l58c6
l58da:
	ld a,(0x14d9)
	cp (hl)
	jp nc,l58c6
	cp 0xa4
	jp nc,l58ea
	xor a
	jp l58aa
l58ea:
	ld hl,0x1409
	jp l586a
PrepareSceneGfx:
	call l738d
	call l43ac
	call gz_unpack
	ld hl,l4b2c
	ld de,0x2b00
	call cp_f0
	ld hl,l4b04
	ld de,0x2580
	ld bc,0x0038
	call CopyHLtoDEbc
	ld hl,l4b04
	ld bc,0x0118
	call l5a8c
	ld de,0x25b8
	ld bc,0x0030
	call CopyHLtoDEbc
	ld hl,LevelEnimy
	ld de,0x2bf0
	call cp_f0
	ld hl,l4c1c
	ld de,0x2d78
	ld bc,0x0130
	call CopyHLtoDEbc
	ld hl,l4d44
	ld de,0x2ce0
	call cp_80
	ld hl,l4d44
	ld bc,0x0080
	call l5a8c
	ld de,0x2ea8
	call cp_80
	ld de,0x0b00
	ld bc,0x0278
	ld a,0xf0
	call l4390
	ld de,0x0580
	ld bc,0x0068
	ld a,0xf0
	call l4390
	ld hl,l4dc4
	ld de,0x0d78
	ld bc,0x0070
	call CopyHLtoDEbc
	ld de,0x0de8
	ld bc,0x0098
	ld a,0xf1
	call l4390
	ld hl,l4e34
	ld de,0x0e88
	ld bc,0x0020
	call CopyHLtoDEbc
	ld de,0x0ce0
	ld hl,l4e54
	call cp_80
	ld de,0x0ea8
	ld hl,l4e54
	call cp_80
	; верёвка 0x60-0x7D: снова белый в bank1 (ограда 0x9C пересекала заливку)
	ld a,0xf0
	ld de,0x0b00
	ld bc,0x00f0
	call l4390
	; НЕ заливать B0-BC в F0: на MSX bank1 это FA/F1/1A/A6… (не верёвки).
	; Прежняя заливка 0x0D80×0x68 затирала B4/BB и плодилась на все трети.
	; нижний HUD (bank2 ascii 0x30-0x5F): меню залило 0x70 cyan — как сверху, белый
	call fl_1180
	ld de,0x1800
	ld hl,l4ed4
	ld bc,0x02e0
	call CopyHLtoDEbc
	ld de,l4ed4
	ld hl,l4ee4
	push hl
	ld hl,SpriteSlots
	ld (vreg_IX),hl
	pop hl
	ld b,0x17
l59c6:
	push bc
	ld b,0x10
l59c9:
	; EXX-сдвигатель: H'=(DE), L'=(HL), затем rotate в SpriteSlots.
	; Важно jp 0x5A00 перепрыгивал `ld a,(hl)` @59FD → L':=H' →
	; правая половина островка (pat B4) рвалась на полоски.
	; Паддинг до 59FD обязателен: l5a1a должен остаться @0x5A1A.
	ld a,(de)
	ld (vreg_HL2+1),a
	jp l59fd
hcc_r:				; строки клетки сверху вниз (hx_ccopy): в коробке — копия (hcc_cp)
	ld a, (hx_re)
	sub b
	ld hl, hx_re + 1
	cp (hl)
	call c, hcc_cp
	dec b
	ld hl, hx_cp
	dec (hl)
	jp nz, hcc_r
	ret
l59fd:
	ld a,(hl)
	call exx
	ld l,a
	ld b,0x10
l5a1a:
	add hl,hl
	push hl
	ld hl,(vreg_IX)
	ld (l5a30+1),a
	ld a,(hl)
	rra
	ld (hl),a
	push bc
	ld bc,0x0010
	push af
	add hl,bc
	pop af
	pop bc
	ld a,(hl)
	rra
	ld (hl),a
l5a30:
	ld a,0x00
	pop hl
	dec b
	jp nz,l5a1a
	call exx
	inc hl
	inc de
	push hl
	ld hl,(vreg_IX)
	inc hl
	ld (vreg_IX),hl
	pop hl
	dec b
	jp nz,l59c9
	ld c,0x10
	add hl,bc
	ex de,hl
	add hl,bc
	ex de,hl
	push hl
	ld hl,(vreg_IX)
	add hl,bc
	ld (vreg_IX),hl
	pop hl
	pop bc
	dec b
	jp nz,l59c6
	ld de,0x1ae0
	ld hl,SpriteSlots
	ld bc,0x02e0
	call CopyHLtoDEbc
	ld hl,l51b4
	ld de,0x1dc0
	ld bc,0x0240
	jp gz_end		; pal_via_copy + вернуть копии узоров
l5a8c:
	ld de,0x1530
l5a8f:
	push bc
	ld b,0x08
	ld c,(hl)
l5a93:
	ld (l5a99+1),a
	ld a,c
	rla
	ld c,a
l5a99:
	ld a,0x00
	rra
	dec b
	jp nz,l5a93
	ld (de),a
	inc hl
	inc de
	pop bc
	dec bc
	ld a,c
	or b
	jp nz,l5a8f
	ld hl,0x1530
	ret
InitPlayerVars:
	ld a,(0x1531)
	ld b,a
	ld a,(0x1533)
	ld c,a
	ld a,(0x154d)
	ld d,a
	ld a,(0x154f)
	ld e,a
	push bc
	push de
	ld hl,0x1530
	ld de,0x1531
	ld (hl),0x00
	ld bc,0x0200
l5acb:
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	dec bc
	ld a,b
	or c
	jp nz,l5acb
	pop de
	pop bc
	ld a,b
	ld (0x1531),a
	ld a,c
	ld (0x1533),a
	ld a,d
	ld (0x154d),a
	ld a,e
	ld (0x154f),a
	ld a,0x0c
	ld (0x1577),a
	ld a,0x18
	ld (0x1578),a
	ld a,0x01
	ld (0x157e),a
	ld a,0x05
	ld (0x157c),a
	ld a,0x6c
	ld (DeathFloorY),a
	ret
l5b01:
	db 0xfc,0x38,0x00,0x00
	db 0xcc,0x78
	db 0x00,0x00,0xec,0xb8,0x00,0x00,0xcc,0xff,0x00,0x00,0xcc,0xff,0x00,0x00,0x87,0x98
	db 0x58,0x03,0x87,0xa8,0xb4,0x03
l5b1d:
	db 0x8c,0xd0,0x00,0x00,0x8c,0xd0,0x00,0x00,0x8c,0xd0,0x00,0x00
l5b29:
	db 0xa7,0xe0,0xf4,0xa7,0xd0,0xf4,0xa7,0xc0,0xf4,0xa7,0xb0,0xf4
l5b35:
	ld a,0xc3
	ld hl,SpriteSlots
	ld de,0x14b1
	ld (hl),a
	ld bc,0x007f
l5b41:
	call cp_c
	call l5c0e
	ld hl,l5b01
	ld de,0x14dc
	ld bc,0x0014
l5b55:
	call cp_c
	push hl
	call dir_l
	jp nz,l5b6e
	ld hl,0x15ac
	ld a,0xff
	ld (hl),a
	inc hl
	ld (hl),a
l5b6e:
	pop hl
	ld a,(LevelEnimy)
	and 0x20
	jp z,l5b8d
	ld a,(0x1556)
	and 0x08
	jp nz,l5b8d
	ld de,0x14d4
	ld bc,0x0008
l5b85:
	call cp_c
l5b8d:
	ld hl,l5b1d
	ld de,0x14f0
	ld bc,0x000c
l5b96:
	call cp_c
	ld de,0x1508
	ld hl,l5b1d
	ld bc,0x0004
l5ba7:
	call cp_c
	call dir_l
	jp z,l5bbc
	ld a,0x20
	ld (0x1509),a
l5bbc:
	ld a,0x04
	ld hl,l5b29
	ld de,0x151c
l5bc4:
	ld bc,0x0003
	push af
l5bc8:
	call cp_c
	pop af
	inc de
	dec a
	jp nz,l5bc4
	call l45ce
	ld a,(LevelEnimy)
	ld b,a
	ld hl,l6faf
	and 0x02
	jp nz,l5bf1
	ld a,b
	and 0x01
	ld hl,l6534
	jp nz,l5bf1
	ld hl,l6546
l5bf1:
	ld (0x1560),hl
	ld a,0x0e
	call add_a_hl
	ld (0x1562),hl
	ld hl,l6558
	ld (0x1573),hl
	ld (0x1569),hl
	ld (0x156b),hl
	ld (0x156d),hl
	jp l5fd6
l5c0e:
	ld a,(Scene)
	and 0x1f
	ld hl,l5ccb
	call add_a_hl
	ld b,(hl)
	ld a,0x20
	call add_a_hl
	ld c,(hl)
	ld a,(0x1459)
	and 0x03
	jp nz,l5c2d
	ld b,a
	ld a,c
	and 0x80
	ld c,a
l5c2d:
	ld a,(0x1451)
	cp 0x01
	jp nz,l5c3b
	ld a,c
	and 0x77
	jp l5c48
l5c3b:
	cp 0x04
	jp nc,l5c4c
	cp 0x02
	jp z,l5c5d
	ld a,c
	and 0x7f
l5c48:
	ld c,a
	jp l5c5d
l5c4c:
	ld (l5c51+1),a
	and 0x01
l5c51:
	ld a,0x00
	jp nz,l5c5d
	ld a,c
	or b
	jp nz,l5c5d
	ld c,0x80
l5c5d:
	ld hl,0x1556
	ld (hl),b
	inc hl
	inc hl
	ld (hl),c
	ld a,(0x1451)
	cp 0x02
	ld a,0x03
	jp nz,l5c6f
	xor a
l5c6f:
	ld (0x1579),a
	ld a,c
	and 0x07
	jp z,l5c80
	ld hl,0x159c
	ld (hl),0x05
	inc hl
	ld (hl),0x05
l5c80:
	ld a,(Scene)
	and 0x02
	jp z,l5ca3
	ld a,(0x1556)
	and 0x06
	jp nz,l5ca3
	ld a,(LevelEnimy)
	and 0x08
	jp nz,l5ca3
	call l5d0b
	jp l5ca6
pal_y3:				; (pal_y2) поле: код 5 — жёлтый
	ld a, 0x76
	jp pal_c5
l5ca3:
	call SceneBuildEntry
l5ca6:
	call l5d89
	call l5f0a
	call l5d93
	call l5e06
	call l5e48
	call l5da3
	call l5ea6
	call l5ecf
	ld b,0x04
	ld hl,0x158c
l5cc3:
	ld (hl),0x20
	inc hl
	dec b
	jp nz,l5cc3
	ret
l5ccb:
	db 0x03,0x82,0x20,0x04,0x88,0x00,0x01,0x20,0x41,0x10,0xc0,0x00,0x88,0x40,0x88,0x20
	db 0x01,0x04,0x50,0x80,0x50,0x40,0x10,0x20,0x10,0x82,0x00,0x05,0x41,0x88,0x01,0x50
	db 0x80,0xa0,0x08,0x08,0x08,0x0c,0x80,0x0c,0x10,0x08,0x60,0x08,0x00,0x80,0x18,0x02
	db 0x10,0x08,0x48,0xa0
l5cff:
	db 0x40,0xc0,0x08,0x09,0x08,0x00,0x01,0x10,0x58,0x10,0x18,0x40
l5d0b:
	ld a,(Scene)
	and 0x0c
	rrca
	rrca
	ld (0x1557),a
	call jp_CASE_A
	dw l5d20
	dw l5d35
	dw l5d49
	dw l5d43
l5d20:
	call l5d61
l5d23:
	ld a,(0x1556)
	and 0x18
	jp nz,l5d57
l5d2b:
	call l602d
	dw l70b6 + 17, l720f, 0x3940	; тайлы, строки, место
	ret
l5d35:
	ld a,(0x1556)
	and 0x18
	jp nz,l5d20
	call l5d6b
	jp l5d2b
l5d43:
	call l5d75
	jp l5d23
l5d49:
	ld a,(0x1556)
	and 0x18
	jp nz,l5d43
	call l5d7f
	jp l5d2b
l5d57:
	call l602d
	dw l70b6 + 13, l7200 + 12, 0x3940	; тайлы, строки, место
	ret
l5d61:
	call l602d
	dw l70b6 + 6, l7169 + 15, 0x3860	; тайлы, строки, место
	ret
l5d6b:
	call l602d
	dw l70b6 + 6, l7169 + 52, 0x3860	; тайлы, строки, место
	ret
l5d75:
	call l602d
	dw l70b6 + 6, l7169 + 89, 0x3860	; тайлы, строки, место
	ret
l5d7f:
	call l602d
	dw l70b6 + 6, l7169 + 126, 0x3860	; тайлы, строки, место
	ret
l5d89:
	call l602d
	dw l70b6 + 22, l7270 + 3, 0x3a00	; тайлы, строки, место
	ret
l5d93:
	ld a,(0x1556)
	and 0x80
	ret z
	call l602d
	dw l70b6 + 26, l7270 + 6, 0x3a09	; тайлы, строки, место
	ret
l5da3:
	ld a,(0x1556)
	and 0x04
	ret z
	ld de,0x3a09
l5dac:
	ld hl,l7293
	ld bc,0x0202
	push de
	call l65a8
	pop de
	ld a,0x04
	call add_a_de
	ld a,e
	cp 0x19
	jp nz,l5dac
	ld hl,l60a8
	call dir_l
	jp z,l5dd0
	ld hl,l60ab
l5dd0:
	ld de,0x15a5
	ld b,0x04
	call l609d
	ld b,0x04
	ld hl,0x1595
l5ddd:
	ld (hl),0x10
	inc hl
	dec b
	jp nz,l5ddd
	ld a,0x20
	ld (0x159e),a
	ld hl,0x14fc
	ld (hl),a
	inc hl
	ld a,(0x13db)
	inc a
	ld (0x13db),a
	and 0x03
	rla
	rla
	rla
	rla
	rla
	add a,0x48
	ld (hl),a
	inc hl
	ld (hl),0xfc
	inc hl
	ld (hl),0x0a
	ret
l5e06:
	ld a,(0x1556)
	and 0x01
	ret z
	ld de,0x3a27
	ld b,0x05
l5e11:
	push bc
	ld hl,l7297
	ld bc,0x0002
	call CopyHLtoDEbc
	ld a,0x04
	call add_a_de
	pop bc
	dec b
	jp nz,l5e11
	ld hl,l60a9
	call dir_l
	jp z,l5e33
	ld hl,l60ac
l5e33:
	ld de,0x15a5
	ld b,0x05
	call l609d
	ld b,0x05
	ld hl,0x1595
l5e40:
	ld (hl),0x10
	inc hl
	dec b
	jp nz,l5e40
	ret
l5e48:
	ld a,(0x1556)
	and 0x10
	ret z
	ld hl,l60a7
	call dir_l
	jp z,l5e5c
	ld hl,l60aa
l5e5c:
	ld de,0x15a0
	ld b,0x05
	call l609d
	ld b,0x05
	ld hl,0x1590
l5e69:
	ld (hl),0x10
	inc hl
	dec b
	jp nz,l5e69
	ld hl,l7299
	ld de,0x39e7
	call l5e9a
	ld hl,l729f
	ld de,0x39cb
	call l5ea0
	ld hl,l72a7
	ld de,0x39cf
	call l5ea0
	ld hl,l72af
	ld de,0x39d3
	call l5ea0
	ld hl,l7299
	ld de,0x39f7
l5e9a:
	ld bc,0x0302
	jp l65a8
l5ea0:
	ld bc,0x0402
	jp l65a8
l5ea6:
	ld a,(0x1556)
	and 0x40
	ret z
	ld hl,0x15aa
	call dir_l
	ld (hl),0xdc
	ld a,0xd0
	jp z,l5ebf
	ld (hl),0x14
	ld a,0x20
l5ebf:
	ld hl,0x152c
	ld (hl),0x7c
	inc hl
	ld (hl),a
	inc hl
	inc hl
	ld a,0x10
	ld (hl),a
	ld (0x159a),a
	ret
l5ecf:
	ld a,(0x1556)
	and 0x20
	ret z
	ld hl,0x15ab
	call dir_l
	ld (hl),0xa0
	ld de,0x3a32
	ld a,0x94
	jp z,l5eee
	ld de,0x3a2a
	ld (hl),0x48
	ld a,0x54
l5eee:
	ld hl,l5f06
	push af
	call l4431
	pop af
	ld hl,0x152c
	ld (hl),0x80
	inc hl
	ld (hl),a
	inc hl
	inc hl
	ld a,0x10
	ld (hl),a
	ld (0x159b),a
	ret
l5f06:
	db 0x19,0x1a,0x1b,0xff
l5f0a:
	ld a,(0x1459)
	and 0x0f
	jp nz,pal_y1		; не замок: на поле код 5 — жёлтый
	ld (0x1556),a
	ld (LevelEnimy),a
	nop			; дальше адреса прежние
	nop
	call l602d
	dw l70b6 + 42, l72af + 8, 0x3929	; тайлы, строки, место
	ret
SceneBuildEntry:
	call l602d
	dw l70b6 + 20, l7270 + 2, 0x39e0	; тайлы, строки, место
	ld a,(Scene)
	rra
	rra
	rlca
	and 0x03
	call jp_CASE_A
	dw l5f40
	dw l5f46
	dw l5f4c
	dw l5f52
l5f40:
	call l5f58
	jp l5f82
l5f46:
	call l5f58
	jp l5fbb
l5f4c:
	call l5f9d
	jp l5fbb
l5f52:
	call l5f9d
	jp l5f82
l5f58:
	call l602d
	dw l70b6 + 92, l72af + 50, 0x3840	; тайлы, строки, место
	ld hl,l72f5
	ld de,0x38a0
	call l5f76
	ld hl,l7307
	ld de,0x3901
l5f70:
	ld bc,0x0804
	jp l5f7f
l5f76:
	ld bc,0x0306
	jp l5f7f
l5f7c:
	ld bc,0x0308
l5f7f:
	jp l65a8
l5f82:
	call l602d
	dw l70b6 + 118, l7307 + 32, 0x3850	; тайлы, строки, место
	ld hl,l72f5
	ld de,0x38ba
	call l5f76
	ld hl,l7307
	ld de,0x391b
	jp l5f70
l5f9d:
	call l602d
	dw l70b6 + 144, l7307 + 53, 0x3840	; тайлы, строки, место
	ld hl,l734c
	ld de,0x38a0
	call l5f7c
	ld hl,l7364
	ld de,0x3903
l5fb5:
	ld bc,0x0803
	jp l65a8
l5fbb:
	call l602d
	dw l70b6 + 169, l7370 + 12, 0x3850	; тайлы, строки, место
	ld hl,l734c
	ld de,0x38b8
	call l5f7c
	ld hl,l7364
	ld de,0x391b
	jp l5fb5
l5fd6:
	ld hl,l6029
	call l600e
	ld hl,0x14c3
	ld de,l600a
	ld b,0x04
l5fe4:
	ld a,(de)
	ld (hl),a
	inc de
	inc hl
	inc hl
	inc hl
	inc hl
	dec b
	jp nz,l5fe4
	ld hl,PlayerY
	ld (hl),0x6c
	inc hl
	ld a,(0x1458)
	ld (hl),a
	cp 0x08
	ld a,0x08
	jp z,l6001
	rrca
l6001:
	inc hl
	ld (hl),0x00
	ld (0x1539),a
	jp l6d88
l600a:
	db 0x08,0x0b,0x0d,0x04
l600e:
	ld de,SpriteSlots
	ld bc,0x0404
l6014:
	push hl
	push bc
	ld b,0x00
	push af
l6019:
	call cp_c
	pop af
	pop bc
	pop hl
	dec b
	jp nz,l6014
	ret
l6029:
	db 0x90,0x00,0x00,0x00
l602d:
	pop hl
	ld de,0x1550
	ld bc,0x0006
l6034:
	call cp_c
	push hl
l603d:
	ld hl,(0x1550)
	ld a,(hl)
	cp 0x80
	jp nz,l6054
	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld (0x1550),hl
	ex de,hl
	ld (0x1554),hl
	ex de,hl
	ld a,(hl)
l6054:
	or a
	ret z
	ld b,a
	and 0x7f
	ld c,a
	xor a
	ld (l6061+1),a
	ld a,b
	and 0x80
l6061:
	ld a,0x00
	ld b,a
	ld hl,(0x1552)
	ex de,hl
	ld hl,(0x1554)
	ex de,hl
	jp z,l6078
	ld a,(hl)
l6070:
	call l4390
	ld a,0x01
	jp l607e
l6078:
	push bc
	call CopyHLtoDEbc
	pop bc
	ld a,c
l607e:
	ld hl,(0x1552)
	call add_a_hl
	ld (0x1552),hl
	ld hl,(0x1550)
	ld a,(hl)
	and 0x7f
	inc hl
	ld (0x1550),hl
	ld hl,(0x1554)
	call add_a_hl
	ld (0x1554),hl
	jp l603d
l609d:
	ld a,(hl)
l609e:
	ld (de),a
	add a,0x20
	inc de
	dec b
	jp nz,l609e
	ret
l60a7:
	db 0x30
l60a8:
	db 0x48
l60a9:
	db 0x40
l60aa:
	db 0x48
l60ab:
	db 0x48
l60ac:
	db 0x30
