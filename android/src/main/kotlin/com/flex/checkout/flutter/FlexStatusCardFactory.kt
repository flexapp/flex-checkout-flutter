package com.flex.checkout.flutter

import android.app.Activity
import android.content.Context
import android.view.View
import com.flex.checkout.components.FlexStatusCardView
import com.flex.checkout.configuration.StatusCardConfig
import com.flex.checkout.types.ProductType
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class FlexStatusCardFactory(
    private val activityProvider: () -> Activity?,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        // The native SDK walks the ContextWrapper chain looking for a
        // FragmentActivity. Flutter's PlatformView context doesn't unwrap to
        // one, so fall back to the host Activity which does.
        val viewContext = activityProvider() ?: context
        @Suppress("UNCHECKED_CAST")
        val params = args as? Map<String, Any> ?: emptyMap()
        return FlexStatusCardNativeView(viewContext, params)
    }
}

private class FlexStatusCardNativeView(
    context: Context,
    params: Map<String, Any>,
) : PlatformView {

    private val cardView = FlexStatusCardView(context)

    init {
        val productType = when (params["productType"] as? String) {
            "rent" -> ProductType.RENT
            "payment" -> ProductType.PAYMENT
            else -> null
        }
        cardView.bind(StatusCardConfig(productType = productType))
    }

    override fun getView(): View = cardView

    override fun dispose() {}
}
