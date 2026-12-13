#requires -Version 7.5
[CmdletBinding()]
param([string]$Path = 'Microsoft-To-Do.json')

$ErrorActionPreference = 'Stop'
$target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
if (Test-Path -LiteralPath $target) { throw 'Choose a new file name.' }

function Read-TodoCollection([string]$Uri) {
    $seen = [Collections.Generic.HashSet[string]]::new()
    while ($Uri) {
        $url = [Uri]$Uri
        if ($url.Scheme -ne 'https' -or $url.Host -ne 'graph.microsoft.com' -or
            $url.Port -ne 443 -or $url.UserInfo -or !$seen.Add($Uri)) {
            throw 'Invalid Microsoft Graph continuation.'
        }
        $json = Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType Json
        $page = ConvertFrom-Json -InputObject $json -AsHashtable -DateKind String -Depth 64
        if ($page.value -isnot [array]) { throw 'Incomplete response from Microsoft Graph.' }
        foreach ($item in $page.value) { $item }
        $Uri = $page['@odata.nextLink']
    }
}

$base = 'https://graph.microsoft.com/v1.0/me/todo/lists'
Connect-MgGraph -Scopes 'Tasks.Read' -ContextScope Process -NoWelcome | Out-Null
try {
    $lists = @(foreach ($list in Read-TodoCollection $base) {
        $endpoint = "$base/$([Uri]::EscapeDataString($list.id))/tasks"
        $tasks = @(foreach ($task in Read-TodoCollection ($endpoint + '?$expand=checklistItems')) {
            if ($null -eq $task.checklistItems -or $task['checklistItems@odata.nextLink']) {
                $task.checklistItems = @(Read-TodoCollection "$endpoint/$([Uri]::EscapeDataString($task.id))/checklistItems")
                $task.Remove('checklistItems@odata.nextLink')
            }
            # Exclude access links, metadata and unsupported scheduling fields.
            $steps = @(foreach ($step in $task.checklistItems) {
                @{id=$step.id; displayName=$step.displayName; isChecked=$step.isChecked}
            })
            @{
                id=$task.id
                title=$task.title
                status=$task.status
                importance=$task.importance
                body=$task.body
                dueDateTime=$task.dueDateTime
                createdDateTime=$task.createdDateTime
                checklistItems=$steps
            }
        })
        @{id=$list.id; displayName=$list.displayName; tasks=$tasks}
    })
    $text = ConvertTo-Json -InputObject @{value=$lists} -Depth 64 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($text)
    if ($bytes.Length -gt 16MB) { throw 'Export exceeds the 16 MB import limit.' }
    $stream = [IO.File]::Open($target, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
    Write-Output "Saved $($lists.Count) lists to $target"
} finally {
    Disconnect-MgGraph | Out-Null
}
