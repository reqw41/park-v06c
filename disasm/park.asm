; Athletic Land beta (ivagor/TimSoft 2010) — релоцируемая реконструкция
; Все адресные ссылки — метки; структура файлов по образцу ESL

	org 0x100

	.include "src/_boot_vec.asm"
	org 0x0f6c	; ЯКОРЬ (не двигать)
	.include "src/_isr_utils.asm"
	org 0x13d3	; ЯКОРЬ (не двигать)
	.include "src/_workspace.asm"
	org 0x4000	; ЯКОРЬ (не двигать)
	.include "src/_main_loop.asm"
	.include "src/_gfx_data.asm"
	.include "src/_scene_build.asm"
	.include "src/_util.asm"
	.include "src/_game_action.asm"
	.include "src/_game_player.asm"
	.include "src/_sound.asm"
