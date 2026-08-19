# MainActivity

**Intent**: Serves as the primary entry point UI, presenting a list of articles and a navigation drawer for source selection, import/export, settings, and other commands.

**Lifecycle Management**:
- `onCreate`: Sets content view, initializes toolbar, drawer, swipe refresh, RecyclerView, ExpandableListView, and registers UI event listeners.
- No explicit `onStart`/`onResume` overrides; relies on LiveData observers to update UI when the activity becomes visible.

**Key Methods**:
- `setupArticleList()`: Configures article RecyclerView and clicks handling, launches `ItemViewActivity` with article extras.
- `observeArticles()`: Subscribes to `LiveData<List<ArticleEntity>>` from `DatabaseService` (all articles or filtered by source).
- `applySortAndFilterAndSetArticles()`: Sorts and filters articles based on user‑selected options.
- `setupSourceTree()`: Binds the `ExpandableListView` with `SourceTreeAdapter`, observes source unread counts, and handles source selection.
- `setupGestures()`: Enables swipe‑to‑mark‑read and item removal via `ItemTouchHelper`.
- `triggerBackgroundFetch()`: Enqueues `RssFetchWorker` to refresh feeds.
- Drawer command handlers (`btn_add_source`, `btn_import_opml`, etc.) start corresponding activities.

**UI Bindings / ViewBinding**:
- Uses classic `findViewById` (no generated ViewBinding).
- Toolbar, DrawerLayout, SwipeRefreshLayout, RecyclerView, ExpandableListView, TextView (`quickSummaryText`).

**Interaction with ViewModels / Services**:
- Directly injects `DatabaseService` via Hilt (`@Inject`).
- Observes `LiveData` provided by `DatabaseService` (acts as a repository layer). No separate Android Architecture ViewModel is present.

**Navigation Flow**:
- Article click → `ItemViewActivity` (extras: article ID, title, summary, URL, author, timestamps, read flag).
- Drawer selections → `AddSourceActivity`, `ImportOpmlActivity`, `ExportOpmlActivity`, `SettingsActivity`, `AboutActivity`.
- Options menu → refresh, settings, about, sorting, label grouping toggles.
