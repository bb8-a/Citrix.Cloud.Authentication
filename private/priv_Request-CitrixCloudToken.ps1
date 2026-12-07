function Request-CitrixCloudToken
{
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param
    (
        [Parameter(Mandatory)]
        [string]$BaseUri,
        [Parameter(Mandatory)]
        [string]$CustomerId,
        [Parameter(Mandatory)]
        [pscredential]$Credential,
        [Parameter(Mandatory)]
        [int]$TimeoutSec
    )
    begin
    {
        $uri = '{0}/cctrustoauth2/{1}/tokens/clients' -f $BaseUri.TrimEnd('/'), [uri]::EscapeDataString($CustomerId)
        $body = @{
            grant_type = 'client_credentials'
            client_id = $Credential.UserName
            client_secret = $Credential.GetNetworkCredential().Password
        }
    }
    process
    {
        try
        {
            $response = Invoke-RestMethod -Uri $uri -Method Post -Body $body -ContentType 'application/x-www-form-urlencoded' -Headers @{ Accept = 'application/json' } -TimeoutSec $TimeoutSec -Verbose:$false -errorAction Stop
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
        finally
        {
            $body.client_secret = $null
        }
        if (-not $response.access_token)
        {
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new('The token response did not contain an access_token.'),'CitrixCloudNoAccessToken',[System.Management.Automation.ErrorCategory]::InvalidResult,$uri))
        }
        $lifetime = 3600
        if ($response.expires_in -and [int]::TryParse([string]$response.expires_in, [ref]$null))
        {
            $lifetime = [int]$response.expires_in
        }
        [pscustomobject]@{
            Token = ConvertTo-SecureString -String $response.access_token -AsPlainText -Force
            ExpiresUtc = [DateTime]::UtcNow.AddSeconds([Math]::Max($lifetime - $script:TokenExpirySkewSeconds, 0))
        }
    }
}