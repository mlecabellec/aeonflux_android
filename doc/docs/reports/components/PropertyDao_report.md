# PropertyDao Report

*Package*: `com.aeonflux.app.core.database.daos`

## Purpose
`PropertyDao` implements an Entity‑Attribute‑Value (EAV) store for dynamic key/value pairs attached to any other entity (e.g., sources, articles). It provides flexible metadata without schema changes.

## Methods
| Signature | Return | Description |
|---|---|---|
| `List<PropertyEntity> getPropertiesForEntity(String entityType, String entityId)` | `List<PropertyEntity>` | Retrieves every property for a given `(entityType, entityId)` combination.
| `PropertyEntity getProperty(String entityType, String entityId, String key)` | `PropertyEntity` | Fetches a single property by its key.
| `void insertProperty(PropertyEntity property)` | `void` | Inserts or REPLACES a single property.
| `void insertProperties(List<PropertyEntity> properties)` | `void` | Bulk upsert of properties.
| `void updateProperty(PropertyEntity property)` | `void` | Updates an existing property row.
| `void deleteProperty(PropertyEntity property)` | `void` | Deletes the supplied property entity.
| `void deleteProperty(String entityType, String entityId, String key)` | `void` | Deletes a specific property by its composite key.
| `void deleteAllPropertiesForEntity(String entityType, String entityId)` | `void` | Clears all properties belonging to the given entity.

## Observations
* The DAO operates purely on the `properties` table; there is no `LiveData` variant because the store is intended for infrequent configuration data.
* All write operations use `OnConflictStrategy.REPLACE`, making upserts safe and idempotent.
