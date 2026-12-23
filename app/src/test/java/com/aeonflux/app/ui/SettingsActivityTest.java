/*
 * [CS-0010] [CS-0020] [CS-0030] [CS-0040.17] Quality & Settings Unit Tests.
 * Reference: REQ-00070 / TSK-20261223-001 - SettingsActivity Refresh Interval Logic Tests.
 */
package com.aeonflux.app.ui;

import static org.junit.Assert.assertEquals;

import org.junit.Test;

/**
 * [TSK-20261223-001] Verifies refresh interval parsing, boundary handling, and spinner index mapping
 * for SettingsActivity.
 */
public class SettingsActivityTest {

    @Test
    public void testValidRefreshIntervalsResolved() {
        assertEquals(15, SettingsActivity.resolveRefreshIntervalMinutes("15"));
        assertEquals(30, SettingsActivity.resolveRefreshIntervalMinutes(" 30 "));
        assertEquals(60, SettingsActivity.resolveRefreshIntervalMinutes("60"));
        assertEquals(120, SettingsActivity.resolveRefreshIntervalMinutes("120"));
        assertEquals(360, SettingsActivity.resolveRefreshIntervalMinutes("360"));
    }

    @Test
    public void testInvalidOrNullRefreshIntervalsFallbackToDefault() {
        assertEquals(SettingsActivity.DEFAULT_REFRESH_MINUTES, SettingsActivity.resolveRefreshIntervalMinutes(null));
        assertEquals(SettingsActivity.DEFAULT_REFRESH_MINUTES, SettingsActivity.resolveRefreshIntervalMinutes(""));
        assertEquals(SettingsActivity.DEFAULT_REFRESH_MINUTES, SettingsActivity.resolveRefreshIntervalMinutes("   "));
        assertEquals(SettingsActivity.DEFAULT_REFRESH_MINUTES, SettingsActivity.resolveRefreshIntervalMinutes("abc"));
        assertEquals(SettingsActivity.DEFAULT_REFRESH_MINUTES, SettingsActivity.resolveRefreshIntervalMinutes("-5"));
        assertEquals(SettingsActivity.DEFAULT_REFRESH_MINUTES, SettingsActivity.resolveRefreshIntervalMinutes("999"));
    }

    @Test
    public void testIndexForRefreshMinutesMapping() {
        assertEquals(0, SettingsActivity.indexForRefreshMinutes(15));
        assertEquals(1, SettingsActivity.indexForRefreshMinutes(30));
        assertEquals(2, SettingsActivity.indexForRefreshMinutes(60));
        assertEquals(3, SettingsActivity.indexForRefreshMinutes(120));
        assertEquals(4, SettingsActivity.indexForRefreshMinutes(360));
        assertEquals(2, SettingsActivity.indexForRefreshMinutes(42));
    }
}
