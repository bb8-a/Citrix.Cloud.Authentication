function Set-CitrixCloudSessionState
{
    [CmdletBinding()]
    [OutputType([void])]
    param
    (
        [Parameter(Mandatory)]
        [AllowNull()]
        [hashtable]$Session
    )
    process
    {
        # Pass $null to clear the session. The session is a synchronized hashtable (a plain .NET type), not a PowerShell class, so it
        # keeps working after the module is reloaded.
        [System.AppDomain]::CurrentDomain.SetData($script:CitrixCloudSessionKey, $Session)
    }
}
