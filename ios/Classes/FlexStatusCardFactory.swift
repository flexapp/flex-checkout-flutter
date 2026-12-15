import Flutter
import UIKit
import FlexCheckout

class FlexStatusCardFactory: NSObject, FlutterPlatformViewFactory {

    func create(
        withFrame frame: CGRect,
        viewIdentifier viewId: Int64,
        arguments args: Any?
    ) -> FlutterPlatformView {
        let params = args as? [String: Any] ?? [:]
        return FlexStatusCardNativeView(frame: frame, params: params)
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }
}

private class FlexStatusCardNativeView: NSObject, FlutterPlatformView {

    private let cardView: FlexStatusCardView

    init(frame: CGRect, params: [String: Any]) {
        let productType = (params["productType"] as? String).flatMap { ProductType(rawValue: $0) }
        self.cardView = FlexStatusCardView(config: StatusCardConfig(productType: productType))
        self.cardView.frame = frame
        self.cardView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        super.init()
    }

    func view() -> UIView {
        return cardView
    }
}
