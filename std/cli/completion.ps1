# The completion of @PROGRAM@ for PowerShell.

Register-ArgumentCompleter -Native -CommandName '@PROGRAM@' -ScriptBlock {
    param($wordToComplete, $commandAst, $cursorPosition)

    # What each option takes after each command, the number of each command, and the values.
    $takes = [System.Collections.Generic.Dictionary[string, string]]::new()
    @OPTIONS@
    $enters = [System.Collections.Generic.Dictionary[string, int]]::new()
    @COMMANDS@
    $values = @{
        @LISTS@
    }

    $at = 0
    $place = 0
    $wanted = ''
    $onlyPlaces = $false
    $front = ''
    $cur = "$wordToComplete"
    foreach ($element in @($commandAst.CommandElements | Select-Object -Skip 1)) {
        if ($element.Extent.EndOffset -ge $cursorPosition) { break }
        $word = $element.Extent.Text
        if ($wanted) {
            $wanted = ''
        } elseif (-not $onlyPlaces -and $word -eq '--') {
            $onlyPlaces = $true
        } elseif (-not $onlyPlaces -and $word.Length -gt 1 -and $word[0] -eq '-') {
            $wanted = "$($takes["$at $word"])"
        } elseif (-not $onlyPlaces -and $enters.ContainsKey("$at $word")) {
            $at = $enters["$at $word"]
            $place = 0
        } else {
            $place++
        }
    }
    if (-not $wanted -and -not $onlyPlaces -and $cur -like '--*=*') {
        $name, $cur = $cur -split '=', 2
        $wanted = "$($takes["$at $name"])"
        if (-not $wanted) { $wanted = 'nothing' }
        $front = "$name="
    }
    switch ($at) {
        @LEVELS@
    }
    if (-not $wanted) {
        if (-not $onlyPlaces -and $cur.StartsWith('-')) {
            $all = $flags
        } elseif (-not $onlyPlaces -and $below.Count -gt 0) {
            $all = $below
        } elseif ($place -lt $places.Count) {
            $wanted = $places[$place]
        } elseif ($repeats) {
            $wanted = $places[-1]
        }
    }
    if ($wanted -eq 'files') {
        # Without a result, PowerShell offers files itself, but not behind a `=`.
        if (-not $front) { return }
        foreach ($file in [System.Management.Automation.CompletionCompleters]::CompleteFilename($cur)) {
            [System.Management.Automation.CompletionResult]::new(
                $front + $file.CompletionText, $file.ListItemText, $file.ResultType, $file.ToolTip)
        }
        return
    }
    if ($wanted) { $all = @($values[$wanted] | Where-Object { $_ } | ForEach-Object { , @($_, $_) }) }
    foreach ($offer in $all) {
        if ($offer[0].StartsWith($cur, [System.StringComparison]::Ordinal)) {
            [System.Management.Automation.CompletionResult]::new(
                $front + $offer[0], $offer[0], 'ParameterValue', $offer[1])
        }
    }
}
