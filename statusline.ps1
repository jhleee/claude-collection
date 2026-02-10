# Claude Code Status Line - PowerShell Version
$ErrorActionPreference = "SilentlyContinue"

# Read JSON input from stdin
$jsonInput = $input | Out-String
if (-not $jsonInput) { exit }

try {
    $data = $jsonInput | ConvertFrom-Json
} catch {
    exit
}

# Extract values
$model = $data.model.display_name
if (-not $model) { $model = "Claude" }

$cwd = $data.workspace.current_dir
if (-not $cwd) { $cwd = $data.cwd }
$shortdir = Split-Path -Leaf $cwd

$style = $data.output_style.name
$used = $data.context_window.used_percentage

$time = Get-Date -Format "HH:mm"

# ANSI color codes
$esc = [char]27
$reset = "$esc[0m"
$dim = "$esc[2;37m"
$bold = "$esc[1m"
$purple = "$esc[38;5;141m"
$cyan = "$esc[38;5;87m"
$blue = "$esc[38;5;111m"
$green = "$esc[38;5;114m"
$yellow = "$esc[38;5;221m"
$orange = "$esc[38;5;215m"
$red = "$esc[38;5;203m"
$pink = "$esc[38;5;218m"

# Build status line
$parts = "${dim}$time${reset} ${purple}${bold}⚡ $model${reset}"

if ($style -and $style -ne "default") {
    $parts += " ${dim}|${reset} ${pink}$style${reset}"
}

$parts += " ${dim}|${reset} ${blue}📁 $shortdir${reset}"

# Git branch check
if ($cwd -and (Test-Path $cwd)) {
    Push-Location $cwd
    $gitBranch = git branch --show-current 2>$null
    if ($gitBranch) {
        $gitDirty = ""
        git diff --quiet 2>$null
        if ($LASTEXITCODE -ne 0) {
            $gitDirty = "*"
        } else {
            git diff --cached --quiet 2>$null
            if ($LASTEXITCODE -ne 0) {
                $gitDirty = "*"
            }
        }
        if ($gitDirty) {
            $parts += " ${dim}|${reset} ${orange}$gitBranch$gitDirty${reset}"
        } else {
            $parts += " ${dim}|${reset} ${cyan}$gitBranch${reset}"
        }
    }
    Pop-Location

    # Worktree branch detection
    $worktreesDir = Join-Path $cwd ".worktrees"
    if (Test-Path $worktreesDir) {
        $wtDirs = Get-ChildItem -Directory $worktreesDir 2>$null
        foreach ($wtDir in $wtDirs) {
            Push-Location $wtDir.FullName
            $wtBranch = git branch --show-current 2>$null
            if ($wtBranch) {
                $wtDirty = ""
                git diff --quiet 2>$null
                if ($LASTEXITCODE -ne 0) {
                    $wtDirty = "*"
                } else {
                    git diff --cached --quiet 2>$null
                    if ($LASTEXITCODE -ne 0) {
                        $wtDirty = "*"
                    }
                }
                if ($wtDirty) {
                    $parts += " ${dim}>${reset} ${orange}wt:$wtBranch$wtDirty${reset}"
                } else {
                    $parts += " ${dim}>${reset} ${green}wt:$wtBranch${reset}"
                }
            }
            Pop-Location
        }
    }
}

# Context used with gauge
if ($used) {
    $usedInt = [math]::Round($used)

    # Create gauge (5 segments)
    $filled = [math]::Floor($usedInt / 20)
    $gauge = ""
    for ($i = 0; $i -lt 5; $i++) {
        if ($i -lt $filled) {
            $gauge += "█"
        } else {
            $gauge += "░"
        }
    }

    # Color based on usage (low=green, high=red)
    if ($usedInt -lt 40) {
        $ctxColor = $green
    } elseif ($usedInt -lt 70) {
        $ctxColor = $yellow
    } else {
        $ctxColor = $red
    }

    $parts += " ${dim}|${reset} ${ctxColor}$gauge ${usedInt}%${reset}"
}

Write-Host -NoNewline $parts
