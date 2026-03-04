---
name: memory-curator
description: 定期整理和更新 MEMORY.md，将 daily notes 中的长期价值内容提炼到长期记忆中。
metadata: {"clawdbot":{"emoji":"🧠","requires":{"files":["MEMORY.md","memory/*.md"]}}}
---

# 🧠 Memory Curator - 记忆整理师

定期整理 daily notes，提炼长期价值内容到 MEMORY.md。

## 触发时机

- 每 3-7 天自动运行一次
- 用户手动请求整理记忆时
- 发现 daily notes 积累过多时

## 工作流程

### 1. 读取近期 daily notes

```bash
# 获取最近 7 天的 daily notes
Get-ChildItem memory/*.md | Sort-Object LastWriteTime -Descending | Select-Object -First 7
```

### 2. 识别长期价值内容

**应该保留到 MEMORY.md 的内容**:
- ✅ 重要决策和原因
- ✅ 用户偏好和习惯
- ✅ 项目关键进展
- ✅ 学到的经验教训
- ✅ 配置和设置变更
- ✅ 人际关系信息
- ✅ 技能和工具使用心得

**不应该保留的内容**:
- ❌ 临时任务状态
- ❌ 一次性事件
- ❌ 过时的上下文
- ❌ 重复的信息

### 3. 更新 MEMORY.md

```python
# 伪代码示例
def update_memory():
    # 读取现有 MEMORY.md
    memory = read_file("MEMORY.md")
    
    # 读取近期 daily notes
    daily_notes = get_recent_notes(days=7)
    
    # 提取长期价值内容
    new_memories = extract_long_term_value(daily_notes)
    
    # 更新 MEMORY.md
    for memory_item in new_memories:
        if memory_item not in memory:
            memory += f"\n- {memory_item}"
    
    # 写入更新
    write_file("MEMORY.md", memory)
    
    # 在 daily note 中标记已整理
    mark_as_curated(daily_notes)
```

### 4. 清理过期内容

- 检查 MEMORY.md 中是否有过时信息
- 标记或删除不再适用的内容
- 保持 MEMORY.md 精简有用

## 记忆分类

### 📌 用户偏好
- 称呼方式
- 沟通风格
- 工作时间
- 常用工具

### 🎯 项目信息
- 项目名称和目标
- 关键决策
- 技术栈
- 重要联系人

### 🛠️ 技能配置
- 已安装技能
- 技能配置
- API 密钥 (仅记录存在，不记录值)
- 工具偏好

### 📚 知识沉淀
- 学到的教训
- 最佳实践
- 常见问题解决方案
- 工作流程

### 👥 人际关系
- 重要联系人
- 角色和关系
- 沟通偏好

## 自动化脚本

### PowerShell 版本

```powershell
# memory-curator.ps1
param(
    [int]$Days = 7,
    [switch]$DryRun
)

$MemoryPath = "MEMORY.md"
$DailyNotesPath = "memory"

# 获取近期 daily notes
$recentNotes = Get-ChildItem "$DailyNotesPath/*.md" | 
    Sort-Object LastWriteTime -Descending | 
    Select-Object -First $Days

Write-Host "📝 检查 $($recentNotes.Count) 篇 daily notes..."

$extractedMemories = @()

foreach ($note in $recentNotes) {
    $content = Get-Content $note.FullName -Raw
    
    # 提取标记为重要的内容
    $importantLines = $content -split "`n" | Where-Object { 
        $_ -match "^(##|###|✅|🎯|📌)" -or 
        $_ -match "(重要 | 决策 | 偏好 | 配置 | 教训 | 经验)"
    }
    
    if ($importantLines) {
        $extractedMemories += $importantLines
        Write-Host "✅ 从 $($note.Name) 提取 $($importantLines.Count) 条记忆"
    }
}

if ($DryRun) {
    Write-Host "`n🔍 Dry Run - 提取的记忆:"
    $extractedMemories | ForEach-Object { Write-Host "  $_" }
} else {
    # 更新 MEMORY.md
    $memoryContent = Get-Content $MemoryPath -Raw
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    
    $newSection = @"

## 📝 更新于 $timestamp

$($extractedMemories -join "`n")
"@
    
    $memoryContent += $newSection
    $memoryContent | Out-File $MemoryPath -Encoding utf8
    
    Write-Host "✅ MEMORY.md 已更新"
}
```

### Bash 版本

```bash
#!/bin/bash
# memory-curator.sh

DAYS=${1:-7}
MEMORY_FILE="MEMORY.md"
DAILY_DIR="memory"

echo "🧠 开始整理记忆..."

# 获取近期 daily notes
recent_notes=$(find "$DAILY_DIR" -name "*.md" -type f -mtime -$DAYS | sort -r | head -n $DAYS)

extracted_memories=""

for note in $recent_notes; do
    echo "📄 处理 $(basename $note)..."
    
    # 提取重要内容
    important=$(grep -E "^(##|###|✅|🎯|📌)|(重要 | 决策 | 偏好 | 配置 | 教训 | 经验)" "$note" 2>/dev/null)
    
    if [ -n "$important" ]; then
        extracted_memories+="$important"$'\n'
        echo "✅ 提取内容"
    fi
done

# 更新 MEMORY.md
if [ -n "$extracted_memories" ]; then
    timestamp=$(date "+%Y-%m-%d %H:%M")
    
    cat >> "$MEMORY_FILE" << EOF

## 📝 更新于 $timestamp

$extracted_memories
EOF
    
    echo "✅ MEMORY.md 已更新"
else
    echo "ℹ️ 没有新的记忆需要整理"
fi
```

## 使用示例

### 手动触发

```bash
# PowerShell
.\memory-curator.ps1 -Days 7

# Bash
./memory-curator.sh 7

# Dry run 预览
.\memory-curator.ps1 -Days 7 -DryRun
```

### 自动触发 (HEARTBEAT.md)

```markdown
## 记忆整理 (每 7 天)

- [ ] 运行 memory-curator 整理 daily notes
- [ ] 检查 MEMORY.md 是否有过时内容
- [ ] 清理标记为 temporary 的记忆

上次整理：2026-03-04
下次整理：2026-03-11
```

### 在 daily note 中标记

```markdown
# 2026-03-04

## 🎯 重要决策

<!-- CURATED:2026-03-11 -->
- 决定将所有技能备份到工作区
- 创建记忆系统防止丢失

## 📌 用户偏好

<!-- CURATED:2026-03-11 -->
- 喜欢被称呼为"主人"
- 偏好可爱的猫娘语气
```

## 记忆质量检查

### ✅ 好记忆的标准

- **持久性**: 信息在 1 个月后仍然有用
- **通用性**: 不依赖特定上下文
- **行动性**: 能指导未来行为
- **简洁性**: 一句话能说清楚

### ❌ 坏记忆的特征

- **临时性**: 几天后就过时
- **太具体**: 只有当时有用
- **太冗长**: 需要大量上下文
- **重复**: MEMORY.md 已有类似内容

## 维护建议

1. **定期整理**: 每 7 天运行一次
2. **保持精简**: MEMORY.md 不超过 50 条核心记忆
3. **及时清理**: 删除过时信息
4. **分类清晰**: 使用明确的分类标签
5. **版本控制**: 用 git 跟踪 MEMORY.md 变更

## 与其他技能协作

- **self-improving-agent**: 从错误中学习，更新记忆
- **ontology**: 将记忆结构化存储
- **session-logs**: 从会话日志提取重要信息

---

*记忆是你的第二大脑，定期整理才能保持清晰！喵~ 🐱🧠*
