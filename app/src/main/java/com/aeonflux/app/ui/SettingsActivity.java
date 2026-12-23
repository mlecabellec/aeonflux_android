/*
 * [CS-0010] [CS-0020] [CS-0030] [CS-0040.15] [CS-0040.17] Quality Standards & Settings Compliance.
 * Reference: REQ-00070 / TSK-20260805-001 / TSK-20261223-001 - Functional SettingsActivity.
 */
package com.aeonflux.app.ui;

import android.content.Intent;
import android.os.Bundle;
import android.view.MenuItem;
import android.view.View;
import android.webkit.CookieManager;
import android.webkit.WebStorage;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.Spinner;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.ActionBar;
import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.widget.Toolbar;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.work.Constraints;
import androidx.work.ExistingPeriodicWorkPolicy;
import androidx.work.NetworkType;
import androidx.work.OneTimeWorkRequest;
import androidx.work.PeriodicWorkRequest;
import androidx.work.WorkManager;

import com.aeonflux.app.R;
import com.aeonflux.app.core.database.DatabaseService;
import com.aeonflux.app.core.fetch.RssFetchWorker;

import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;
import java.util.logging.Level;
import java.util.logging.Logger;

import javax.inject.Inject;

import dagger.hilt.android.AndroidEntryPoint;

/**
 * [TSK-20260805-001] [TSK-20261223-001] Interactive settings activity allowing users to configure
 * background RSS refresh intervals, trigger manual synchronization, purge WebView cache/cookies,
 * and open the About &amp; Open Source Licenses view.
 */
@AndroidEntryPoint
public class SettingsActivity extends AppCompatActivity {

    private static final Logger LOGGER = Logger.getLogger(SettingsActivity.class.getName());

    public static final String SETTING_AUTO_REFRESH_MINUTES = "auto_refresh_minutes";
    public static final String PERIODIC_SYNC_WORK_NAME = "aeonflux_periodic_rss_sync";
    public static final int DEFAULT_REFRESH_MINUTES = 60;
    public static final int[] REFRESH_INTERVAL_OPTIONS = {15, 30, 60, 120, 360};

    private final ExecutorService settingsExecutor = new ThreadPoolExecutor(
        1,
        1,
        0L,
        TimeUnit.MILLISECONDS,
        new ArrayBlockingQueue<>(8),
        new ThreadPoolExecutor.DiscardOldestPolicy()
    );

    @Inject
    DatabaseService databaseService;

    private Spinner refreshSpinner;
    private boolean spinnerInitialized = false;

    /**
     * [CS-0030.1] [TSK-20261223-001] Parses and clamps a persisted refresh interval string to a valid
     * option from REFRESH_INTERVAL_OPTIONS.
     *
     * @param rawValue Persisted string value (may be null or invalid).
     * @return Valid refresh interval in minutes (minimum 15).
     */
    public static int resolveRefreshIntervalMinutes(@Nullable String rawValue) {
        if (rawValue == null || rawValue.trim().isEmpty()) {
            return DEFAULT_REFRESH_MINUTES;
        }
        try {
            int parsed = Integer.parseInt(rawValue.trim());
            for (int option : REFRESH_INTERVAL_OPTIONS) {
                if (option == parsed) {
                    return option;
                }
            }
            return DEFAULT_REFRESH_MINUTES;
        } catch (NumberFormatException e) {
            return DEFAULT_REFRESH_MINUTES;
        }
    }

    /**
     * [TSK-20261223-001] Maps a refresh interval in minutes to its index in REFRESH_INTERVAL_OPTIONS.
     *
     * @param minutes Refresh interval in minutes.
     * @return Zero-based option index (defaults to the 60-minute index).
     */
    public static int indexForRefreshMinutes(int minutes) {
        for (int i = 0; i < REFRESH_INTERVAL_OPTIONS.length; i++) {
            if (REFRESH_INTERVAL_OPTIONS[i] == minutes) {
                return i;
            }
        }
        return 2; // 60 minutes default
    }

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        LOGGER.info("[TSK-20261223-001] Initializing SettingsActivity.");

        try {
            setContentView(R.layout.activity_settings);
            applyEdgeToEdgeInsets();

            Toolbar toolbar = findViewById(R.id.toolbar_settings);
            setSupportActionBar(toolbar);
            ActionBar actionBar = getSupportActionBar();
            if (actionBar != null) {
                actionBar.setTitle(R.string.title_settings);
                actionBar.setDisplayHomeAsUpEnabled(true);
                actionBar.setDisplayShowHomeEnabled(true);
            }

            setupRefreshIntervalSpinner();
            setupActionButtons();
        } catch (Exception e) {
            LOGGER.log(Level.SEVERE, "[TSK-20261223-001] Failed to initialize SettingsActivity.", e);
            finish();
        }
    }

    /* [CS-0040.15] [TSK-20261223-001] Apply system bar WindowInsets padding for Android 15/16 edge-to-edge */
    private void applyEdgeToEdgeInsets() {
        View rootView = findViewById(android.R.id.content);
        if (rootView != null) {
            ViewCompat.setOnApplyWindowInsetsListener(rootView, (view, windowInsets) -> {
                Insets bars = windowInsets.getInsets(WindowInsetsCompat.Type.systemBars());
                view.setPadding(bars.left, bars.top, bars.right, bars.bottom);
                return WindowInsetsCompat.CONSUMED;
            });
        }
    }

    private void setupRefreshIntervalSpinner() {
        refreshSpinner = findViewById(R.id.spinner_refresh_interval);
        String[] labels = new String[REFRESH_INTERVAL_OPTIONS.length];
        for (int i = 0; i < REFRESH_INTERVAL_OPTIONS.length; i++) {
            labels[i] = REFRESH_INTERVAL_OPTIONS[i] + " min";
        }

        ArrayAdapter<String> adapter = new ArrayAdapter<>(
            this,
            android.R.layout.simple_spinner_item,
            labels
        );
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        refreshSpinner.setAdapter(adapter);

        settingsExecutor.execute(() -> {
            int savedMinutes = DEFAULT_REFRESH_MINUTES;
            try {
                if (databaseService != null) {
                    String raw = databaseService.getSetting(SETTING_AUTO_REFRESH_MINUTES);
                    savedMinutes = resolveRefreshIntervalMinutes(raw);
                }
            } catch (Exception e) {
                LOGGER.log(Level.WARNING, "[TSK-20261223-001] Could not read auto_refresh_minutes setting.", e);
            }
            int selectedIndex = indexForRefreshMinutes(savedMinutes);
            runOnUiThread(() -> {
                if (!isFinishing() && refreshSpinner != null) {
                    refreshSpinner.setSelection(selectedIndex, false);
                    spinnerInitialized = true;
                }
            });
        });

        refreshSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                if (!spinnerInitialized || position < 0 || position >= REFRESH_INTERVAL_OPTIONS.length) {
                    return;
                }
                int chosenMinutes = REFRESH_INTERVAL_OPTIONS[position];
                persistAndScheduleRefreshInterval(chosenMinutes);
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {
                // No action required
            }
        });
    }

    private void persistAndScheduleRefreshInterval(int intervalMinutes) {
        settingsExecutor.execute(() -> {
            try {
                if (databaseService != null) {
                    databaseService.setSetting(SETTING_AUTO_REFRESH_MINUTES, String.valueOf(intervalMinutes));
                }
                Constraints constraints = new Constraints.Builder()
                    .setRequiredNetworkType(NetworkType.CONNECTED)
                    .build();
                PeriodicWorkRequest periodicWork = new PeriodicWorkRequest.Builder(
                    RssFetchWorker.class,
                    intervalMinutes,
                    TimeUnit.MINUTES
                )
                    .setConstraints(constraints)
                    .build();
                WorkManager.getInstance(getApplicationContext()).enqueueUniquePeriodicWork(
                    PERIODIC_SYNC_WORK_NAME,
                    ExistingPeriodicWorkPolicy.UPDATE,
                    periodicWork
                );
                LOGGER.info("[TSK-20261223-001] Scheduled periodic RSS sync every " + intervalMinutes + " min.");
                runOnUiThread(() -> {
                    if (!isFinishing()) {
                        Toast.makeText(
                            SettingsActivity.this,
                            getString(R.string.toast_refresh_interval_saved, intervalMinutes),
                            Toast.LENGTH_SHORT
                        ).show();
                    }
                });
            } catch (Exception e) {
                LOGGER.log(Level.WARNING, "[TSK-20261223-001] Failed to update refresh interval.", e);
            }
        });
    }

    private void setupActionButtons() {
        Button syncNowButton = findViewById(R.id.btn_settings_sync_now);
        if (syncNowButton != null) {
            syncNowButton.setOnClickListener(v -> {
                try {
                    OneTimeWorkRequest fetchRequest = new OneTimeWorkRequest.Builder(RssFetchWorker.class).build();
                    WorkManager.getInstance(getApplicationContext()).enqueue(fetchRequest);
                    Toast.makeText(this, R.string.toast_sync_triggered, Toast.LENGTH_SHORT).show();
                } catch (Exception e) {
                    LOGGER.log(Level.WARNING, "[TSK-20261223-001] Failed to enqueue manual RSS sync.", e);
                }
            });
        }

        Button clearCacheButton = findViewById(R.id.btn_settings_clear_cache);
        if (clearCacheButton != null) {
            clearCacheButton.setOnClickListener(v -> {
                try {
                    CookieManager cookieManager = CookieManager.getInstance();
                    cookieManager.removeAllCookies(null);
                    cookieManager.flush();
                    WebStorage.getInstance().deleteAllData();
                    Toast.makeText(this, R.string.toast_web_cache_cleared, Toast.LENGTH_SHORT).show();
                    LOGGER.info("[TSK-20261223-001] Purged WebView cookies and web storage.");
                } catch (Exception e) {
                    LOGGER.log(Level.WARNING, "[TSK-20261223-001] Non-fatal error purging WebView storage.", e);
                }
            });
        }

        Button aboutButton = findViewById(R.id.btn_settings_about);
        if (aboutButton != null) {
            aboutButton.setOnClickListener(v -> startActivity(new Intent(this, AboutActivity.class)));
        }
    }

    @Override
    public boolean onOptionsItemSelected(@NonNull MenuItem item) {
        if (item.getItemId() == android.R.id.home) {
            finish();
            return true;
        }
        return super.onOptionsItemSelected(item);
    }

    @Override
    protected void onDestroy() {
        settingsExecutor.shutdown();
        super.onDestroy();
    }
}
