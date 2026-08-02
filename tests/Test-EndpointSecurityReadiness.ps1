[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Assert-Equal {
    param(
        [Parameter(Mandatory)]
        [object]$Expected,

        [Parameter(Mandatory)]
        [object]$Actual,

        [Parameter(Mandatory)]
        [string]$Name
    )

    if ($Expected -ne $Actual) {
        throw "FAIL: $Name. Expected '$Expected', got '$Actual'."
    }

    Write-Host "PASS: $Name" -ForegroundColor Green
}

function Assert-True {
    param(
        [Parameter(Mandatory)]
        [bool]$Condition,

        [Parameter(Mandatory)]
        [string]$Name
    )

    if (-not $Condition) {
        throw "FAIL: $Name."
    }

    Write-Host "PASS: $Name" -ForegroundColor Green
}

$modulePath = Join-Path $PSScriptRoot '..\EndpointSecurityReadiness.psm1'
Import-Module $modulePath -Force -ErrorAction Stop

$readyInput = @{
    ComputerName                  = 'LAB-TEST-001'
    TpmPresent                    = $true
    TpmReady                      = $true
    SecureBootEnabled             = $true
    BitLockerProtectionStatus     = 'On'
    BitLockerVolumeStatus         = 'FullyEncrypted'
    BitLockerEncryptionMethod     = 'XtsAes256'
    BitLockerEncryptionPercentage = 100
    CollectedAt                   = [datetime]'2026-08-01T12:00:00'
}

$readyReport = New-EndpointSecurityReadinessRecord @readyInput

Assert-Equal `
    -Expected 'Ready' `
    -Actual $readyReport.OverallState `
    -Name 'Healthy inputs produce Ready overall state'

$tpmNotReadyInput = $readyInput.Clone()
$tpmNotReadyInput.TpmReady = $false
$tpmNotReadyReport = New-EndpointSecurityReadinessRecord @tpmNotReadyInput

Assert-Equal `
    -Expected 'ActionRequired' `
    -Actual $tpmNotReadyReport.TpmState `
    -Name 'TPM not ready is flagged'

$secureBootOffInput = $readyInput.Clone()
$secureBootOffInput.SecureBootEnabled = $false
$secureBootOffReport = New-EndpointSecurityReadinessRecord @secureBootOffInput

Assert-Equal `
    -Expected 'ActionRequired' `
    -Actual $secureBootOffReport.SecureBootState `
    -Name 'Secure Boot disabled is flagged'

$bitLockerOffInput = $readyInput.Clone()
$bitLockerOffInput.BitLockerProtectionStatus = 'Off'
$bitLockerOffInput.BitLockerVolumeStatus = 'FullyDecrypted'
$bitLockerOffInput.BitLockerEncryptionMethod = 'None'
$bitLockerOffInput.BitLockerEncryptionPercentage = 0
$bitLockerOffReport = New-EndpointSecurityReadinessRecord @bitLockerOffInput

Assert-Equal `
    -Expected 'ActionRequired' `
    -Actual $bitLockerOffReport.BitLockerState `
    -Name 'BitLocker protection off is flagged'

$unsafePropertyNames = @('OwnerAuth', 'KeyProtector', 'RecoveryPassword')
$presentPropertyNames = @($readyReport.PSObject.Properties.Name)

Assert-True `
    -Condition (-not [bool]($presentPropertyNames | Where-Object {
        $_ -in $unsafePropertyNames
    })) `
    -Name 'Report excludes TPM owner and BitLocker recovery material'

$testRoot = Join-Path ([System.IO.Path]::GetTempPath()) (
    'EndpointSecurityReadinessTests-' + [guid]::NewGuid().ToString('N')
)

New-Item -ItemType Directory -Path $testRoot | Out-Null

try {
    $csvPath = Join-Path $testRoot 'readiness.csv'
    $readyReport |
        Export-EndpointSecurityReadinessReport -OutputPath $csvPath

    $imported = Import-Csv -LiteralPath $csvPath

    Assert-Equal `
        -Expected 'Ready' `
        -Actual $imported.OverallState `
        -Name 'CSV roundtrip preserves overall state'

    $missingPath = Join-Path $testRoot 'missing\readiness.csv'
    $expectedErrorObserved = $false

    try {
        $readyReport |
            Export-EndpointSecurityReadinessReport `
                -OutputPath $missingPath
    }
    catch {
        $expectedErrorObserved =
            $_.Exception.Message -like '*Output directory does not exist*'
    }

    Assert-True `
        -Condition $expectedErrorObserved `
        -Name 'Missing output directory causes a controlled error'

    Write-Host ''
    Write-Host 'RESULT: 7/7 tests passed.' -ForegroundColor Cyan
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
