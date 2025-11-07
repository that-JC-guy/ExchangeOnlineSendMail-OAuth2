<#
.SYNOPSIS
    Sends email via Exchange Online SMTP server with authentication.

.DESCRIPTION
    This script sends email through Exchange Online SMTP (smtp.office365.com) using
    either Basic Authentication (username/password) or OAuth 2.0. Supports To, CC, BCC
    recipients and file attachments.

.PARAMETER From
    Email address of the sender (must be authenticated M365 user)

.PARAMETER To
    Array of recipient email addresses

.PARAMETER CC
    Array of CC recipient email addresses (optional)

.PARAMETER BCC
    Array of BCC recipient email addresses (optional)

.PARAMETER Subject
    Email subject line

.PARAMETER Body
    Email body content

.PARAMETER Attachments
    Array of file paths to attach to the email (optional)

.PARAMETER IsBodyHtml
    Switch to indicate if body is HTML formatted

.PARAMETER SmtpServer
    SMTP server address (defaults to smtp.office365.com)

.PARAMETER Port
    SMTP port (defaults to 587 for TLS)

.PARAMETER Credential
    PSCredential object for Basic Authentication. If not provided and UseOAuth is not set, will prompt for credentials.

.PARAMETER UseOAuth
    Switch to use OAuth 2.0 authentication instead of Basic Auth

.PARAMETER TenantId
    Azure AD Tenant ID (required when using OAuth)

.PARAMETER ClientId
    Azure AD Application (Client) ID (required when using OAuth)

.PARAMETER ClientSecret
    Azure AD Application Client Secret (required when using OAuth with client credentials flow)

.PARAMETER CertificateThumbprint
    Certificate thumbprint for certificate-based OAuth authentication (from local certificate store)

.PARAMETER CertificatePath
    Path to certificate file (.pfx or .cer) for certificate-based OAuth authentication

.PARAMETER CertificatePassword
    Password for certificate file (if using .pfx with password protection)

.PARAMETER UseDeviceCode
    Switch to use device code flow instead of client credentials (interactive OAuth)

.EXAMPLE
    .\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "recipient@example.com" -Subject "Test" -Body "Hello World"

.EXAMPLE
    .\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "user1@example.com" -CC "manager@example.com" -Subject "Report" -Body "See attached" -Attachments "C:\Reports\monthly.pdf"

.EXAMPLE
    # Using OAuth 2.0 with Client Credentials (Secret)
    .\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "recipient@example.com" -Subject "OAuth Test" -Body "Sent via OAuth" -UseOAuth -TenantId "your-tenant-id" -ClientId "your-client-id" -ClientSecret "your-secret"

.EXAMPLE
    # Using OAuth 2.0 with Certificate (Thumbprint)
    .\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "recipient@example.com" -Subject "OAuth Cert Test" -Body "Sent via OAuth with Certificate" -UseOAuth -TenantId "your-tenant-id" -ClientId "your-client-id" -CertificateThumbprint "A1B2C3D4E5F6..."

.EXAMPLE
    # Using OAuth 2.0 with Certificate File
    .\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "recipient@example.com" -Subject "Test" -Body "Hello" -UseOAuth -TenantId "your-tenant-id" -ClientId "your-client-id" -CertificatePath "C:\Certs\app-cert.pfx" -CertificatePassword (ConvertTo-SecureString "certpass" -AsPlainText -Force)

.EXAMPLE
    # Using OAuth 2.0 with Device Code Flow (interactive)
    .\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "recipient@example.com" -Subject "Test" -Body "Hello" -UseOAuth -TenantId "your-tenant-id" -ClientId "your-client-id" -UseDeviceCode
#>

[CmdletBinding(DefaultParameterSetName = 'BasicAuth')]
param(
    [Parameter(Mandatory = $true)]
    [string]$From,

    [Parameter(Mandatory = $true)]
    [string[]]$To,

    [Parameter(Mandatory = $false)]
    [string[]]$CC,

    [Parameter(Mandatory = $false)]
    [string[]]$BCC,

    [Parameter(Mandatory = $true)]
    [string]$Subject,

    [Parameter(Mandatory = $true)]
    [string]$Body,

    [Parameter(Mandatory = $false)]
    [string[]]$Attachments,

    [Parameter(Mandatory = $false)]
    [switch]$IsBodyHtml,

    [Parameter(Mandatory = $false)]
    [string]$SmtpServer = "smtp.office365.com",

    [Parameter(Mandatory = $false)]
    [int]$Port = 587,

    [Parameter(Mandatory = $false, ParameterSetName = 'BasicAuth')]
    [System.Management.Automation.PSCredential]$Credential,

    [Parameter(Mandatory = $false, ParameterSetName = 'OAuth')]
    [switch]$UseOAuth,

    [Parameter(Mandatory = $true, ParameterSetName = 'OAuth')]
    [string]$TenantId,

    [Parameter(Mandatory = $true, ParameterSetName = 'OAuth')]
    [string]$ClientId,

    [Parameter(Mandatory = $false, ParameterSetName = 'OAuth')]
    [string]$ClientSecret,

    [Parameter(Mandatory = $false, ParameterSetName = 'OAuth')]
    [string]$CertificateThumbprint,

    [Parameter(Mandatory = $false, ParameterSetName = 'OAuth')]
    [string]$CertificatePath,

    [Parameter(Mandatory = $false, ParameterSetName = 'OAuth')]
    [System.Security.SecureString]$CertificatePassword,

    [Parameter(Mandatory = $false, ParameterSetName = 'OAuth')]
    [switch]$UseDeviceCode
)

function Get-OAuthAccessToken {
    param(
        [string]$TenantId,
        [string]$ClientId,
        [string]$ClientSecret,
        [string]$CertificateThumbprint,
        [string]$CertificatePath,
        [System.Security.SecureString]$CertificatePassword,
        [bool]$UseDeviceCode
    )

    try {
        # Check if MSAL.PS module is available
        if (-not (Get-Module -ListAvailable -Name MSAL.PS)) {
            Write-Host "Installing MSAL.PS module..." -ForegroundColor Yellow
            Install-Module -Name MSAL.PS -Scope CurrentUser -Force -AllowClobber
        }

        Import-Module MSAL.PS -ErrorAction Stop

        $scopes = @("https://outlook.office365.com/.default")

        if ($UseDeviceCode) {
            # Device Code Flow (interactive)
            Write-Host "Initiating device code authentication..." -ForegroundColor Cyan
            $token = Get-MsalToken -ClientId $ClientId -TenantId $TenantId -Scopes $scopes -DeviceCode
        } elseif ($CertificateThumbprint) {
            # Certificate-based authentication using thumbprint
            Write-Host "Using certificate-based authentication (thumbprint)..." -ForegroundColor Cyan

            # Get certificate from store
            $cert = Get-ChildItem -Path Cert:\CurrentUser\My\$CertificateThumbprint -ErrorAction SilentlyContinue
            if (-not $cert) {
                $cert = Get-ChildItem -Path Cert:\LocalMachine\My\$CertificateThumbprint -ErrorAction SilentlyContinue
            }

            if (-not $cert) {
                throw "Certificate with thumbprint '$CertificateThumbprint' not found in CurrentUser\My or LocalMachine\My"
            }

            Write-Host "  Certificate found: $($cert.Subject)" -ForegroundColor Gray
            $token = Get-MsalToken -ClientId $ClientId -TenantId $TenantId -ClientCertificate $cert -Scopes $scopes
        } elseif ($CertificatePath) {
            # Certificate-based authentication using file
            Write-Host "Using certificate-based authentication (file)..." -ForegroundColor Cyan

            if (-not (Test-Path $CertificatePath)) {
                throw "Certificate file not found: $CertificatePath"
            }

            # Load certificate from file
            if ($CertificatePassword) {
                $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($CertificatePath, $CertificatePassword)
            } else {
                $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($CertificatePath)
            }

            Write-Host "  Certificate loaded: $($cert.Subject)" -ForegroundColor Gray
            $token = Get-MsalToken -ClientId $ClientId -TenantId $TenantId -ClientCertificate $cert -Scopes $scopes
        } else {
            # Client Credentials Flow with Secret
            Write-Host "Using client secret authentication..." -ForegroundColor Cyan
            $secureSecret = ConvertTo-SecureString $ClientSecret -AsPlainText -Force
            $token = Get-MsalToken -ClientId $ClientId -TenantId $TenantId -ClientSecret $secureSecret -Scopes $scopes
        }

        return $token.AccessToken
    } catch {
        Write-Host "Error obtaining OAuth token: $($_.Exception.Message)" -ForegroundColor Red
        throw
    }
}

function Send-EmailWithOAuth {
    param(
        [string]$AccessToken,
        [string]$From,
        [string[]]$To,
        [string[]]$CC,
        [string[]]$BCC,
        [string]$Subject,
        [string]$Body,
        [string[]]$Attachments,
        [bool]$IsBodyHtml,
        [string]$SmtpServer,
        [int]$Port
    )

    # For OAuth SMTP, we need to use MailKit or implement XOAUTH2
    # Since .NET's SmtpClient doesn't support OAuth, we'll use Microsoft Graph API as alternative
    Write-Host "Note: Using Microsoft Graph API to send email (OAuth doesn't work with standard SMTP client)" -ForegroundColor Yellow

    try {
        # Construct the email message for Graph API
        $emailMessage = @{
            message = @{
                subject = $Subject
                body = @{
                    contentType = if ($IsBodyHtml) { "HTML" } else { "Text" }
                    content = $Body
                }
                toRecipients = @($To | ForEach-Object { @{ emailAddress = @{ address = $_ } } })
            }
            saveToSentItems = $true
        }

        # Add CC recipients
        if ($CC) {
            $emailMessage.message.ccRecipients = @($CC | ForEach-Object { @{ emailAddress = @{ address = $_ } } })
        }

        # Add BCC recipients
        if ($BCC) {
            $emailMessage.message.bccRecipients = @($BCC | ForEach-Object { @{ emailAddress = @{ address = $_ } } })
        }

        # Add attachments
        if ($Attachments) {
            $emailMessage.message.attachments = @()
            foreach ($attachmentPath in $Attachments) {
                if (Test-Path $attachmentPath) {
                    $fileBytes = [System.IO.File]::ReadAllBytes($attachmentPath)
                    $fileBase64 = [Convert]::ToBase64String($fileBytes)
                    $fileName = Split-Path $attachmentPath -Leaf

                    $emailMessage.message.attachments += @{
                        "@odata.type" = "#microsoft.graph.fileAttachment"
                        name = $fileName
                        contentBytes = $fileBase64
                    }
                }
            }
        }

        $body = $emailMessage | ConvertTo-Json -Depth 10

        $headers = @{
            Authorization = "Bearer $AccessToken"
            "Content-Type" = "application/json"
        }

        $graphUrl = "https://graph.microsoft.com/v1.0/users/$From/sendMail"

        Invoke-RestMethod -Uri $graphUrl -Method Post -Headers $headers -Body $body

    } catch {
        throw
    }
}

try {
    # Validate attachment files exist
    if ($Attachments) {
        foreach ($attachment in $Attachments) {
            if (-not (Test-Path $attachment)) {
                throw "Attachment file not found: $attachment"
            }
        }
    }

    if ($UseOAuth) {
        # OAuth 2.0 Authentication Flow
        Write-Host "Using OAuth 2.0 authentication..." -ForegroundColor Cyan

        # Validate that at least one authentication method is provided
        $authMethodCount = 0
        if ($ClientSecret) { $authMethodCount++ }
        if ($CertificateThumbprint) { $authMethodCount++ }
        if ($CertificatePath) { $authMethodCount++ }
        if ($UseDeviceCode) { $authMethodCount++ }

        if ($authMethodCount -eq 0) {
            throw "When using OAuth, you must provide one of: -ClientSecret, -CertificateThumbprint, -CertificatePath, or -UseDeviceCode"
        }

        if ($authMethodCount -gt 1) {
            throw "Please provide only ONE OAuth authentication method: -ClientSecret, -CertificateThumbprint, -CertificatePath, or -UseDeviceCode"
        }

        $accessToken = Get-OAuthAccessToken -TenantId $TenantId -ClientId $ClientId -ClientSecret $ClientSecret `
            -CertificateThumbprint $CertificateThumbprint -CertificatePath $CertificatePath `
            -CertificatePassword $CertificatePassword -UseDeviceCode:$UseDeviceCode

        Write-Host "Sending email via Microsoft Graph API..." -ForegroundColor Yellow
        Write-Host "  From: $From" -ForegroundColor Gray
        Write-Host "  To: $($To -join ', ')" -ForegroundColor Gray
        if ($CC) { Write-Host "  CC: $($CC -join ', ')" -ForegroundColor Gray }
        if ($BCC) { Write-Host "  BCC: $($BCC -join ', ')" -ForegroundColor Gray }
        Write-Host "  Subject: $Subject" -ForegroundColor Gray
        if ($Attachments) { Write-Host "  Attachments: $($Attachments.Count) file(s)" -ForegroundColor Gray }

        Send-EmailWithOAuth -AccessToken $accessToken -From $From -To $To -CC $CC -BCC $BCC `
            -Subject $Subject -Body $Body -Attachments $Attachments -IsBodyHtml:$IsBodyHtml `
            -SmtpServer $SmtpServer -Port $Port

        Write-Host "Email sent successfully via OAuth!" -ForegroundColor Green

    } else {
        # Basic Authentication Flow
        Write-Host "Using Basic Authentication..." -ForegroundColor Cyan

        # If no credential provided, prompt for it
        if (-not $Credential) {
            Write-Host "Please enter Exchange Online credentials for: $From" -ForegroundColor Cyan
            $Credential = Get-Credential -Message "Enter Exchange Online credentials" -UserName $From
        }

        # Create MailMessage object
        $mailMessage = New-Object System.Net.Mail.MailMessage
        $mailMessage.From = $From
        $mailMessage.Subject = $Subject
        $mailMessage.Body = $Body
        $mailMessage.IsBodyHtml = $IsBodyHtml

        # Add To recipients
        foreach ($recipient in $To) {
            $mailMessage.To.Add($recipient)
        }

        # Add CC recipients if provided
        if ($CC) {
            foreach ($ccRecipient in $CC) {
                $mailMessage.CC.Add($ccRecipient)
            }
        }

        # Add BCC recipients if provided
        if ($BCC) {
            foreach ($bccRecipient in $BCC) {
                $mailMessage.Bcc.Add($bccRecipient)
            }
        }

        # Add attachments if provided
        if ($Attachments) {
            foreach ($attachmentPath in $Attachments) {
                $attachment = New-Object System.Net.Mail.Attachment($attachmentPath)
                $mailMessage.Attachments.Add($attachment)
            }
        }

        # Create SMTP client
        $smtpClient = New-Object System.Net.Mail.SmtpClient($SmtpServer, $Port)
        $smtpClient.EnableSsl = $true
        $smtpClient.Credentials = New-Object System.Net.NetworkCredential(
            $Credential.UserName,
            $Credential.Password
        )

        # Send the email
        Write-Host "Sending email via SMTP..." -ForegroundColor Yellow
        Write-Host "  From: $From" -ForegroundColor Gray
        Write-Host "  To: $($To -join ', ')" -ForegroundColor Gray
        if ($CC) { Write-Host "  CC: $($CC -join ', ')" -ForegroundColor Gray }
        if ($BCC) { Write-Host "  BCC: $($BCC -join ', ')" -ForegroundColor Gray }
        Write-Host "  Subject: $Subject" -ForegroundColor Gray
        if ($Attachments) { Write-Host "  Attachments: $($Attachments.Count) file(s)" -ForegroundColor Gray }

        $smtpClient.Send($mailMessage)

        Write-Host "Email sent successfully!" -ForegroundColor Green
    }

} catch {
    Write-Host "Error sending email: $($_.Exception.Message)" -ForegroundColor Red

    # Provide helpful troubleshooting information
    if ($_.Exception.Message -match "authentication|credentials|certificate") {
        Write-Host "`nTroubleshooting tips:" -ForegroundColor Yellow
        if ($UseOAuth) {
            if ($CertificateThumbprint -or $CertificatePath) {
                Write-Host "  - Verify the certificate is valid and not expired" -ForegroundColor Gray
                Write-Host "  - Ensure the certificate is uploaded to Azure AD app registration" -ForegroundColor Gray
                Write-Host "  - Check that the certificate includes the private key" -ForegroundColor Gray
            } else {
                Write-Host "  - Verify Tenant ID, Client ID, and Client Secret are correct" -ForegroundColor Gray
                Write-Host "  - Ensure admin consent is granted for Mail.Send permission" -ForegroundColor Gray
            }
        } else {
            Write-Host "  - Verify the username and password are correct" -ForegroundColor Gray
            Write-Host "  - Check if the account has SMTP AUTH enabled in Exchange Online" -ForegroundColor Gray
            Write-Host "  - If using MFA, you may need to use an App Password or OAuth" -ForegroundColor Gray
        }
    }

    throw
} finally {
    # Clean up
    if ($mailMessage) {
        $mailMessage.Dispose()
    }
    if ($smtpClient) {
        $smtpClient.Dispose()
    }
}
