#!/bin/sh
qrencode -o "$1.png" "BCD
001
1
SCT

$3
$2
EUR$4


$5
" 
