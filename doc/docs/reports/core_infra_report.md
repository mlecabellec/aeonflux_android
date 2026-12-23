# Core Infrastructure Report (core/database)

## Summary
- **Description**: Central Room database configuration and service layer providing dependency‑injected access to the persistence layer.
- **Key Classes**: `AppDatabase`, `DatabaseModule`, `DatabaseService`, model helpers `SourceWithUnreadCount`, `SourceGroupDTO`.
- **Primary Responsibility**: Initialise the SQLite database, expose DAOs via Hilt, manage migrations, seed default data, and coordinate CRUD operations with observer callbacks.

## Technical Detail
### AppDatabase
- Annotated with `@Database(entities = {...}, version = 4, exportSchema = true)` (schema exported to `app/schemas/.../4.json`).
- Lists all entity classes (sources, articles, keywords, labels, cross‑refs, properties, secrets, settings).
- Provides abstract DAO accessor methods for each DAO.
- Defines migration `MIGRATION_3_4` adding a `label` column to the `sources` table.
- Supplies a `SEED_CALLBACK` that inserts default settings and label records on first creation (executed on a background thread).

### DatabaseModule
- Hilt `@Module` installed in `SingletonComponent`.
- Provides a singleton `AppDatabase` built with `Room.databaseBuilder` using the application context, attaching the seed callback and explicit migrations (`fallbackToDestructiveMigration()` was removed in `368e381` for `[CS-0040.16]`).
- Supplies singleton DAO instances (`SourceDao`, `ArticleDao`, etc.) and the `CryptographyManager`.
- Supplies a `DatabaseService` which aggregates the DAOs and crypto manager for higher‑level business logic.

### DatabaseService
- Singleton service injected with `AppDatabase` and `CryptographyManager`.
- Maintains a thread‑safe map of `OnEntityChangeListener` observers for CRUD lifecycle events.
- Offers helper methods to run arbitrary code in a Room transaction (`runInTransaction`).
- Implements CRUD wrappers for sources and articles (insert, update, delete, query) that delegate to DAOs and fire observer callbacks.
- Exposes LiveData streams for all sources, sources with unread counts, and articles per source.
- Provides asynchronous read‑status updates using a single‑thread executor.
- Handles encrypted source secrets via `SourceSecretEntity` through the DAO layer (not shown here but part of the service).

### Model Helpers
- `SourceWithUnreadCount` (in `models` package) is a POJO representing a source together with a computed count of unread articles, used by a Room view query.
- `SourceGroupDTO` aggregates a list of sources sharing a common label/category, facilitating UI grouping.

## Diagrams (PlantUML)
```plantuml
@startuml
package "Database Layer" {
  class AppDatabase {
    +SourceDao sourceDao()
    +ArticleDao articleDao()
    +PropertyDao propertyDao()
    +... 
  }
  class DatabaseModule {
    +AppDatabase provideAppDatabase(Context)
    +SourceDao provideSourceDao(AppDatabase)
    +... 
  }
  class DatabaseService {
    -AppDatabase appDatabase
    -CryptographyManager cryptoManager
    +void insertSource(SourceEntity)
    +LiveData<List<SourceEntity>> getAllSourcesLiveData()
    +void registerListener(Class<T>, OnEntityChangeListener<T>)
  }
}
DatabaseModule --> AppDatabase : provides
AppDatabase --> SourceDao : creates
AppDatabase --> ArticleDao : creates
DatabaseService --> AppDatabase : uses
DatabaseService --> CryptographyManager : uses
@enduml
```