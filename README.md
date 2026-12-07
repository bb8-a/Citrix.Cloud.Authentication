# Citrix.Cloud.Authentication

A cross-platform PowerShell module for authenticating to the [Citrix Cloud REST APIs](https://developer-docs.citrix.com/us/en/citrix-cloud/citrix-cloud-api-overview/get-started-with-citrix-cloud-apis.html) using a service principal (OAuth 2.0 client credentials).

It handles the sign-in and token lifecycle once, so that other scripts and Citrix.Cloud component modules (such as `citrix.cloud`, `citrix.daas` and `citrix.monitor.service`) can make authorized Citrix Cloud API calls without each one reimplementing authentication.

> Not affiliated with or endorsed by Cloud Software Group or Citrix.

## Features

- Authenticates with a Citrix Cloud service principal (Client ID and Client Secret)
- Takes credentials as a `PSCredential`, so secrets are never passed as plain-text parameters
- Keeps the bearer token as a `SecureString`, never in global variables and never on disk
- Shares one session across every Citrix.Cloud component module and every runspace in the PowerShell process
- Session survives `Import-Module -Force`, so reloading a module during development does not sign you out
- Tracks token expiry and can refresh automatically (opt-in)
- Supports the default Citrix Cloud API host and the Japan region, plus a custom base URI
- Supports `-WhatIf` and `-Confirm` on `Connect-CitrixCloud`
- Runs on Windows PowerShell 5.1 and on PowerShell 7 (Windows, macOS and Linux)

## Requirements

- Windows PowerShell 5.1, or PowerShell 7.0 or later
- A Citrix Cloud account with a service principal (Client ID and Secret) and your Customer ID

To create a service principal, sign in to Citrix Cloud and go to **Identity and Access Management > API Access**. The secret is only shown once, so store it in a secret manager such as [Microsoft.PowerShell.SecretManagement](https://learn.microsoft.com/powershell/utility-modules/secretmanagement/overview).

`Microsoft.PowerShell.SecretManagement` and `Microsoft.PowerShell.SecretStore` are recommended but not required. When the module is imported it checks for them and prints a warning with install instructions if either is missing. It never installs anything automatically.

```powershell
Install-Module -Name Microsoft.PowerShell.SecretManagement, Microsoft.PowerShell.SecretStore -Scope CurrentUser
```

## Installation

Clone the repository and import the module:

```powershell
git clone https://github.com/bb8-a/Citrix.Cloud.Authentication.git
Import-Module .\Citrix.Cloud.Authentication\Citrix.Cloud.Authentication.psd1
```

To make it available in every session, copy the folder into one of the paths listed in `$env:PSModulePath`.

### Execution policy and downloaded files

If you downloaded the module (a zip file or a browser download), Windows marks every file as coming from the internet. With the `RemoteSigned` or `AllSigned` execution policy, importing it then fails with an error like `The file ... is not digitally signed. You cannot run this script on the current system.` Unblock the files first, including the `.psd1` and everything in `public\` and `private\`:

```powershell
Get-ChildItem .\Citrix.Cloud.Authentication -Recurse -File | Unblock-File
Import-Module .\Citrix.Cloud.Authentication\Citrix.Cloud.Authentication.psd1 -Force
```

If the import still fails, check which policy is in effect:

```powershell
Get-ExecutionPolicy -List
```

- Use `RemoteSigned` for your own account if nothing is enforcing a policy: `Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned`. `Unrestricted` is not needed and still prompts for downloaded files.
- If `MachinePolicy` or `UserPolicy` is set, Group Policy is enforcing it and `Set-ExecutionPolicy` cannot override it, even as an administrator. Ask your administrators to allow the module path, or sign the module files with a code-signing certificate that your machine trusts.
- Cloning the repository with `git clone` does not add the internet mark, so unblocking is only needed for downloaded copies.

## Quick start

```powershell
Import-Module Citrix.Cloud.Authentication

# UserName = Client ID, Password = Client Secret
$cred = Get-Credential -Message 'Citrix Cloud Client ID and Secret'

Connect-CitrixCloud -CustomerId 'your-customer-id' -Credential $cred -Verbose

# Check the session (the token is never shown)
Get-CitrixCloudSession

# ...make Citrix Cloud API calls...

Disconnect-CitrixCloud
```

### Using a secret manager

```powershell
$cred = [pscredential]::new((Get-Secret -Name CitrixClientId -AsPlainText), (Get-Secret -Name CitrixClientSecret))
Connect-CitrixCloud -CustomerId 'your-customer-id' -Credential $cred -EnableAutoRefresh
```

## Cmdlets

| Cmdlet | Description |
| --- | --- |
| `Connect-CitrixCloud` | Requests a bearer token for your Citrix Cloud customer and stores the session. |
| `Disconnect-CitrixCloud` | Disposes the token and removes the session for every module in the process. |
| `Get-CitrixAuthHeader` | Returns the request headers (`Authorization`, `Citrix-CustomerId`, `Accept`) for the active session. Refreshes an expired token when auto-refresh is enabled. |
| `Get-CitrixCloudSession` | Returns non-secret session details: `CustomerId`, `BaseUri`, `ExpiresUtc`, `IsExpired` and `AutoRefresh`. |

Use `Get-Help Connect-CitrixCloud -Full` for parameters and examples.

## Using the session from other modules

Component modules do not read the session directly. They declare this module as a dependency and ask it for headers and the API host.

In the component module's manifest (`.psd1`):

```powershell
RequiredModules = @('Citrix.Cloud.Authentication')
```

In the component module's functions:

```powershell
$headers = Get-CitrixAuthHeader
$base = (Get-CitrixCloudSession).BaseUri

Invoke-RestMethod -Uri "$base/<api-path>" -Headers $headers -ErrorAction Stop
```

`Get-CitrixAuthHeader` throws a clear error if you are not connected or the token has expired, so callers do not need their own checks. Because the storage is hidden behind these two cmdlets, it can change without touching the component modules.

## Repository layout

```
Citrix.Cloud.Authentication/
  Citrix.Cloud.Authentication.psd1
  Citrix.Cloud.Authentication.psm1
  public/
    func_Connect-CitrixCloud.ps1
    func_Disconnect-CitrixCloud.ps1
    func_Get-CitrixAuthHeader.ps1
    func_Get-CitrixCloudSession.ps1
  private/
    priv_Request-CitrixCloudToken.ps1
    priv_Get-CitrixCloudSessionState.ps1
    priv_Set-CitrixCloudSessionState.ps1
```

Files in `public/` named `func_<Name>.ps1` are exported. Files in `private/` named `priv_<Name>.ps1` are internal helpers.

## Verbose logging

All cmdlets write verbose output with `-Verbose`, in the format:

```
timestamp,OperationId,Level,Message
```

Levels are `Information`, `Success` and `Error`. Tokens and secrets are never written to the verbose stream.

## Security notes

- Prefer retrieving secrets from a secret manager rather than typing them into scripts or your shell history.
- The bearer token is held in memory as a `SecureString` and is never written to disk. On Windows it is encrypted in memory with DPAPI. On macOS and Linux, .NET does not encrypt `SecureString` in memory. It prevents accidental exposure in logs and output, but it is not protection against memory inspection, core dumps, swap, or a user with root or debugger access to the process.
- `Get-CitrixAuthHeader` converts the token to plain text only at the moment the header is built. Pass the result straight to `Invoke-RestMethod`, and never log, print or store it.
- `-EnableAutoRefresh` keeps the service principal credential in memory for the life of the session. Avoid it on shared or untrusted hosts.
- The session is shared by every Citrix.Cloud module and every runspace in the PowerShell process. Any code running in the same process can read it, so module separation is not a security boundary. Disconnecting in one place disconnects everywhere.
- `Disconnect-CitrixCloud` clears local state only. The token remains valid on the Citrix Cloud side until it expires.
- If a service principal is restricted to specific network locations in Citrix Cloud, a token request from another IP address will be rejected.

## License

Released under the [MIT License](LICENSE).
