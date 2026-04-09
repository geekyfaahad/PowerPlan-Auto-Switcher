# ==============================================================================
#  Setup-PowerPlanSwitcher.ps1
#  Run ONCE as Administrator. Registers 3 Task Scheduler tasks that call
#  PowerPlanSwitcher.ps1 automatically on plug/unplug/boot.
# ==============================================================================

#Requires -RunAsAdministrator

$ScriptPath = Join-Path $PSScriptRoot "PowerPlanSwitcher.ps1"

if (-not (Test-Path $ScriptPath)) {
    Write-Error "PowerPlanSwitcher.ps1 not found at: $ScriptPath`nBoth files must be in the same folder."
    exit 1
}

function ConvertTo-EscapedXml([string]$s) {
    return $s -replace '&','&amp;' -replace '<','&lt;' -replace '>','&gt;' -replace '"','&quot;' -replace "'",'&apos;'
}

$psExe      = "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe"
$taskArgs   = ConvertTo-EscapedXml ('-NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $ScriptPath + '"')

function Build-EventXml([string]$desc, [int]$eventId) {
    $safeDesc = ConvertTo-EscapedXml $desc
    $x  = '<?xml version="1.0" encoding="UTF-16"?>'
    $x += '<Task version="1.4" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">'
    $x += '<RegistrationInfo><Description>' + $safeDesc + '</Description></RegistrationInfo>'
    $x += '<Triggers><EventTrigger><Enabled>true</Enabled><Subscription>'
    $x += '&lt;QueryList&gt;&lt;Query Id="0" Path="System"&gt;'
    $x += '&lt;Select Path="System"&gt;*[System[Provider[@Name=''Microsoft-Windows-Kernel-Power''] and EventID=' + $eventId + ']]&lt;/Select&gt;'
    $x += '&lt;/Query&gt;&lt;/QueryList&gt;'
    $x += '</Subscription></EventTrigger></Triggers>'
    $x += '<Principals><Principal id="Author"><UserId>S-1-5-18</UserId><RunLevel>HighestAvailable</RunLevel></Principal></Principals>'
    $x += '<Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>'
    $x += '<DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>'
    $x += '<StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>'
    $x += '<ExecutionTimeLimit>PT1M</ExecutionTimeLimit>'
    $x += '<StartWhenAvailable>true</StartWhenAvailable><Enabled>true</Enabled></Settings>'
    $x += '<Actions Context="Author"><Exec>'
    $x += '<Command>' + $psExe + '</Command>'
    $x += '<Arguments>' + $taskArgs + '</Arguments>'
    $x += '</Exec></Actions></Task>'
    return $x
}

function Build-BootXml {
    $x  = '<?xml version="1.0" encoding="UTF-16"?>'
    $x += '<Task version="1.4" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">'
    $x += '<RegistrationInfo><Description>Sets correct power plan at every system startup.</Description></RegistrationInfo>'
    $x += '<Triggers><BootTrigger><Enabled>true</Enabled><Delay>PT10S</Delay></BootTrigger></Triggers>'
    $x += '<Principals><Principal id="Author"><UserId>S-1-5-18</UserId><RunLevel>HighestAvailable</RunLevel></Principal></Principals>'
    $x += '<Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>'
    $x += '<DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>'
    $x += '<StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>'
    $x += '<ExecutionTimeLimit>PT1M</ExecutionTimeLimit>'
    $x += '<StartWhenAvailable>true</StartWhenAvailable><Enabled>true</Enabled></Settings>'
    $x += '<Actions Context="Author"><Exec>'
    $x += '<Command>' + $psExe + '</Command>'
    $x += '<Arguments>' + $taskArgs + '</Arguments>'
    $x += '</Exec></Actions></Task>'
    return $x
}

function Register-XmlTask([string]$taskName, [string]$taskPath, [string]$xmlContent) {
    $existing = Get-ScheduledTask -TaskName $taskName -TaskPath $taskPath -ErrorAction SilentlyContinue
    if ($existing) {
        Unregister-ScheduledTask -TaskName $taskName -TaskPath $taskPath -Confirm:$false
        Write-Host "  Removed old: $taskPath$taskName"
    }
    Register-ScheduledTask -TaskName $taskName -TaskPath $taskPath -Xml $xmlContent -Force | Out-Null
    Write-Host "  Registered:  $taskPath$taskName"
}

Write-Host ""
Write-Host "=========================================="
Write-Host "  PowerPlan Auto-Switcher - Setup"
Write-Host "=========================================="
Write-Host ""
Write-Host "Script path : $ScriptPath"
Write-Host ""
Write-Host "Registering scheduled tasks..."
Write-Host ""

Register-XmlTask -taskName "PowerPlan_Switch_OnAC"      -taskPath "\PowerPlanSwitcher\" -xmlContent (Build-EventXml "Switch to Ultimate Performance when plugged in." 107)
Register-XmlTask -taskName "PowerPlan_Switch_OnBattery" -taskPath "\PowerPlanSwitcher\" -xmlContent (Build-EventXml "Switch to Balanced when on battery." 105)
Register-XmlTask -taskName "PowerPlan_Switch_OnBoot"    -taskPath "\PowerPlanSwitcher\" -xmlContent (Build-BootXml)

Write-Host ""
Write-Host "Applying correct plan right now..."
& $psExe -NonInteractive -ExecutionPolicy Bypass -File $ScriptPath

Write-Host ""
Write-Host "=========================================="
Write-Host "  Setup complete!"
Write-Host ""
Write-Host "  Tasks under \PowerPlanSwitcher\ in Task Scheduler:"
Write-Host "  - PowerPlan_Switch_OnAC        plug-in  -> Ultimate Performance"
Write-Host "  - PowerPlan_Switch_OnBattery   unplug   -> Balanced"
Write-Host "  - PowerPlan_Switch_OnBoot      boot+10s -> whichever is correct"
Write-Host ""
Write-Host ("  Log: " + (Join-Path $PSScriptRoot "PowerPlanSwitcher.log"))
Write-Host "=========================================="
Write-Host ""
Write-Host "To uninstall:"
Write-Host "  Get-ScheduledTask -TaskPath '\PowerPlanSwitcher\' | Unregister-ScheduledTask -Confirm:`$false"
Write-Host ""