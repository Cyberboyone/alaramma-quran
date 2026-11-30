package com.nakudin.alarammaquran

/**
 * Bridges the Google User Messaging Platform consent result to native banner
 * views. Ad requests are only allowed once the consent flow has completed and
 * Google reports that ads may be requested.
 */
object ConsentGate {
    @Volatile
    private var ready = false

    @Volatile
    private var adsAllowed = false

    /** UMP may fail while offline; ads can be retried on a later resume. */
    @Volatile
    var consentUpdateSucceeded = false
        private set

    private val listeners = mutableListOf<() -> Unit>()

    fun markReady(canRequestAds: Boolean) {
        adsAllowed = canRequestAds
        val callbacks: List<() -> Unit>
        synchronized(this) {
            ready = true
            callbacks = listeners.toList()
        }
        callbacks.forEach { it() }
    }

    fun markConsentUpdateSucceeded(succeeded: Boolean) {
        consentUpdateSucceeded = succeeded
    }

    fun needsConsentRetry(): Boolean = !consentUpdateSucceeded

    fun canRequestAds(): Boolean = ready && adsAllowed

    /**
     * Runs [action] now if consent is known, and again whenever the consent
     * state changes so a banner can load after a later successful retry.
     */
    fun whenReady(action: () -> Unit) {
        if (ready) action()
        synchronized(this) {
            listeners.add(action)
        }
    }

    fun removeReadyListener(action: () -> Unit) {
        synchronized(this) {
            listeners.remove(action)
        }
    }
}
