# GPU, CPU and memory per running game process, averaged over ~3 seconds.
$ps=Get-Process Exodus-Win64-Shipping -ErrorAction SilentlyContinue; $c0=@{}; foreach($p in $ps){ $c0[$p.Id]=$p.TotalProcessorTime.TotalSeconds }
$g=(Get-Counter '\GPU Engine(*engtype_3D)\Utilization Percentage' -SampleInterval 1 -MaxSamples 3 -ErrorAction SilentlyContinue).CounterSamples
foreach($p in $ps){ $p.Refresh(); $s=($g | Where-Object { $_.InstanceName -like "pid_$($p.Id)_*" } | Measure-Object CookedValue -Sum).Sum/3
 [pscustomobject]@{Pid=$p.Id; GPU_pct=[math]::Round($s,1); CPU_cores=[math]::Round(($p.TotalProcessorTime.TotalSeconds-$c0[$p.Id])/3,2); RAM_GB=[math]::Round($p.WorkingSet64/1GB,2)} } 
