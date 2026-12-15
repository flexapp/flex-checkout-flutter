import Flutter
import UIKit
import FlexCheckout

class FlexSplitPaymentButtonFactory: NSObject, FlutterPlatformViewFactory {

    func create(
        withFrame frame: CGRect,
        viewIdentifier viewId: Int64,
        arguments args: Any?
    ) -> FlutterPlatformView {
        let params = args as? [String: Any] ?? [:]
        return FlexSplitPaymentButtonNativeView(frame: frame, params: params)
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }
}

private class FlexSplitPaymentButtonNativeView: NSObject, FlutterPlatformView {

    private let buttonView: FlexSplitPaymentButtonView

    init(frame: CGRect, params: [String: Any]) {
        let height = params["height"] as? CGFloat
        let styles = height.map { ButtonStyles(height: $0) }
        let variant = (params["variant"] as? String).flatMap { SplitPaymentButtonVariant(rawValue: $0) }
        let radius = (params["radius"] as? String).flatMap { SplitPaymentButtonRadius(rawValue: $0) }
        let color = (params["color"] as? String).flatMap { SplitPaymentButtonColor(rawValue: $0) }
        let config = SplitPaymentButtonConfig(
            styles: styles,
            variant: variant,
            radius: radius,
            color: color
        )

        self.buttonView = FlexSplitPaymentButtonView(config: config)
        self.buttonView.frame = frame
        self.buttonView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        super.init()
    }

    func view() -> UIView {
        return buttonView
    }
}
