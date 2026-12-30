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
; --- старт с живой клавиши или кнопки: без повторного показа титула (у MSX игра стирает экран,
; рисует титул заново и 80 шагов мигает PRESS START). Записи ввода MSX идут мимо буфера строк
; 0E5Ah (стенд подменяет v1088), для них всё как в оригинале. ---
st_key:
	ld a,(0x0e5c)		; строка «1»–«4»: сюда же пишут пробел и огонь
	ld (st_k),a
	xor a
	ld (st_l),a		; нажатие принято
	jp l444d
st_go:
	ld a,0xff
st_k	equ $-1
	inc a
	jp z,l13b3
	ld a,0x9c		; мелодия старта — под шторку
	call SelectMUSIC_A
	jp l4043
; --- чёрная палитра на время постройки экрана: загружает начало прерывания ---
pal_off:
	ld hl,pal_blk+15
	call pal_set
	ei
	halt			; строить — когда экран уже чёрный
	ret
pal_on:
	ld hl,pal_rgb5+15
	ld (pal_t),hl		; дальше и титул в палитре игры
pal_set:
	ld (pal_src),hl
	ld a,1
	ld (pal_need),a
	ret
ti_off:
	call pal_off
	jp l446f
ti_on:
	call l442d
	ld hl,0x0e71		; первый титул — v4, после демо и игры — v5 (как CLUT)
pal_t	equ $-2
	jp pal_set
; --- старт с титула и из демо (из kvf_run, хвост ISR; A = фаза): пробел, огонь = «3»;
; F1+F3 — с читом. Нажатие помнится, пока его не заберёт шаг логики: во время постройки
; экрана шаг длится десятки кадров, и короткое нажатие терялось. ---
kvf_t:
	cp 8
	jp c,kt_1
	cp 0x12			; 12h, 13h — смена сцены в демо
	jp c,kvf_n		; игра: чит, N — следующий экран
kt_1:
	ld hl,st_l
	ld a,(hl)
	cp 2
	jp z,kvf_go
	ld a,(0x0e5b)		; ряд 1: F1 = бит 3, F3 = бит 5; вместе — старт с читом
	and 0x28
	ld (kv_cheat),a		; 0 = чит; обычный старт его снимает
	jp z,kt_2
	ld a,(0x0e61)		; ряд 7: пробел = бит 7
	add a,a
	jp nc,kt_2
	ld a,(0x0e5a)		; ряд 0: ВК = бит 2 — тоже старт
	and 0x04
	jp z,kt_2
	ld (hl),0
	ret
kt_2:
	inc (hl)
	jp kvf_go
st_l:	db 0			; 2 — старт нажат, шаг логики его ещё не забрал. Нужны два прерывания подряд:
				; в первом после пуска порт джойстика ещё не настроен и читается как «всё нажато»
; --- ВК (C = свежие нажатия): NZ — переключить паузу. На титуле и в демо (фазы те же, что в kvf_t)
; паузы нет: картинка вставала, и пробел не запускал игру ---
kv_vk:
	ld a,(0x1400)
	cp 8
	jp c,kvk_0
	cp 0x12
	ld a,c
	jp c,kvk_1
kvk_0:
	xor a
kvk_1:
	and 0x04
	ret
pal_blk:
	ds 16
