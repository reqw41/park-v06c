# Сценарий «заставка»: без ввода — титул, демо (заставки KONAMI в порте нет: patch из lib.tcl).
source [file join [file dirname [info script]] lib.tcl]
proc scn {t} { if {$t >= 3000} stop }
