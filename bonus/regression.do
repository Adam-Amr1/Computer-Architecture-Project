onerror {quit -code 1 -force}
foreach name {T01 T02 T03 T04 T05 T06 T07 C01 C02 C03} {
 do ta/run_test.do $name
 do bonus/official_dynamic.do $name
}
quit -force
