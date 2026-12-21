onerror {quit -code 1 -force}
foreach name {B1 B2} {
 foreach mode {static dynamic} {do bonus/run.do $name $mode}
}
quit -force
