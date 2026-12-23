/*
 * [CS-0010] [CS-0020] [CS-0030] [CS-0040.14] [CS-0040.15] Quality, Security & Play Compliance.
 * Reference: FR-20260809-001 / TSK-20260809-001.1 / TSK-20261223-001 - Hardened Embedded WebView.
 */
package com.aeonflux.app.ui;

import android.content.Intent;
import android.graphics.Bitmap;
import android.net.Uri;
import android.os.Bundle;
import android.view.MenuItem;
import android.view.View;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.ProgressBar;
import android.widget.Toast;

import androidx.activity.OnBackPressedCallback;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.ActionBar;
import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.widget.Toolbar;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import com.aeonflux.app.R;

import java.util.Locale;
import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * [TSK-20260809-001.1] [TSK-20261223-001] Embedded WebView activity to display article web pages
 * with strict http/https URL scheme validation, disabled file/content access, edge-to-edge insets,
 * and predictive-back OnBackPressedDispatcher support.
 */
public class WebViewActivity extends AppCompatActivity {

    private static final Logger LOGGER = Logger.getLogger(WebViewActivity.class.getName());

    public static final String EXTRA_URL = "extra_url";
    public static final String EXTRA_TITLE = "extra_title";

    private WebView webView;
    private ProgressBar progressBar;
    private String articleUrl = "";
    private String articleTitle = "";

    /**
     * [CS-0040.14.1] [TSK-20261223-001] Validates that a URL strictly uses the http or https scheme.
     *
     * @param url Candidate URL string.
     * @return true if non-null, non-empty, and starting with http:// or https://.
     */
    public static boolean isSafeWebUrl(@Nullable String url) {
        if (url == null) {
            return false;
        }
        String trimmed = url.trim();
        if (trimmed.isEmpty()) {
            return false;
        }
        String lower = trimmed.toLowerCase(Locale.US);
        return lower.startsWith("https://") || lower.startsWith("http://");
    }

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        LOGGER.info("[TSK-20260809-001.1] Initializing WebViewActivity.");

        try {
            setContentView(R.layout.activity_web_view);
            applyEdgeToEdgeInsets();

            Toolbar toolbar = findViewById(R.id.toolbar_webview);
            setSupportActionBar(toolbar);

            ActionBar actionBar = getSupportActionBar();
            if (actionBar != null) {
                actionBar.setDisplayHomeAsUpEnabled(true);
                actionBar.setDisplayShowHomeEnabled(true);
            }

            progressBar = findViewById(R.id.progress_webview);
            webView = findViewById(R.id.webview_content);

            Intent intent = getIntent();
            if (intent != null) {
                String rawUrl = intent.getStringExtra(EXTRA_URL);
                String rawTitle = intent.getStringExtra(EXTRA_TITLE);
                articleUrl = rawUrl != null ? rawUrl.trim() : "";
                articleTitle = rawTitle != null ? rawTitle : getString(R.string.title_web_view);
            }

            if (actionBar != null) {
                actionBar.setTitle(articleTitle);
            }

            setupWebView();
            registerBackNavigation();

            if (isSafeWebUrl(articleUrl)) {
                LOGGER.fine("[TSK-20261223-001] Loading validated URL in WebView: " + articleUrl);
                webView.loadUrl(articleUrl);
            } else {
                LOGGER.warning("[TSK-20261223-001] Blocked non-HTTP(S) or empty URL in WebViewActivity: " + articleUrl);
                Toast.makeText(this, R.string.error_invalid_article_url, Toast.LENGTH_SHORT).show();
            }

        } catch (Exception e) {
            LOGGER.log(Level.SEVERE, "[TSK-20260809-001.1] Error during WebViewActivity initialization.", e);
            Toast.makeText(this, R.string.error_load_web_view, Toast.LENGTH_SHORT).show();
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

    /* [CS-0040.15] [TSK-20261223-001] Register OnBackPressedDispatcher callback for predictive back */
    private void registerBackNavigation() {
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                if (webView != null && webView.canGoBack()) {
                    webView.goBack();
                } else {
                    setEnabled(false);
                    getOnBackPressedDispatcher().onBackPressed();
                }
            }
        });
    }

    private void setupWebView() {
        try {
            WebSettings settings = webView.getSettings();
            settings.setJavaScriptEnabled(true);
            settings.setDomStorageEnabled(true);
            settings.setAllowFileAccess(false);
            settings.setAllowContentAccess(false);
            settings.setBuiltInZoomControls(true);
            settings.setDisplayZoomControls(false);

            webView.setWebViewClient(new WebViewClient() {
                @Override
                public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                    Uri targetUri = request != null ? request.getUrl() : null;
                    String targetUrl = targetUri != null ? targetUri.toString() : "";
                    if (!isSafeWebUrl(targetUrl)) {
                        LOGGER.warning("[TSK-20261223-001] Blocked unsafe WebView navigation scheme: " + targetUrl);
                        return true;
                    }
                    return false;
                }

                @Override
                public void onPageStarted(WebView view, String url, Bitmap favicon) {
                    super.onPageStarted(view, url, favicon);
                    if (progressBar != null) {
                        progressBar.setVisibility(View.VISIBLE);
                    }
                }

                @Override
                public void onPageFinished(WebView view, String url) {
                    super.onPageFinished(view, url);
                    if (progressBar != null) {
                        progressBar.setVisibility(View.GONE);
                    }
                }

                @Override
                public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
                    super.onReceivedError(view, request, error);
                    LOGGER.warning("[TSK-20260809-001.1] WebView loading error: " + (error != null ? error.getDescription() : "unknown"));
                }
            });

            webView.setWebChromeClient(new WebChromeClient() {
                @Override
                public void onProgressChanged(WebView view, int newProgress) {
                    if (progressBar != null) {
                        progressBar.setProgress(newProgress);
                        if (newProgress == 100) {
                            progressBar.setVisibility(View.GONE);
                        } else {
                            progressBar.setVisibility(View.VISIBLE);
                        }
                    }
                }
            });
        } catch (Exception e) {
            LOGGER.log(Level.SEVERE, "[TSK-20260809-001.1] Exception configuring WebView settings.", e);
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
        if (webView != null) {
            try {
                webView.stopLoading();
                webView.destroy();
            } catch (Exception e) {
                LOGGER.log(Level.FINE, "[TSK-20261223-001] Exception destroying WebView", e);
            }
        }
        super.onDestroy();
    }
}
