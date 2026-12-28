# Общее для сценариев (docs/GOLDEN.md §5). Переменные игры — ref/msx_esl/p2.lst.
#   seqrun $t {действие ...} — последовательность, одно действие за раз:
#     {wait N}              N шагов без нажатий
#     {hold {клавиши} N}    держать N шагов
#     {tap клавиша}         нажать на 2 шага и отпустить на 2
#     {until условие N}     ждать условие (выражение Tcl, pk для чтения ОЗУ) не дольше N шагов
#     {poke адрес байт}     правка ОЗУ (строка W записи)
#     {loop {действия} K}   повторить K раз
#   Кончилась последовательность — stop.
set ::MLSTEP 0xE000; set ::FLAGS 0xE002; set ::SCENE 0xE054; set ::PX 0xE135; set ::WALK 0xE138

# Порт без заставки KONAMI (владелец 08.12): после ML_1 (фаза стала 2) — сразу ML_3 с задержкой 1,
# как делает бета (l49d6). Правки идут в запись строками W и повторяются бетой.
proc patch {t} { if {[pk $::MLSTEP] == 2} { poke 0xE000 3; poke 0xE004 1 } }

set ::q {}; set ::qinit 0; set ::cnt 0
proc expand {acts} {
  set out {}
  foreach a $acts {
    if {[lindex $a 0] eq "loop"} {
      for {set i 0} {$i < [lindex $a 2]} {incr i} { lappend out {*}[expand [lindex $a 1]] }
    } else { lappend out $a }
  }
  return $out
}
proc seqrun {t acts} {
  if {!$::qinit} { set ::q [expand $acts]; set ::qinit 1; set ::cnt 0 }
  while 1 {
    if {![llength $::q]} { kclear; stop; return }
    set a [lindex $::q 0]
    switch -- [lindex $a 0] {
      wait  { kclear; if {[incr ::cnt] > [lindex $a 1]} { next_act; continue } }
      hold  { kset [lindex $a 1]; if {[incr ::cnt] > [lindex $a 2]} { kclear; next_act; continue } }
      tap   { incr ::cnt; if {$::cnt <= 2} { kset [list [lindex $a 1]] } elseif {$::cnt <= 4} { kclear } else { next_act; continue } }
      until {
        kclear
        if {[uplevel #0 [list expr [lindex $a 1]]]} { next_act; continue }
        if {[incr ::cnt] > [lindex $a 2]} { puts stderr "сценарий: не дождались {[lindex $a 1]} на шаге $t"; next_act; continue }
      }
      poke  { poke [lindex $a 1] [lindex $a 2]; next_act; continue }
      default { error "неизвестное действие $a" }
    }
    return
  }
}
proc next_act {} { set ::q [lrange $::q 1 end]; set ::cnt 0 }
