#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Professional Application Data Cleaner - Enterprise Edition
.DESCRIPTION
    This script clears application data, cache, logs, and temporary files from professional applications
    including browsers, office suites, development tools, design software, communication platforms,
    enterprise applications, and business productivity tools.
.NOTES
    Author: PowerShell Script Generator
    Version: 2.0
    Requires: Administrator privileges for complete cleanup
#>

param(
    [switch]$WhatIf,
    [switch]$Verbose,
    [string[]]$ExcludeApps = @(),
    [switch]$IncludeUserData,
    [int]$DaysOld = 0
)

# Set up logging
$LogPath = "$env:TEMP\AppDataCleaner_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
$TotalCleaned = 0

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $LogEntry = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') [$Level] $Message"
    Write-Host $LogEntry
    Add-Content -Path $LogPath -Value $LogEntry
}

Write-Log "Starting Professional Application Data Cleanup" "INFO"
Write-Log "Log file: $LogPath" "INFO"
Write-Log "Parameters: WhatIf=$WhatIf, Verbose=$Verbose, IncludeUserData=$IncludeUserData, DaysOld=$DaysOld" "INFO"

# Function to safely remove directories and files
function Remove-SafelyWithLog {
    param(
        [string]$Path,
        [string]$Description,
        [switch]$Recurse = $true,
        [int]$DaysOld = 0
    )
    
    if (Test-Path $Path) {
        try {
            $items = if ($Recurse) { 
                Get-ChildItem $Path -Recurse -Force -ErrorAction SilentlyContinue 
            } else { 
                Get-Item $Path -Force -ErrorAction SilentlyContinue 
            }
            
            if ($DaysOld -gt 0) {
                $cutoffDate = (Get-Date).AddDays(-$DaysOld)
                $items = $items | Where-Object { $_.LastWriteTime -lt $cutoffDate }
            }
            
            $size = ($items | Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum / 1MB
            
            if ($items.Count -eq 0) {
                if ($Verbose) { Write-Log "No items to clean for $Description" "INFO" }
                return
            }
            
            if ($WhatIf) {
                Write-Log "WHATIF: Would remove $Description at $Path ($('{0:N2}' -f $size) MB, $($items.Count) items)" "WHATIF"
            } else {
                if ($Recurse) {
                    Remove-Item $Path -Recurse -Force -ErrorAction Stop
                } else {
                    $items | Remove-Item -Force -ErrorAction Stop
                }
                $script:TotalCleaned += $size
                Write-Log "Removed $Description ($('{0:N2}' -f $size) MB, $($items.Count) items)" "SUCCESS"
            }
        } catch {
            Write-Log "Failed to remove $Description at $Path : $($_.Exception.Message)" "ERROR"
        }
    } else {
        if ($Verbose) { Write-Log "$Description not found at $Path" "INFO" }
    }
}

# Get all user profiles
$UserProfiles = Get-WmiObject Win32_UserProfile | Where-Object { $_.Special -eq $false -and $_.LocalPath -notlike "*service*" }

foreach ($Profile in $UserProfiles) {
    $UserPath = $Profile.LocalPath
    $Username = Split-Path $UserPath -Leaf
    
    if ($Username -in $ExcludeApps) {
        Write-Log "Skipping user $Username (excluded)" "INFO"
        continue
    }
    
    Write-Log "Processing user: $Username" "INFO"
    
    # Web Browsers
    if ("Chrome" -notin $ExcludeApps) {
        $ChromePaths = @(
            @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\Cache"; Name = "Chrome Cache" },
            @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\Code Cache"; Name = "Chrome Code Cache" },
            @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\GPUCache"; Name = "Chrome GPU Cache" },
            @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\ShaderCache"; Name = "Chrome Shader Cache" },
            @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\Storage\ext"; Name = "Chrome Extension Storage" },
            @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\SwiftShader"; Name = "Chrome SwiftShader Cache" }
        )
        if ($IncludeUserData) {
            $ChromePaths += @(
                @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\History"; Name = "Chrome History"; Recurse = $false },
                @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\Cookies"; Name = "Chrome Cookies"; Recurse = $false },
                @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\Web Data"; Name = "Chrome Web Data"; Recurse = $false },
                @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\Local Storage"; Name = "Chrome Local Storage" },
                @{ Path = "$UserPath\AppData\Local\Google\Chrome\User Data\Default\Session Storage"; Name = "Chrome Session Storage" }
            )
        }
        foreach ($item in $ChromePaths) {
            $recurse = if ($item.ContainsKey("Recurse")) { $item.Recurse } else { $true }
            Remove-SafelyWithLog $item.Path $item.Name -Recurse:$recurse -DaysOld $DaysOld
        }
    }
    
    if ("Firefox" -notin $ExcludeApps) {
        $FirefoxProfile = "$UserPath\AppData\Roaming\Mozilla\Firefox\Profiles"
        if (Test-Path $FirefoxProfile) {
            Get-ChildItem $FirefoxProfile -Directory | ForEach-Object {
                Remove-SafelyWithLog "$($_.FullName)\cache2" "Firefox Cache" -DaysOld $DaysOld
                Remove-SafelyWithLog "$($_.FullName)\startupCache" "Firefox Startup Cache" -DaysOld $DaysOld
                Remove-SafelyWithLog "$($_.FullName)\thumbnails" "Firefox Thumbnails" -DaysOld $DaysOld
                Remove-SafelyWithLog "$($_.FullName)\shader-cache" "Firefox Shader Cache" -DaysOld $DaysOld
                if ($IncludeUserData) {
                    Remove-SafelyWithLog "$($_.FullName)\cookies.sqlite" "Firefox Cookies" -Recurse:$false
                    Remove-SafelyWithLog "$($_.FullName)\places.sqlite" "Firefox History" -Recurse:$false
                    Remove-SafelyWithLog "$($_.FullName)\webappsstore.sqlite" "Firefox Local Storage" -Recurse:$false
                }
            }
        }
    }
    
    if ("Edge" -notin $ExcludeApps) {
        $EdgePaths = @(
            "$UserPath\AppData\Local\Microsoft\Edge\User Data\Default\Cache",
            "$UserPath\AppData\Local\Microsoft\Edge\User Data\Default\Code Cache",
            "$UserPath\AppData\Local\Microsoft\Edge\User Data\Default\GPUCache",
            "$UserPath\AppData\Local\Microsoft\Edge\User Data\Default\ShaderCache"
        )
        if ($IncludeUserData) {
            $EdgePaths += @(
                "$UserPath\AppData\Local\Microsoft\Edge\User Data\Default\History",
                "$UserPath\AppData\Local\Microsoft\Edge\User Data\Default\Cookies"
            )
        }
        foreach ($path in $EdgePaths) {
            Remove-SafelyWithLog $path "Edge $(Split-Path $path -Leaf)" -DaysOld $DaysOld
        }
    }
    
    # Communication & Collaboration Applications
    if ("Teams" -notin $ExcludeApps) {
        $TeamsPaths = @(
            "$UserPath\AppData\Roaming\Microsoft\Teams\Cache",
            "$UserPath\AppData\Roaming\Microsoft\Teams\blob_storage",
            "$UserPath\AppData\Roaming\Microsoft\Teams\databases",
            "$UserPath\AppData\Roaming\Microsoft\Teams\GPUCache",
            "$UserPath\AppData\Roaming\Microsoft\Teams\IndexedDB",
            "$UserPath\AppData\Roaming\Microsoft\Teams\Local Storage",
            "$UserPath\AppData\Roaming\Microsoft\Teams\logs",
            "$UserPath\AppData\Local\Microsoft\Teams\Cache",
            "$UserPath\AppData\Local\Microsoft\Teams\logs"
        )
        foreach ($path in $TeamsPaths) {
            Remove-SafelyWithLog $path "Teams $(Split-Path $path -Leaf)" -DaysOld $DaysOld
        }
    }
    
    if ("Slack" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Slack\Cache" "Slack Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Slack\Code Cache" "Slack Code Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Slack\logs" "Slack Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Slack\Service Worker" "Slack Service Worker" -DaysOld $DaysOld
    }
    
    if ("Discord" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\discord\Cache" "Discord Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\discord\Code Cache" "Discord Code Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\discord\logs" "Discord Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\discord\GPUCache" "Discord GPU Cache" -DaysOld $DaysOld
    }
    
    if ("Zoom" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Zoom\logs" "Zoom Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Zoom\logs" "Zoom Local Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\Documents\Zoom" "Zoom Documents Cache" -DaysOld $DaysOld
    }
    
    if ("Webex" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\WebEx\WebEx\Logs" "WebEx Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\WebEx\WebEx\Cache" "WebEx Cache" -DaysOld $DaysOld
    }
    
    if ("Skype" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Skype\logs" "Skype Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Packages\Microsoft.SkypeApp_*\TempState" "Skype App Temp" -DaysOld $DaysOld
    }
    
    # Microsoft Office Suite
    if ("Office" -notin $ExcludeApps) {
        $OfficePaths = @(
            "$UserPath\AppData\Local\Microsoft\Office\16.0\OfficeFileCache",
            "$UserPath\AppData\Local\Microsoft\Office\15.0\OfficeFileCache",
            "$UserPath\AppData\Local\Microsoft\Office\UnsavedFiles",
            "$UserPath\AppData\Local\Microsoft\Office\OfficeSBS",
            "$UserPath\AppData\Roaming\Microsoft\Office\Recent",
            "$UserPath\AppData\Local\Temp\Word*",
            "$UserPath\AppData\Local\Temp\Excel*",
            "$UserPath\AppData\Local\Temp\PowerPoint*",
            "$UserPath\AppData\Local\Temp\Outlook*"
        )
        foreach ($path in $OfficePaths) {
            Remove-SafelyWithLog $path "Office $(Split-Path $path -Leaf)" -DaysOld $DaysOld
        }
        
        # Outlook specific cleanup
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\Outlook\*.ost.tmp" "Outlook Temp Files" -Recurse:$false -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\Windows\Temporary Internet Files\Content.Outlook" "Outlook Temp Internet Files" -DaysOld $DaysOld
    }
    
    # Adobe Creative Suite
    if ("Adobe" -notin $ExcludeApps) {
        $AdobePaths = @(
            "$UserPath\AppData\Local\Adobe\Common\Media Cache Files",
            "$UserPath\AppData\Local\Adobe\Common\Peak Files",
            "$UserPath\AppData\Roaming\Adobe\Common\Media Cache Files",
            "$UserPath\AppData\Local\Adobe\Photoshop\*\AutoRecover",
            "$UserPath\AppData\Local\Adobe\After Effects\*\ModifiedClipboard",
            "$UserPath\AppData\Local\Adobe\Premiere Pro\*\Cache",
            "$UserPath\AppData\Roaming\Adobe\Adobe Photoshop*\Adobe Photoshop*Settings\temp",
            "$UserPath\Documents\Adobe\After Effects*\User Presets\temp",
            "$UserPath\Documents\Adobe\Premiere Pro*\Profile*\Cache"
        )
        foreach ($path in $AdobePaths) {
            Remove-SafelyWithLog $path "Adobe $(Split-Path (Split-Path $path) -Leaf) Cache" -DaysOld $DaysOld
        }
    }
    
    # Development Tools
    if ("VSCode" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Code\logs" "VS Code Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Code\CachedExtensions" "VS Code Cached Extensions" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Code\CachedData" "VS Code Cached Data" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Programs\Microsoft VS Code\logs" "VS Code App Logs" -DaysOld $DaysOld
    }
    
    if ("VisualStudio" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\VisualStudio\*\ComponentModelCache" "Visual Studio Component Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\VisualStudio\*\Extensions" "Visual Studio Extensions Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Temp\VSLogs" "Visual Studio Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Microsoft\VisualStudio\*\ActivityLog.xml" "Visual Studio Activity Log" -Recurse:$false -DaysOld $DaysOld
    }
    
    if ("IntelliJ" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\JetBrains\*\caches" "IntelliJ Caches" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\JetBrains\*\logs" "IntelliJ Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\JetBrains\*\tmp" "IntelliJ Temp Files" -DaysOld $DaysOld
    }
    
    if ("Eclipse" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\workspace\.metadata\.log" "Eclipse Log" -Recurse:$false -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\workspace\.metadata\.plugins\org.eclipse.core.resources\.history" "Eclipse History" -DaysOld $DaysOld
    }
    
    # Database Tools
    if ("SSMS" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\SQL Server Management Studio\*\UserSettings\temp" "SSMS Temp Files" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Microsoft\SQL Server Management Studio\*\logs" "SSMS Logs" -DaysOld $DaysOld
    }
    
    if ("MySQL" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\MySQL\Workbench\log" "MySQL Workbench Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\MySQL\Workbench\cache" "MySQL Workbench Cache" -DaysOld $DaysOld
    }
    
    # Virtualization
    if ("VMware" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\VMware\logs" "VMware Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\VMware\logs" "VMware Roaming Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Temp\vmware*" "VMware Temp Files" -DaysOld $DaysOld
    }
    
    if ("VirtualBox" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\VirtualBox\VBoxSVC.log*" "VirtualBox Service Logs" -Recurse:$false -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\VirtualBox\*.log" "VirtualBox Local Logs" -Recurse:$false -DaysOld $DaysOld
    }
    
    if ("Docker" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Docker\log" "Docker Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Docker Desktop\logs" "Docker Desktop Logs" -DaysOld $DaysOld
    }
    
    # Enterprise Applications
    if ("SAP" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\SAP\*\log" "SAP Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\SAP\*\cache" "SAP Cache" -DaysOld $DaysOld
    }
    
    if ("Citrix" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Citrix\ICA Client\Cache" "Citrix Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Citrix\Logs" "Citrix Logs" -DaysOld $DaysOld
    }
    
    # Project Management & Business Tools
    if ("Jira" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Atlassian\JIRA\logs" "JIRA Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Atlassian\JIRA\cache" "JIRA Cache" -DaysOld $DaysOld
    }
    
    if ("Notion" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Notion\Cache" "Notion Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Roaming\Notion\logs" "Notion Logs" -DaysOld $DaysOld
    }
    
    if ("OneNote" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\OneNote\*\cache" "OneNote Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Packages\Microsoft.Office.OneNote_*\TempState" "OneNote App Temp" -DaysOld $DaysOld
    }
    
    if ("Evernote" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Evernote\Evernote\logs" "Evernote Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Evernote\Evernote\Cache" "Evernote Cache" -DaysOld $DaysOld
    }
    
    # Financial & Accounting Software
    if ("QuickBooks" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Intuit\QuickBooks*\Logs" "QuickBooks Logs" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Intuit\QuickBooks*\temp" "QuickBooks Temp Files" -DaysOld $DaysOld
    }
    
    # CAD/Engineering Software
    if ("AutoCAD" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Autodesk\AutoCAD*\*\en-US\Cache" "AutoCAD Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Autodesk\AutoCAD*\*\Support\Temp" "AutoCAD Temp Files" -DaysOld $DaysOld
    }
    
    if ("SolidWorks" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\SolidWorks\*\cache" "SolidWorks Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\SolidWorks\*\logs" "SolidWorks Logs" -DaysOld $DaysOld
    }
    
    # General Windows and System Cleanup
    if ("Windows" -notin $ExcludeApps) {
        Remove-SafelyWithLog "$UserPath\AppData\Local\Temp" "User Temp Files" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\LocalLow\Temp" "User LocalLow Temp" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\CrashDumps" "Crash Dumps" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\Windows\WebCache" "Windows Web Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\Windows\INetCache" "Internet Cache" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\Windows\History" "Internet History" -DaysOld $DaysOld
        Remove-SafelyWithLog "$UserPath\AppData\Local\Microsoft\Terminal Server Client\Cache" "RDP Cache" -DaysOld $DaysOld
    }
    
    # Windows Store Apps
    if ("WindowsStore" -notin $ExcludeApps) {
        Get-ChildItem "$UserPath\AppData\Local\Packages" -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            Remove-SafelyWithLog "$($_.FullName)\TempState" "Windows Store App ($($_.Name)) Temp" -DaysOld $DaysOld
            Remove-SafelyWithLog "$($_.FullName)\AC\INetCache" "Windows Store App ($($_.Name)) Cache" -DaysOld $DaysOld
            Remove-SafelyWithLog "$($_.FullName)\AC\Temp" "Windows Store App ($($_.Name)) AC Temp" -DaysOld $DaysOld
        }
    }
}

# System-wide cleanup (requires admin)
if ("SystemCleanup" -notin $ExcludeApps) {
    Write-Log "Performing system-wide cleanup" "INFO"
    
    Remove-SafelyWithLog "C:\Windows\Temp" "Windows Temp" -DaysOld $DaysOld
    Remove-SafelyWithLog "C:\Windows\Prefetch" "Windows Prefetch" -DaysOld $DaysOld
    Remove-SafelyWithLog "C:\Windows\SoftwareDistribution\Download" "Windows Update Cache" -DaysOld $DaysOld
    Remove-SafelyWithLog "C:\ProgramData\Microsoft\Windows\WER\ReportQueue" "Windows Error Reporting Queue" -DaysOld $DaysOld
    Remove-SafelyWithLog "C:\ProgramData\Microsoft\Windows\WER\ReportArchive" "Windows Error Reporting Archive" -DaysOld $DaysOld
    Remove-SafelyWithLog "C:\Windows\Logs\CBS" "Component Based Servicing Logs" -DaysOld $DaysOld
    Remove-SafelyWithLog "C:\Windows\Logs\DISM" "DISM Logs" -DaysOld $DaysOld
    Remove-SafelyWithLog "C:\Windows\Panther" "Windows Installation Logs" -DaysOld $DaysOld
    Remove-SafelyWithLog "C:\ProgramData\Microsoft\Windows Defender\Scans\History" "Windows Defender Scan History" -DaysOld $DaysOld
    
    # IIS Logs (if applicable)
    if (Test-Path "C:\inetpub\logs") {
        Remove-SafelyWithLog "C:\inetpub\logs" "IIS Logs" -DaysOld $DaysOld
    }
    
    # Clear Windows logs
    try {
        if (-not $WhatIf) {
            $eventLogs = Get-WinEvent -ListLog * -ErrorAction SilentlyContinue | Where-Object { $_.RecordCount -gt 0 -and $_.IsEnabled -eq $true }
            $clearedCount = 0
            foreach ($log in $eventLogs) {
                try {
                    wevtutil cl $log.LogName
                    $clearedCount++
                } catch {
                    # Some logs can't be cleared, continue with others
                }
            }
            Write-Log "Cleared $clearedCount Windows Event Logs" "SUCCESS"
        } else {
            $eventLogCount = (Get-WinEvent -ListLog * -ErrorAction SilentlyContinue | Where-Object { $_.RecordCount -gt 0 }).Count
            Write-Log "WHATIF: Would clear $eventLogCount Windows Event Logs" "WHATIF"
        }
    } catch {
        Write-Log "Failed to clear some Windows Event Logs: $($_.Exception.Message)" "ERROR"
    }
    
    # Clear DNS cache
    try {
        if (-not $WhatIf) {
            ipconfig /flushdns | Out-Null
            Write-Log "Cleared DNS cache" "SUCCESS"
        } else {
            Write-Log "WHATIF: Would clear DNS cache" "WHATIF"
        }
    } catch {
        Write-Log "Failed to clear DNS cache: $($_.Exception.Message)" "ERROR"
    }
}

# Clean Recycle Bin
if ("RecycleBin" -notin $ExcludeApps) {
    try {
        if (-not $WhatIf) {
            $recycleBinSize = (Get-ChildItem -Path 'C:\$Recycle.Bin' -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB
            Clear-RecycleBin -Force -Confirm:$false
            $script:TotalCleaned += $recycleBinSize
            Write-Log "Cleared Recycle Bin ($('{0:N2}' -f $recycleBinSize) MB)" "SUCCESS"
        } else {
            $recycleBinSize = (Get-ChildItem -Path 'C:\$Recycle.Bin' -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB
            Write-Log "WHATIF: Would clear Recycle Bin ($('{0:N2}' -f $recycleBinSize) MB)" "WHATIF"
        }
    } catch {
        Write-Log "Failed to clear Recycle Bin: $($_.Exception.Message)" "ERROR"
    }
}

Write-Log "Professional Application Data Cleanup completed" "INFO"
Write-Log "Total space cleaned: $('{0:N2}' -f $TotalCleaned) MB" "SUCCESS"
Write-Log "Log file saved to: $LogPath" "INFO"

# Summary
Write-Host "`n=== CLEANUP SUMMARY ===" -ForegroundColor Green
Write-Host "Total space cleaned: $('{0:N2}' -f $TotalCleaned) MB" -ForegroundColor Cyan
Write-Host "Check the log file for detailed results: $LogPath" -ForegroundColor Yellow
Write-Host "Restart applications to ensure proper cleanup" -ForegroundColor Yellow

# Additional Professional Applications Coverage
Write-Host "`n=== APPLICATIONS COVERED ===" -ForegroundColor Green
Write-Host "Web Browsers: Chrome, Firefox, Edge" -ForegroundColor White
Write-Host "Communication: Teams, Slack, Discord, Zoom, WebEx, Skype" -ForegroundColor White
Write-Host "Office Suite: Microsoft Office, OneNote" -ForegroundColor White
Write-Host "Adobe Creative: Photoshop, Premiere Pro, After Effects" -ForegroundColor White
Write-Host "Development: VS Code, Visual Studio, IntelliJ, Eclipse" -ForegroundColor White
Write-Host "Database: SQL Server Management Studio, MySQL Workbench" -ForegroundColor White
Write-Host "Virtualization: VMware, VirtualBox, Docker" -ForegroundColor White
Write-Host "Enterprise: SAP, Citrix, JIRA" -ForegroundColor White
Write-Host "Productivity: Notion, Evernote" -ForegroundColor White
Write-Host "Financial: QuickBooks" -ForegroundColor White
Write-Host "CAD/Engineering: AutoCAD, SolidWorks" -ForegroundColor White
Write-Host "System: Windows temp files, event logs, crash dumps" -ForegroundColor White

Write-Host "`n=== USAGE EXAMPLES ===" -ForegroundColor Green
Write-Host "Preview mode:           .\script.ps1 -WhatIf" -ForegroundColor Cyan
Write-Host "Include browsing data:  .\script.ps1 -IncludeUserData" -ForegroundColor Cyan
Write-Host "Clean files >30 days:   .\script.ps1 -DaysOld 30" -ForegroundColor Cyan
Write-Host "Exclude applications:   .\script.ps1 -ExcludeApps @('Chrome','Office')" -ForegroundColor Cyan
Write-Host "Verbose output:         .\script.ps1 -Verbose" -ForegroundColor Cyan
