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

    private val listeners = mutableListOf<() -> Unit>()

    fun markReady(canRequestAds: Boolean) {
        adsAllowed = canRequestAds
        var callbacks: List<() -> Unit> = emptyList()
        synchronized(this) {
            ready = true
            callbacks = listeners.toList()
            listeners.clear()
        }
        callbacks.forEach { it() }
    }

    fun canRequestAds(): Boolean = adsAllowed

    fun whenReady(action: () -> Unit) {
        if (ready) {
            action()
            return
        }
        synchronized(this) {
            if (ready) action() else listeners.add(action)
        }
    }
}
