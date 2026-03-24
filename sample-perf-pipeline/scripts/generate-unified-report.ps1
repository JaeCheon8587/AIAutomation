<#
.SYNOPSIS
    3개 comparison.json (unit/api/benchmark)을 읽어 통합 HTML 리포트를 생성합니다.
#>
param(
    [switch]$NoOpen
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$UnitFile = Join-Path $ProjectRoot "results/unit-comparison.json"
$ApiFile = Join-Path $ProjectRoot "results/api-comparison.json"
$BenchFile = Join-Path $ProjectRoot "results/comparison.json"
$TemplateFile = Join-Path $ProjectRoot "templates/unified-report-template.html"
$OutputFile = Join-Path $ProjectRoot "results/unified-report.html"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Unified Report Generation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

if (-not (Test-Path $TemplateFile)) { throw "Template not found: $TemplateFile" }

# ── 포맷 헬퍼 ──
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

# ── 데이터 로드 ──
$unitData = $null
$apiData = $null
$benchData = $null

if (Test-Path $UnitFile) {
    $unitData = Get-Content $UnitFile -Raw | ConvertFrom-Json
    Write-Host "  Unit Test data loaded." -ForegroundColor Green
}
else { Write-Host "  Unit Test data not found (skipped)." -ForegroundColor Yellow }

if (Test-Path $ApiFile) {
    $apiData = Get-Content $ApiFile -Raw | ConvertFrom-Json
    Write-Host "  API Test data loaded." -ForegroundColor Green
}
else { Write-Host "  API Test data not found (skipped)." -ForegroundColor Yellow }

if (Test-Path $BenchFile) {
    $benchData = Get-Content $BenchFile -Raw | ConvertFrom-Json
    Write-Host "  Benchmark data loaded." -ForegroundColor Green
}
else { Write-Host "  Benchmark data not found (skipped)." -ForegroundColor Yellow }

if (-not $unitData -and -not $apiData -and -not $benchData) {
    throw "최소 1개의 comparison.json이 필요합니다."
}

# ── Overall Status ──
$hasRegression = $false
$hasWarning = $false
$hasAI = $false

if ($unitData -and $unitData.Summary.Regressions -gt 0) { $hasRegression = $true }
if ($apiData -and $apiData.Summary.Regressions -gt 0) { $hasRegression = $true }
if ($benchData -and $benchData.Summary.Regressions -gt 0) { $hasRegression = $true }

if ($unitData -and $unitData.Summary.Warnings -gt 0) { $hasWarning = $true }
if ($apiData -and $apiData.Summary.Warnings -gt 0) { $hasWarning = $true }
if ($benchData -and $benchData.Summary.Warnings -gt 0) { $hasWarning = $true }

if (($unitData -and $unitData.AISummary) -or ($apiData -and $apiData.AISummary) -or ($benchData -and $benchData.AISummary)) { $hasAI = $true }

$overallStatus = "PASSED"
$overallBadgeClass = "badge-pass"
$overallBadgeIcon = "&#10003;"
if ($hasRegression) {
    $overallStatus = "FAILED"
    $overallBadgeClass = "badge-fail"
    $overallBadgeIcon = "&#10007;"
}
elseif ($hasWarning) {
    $overallStatus = "WARNING"
    $overallBadgeClass = "badge-warn"
    $overallBadgeIcon = "&#9888;"
}

# ── Pipeline Stages ──
function Get-StageStatus($data, $label) {
    if (-not $data) {
        return "<div class=`"pipeline-stage stage-skip`"><div class=`"stage-name`">$label</div><div class=`"stage-status`">SKIPPED</div></div>"
    }
    $reg = 0; $warn = 0
    if ($data.Summary.Regressions) { $reg = $data.Summary.Regressions }
    if ($data.Summary.Warnings) { $warn = $data.Summary.Warnings }

    if ($reg -gt 0) {
        return "<div class=`"pipeline-stage stage-fail`"><div class=`"stage-name`">$label</div><div class=`"stage-status`">&#10007; $reg Regression(s)</div></div>"
    }
    elseif ($warn -gt 0) {
        return "<div class=`"pipeline-stage stage-warn`"><div class=`"stage-name`">$label</div><div class=`"stage-status`">&#9888; $warn Warning(s)</div></div>"
    }
    return "<div class=`"pipeline-stage stage-pass`"><div class=`"stage-name`">$label</div><div class=`"stage-status`">&#10003; PASSED</div></div>"
}

$pipelineStages = (Get-StageStatus $unitData "Stage 1: Unit Test") +
                  (Get-StageStatus $apiData "Stage 2: API Test") +
                  (Get-StageStatus $benchData "Stage 3: Benchmark")

# ── Tab Counts ──
function Get-TabCount($data) {
    if (-not $data) { return "" }
    $reg = 0; $warn = 0
    if ($data.Summary.Regressions) { $reg = $data.Summary.Regressions }
    if ($data.Summary.Warnings) { $warn = $data.Summary.Warnings }

    if ($reg -gt 0) { return "<span class=`"tab-count tab-count-fail`">$reg</span>" }
    if ($warn -gt 0) { return "<span class=`"tab-count tab-count-warn`">$warn</span>" }
    return "<span class=`"tab-count tab-count-pass`">&#10003;</span>"
}

$unitTabCount = Get-TabCount $unitData
$apiTabCount = Get-TabCount $apiData
$benchTabCount = Get-TabCount $benchData

# ── Section Builder: Unit Test ──
function Build-UnitSection($data) {
    if (-not $data) { return "<p style=`"color: var(--text-muted); text-align: center; padding: 40px;`">Unit Test 데이터가 없습니다. run-unit-baseline.ps1 / run-unit-current.ps1 을 실행하세요.</p>" }

    $html = ""

    # Summary cards
    $total = if ($data.Summary.TotalTests) { $data.Summary.TotalTests } else { 0 }
    $reg = if ($data.Summary.Regressions) { $data.Summary.Regressions } else { 0 }
    $warn = if ($data.Summary.Warnings) { $data.Summary.Warnings } else { 0 }
    $imp = if ($data.Summary.Improvements) { $data.Summary.Improvements } else { 0 }
    $norm = if ($data.Summary.Normal) { $data.Summary.Normal } else { 0 }

    $html += "<div class=`"summary-grid`">"
    $html += "<div class=`"summary-card`"><div class=`"label`">Total Tests</div><div class=`"value value-total`">$total</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Regressions</div><div class=`"value value-regression`">$reg</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Warnings</div><div class=`"value value-warning`">$warn</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Improvements</div><div class=`"value value-improvement`">$imp</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Normal</div><div class=`"value value-normal`">$norm</div></div>"
    $html += "</div>"

    # Coverage
    if ($data.Coverage) {
        $covColor = if ($data.Coverage.LineRateChange -lt -3) { "var(--accent-red)" } elseif ($data.Coverage.LineRateChange -gt 3) { "var(--accent-green)" } else { "var(--text-secondary)" }
        $html += "<div class=`"coverage-card`">"
        $html += "<div class=`"section-title`">Code Coverage</div>"
        $html += "<div style=`"display:flex;justify-content:space-between;align-items:baseline`">"
        $html += "<span style=`"font-family:var(--font-mono);font-size:24px;font-weight:700;color:$covColor`">$($data.Coverage.CurrentLineRate)%</span>"
        $html += "<span style=`"font-size:13px;color:var(--text-muted)`">Baseline: $($data.Coverage.BaselineLineRate)% ($($data.Coverage.LineRateChange)%p)</span>"
        $html += "</div>"
        $fillW = [math]::Min(100, [math]::Max(0, $data.Coverage.CurrentLineRate))
        $html += "<div class=`"coverage-bar`"><div class=`"coverage-fill`" style=`"width:${fillW}%`"></div></div>"
        $html += "</div>"
    }

    # AI Summary
    if ($data.AISummary) {
        $html += "<div class=`"ai-summary-card`"><div class=`"section-title`"><span class=`"ai-badge`">AI</span> Unit Test Analysis Summary</div><p>$($data.AISummary)</p></div>"
    }

    # Table
    $sortOrder = @{ "Regression" = 0; "Warning" = 1; "Improvement" = 2; "Normal" = 3 }
    $sorted = $data.Comparisons | Sort-Object { $sortOrder[$_.Verdict] }

    $html += "<div class=`"section`"><div class=`"section-title`">Test Comparison</div><div class=`"table-container`"><table>"
    $html += "<thead><tr><th>Test Name</th><th>Baseline</th><th>Current</th><th>Duration Change</th><th>Verdict</th></tr></thead><tbody>"

    foreach ($item in $sorted) {
        $durChange = if ($item.DurationChangePercent) { $item.DurationChangePercent } else { 0 }
        $durClass = "change-neutral"
        $durText = "0%"
        if ($durChange -gt 0) { $durClass = "change-positive"; $durText = "+$durChange%" }
        elseif ($durChange -lt 0) { $durClass = "change-negative"; $durText = "$durChange%" }

        $verdictClass = "verdict-normal"
        switch ($item.Verdict) {
            "Regression"  { $verdictClass = "verdict-regression" }
            "Warning"     { $verdictClass = "verdict-warning" }
            "Improvement" { $verdictClass = "verdict-improvement" }
        }

        $html += "<tr>"
        $html += "<td><span class=`"method-name`">$($item.Method)</span></td>"
        $html += "<td>$($item.BaselineOutcome) ($($item.BaselineDurationMs)ms)</td>"
        $html += "<td>$($item.CurrentOutcome) ($($item.CurrentDurationMs)ms)</td>"
        $html += "<td class=`"$durClass`">$durText</td>"
        $html += "<td><span class=`"verdict-pill $verdictClass`">&#9679; $($item.Verdict)</span></td>"
        $html += "</tr>"
    }
    $html += "</tbody></table></div></div>"

    # Detail cards
    $notableItems = $sorted | Where-Object { $_.Verdict -in @("Regression", "Warning", "Improvement") }
    if ($notableItems) {
        $html += "<div class=`"section`"><div class=`"section-title`">Detailed Analysis</div>"
        foreach ($item in $notableItems) {
            $cardClass = switch ($item.Verdict) { "Regression" { "regression" }; "Warning" { "warning" }; "Improvement" { "improvement" } }
            $html += "<div class=`"detail-card $cardClass`">"
            $html += "<div class=`"detail-header`"><span class=`"method-name`" style=`"font-size:14px`">$($item.Method)</span><span class=`"verdict-pill verdict-$cardClass`">$($item.Verdict)</span></div>"
            $html += "<div class=`"detail-metrics`">"
            $html += "<div class=`"metric`"><div class=`"metric-label`">Status</div><div class=`"metric-value`" style=`"font-size:14px`">$($item.BaselineOutcome) &rarr; $($item.CurrentOutcome)</div></div>"
            $html += "<div class=`"metric`"><div class=`"metric-label`">Duration</div><div class=`"metric-value`" style=`"font-size:14px`">$($item.BaselineDurationMs)ms &rarr; $($item.CurrentDurationMs)ms</div></div>"
            $html += "<div class=`"metric`"><div class=`"metric-label`">Change</div><div class=`"metric-value`" style=`"font-size:14px`">$($item.DurationChangePercent)%</div></div>"
            $html += "</div>"

            if ($item.ErrorMessage) {
                $html += "<div style=`"margin-top:10px;padding:10px;background:rgba(238,85,85,0.05);border-radius:6px;font-size:12px;color:var(--accent-red);font-family:var(--font-mono);word-break:break-all`">$($item.ErrorMessage)</div>"
            }
            if ($item.AIExplanation) {
                $html += "<div class=`"ai-explanation`"><div class=`"metric-label`"><span class=`"ai-badge`">AI</span> Explanation</div><p>$($item.AIExplanation)</p></div>"
            }
            if ($item.AISuggestion) {
                $html += "<div class=`"ai-suggestion`"><div class=`"metric-label`"><span class=`"ai-badge`">AI</span> Suggestion</div><p>$($item.AISuggestion)</p></div>"
            }
            $html += "</div>"
        }
        $html += "</div>"
    }

    return $html
}

# ── Section Builder: API Test ──
function Build-ApiSection($data) {
    if (-not $data) { return "<p style=`"color: var(--text-muted); text-align: center; padding: 40px;`">API Test 데이터가 없습니다. run-api-baseline.ps1 / run-api-current.ps1 을 실행하세요.</p>" }

    $html = ""

    $total = if ($data.Summary.TotalEndpoints) { $data.Summary.TotalEndpoints } else { 0 }
    $reg = if ($data.Summary.Regressions) { $data.Summary.Regressions } else { 0 }
    $warn = if ($data.Summary.Warnings) { $data.Summary.Warnings } else { 0 }
    $imp = if ($data.Summary.Improvements) { $data.Summary.Improvements } else { 0 }
    $norm = if ($data.Summary.Normal) { $data.Summary.Normal } else { 0 }

    $html += "<div class=`"summary-grid`">"
    $html += "<div class=`"summary-card`"><div class=`"label`">Total Endpoints</div><div class=`"value value-total`">$total</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Regressions</div><div class=`"value value-regression`">$reg</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Warnings</div><div class=`"value value-warning`">$warn</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Improvements</div><div class=`"value value-improvement`">$imp</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Normal</div><div class=`"value value-normal`">$norm</div></div>"
    $html += "</div>"

    # AI Summary
    if ($data.AISummary) {
        $html += "<div class=`"ai-summary-card`"><div class=`"section-title`"><span class=`"ai-badge`">AI</span> API Test Analysis Summary</div><p>$($data.AISummary)</p></div>"
    }

    # Table
    $sortOrder = @{ "Regression" = 0; "Warning" = 1; "Improvement" = 2; "Normal" = 3 }
    $sorted = $data.Comparisons | Sort-Object { $sortOrder[$_.Verdict] }

    $html += "<div class=`"section`"><div class=`"section-title`">Endpoint Comparison</div><div class=`"table-container`"><table>"
    $html += "<thead><tr><th>Endpoint</th><th>HTTP Status</th><th>Baseline Time</th><th>Current Time</th><th>Time Change</th><th>Assertions</th><th>Verdict</th></tr></thead><tbody>"

    foreach ($item in $sorted) {
        $timeChange = if ($item.ResponseTimeChangePercent) { $item.ResponseTimeChangePercent } else { 0 }
        $timeClass = "change-neutral"
        $timeText = "0%"
        if ($timeChange -gt 0) { $timeClass = "change-positive"; $timeText = "+$timeChange%" }
        elseif ($timeChange -lt 0) { $timeClass = "change-negative"; $timeText = "$timeChange%" }

        $verdictClass = "verdict-normal"
        switch ($item.Verdict) {
            "Regression"  { $verdictClass = "verdict-regression" }
            "Warning"     { $verdictClass = "verdict-warning" }
            "Improvement" { $verdictClass = "verdict-improvement" }
        }

        $assertText = "$($item.CurrentAssertionsPassed)/$($item.CurrentAssertionsPassed + $item.CurrentAssertionsFailed)"
        $assertColor = if ($item.CurrentAssertionsFailed -gt 0) { "var(--accent-red)" } else { "var(--accent-green)" }

        $html += "<tr>"
        $html += "<td><span class=`"method-name`">$($item.Method)</span></td>"
        $html += "<td>$($item.CurrentResponseCode)</td>"
        $html += "<td>$($item.BaselineResponseTimeMs)ms</td>"
        $html += "<td>$($item.CurrentResponseTimeMs)ms</td>"
        $html += "<td class=`"$timeClass`">$timeText</td>"
        $html += "<td style=`"color:$assertColor`">$assertText</td>"
        $html += "<td><span class=`"verdict-pill $verdictClass`">&#9679; $($item.Verdict)</span></td>"
        $html += "</tr>"
    }
    $html += "</tbody></table></div></div>"

    # Detail cards
    $notableItems = $sorted | Where-Object { $_.Verdict -in @("Regression", "Warning", "Improvement") }
    if ($notableItems) {
        $html += "<div class=`"section`"><div class=`"section-title`">Detailed Analysis</div>"
        foreach ($item in $notableItems) {
            $cardClass = switch ($item.Verdict) { "Regression" { "regression" }; "Warning" { "warning" }; "Improvement" { "improvement" } }
            $html += "<div class=`"detail-card $cardClass`">"
            $html += "<div class=`"detail-header`"><span class=`"method-name`" style=`"font-size:14px`">$($item.Method)</span><span class=`"verdict-pill verdict-$cardClass`">$($item.Verdict)</span></div>"
            $html += "<div class=`"detail-metrics`">"
            $html += "<div class=`"metric`"><div class=`"metric-label`">Response Time</div><div class=`"metric-value`" style=`"font-size:14px`">$($item.BaselineResponseTimeMs)ms &rarr; $($item.CurrentResponseTimeMs)ms</div></div>"
            $html += "<div class=`"metric`"><div class=`"metric-label`">HTTP Status</div><div class=`"metric-value`" style=`"font-size:14px`">$($item.BaselineResponseCode) &rarr; $($item.CurrentResponseCode)</div></div>"
            $html += "<div class=`"metric`"><div class=`"metric-label`">Change</div><div class=`"metric-value`" style=`"font-size:14px`">$($item.ResponseTimeChangePercent)%</div></div>"
            $html += "</div>"

            if ($item.ErrorMessage) {
                $html += "<div style=`"margin-top:10px;padding:10px;background:rgba(238,85,85,0.05);border-radius:6px;font-size:12px;color:var(--accent-red);font-family:var(--font-mono)`">$($item.ErrorMessage)</div>"
            }
            if ($item.AIExplanation) {
                $html += "<div class=`"ai-explanation`"><div class=`"metric-label`"><span class=`"ai-badge`">AI</span> Explanation</div><p>$($item.AIExplanation)</p></div>"
            }
            if ($item.AISuggestion) {
                $html += "<div class=`"ai-suggestion`"><div class=`"metric-label`"><span class=`"ai-badge`">AI</span> Suggestion</div><p>$($item.AISuggestion)</p></div>"
            }
            $html += "</div>"
        }
        $html += "</div>"
    }

    return $html
}

# ── Section Builder: Benchmark ──
function Build-BenchmarkSection($data) {
    if (-not $data) { return "<p style=`"color: var(--text-muted); text-align: center; padding: 40px;`">Benchmark 데이터가 없습니다. run-baseline.ps1 / run-current.ps1 을 실행하세요.</p>" }

    $html = ""

    $total = if ($data.Summary.TotalBenchmarks) { $data.Summary.TotalBenchmarks } else { 0 }
    $reg = if ($data.Summary.Regressions) { $data.Summary.Regressions } else { 0 }
    $warn = if ($data.Summary.Warnings) { $data.Summary.Warnings } else { 0 }
    $imp = if ($data.Summary.Improvements) { $data.Summary.Improvements } else { 0 }
    $norm = if ($data.Summary.Normal) { $data.Summary.Normal } else { 0 }

    $html += "<div class=`"summary-grid`">"
    $html += "<div class=`"summary-card`"><div class=`"label`">Total Benchmarks</div><div class=`"value value-total`">$total</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Regressions</div><div class=`"value value-regression`">$reg</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Warnings</div><div class=`"value value-warning`">$warn</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Improvements</div><div class=`"value value-improvement`">$imp</div></div>"
    $html += "<div class=`"summary-card`"><div class=`"label`">Normal</div><div class=`"value value-normal`">$norm</div></div>"
    $html += "</div>"

    # AI Summary
    if ($data.AISummary) {
        $html += "<div class=`"ai-summary-card`"><div class=`"section-title`"><span class=`"ai-badge`">AI</span> Benchmark Analysis Summary</div><p>$($data.AISummary)</p></div>"
    }

    # Table
    $sortOrder = @{ "Regression" = 0; "Warning" = 1; "Improvement" = 2; "Normal" = 3 }
    $sorted = $data.Comparisons | Sort-Object { $sortOrder[$_.Verdict] }

    $html += "<div class=`"section`"><div class=`"section-title`">Benchmark Comparison</div><div class=`"table-container`"><table>"
    $html += "<thead><tr><th>Method</th><th>Params</th><th>Baseline</th><th>Current</th><th>Time Change</th><th>Memory Change</th><th>Verdict</th></tr></thead><tbody>"

    foreach ($item in $sorted) {
        $meanChange = if ($item.MeanChangePercent) { $item.MeanChangePercent } else { 0 }
        $memChange = if ($item.MemoryChangePercent) { $item.MemoryChangePercent } else { 0 }

        $timeClass = "change-neutral"; $timeText = "0%"
        if ($meanChange -gt 0) { $timeClass = "change-positive"; $timeText = "+$meanChange%" }
        elseif ($meanChange -lt 0) { $timeClass = "change-negative"; $timeText = "$meanChange%" }

        $memClass = "change-neutral"; $memText = "0%"
        if ($memChange -gt 0) { $memClass = "change-positive"; $memText = "+$memChange%" }
        elseif ($memChange -lt 0) { $memClass = "change-negative"; $memText = "$memChange%" }

        $verdictClass = "verdict-normal"
        switch ($item.Verdict) {
            "Regression"  { $verdictClass = "verdict-regression" }
            "Warning"     { $verdictClass = "verdict-warning" }
            "Improvement" { $verdictClass = "verdict-improvement" }
        }

        $bFmt = Format-Ns $item.BaselineMeanNs
        $cFmt = Format-Ns $item.CurrentMeanNs

        $html += "<tr>"
        $html += "<td><span class=`"method-name`">$($item.Method)</span></td>"
        $html += "<td><span class=`"param-tag`">$($item.Parameters)</span></td>"
        $html += "<td>$bFmt</td>"
        $html += "<td>$cFmt</td>"
        $html += "<td class=`"$timeClass`">$timeText</td>"
        $html += "<td class=`"$memClass`">$memText</td>"
        $html += "<td><span class=`"verdict-pill $verdictClass`">&#9679; $($item.Verdict)</span></td>"
        $html += "</tr>"
    }
    $html += "</tbody></table></div></div>"

    # Detail cards
    $notableItems = $sorted | Where-Object { $_.Verdict -in @("Regression", "Warning", "Improvement") }
    if ($notableItems) {
        $html += "<div class=`"section`"><div class=`"section-title`">Detailed Analysis</div>"
        foreach ($item in $notableItems) {
            $cardClass = switch ($item.Verdict) { "Regression" { "regression" }; "Warning" { "warning" }; "Improvement" { "improvement" } }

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

            $html += "<div class=`"detail-card $cardClass`">"
            $html += "<div class=`"detail-header`"><span class=`"method-name`" style=`"font-size:14px`">$($item.Method)</span><span class=`"verdict-pill verdict-$cardClass`">$($item.Verdict)</span></div>"
            $html += "<div class=`"detail-metrics`">"
            $html += "<div class=`"metric`"><div class=`"metric-label`">Mean Time</div><div class=`"metric-value`" style=`"color:$timeColor`">$changeSign$($item.MeanChangePercent)%</div><div class=`"metric-sub`">$bTime &rarr; $cTime</div></div>"
            $html += "<div class=`"metric`"><div class=`"metric-label`">Memory</div><div class=`"metric-value`" style=`"color:$memColor`">$memSign$($item.MemoryChangePercent)%</div><div class=`"metric-sub`">$bMem &rarr; $cMem</div></div>"
            $html += "<div class=`"metric`"><div class=`"metric-label`">Parameters</div><div class=`"metric-value`" style=`"font-size:14px;color:var(--accent-blue)`">$($item.Parameters)</div></div>"
            $html += "</div>"
            $html += "<div class=`"bar-container`"><span class=`"bar-label`">Baseline</span><div class=`"bar-track`"><div class=`"bar-fill baseline`" style=`"width:${bBarW}%`"></div></div></div>"
            $html += "<div class=`"bar-container`"><span class=`"bar-label`">Current</span><div class=`"bar-track`"><div class=`"bar-fill $cBarClass`" style=`"width:${cBarW}%`"></div></div></div>"

            if ($item.AIExplanation) {
                $html += "<div class=`"ai-explanation`"><div class=`"metric-label`"><span class=`"ai-badge`">AI</span> Explanation</div><p>$($item.AIExplanation)</p></div>"
            }
            if ($item.AISuggestion) {
                $html += "<div class=`"ai-suggestion`"><div class=`"metric-label`"><span class=`"ai-badge`">AI</span> Suggestion</div><p>$($item.AISuggestion)</p></div>"
            }
            $html += "</div>"
        }
        $html += "</div>"
    }

    return $html
}

# ── Build Sections ──
Write-Host ""
Write-Host "  Building sections..." -ForegroundColor White
$unitSection = Build-UnitSection $unitData
$apiSection = Build-ApiSection $apiData
$benchmarkSection = Build-BenchmarkSection $benchData

# ── Inject into template ──
$template = Get-Content $TemplateFile -Raw
$timestamp = Get-Date -Format "o"
$aiFooter = if ($hasAI) { "&middot; AI Analysis by Claude" } else { "" }

$html = $template
$html = $html.Replace("{{OVERALL_BADGE_CLASS}}", $overallBadgeClass)
$html = $html.Replace("{{OVERALL_BADGE_ICON}}", $overallBadgeIcon)
$html = $html.Replace("{{OVERALL_STATUS}}", $overallStatus)
$html = $html.Replace("{{TIMESTAMP}}", $timestamp)
$html = $html.Replace("{{PIPELINE_STAGES}}", $pipelineStages)
$html = $html.Replace("{{UNIT_TAB_COUNT}}", $unitTabCount)
$html = $html.Replace("{{API_TAB_COUNT}}", $apiTabCount)
$html = $html.Replace("{{BENCH_TAB_COUNT}}", $benchTabCount)
$html = $html.Replace("{{UNIT_SECTION}}", $unitSection)
$html = $html.Replace("{{API_SECTION}}", $apiSection)
$html = $html.Replace("{{BENCHMARK_SECTION}}", $benchmarkSection)
$html = $html.Replace("{{AI_FOOTER_NOTE}}", $aiFooter)

$html | Set-Content $OutputFile -Encoding UTF8

Write-Host ""
Write-Host "  Unified report generated:" -ForegroundColor Green
Write-Host "  $OutputFile" -ForegroundColor White
Write-Host ""

if (-not $NoOpen) {
    Write-Host "  Opening in browser..." -ForegroundColor Cyan
    Start-Process $OutputFile
}

Write-Host "  Done!" -ForegroundColor Cyan
