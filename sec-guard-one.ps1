#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Windows Debloat and Security Enhancement Script
.DESCRIPTION
    Removes bloatware and enhances Windows security settings
.NOTES
    Run as Administrator. Create a restore point before running.
#>

# Set error action
$ErrorActionPreference = "Continue"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Windows Debloat & Security Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Create restore point
Write-Host "[*] Creating system restore point..." -ForegroundColor Yellow
Checkpoint-Computer -Description "Before Debloat & Security Script" -RestorePointType "MODIFY_SETTINGS"

# ============================================
# REMOVE BLOATWARE APPS
# ============================================
Write-Host "`n[*] Removing bloatware apps..." -ForegroundColor Yellow

$bloatware = @(
    "Microsoft.3DBuilder"
    "Microsoft.BingNews"
    "Microsoft.BingWeather"
    "Microsoft.GetHelp"
    "Microsoft.Getstarted"
    "Microsoft.Messaging"
    "Microsoft.Microsoft3DViewer"
    "Microsoft.MicrosoftOfficeHub"
    "Microsoft.MicrosoftSolitaireCollection"
    "Microsoft.MixedReality.Portal"
    "Microsoft.OneConnect"
    "Microsoft.People"
    "Microsoft.Print3D"
    "Microsoft.SkypeApp"
    "Microsoft.Wallet"
    "Microsoft.WindowsAlarms"
    "Microsoft.WindowsFeedbackHub"
    "Microsoft.WindowsMaps"
    "Microsoft.Xbox.TCUI"
    "Microsoft.XboxApp"
    "Microsoft.XboxGameOverlay"
    "Microsoft.XboxGamingOverlay"
    "Microsoft.XboxIdentityProvider"
    "Microsoft.XboxSpeechToTextOverlay"
    "Microsoft.YourPhone"
    "Microsoft.ZuneMusic"
    "Microsoft.ZuneVideo"
    "*Candy*"
    "*Facebook*"
    "*Twitter*"
    "*Disney*"
    "*Spotify*"
)

foreach ($app in $bloatware) {
    Write-Host "  Removing: $app" -ForegroundColor Gray
    Get-AppxPackage -Name $app -AllUsers | Remove-AppxPackage -ErrorAction SilentlyContinue
    Get-AppxProvisionedPackage -Online | Where-Object DisplayName -like $app | Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue
}

# ============================================
# DISABLE TELEMETRY & DATA COLLECTION
# ============================================
Write-Host "`n[*] Disabling telemetry and data collection..." -ForegroundColor Yellow

# Disable telemetry
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Type DWord -Value 0 -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "AllowTelemetry" -Type DWord -Value 0 -Force

# Disable activity history
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "EnableActivityFeed" -Type DWord -Value 0 -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "PublishUserActivities" -Type DWord -Value 0 -Force

# Disable advertising ID
New-Item -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Force | Out-Null
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -Type DWord -Value 0 -Force

# ============================================
# ENHANCE SECURITY SETTINGS
# ============================================
Write-Host "`n[*] Enhancing security settings..." -ForegroundColor Yellow

# Enable Windows Defender real-time protection
Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction SilentlyContinue

# Enable controlled folder access
Set-MpPreference -EnableControlledFolderAccess Enabled -ErrorAction SilentlyContinue

# Enable network protection
Set-MpPreference -EnableNetworkProtection Enabled -ErrorAction SilentlyContinue

# Update Windows Defender signatures
Write-Host "  Updating Windows Defender..." -ForegroundColor Gray
Update-MpSignature -ErrorAction SilentlyContinue

# Enable Windows Firewall for all profiles
Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled True

# Disable SMBv1 (security vulnerability)
Write-Host "  Disabling SMBv1..." -ForegroundColor Gray
Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart -ErrorAction SilentlyContinue

# Enable UAC (User Account Control)
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Type DWord -Value 1 -Force

# Disable remote assistance
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance" -Name "fAllowToGetHelp" -Type DWord -Value 0 -Force

# Require CTRL+ALT+DEL for login (more secure)
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "DisableCAD" -Type DWord -Value 0 -Force

# ============================================
# DISABLE UNNECESSARY SERVICES
# ============================================
Write-Host "`n[*] Disabling unnecessary services..." -ForegroundColor Yellow

$servicesToDisable = @(
    "DiagTrack"                 # Connected User Experiences and Telemetry
    "dmwappushservice"          # WAP Push Message Routing Service
    "RetailDemo"                # Retail Demo Service
    "XblAuthManager"            # Xbox Live Auth Manager
    "XblGameSave"               # Xbox Live Game Save
    "XboxGipSvc"                # Xbox Accessory Management Service
    "XboxNetApiSvc"             # Xbox Live Networking Service
)

foreach ($service in $servicesToDisable) {
    Write-Host "  Disabling: $service" -ForegroundColor Gray
    Stop-Service -Name $service -Force -ErrorAction SilentlyContinue
    Set-Service -Name $service -StartupType Disabled -ErrorAction SilentlyContinue
}

# ============================================
# PRIVACY ENHANCEMENTS
# ============================================
Write-Host "`n[*] Enhancing privacy settings..." -ForegroundColor Yellow

# Disable location tracking
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location" -Name "Value" -Type String -Value "Deny" -Force

# Disable app access to camera
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam" -Name "Value" -Type String -Value "Deny" -Force

# Disable app access to microphone
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone" -Name "Value" -Type String -Value "Deny" -Force

# Disable Cortana
New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "AllowCortana" -Type DWord -Value 0 -Force

# Disable web search in Start Menu
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "DisableWebSearch" -Type DWord -Value 1 -Force

# ============================================
# PERFORMANCE OPTIMIZATIONS
# ============================================
Write-Host "`n[*] Applying performance optimizations..." -ForegroundColor Yellow

# Disable Windows tips
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableSoftLanding" -Type DWord -Value 1 -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableWindowsConsumerFeatures" -Type DWord -Value 1 -Force

# Disable suggestions in Start
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" -Name "SystemPaneSuggestionsEnabled" -Type DWord -Value 0 -Force

# Disable background apps
Get-ChildItem -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications" -Exclude "Microsoft.Windows.Cortana*" | ForEach-Object {
    Set-ItemProperty -Path $_.PsPath -Name "Disabled" -Type DWord -Value 1 -Force -ErrorAction SilentlyContinue
}

# ============================================
# COMPLETION
# ============================================
Write-Host "`n========================================" -ForegroundColor Green
Write-Host "Script completed successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "`nRECOMMENDATIONS:" -ForegroundColor Cyan
Write-Host "1. Restart your computer for all changes to take effect" -ForegroundColor White
Write-Host "2. Run Windows Update to ensure latest security patches" -ForegroundColor White
Write-Host "3. Review camera/microphone settings if you use them" -ForegroundColor White
Write-Host "4. Check that essential apps still work correctly" -ForegroundColor White
Write-Host "`nA system restore point was created at the beginning." -ForegroundColor Yellow
Write-Host "If you experience issues, you can restore to that point." -ForegroundColor Yellow
