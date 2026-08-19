# SecretDao Report

*Package*: `com.aeonflux.app.core.database.daos`

## Purpose
`SecretDao` provides access to encrypted secrets associated with a source (e.g., API tokens, passwords). Secrets are stored in the `source_secrets` table as `SourceSecretEntity` objects.

## Methods
| Signature | Return | Description |
|---|---|---|
| `List<SourceSecretEntity> getSecretsForSource(String sourceId)` | `List<SourceSecretEntity>` | Retrieves all secret rows belonging to a given source.
| `SourceSecretEntity getSecret(String sourceId, String secretKey)` | `SourceSecretEntity` | Fetches a single secret by its key within a source.
| `void insertSecret(SourceSecretEntity secret)` | `void` | Inserts or REPLACES a secret (Room will handle encryption at higher layers).
| `void deleteSecret(SourceSecretEntity secret)` | `void` | Deletes the supplied secret entity.
| `void deleteSecret(String sourceId, String secretKey)` | `void` | Direct delete of a secret by composite key.
| `void deleteAllSecretsForSource(String sourceId)` | `void` | Removes all secrets for the specified source (useful on source removal).

## Observations
* No `LiveData` variants – secrets are rarely observed in UI; they are accessed on demand by the `CryptographyManager`.
* All write operations use `OnConflictStrategy.REPLACE`, making upserts safe.
