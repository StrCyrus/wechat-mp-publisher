<#
.SYNOPSIS
    Install wechat-mp-publisher skill for Antigravity and compatible AI agents.
.EXAMPLE
    .\install.ps1
    .\install.ps1 -ProjectPath "D:\公众号推文"
#>
param(
    [string]$ProjectPath = "",
    [switch]$Link
)

$ErrorActionPreference = "Stop"
$SourceDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$SkillName = "wechat-mp-publisher"

function Install-SkillToTarget {
    param([string]$TargetRoot)

    $TargetDir = Join-Path $TargetRoot $SkillName
    New-Item -ItemType Directory -Force $TargetRoot | Out-Null

    if (Test-Path $TargetDir) {
        Remove-Item -Path $TargetDir -Recurse -Force
    }

    if ($Link) {
        New-Item -ItemType Junction -Path $TargetDir -Target $SourceDir | Out-Null
        Write-Host "[OK] Linked (Junction): $TargetDir -> $SourceDir" -ForegroundColor Green
    } else {
        New-Item -ItemType Directory -Force $TargetDir | Out-Null
        Copy-Item -Path (Join-Path $SourceDir "SKILL.md") -Destination $TargetDir -Force
        if (Test-Path (Join-Path $SourceDir "references")) {
            Copy-Item -Path (Join-Path $SourceDir "references") -Destination $TargetDir -Recurse -Force
        }
        Write-Host "[OK] Installed: $TargetDir" -ForegroundColor Green
    }
}

if ($ProjectPath -ne "") {
    $projSkills = Join-Path $ProjectPath ".agents\skills"
    Install-SkillToTarget -TargetRoot $projSkills
} else {
    $globalAgy = Join-Path $env:USERPROFILE ".gemini\config\skills"
    $globalAgents = Join-Path $env:USERPROFILE ".agents\skills"
    Install-SkillToTarget -TargetRoot $globalAgy
    Install-SkillToTarget -TargetRoot $globalAgents
}

Write-Host "`nDone! Open a new conversation in your AI client to use '$SkillName'." -ForegroundColor Cyan
