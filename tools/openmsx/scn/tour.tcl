# Сценарий «тур»: старт «3», затем в каждой сцене герой ставится к правому краю (PlayerXPos = 232,
# как телепорт перф-гейта беты) и бежит вправо — проход всех сцен подряд (смена STAGE, сложность).
source [file join [file dirname [info script]] lib.tcl]
proc scn {t} {
  seqrun $t {
    {wait 300} {tap 3} {until {[pk $::MLSTEP] == 11} 600}
    {loop {{until {[pk $::MLSTEP] == 11} 900} {wait 150} {poke 0xE135 232} {hold right 40}} 55}
    {wait 100}
  }
}
