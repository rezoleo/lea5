# Secrets

Secrets live in Vault (`https://vault.rezoleo.fr`) and reach Lea5 as environment variables.

| Variable                                                                               | Purpose                                  |
|----------------------------------------------------------------------------------------|------------------------------------------|
| `SSO_ID`                                                                               | Zitadel OIDC client ID                   |
| `SSO_LEA5_PAT`                                                                         | Zitadel token for user search and sync   |
| `SECRET_KEY_BASE`                                                                      | Signs cookies. Production only           |
| `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`, `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` | Encrypt Wi-Fi passwords. Production only |

## Development

Optional, only for the real SSO: run `VAULT_ADDR=https://vault.rezoleo.fr vault login -method=oidc -path=zitadel` once.
`config/environments/development.rb` reads `secret/services/lea5/development` at boot, and falls back to nothing without
a valid token.
