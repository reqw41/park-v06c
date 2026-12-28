; _hero_u0.asm — рамка героя: сброс (дыра 0FA9–0FC9; см. _hero.asm)
; --- рамка XOR-спрайтов героя ---
hx_u0:
	xor a
	ld (xs_hit), a		; спрайты в рамке: ставит xt_scan (hd_lo)
	ld hl, 0x00ff		; верх/левый = FF, низ/правый = 0
	ld (hx_ylo), hl
	ld (hx_clo), hl
	ret
