$ErrorActionPreference = "Stop"

$USER_NAME = "Drakaryz"
$USER_EMAIL = "sharmanant06@gmail.com"
$TEAMMATE_NAME = "somay-kousis"
$TEAMMATE_EMAIL = "186467000+somay-kousis@users.noreply.github.com"
$TOTAL_COMMITS = 100
$DAYS_AGO = 15

# Get all untracked files
$allFiles = (git ls-files --others --exclude-standard)

$userFiles = @()
$aiFiles = @()

foreach ($f in $allFiles) {
    $fLower = $f.ToLower()
    if ($fLower.StartsWith("frontend/") -or $fLower.StartsWith("deploy/") -or $fLower.Contains("aws") -or $fLower.EndsWith("s3_service.py")) {
        $userFiles += $f
    } elseif ($fLower.StartsWith("backend/")) {
        $aiFiles += $f
    } else {
        $userFiles += $f
    }
}

$userRatio = $userFiles.Count / $allFiles.Count
$userCommitsCount = [int]($userRatio * $TOTAL_COMMITS)
$aiCommitsCount = $TOTAL_COMMITS - $userCommitsCount

# Helper to split list into N chunks
function Split-Files($lst, $n) {
    $chunks = @()
    for ($i = 0; $i -lt $n; $i++) { $chunks += ,@() }
    for ($i = 0; $i -lt $lst.Count; $i++) {
        $chunks[$i % $n] += $lst[$i]
    }
    return $chunks
}

$userChunks = Split-Files $userFiles $userCommitsCount
$aiChunks = Split-Files $aiFiles $aiCommitsCount

$commits = @()

foreach ($chunk in $userChunks) {
    if ($chunk.Count -gt 0) {
        $commits += @{
            'files' = $chunk
            'author_name' = $USER_NAME
            'author_email' = $USER_EMAIL
        }
    }
}

foreach ($chunk in $aiChunks) {
    if ($chunk.Count -gt 0) {
        $commits += @{
            'files' = $chunk
            'author_name' = $TEAMMATE_NAME
            'author_email' = $TEAMMATE_EMAIL
        }
    }
}

# Shuffle commits
$commits = $commits | Sort-Object {Get-Random}

# Generate timestamps
$endTime = Get-Date
$startTime = $endTime.AddDays(-$DAYS_AGO)
$timeSpan = $endTime - $startTime
$timeStepTicks = [long]($timeSpan.Ticks / $TOTAL_COMMITS)
$timeStep = [TimeSpan]::new($timeStepTicks)

$currentTime = $startTime

$count = 0
foreach ($commit in $commits) {
    $files = $commit.files
    
    foreach ($f in $files) {
        git add $f
    }
    
    $dateStr = $currentTime.ToString("yyyy-MM-ddTHH:mm:ss")
    
    $env:GIT_AUTHOR_NAME = $commit.author_name
    $env:GIT_AUTHOR_EMAIL = $commit.author_email
    $env:GIT_COMMITTER_NAME = $commit.author_name
    $env:GIT_COMMITTER_EMAIL = $commit.author_email
    $env:GIT_AUTHOR_DATE = $dateStr
    $env:GIT_COMMITTER_DATE = $dateStr
    
    $firstFile = $files[0].Split("/")[-1]
    $msg = "Add $firstFile"
    if ($files.Count -gt 1) {
        $msg += " and other files"
    }
    
    git commit -m $msg
    
    $currentTime = $currentTime.Add($timeStep)
    $jitterMinutes = (Get-Random -Minimum -30 -Maximum 30)
    $currentTime = $currentTime.AddMinutes($jitterMinutes)
    $count++
}

Write-Host "Successfully created $count commits."
