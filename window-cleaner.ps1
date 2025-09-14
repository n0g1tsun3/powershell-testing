# Windows Bloatware Removal Script
# Run this script as Administrator in PowerShell
# Created for fresh Windows installations

Write-Host "Windows Bloatware Removal Script" -ForegroundColor Green
Write-Host "=================================" -ForegroundColor Green
Write-Host ""

# Check if running as administrator
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "This script must be run as Administrator!" -ForegroundColor Red
    Write-Host "Please right-click PowerShell and select 'Run as Administrator'" -ForegroundColor Yellow
    pause
    exit
}

# List of bloatware apps to remove
$AppsToRemove = @(
    "Microsoft.3DBuilder",
    "Microsoft.BingWeather",
    "Microsoft.GetHelp",
    "Microsoft.Getstarted",
    "Microsoft.Messaging",
    "Microsoft.Microsoft3DViewer",
    "Microsoft.MicrosoftOfficeHub",
    "Microsoft.MicrosoftSolitaireCollection",
    "Microsoft.MicrosoftStickyNotes",
    "Microsoft.MixedReality.Portal",
    "Microsoft.MSPaint",
    "Microsoft.Office.OneNote",
    "Microsoft.OneConnect",
    "Microsoft.People",
    "Microsoft.Print3D",
    "Microsoft.SkypeApp",
    "Microsoft.Wallet",
    "Microsoft.Windows.Photos",
    "Microsoft.WindowsAlarms",
    "Microsoft.WindowsCamera",
    "Microsoft.windowscommunicationsapps", # Mail and Calendar
    "Microsoft.WindowsFeedbackHub",
    "Microsoft.WindowsMaps",
    "Microsoft.WindowsSoundRecorder",
    "Microsoft.Xbox.TCUI",
    "Microsoft.XboxApp",
    "Microsoft.XboxGameOverlay",
    "Microsoft.XboxGamingOverlay",
    "Microsoft.XboxIdentityProvider",
    "Microsoft.XboxSpeechToTextOverlay",
    "Microsoft.YourPhone",
    "Microsoft.ZuneMusic",
    "Microsoft.ZuneVideo",
    
    # Third-party bloatware (varies by manufacturer)
    "*EclipseManager*",
    "*ActiproSoftwareLLC*",
    "*AdobeSystemsIncorporated.AdobePhotoshopExpress*",
    "*Duolingo-LearnLanguagesforFree*",
    "*PandoraMediaInc*",
    "*CandyCrush*",
    "*BubbleWitch3Saga*",
    "*Wunderlist*",
    "*Flipboard*",
    "*Twitter*",
    "*Facebook*",
    "*Spotify*",
    "*Minecraft*",
    "*Royal Revolt*",
    "*Sway*",
    "*Speed Test*",
    "*Dolby*"
)

Write-Host "Starting bloatware removal process..." -ForegroundColor Yellow
Write-Host ""

$RemovedCount = 0
$SkippedCount = 0

foreach ($App in $AppsToRemove) {
    Write-Host "Checking for: $App" -ForegroundColor Cyan
    
    # Get all packages matching the pattern
    $Packages = Get-AppxPackage -Name $App -AllUsers -ErrorAction SilentlyContinue
    
    if ($Packages) {
        foreach ($Package in $Packages) {
            try {
                Write-Host "  Removing: $($Package.Name)" -ForegroundColor Red
                Remove-AppxPackage -Package $Package.PackageFullName -ErrorAction Stop
                
                # Also remove provisioned packages to prevent reinstall for new users
                $ProvisionedPackage = Get-AppxProvisionedPackage -Online | Where-Object {$_.DisplayName -like $App}
                if ($ProvisionedPackage) {
                    Remove-AppxProvisionedPackage -Online -PackageName $ProvisionedPackage.PackageName -ErrorAction SilentlyContinue
                }
                
                $RemovedCount++
                Write-Host "  Successfully removed!" -ForegroundColor Green
            }
            catch {
                Write-Host "  Failed to remove: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
    }
    else {
        Write-Host "  Not found (already removed or not installed)" -ForegroundColor Gray
        $SkippedCount++
    }
    Write-Host ""
}

# Additional cleanup: Remove OneDrive (optional - uncomment if desired)
Write-Host "Optional: Remove OneDrive? (y/N)" -ForegroundColor Yellow
$RemoveOneDrive = Read-Host

if ($RemoveOneDrive -eq 'y' -or $RemoveOneDrive -eq 'Y') {
    Write-Host "Removing OneDrive..." -ForegroundColor Yellow
    
    # Stop OneDrive process
    taskkill /f /im OneDrive.exe 2>$null
    
    # Uninstall OneDrive
    if (Test-Path "$env:systemroot\System32\OneDriveSetup.exe") {
        Start-Process "$env:systemroot\System32\OneDriveSetup.exe" -ArgumentList "/uninstall" -Wait
    }
    if (Test-Path "$env:systemroot\SysWOW64\OneDriveSetup.exe") {
        Start-Process "$env:systemroot\SysWOW64\OneDriveSetup.exe" -ArgumentList "/uninstall" -Wait
    }
    
    # Remove OneDrive folders
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue "$env:localappdata\Microsoft\OneDrive"
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue "$env:programdata\Microsoft OneDrive"
    
    Write-Host "OneDrive removal attempted" -ForegroundColor Green
}

# Disable Windows Consumer Features (prevents automatic app installation)
Write-Host "Disabling Windows Consumer Features..." -ForegroundColor Yellow
$RegPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent"
if (!(Test-Path $RegPath)) {
    New-Item -Path $RegPath -Force | Out-Null
}
Set-ItemProperty -Path $RegPath -Name "DisableWindowsConsumerFeatures" -Value 1

# Disable app suggestions in Start Menu
Write-Host "Disabling app suggestions in Start Menu..." -ForegroundColor Yellow
$RegPath = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
Set-ItemProperty -Path $RegPath -Name "ContentDeliveryAllowed" -Value 0 -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "OemPreInstalledAppsEnabled" -Value 0 -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "PreInstalledAppsEnabled" -Value 0 -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "SilentInstalledAppsEnabled" -Value 0 -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "SubscribedContent-338388Enabled" -Value 0 -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "SubscribedContent-338389Enabled" -Value 0 -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "SubscribedContent-314559Enabled" -Value 0 -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "SubscribedContent-338387Enabled" -Value 0 -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "SubscribedContent-338393Enabled" -Value 0 -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "=================================" -ForegroundColor Green
Write-Host "Bloatware removal completed!" -ForegroundColor Green
Write-Host "Apps removed: $RemovedCount" -ForegroundColor Green
Write-Host "Apps not found/skipped: $SkippedCount" -ForegroundColor Yellow
Write-Host ""
Write-Host "Additional settings configured:" -ForegroundColor Cyan
Write-Host "- Disabled Windows Consumer Features" -ForegroundColor Cyan
Write-Host "- Disabled Start Menu app suggestions" -ForegroundColor Cyan
Write-Host ""
Write-Host "It's recommended to restart your computer now." -ForegroundColor Yellow
Write-Host "Press any key to continue..."

pause
