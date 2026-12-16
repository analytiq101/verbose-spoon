package com.minibrowser.app

import org.mozilla.geckoview.GeckoRuntime
import org.mozilla.geckoview.WebExtension

/**
 * Installs LeafShield as a built-in WebExtension on the app's existing GeckoRuntime.
 *
 * This class deliberately does not create or shut down a GeckoRuntime and does not
 * modify Activity/session/navigation code. The caller must invoke it after creating
 * the app's one shared GeckoRuntime and before the first page navigation.
 */
object LeafShieldExtensionInstaller {
    const val EXTENSION_ID = "leafshield-host@analytiq.local"
    const val EXTENSION_ASSET_URI = "resource://android/assets/leafshield/"

    /**
     * Ensures the bundled extension is installed and reports the actual result.
     *
     * The success callback means GeckoView completed extension installation. It does
     * not mean that webRequestBlocking is supported or that live requests were
     * intercepted; those require the separate device probe.
     */
    @JvmStatic
    fun ensureInstalled(
        runtime: GeckoRuntime,
        onInstalled: (WebExtension) -> Unit,
        onError: (Throwable) -> Unit
    ) {
        runtime.getWebExtensionController()
            .ensureBuiltIn(EXTENSION_ASSET_URI, EXTENSION_ID)
            .accept(
                { extension ->
                    if (extension != null) {
                        onInstalled(extension)
                    } else {
                        onError(IllegalStateException("GeckoView returned no installed extension"))
                    }
                },
                { error ->
                    onError(error ?: IllegalStateException("GeckoView returned no installation error"))
                }
            )
    }
}
