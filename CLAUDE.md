# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a PowerShell-based email sending solution for Exchange Online with dual authentication support. It provides a production-ready script with comprehensive documentation, examples, and testing utilities.

## Core Architecture

### Authentication Flow Decision Tree

The main script (`Send-ExchangeEmail.ps1`) uses PowerShell parameter sets to handle two distinct authentication paths:

1. **BasicAuth Parameter Set**: Uses `System.Net.Mail.SmtpClient` with `NetworkCredential`
   - Connects directly to smtp.office365.com:587 via SMTP
   - Supports credential prompting, stored credentials, or App Passwords
   - Used for simple scenarios or when OAuth setup isn't available

2. **OAuth Parameter Set**: Uses Microsoft Graph API (`/users/{from}/sendMail` endpoint)
   - Does NOT use SMTP when OAuth is enabled (important architectural decision)
   - Requires MSAL.PS module for token acquisition
   - Supports two OAuth flows:
     - Client Credentials Flow: Non-interactive, requires ClientSecret
     - Device Code Flow: Interactive, requires user to authenticate via browser

**Critical Implementation Detail**: OAuth mode bypasses SMTP entirely and uses Graph API because .NET's `System.Net.Mail.SmtpClient` doesn't support XOAUTH2. This means attachments, recipients, and message formatting are handled differently in OAuth mode (JSON payload vs SMTP protocol).

### Key Functions in Send-ExchangeEmail.ps1

- `Get-OAuthAccessToken`: Handles MSAL token acquisition with module installation check
- `Send-EmailWithOAuth`: Constructs Graph API JSON payload and calls sendMail endpoint

## Testing and Validation

### Running Tests

```powershell
# Interactive testing with menu-driven interface
.\Test-EmailSetup.ps1 -Interactive

# Quick test with Basic Auth
.\Test-EmailSetup.ps1 -TestEmail "your@email.com"

# Test OAuth flow
.\Test-EmailSetup.ps1 -UseOAuth -TestEmail "your@email.com"
```

The test script validates:
- PowerShell version (5.1+ required)
- Network connectivity to smtp.office365.com:587
- Script file existence
- Sends actual test email with timestamp and diagnostic info

### Configuration Setup

```powershell
# Create local config from template
Copy-Item config-template.ps1 config.ps1

# Edit config.ps1 with your values, then use helper functions
. .\config.ps1
Test-EmailConfiguration  # Validates settings
Send-QuickEmail -To "user@example.com" -Subject "Test" -Body "Hello"
```

## Common Development Commands

### Send Basic Email
```powershell
.\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "recipient@example.com" -Subject "Test" -Body "Hello"
```

### Send with OAuth (Client Credentials)
```powershell
.\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "recipient@example.com" `
    -Subject "Test" -Body "Hello" -UseOAuth `
    -TenantId "tenant-id" -ClientId "client-id" -ClientSecret "secret"
```

### Send with Attachments
```powershell
.\Send-ExchangeEmail.ps1 -From "sender@contoso.com" -To "recipient@example.com" `
    -Subject "Report" -Body "See attached" `
    -Attachments "C:\path\to\file.pdf", "C:\path\to\data.xlsx"
```

### Enable SMTP AUTH for Mailbox
```powershell
Connect-ExchangeOnline
Set-CASMailbox -Identity "user@contoso.com" -SmtpClientAuthenticationDisabled $false
```

## OAuth 2.0 Setup Requirements

Before OAuth can work, these Azure AD steps must be completed:

1. **App Registration**: Create app in Azure AD portal
2. **API Permissions**: Add `Mail.Send` (Application permission, not Delegated)
3. **Admin Consent**: Grant tenant-wide consent
4. **Client Secret**: Create and securely store

**Required Permission**: `Mail.Send` (Application) - allows sending as any user
**Graph API Endpoint**: `https://graph.microsoft.com/v1.0/users/{userPrincipalName}/sendMail`

See `OAuth-Setup-Guide.md` for detailed step-by-step instructions.

## File Structure Purpose

- **Send-ExchangeEmail.ps1**: Main script with dual auth modes (357 lines)
- **Examples.ps1**: 11 commented-out examples covering all use cases (308 lines)
- **Test-EmailSetup.ps1**: Interactive testing and validation utility (309 lines)
- **config-template.ps1**: Configuration template with helper functions (293 lines)
- **OAuth-Setup-Guide.md**: Complete Azure AD setup walkthrough (374 lines)
- **README.md**: User-facing documentation (425 lines)
- **.gitignore**: Protects config.ps1, credential.xml, and .claude/ from commits

## Important Constraints and Limitations

### Exchange Online Rate Limits
- 10,000 recipients/day (E1/E3/E5)
- 5,000 recipients/day (Plan 1)
- 30 messages/minute recipient rate limit
- Add `Start-Sleep -Seconds 2` between bulk sends

### Attachment Limits
- SMTP mode: Standard SMTP limits
- OAuth mode (Graph API): 150 MB total per email

### Authentication Compatibility
- Basic Auth is being deprecated by Microsoft (still works as of 2025)
- MFA accounts require App Passwords for Basic Auth
- OAuth is Microsoft's recommended approach

## Modifying the Scripts

### Adding New Parameters to Send-ExchangeEmail.ps1

When adding parameters, maintain the parameter set structure:
```powershell
[Parameter(Mandatory = $false, ParameterSetName = 'BasicAuth')]
# or
[Parameter(Mandatory = $false, ParameterSetName = 'OAuth')]
# or
[Parameter(Mandatory = $false)]  # Available in both sets
```

### Adding OAuth Features

OAuth mode uses Graph API, so additions require:
1. Modifying the `$emailMessage` hashtable in `Send-EmailWithOAuth`
2. Converting to JSON with `ConvertTo-Json -Depth 10`
3. Referencing [Graph API sendMail documentation](https://learn.microsoft.com/en-us/graph/api/user-sendmail)

### Adding Basic Auth Features

Basic Auth uses .NET `System.Net.Mail` namespace:
- `MailMessage` object for message construction
- `SmtpClient` object for sending
- Must dispose both objects in `finally` block

## Security Considerations

**Never commit these to git**:
- config.ps1 (contains credentials/secrets)
- credential.xml (encrypted PSCredential)
- *.enc files (encrypted secrets)

**Secure credential storage options** (in order of security):
1. Azure Key Vault (enterprise)
2. Windows Credential Manager (CredentialManager module)
3. Encrypted XML (Export-Clixml)
4. Environment variables (for CI/CD)

## Troubleshooting Common Issues

### "Authentication Failed" with Basic Auth
- Run: `Get-CASMailbox -Identity "user@contoso.com" | Format-List SmtpClientAuthenticationDisabled`
- Should be `False` to allow SMTP AUTH

### "Insufficient privileges" with OAuth
- Admin consent not granted in Azure AD
- Wait 5-10 minutes after granting consent for propagation
- Verify `Mail.Send` is Application permission, not Delegated

### MSAL.PS Module Issues
- Script auto-installs MSAL.PS module on first OAuth use
- If auto-install fails: `Install-Module -Name MSAL.PS -Scope CurrentUser -Force`

### Attachment Errors
- Paths must be absolute, not relative
- Validate with: `Test-Path "C:\full\path\to\file.pdf"`
- Files are base64-encoded for Graph API (OAuth mode)

## PowerShell Version Requirements

- **Minimum**: PowerShell 5.1
- **Recommended**: Windows PowerShell 5.1 (not PowerShell 7)
- Some .NET Framework dependencies may have issues in PowerShell 7

## Reference Documentation

- OAuth-Setup-Guide.md: Azure AD configuration
- Examples.ps1: All usage patterns
- README.md: User documentation
- Microsoft Graph sendMail API: https://learn.microsoft.com/en-us/graph/api/user-sendmail
