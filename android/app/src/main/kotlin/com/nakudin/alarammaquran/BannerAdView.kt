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
    private var adView: AdView? = null

    @Volatile
    private var disposed = false

    init {
        val view = AdView(context)
        view.adUnitId = "ca-app-pub-9529770421530115/5913413364"
        view.setAdSize(AdSize.BANNER)
        adView = view
        container.addView(view)

        // Play policy: do not request ads until the consent flow has finished.
        ConsentGate.whenReady {
            if (!disposed && ConsentGate.canRequestAds()) {
                view.loadAd(AdRequest.Builder().build())
            }
        }
    }

    override fun getView(): View = container

    override fun dispose() {
        disposed = true
        adView?.destroy()
        adView = null
        container.removeAllViews()
    }
}
