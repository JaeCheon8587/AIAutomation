<#
.SYNOPSIS
    comparison.json을 읽어 Vercel 스타일 HTML 성능 리포트를 생성합니다.
#>
param(
    [switch]$NoOpen
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$CompareFile = Join-Path $ProjectRoot "results/comparison.json"
$TemplateFile = Join-Path $ProjectRoot "templates/perf-report-template.html"
$OutputFile = Join-Path $ProjectRoot "results/perf-report.html"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  HTML Report Generation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

if (-not (Test-Path $CompareFile)) { throw "comparison.json not found. Run compare-benchmarks.ps1 first." }
if (-not (Test-Path $TemplateFile)) { throw "Template not found: $TemplateFile" }

function Format-Ns($ns) {
    if ($ns -ge 1000000000) { return "$([math]::Round($ns / 1000000000, 2)) s" }
    if ($ns -ge 1000000) { return "$([math]::Round($ns / 1000000, 2)) ms" }
    if ($ns -ge 1000) { return "$([math]::Round($ns / 1000, 2)) us" }
    return "$([math]::Round($ns, 2)) ns"
}

function Format-Bytes($bytes) {
    if ($bytes -ge 1048576) { return "$([math]::Round($bytes / 1048576, 2)) MB" }
    if ($bytes -ge 1024) { return "$([math]::Round($bytes / 1024, 2)) KB" }
    return "$bytes B"
}

$data = Get-Content $CompareFile -Raw | ConvertFrom-Json
$template = Get-Content $TemplateFile -Raw

$summary = $data.Summary
$timestamp = $data.Timestamp

$overallStatus = "PASSED"
$overallBadgeClass = "badge-pass"
$overallBadgeIcon = "&#10003;"

if ($summary.Regressions -gt 0) {
    $overallStatus = "FAILED"
    $overallBadgeClass = "badge-fail"
    $overallBadgeIcon = "&#10007;"
}
elseif ($summary.Warnings -gt 0) {
    $overallStatus = "WARNING"
    $overallBadgeClass = "badge-warn"
    $overallBadgeIcon = "&#9888;"
}

# Sort: Regression > Warning > Improvement > Normal
$sortOrder = @{ "Regression" = 0; "Warning" = 1; "Improvement" = 2; "Normal" = 3 }
$sorted = $data.Comparisons | Sort-Object { $sortOrder[$_.Verdict] }

# Build table rows
$tableRows = ""
foreach ($item in $sorted) {
    $meanChange = $item.MeanChangePercent
    $memChange = $item.MemoryChangePercent

    $timeChangeClass = "change-neutral"
    $timeChangeText = "0%"
    if ($meanChange -gt 0) { $timeChangeClass = "change-positive"; $timeChangeText = "+$($meanChange)%" }
    elseif ($meanChange -lt 0) { $timeChangeClass = "change-negative"; $timeChangeText = "$($meanChange)%" }

    $memChangeClass = "change-neutral"
    $memChangeText = "0%"
    if ($memChange -gt 0) { $memChangeClass = "change-positive"; $memChangeText = "+$($memChange)%" }
    elseif ($memChange -lt 0) { $memChangeClass = "change-negative"; $memChangeText = "$($memChange)%" }

    $verdictClass = "verdict-normal"
    switch ($item.Verdict) {
        "Regression"  { $verdictClass = "verdict-regression" }
        "Warning"     { $verdictClass = "verdict-warning" }
        "Improvement" { $verdictClass = "verdict-improvement" }
    }

    $bFmt = Format-Ns $item.BaselineMeanNs
    $cFmt = Format-Ns $item.CurrentMeanNs

    $tableRows += "<tr>"
    $tableRows += "<td><span class=`"method-name`">$($item.Method)</span></td>"
    $tableRows += "<td><span class=`"param-tag`">$($item.Parameters)</span></td>"
    $tableRows += "<td>$bFmt</td>"
    $tableRows += "<td>$cFmt</td>"
    $tableRows += "<td class=`"$timeChangeClass`">$timeChangeText</td>"
    $tableRows += "<td class=`"$memChangeClass`">$memChangeText</td>"
    $tableRows += "<td><span class=`"verdict-pill $verdictClass`">&#9679; $($item.Verdict)</span></td>"
    $tableRows += "</tr>`n"
}

# Build detail cards
$detailCards = ""
$notableItems = $sorted | Where-Object { $_.Verdict -in @("Regression", "Warning", "Improvement") }

foreach ($item in $notableItems) {
    $cardClass = switch ($item.Verdict) {
        "Regression"  { "regression" }
        "Warning"     { "warning" }
        "Improvement" { "improvement" }
    }

    $bTime = Format-Ns $item.BaselineMeanNs
    $cTime = Format-Ns $item.CurrentMeanNs
    $bMem = Format-Bytes $item.BaselineAllocatedBytes
    $cMem = Format-Bytes $item.CurrentAllocatedBytes

    $changeSign = if ($item.MeanChangePercent -ge 0) { "+" } else { "" }
    $memSign = if ($item.MemoryChangePercent -ge 0) { "+" } else { "" }

    $maxNs = [math]::Max($item.BaselineMeanNs, $item.CurrentMeanNs)
    $bBarW = if ($maxNs -gt 0) { [math]::Round(($item.BaselineMeanNs / $maxNs) * 100) } else { 50 }
    $cBarW = if ($maxNs -gt 0) { [math]::Round(($item.CurrentMeanNs / $maxNs) * 100) } else { 50 }
    $cBarClass = if ($item.CurrentMeanNs -gt $item.BaselineMeanNs) { "current-worse" } else { "current-better" }

    $timeColor = "var(--text-primary)"
    if ($item.MeanChangePercent -gt 3) { $timeColor = "var(--accent-red)" }
    elseif ($item.MeanChangePercent -lt -3) { $timeColor = "var(--accent-green)" }

    $memColor = "var(--text-primary)"
    if ($item.MemoryChangePercent -gt 3) { $memColor = "var(--accent-red)" }
    elseif ($item.MemoryChangePercent -lt -3) { $memColor = "var(--accent-green)" }

    $detailCards += "<div class=`"detail-card $cardClass`">"
    $detailCards += "<div class=`"detail-header`">"
    $detailCards += "<span class=`"method-name`" style=`"font-size:16px`">$($item.Method)</span>"
    $detailCards += "<span class=`"verdict-pill verdict-$cardClass`">$($item.Verdict)</span>"
    $detailCards += "</div>"
    $detailCards += "<div class=`"detail-metrics`">"
    $detailCards += "<div class=`"metric`"><div class=`"metric-label`">Mean Time</div>"
    $detailCards += "<div class=`"metric-value`" style=`"color:$timeColor`">$changeSign$($item.MeanChangePercent)%</div>"
    $detailCards += "<div class=`"metric-sub`">$bTime &rarr; $cTime</div></div>"
    $detailCards += "<div class=`"metric`"><div class=`"metric-label`">Memory</div>"
    $detailCards += "<div class=`"metric-value`" style=`"color:$memColor`">$memSign$($item.MemoryChangePercent)%</div>"
    $detailCards += "<div class=`"metric-sub`">$bMem &rarr; $cMem</div></div>"
    $detailCards += "<div class=`"metric`"><div class=`"metric-label`">Parameters</div>"
    $detailCards += "<div class=`"metric-value`" style=`"font-size:14px;color:var(--accent-blue)`">$($item.Parameters)</div></div>"
    $detailCards += "</div>"
    $detailCards += "<div class=`"bar-container`"><span class=`"bar-label`">Baseline</span>"
    $detailCards += "<div class=`"bar-track`"><div class=`"bar-fill baseline`" style=`"width:${bBarW}%`"></div></div></div>"
    $detailCards += "<div class=`"bar-container`"><span class=`"bar-label`">Current</span>"
    $detailCards += "<div class=`"bar-track`"><div class=`"bar-fill $cBarClass`" style=`"width:${cBarW}%`"></div></div></div>"

    # AI Explanation & Suggestion (if present)
    if ($item.AIExplanation) {
        $detailCards += "<div class=`"ai-explanation`">"
        $detailCards += "<div class=`"metric-label`"><span class=`"ai-badge`">AI</span> Explanation</div>"
        $detailCards += "<p>$($item.AIExplanation)</p>"
        $detailCards += "</div>"
    }
    if ($item.AISuggestion) {
        $detailCards += "<div class=`"ai-suggestion`">"
        $detailCards += "<div class=`"metric-label`"><span class=`"ai-badge`">AI</span> Optimization Suggestion</div>"
        $detailCards += "<p>$($item.AISuggestion)</p>"
        $detailCards += "</div>"
    }

    $detailCards += "</div>`n"
}

if (-not $detailCards) {
    $detailCards = '<div class="detail-card"><p style="color: var(--text-muted); text-align: center;">No notable changes detected.</p></div>'
}

# Build AI Summary section
$aiSummarySection = ""
$aiFooterNote = ""
if ($data.AISummary) {
    $aiSummarySection = @"
<div class="ai-summary-card">
    <div class="section-title"><span class="ai-badge">AI</span> Analysis Summary</div>
    <p>$($data.AISummary)</p>
</div>
"@
    $aiFooterNote = "&middot; AI Analysis by Claude"
}

# Inject values into template
$html = $template
$html = $html.Replace("{{OVERALL_BADGE_CLASS}}", $overallBadgeClass)
$html = $html.Replace("{{OVERALL_BADGE_ICON}}", $overallBadgeIcon)
$html = $html.Replace("{{OVERALL_STATUS}}", $overallStatus)
$html = $html.Replace("{{TIMESTAMP}}", $timestamp)
$html = $html.Replace("{{TOTAL_BENCHMARKS}}", $summary.TotalBenchmarks.ToString())
$html = $html.Replace("{{REGRESSION_COUNT}}", $summary.Regressions.ToString())
$html = $html.Replace("{{WARNING_COUNT}}", $summary.Warnings.ToString())
$html = $html.Replace("{{IMPROVEMENT_COUNT}}", $summary.Improvements.ToString())
$html = $html.Replace("{{NORMAL_COUNT}}", $summary.Normal.ToString())
$html = $html.Replace("{{TABLE_ROWS}}", $tableRows)
$html = $html.Replace("{{DETAIL_CARDS}}", $detailCards)
$html = $html.Replace("{{AI_SUMMARY_SECTION}}", $aiSummarySection)
$html = $html.Replace("{{AI_FOOTER_NOTE}}", $aiFooterNote)

$html | Set-Content $OutputFile -Encoding UTF8

Write-Host "  Report generated:" -ForegroundColor Green
Write-Host "  $OutputFile" -ForegroundColor White
Write-Host ""

if (-not $NoOpen) {
    Write-Host "  Opening in browser..." -ForegroundColor Cyan
    Start-Process $OutputFile
}

Write-Host "  Done!" -ForegroundColor Cyan
