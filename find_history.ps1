$historyPath = "$env:APPDATA\Code\User\History"
if (Test-Path $historyPath) {
    Get-ChildItem -Path $historyPath -Recurse -Filter "entries.json" | ForEach-Object {
        $content = Get-Content $_.FullName -Raw
        if ($content -match 'terms_of_service_screen\.dart') {
            Write-Output "Found in: $($_.DirectoryName)"
            Get-ChildItem -Path $_.DirectoryName -File | Where-Object { $_.Name -ne 'entries.json' } | ForEach-Object {
                Write-Output $_.FullName
            }
        }
    }
}
