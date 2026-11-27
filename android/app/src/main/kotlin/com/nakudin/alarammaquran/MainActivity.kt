package com.nakudin.alarammaquran

import android.os.Bundle
import android.util.Log
import com.google.android.gms.ads.MobileAds
import com.google.android.gms.ads.RequestConfiguration
import com.google.android.ump.ConsentRequestParameters
import com.google.android.ump.UserMessagingPlatform
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Google User Messaging Platform: show the consent form where required
        // (EEA/UK) before any AdMob request is made.
        val params = ConsentRequestParameters.Builder()
            .setTagForUnderAgeOfConsent(false)
            .build()
        val consentInformation = UserMessagingPlatform.getConsentInformation(this)
        consentInformation.requestConsentInfoUpdate(
            this,
            params,
            {
                if (consentInformation.isConsentFormAvailable) {
                    UserMessagingPlatform.loadAndShowConsentFormIfRequired(this) { error ->
                        error?.let {
                            Log.w("AlarammaAds", "Consent form error: ${it.message}")
                        }
                        ConsentGate.markReady(consentInformation.canRequestAds())
                    }
                } else {
                    ConsentGate.markReady(consentInformation.canRequestAds())
                }
            },
            { error ->
                Log.w("AlarammaAds", "Consent update error: ${error.message}")
                ConsentGate.markReady(consentInformation.canRequestAds())
            }
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        flutterEngine
            .platformViewsController
            .registry
            .registerViewFactory(
                "alaramma_banner_ad",
                BannerAdFactory(flutterEngine.dartExecutor.binaryMessenger)
            )

        MobileAds.setRequestConfiguration(
            RequestConfiguration.Builder()
                .setTestDeviceIds(listOf())
                .build()
        )

        MobileAds.initialize(this) { Log.d("AlarammaAds", "AdMob initialized") }
    }
}
