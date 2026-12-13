<#
.SYNOPSIS
Checks a fix branch against the rules in PLAN.md before Fork build builds it.

.DESCRIPTION
Run in a checkout of the branch (HEAD). The base tag comes from QUEUE.md on
MetaRef. Prints one line per broken rule and exits 1 if there is any.

Own fixes (written by agents): two commits from the base tag (test, then fix),
the test commit alone of such a branch, or one fix commit with a line starting
with "No unit test:"; each message ends with the attribution line; the fix
commit has a line starting with "Cost:".
Upstream picks (every commit cherry-picked with -x): history and scope only.
Both kinds: no session links in messages; changed files within the scope.

.EXAMPLE
.\fork-tools\check-branch.ps1 -MetaRef origin/meta
#>
param(
    # Where QUEUE.md is read: the workflow passes the commit it runs from.
    [string]$MetaRef = 'origin/meta'
)

$ErrorActionPreference = 'Stop'
$Attribution = 'Written by Claude (AI agent) for Chris.'

function Invoke-Git {
    $out = & git @args
    if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') failed." }
    $out
}

# Files the scope in PLAN.md leaves out: input, settings and other features.
$Denied = @(
    '^crates/larp-hle/src/modules/gameinput',
    '^crates/larp-hle/src/(mouselook|native_actions|firstperson|vehicle|population)\.rs$',
    '^crates/larp-hle/src/settings',
    '^crates/larp-loader/src/(vehicle_notch|ps5_rumble)\.rs$',
    '^crates/larp-core/src/pad\.rs$',
    '^crates/larp-game/src/(settings|prompts)',
    '^apps/larp/src/first_person_fov\.rs$'
)

$failures = New-Object System.Collections.Generic.List[string]

$queue = Invoke-Git show "${MetaRef}:QUEUE.md"
$line = $queue | Where-Object { $_ -like 'Base tag: *' } | Select-Object -First 1
if ($line -notmatch '^Base tag: (\S+) \(commit ([0-9a-f]{7,40})\)') { throw 'QUEUE.md has no line "Base tag: <tag> (commit <hash>)".' }
$tag = $Matches[1]
$base = (Invoke-Git rev-parse "$tag^{commit}").Trim()
if (-not $base.StartsWith($Matches[2])) { throw "Base tag $tag is commit $base, not $($Matches[2]) as QUEUE.md says." }

$head = (Invoke-Git rev-parse HEAD).Trim()
if ($head -eq $base) {
    Write-Host "Baseline build of ${tag}: nothing to check."
    exit 0
}
& git merge-base --is-ancestor $base $head
if ($LASTEXITCODE -ne 0) {
    Write-Host "FAIL: the branch does not start from the base tag $tag."
    exit 1
}

# One record per commit, oldest first: author email, unit separator, message,
# record separator (0x1f and 0x1e, which no commit message holds).
$log = (Invoke-Git log --reverse --format=%ae%x1f%B%x1e "$base..$head") -join "`n"
$commits = @($log.Split([char]0x1e) | Where-Object { $_.Trim() } | ForEach-Object {
    $email, $message = $_.Trim() -split [char]0x1f, 2
    [pscustomobject]@{ Email = $email; Message = $message.Trim() }
})
$messages = @($commits | ForEach-Object { $_.Message })
$picked = @($messages | Where-Object { $_ -match '\(cherry picked from commit [0-9a-f]{40}\)' }).Count
$ours = @($commits | Where-Object { $_.Message.Contains($Attribution) -or $_.Email -eq 'noreply@anthropic.com' }).Count

foreach ($message in $messages) {
    if ($message -match 'Claude-Session:|claude\.ai/code/session_') {
        $failures.Add('A commit message holds a Claude session link.')
        break
    }
}

if ($picked -eq $commits.Count -and $ours -eq 0) {
    $kind = 'upstream pick'
} elseif ($picked -gt 0) {
    $kind = 'mixed'
    $failures.Add('Cherry-picked and own commits are mixed on one branch (PLAN.md, Branches: one change per branch).')
} else {
    $kind = 'own fix'
    $noTest = $commits.Count -eq 1 -and $messages[0] -match '(?m)^No unit test:'
    # The test commit alone, built to see the unit tests fail (PLAN.md, Build).
    $testAlone = $commits.Count -eq 1 -and -not $noTest -and @(
        Invoke-Git for-each-ref --format='%(refname)' refs/remotes/origin/fix | Where-Object {
            $first = @(Invoke-Git rev-list --reverse "$base..$_")
            $first.Count -eq 2 -and $first[0] -eq $head
        }).Count -gt 0
    if ($commits.Count -ne 2 -and -not ($noTest -or $testAlone)) {
        $failures.Add("An own fix has $($commits.Count) commit(s) after ${tag}: PLAN.md asks for a test commit and a fix commit, or one fix commit with a line starting with ""No unit test:"". For a new upstream tag, update the base tag in QUEUE.md first.")
    }
    foreach ($message in $messages) {
        if (($message -split "`n")[-1].Trim() -ne $Attribution) {
            $failures.Add("A commit message does not end with ""$Attribution""")
            break
        }
    }
    if (-not $testAlone -and $messages[-1] -notmatch '(?m)^Cost:') {
        $failures.Add('The fix commit message has no line starting with "Cost:" (calls, allocations and locks added or removed per draw and per frame).')
    }
}

# --no-renames lists both paths of a rename, so a denied file cannot move out of the list.
foreach ($path in Invoke-Git diff --name-only --no-renames $base $head) {
    $inScope = $path -match '^(crates|shaders)/|^apps/larp/|^(README|CHANGELOG)\.md$'
    $isDenied = @($Denied | Where-Object { $path -match $_ }).Count -gt 0
    $isCargo = $path -match '(^|/)Cargo\.(toml|lock)$'
    if (-not $inScope -or $isDenied -or ($isCargo -and $kind -ne 'upstream pick')) {
        $failures.Add("Out of scope (PLAN.md, Scope): $path")
    }
}

Write-Host "Branch at $($head.Substring(0, 12)): $kind, $($commits.Count) commit(s) after $tag."
if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Host "FAIL: $_" }
    exit 1
}
Write-Host 'All branch rules pass.'
