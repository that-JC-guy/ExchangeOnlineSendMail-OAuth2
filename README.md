# Exchange Online SMTP Email Sender

A comprehensive PowerShell solution for sending emails through Microsoft Exchange Online with support for both Basic Authentication and OAuth 2.0.

## Features

- **Multiple Authentication Methods**
  - Basic Authentication (username/password)
  - OAuth 2.0 with Client Credentials Flow
  - OAuth 2.0 with Device Code Flow (interactive)

- **Full Email Support**
  - To, CC, and BCC recipients
  - HTML and plain text emails
  - Multiple file attachments
  - Custom SMTP server and port configuration

- **Enterprise Ready**
  - Secure credential handling
  - Comprehensive error handling
  - Support for MFA-enabled accounts
  - Azure AD integration

## Quick Start

### 1. Basic Email (Will prompt for credentials)

```powershell
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Test Email" `
    -Body "Hello World"
```

### 2. Email with Attachments

```powershell
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Monthly Report" `
    -Body "Please see attached report." `
    -Attachments "C:\Reports\report.pdf"
```

### 3. Email with CC and BCC

```powershell
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "user1@example.com", "user2@example.com" `
    -CC "manager@contoso.com" `
    -BCC "archive@contoso.com" `
    -Subject "Team Update" `
    -Body "Important team announcement"
```

### 4. OAuth 2.0 Authentication

```powershell
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "OAuth Email" `
    -Body "Sent via OAuth 2.0" `
    -UseOAuth `
    -TenantId "your-tenant-id" `
    -ClientId "your-client-id" `
    -ClientSecret "your-client-secret"
```

## Files

| File | Description |
|------|-------------|
| `Send-ExchangeEmail.ps1` | Main email sending script |
| `Examples.ps1` | 11 different usage examples |
| `OAuth-Setup-Guide.md` | Complete OAuth 2.0 setup instructions |
| `README.md` | This file |

## Prerequisites

### For Basic Authentication

- PowerShell 5.1 or later
- Exchange Online mailbox
- SMTP AUTH enabled for the mailbox
- App Password (if using MFA)

### For OAuth 2.0 Authentication

- PowerShell 5.1 or later
- Azure AD admin access (for app registration)
- MSAL.PS module (auto-installed by script)
- Registered Azure AD application

## Installation

1. Clone or download this repository
2. Navigate to the script directory
3. Review the `Examples.ps1` file for usage scenarios
4. If using OAuth, follow the `OAuth-Setup-Guide.md`

## Authentication Methods

### Basic Authentication

**Pros:**
- Simple setup
- No Azure AD configuration needed
- Works immediately

**Cons:**
- Less secure
- Requires App Password for MFA accounts
- Microsoft is deprecating Basic Auth

**When to use:** Quick testing, personal scripts, non-MFA accounts

### OAuth 2.0 (Recommended)

**Pros:**
- More secure
- Native MFA support
- Better audit trail
- Microsoft recommended approach

**Cons:**
- Requires Azure AD app registration
- More complex initial setup

**When to use:** Production environments, automated systems, MFA-enabled accounts

## Parameters Reference

### Common Parameters

| Parameter | Required | Description |
|-----------|----------|-------------|
| `-From` | Yes | Sender email address |
| `-To` | Yes | Recipient email address(es) |
| `-Subject` | Yes | Email subject |
| `-Body` | Yes | Email body content |
| `-CC` | No | CC recipient(s) |
| `-BCC` | No | BCC recipient(s) |
| `-Attachments` | No | File path(s) to attach |
| `-IsBodyHtml` | No | Treat body as HTML |

### Basic Auth Parameters

| Parameter | Required | Description |
|-----------|----------|-------------|
| `-Credential` | No | PSCredential object (prompts if not provided) |
| `-SmtpServer` | No | SMTP server (default: smtp.office365.com) |
| `-Port` | No | SMTP port (default: 587) |

### OAuth Parameters

| Parameter | Required | Description |
|-----------|----------|-------------|
| `-UseOAuth` | Yes | Enable OAuth authentication |
| `-TenantId` | Yes | Azure AD Tenant ID |
| `-ClientId` | Yes | Azure AD Application ID |
| `-ClientSecret` | No* | Application secret (for client credentials) |
| `-UseDeviceCode` | No* | Use device code flow (interactive) |

\* Either `-ClientSecret` or `-UseDeviceCode` is required when using OAuth

## Examples

### HTML Email

```powershell
$htmlBody = @"
<html>
<body>
    <h1>Welcome!</h1>
    <p>This is an <strong>HTML</strong> email.</p>
</body>
</html>
"@

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "HTML Email" `
    -Body $htmlBody `
    -IsBodyHtml
```

### Multiple Attachments

```powershell
$files = @(
    "C:\Documents\report.pdf",
    "C:\Documents\data.xlsx",
    "C:\Documents\summary.docx"
)

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Documents" `
    -Body "See attached files" `
    -Attachments $files
```

### Stored Credentials

```powershell
# Store once
$cred = Get-Credential
Export-Clixml -Path ".\saved-credential.xml" -InputObject $cred

# Use later
$cred = Import-Clixml -Path ".\saved-credential.xml"
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Test" `
    -Body "Using saved credentials" `
    -Credential $cred
```

## Enabling SMTP AUTH in Exchange Online

If you receive authentication errors with Basic Auth:

### Option 1: Exchange Admin Center

1. Go to [Exchange Admin Center](https://admin.exchange.microsoft.com)
2. Navigate to **Recipients** > **Mailboxes**
3. Select the mailbox
4. Click **Mail flow settings**
5. Enable **Authenticated SMTP**

### Option 2: PowerShell

```powershell
# Connect to Exchange Online
Connect-ExchangeOnline

# Enable SMTP AUTH for a mailbox
Set-CASMailbox -Identity "user@contoso.com" -SmtpClientAuthenticationDisabled $false

# Verify
Get-CASMailbox -Identity "user@contoso.com" | Format-List SmtpClientAuthenticationDisabled
```

### Option 3: Tenant-wide

```powershell
# Enable for all users (be cautious)
Get-CASMailbox -ResultSize Unlimited | Set-CASMailbox -SmtpClientAuthenticationDisabled $false
```

## Using App Passwords (MFA Accounts)

If your account has Multi-Factor Authentication enabled:

1. Go to [https://mysignins.microsoft.com/security-info](https://mysignins.microsoft.com/security-info)
2. Click **+ Add method**
3. Select **App password**
4. Name it "Email Script"
5. Copy the generated password (format: `xxxx-xxxx-xxxx-xxxx`)
6. Use this instead of your regular password

```powershell
$username = "sender@contoso.com"
$appPassword = "xxxx-xxxx-xxxx-xxxx"
$securePassword = ConvertTo-SecureString $appPassword -AsPlainText -Force
$credential = New-Object System.Management.Automation.PSCredential($username, $securePassword)

.\Send-ExchangeEmail.ps1 `
    -From $username `
    -To "recipient@example.com" `
    -Subject "Test" `
    -Body "Sent with App Password" `
    -Credential $credential
```

## OAuth 2.0 Setup

For detailed OAuth setup instructions, see **[OAuth-Setup-Guide.md](OAuth-Setup-Guide.md)**

### Quick OAuth Setup Checklist

1. **Register Azure AD App**
   - Go to [Azure Portal](https://portal.azure.com)
   - Azure AD > App registrations > New registration

2. **Configure API Permissions**
   - Add Microsoft Graph > Application permissions > Mail.Send
   - Grant admin consent

3. **Create Client Secret**
   - Certificates & secrets > New client secret
   - Copy the secret value immediately

4. **Get Your IDs**
   - Tenant ID: Azure AD > Overview
   - Client ID: App registration > Overview

5. **Test**
   ```powershell
   .\Send-ExchangeEmail.ps1 `
       -From "sender@contoso.com" `
       -To "test@example.com" `
       -Subject "OAuth Test" `
       -Body "Testing OAuth" `
       -UseOAuth `
       -TenantId "your-tenant-id" `
       -ClientId "your-client-id" `
       -ClientSecret "your-secret"
   ```

## Troubleshooting

### "Authentication Failed"

**Basic Auth:**
- Verify username and password
- Check if SMTP AUTH is enabled
- Try an App Password if using MFA

**OAuth:**
- Verify Tenant ID, Client ID, and Client Secret
- Ensure admin consent is granted
- Check API permissions are configured correctly

### "Mailbox unavailable"

- Verify the sender email exists: `Get-Mailbox -Identity "sender@contoso.com"`
- Check the mailbox is not disabled
- Ensure the mailbox has an active license

### "Relay Access Denied"

- Enable SMTP AUTH for the mailbox
- Verify you're using authenticated credentials
- Check Exchange Online Protection policies

### "File not found" (Attachments)

- Verify file paths are correct and absolute
- Check file exists: `Test-Path "C:\path\to\file.pdf"`
- Ensure you have read access to the file

### OAuth: "Insufficient privileges"

- Admin consent may not be granted
- Wait a few minutes after granting consent
- Check API permissions include Mail.Send

## Security Best Practices

1. **Never hardcode credentials** in scripts
2. **Use OAuth 2.0** for production environments
3. **Rotate secrets** regularly (every 6-12 months)
4. **Store secrets securely** (Azure Key Vault, encrypted files)
5. **Use App Passwords** for MFA accounts with Basic Auth
6. **Enable audit logging** to monitor email sending
7. **Follow least privilege** - only grant Mail.Send permission

## Rate Limits

Exchange Online has sending limits:

- **Office 365 E1/E3/E5**: 10,000 recipients per day
- **Exchange Online Plan 1**: 5,000 recipients per day
- **Recipient rate limit**: 30 messages per minute

When sending bulk emails, add delays:
```powershell
Start-Sleep -Seconds 2  # Wait 2 seconds between emails
```

## Logging

To add logging to your email sending:

```powershell
$logFile = "C:\Logs\email-log.txt"

try {
    .\Send-ExchangeEmail.ps1 -From "..." -To "..." -Subject "..." -Body "..."
    Add-Content -Path $logFile -Value "$(Get-Date) - Email sent successfully to $To"
} catch {
    Add-Content -Path $logFile -Value "$(Get-Date) - ERROR: $($_.Exception.Message)"
}
```

## Known Limitations

1. **OAuth uses Graph API**: When using OAuth, the script uses Microsoft Graph API instead of SMTP
2. **Attachment size**: Maximum 150 MB total per email via Graph API
3. **Basic Auth deprecation**: Microsoft is gradually deprecating Basic Auth for Exchange Online
4. **PowerShell 7**: Some features may require PowerShell 5.1 (Windows PowerShell)

## Contributing

Feel free to submit issues, fork the repository, and create pull requests for any improvements.

## License

This project is provided as-is for educational and commercial use.

## Support

For issues and questions:
- Review the `OAuth-Setup-Guide.md` for OAuth troubleshooting
- Check the `Examples.ps1` for usage patterns
- Refer to Microsoft documentation for Exchange Online

## Version History

- **v1.0** - Initial release with Basic Auth support
- **v2.0** - Added OAuth 2.0 support and attachment handling
- **v2.1** - Added comprehensive examples and documentation

---

**Author**: Generated for Exchange Online email automation
**Last Updated**: 2025-11-07
