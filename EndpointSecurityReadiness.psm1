Set-StrictMode -Version Latest

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)

    $principal.IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )
}

function New-EndpointSecurityReadinessRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ComputerName,

        [Parameter(Mandatory)]
        [bool]$TpmPresent,

        [Parameter(Mandatory)]
        [bool]$TpmReady,

        [Parameter(Mandatory)]
        [bool]$SecureBootEnabled,

        [Parameter(Mandatory)]
        [string]$BitLockerProtectionStatus,

        [Parameter(Mandatory)]
        [string]$BitLockerVolumeStatus,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$BitLockerEncryptionMethod,

        [Parameter(Mandatory)]
        [int]$BitLockerEncryptionPercentage,

        [datetime]$CollectedAt = (Get-Date)
    )

    $tpmState = if ($TpmPresent -and $TpmReady) {
        'Ready'
    }
    else {
        'ActionRequired'
    }

    $secureBootState = if ($SecureBootEnabled) {
        'Ready'
    }
    else {
        'ActionRequired'
    }

    $bitLockerState = if (
        $BitLockerProtectionStatus -eq 'On' -and
        $BitLockerVolumeStatus -eq 'FullyEncrypted'
    ) {
        'Ready'
    }
    else {
        'ActionRequired'
    }

    $overallState = if (
        $tpmState -eq 'Ready' -and
        $secureBootState -eq 'Ready' -and
        $bitLockerState -eq 'Ready'
    ) {
        'Ready'
    }
    else {
        'ActionRequired'
    }

    [pscustomobject]@{
        ComputerName                  = $ComputerName
        TpmPresent                    = $TpmPresent
        TpmReady                      = $TpmReady
        TpmState                      = $tpmState
        SecureBootEnabled             = $SecureBootEnabled
        SecureBootState               = $secureBootState
        BitLockerProtectionStatus     = $BitLockerProtectionStatus
        BitLockerVolumeStatus         = $BitLockerVolumeStatus
        BitLockerEncryptionMethod     = $BitLockerEncryptionMethod
        BitLockerEncryptionPercentage = $BitLockerEncryptionPercentage
        BitLockerState                = $bitLockerState
        OverallState                  = $overallState
        CollectedAt                   = $CollectedAt
    }
}

function Get-EndpointSecurityReadiness {
    [CmdletBinding()]
    param(
        [string]$MountPoint = $env:SystemDrive
    )

    if ([Environment]::OSVersion.Platform -ne 'Win32NT') {
        throw 'This live check requires Windows.'
    }

    if (-not (Test-IsAdministrator)) {
        throw 'Run this check in Windows PowerShell as Administrator.'
    }

    foreach ($commandName in @(
        'Get-Tpm',
        'Confirm-SecureBootUEFI',
        'Get-BitLockerVolume'
    )) {
        if (-not (Get-Command -Name $commandName -ErrorAction SilentlyContinue)) {
            throw "Required Windows command is unavailable: $commandName"
        }
    }

    $tpm = Get-Tpm -ErrorAction Stop
    $secureBootEnabled = Confirm-SecureBootUEFI -ErrorAction Stop
    $bitLocker = Get-BitLockerVolume `
        -MountPoint $MountPoint `
        -ErrorAction Stop

    if ($null -eq $bitLocker) {
        throw "No BitLocker volume was returned for mount point: $MountPoint"
    }

    New-EndpointSecurityReadinessRecord `
        -ComputerName $env:COMPUTERNAME `
        -TpmPresent ([bool]$tpm.TpmPresent) `
        -TpmReady ([bool]$tpm.TpmReady) `
        -SecureBootEnabled ([bool]$secureBootEnabled) `
        -BitLockerProtectionStatus $bitLocker.ProtectionStatus.ToString() `
        -BitLockerVolumeStatus $bitLocker.VolumeStatus.ToString() `
        -BitLockerEncryptionMethod $bitLocker.EncryptionMethod.ToString() `
        -BitLockerEncryptionPercentage ([int]$bitLocker.EncryptionPercentage)
}

function Export-EndpointSecurityReadinessReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [psobject]$Report,

        [Parameter(Mandatory)]
        [string]$OutputPath
    )

    process {
        $outputDirectory = Split-Path -Path $OutputPath -Parent

        if ([string]::IsNullOrWhiteSpace($outputDirectory)) {
            $outputDirectory = '.'
        }

        if (-not (Test-Path -LiteralPath $outputDirectory -PathType Container)) {
            throw "Output directory does not exist: $outputDirectory"
        }

        $Report |
            Export-Csv `
                -LiteralPath $OutputPath `
                -NoTypeInformation `
                -Encoding UTF8 `
                -ErrorAction Stop
    }
}

Export-ModuleMember -Function @(
    'New-EndpointSecurityReadinessRecord',
    'Get-EndpointSecurityReadiness',
    'Export-EndpointSecurityReadinessReport'
)
