package com.nakudin.alarammaquran

import android.content.Context
import android.view.View
import android.widget.FrameLayout
import com.google.android.gms.ads.AdRequest
import com.google.android.gms.ads.AdSize
import com.google.android.gms.ads.AdView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.platform.PlatformView

class BannerAdView(context: Context, messenger: BinaryMessenger, id: Int, params: Map<String, Any?>) : PlatformView {

    private val container = FrameLayout(context)
    private val view = AdView(context)
    private val consentListener: () -> Unit = { maybeLoadAd() }

    @Volatile
    private var disposed = false

    @Volatile
    private var adRequested = false

    init {
        view.adUnitId = params["bannerAdUnitId"] as? String
            ?: "ca-app-pub-9529770421530115/5913413364"
        view.setAdSize(AdSize.BANNER)
        container.addView(view)

        // Play policy: do not request ads until the consent flow has finished.
        ConsentGate.whenReady(consentListener)
    }

    private fun maybeLoadAd() {
        if (disposed || adRequested || !ConsentGate.canRequestAds()) return
        adRequested = true
        view.loadAd(AdRequest.Builder().build())
    }

    override fun getView(): View = container

    override fun dispose() {
        disposed = true
        ConsentGate.removeReadyListener(consentListener)
        view.destroy()
        container.removeAllViews()
    }
}
