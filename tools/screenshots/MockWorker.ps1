# Part of tools\screenshots\New-Screenshots.ps1. Stands in for the repairs in the screenshot copy: prints each
# step's name and some typical output, changes nothing, and waits in the Windows image repair for the picture.
$script:Clock = (Get-Date).AddMinutes(-24.6)
function T([string]$M, [double]$Advance = 0) { $script:Clock = $script:Clock.AddSeconds($Advance); Write-Host "$($script:Clock.ToString('[MM/dd/yyyy|HH:mm:ss]')) $M" }
function EndStep([string]$D) { Write-Host "  [detail] Step `"$($D.TrimEnd('.'))`" took 00:00:41; last exit code 0; 0 error(s) recorded."; Write-Host '' }
foreach ($D in @(Get-Content (Join-Path $env:FIXUP_SHOT_WORK 'steps.txt'))) {
    T $D 7
    Start-Sleep -Milliseconds 60
    switch -Regex ($D) {
        'pending restart' { T 'No restart is pending.' 1 }
        'inventory' { Write-Host '#################### SYSTEM INVENTORY (before any changes) ####################'; Write-Host '#################### END OF SYSTEM INVENTORY ####################' }
        'restore point' { T 'Created restore point "Before Windows Fix-Up".' 31 }
        'WMI' { Write-Host 'WMI repository is consistent'; T 'WMI repository appears to be healthy.' 4 }
        'connect to Microsoft' { T 'Successfully connected to Microsoft.com.' 1 }
        'clock' { T 'The clock is correct (0.2 seconds off).' 2 }
        'drive health' { T 'OK: Samsung PM9A1 NVMe 512GB (SSD): healthy, 4% worn.' 2 }
        'system files with SFC' {
            Write-Host ''; Write-Host 'Beginning system scan.  This process will take some time.'; Write-Host ''
            Write-Host 'Beginning verification phase of system scan.'
            foreach ($P in 5, 40, 80, 100) { Write-Host "Verification $P% complete." }
            Write-Host ''; Write-Host 'Windows Resource Protection found corrupt files and successfully repaired them.'
            $script:Clock = $script:Clock.AddMinutes(9)
        }
        'DISM' {
            Write-Host ''; Write-Host 'Deployment Image Servicing and Management tool'; Write-Host 'Version: 10.0.26100.5074'; Write-Host ''; Write-Host 'Image Version: 10.0.26100.7462'; Write-Host ''
            if ($D -match 'RestoreHealth') {
                foreach ($P in 0, 10.0, 25.5, 47.2, 62.3, 64.0) { Write-Host ("[$(('=' * [int]($P / 2)).PadRight(50)){0,5:N1}%]" -f $P); Start-Sleep -Milliseconds 300 }
                Start-Sleep -Seconds 600
            }
            Write-Host ("[$(('=' * 50))100.0%]")
            Write-Host 'The operation completed successfully.'
            $script:Clock = $script:Clock.AddMinutes(2)
        }
    }
    EndStep $D
}
