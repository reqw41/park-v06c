; ============================================================================
; _sndvec.asm — звук на любом Векторе: AY / ВИ53 / MUTE (клавиша S)
; Адаптация наработок King's Valley (vec_isr.asm): зеркало AY-регистров,
; AY->ВИ53 конвертер (по мотивам psgVector Д. Грачёва), проба AY, псевдошум.
; Живёт по ФИКСИРОВАННОМУ адресу 0x3b80 (хвост workspace за оверлеем
; спрайт-атрибутов): зону не трогает никто (замер полного марша), от
; бут-заливки и стартовой очистки vVRAM защищена патчами границ (см. b/m).
; Врезки: 0x107d/0x1080 (jp сюда вместо out;ret), call doSOUND -> vec_snd_frame.
; Клавиша S: строка 6 бит 0x08, готовый скан ISR лежит в 0x0e60.
; ============================================================================

; --- запись регистра AY: A = номер регистра (клобберов нет!) ---
vec_wrreg:
	ld (vec_reg), a
	push hl
	ld hl, vec_snd_mode
	inc (hl)		; mode==0 -> станет 1, флаг Z не годится: аккуратнее
	dec (hl)		; вернуть; флаги: Z если mode==0
	pop hl
	jp nz, vwr_skip
	out (0x15), a
vwr_skip:
	ret

; --- запись данных AY: A = данные (клобберов нет!) ---
vec_wrdat:
	push hl
	push af
	ld a, (vec_reg)
	and 0x0f
	add a, vec_ayregs & 0xff
	ld l, a
	ld a, 0
	adc a, vec_ayregs >> 8
	ld h, a
	pop af
	ld (hl), a		; зеркало — всегда
	push af
	ld a, (vec_snd_mode)
	or a
	jp nz, vwd_skip
	pop af
	out (0x14), a
	pop hl
	ret
vwd_skip:
	pop af
	pop hl
	ret

; --- кадровый хук: вместо call doSOUND в INT_Handler ---
vec_snd_frame:
	ld a, (vec_inited)
	or a
	call z, vec_snd_init	; первая инициализация (проба AY)
	call doSOUND		; родной плеер беты (пишет через vec_wrreg/wrdat)
	call vec_flushvi	; зеркало -> ВИ53 (только в режиме 1)
	call vec_joy		; джойстик Вектора -> буфер скана клавиатуры
	ret			; клавиша S снята: музыка — УС (_kvkeys.asm)
	nop
	nop
; --- часы луча героя: канал 2 ВИ53 считает свободно (режим 2, период 65536; в режиме AY
; ВИ53 молчит, импульс 1 отсчёт из 65536 не слышен). Зовут под di (_hero_bw.asm) ---
hx_clk_on:
	ld a, 0xb4
	out (0x08), a
	xor a
	out (0x09), a
	out (0x09), a
	ret

; --- первая инициализация: проба AY (как в KV: оба порта чтения) ---
vec_snd_init:
	ld a, 1
	ld (vec_inited), a
	xor a			; регистр 0 (8-битный, читается как есть)
	out (0x15), a
	ld a, 0x55
	out (0x14), a
	in a, (0x15)
	cp 0x55
	jp z, vin_p2
	in a, (0x14)
	cp 0x55
	jp nz, vin_noay
vin_p2:
	ld a, 0xaa		; вторая проба: шина могла запомнить байт
	out (0x14), a
	in a, (0x15)
	cp 0xaa
	jp z, vin_ay
	in a, (0x14)
	cp 0xaa
	jp z, vin_ay
vin_noay:
	xor a
	ld (vec_have_ay), a
	ld a, 1			; стартовый режим ВИ53
	ld (vec_snd_mode), a
	ret
vin_ay:
	ld a, 1
	ld (vec_have_ay), a
	xor a
	out (0x14), a		; регистр 0 обнулить после пробы
	ld (vec_snd_mode), a	; стартовый режим AY
	jp vec_snd_apply	; смеситель R7 игра записала до пробы (только в зеркало) — выгрузить; часы луча

; --- AY->ВИ53: каждый кадр, только в режиме 1 ---
; канал звучит если tone-бит R7=0 и громкость R8+n >= 6;
; делитель ВИ53 = AY-период * 13.5; дедуп по vec_vfreq.
; Порты: 0x08 ctrl, счётчики A/B/C = 0x0b/0x0a/0x09.
vec_flushvi:
	ld a, (vec_snd_mode)
	dec a
	ret nz
; -------- канал A --------
	ld a, (vec_ayregs+7)
	and 1
	jp nz, fvA_off
	ld a, (vec_ayregs+8)
	and 0x0f
	cp 6
	jp c, fvA_off
	ld hl, (vec_ayregs+0)
	call vec_ay2vi
	ld a, (vec_vch+0)
	or a
	jp nz, fvA_f
	ld a, 0x36		; канал был выкл: режим 3, LSB+MSB
	out (0x08), a
	ld a, 0xff		; бой кэша: ctrl-word остановил счётчик
	ld (vec_vfreq+0), a
	ld (vec_vfreq+1), a
	ld a, 1
	ld (vec_vch+0), a
fvA_f:
	push hl
	ld hl, (vec_vfreq+0)
	ld d, h
	ld e, l
	pop hl
	ld a, l
	cp e
	jp nz, fvA_w
	ld a, h
	cp d
	jp z, fvB
fvA_w:
	ld (vec_vfreq+0), hl
	ld a, l
	out (0x0b), a
	ld a, h
	out (0x0b), a
	jp fvB
fvA_off:
	ld a, (vec_vch+0)
	or a
	jp z, fvB
	xor a
	ld (vec_vch+0), a
	ld a, 0x36		; ctrl-word глушит до перезагрузки
	out (0x08), a
; -------- канал B --------
fvB:
	ld a, (vec_ayregs+7)
	and 2
	jp nz, fvB_off
	ld a, (vec_ayregs+9)
	and 0x0f
	cp 6
	jp c, fvB_off
	ld hl, (vec_ayregs+2)
	call vec_ay2vi
	ld a, (vec_vch+1)
	or a
	jp nz, fvB_f
	ld a, 0x76
	out (0x08), a
	ld a, 0xff
	ld (vec_vfreq+2), a
	ld (vec_vfreq+3), a
	ld a, 1
	ld (vec_vch+1), a
fvB_f:
	push hl
	ld hl, (vec_vfreq+2)
	ld d, h
	ld e, l
	pop hl
	ld a, l
	cp e
	jp nz, fvB_w
	ld a, h
	cp d
	jp z, fvC
fvB_w:
	ld (vec_vfreq+2), hl
	ld a, l
	out (0x0a), a
	ld a, h
	out (0x0a), a
	jp fvC
fvB_off:
	ld a, (vec_vch+1)
	or a
	jp z, fvC
	xor a
	ld (vec_vch+1), a
	ld a, 0x76
	out (0x08), a
; -------- канал C (тон или псевдошум) --------
fvC:
	ld a, (vec_ayregs+7)
	and 4
	jp nz, fvC_noise	; тон C выключен — может быть шум
	ld a, (vec_ayregs+10)
	and 0x0f
	cp 6
	jp c, fvC_off
	ld hl, (vec_ayregs+4)
	call vec_ay2vi
	ld a, (vec_vch+2)
	or a
	jp nz, fvC_f
	ld a, 0xb6
	out (0x08), a
	ld a, 0xff
	ld (vec_vfreq+4), a
	ld (vec_vfreq+5), a
	ld a, 1
	ld (vec_vch+2), a
fvC_f:
	push hl
	ld hl, (vec_vfreq+4)
	ld d, h
	ld e, l
	pop hl
	ld a, l
	cp e
	jp nz, fvC_w
	ld a, h
	cp d
	ret z
fvC_w:
	ld (vec_vfreq+4), hl
	ld a, l
	out (0x09), a
	ld a, h
	out (0x09), a
	ret
fvC_off:
	ld a, (vec_vch+2)
	or a
	ret z
	xor a
	ld (vec_vch+2), a
	ld a, 0xb6
	out (0x08), a
	ret
; псевдошум: у ВИ53 шума нет — LFSR даёт новый делитель каждый кадр (скрежет)
fvC_noise:
	ld a, (vec_ayregs+7)
	and 0x20		; бит 5 = шум C (0 = включён)
	jp nz, fvC_off
	ld a, (vec_ayregs+10)
	and 0x0f
	cp 6
	jp c, fvC_off
	ld a, (vec_vch+2)
	or a
	jp nz, fvn_run
	ld a, 0xb6
	out (0x08), a
	ld a, 1
	ld (vec_vch+2), a
fvn_run:
	ld a, (vec_nz_lfsr)
	or a
	jp nz, fvn_step
	ld a, 0xa5		; засев: нулевой LFSR залипает
fvn_step:
	rrca			; Galois LFSR
	jp nc, fvn_nox
	xor 0xb8
fvn_nox:
	ld (vec_nz_lfsr), a
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl		; 0..2040
	ld de, 600		; делитель 600..2640 -> 570..2500 Гц
	add hl, de
	ld a, l
	out (0x09), a
	ld a, h
	out (0x09), a
	ld hl, 0xffff		; кэш: недостижимое значение
	ld (vec_vfreq+4), hl
	ret

; --- джойстик Вектора (порт 0x0e, active-low: b0=R b1=L b2=U b3=D b6/7=FIRE) ---
; Бета порт 0x0e не читала вовсе (управление только с клавиатуры). Каждый кадр
; ПОСЛЕ штатного скана прижимаем биты в буфере строк 0x0e5a+ (active-low):
; стрелки -> строка 0 (R=0x40 L=0x10 U=0x20 D=0x80), FIRE -> пробел (строка 7,
; 0x80 = прыжок), а в фазах заставки/меню (0x1400 < 9) FIRE -> клавиша «1»
; (строка 2, бит 0x02) = старт «1 PLAYER with JOYSTICK» с кнопки.
vec_joy:
	call joy_rd		; 0Eh и «П», active-high: 1 = нажато
	or a
	ret z			; ничего не нажато (и порта нет: 0xff -> 0)
	ld b, a
	ld hl, 0x0e5a		; буфер строки 0 (стрелки)
	and 0x01		; RIGHT
	jp z, vj_l
	ld a, (hl)
	and 0xff-0x40
	ld (hl), a
vj_l:
	ld a, b
	and 0x02		; LEFT
	jp z, vj_u
	ld a, (hl)
	and 0xff-0x10
	ld (hl), a
vj_u:
	ld a, b
	and 0x04		; UP
	jp z, vj_d
	ld a, (hl)
	and 0xff-0x20
	ld (hl), a
vj_d:
	ld a, b
	and 0x08		; DOWN
	jp z, vj_f
	ld a, (hl)
	and 0xff-0x80
	ld (hl), a
vj_f:
	ld a, b
	and 0xc0		; FIRE1|FIRE2
	ret z
	ld hl, 0x0e61		; пробел (строка 7) = прыжок
	ld a, (hl)
	and 0xff-0x80
	ld (hl), a
	ld a, (0x1400)		; ML-фаза: заставка/меню?
	cp 9
	ret nc
	ld hl, 0x0e5c		; строка 2: «3» = старт 1P (клавиатура; джойстики подмешаны)
	ld a, (hl)
	and 0xff-0x08
	ld (hl), a
	ret

; RDPSG-заглушка восстановлена в 0x1083 (честный vec_rdpsg удалён ради места:
; ни один путь его не вызывал; вернём при необходимости 2P-джойстика)

hbd_2:				; шторка (hx_band, _edge.asm): строк в полосе = D + строк − R
	inc hl
	ld a, d
	add a, (hl)
	dec hl
	sub (hl)
hbd_3:				; с D вниз C строк
	dec a
	jp m, hx_ubx		; коробка выше полосы
	inc a
	ld c, a
	jp hbd_5

; --- GTSTCK: джойстик Вектора (0x0e) -> байт ввода беты ---
; Формат 0x1409 (замерен): 0x01=up 0x02=down 0x04=left 0x08=right 0x10=прыжок.
; Клоббер: A, B, C.
vec_gtstck:
	call joy_rd		; 0Eh и «П», active-high: R L U D . . F F
	ld b, a
	rrca
	rrca
	and 3			; U, D → биты 0, 1
	ld c, a
	ld a, b
	and 2			; L → бит 2
	rlca
	or c
	ld c, a
	ld a, b
	rra			; R → бит 3
	sbc a, a
	and 8
	or c
	ld c, a
	ld a, b
	cp 0x40			; FIRE1|FIRE2 → прыжок
	ld a, c
	ret c
	or 0x10
	ret

; --- чит, N: следующий экран. Из kvf_run (хвост ISR), A = фаза ≥ 8. Как выход героя вправо (l6c9c);
; на непройденном замке — герой к замку: обычный конец этапа с бонусом (номер этапа растёт) ---
kvf_n:
	cp 0x0b			; только в игре
	ret nz
	jp kvf_l		; L — следующая стадия (_edge.asm); HL = kv_cheat
kvf_nk:
	ld a, (0x0e5f)		; ряд 5: N = бит 6
	and 0x40
	or (hl)
	ret nz
	ld hl, (0x1459)		; L = сцена, H = сцена конца этапа (BCD)
	ld a, h
	cp l
	jp z, kvn_c
	ld hl, 0x140e		; выход вправо, вход в новую сцену слева
	ld (hl), 2
	ld l, 0x58
	ld (hl), 8
	ret

; --- HL = AY-период (12 бит) -> делитель ВИ53 (*13.5) ---
vec_ay2vi:
	ld a, h
	and 0x0f
	ld h, a
	ld b, h			; BC = P
	ld c, l
	add hl, hl
	ld e, l			; DE = 2P
	ld d, h
	add hl, hl		; 4P
	add hl, de		; 6P
	add hl, hl		; 12P
	add hl, bc		; 13P
	ld a, b
	or a
	rra
	ld b, a
	ld a, c
	rra
	ld c, a
	add hl, bc		; 13.5P
	ret

; --- перевести звук на выбранный источник (порядок: глушим всё, поднимаем нужное) ---
vec_snd_apply:
	call vec_snd_hush
	push af
	push bc
	push hl
	ld a, (vec_snd_mode)
	or a
	jp nz, vsa_done		; ВИ53 поднимет flushvi (vch=0), тишина — ничего
	ld hl, vec_ayregs	; режим AY: перезалить зеркало в чип
	ld c, 0
vsa_rel:
	ld a, c
	out (0x15), a
	ld a, (hl)
	out (0x14), a
	inc hl
	inc c
	ld a, c
	cp 14
	jp c, vsa_rel
	call hx_clk_on		; hush остановил ВИ53 — часы луча заново
vsa_done:
	pop hl
	pop bc
	pop af
	ret

; --- заглушить оба источника ---
vec_snd_hush:
	push af
	ld a, 7			; AY: только громкости в 0 (микшер не трогаем)
	out (0x15), a
	ld a, 0x3f
	out (0x14), a
	ld a, 8
	out (0x15), a
	xor a
	out (0x14), a
	ld a, 9
	out (0x15), a
	xor a
	out (0x14), a
	ld a, 10
	out (0x15), a
	xor a
	out (0x14), a
	ld a, 0x36		; ВИ53: остановить все три счётчика
	out (0x08), a
	ld a, 0x76
	out (0x08), a
	call hx_clk_on		; канал 2 — часы кадров (fr_poll): и в паузе идут, иначе АР2 не дождётся xs_main
	nop
	xor a
	ld (vec_vch+0), a
	ld (vec_vch+1), a
	ld (vec_vch+2), a
	pop af
	ret

; --- переменные (RAM в этой же зоне; бут-заливка сюда не доходит) ---
vec_ayregs:	ds 16		; зеркало R0-R15 (бета пишет и R15 — джойстик-порт MSX!)
vec_reg:	db 0		; латч номера регистра
vec_snd_mode:	db 1		; (1 до пробы AY: таймер ещё не запущен, кадры считает прерывание) 0=AY 1=ВИ53 2=тишина
vec_have_ay:	db 0
vec_inited:	db 0
vec_kbs_p:	db 0		; прошлое состояние строки 6
vec_vch:	ds 3		; каналы ВИ53 активны
vec_vfreq:	ds 6		; кэш делителей
vec_nz_lfsr:	db 0

; ============================================================================
; ЦВЕТНОЙ РЕНДЕР ТАЙЛОВ (KV-стиль «p3 схлопнут палитрой»)
; Вирт-цвета MSX складываются в план 3 (0xE000+вирт), рендер тайла пишет
; планы 0-2 по SCREEN2-цветам (fg/bg ниблы построчно). Цвет-адрес = паттерн
; +0xC000: PGT база 0x2000 ⇒ 0x2000+0xC000=0xE000 (склад). НЕ +0xE0 — съедет на паттерн.
; ============================================================================

; --- склад цветов, поточная ветка (был дроп): HL=вирт, данные в [af] ---
vec_col_st1:
	pop af
	push af
	ld a, h
	and 0x3f
	add a, 0xe0
	ld h, a
	pop af
	jp vec_col_put

; --- склад цветов, byDE (был дроп): DE=вирт, данные в [af] ---
vec_col_st2:
	ld l, e
	ld a, d
	add a, 0xe0
	ld h, a
	pop af
	jp vec_col_put

; --- запись цвета: вирт < bank1 (H < 0xE8) размножается на 3 трети ---
; Нужно сценам (fill @0x0580 и т.п.). GrayGreen логотипа @0x0200 тоже
; уходит в bank1/2 — PrepareAthleticLand после этого заливает bank1 белым
; и bank2 cyan (см. l4614).
vec_col_put:
	cp (hl)
	jp z, vcp_done		; дедуп: тот же цвет — не трогаем
	ld (hl), a
	push af
	ld a, h
	cp 0xe8
	jp nc, vcp_one		; уже bank1/2 — одна треть
	add a, 0x08
	ld h, a
	pop af
	ld (hl), a
	push af
	ld a, h
	add a, 0x08
	ld h, a
	pop af
	ld (hl), a
vcp_done:
	pop hl
	ret
vcp_one:
	pop af
	pop hl
	ret

; --- рендер тайла: стек [hl][af], HL=тень 0x38xx+, тайл в [af] ---
vec_tile_r:
	pop af
	cp (hl)
	jp z, v1061		; pop hl / ret
	ld (hl), a
	jp vtr_body

; --- форс-рендер тайла для restore-from-map: HL=адрес тени, без дедупа ---
; КОНТРАКТ ВЫЗОВА (хвост снимает 2 слова: pop hl + ret):
;   ld hl, <возврат> / push hl / push hl (dummy) / ld hl, <тень> / jp vec_tile_force
; клоббер: A,BC,DE,HL
vec_tile_force:			; (код снят 09.12: не вызывается; метка — для tools/prof_*)
vtr_body:
	jp xs_vin		; di / push de / push bc + XOR-снятие спрайтов с клетки (_xs.asm)
vtr_body3:
	ld (vtr_hlt), hl
	ld hl, 0x0000
	add hl, sp
	ld (vtr_sp), hl		; точка восстановления SP (после push de/bc)
	ld hl, (vtr_hlt)
	ld c, a			; C = тайл
	ld a, h
	sub 0x38
	ld b, a			; B = треть 0..2
	ld a, l
	and 0x1f
	add a, 0x80
	ld (vtr_ph), a		; hi плана 0 (столбец)
	ld a, l
	and 0xe0
	rrca
	rrca			; row*8
	ld l, a
	ld a, b
	rrca
	rrca			; треть*0x40
	add a, 0x18		; MSX 192 в Vector 256: чуть выше центра (+24)
	add a, l
	cpl
	ld (vtr_y), a		; экранный lo первой строки
	ld a, c			; DE = паттерн: (0x20+треть*8)<<8 + тайл*8
	rlca
	rlca
	rlca
	ld d, a
	and 0xf8
	ld e, a
	ld a, d
	sub e
	ld d, a
	ld a, b
	rlca
	rlca
	rlca
	add a, 0x20
	add a, d
	ld d, a
	jp vtr_chk		; быстрый путь: однородный цвет тайла (код в низе)
vtr_exit:
	jp xs_vout		; вернуть SP + XOR-возврат спрайтов на клетку (_xs.asm)
	nop
vtr_exit4:
	pop bc
	pop de
	ld a, (vtr_ei)
	or a
	ld a, 1
	ld (vtr_ei), a		; дефолт: main-контекст
	jp z, vx_nei
	ei
vx_nei:
	ld a, (de)
	pop hl
	ret

; LUT и scratch рендера живут в низовом паддинге (_isr_utils, 0x0f89+)

; --- быстрый путь: проверка однородности цвета тайла (перенесён из 0x0FCD) ---
; вход: DE=паттерн; выход: jp vtr_slow (пёстрый) или vtr_plane-цепочка
vtr_chk:
	ld a, c			; НОВОЕ: C=тайл (жив от vtr_body, до перезаписи ниже)
	ld (vtr_t), a		; для remap иконок жизней
	sub 0x15
	cp 4
	jp c, vtr_slow		; лица 0x15-0x18: всегда slow + face_cols
	sub 0x30 - 0x15		; 30–E4 — в таблице код (_edge.asm), цвет всегда из склада
	cp 0xe5 - 0x30
	jp c, vtr_chk_full
	ld l, c
	ld h, ct_flat_val >> 8
	ld a, (hl)
	cp 0xff			; сентинел "не однородный/неизвестный" (0xFF не встречается
	jp z, vtr_chk_full	; как реальный флэт-цвет в обзоре 35 сцен)
	ld c, a			; A и C = цвет-байт (нужны обоим ветвям CLUT ниже)
	jp vtr_chk_clut
vtr_chk_full:
	ld a, d			; цвет = паттерн + 0xC000 (= склад E000 при PGT@0x2000)
	add a, 0xc0
	ld h, a
	ld l, e
	ld a, (hl)
	ld c, a
	ld b, 7
vchk_l:
	inc hl
	cp (hl)
	jp nz, fo_slow
	dec b
	jp nz, vchk_l
vtr_chk_clut:
	rrca
	rrca
	rrca
	rrca
	and 0x0f
	add a, vec_clut & 0xff
	ld l, a
	ld a, vec_clut >> 8
	ld h, a
	ld a, (hl)
	ld (vtr_fg), a
	ld a, c
	and 0x0f
	add a, vec_clut & 0xff
	ld l, a
	ld a, (hl)
	jp vtc_d		; ставит vtr_bg; дизеринг — медленным путём
vtc_r:
	ld a, (vtr_ph)
	ld h, a
	ld a, (vtr_y)
	ld l, a
	ld c, 4			; маска плана 0
; --- план однородного тайла: C=маска, HL=верх столбца, DE=паттерн ---
vtr_plane:
	ld a, (vtr_fg)
	and c
	jp z, vp_nofg
	ld a, (vtr_bg)
	and c
	jp z, vp_copy
	jp vp_ffd		; fg и bg -> сплошной (0Fh у обоих — шахматка)
; --- стековая заливка столбца: A=байт, HL=верх (SP-хайджек, di уже стоит) ---
vp_fill:
	inc hl
	ld sp, hl
	ld h, a
	ld l, a
vp_fpush:
	push hl
	push hl
	push hl
	push hl
	ld hl, 0x0007
	add hl, sp		; HL = верх столбца обратно
	jp vp_next2
vp_zero:
	xor a
	jp vp_fill
vp_nofg:
	ld a, (vtr_bg)
	and c
	jp z, vp_zero
	jp vp_inv		; только bg: инверсная копия (стеком, в _edge)
; --- копия паттерна в столбец через СТЕК: 8 байт идут по УБЫВАЮЩИМ адресам,
; ровно как их кладёт push (H в sp-1, L в sp-2) => 4 push вместо 8 сторов.
; 45т на 2 байта против 78т — вдвое дешевле. SP уже наш (сохранён в vtr_sp).
vp_copy:
	inc hl
	ld sp, hl		; SP = верх столбца + 1
	ld b, 4
vp_pl:
	ld a, (de)
	ld h, a			; H -> верхняя строка пары
	inc de
	ld a, (de)
	ld l, a			; L -> следующая строка
	inc de
	push hl
	dec b
	jp nz, vp_pl
	ld hl, 0xffff
	add hl, sp		; HL = верх-8 (как ждёт хвост: он прибавит 8)
vp_nextc:
	ld a, e			; откат DE на начало паттерна
	sub 8
	ld e, a
	ld a, d
	sbc a, 0
	ld d, a
	ld a, l			; L: y0-8 -> y0
	add a, 8
	ld l, a
vp_next2:
	ld a, h
	add a, 0x20
	ld h, a
	cp 0xe0			; за планом 2 -> выход
	jp nc, vtr_exit
	ld a, c
	rrca			; маска 4 -> 2 -> 1
	ld c, a
	jp vtr_plane

; --- свизл-запись спрайт-паттернов: страница 0x18-0x1F -> план 3 (0xF8+) ---
vec_swz:
	jp xs_swz		; сброс кэша границ XS + свизл-запись (_xs.asm)
