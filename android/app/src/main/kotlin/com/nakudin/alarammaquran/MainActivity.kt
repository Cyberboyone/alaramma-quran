package com.nakudin.alarammaquran

import android.os.Bundle
import android.util.Log
import com.google.android.gms.ads.MobileAds
import com.google.android.gms.ads.RequestConfiguration
import com.google.android.ump.ConsentInformation
import com.google.android.ump.ConsentRequestParameters
import com.google.android.ump.UserMessagingPlatform
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {

    companion object {
        private const val CONSENT_CHANNEL = "alaramma/consent"
    }

    private var consentChannel: MethodChannel? = null
    private var consentRequestInFlight = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestConsentIfNeeded()
    }

    override fun onResume() {
        super.onResume()
        // A first launch can be offline. Retry UMP later so ads can recover,
        // while still keeping every ad request gated until consent is known.
        if (ConsentGate.needsConsentRetry()) requestConsentIfNeeded()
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

        consentChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CONSENT_CHANNEL
        )
        consentChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "canRequestAds" -> result.success(ConsentGate.canRequestAds())
                "showPrivacyOptions" -> showPrivacyOptions(result)
                else -> result.notImplemented()
            }
        }

        MobileAds.setRequestConfiguration(
            RequestConfiguration.Builder()
                .setTestDeviceIds(listOf())
                .build()
        )

        MobileAds.initialize(this) { Log.d("AlarammaAds", "AdMob initialized") }
    }

    private fun requestConsentIfNeeded() {
        if (consentRequestInFlight) return
        consentRequestInFlight = true

        val params = ConsentRequestParameters.Builder()
            .setTagForUnderAgeOfConsent(false)
            .build()
        val consentInformation = UserMessagingPlatform.getConsentInformation(this)

        consentInformation.requestConsentInfoUpdate(
            this,
            params,
            {
                ConsentGate.markConsentUpdateSucceeded(true)
                consentRequestInFlight = false
                if (consentInformation.isConsentFormAvailable) {
                    UserMessagingPlatform.loadAndShowConsentFormIfRequired(this) { error ->
                        error?.let {
                            Log.w("AlarammaAds", "Consent form error: ${it.message}")
                        }
                        finishConsent(consentInformation)
                    }
                } else {
                    finishConsent(consentInformation)
                }
            },
            { error ->
                Log.w("AlarammaAds", "Consent update error: ${error.message}")
                ConsentGate.markConsentUpdateSucceeded(false)
                consentRequestInFlight = false
                finishConsent(consentInformation)
            }
        )
    }

    private fun finishConsent(consentInformation: ConsentInformation) {
        ConsentGate.markReady(consentInformation.canRequestAds())
        consentChannel?.invokeMethod(
            "consentChanged",
            ConsentGate.canRequestAds(),
            null
        )
    }

    private fun showPrivacyOptions(result: MethodChannel.Result) {
        val consentInformation = UserMessagingPlatform.getConsentInformation(this)
        UserMessagingPlatform.showPrivacyOptionsForm(this) { error ->
            if (error != null) {
                Log.w("AlarammaAds", "Privacy options error: ${error.message}")
                result.error("CONSENT_ERROR", error.message, null)
            } else {
                finishConsent(consentInformation)
                result.success(null)
            }
        }
    }
}
