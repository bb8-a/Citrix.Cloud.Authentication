function Get-CitrixCloudSessionState
{
    [CmdletBinding()]
    [OutputType([hashtable])]
    param ()
    process
    {
        # The session lives in the AppDomain (not script scope) so it survives Import-Module -Force and is shared by every runspace
        # in the process. Returns $null when there is no session.
        [System.AppDomain]::CurrentDomain.GetData($script:CitrixCloudSessionKey)
    }
}
