; _util.asm — общие подпрограммы игры: места, которые в коде MSX повторялись
; (вход и выход — в строке метки; незатронутые регистры сохраняются)
dir_l:				; Z — вход слева
	ld a,(0x1458)
	cp 0x08
	ret
cp_80:				; узоры: 80h и F0h байт
	ld bc,0x0080
	jp CopyHLtoDEbc
cp_f0:
	ld bc,0x00f0
	jp CopyHLtoDEbc
fl_1180:			; буквы нижней трети — белые
	ld a,0xf0
	ld de,0x1180
	ld bc,0x0180
	jp l4390
exx:				; EXX: BC, DE, HL ↔ vreg_*2
	push hl
	ld hl,(vreg_DE2)
	ex de,hl
	ld (vreg_DE2),hl
	push bc
	ld hl,(vreg_BC2)
	ex (sp),hl
	ld (vreg_BC2),hl
	pop bc
	ld hl,(vreg_HL2)
	ex (sp),hl
	ld (vreg_HL2),hl
	pop hl
	ret
st_4:
	ld a,(0x1539)
	cp 0x04
	ret
jp_beg:				; начать прыжок: дуга HL, звук 3
	call l6ea4
	ld a,0x01
	ld (WalkMode),a
	ld a,0x03
	jp SelectMUSIC_A
cp_c:				; C байт (HL) → (DE)
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	dec c
	jp nz,cp_c
	ret
