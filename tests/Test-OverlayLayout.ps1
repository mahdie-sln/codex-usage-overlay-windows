$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$source = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\src\CodexUsageOverlay.ps1') -Raw
$tokens = $null
$parseErrors = $null
$ast = [Management.Automation.Language.Parser]::ParseInput($source, [ref]$tokens, [ref]$parseErrors)
if ($parseErrors.Count) { throw 'Overlay script has a parser error.' }
$sideFunction = @($ast.FindAll({ param($node)
    $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Get-VerticalPanelSide'
}, $true))
if ($sideFunction.Count -ne 1) { throw 'Vertical placement function was not found.' }
Invoke-Expression $sideFunction[0].Extent.Text
if ((Get-VerticalPanelSide -BarLeft 100 -BarWidth 38 -MonitorLeft 0 -MonitorRight 1920) -ne 'right') {
    throw 'A strip on the left half must open its panel to the right.'
}
if ((Get-VerticalPanelSide -BarLeft 1800 -BarWidth 38 -MonitorLeft 0 -MonitorRight 1920) -ne 'left') {
    throw 'A strip on the right half must open its panel to the left.'
}
if ((Get-VerticalPanelSide -BarLeft -1800 -BarWidth 38 -MonitorLeft -1920 -MonitorRight 0) -ne 'right') {
    throw 'Placement must use the current monitor, including one with negative coordinates.'
}
$match = [regex]::Match($source, '(?s)\$xaml = @''\r?\n(.*?)\r?\n''@')
if (-not $match.Success) { throw 'Overlay XAML was not found.' }
$reader = [Xml.XmlNodeReader]::new([xml]$match.Groups[1].Value)
$window = [Windows.Markup.XamlReader]::Load($reader)
$grid = $window.FindName('LayoutGrid')
$horizontal = $window.FindName('TopShell')
$vertical = $window.FindName('VerticalShell')
$panel = $window.FindName('AccountsPanel')
foreach ($element in @($grid, $horizontal, $vertical, $panel, $window.FindName('VerticalFivePercent'),
        $window.FindName('VerticalFiveReset'), $window.FindName('VerticalWeeklyPercent'),
        $window.FindName('VerticalWeeklyReset'), $window.FindName('VerticalCodexButton'),
        $window.FindName('VerticalCodexLabel'),
        $window.FindName('VerticalDragHandle'), $window.FindName('HorizontalLayoutButton'),
        $window.FindName('VerticalLayoutButton'))) {
    if ($null -eq $element) { throw 'A vertical layout control is missing.' }
}

# The panel and strip share a row; swapping their columns opens the panel inward.
[Windows.Controls.Grid]::SetRow($panel, 0)
$panel.Visibility = [Windows.Visibility]::Visible
$vertical.Visibility = [Windows.Visibility]::Visible
$horizontal.Visibility = [Windows.Visibility]::Collapsed
if ($vertical.Width -ne 32) { throw 'Vertical strip is wider than the horizontal bar thickness.' }
$window.FindName('VerticalFivePercent').Text = '100%'
$window.FindName('VerticalFiveReset').Text = "04h`n03m`n02s"
$window.FindName('VerticalWeeklyPercent').Text = '100%'
$window.FindName('VerticalWeeklyReset').Text = "6d`n15h"
foreach ($side in @('left', 'right')) {
    [Windows.Controls.Grid]::SetColumn($panel, $(if ($side -eq 'left') { 0 } else { 1 }))
    [Windows.Controls.Grid]::SetColumn($vertical, $(if ($side -eq 'left') { 1 } else { 0 }))
    $grid.ColumnDefinitions[0].Width = [Windows.GridLength]::new($(if ($side -eq 'left') { 379 } else { 32 }))
    $grid.ColumnDefinitions[1].Width = [Windows.GridLength]::new($(if ($side -eq 'left') { 32 } else { 379 }))
    $grid.Measure([Windows.Size]::new(411, 350))
    $grid.Arrange([Windows.Rect]::new(0, 0, 411, 350))
    foreach ($name in @('VerticalFivePercent', 'VerticalFiveReset', 'VerticalWeeklyPercent', 'VerticalWeeklyReset')) {
        if ($window.FindName($name).DesiredSize.Width -gt 26) { throw "$name is too wide for the strip." }
    }
    $panelX = $panel.TranslatePoint([Windows.Point]::new(0, 0), $grid).X
    $stripX = $vertical.TranslatePoint([Windows.Point]::new(0, 0), $grid).X
    if (($side -eq 'left' -and $panelX -ge $stripX) -or
        ($side -eq 'right' -and $panelX -le $stripX)) {
        throw "Account panel did not open to the $side of the strip."
    }
}
foreach ($functionName in @('Get-OverlayMonitorWorkArea', 'Position-Overlay')) {
    $definition = @($ast.FindAll({ param($node)
        $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $functionName
    }, $true))
    if ($definition.Count -ne 1) { throw "$functionName was not found." }
    Invoke-Expression $definition[0].Extent.Text
}
$script:layout = 'vertical'
$script:menuExpanded = $true
$script:verticalWindowWidth = 38.0
$script:verticalWindowHeight = 272.0
$script:fullWindowWidth = 379.0
$layoutGrid = $grid
$accountsPanel = $panel
$verticalShell = $vertical
$verticalCodexLabel = $window.FindName('VerticalCodexLabel')
$verticalCodexButton = $window.FindName('VerticalCodexButton')
$verticalChevron = $window.FindName('VerticalChevron')
$window.Width = 417
$window.Height = 350
$workArea = [Windows.SystemParameters]::WorkArea
foreach ($scenario in @(
    [pscustomobject]@{ left = [double]$workArea.Left + 100; side = 'right'; angle = 270; panelColumn = 1 },
    [pscustomobject]@{ left = [double]$workArea.Right - 100; side = 'left'; angle = 90; panelColumn = 0 }
)) {
    $script:savedPosition = [pscustomobject]@{ left = $scenario.left; top = [double]$workArea.Top + 10 }
    Position-Overlay
    if ($script:verticalPanelSide -ne $scenario.side -or
        $verticalCodexLabel.LayoutTransform.Angle -ne $scenario.angle -or
        [Windows.Controls.Grid]::GetColumn($accountsPanel) -ne $scenario.panelColumn) {
        throw "Vertical strip did not adapt to the $($scenario.side) panel placement."
    }
}
Write-Host 'Vertical layout XAML and both panel directions passed.' -ForegroundColor Green
