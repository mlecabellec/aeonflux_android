/*
 * [CS-0010] [CS-0020] [CS-0030] [CS-0040.14] Quality & WebView Security Unit Tests.
 * Reference: TSK-20261223-001 - WebView URL Scheme Validation Test Suite.
 */
package com.aeonflux.app.ui;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

/**
 * [TSK-20261223-001] Verifies strict http/https URL scheme enforcement for WebViewActivity
 * and PrivateWebViewActivity per CS-0040.14.1.
 */
public class WebViewUrlValidationTest {

    @Test
    public void testValidHttpAndHttpsUrlsAccepted() {
        assertTrue(WebViewActivity.isSafeWebUrl("https://aeonflux.dev/article"));
        assertTrue(WebViewActivity.isSafeWebUrl("http://example.com/feed.xml"));
        assertTrue(WebViewActivity.isSafeWebUrl("  HTTPS://EXAMPLE.ORG/PATH  "));
    }

    @Test
    public void testDangerousAndInvalidSchemesRejected() {
        assertFalse(WebViewActivity.isSafeWebUrl(null));
        assertFalse(WebViewActivity.isSafeWebUrl(""));
        assertFalse(WebViewActivity.isSafeWebUrl("   "));
        assertFalse(WebViewActivity.isSafeWebUrl("file:///etc/passwd"));
        assertFalse(WebViewActivity.isSafeWebUrl("file:///android_asset/about.html"));
        assertFalse(WebViewActivity.isSafeWebUrl("javascript:alert(1)"));
        assertFalse(WebViewActivity.isSafeWebUrl("content://com.aeonflux.app/secrets"));
        assertFalse(WebViewActivity.isSafeWebUrl("data:text/html,<script>alert(1)</script>"));
        assertFalse(WebViewActivity.isSafeWebUrl("intent://scan/#Intent;end"));
    }
}
