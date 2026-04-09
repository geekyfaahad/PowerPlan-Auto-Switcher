# ==============================================================================
#  PowerPlanSwitcher.ps1
#  Automatically switches between Ultimate Performance (plugged in)
#  and Balanced (on battery) power plans.
#
#  GUIDs are detected automatically - no hardcoding needed.
# ==============================================================================

#Requires -Version 5.1

$BALANCED_GUID          = "381b4222-f694-41f0-9685-ff5bb260df2e"
$ULTIMATE_TEMPLATE_GUID = "a2b1b447-abf6-47ff-a213-754f5e31ec2b"

$LogFile = Join-Path $PSScriptRoot "PowerPlanSwitcher.log"

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $entry = "[$timestamp] $Message"
    Add-Content -Path $LogFile -Value $entry -ErrorAction SilentlyContinue
    Write-Host $entry
}

# -- Auto-detect Ultimate Performance GUID -----------------------------------------
# Searches all plans for any name containing "Ultimate Performance".
# If none found, duplicates the hidden template and searches again.
function Get-UltimatePerfGUID {
    $list  = powercfg /list
    $match = $list | Where-Object { $_ -match "Ultimate Performance" }

    if ($match) {
        # Take first match only to avoid array -match returning the wrong GUID
        $first = @($match)[0]
        if ($first -match "([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})") {
            $guid = $matches[1]
            Write-Log "Found Ultimate Performance plan. GUID: $guid"
            return $guid
        }
    }

    # Not found - duplicate from the hidden Windows template
    Write-Log "Ultimate Performance plan not found. Duplicating from template..."
    $dupResult = powercfg /duplicatescheme $ULTIMATE_TEMPLATE_GUID 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Log "ERROR: Failed to duplicate scheme: $dupResult"
        return $null
    }

    # Search again after duplication
    $list2  = powercfg /list
    $match2 = $list2 | Where-Object { $_ -match "Ultimate Performance" }

    if ($match2 -match "([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})") {
        $guid = $matches[1]
        Write-Log "Ultimate Performance plan created. GUID: $guid"
        return $guid
    }

    Write-Log "ERROR: Could not find or create Ultimate Performance plan."
    return $null
}

# -- Core switcher -----------------------------------------------------------------
function Switch-PowerPlan {
    $ultimateGUID = Get-UltimatePerfGUID

    if ($null -eq $ultimateGUID) {
        Write-Log "Aborting - Ultimate Performance GUID could not be resolved."
        return
    }

    $battery = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue

    if ($null -eq $battery) {
        Write-Log "No battery detected (desktop). Activating Ultimate Performance."
        $setResult = powercfg /setactive $ultimateGUID 2>&1
        if ($LASTEXITCODE -ne 0) { Write-Log "ERROR: powercfg /setactive failed: $setResult" ; return }
    } elseif ($battery.BatteryStatus -in @(2, 6, 7, 8, 9)) {
        Write-Log "Power source: AC (Plugged In). Switching to --> Ultimate Performance."
        $setResult = powercfg /setactive $ultimateGUID 2>&1
        if ($LASTEXITCODE -ne 0) { Write-Log "ERROR: powercfg /setactive failed: $setResult" ; return }
    } else {
        Write-Log "Power source: Battery. Switching to --> Balanced."
        $setResult = powercfg /setactive $BALANCED_GUID 2>&1
        if ($LASTEXITCODE -ne 0) { Write-Log "ERROR: powercfg /setactive failed: $setResult" ; return }
    }

    $active = powercfg /getactivescheme
    Write-Log "Active plan now: $active"
}

# -- Main --------------------------------------------------------------------------
Switch-PowerPlan