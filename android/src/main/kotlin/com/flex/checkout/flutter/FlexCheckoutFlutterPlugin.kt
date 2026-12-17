package com.flex.checkout.flutter

import android.app.Activity
import android.content.Context
import com.flex.checkout.Flex
import com.flex.checkout.configuration.CheckoutConfig
import com.flex.checkout.configuration.FlexConfig
import com.flex.checkout.configuration.FlexDeveloperConfig
import com.flex.checkout.configuration.FlexOptions
import com.flex.checkout.configuration.FlexWrapperInfo
import com.flex.checkout.configuration.FlexWrapperPlatform
import com.flex.checkout.configuration.OnCheckoutErrorWithProductListener
import com.flex.checkout.types.FlexEnvironment
import com.flex.checkout.types.FlexInternalWrapperApi
import com.flex.checkout.types.ProductType
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.StandardMessageCodec
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

class FlexCheckoutFlutterPlugin : FlutterPlugin, MethodCallHandler, ActivityAware,
    EventChannel.StreamHandler {

    private lateinit var channel: MethodChannel
    private lateinit var appContext: Context
    private var activity: Activity? = null
    private var eventSink: EventChannel.EventSink? = null
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    // MARK: - FlutterPlugin

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext

        channel = MethodChannel(binding.binaryMessenger, "com.flex.checkout/methods")
        channel.setMethodCallHandler(this)

        val eventChannel = EventChannel(binding.binaryMessenger, "com.flex.checkout/events")
        eventChannel.setStreamHandler(this)

        binding.platformViewRegistry.registerViewFactory(
            "com.flex.checkout/split-rent-button",
            FlexSplitRentButtonFactory { activity }
        )

        binding.platformViewRegistry.registerViewFactory(
            "com.flex.checkout/split-payment-button",
            FlexSplitPaymentButtonFactory { activity }
        )

        binding.platformViewRegistry.registerViewFactory(
            "com.flex.checkout/status-card",
            FlexStatusCardFactory { activity }
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        scope.cancel()
    }

    // MARK: - ActivityAware

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    // MARK: - MethodCallHandler

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "initialize" -> {
                val args = call.arguments as? Map<*, *> ?: run {
                    result.error("INVALID_ARGS", "Expected map", null)
                    return
                }
                handleInitialize(args, result)
            }
            "configureCheckout" -> {
                val args = call.arguments as? Map<*, *> ?: run {
                    result.error("INVALID_ARGS", "Expected map", null)
                    return
                }
                handleConfigureCheckout(args, result)
            }
            "openCheckout" -> {
                val act = activity
                if (act == null) {
                    result.error(
                        "NO_ACTIVITY",
                        "openCheckout requires the plugin to be attached to an Activity.",
                        null,
                    )
                } else {
                    val productType = ((call.arguments as? Map<*, *>)?.get("productType") as? String)
                        ?.let(::parseProductType)
                    Flex.instance.openCheckout(act, productType)
                    result.success(null)
                }
            }
            "closeCheckout" -> {
                Flex.instance.closeCheckout()
                result.success(null)
            }
            "logImpression" -> {
                @Suppress("UNCHECKED_CAST")
                val data = (call.arguments as? Map<*, *>)?.get("data") as? Map<String, Any> ?: emptyMap()
                Flex.instance.logImpression(data)
                result.success(null)
            }
            "cleanup" -> {
                Flex.instance.cleanup()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    // MARK: - Initialize

    @OptIn(FlexInternalWrapperApi::class)
    private fun handleInitialize(args: Map<*, *>, result: Result) {
        val envString = args["environment"] as? String ?: "int"
        val e2e = args["e2e"] as? Boolean ?: false
        val logs = args["logs"] as? Boolean ?: false
        val remoteSandboxLogs = args["remoteSandboxLogs"] as? Boolean ?: false

        val environment = FlexEnvironment.fromString(envString) ?: FlexEnvironment.INT
        val developer = if (logs || e2e || remoteSandboxLogs) {
            FlexDeveloperConfig(logs = logs, e2e = e2e, remoteSandboxLogs = remoteSandboxLogs)
        } else {
            null
        }
        val options = FlexOptions(
            logoUrl = args["logoUrl"] as? String,
            customComponents = args["customComponents"] as? Boolean,
        )
        val clientIds = args["clientIds"] as? Map<*, *>
        val config = if (clientIds != null) {
            FlexConfig(
                clientIdByProductType = mapOf(
                    ProductType.RENT to (clientIds["rent"] as? String ?: ""),
                    ProductType.PAYMENT to (clientIds["payment"] as? String ?: ""),
                ),
                environment = environment,
                developer = developer,
                options = options,
            )
        } else {
            FlexConfig(
                clientId = args["clientId"] as? String ?: "",
                environment = environment,
                developer = developer,
                options = options,
            )
        }

        // Attribute analytics events to the Flutter wrapper (SDK-1146); null falls
        // back to the native Android defaults.
        val wrapper = (args["sdkVersion"] as? String)
            ?.let { FlexWrapperInfo(FlexWrapperPlatform.FLUTTER, it) }

        val sdk = Flex.initialize(appContext, config, wrapper)

        // Register one token loader per product; each calls back into Dart when
        // a token is needed.
        for (productType in ProductType.values()) {
            sdk.loadToken({ requestTokenFromDart(productType) }, productType)
        }

        result.success(null)
    }

    private suspend fun requestTokenFromDart(productType: ProductType): String {
        return suspendCancellableCoroutine { continuation ->
            scope.launch(Dispatchers.Main) {
                channel.invokeMethod("tokenLoader", mapOf("productType" to productType.wireValue()), object : Result {
                    override fun success(response: Any?) {
                        val token = response as? String
                        if (!token.isNullOrEmpty()) {
                            continuation.resume(token)
                        } else {
                            // SDK-326: match the core SDKs' empty-token copy so the wrapped
                            // "Failed to load token: ..." message is identical across platforms.
                            continuation.resumeWithException(
                                IllegalStateException("Token loader returned an empty token")
                            )
                        }
                    }

                    override fun error(code: String, message: String?, details: Any?) {
                        continuation.resumeWithException(
                            IllegalStateException("Dart tokenLoader error: $message")
                        )
                    }

                    override fun notImplemented() {
                        continuation.resumeWithException(
                            IllegalStateException("Dart tokenLoader not implemented")
                        )
                    }
                })
            }
        }
    }

    // MARK: - Configure Checkout

    private fun handleConfigureCheckout(args: Map<*, *>, result: Result) {
        val interstitial = args["interstitial"] as? Boolean ?: true

        Flex.instance.checkout(
            CheckoutConfig(
                interstitial = interstitial,
                onOpen = { productType ->
                    eventSink?.success(
                        mapOf("type" to "open", "productType" to productType.wireValue())
                    )
                },
                onClose = { productType ->
                    eventSink?.success(
                        mapOf("type" to "close", "productType" to productType.wireValue())
                    )
                },
                onError = OnCheckoutErrorWithProductListener { error, productType ->
                    eventSink?.success(
                        mapOf(
                            "type" to "error",
                            "error" to error,
                            "productType" to productType.wireValue(),
                        )
                    )
                },
                onEvent = { event ->
                    eventSink?.success(
                        mapOf(
                            "type" to "event",
                            "eventType" to event.type.value,
                            "data" to mapOf("autopayEnabled" to event.data.autopayEnabled),
                            "productType" to event.productType.wireValue(),
                        )
                    )
                }
            )
        )

        result.success(null)
    }

    // MARK: - EventChannel.StreamHandler

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    // MARK: - Product type

    private fun parseProductType(value: String): ProductType? =
        when (value) {
            "rent" -> ProductType.RENT
            "payment" -> ProductType.PAYMENT
            else -> null
        }

    private fun ProductType.wireValue(): String =
        when (this) {
            ProductType.RENT -> "rent"
            ProductType.PAYMENT -> "payment"
        }
}
