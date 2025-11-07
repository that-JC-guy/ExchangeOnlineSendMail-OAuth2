# OAuth 2.0 Setup Guide for Exchange Online Email

This guide walks you through setting up OAuth 2.0 authentication for sending emails via Exchange Online using the `Send-ExchangeEmail.ps1` script.

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Azure AD App Registration](#azure-ad-app-registration)
3. [API Permissions Configuration](#api-permissions-configuration)
4. [Authentication Methods](#authentication-methods)
   - 4a. [Client Secret Creation](#client-secret-creation)
   - 4b. [Certificate-Based Authentication (Recommended)](#certificate-based-authentication-recommended)
5. [Finding Your IDs](#finding-your-ids)
6. [Testing OAuth Authentication](#testing-oauth-authentication)
7. [Troubleshooting](#troubleshooting)

---

## Prerequisites

- **Microsoft 365 Tenant**: You need admin access to an M365 tenant
- **Azure AD Admin Rights**: Required to register applications
- **PowerShell 5.1 or later**: With MSAL.PS module (auto-installed by script)
- **Sender Email**: Must be a valid mailbox in your M365 tenant

---

## Azure AD App Registration

### Step 1: Navigate to Azure Portal

1. Go to [Azure Portal](https://portal.azure.com)
2. Sign in with your M365 admin account
3. Navigate to **Azure Active Directory** (or **Microsoft Entra ID**)
4. Select **App registrations** from the left menu
5. Click **+ New registration**

### Step 2: Register Your Application

Fill in the registration form:

- **Name**: `Exchange Email Sender` (or your preferred name)
- **Supported account types**:
  - Select "Accounts in this organizational directory only (Single tenant)"
- **Redirect URI**:
  - Leave blank for now (not needed for client credentials flow)
  - If using Device Code Flow, add: `http://localhost`
- Click **Register**

### Step 3: Note Your Application IDs

After registration, you'll see the Overview page. **Save these values**:

- **Application (client) ID**: `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`
- **Directory (tenant) ID**: `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`

---

## API Permissions Configuration

### Step 4: Add Microsoft Graph Permissions

1. In your app registration, select **API permissions** from the left menu
2. Click **+ Add a permission**
3. Select **Microsoft Graph**
4. Choose **Application permissions** (not Delegated)
5. Search for and add the following permission:
   - **Mail.Send** - Send mail as any user

6. Click **Add permissions**

### Step 5: Grant Admin Consent

**Important**: Application permissions require admin consent.

1. Click **Grant admin consent for [Your Organization]**
2. Confirm by clicking **Yes**
3. Verify the status shows green checkmarks

**Permission Summary**:
```
API / Permissions name          Type           Admin Consent
Microsoft Graph
├─ Mail.Send                    Application    ✓ Granted
```

---

## Authentication Methods

You can authenticate with Azure AD using either a **Client Secret** (simpler) or a **Certificate** (more secure and recommended for production).

### Client Secret Creation

#### Step 6a: Create a Client Secret

1. In your app registration, select **Certificates & secrets**
2. Under **Client secrets**, click **+ New client secret**
3. Add a description: `Email Script Secret`
4. Select an expiration period:
   - **Recommended**: 6 months or 1 year
   - **Maximum**: 24 months
5. Click **Add**

#### Step 6b: Save the Secret Value

**CRITICAL**: Copy the secret **Value** immediately. You cannot view it again!

- **Secret Value** (copy this): `xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`
- **Secret ID** (you don't need this)

Store this securely - treat it like a password.

---

### Certificate-Based Authentication (Recommended)

Certificate-based authentication is **more secure** than client secrets and is recommended for production environments.

#### Benefits of Certificate Authentication

- **More Secure**: Private key never leaves your system
- **Longer Validity**: Certificates can be valid for years (vs 24 months max for secrets)
- **No Secret Rotation**: Less maintenance overhead
- **Compliance**: Required in many regulated industries
- **Better Audit Trail**: Certificate usage is easier to track

#### Step 7: Create a Self-Signed Certificate

**Option A: PowerShell (Windows)**

```powershell
# Create a self-signed certificate
$cert = New-SelfSignedCertificate `
    -Subject "CN=EmailSenderApp" `
    -CertStoreLocation "Cert:\CurrentUser\My" `
    -KeyExportPolicy Exportable `
    -KeySpec Signature `
    -KeyLength 2048 `
    -KeyAlgorithm RSA `
    -HashAlgorithm SHA256 `
    -NotAfter (Get-Date).AddYears(2)

# Note the thumbprint
$cert.Thumbprint
# Example output: A1B2C3D4E5F6789012345678901234567890ABCD

# Export certificate without private key (for Azure AD)
$certPath = "C:\Certs\EmailSenderApp.cer"
Export-Certificate -Cert $cert -FilePath $certPath

# Export certificate with private key (for local use) - SECURE THIS FILE!
$certPfxPath = "C:\Certs\EmailSenderApp.pfx"
$certPassword = ConvertTo-SecureString -String "YourSecurePassword123!" -Force -AsPlainText
Export-PfxCertificate -Cert $cert -FilePath $certPfxPath -Password $certPassword
```

**Option B: OpenSSL (Linux/Mac)**

```bash
# Create private key
openssl genrsa -out emailapp.key 2048

# Create certificate signing request
openssl req -new -key emailapp.key -out emailapp.csr -subj "/CN=EmailSenderApp"

# Create self-signed certificate (valid for 2 years)
openssl x509 -req -days 730 -in emailapp.csr -signkey emailapp.key -out emailapp.crt

# Create PFX file (for PowerShell use)
openssl pkcs12 -export -out emailapp.pfx -inkey emailapp.key -in emailapp.crt -passout pass:YourSecurePassword123!

# View certificate details
openssl x509 -in emailapp.crt -text -noout
```

#### Step 8: Upload Certificate to Azure AD

1. In your app registration, go to **Certificates & secrets**
2. Click on the **Certificates** tab
3. Click **Upload certificate**
4. Select the **.cer** file (NOT the .pfx file - Azure only needs the public key)
5. Add a description: "Email Sender Certificate"
6. Click **Add**

**Important**: You uploaded the public key (.cer) to Azure AD. Keep the private key (.pfx) secure on your system.

#### Step 9: Verify Certificate Installation

```powershell
# View certificate in Windows Certificate Store
Get-ChildItem Cert:\CurrentUser\My | Where-Object {$_.Subject -like "*EmailSenderApp*"}

# Check certificate details
$cert = Get-ChildItem Cert:\CurrentUser\My\A1B2C3D4E5F6... # Use your thumbprint
$cert | Format-List Subject, Thumbprint, NotAfter, HasPrivateKey

# Verify HasPrivateKey is True
```

#### Step 10: Secure Your Certificate Files

**For .pfx files (contains private key)**:

```powershell
# Store in a secure location
$securePath = "C:\SecureCerts"
New-Item -Path $securePath -ItemType Directory -Force

# Set restrictive permissions (Windows)
$acl = Get-Acl $securePath
$acl.SetAccessRuleProtection($true, $false)
$accessRule = New-Object System.Security.AccessControl.FileSystemAccessRule(
    $env:USERNAME, "FullControl", "Allow"
)
$acl.SetAccessRule($accessRule)
Set-Acl $securePath $acl

# Move certificate
Move-Item "C:\Certs\EmailSenderApp.pfx" $securePath
```

**Best Practices**:
- Never commit .pfx files to source control
- Use Azure Key Vault for production environments
- Restrict file system permissions
- Consider using HSM (Hardware Security Module) for enterprise deployments

---

## Finding Your IDs

### Tenant ID
**Method 1**: Azure Portal
- Azure AD > Overview > Tenant ID

**Method 2**: PowerShell
```powershell
Get-AzureADTenantDetail | Select-Object ObjectId
```

**Method 3**: Azure AD Domain
- Your tenant ID is often visible in URLs: `https://portal.azure.com/[tenant-id]`

### Client ID
- Found in App Registration > Overview > Application (client) ID

### Verify Your Email Address
```powershell
# Verify the sender email exists in your tenant
Get-Mailbox -Identity "sender@contoso.com"
```

---

## Testing OAuth Authentication

### Test 1: Client Credentials Flow (Secret)

Create a test script:

```powershell
# OAuth-Secret-Test.ps1

$tenantId = "your-tenant-id"
$clientId = "your-client-id"
$clientSecret = "your-client-secret"
$senderEmail = "sender@contoso.com"

.\Send-ExchangeEmail.ps1 `
    -From $senderEmail `
    -To "test@example.com" `
    -Subject "OAuth Test - Client Secret" `
    -Body "This is a test email sent using OAuth 2.0 with client secret." `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -ClientSecret $clientSecret
```

Run the script:
```powershell
.\OAuth-Secret-Test.ps1
```

### Test 2: Certificate Authentication (Thumbprint)

Using a certificate from Windows Certificate Store:

```powershell
# OAuth-Cert-Thumbprint-Test.ps1

$tenantId = "your-tenant-id"
$clientId = "your-client-id"
$certThumbprint = "A1B2C3D4E5F6789012345678901234567890ABCD"  # Your certificate thumbprint
$senderEmail = "sender@contoso.com"

.\Send-ExchangeEmail.ps1 `
    -From $senderEmail `
    -To "test@example.com" `
    -Subject "OAuth Test - Certificate (Thumbprint)" `
    -Body "This is a test email sent using OAuth 2.0 with certificate authentication." `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -CertificateThumbprint $certThumbprint
```

### Test 3: Certificate Authentication (File Path)

Using a certificate file (.pfx):

```powershell
# OAuth-Cert-File-Test.ps1

$tenantId = "your-tenant-id"
$clientId = "your-client-id"
$certPath = "C:\SecureCerts\EmailSenderApp.pfx"
$certPassword = ConvertTo-SecureString "YourSecurePassword123!" -AsPlainText -Force
$senderEmail = "sender@contoso.com"

.\Send-ExchangeEmail.ps1 `
    -From $senderEmail `
    -To "test@example.com" `
    -Subject "OAuth Test - Certificate (File)" `
    -Body "This is a test email sent using OAuth 2.0 with certificate file." `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -CertificatePath $certPath `
    -CertificatePassword $certPassword
```

### Test 4: Device Code Flow

```powershell
# OAuth-DeviceCode-Test.ps1

$tenantId = "your-tenant-id"
$clientId = "your-client-id"
$senderEmail = "sender@contoso.com"

.\Send-ExchangeEmail.ps1 `
    -From $senderEmail `
    -To "test@example.com" `
    -Subject "OAuth Test - Device Code" `
    -Body "This is a test email sent using OAuth 2.0 with device code flow." `
    -UseOAuth `
    -TenantId $tenantId `
    -ClientId $clientId `
    -UseDeviceCode
```

When you run this:
1. You'll see a code and URL
2. Visit the URL in a browser
3. Enter the code
4. Sign in with your M365 account
5. The script will continue after authentication

---

## Troubleshooting

### Common Issues and Solutions

#### Issue 1: "Insufficient privileges to complete the operation"

**Cause**: Admin consent not granted for API permissions

**Solution**:
1. Go to Azure AD > App registrations > Your app
2. Click API permissions
3. Click "Grant admin consent for [Organization]"
4. Wait a few minutes for propagation

#### Issue 2: "AADSTS7000215: Invalid client secret provided"

**Cause**: The client secret is incorrect, expired, or not copied correctly

**Solution**:
1. Create a new client secret in Azure Portal
2. Copy the new value immediately
3. Update your script with the new secret

#### Issue 3: "AADSTS700016: Application not found"

**Cause**: The Client ID is incorrect

**Solution**:
1. Verify the Client ID in Azure Portal
2. Ensure there are no extra spaces or characters
3. Check you're using Application (client) ID, not Object ID

#### Issue 4: "AADSTS90002: Tenant not found"

**Cause**: The Tenant ID is incorrect

**Solution**:
1. Verify your Tenant ID in Azure AD > Overview
2. You can also use your tenant domain: `contoso.onmicrosoft.com`

#### Issue 5: "User not found" when sending email

**Cause**: The sender email doesn't exist or doesn't have a mailbox

**Solution**:
```powershell
# Verify the mailbox exists
Get-Mailbox -Identity "sender@contoso.com"

# Check if it's a valid mail-enabled user
Get-MailUser -Identity "sender@contoso.com"
```

#### Issue 6: MSAL.PS module installation fails

**Cause**: PowerShell Gallery access or permissions issue

**Solution**:
```powershell
# Install manually
Install-Module -Name MSAL.PS -Scope CurrentUser -Force -AllowClobber

# If that fails, use an elevated PowerShell session
Start-Process powershell -Verb RunAs
Install-Module -Name MSAL.PS -Scope AllUsers -Force
```

#### Issue 7: "Mail.Send" permission not available

**Cause**: You might be looking at Delegated permissions instead of Application permissions

**Solution**:
1. In API permissions, click "Add a permission"
2. Select **Microsoft Graph**
3. Choose **Application permissions** (NOT Delegated)
4. Search for "Mail.Send"

#### Issue 8: "Certificate with thumbprint 'XXX' not found"

**Cause**: Certificate not in CurrentUser\My or LocalMachine\My store

**Solution**:
```powershell
# List all certificates in personal stores
Get-ChildItem Cert:\CurrentUser\My | Format-List Subject, Thumbprint
Get-ChildItem Cert:\LocalMachine\My | Format-List Subject, Thumbprint

# Import certificate if needed
$certPath = "C:\Certs\EmailSenderApp.pfx"
$certPassword = ConvertTo-SecureString "YourPassword" -AsPlainText -Force
Import-PfxCertificate -FilePath $certPath -CertStoreLocation Cert:\CurrentUser\My -Password $certPassword
```

#### Issue 9: "Cannot find an overload for X509Certificate2"

**Cause**: Certificate file doesn't exist or password is incorrect

**Solution**:
```powershell
# Verify file exists
Test-Path "C:\SecureCerts\EmailSenderApp.pfx"

# Test certificate password
$certPath = "C:\SecureCerts\EmailSenderApp.pfx"
$certPassword = ConvertTo-SecureString "YourPassword" -AsPlainText -Force
$cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($certPath, $certPassword)
$cert | Format-List Subject, Thumbprint, NotAfter
```

#### Issue 10: "AADSTS700027: Client assertion contains an invalid signature"

**Cause**: Certificate mismatch between Azure AD and local certificate

**Solution**:
1. Verify the certificate uploaded to Azure AD matches your local certificate
2. Check certificate thumbprint:
```powershell
# Local certificate
$cert = Get-ChildItem Cert:\CurrentUser\My\A1B2C3D4E5F6...
$cert.Thumbprint

# Compare with Azure AD portal: App registrations > Your app > Certificates & secrets > Certificates tab
```
3. Ensure the certificate hasn't expired
4. Re-upload the .cer file to Azure AD if needed

#### Issue 11: "The certificate does not have a private key"

**Cause**: Certificate in store doesn't include private key

**Solution**:
```powershell
# Check if certificate has private key
$cert = Get-ChildItem Cert:\CurrentUser\My\A1B2C3D4E5F6...
$cert.HasPrivateKey  # Should be True

# If False, import the PFX file (which includes private key)
$certPath = "C:\Certs\EmailSenderApp.pfx"
$certPassword = ConvertTo-SecureString "YourPassword" -AsPlainText -Force
Import-PfxCertificate -FilePath $certPath -CertStoreLocation Cert:\CurrentUser\My -Password $certPassword
```

---

## Security Best Practices

### 1. Client Secret Storage

**Never** hardcode secrets in scripts. Use one of these methods:

#### Option A: Environment Variables
```powershell
# Set once
[Environment]::SetEnvironmentVariable("AZURE_CLIENT_SECRET", "your-secret", "User")

# Use in scripts
$clientSecret = $env:AZURE_CLIENT_SECRET
```

#### Option B: Azure Key Vault
```powershell
# Retrieve from Key Vault
$secret = Get-AzKeyVaultSecret -VaultName "MyVault" -Name "EmailClientSecret"
$clientSecret = $secret.SecretValueText
```

#### Option C: Encrypted File
```powershell
# Store once
"your-secret" | ConvertTo-SecureString -AsPlainText -Force | ConvertFrom-SecureString | Out-File "secret.enc"

# Use in scripts
$secureSecret = Get-Content "secret.enc" | ConvertTo-SecureString
$clientSecret = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureSecret)
)
```

### 2. Least Privilege Principle

Only grant the minimum required permissions:
- For sending email only: `Mail.Send`
- Avoid granting `Mail.ReadWrite` or `Mail.ReadWrite.All` unless needed

### 3. Secret Rotation

- Set client secrets to expire in 6-12 months
- Create a reminder to rotate secrets before expiration
- Test new secrets before deleting old ones

### 4. Audit and Monitoring

Enable audit logs to monitor OAuth app usage:
```powershell
# Check recent sign-ins for your app
Get-AzureADAuditSignInLogs -Filter "appId eq 'your-client-id'"
```

---

## Authentication Methods Comparison

| Feature | Basic Auth | OAuth (Secret) | OAuth (Certificate) |
|---------|-----------|----------------|---------------------|
| **Security** | Less secure | More secure | Most secure |
| **MFA Support** | Requires App Passwords | Native support | Native support |
| **Credential Type** | Password | Client Secret | X.509 Certificate |
| **Max Validity** | Indefinite | 24 months | Years (custom) |
| **Rotation Required** | Manual | Every 6-24 months | Every 1-3 years |
| **Private Key Storage** | N/A | In code/config | Never leaves system |
| **Revocation** | Must change password | Revoke app access | Revoke app/delete cert |
| **Audit Trail** | Limited | Comprehensive | Comprehensive |
| **Compliance** | Low | Medium | High |
| **Microsoft Recommendation** | Deprecated | Acceptable | **Recommended** |
| **Setup Complexity** | Simple | Moderate | Advanced |
| **Best For** | Quick testing | Automation | Production/Enterprise |

---

## Additional Resources

- [Microsoft Graph Mail API Documentation](https://learn.microsoft.com/en-us/graph/api/user-sendmail)
- [Azure AD App Registration Guide](https://learn.microsoft.com/en-us/azure/active-directory/develop/quickstart-register-app)
- [MSAL.PS Module](https://github.com/AzureAD/MSAL.PS)
- [OAuth 2.0 Client Credentials Flow](https://learn.microsoft.com/en-us/azure/active-directory/develop/v2-oauth2-client-creds-grant-flow)

---

## Quick Reference Card

### Required Values Checklist

**For OAuth with Client Secret:**
- [ ] Tenant ID: `_________________________`
- [ ] Client ID: `_________________________`
- [ ] Client Secret: `_________________________`
- [ ] Sender Email: `_________________________`

**For OAuth with Certificate:**
- [ ] Tenant ID: `_________________________`
- [ ] Client ID: `_________________________`
- [ ] Certificate Thumbprint: `_________________________`
  *OR*
- [ ] Certificate Path: `_________________________`
- [ ] Certificate Password: `_________________________`
- [ ] Sender Email: `_________________________`

### PowerShell Command Templates

**With Client Secret:**
```powershell
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Your Subject" `
    -Body "Your message" `
    -UseOAuth `
    -TenantId "your-tenant-id" `
    -ClientId "your-client-id" `
    -ClientSecret "your-client-secret"
```

**With Certificate (Thumbprint):**
```powershell
.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Your Subject" `
    -Body "Your message" `
    -UseOAuth `
    -TenantId "your-tenant-id" `
    -ClientId "your-client-id" `
    -CertificateThumbprint "A1B2C3D4E5F6..."
```

**With Certificate (File):**
```powershell
$certPassword = ConvertTo-SecureString "password" -AsPlainText -Force

.\Send-ExchangeEmail.ps1 `
    -From "sender@contoso.com" `
    -To "recipient@example.com" `
    -Subject "Your Subject" `
    -Body "Your message" `
    -UseOAuth `
    -TenantId "your-tenant-id" `
    -ClientId "your-client-id" `
    -CertificatePath "C:\Certs\app.pfx" `
    -CertificatePassword $certPassword
```

---

**Last Updated**: 2025-11-07
