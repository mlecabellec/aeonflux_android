/*
 * [CS-0010] [CS-0020] [CS-0030] [CS-0040.14] [CS-0040.15] Quality, Security & Play Compliance.
 * Reference: FR-20260809-003 / TSK-20260809-003.1 / TSK-20261223-001 - About Activity.
 */
package com.aeonflux.app.ui;

import android.os.Bundle;
import android.view.View;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.ProgressBar;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import com.aeonflux.app.R;

import java.util.logging.Level;
import java.util.logging.Logger;

import dagger.hilt.android.AndroidEntryPoint;

/**
 * [TSK-20260809-003.1] [TSK-20261223-001] Activity displaying application overview, privacy commitment,
 * and third-party open-source attributions via a hardened local-only WebView (about.html).
 */
@AndroidEntryPoint
public class AboutActivity extends AppCompatActivity {

    private static final Logger LOGGER = Logger.getLogger(AboutActivity.class.getName());
    private static final String LOCAL_ABOUT_URL = "file:///android_asset/about.html";

    private WebView webView;
    private ProgressBar progressBar;

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        LOGGER.info("[TSK-20260809-003.1] Initializing AboutActivity.");

        try {
            setContentView(R.layout.activity_about);
            applyEdgeToEdgeInsets();

            if (getSupportActionBar() != null) {
                getSupportActionBar().setTitle(R.string.title_about);
                getSupportActionBar().setDisplayHomeAsUpEnabled(true);
            }

            webView = findViewById(R.id.webview_about);
            progressBar = findViewById(R.id.progress_about_loading);

            if (webView != null) {
                WebSettings settings = webView.getSettings();
                settings.setJavaScriptEnabled(false);
                settings.setAllowFileAccess(true);
                settings.setAllowContentAccess(false);
                settings.setDomStorageEnabled(false);

                webView.setWebViewClient(new WebViewClient() {
                    @Override
                    public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                        // [CS-0040.14.2] Prevent arbitrary navigation inside the local About WebView
                        return true;
                    }

                    @Override
                    public void onPageFinished(WebView view, String url) {
                        super.onPageFinished(view, url);
                        if (progressBar != null) {
                            progressBar.setVisibility(View.GONE);
                        }
                    }
                });

                if (progressBar != null) {
                    progressBar.setVisibility(View.VISIBLE);
                }

                LOGGER.fine("[TSK-20260809-003.1] Loading local asset about.html");
                webView.loadUrl(LOCAL_ABOUT_URL);
            }

        } catch (Exception e) {
            LOGGER.log(Level.SEVERE, "[TSK-20260809-003.1] Exception initializing AboutActivity.", e);
            Toast.makeText(this, R.string.error_load_about, Toast.LENGTH_SHORT).show();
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

    @Override
    public boolean onSupportNavigateUp() {
        finish();
        return true;
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
        if (webView != null) {
            try {
                webView.stopLoading();
                webView.destroy();
            } catch (Exception e) {
                LOGGER.log(Level.FINE, "[TSK-20260809-003.1] Exception destroying webView", e);
            }
        }
    }
}
