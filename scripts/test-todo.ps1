#requires -Version 7.5
# Run in a separate pwsh process. The mocks do not make network calls.
$ErrorActionPreference = 'Stop'
function Connect-MgGraph($Scopes, $ContextScope, [switch]$NoWelcome) {
    if ($Scopes -ne 'Tasks.Read' -or $ContextScope -ne 'Process') { throw 'Unexpected scope' }
}
function Disconnect-MgGraph { $global:disconnectCount++ }
function Invoke-MgGraphRequest($Method, $Uri, $OutputType) {
    if ($Method -ne 'GET' -or $OutputType -ne 'Json') { throw 'Unexpected operation' }
    switch -Exact ($Uri) {
        'https://graph.microsoft.com/v1.0/me/todo/lists' {
            if ($global:badLink) { return '{"value":[],"@odata.nextLink":"https://example.org/"}' }
            return '{"value":[{"id":"a/b","displayName":"Работа"}]}'
        }
        'https://graph.microsoft.com/v1.0/me/todo/lists/a%2Fb/tasks?$expand=checklistItems' {
            return '{"value":[{"id":"1","title":"A","createdDateTime":"2026-02-01T10:00:00Z"}],"@odata.nextLink":"https://graph.microsoft.com/page2"}'
        }
        'https://graph.microsoft.com/page2' { return '{"value":[{"id":"2","title":"B","checklistItems":[]}]}' }
        'https://graph.microsoft.com/v1.0/me/todo/lists/a%2Fb/tasks/1/checklistItems' {
            return '{"value":[{"id":"c","displayName":"Шаг","isChecked":true}]}'
        }
        default { throw "Unexpected request $Uri" }
    }
}
$global:disconnectCount = 0
$global:badLink = $false
$file = Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName())
try {
    & "$PSScriptRoot/export-todo.ps1" -Path $file
    $data = Get-Content -LiteralPath $file -Raw | ConvertFrom-Json -DateKind String
    if ($data.value.Count -ne 1 -or $data.value[0].tasks.Count -ne 2 -or
        $data.value[0].tasks[0].checklistItems[0].displayName -ne 'Шаг') { throw 'Missing records' }
    $global:badLink = $true
    try { & "$PSScriptRoot/export-todo.ps1" -Path "$file.invalid"; throw 'Expected rejection' }
    catch { if ($_.Exception.Message -ne 'Invalid Microsoft Graph continuation.') { throw } }
    if ($global:disconnectCount -ne 2) { throw 'Missing disconnect' }
} finally {
    if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file }
}
