# ⚡ PowerPlan Auto-Switcher

Automatically switches your Windows power plan based on your power source — **Ultimate Performance** when plugged in, **Balanced** when on battery. Zero manual intervention after setup.

---

## 🎯 What It Does

| Power Source | Power Plan Activated |
|---|---|
| 🔌 AC (Plugged In) | **Ultimate Performance** |
| 🔋 Battery | **Balanced** |
| 🖥️ Desktop (No Battery) | **Ultimate Performance** |

The switch happens **instantly** whenever you plug in or unplug your charger, and once more at every system startup to ensure correctness.

---

## ✨ Features

- **Fully automatic** — triggers on plug-in, unplug, and boot events via Windows Task Scheduler
- **Zero hardcoded GUIDs** — auto-detects the Ultimate Performance plan, or creates it if missing
- **Runs silently** — hidden PowerShell window, no pop-ups or tray icons
- **Lightweight** — no background services, no polling; event-driven only
- **Detailed logging** — every switch is timestamped in `PowerPlanSwitcher.log`
- **Desktop-safe** — if no battery is detected, locks to Ultimate Performance
- **Supports all charging states** — correctly detects AC power even while actively charging

---

## 📋 Requirements

| Requirement | Details |
|---|---|
| **OS** | Windows 10 / 11 (any edition) |
| **PowerShell** | Version 5.1+ (pre-installed on Windows 10/11) |
| **Privileges** | Administrator (for setup only) |
| **Windows Edition** | Ultimate Performance plan requires Windows 10 Pro/Enterprise/Education or Windows 11 Pro. On Home editions, the script will attempt to duplicate it from the hidden system template. |

---

## 📁 File Structure

```
WindowsPowerShell/
├── PowerPlanSwitcher.ps1          # Core script — detects power source & switches plan
├── Setup-PowerPlanSwitcher.ps1    # One-time setup — registers Task Scheduler tasks
├── PowerPlanSwitcher.log          # Auto-generated log file (created on first run)
└── README.md                      # This file
```

---

## 🚀 Installation

### Step 1 — Place the Files

Put both `.ps1` files in the **same folder**. The recommended location is:

```
C:\Users\<YourUsername>\Documents\WindowsPowerShell\
```

> ⚠️ **Important:** Both scripts must stay in this folder permanently. The Task Scheduler tasks reference this path. If you move the files later, re-run setup.

### Step 2 — Run Setup (Once)

1. **Right-click** on `Setup-PowerPlanSwitcher.ps1`
2. Select **"Run with PowerShell"**
3. If prompted by UAC, click **Yes** (Administrator is required)

Or from an **elevated PowerShell prompt**:

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
.\Setup-PowerPlanSwitcher.ps1
```

### Expected Output

```
==========================================
  PowerPlan Auto-Switcher - Setup
==========================================

Script path : C:\Users\geeky\Documents\WindowsPowerShell\PowerPlanSwitcher.ps1

Registering scheduled tasks...

  Registered:  \PowerPlanSwitcher\PowerPlan_Switch_OnAC
  Registered:  \PowerPlanSwitcher\PowerPlan_Switch_OnBattery
  Registered:  \PowerPlanSwitcher\PowerPlan_Switch_OnBoot

Applying correct plan right now...
[2026-04-09 20:56:00] Found Ultimate Performance plan. GUID: a2b1b447-...
[2026-04-09 20:56:01] Power source: AC (Plugged In). Switching to --> Ultimate Performance.
[2026-04-09 20:56:01] Active plan now: ... (Ultimate Performance)

==========================================
  Setup complete!
==========================================
```

**That's it.** You'll never need to run setup again unless you move the files.

---

## 📖 Usage

After setup, **everything is automatic**. There's nothing to run manually.

### What Triggers a Switch

| Event | Trigger | Task Name |
|---|---|---|
| Charger plugged in | Kernel-Power Event ID `107` | `PowerPlan_Switch_OnAC` |
| Charger unplugged | Kernel-Power Event ID `105` | `PowerPlan_Switch_OnBattery` |
| System boot | Boot + 10 second delay | `PowerPlan_Switch_OnBoot` |

### Manual Run

If you ever want to force a switch (e.g. for testing):

```powershell
powershell -ExecutionPolicy Bypass -File .\PowerPlanSwitcher.ps1
```

### Check the Log

All activity is logged to `PowerPlanSwitcher.log` in the same folder:

```
[2026-04-09 20:56:00] Found Ultimate Performance plan. GUID: a2b1b447-...
[2026-04-09 20:56:01] Power source: AC (Plugged In). Switching to --> Ultimate Performance.
[2026-04-09 20:56:01] Active plan now: Power Scheme GUID: a2b1b447-... (Ultimate Performance)
```

### Verify in Task Scheduler

Open **Task Scheduler** → navigate to `\PowerPlanSwitcher\` folder. You should see three tasks:

| Task | Status |
|---|---|
| `PowerPlan_Switch_OnAC` | Ready |
| `PowerPlan_Switch_OnBattery` | Ready |
| `PowerPlan_Switch_OnBoot` | Ready |

---

## ⚙️ How It Works

### PowerPlanSwitcher.ps1 (Core Logic)

1. **Detects the Ultimate Performance plan** — scans `powercfg /list` for any plan with "Ultimate Performance" in the name
2. **Creates it if missing** — duplicates from the hidden Windows template GUID (`a2b1b447-abf6-47ff-a213-754f5e31ec2b`)
3. **Checks power source** — uses `Win32_Battery` WMI/CIM class to detect AC vs battery
4. **Switches plan** — calls `powercfg /setactive` with the appropriate GUID
5. **Logs everything** — timestamped entries to `PowerPlanSwitcher.log`

### Setup-PowerPlanSwitcher.ps1 (One-Time Setup)

1. **Validates** that `PowerPlanSwitcher.ps1` exists in the same directory
2. **Builds XML task definitions** for the three scheduled tasks
3. **Registers them** in Task Scheduler under `\PowerPlanSwitcher\`
4. **Runs the switcher immediately** to set the correct plan right away

### Power Plans Used

| Plan | GUID | When Active |
|---|---|---|
| **Balanced** | `381b4222-f694-41f0-9685-ff5bb260df2e` | On battery |
| **Ultimate Performance** | Auto-detected | Plugged in / Desktop |

> The Balanced GUID is a Microsoft-standard GUID that is the same on every Windows installation. The Ultimate Performance GUID varies per machine, which is why the script auto-detects it.

---

## 🔧 Configuration

### Changing the Battery Plan

To use a different plan when on battery (e.g. Power Saver), edit `PowerPlanSwitcher.ps1` line 11:

```powershell
# Find your desired plan GUID:
powercfg /list

# Then replace the GUID:
$BALANCED_GUID = "your-desired-plan-guid-here"
```

### Adjusting Boot Delay

The boot trigger waits 10 seconds before running (to let the system stabilize). To change this, edit the `<Delay>` value in `Setup-PowerPlanSwitcher.ps1` line 50:

```xml
<Delay>PT10S</Delay>    <!-- PT10S = 10 seconds, PT30S = 30 seconds -->
```

Then re-run setup.

---

## 🔍 Troubleshooting

### "Ultimate Performance plan not found" Error

This usually means your Windows edition doesn't include the hidden template. Fix:

```powershell
# Manually create the plan
powercfg /duplicatescheme a2b1b447-abf6-47ff-a213-754f5e31ec2b

# Verify it was created
powercfg /list
```

### Script Doesn't Trigger on Plug/Unplug

1. Open **Event Viewer** → **Windows Logs** → **System**
2. Look for events from `Microsoft-Windows-Kernel-Power` with Event IDs `105` and `107`
3. If these events don't appear, your hardware/driver may not emit them. Consider using the boot trigger as a fallback.

### Wrong Plan Active After Switching

Check the log file for errors:

```powershell
Get-Content .\PowerPlanSwitcher.log -Tail 10
```

If you see `ERROR: powercfg /setactive failed`, the GUID may be invalid. Delete and recreate the Ultimate Performance plan:

```powershell
# List all plans
powercfg /list

# Delete the problematic plan (use its GUID)
powercfg /delete <guid>

# Re-run the switcher — it will recreate it
.\PowerPlanSwitcher.ps1
```

### Execution Policy Error

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

---

## 🗑️ Uninstallation

### Remove Scheduled Tasks

Run in an **elevated PowerShell**:

```powershell
Get-ScheduledTask -TaskPath '\PowerPlanSwitcher\' | Unregister-ScheduledTask -Confirm:$false
```

### Delete the Files

Remove the following from your `WindowsPowerShell` folder:
- `PowerPlanSwitcher.ps1`
- `Setup-PowerPlanSwitcher.ps1`
- `PowerPlanSwitcher.log`

### (Optional) Remove Ultimate Performance Plan

```powershell
# Find the GUID
powercfg /list

# Delete it
powercfg /delete <ultimate-performance-guid>
```

---

## 📝 License

This project is provided as-is for personal use. Free to modify and distribute.
