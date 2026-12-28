# Сценарий «старт»: титул → «3» (1P, клавиатура) → первая сцена: бег вправо и прыжки,
# до смены нескольких сцен или гибели.
source [file join [file dirname [info script]] lib.tcl]
proc scn {t} {
  seqrun $t {
    {wait 300} {tap 3} {until {[pk $::MLSTEP] == 11} 600}
    {loop {{hold right 40} {hold {right space} 6} {hold right 20}} 40}
    {wait 200}
  }
}
