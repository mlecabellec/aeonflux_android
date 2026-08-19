# SettingDao Report

*Package*: `com.aeonflux.app.core.database.daos`

## Purpose
`SettingDao` provides a simple key‑value store for application‑wide configuration settings using the `SettingEntity` table.

## Methods
| Signature | Return | Description |
|---|---|---|
| `List<SettingEntity> getAllSettings()` | `List<SettingEntity>` | Retrieves every setting row.
| `LiveData<List<SettingEntity>> getAllSettingsLiveData()` | `LiveData` | Observable version for UI.
| `SettingEntity getSetting(String key)` | `SettingEntity` | Returns the setting value for a given key.
| `void insertSetting(SettingEntity setting)` | `void` | Inserts or REPLACES a setting row.
| `void deleteSetting(SettingEntity setting)` | `void` | Deletes the provided entity.
| `void deleteSetting(String key)` | `void` | Deletes the setting by its primary‑key `key`.

## Observations
* The table uses ``key`` as a primary column, so each setting is unique.
* Both synchronous and `LiveData` read methods are provided, enabling UI components to watch for changes.
* Write operations use `OnConflictStrategy.REPLACE` guaranteeing idempotent upserts.
