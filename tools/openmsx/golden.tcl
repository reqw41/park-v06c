# Эталон по шагам логики Athletic Land (MSX-оригинал в openMSX без окна), docs/GOLDEN.md.
# Образец — ~/projects/mgear-v06c/tools/openmsx/bioslog.tcl.
#
# Шаг = вызов _MainGameLoop (CALL 412Ah в 4056h, возврат в 4059h) из обработчика прерывания
# (хук H.KEYI FD9Ah → 4038h). BIOS игра не зовёт: ввод — PPI (A9h/AAh) и PSG рег. 14.
#
# Модель времени (PK_HOLDIRQ, всегда): прерывание принимается, только если процессор стоит
# в холостом цикле (JR $ в 40A7h); любое другое (внутри шага, в хвосте обработчика, в
# инициализации) ПОГЛОЩАЕТСЯ заглушкой в ОЗУ C000h: PUSH AF / IN A,(99h) / POP AF / EI / RET.
# Так у стенда и у openMSX на шаг ровно одно прерывание, один doSOUND и один шаг логики.
#
# Окружение:
#   PK_INIT=файл      снять состояние на входе в картридж (4077h) и выйти (для стенда)
#   PK_SCN=сцен.tcl   запись по сценарию (proc scn {t}), PK_REC_OUT=файл — куда писать
#   PK_REC=файл       воспроизведение записи
#   PK_PRE/PK_POST    снимки «до» и «после» шага: ОЗУ E000h–E4FFh (500h байт)
#   PK_VID            после шага: VRAM 4000h + регистры VDP 8 + PSG 16 байт
#   PK_STEPS          предел шагов
set throttle off; set mute on
proc slot {pg} { expr {([debug read ioports 0xA8] >> (2 * $pg)) & 3} }
proc pk16 {a} { expr {[debug read memory $a] | ([debug read memory [expr {($a + 1) & 0xFFFF}]] << 8)} }
proc env {k {d ""}} { expr {[info exists ::env($k)] ? $::env($k) : $d} }
proc wopen {k} { set f [env $k]; if {$f eq ""} { return "" }; set h [open $f w]; fconfigure $h -translation binary; return $h }

set ::CART -1          ;# слот картриджа (страница 1) — узнаём на входе в 4077h
proc incart {} { expr {$::CART >= 0 && [slot 1] == $::CART} }

# ---- СОСТОЯНИЕ НА ВХОДЕ В КАРТРИДЖ (для стенда) ----
debug set_bp 0x4077 {} {
  if {$::CART >= 0} return
  set ::CART [slot 1]
  if {[env PK_INIT] ne ""} {
    set f [open [env PK_INIT] w]
    puts $f "sp [format %04x [reg sp]]"
    puts $f "regs [format {%04x %04x %04x %04x %04x %04x} [reg af] [reg bc] [reg de] [reg hl] [reg ix] [reg iy]]"
    puts $f "iff [reg iff]"
    puts $f "portA8 [format %02x [debug read ioports 0xA8]]"
    puts $f "vdpregs [binary encode hex [debug read_block {VDP regs} 0 8]]"
    puts $f "psgregs [binary encode hex [debug read_block {PSG regs} 0 16]]"
    puts $f "ram [binary encode hex [debug read_block memory 0xC000 0x4000]]"
    puts $f "vram [binary encode hex [debug read_block VRAM 0 0x4000]]"
    close $f
    exit
  }
}

# ---- ПРЕРЫВАНИЕ ----
set ::STUB 0xC000; set ::cancelled 0; set ::f 0; set ::minsp 0xFFFF
debug set_bp 0x0038 {[slot 0] == 0} {
  if {$::CART < 0} return
  if {[pk16 [reg sp]] != 0x40A7 || [slot 1] != $::CART} {
    set i 0
    foreach v {0xF5 0xDB 0x99 0xF1 0xFB 0xC9} { debug write memory [expr {$::STUB + $i}] $v; incr i }
    reg pc $::STUB; incr ::cancelled
    return
  }
  incr ::f
}

# ---- ШАГ ----
set ::t 0
set ::lastStep [env PK_STEPS [expr {1 << 30}]]
set ::pre [wopen PK_PRE]; set ::post [wopen PK_POST]; set ::vid [wopen PK_VID]
debug set_bp 0x4056 {[incart]} {
  incr ::t
  if {$::t > $::lastStep} { finish [expr {$::t - 1}]; return }
  if {[reg sp] < $::minsp} { set ::minsp [reg sp] }
  step_input $::t
  if {$::pre ne ""} { puts -nonewline $::pre [debug read_block memory 0xE000 0x500] }
}
debug set_bp 0x4059 {[incart]} {
  if {[reg sp] < $::minsp} { set ::minsp [reg sp] }
  if {$::post ne ""} { puts -nonewline $::post [debug read_block memory 0xE000 0x500] }
  if {$::vid ne ""} {
    puts -nonewline $::vid [debug read_block VRAM 0 0x4000]
    puts -nonewline $::vid [debug read_block {VDP regs} 0 8]
    puts -nonewline $::vid [debug read_block {PSG regs} 0 16]
  }
}

# ---- ВВОД ШАГА: матрица клавиатуры MSX, правки ОЗУ, итог LD A,R ----
array set ::mat {}; array set ::pend {}; set ::pokes {}
for {set r 0} {$r < 11} {incr r} { set ::mat($r) 0 }
# управление (ref/msx_esl/_utils_keys.asm): клавиатура — пробел (прыжок), стрелки;
# старт — цифры ряда 0: 1 = 1P джойстик, 2 = 2P джойстик, 3 = 1P клавиатура, 4 = 2P клавиатура
array set ::KEY {space {8 0} left {8 4} up {8 5} down {8 6} right {8 7} select {7 6} ret {7 7} esc {7 2}
  1 {0 1} 2 {0 2} 3 {0 3} 4 {0 4}}
proc kmask {k} { lassign $::KEY($k) r b; list $r [expr {1 << $b}] }
proc pendrow {r} { expr {[info exists ::pend($r)] ? $::pend($r) : $::mat($r)} }
proc kdown {k} { lassign [kmask $k] r m; set ::pend($r) [expr {[pendrow $r] | $m}] }
proc kup {k} { lassign [kmask $k] r m; set ::pend($r) [expr {[pendrow $r] & ~$m & 0xFF}] }
proc kclear {} { for {set r 0} {$r < 11} {incr r} { set ::pend($r) 0 } }
proc kset {keys} { kclear; foreach k $keys { kdown $k } }
proc poke {a v} { lappend ::pokes [list $a $v] }
proc pk {a} { debug read memory $a }
proc stop {} { set ::lastStep $::t }
proc recline {s} { if {$::recout ne ""} { puts $::recout $s } }
proc setrow {t r m} {
  set old $::mat($r)
  if {$old == $m} return
  set dn [expr {$m & ~$old & 0xFF}]; set up [expr {$old & ~$m & 0xFF}]
  if {$up} { keymatrixup $r $up }
  if {$dn} { keymatrixdown $r $dn }
  set ::mat($r) $m
  recline [format "%d K %d %02x" $t $r $m]
}
proc step_input {t} {
  if {$::scn} {
    if {[info procs patch] ne ""} { patch $t }
    scn $t
    foreach r [lsort -integer [array names ::pend]] { setrow $t $r $::pend($r) }
    array unset ::pend
    foreach pw $::pokes {
      lassign $pw a v
      debug write memory $a $v
      recline [format "%d W %04x %02x" $t $a $v]
    }
    set ::pokes {}
  } elseif {[info exists ::play($t)]} {
    foreach e $::play($t) {
      lassign $e op x y
      if {$op eq "K"} { setrow $t $x $y } else { debug write memory $x $y; recline [format "%d W %04x %02x" $t $x $y] }
    }
  }
}
proc finish {last} {
  if {[info exists ::done]} return; set ::done 1
  recline "end $last"
  puts stderr [format "шагов %d, кадров %d, поглощено прерываний %d, min SP %04x" $last $::f $::cancelled $::minsp]
  foreach h [list $::pre $::post $::vid $::recout] { if {$h ne ""} { close $h } }
  exit
}
set ::scn 0; set ::recout ""
if {[env PK_REC_OUT] ne ""} {
  set ::recout [open [env PK_REC_OUT] w]; fconfigure $::recout -translation lf
  puts $::recout "# pk-rec 1 (docs/GOLDEN.md): <шаг> K <ряд> <нажатые hex> | W <адрес> <байт> | A <адрес> <LD A,R>"
}
if {[env PK_SCN] ne ""} {
  set ::scn 1
  source [env PK_SCN]
  recline "scenario [file rootname [file tail [env PK_SCN]]]"
}
if {[env PK_REC] ne ""} {
  set fh [open [env PK_REC]]; fconfigure $fh -encoding utf-8
  foreach ln [split [read $fh] "\n"] {
    set w [split [string trim $ln]]
    if {[llength $w] < 2 || [string index $ln 0] eq "#"} continue
    lassign $w s op x y
    switch -- $op {
      K { lappend ::play($s) [list K $x [scan $y %x]] }
      W { lappend ::play($s) [list W [scan $x %x] [scan $y %x]] }
    }
    if {$s eq "end"} { set ::lastStep [expr {min($::lastStep, $op)}] }
    if {$s eq "scenario"} { recline "scenario $op" }
  }
  close $fh
}

# LD A,R (ED 5Fh) — 5 мест в ПЗУ; итог пишется в запись строкой A, стенд подставляет его в A.
# В шаге 0 (инициализация) тоже возможен — тогда шаг = 0.
proc on_ldar {pc} {
  if {![incart]} return
  set ::ldar_pc $pc
  set ::ldar_bp [debug set_bp [expr {$pc + 2}] {} on_ldar_done]
}
proc on_ldar_done {} {
  recline [format "%d A %04x %02x" $::t $::ldar_pc [expr {[reg af] >> 8}]]
  debug remove_bp $::ldar_bp
}
foreach a {0x5904 0x5D4B 0x62C2 0x630D 0x6452} { debug set_bp $a {} [list on_ldar $a] }

# СТОРОЖ: шаг не сменился за 3 с реального времени — прогон завис.
set ::wd_t -1
proc watchdog {} {
  if {$::t == $::wd_t && $::t > 0} {
    puts stderr [format "СТОРОЖ: шаг %d стоит; PC=%04x SP=%04x" $::t [reg pc] [reg sp]]
    finish [expr {$::t - 1}]; exit 3
  }
  set ::wd_t $::t
  after realtime 3 watchdog
}
after realtime 3 watchdog
