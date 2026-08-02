[CmdletBinding()]
param(
    [string]$MountPoint = $env:SystemDrive,

    [string]$OutputPath = (
        Join-Path $PSScriptRoot 'endpoint-security-readiness.csv'
    )
)

$ErrorActionPreference = 'Stop'

Import-Module `
    (Join-Path $PSScriptRoot 'EndpointSecurityReadiness.psm1') `
    -Force `
    -ErrorAction Stop

$report = Get-EndpointSecurityReadiness -MountPoint $MountPoint

$report |
    Export-EndpointSecurityReadinessReport -OutputPath $OutputPath

$report
