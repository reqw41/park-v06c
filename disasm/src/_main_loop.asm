; _main_loop.asm: 0x4000+
l4000:
	ld hl,0x1404
	dec (hl)
	jp z,l4043
	ld a,(hl)
	and 0x08
	jp nz,l4033
	ld a,(0x1402)
	rra
	rra
	rra
	rra
	and 0x03
	ld hl,l402f
	call add_a_hl
	ld a,(hl)
	ld de,0x3a00
	call add_a_de
	ld bc,0x0020
	xor a
	jp l4390
l402f:
	db 0x00,0x00,0x00,0x00	; мигает строка 16 (PRESS START) при любом режиме
l4033:
	call l464c
	jp c,l4033
	xor a
	ld (0x140a),a
	ld hl,l4919
	jp l442d
l4043:
	call l42d3
	ld a,0xff
	ld (0x140f),a
	inc a
	ld (0x1401),a
	jp l41b1
l4052:
	call l43bf
	ret p
	ld hl,0x1402
	ld a,(hl)
	or 0x40
	ld (hl),a
	ld hl,0x1450
	ld a,(kv_cheat)
	or a
	jp z,l4063
	dec (hl)
l4063:
	call pal_off		; экран игрока появляется готовым
	call l446f
	call PrepareSceneGfx
	call l451c
	ld a,(0x1401)
	or a
	ld hl,l49a4
	call z,l4227
	ld hl,0x140d
	xor a
	cp (hl)
	jp z,l4097
	ld (hl),a
	ld a,0x0a
	call SelectMUSIC_A
	ld a,(0x1451)
	or a
	jp z,l4266
	ld hl,l49c3
	call l442d
	ld de,0x2000
	call l4491
l4097:
	call pal_on
	ld a,0x90
	jp l41b3
l409c:
	ld hl,0x1404
	dec (hl)
	ret nz
	ld a,0x8e
	call SelectMUSIC_A
	xor a
	ld de,0x3920
	ld bc,0x0020
	call l4390
	ld de,0x3980
	ld bc,0x0020
	xor a
	call l4390
	call pal_off		; первая сцена появляется готовой
	call main_loop_dispatch
	call pal_on
	jp l41b1
l40c0:
	call l56f7
	ld hl,0x140c
	xor a
	cp (hl)
	jp nz,l41b1
	inc hl
	cp (hl)
	jp nz,l40db
	inc hl
	cp (hl)
	ret z
	ld a,0x0f
	ld (0x1400),a
	jp v13a3
l40db:
	ld a,0x0f
	ld (0x1400),a
	ret
l40e1:
	xor a
	ld (0x140c),a
	ld (0x140f),a
	ld a,(0x1450)
	or a
	jp nz,l4107
	call l43bf
	ret p
	ld a,0x93
	call SelectMUSIC_A
	ld hl,l4997
	call l4227
	ld a,0x0d
	ld (0x1400),a
	xor a
	jp l41b3
l4107:
	ld a,0x90
	call SelectMUSIC_A
	ld a,(0x1480)
	or a
	ld hl,0x1401
	ld (hl),0x00
	jp nz,l41b6
	call l425a
	jp l4133
l411e:
	ld hl,0x1450
	ld de,0x1480
	ld b,0x20
	call l4441
	ld hl,0x1402
	ld a,(hl)
	xor 0x80
	ld (hl),a
	call l444d
l4133:
	jp l41a9
l4136:
	ld hl,0x1404
	dec (hl)
	ret nz
	ld a,(0x1480)
	or a
	ld a,0x0c
	jp nz,l41ab
	ld hl,0x1402
	ld a,(hl)
	and 0xbf
	ld (hl),a
	ld a,0x50
	ld (0x1404),a
	ld (0x140b),a
	xor a
	jp l41ab
l4157:
	ld a,0xec
	call l6894
	ld hl,0x151c
	ld de,0x3b6c
	ld bc,0x0010
	call CopyHLtoDEbc
	ld a,(0x1412)
	or a
	ret nz
	ld a,(0x1403)
	and 0x03
	ret nz
	ld a,(0x1455)
	cp 0x02
	jp z,l4185
	ld de,0x0200
	call l448c
	jp l67a1
l4185:
	ld hl,0x1450
	inc (hl)
l4185_s:
	inc hl
	ld a,(hl)
	add a,0x01
	daa
	ld (hl),a
	ld hl,0x145a
	ld a,(hl)
	add a,0x10
	daa
	ld (hl),a
	xor a
	ld (0x140f),a
	call l425a
	ld a,0x3a
	ld (0x1455),a
	ld hl,0x383e
	ld (scrScene),hl
l41a9:
	ld a,0x08
l41ab:
	ld (0x1400),a
	jp l41b1
l41b1:
	ld a,0x50
l41b3:
	ld (0x1404),a
l41b6:
	ld hl,0x1400
	inc (hl)
	ret
l41bb:
	ld a,0x06
	call SelectMUSIC_A
	xor a
	ld (0x140f),a
	call l43bf
	ret p
	ld hl,0x140e
	ld b,(hl)
	ld (hl),0x00
	ld hl,0x1453
	ld a,(hl)
	ld (l41d8+1),a
	ld a,b
	and 0x02
l41d8:
	ld a,0x00
	jp z,l41de
	cpl
l41de:
	inc hl
	rra
	jp c,l41f5
	dec (hl)
	ld a,(hl)
	jp z,l41ec
	inc a
	jp nz,l41f2
l41ec:
	ld a,0x01
	ld (hl),a
	dec hl
	xor (hl)
	ld (hl),a
l41f2:
	jp l41fb
l41f5:
	inc (hl)
	jp nz,l41fb
	ld (hl),0x38
l41fb:
	call sc_next		; l4239 и pal_br
l41fe:
	jp l41b1
l4201:
	call InitPlayerVars
	call l5b35
	call l456f
	ld a,0x0b
	ld (0x1400),a
	ret
l4210:
	ld hl,Scene
	ld a,(hl)
	cp 0x02
	jp z,v139c
	call InitPlayerVars
	call l451c
	call l5b35
	ld a,0x06
	jp l41ab
l4227:
	call l442d
	ld a,(0x1402)
	rlca
	and 0x01
	add a,0x31
	ld de,0x3933
	jp xf_11bf
l4239:
	ld a,(Scene)
l423c:
	ld b,a
	sub 0x64
	jp nc,l423c
	ld c,0x00
l4244:
	ld a,b
	sub 0x0a
	jp c,l4254
	push af
	ld a,c
	add a,0x10
	ld c,a
	pop af
	ld b,a
	jp nz,l4244
l4254:
	ld a,c
	or b
	ld (0x1459),a
	ret
l425a:
	ld hl,0x1401
	ld a,(0x1402)
	xor 0x20
	and 0x20
	ld (hl),a
	ret
l4266:
	call l602d
	dw l4266 + 13, l4266 + 35, 0x38a7	; тайлы, строки, место
	xor a
	jp l41b3
	db 0x92,0x80,0xc7,0x38,0x12,0x80,0xe7,0x38,0x92,0x80,0x07
	db 0x3a,0x12,0x80,0x27,0x3a,0x12,0x80,0x47,0x3a,0x12,0x00,0x40,0x40,0x41,0x4c,0x4c
	db 0x01,0x53,0x54,0x41,0x47,0x45,0x01,0x43,0x4c,0x45,0x41,0x52,0x01,0x40,0x40,0x50
	db 0x52,0x4f,0x47,0x52,0x41,0x4d,0x40,0x40,0x40,0x40,0x41,0xad,0x48,0x01,0x59,0xad
	db 0x49,0x53,0x4f,0x55,0x4e,0x44,0x01,0x01,0x40,0x40,0x40,0x40,0x59,0xad,0x4f,0x01
	db 0x01,0x01,0x01,0x43,0x47,0x01,0x01,0x01,0x01,0x01,0x40,0x40,0x40,0x40,0x52,0xad
	db 0x53,0x01,0x43,0xad,0x4b
l42d3:
	ld hl,0x1443
	ld de,0x1444
	ld bc,0x0100
	ld (hl),0x00
l42de:
	call cp_c
	ld hl,l4314
	ld de,0x1450
	ld bc,0x000b
l42ef:
	call cp_c
	ld a,(0x1402)
	ld (l42ff+1),a
	and 0x20
l42ff:
	ld a,0x00
	ret z
	ld hl,0x1450
	ld de,0x1480
	ld bc,0x0020
l430b:
	jp cp_c
l4314:
	db 0x03,0x01,0x00,0x00,0x00,0x3a,0x3e,0x38,0x08,0x00,0x10
l431f:
	call l4354
	ld a,0x07
	call vec_wrreg
	ld a,0xb8
	call kv_wrdat
	call l444d
	xor a
	ld bc,0x03a0
	ld d,0x08
l4335:
	push af
	ld a,d
	call vec_wrreg
	pop af
	inc d
	call kv_wrdat
	dec b
	jp nz,l4335
	ld de,0x0000
	ld bc,0x3b80	; ПАТЧ: очистка vVRAM не трогает зону звука (было 0x4000)
	xor a
	jp l4390
l4354:
	ld hl,l4379
	ld de,0x1438
	ld bc,0x0008
l435d:
	call cp_c
	ld hl,0x1438
	ld b,0x08
	ld d,0x80
l436c:
	ld e,(hl)
	di
	call v1177
	ei
	inc hl
	inc d
	dec b
	jp nz,l436c
	ret
l4379:
	db 0x02,0xe2,0x0e,0x7f
	db 0x07,0x76
	db 0x03,0xe1
CopyHLtoDEbc:
	call v1177
l4384:
	ld a,(hl)
	call v117f
	inc hl
	dec bc
	ld a,b
	or c
	jp nz,l4384
	ret
l4390:
	ld h,a
	call v1177
l4394:
	ld a,h
	call v117f
	dec bc
	ld a,b
	or c
	jp nz,l4394
	ret
l439f:
	ld a,(de)
	ex de,hl
	ld (de),a
	ex de,hl
	inc hl
	inc de
	dec bc
	ld a,c
	or b
	jp nz,l439f
	ret
l43ac:
	ld de,0x2000
	ld hl,0x2800
	ld bc,0x0800
	call l439f
	ld bc,0x0800
	jp l439f
l43be:
	ret
l43bf:
	ld d,0x38
	ld hl,0x1404
	ld b,0x18
	ld (l43cc+1),a
	ld a,0xd0		; список спрайтов выключен — и сперва стереть нарисованное:
	ld (0x3b00),a		; шаг шторки держит DI, прерывания могут теряться подряд, и
	ld a,(XS_OLD)		; стирание вернуло бы кусок фона на уже чёрное
	cp 0xd0
	jp z,l43cb
	ei
	halt			; кадр: xs_off
l43cb:
	ld a,(hl)
	and 0x40
l43cc:
	ld a,0x00
	jp nz,l43dc
	ld a,0x1f
	sub (hl)
	ld e,a
	ld a,(hl)
	or 0x40
	ld (hl),a
	jp l43e5
l43dc:
	push af
	ld a,(hl)
	and 0xbf
	ld (hl),a
	pop af
	dec (hl)
	ret m
	ld e,(hl)
l43e5:
	ld a,(0x1402)
	and 0x40
	jp z,l43f3
	ld a,0x40
	add a,e
	ld e,a
	ld b,0x13
l43f3:
	xor a
	call xf_11bf
	ld a,0x20
	call add_a_de
	dec b
	jp nz,l43f3
	ld a,(0x140f)
	or a
	jp nz,l4415
	ld hl,l4417
	call l442d
l4415:
	xor a
	ret
l4417:
	db 0xb6,0x3a,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xfe,0xd6,0x3a,0x00,0x00,0x00
	db 0x00,0x00,0x00,0x00,0x00,0xff
l442d:
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
l4431:
	ld a,(hl)
	inc hl
	ld b,a
	inc b
	ret z
	inc b
	jp z,l442d
	call xf_11bf
	inc de
	jp l4431
l4441:
	ld c,(hl)
	ld a,(de)
	ld (hl),a
	ld a,c
	ld (de),a
	inc hl
	inc de
	dec b
	jp nz,l4441
	ret
l444d:
	ld a,0x0f
	call vec_wrreg
	ld a,0x8f
	ld hl,0x1402
	ld (l445d+1),a
	ld a,(hl)
	and 0x80
l445d:
	ld a,0x00
	jp z,l446b
	push af
	or 0x40
	ld (l4469+1),a
	pop af
l4469:
	ld a,0x00
l446b:
	jp kv_wrdat
l446f:
	ld a,0xf0
	ld de,0x0180
	ld bc,0x0180
	call l4390
	ld hl,l4752
	ld de,0x2180
	ld bc,0x0180
	call CopyHLtoDEbc
	call l43ac
	jp l43be
l448c:
	ld a,0x01
	call SelectMUSIC_A
l4491:
	ld a,(0x1402)
	add a,a
	ret p
	ld hl,0x1443
	jp nc,l449e
	ld l,0x46
l449e:
	ld a,(hl)
	add a,e
	daa
	ld (hl),a
	ld e,a
	inc l
	ld a,(hl)
	adc a,d
	daa
	ld (hl),a
	ld d,a
	jp nc,l44c5
	inc hl
	ld a,(hl)
	adc a,0x00
	daa
	ld (hl),a
	jp nc,l44c6
	ld bc,0x9999
	push hl
	ld h,b
	ld l,c
	ld (0x1440),hl
	ld (0x1441),hl
	pop hl
	jp l454f
l44c5:
	inc hl
l44c6:
	ld a,(0x1452)
	cp (hl)
	push de
	push hl
	jp nc,l44e6
	add a,0x02
	daa
	jp nc,l44d7
	ld a,0xff
l44d7:
	ld (0x1452),a
	ld hl,0x1450
	inc (hl)
	call l45ce
	ld a,0x0c
	call SelectMUSIC_A
l44e6:
	pop hl
	ld a,(0x1442)
	ld b,(hl)
	sub (hl)
	ex de,hl
	pop de
	jp c,l4510
	jp nz,l4558
	push hl
	ld hl,(0x1440)
	ld (l450a+1),a
	ld a,l
	sbc a,e
	ld l,a
	ld a,h
	sbc a,d
	ld h,a
	jp c,l4508
	or l
	jp l450a
l4508:
	or l
	scf
l450a:
	ld a,0x00
	pop hl
	jp nc,l4558
l4510:
	ex de,hl
	ld (0x1440),hl
	ex de,hl
	ld a,b
	ld (0x1442),a
	jp l454f
l451c:
	ld hl,l48d2
	call l442d
	ld a,(0x1402)
	ld (l452a+1),a
	and 0x20
l452a:
	ld a,0x00
	jp z,l453d
	ld hl,l4905
	call l442d
	ld a,(0x1402)
	xor 0x80
	call l455b
l453d:
	call l4578
	call l67e4
	call l456f
	ld hl,l490d
	ld de,0x3ae2
	call l4431
l454f:
	ld hl,0x1442
	ld de,0x380f
	call l456a
l4558:
	ld a,(0x1402)
l455b:
	ld de,0x3805
	ld hl,0x1445
	add a,a
	jp nc,l456a
	ld e,0x25
	ld hl,0x1448
l456a:
	ld b,0x03
	jp l4580
l456f:
	ld de,0x3afc
	ld hl,0x1459
	jp l457e
l4578:
	ld de,0x381c
	ld hl,0x1451
l457e:
	ld b,0x01
l4580:
	ld a,(hl)
	push af
	and 0x0f
	or 0x30
	ld c,a
	pop af
	and 0xf0
	rra
	rra
	rra
	rra
	or 0x30
	call xf_11bf
	inc de
	ld a,c
	call xf_11bf
	dec hl
	inc de
	dec b
	jp nz,l4580
	ret
l459f:
	push hl
	ld hl,(0x1402)
	ld b,h
	ld c,l
	pop hl
	ld a,b
	and 0x1f
	ret nz
	ld de,0x3802
	ld hl,l48ff
	ld (l45b6+1),a
	ld a,c
	and 0x80
l45b6:
	ld a,0x00
	jp z,l45c0
	ld hl,l4905
	ld e,0x22
l45c0:
	call v11e4
	or a
	jp z,l442d
	xor a
	ld bc,0x0003
	jp l4390
l45ce:
	ld a,(0x1400)
	cp 0x09
	ret z
	ld hl,0x151f
	ld (0x1586),hl
	ld de,0x3abc
	ld a,(0x1450)
	ld c,a
	ld b,0x04
l45e3:
	push de
	ld hl,l460f
	dec c
	jp p,l45ee
	ld hl,l460a
l45ee:
	push bc
	ld bc,0x0202
	call l65a8
	ld b,(hl)
	ld hl,(0x1586)
	ld (hl),b
	inc hl
	inc hl
	inc hl
	inc hl
	ld (0x1586),hl
	pop bc
	pop de
	dec de
	dec de
	dec b
	jp nz,l45e3
	ret
l460a:
	db 0x00,0x00,0x00,0x00,0x00
l460f:
	db 0x15,0x17,0x16,0x18,0x06
l4614:
	ld hl,l467f
	call l4a3d
	ld de,0x4200
	ld b,LOGO_N
l461f:
	push bc
	push de
	ld hl,l4746
	call l4a41
	pop hl
	ld bc,0x0010
	add hl,bc
	ex de,hl
	pop bc
	dec b
	jp nz,l461f
	; GrayGreen @0x0200 с репликацией задел bank1/2 — вернуть ©/PLAY SELECT
	; белыми, затем cyan меню в bank2 (как MSX PGC3).
	ld a,0xf0
	ld de,0x0980
	ld bc,0x0180
	call l4390
	call fl_1180
	ld de,0x3966
	ld bc,0x0013
	xor a
	call l4390
	xor a
	ld (0x140a),a
	ret
l464c:
	ld hl,0x140a
	ld a,(hl)
	inc (hl)
	cp LOGO_N
	jp nc,l4674
	ld de,LOGO_A
	ld c,a
	add a,e
	ld e,a
	ld a,c
	add a,a
	add a,0x40
	ld c,a
	ld b,0x03
	xor a
l4664:
	call xf_11bf
	ld a,0x20
	call add_a_de
	ld a,c
	inc c
	dec b
	jp nz,l4664
	scf
	ret
l4674:
	push af
	ld hl,l490b
	call l442d
	pop af
	cp 0x34
	ret
