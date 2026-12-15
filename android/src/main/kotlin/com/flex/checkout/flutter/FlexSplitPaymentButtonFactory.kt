package com.flex.checkout.flutter

import android.app.Activity
import android.content.Context
import android.view.View
import com.flex.checkout.components.FlexSplitPaymentButtonView
import com.flex.checkout.configuration.SplitPaymentButtonConfig
import com.flex.checkout.types.ButtonStyles
import com.flex.checkout.types.SplitPaymentButtonColor
import com.flex.checkout.types.SplitPaymentButtonRadius
import com.flex.checkout.types.SplitPaymentButtonVariant
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class FlexSplitPaymentButtonFactory(
    private val activityProvider: () -> Activity?,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        @Suppress("UNCHECKED_CAST")
        val params = args as? Map<String, Any> ?: emptyMap()
        // The native SDK walks the ContextWrapper chain looking for a
        // FragmentActivity. Flutter's PlatformView context doesn't unwrap to
        // one, so fall back to the host Activity which does.
        val viewContext = activityProvider() ?: context
        return FlexSplitPaymentButtonNativeView(viewContext, params)
    }
}

private class FlexSplitPaymentButtonNativeView(
    context: Context,
    params: Map<String, Any>,
) : PlatformView {

    private val buttonView = FlexSplitPaymentButtonView(context)

    init {
        val height = (params["height"] as? Number)?.toFloat()
        val styles = height?.let { ButtonStyles(height = it) }
        val variant = (params["variant"] as? String)?.let(::parseVariant)
        val radius = (params["radius"] as? String)?.let(::parseRadius)
        val color = (params["color"] as? String)?.let(::parseColor)
        buttonView.bind(
            SplitPaymentButtonConfig(
                styles = styles,
                variant = variant,
                radius = radius,
                color = color,
            )
        )
    }

    override fun getView(): View = buttonView

    override fun dispose() {}

    private fun parseVariant(value: String): SplitPaymentButtonVariant? =
        when (value) {
            "default" -> SplitPaymentButtonVariant.DEFAULT
            "list_item" -> SplitPaymentButtonVariant.LIST_ITEM
            "logo" -> SplitPaymentButtonVariant.LOGO
            else -> null
        }

    private fun parseRadius(value: String): SplitPaymentButtonRadius? =
        when (value) {
            "square" -> SplitPaymentButtonRadius.SQUARE
            "rounded" -> SplitPaymentButtonRadius.ROUNDED
            "pill" -> SplitPaymentButtonRadius.PILL
            else -> null
        }

    private fun parseColor(value: String): SplitPaymentButtonColor? =
        when (value) {
            "purple" -> SplitPaymentButtonColor.PURPLE
            "white" -> SplitPaymentButtonColor.WHITE
            else -> null
        }
}
