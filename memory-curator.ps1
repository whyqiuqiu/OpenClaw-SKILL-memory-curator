# memory-curator.ps1 - 记忆整理脚本
# 用法：.\memory-curator.ps1 -Days 7 -DryRun

param(
    [int]$Days = 7,
    [switch]$DryRun,
    [switch]$Verbose
)

$MemoryPath = "MEMORY.md"
$DailyNotesPath = "memory"
$StateFile = "memory\.memory-curator-state.json"

Write-Host "🧠 Memory Curator - 记忆整理师" -ForegroundColor Cyan
Write-Host "================================"
Write-Host ""

# 获取近期 daily notes
$recentNotes = Get-ChildItem "$DailyNotesPath/*.md" -ErrorAction SilentlyContinue | 
    Where-Object { $_.Name -match '^\d{4}-\d{2}-\d{2}\.md$' } |
    Sort-Object Name -Descending | 
    Select-Object -First $Days

if ($recentNotes.Count -eq 0) {
    Write-Host "⚠️  没有找到 daily notes" -ForegroundColor Yellow
    exit 0
}

Write-Host "📝 检查 $($recentNotes.Count) 篇 daily notes..." -ForegroundColor Green
Write-Host ""

# 提取记忆的模式
$patterns = @(
    @{ Name = "重要决策"; Regex = "(重要|决策|决定|选择)" },
    @{ Name = "用户偏好"; Regex = "(偏好 | 喜欢 | 习惯 | 常用)" },
    @{ Name = "项目信息"; Regex = "(项目|Moonlight|游戏 | 开发)" },
    @{ Name = "技能配置"; Regex = "(技能 | 工具 | 配置 | 设置 | 安装)" },
    @{ Name = "经验教训"; Regex = "(教训 | 经验 | 学到 | 发现 | 问题)" },
    @{ Name = "人际关系"; Regex = "(人 | 联系 | 朋友 | 同事 | 合作)" }
)

$extractedMemories = @{}
$processedCount = 0

foreach ($note in $recentNotes) {
    $content = Get-Content $note.FullName -Raw
    $noteName = $note.Name
    
    if ($Verbose) {
        Write-Host "📄 处理 $noteName..." -ForegroundColor Gray
    }
    
    # 按段落提取
    $sections = $content -split '(?m)^## '
    
    foreach ($section in $sections) {
        if ([string]::IsNullOrWhiteSpace($section)) { continue }
        
        $sectionTitle = ($section -split "`n")[0].Trim()
        $sectionContent = ($section -split "`n" | Select-Object -Skip 1) -join "`n"
        
        # 跳过已整理的内容
        if ($sectionContent -match "<!-- CURATED:") {
            if ($Verbose) {
                Write-Host "  ⏭️  跳过已整理的章节：$sectionTitle" -ForegroundColor DarkGray
            }
            continue
        }
        
        # 检查是否匹配任何模式
        foreach ($pattern in $patterns) {
            if ($sectionContent -match $pattern.Regex -or $sectionTitle -match $pattern.Regex) {
                if (-not $extractedMemories.ContainsKey($pattern.Name)) {
                    $extractedMemories[$pattern.Name] = @()
                }
                
                # 提取要点
                $bulletPoints = $sectionContent -split "`n" | 
                    Where-Object { $_ -match "^[-*]" -or $_ -match "^[✅❌⚠️]" } |
                    Where-Object { $_.Length -lt 200 } # 过滤太长的行
                
                foreach ($point in $bulletPoints) {
                    $cleanPoint = $point.Trim() -replace "^[-*]\s*", ""
                    if ($cleanPoint.Length -gt 10 -and $cleanPoint.Length -lt 150) {
                        $extractedMemories[$pattern.Name] += $cleanPoint
                    }
                }
                
                if ($Verbose -and $bulletPoints.Count -gt 0) {
                    Write-Host "  ✅ 从 '$sectionTitle' 提取 $($bulletPoints.Count) 条记忆 (类别：$($pattern.Name))" -ForegroundColor Green
                }
                
                break
            }
        }
    }
    
    $processedCount++
}

Write-Host ""
Write-Host "📊 提取结果:" -ForegroundColor Cyan
foreach ($category in $extractedMemories.Keys) {
    $count = $extractedMemories[$category].Count
    Write-Host "  $category`: $count 条" -ForegroundColor $(if ($count -gt 0) { "Green" } else { "Gray" })
}

if ($DryRun) {
    Write-Host ""
    Write-Host "🔍 Dry Run - 预览将添加的记忆:" -ForegroundColor Yellow
    Write-Host ""
    
    foreach ($category in $extractedMemories.Keys) {
        if ($extractedMemories[$category].Count -gt 0) {
            Write-Host "### $category" -ForegroundColor Cyan
            foreach ($memory in $extractedMemories[$category] | Select-Object -Unique) {
                Write-Host "  - $memory" -ForegroundColor Gray
            }
            Write-Host ""
        }
    }
    
    exit 0
}

# 更新 MEMORY.md
if ($extractedMemories.Count -eq 0) {
    Write-Host "ℹ️  没有新的记忆需要整理" -ForegroundColor Yellow
    exit 0
}

Write-Host ""
Write-Host "📝 更新 MEMORY.md..." -ForegroundColor Green

$memoryContent = Get-Content $MemoryPath -Raw -ErrorAction SilentlyContinue
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm"

$newSection = @"

---

## 📝 自动整理于 $timestamp

<!-- 由 memory-curator 自动生成 -->

"@

foreach ($category in $extractedMemories.Keys) {
    if ($extractedMemories[$category].Count -gt 0) {
        $newSection += "`n### $category`n`n"
        
        $uniqueMemories = $extractedMemories[$category] | Select-Object -Unique
        foreach ($memory in $uniqueMemories) {
            $newSection += "- $memory`n"
        }
    }
}

$memoryContent += $newSection

# 写入 MEMORY.md
$memoryContent | Out-File $MemoryPath -Encoding utf8

# 更新状态文件
$state = @{
    lastRun = (Get-Date -Format "yyyy-MM-dd HH:mm")
    notesProcessed = $processedCount
    memoriesAdded = ($extractedMemories.Values | Measure-Object -Sum Count).Sum
    nextRun = (Get-Date).AddDays(7) | Get-Date -Format "yyyy-MM-dd"
}

$state | ConvertTo-Json | Out-File $StateFile -Encoding utf8

Write-Host "✅ MEMORY.md 已更新" -ForegroundColor Green
Write-Host "📊 添加记忆：$(($extractedMemories.Values | Measure-Object -Sum Count).Sum) 条" -ForegroundColor Green
Write-Host "📅 下次整理：$($state.nextRun)" -ForegroundColor Cyan
Write-Host ""
Write-Host "✨ 记忆整理完成！喵~ 🐱" -ForegroundColor Magenta
