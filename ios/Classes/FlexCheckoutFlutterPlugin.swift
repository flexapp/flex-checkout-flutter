import Flutter
import UIKit
@_spi(WrapperSDK) import FlexCheckout

public class FlexCheckoutFlutterPlugin: NSObject, FlutterPlugin, FlutterStreamHandler, @unchecked Sendable {

    private var channel: FlutterMethodChannel!
    private var eventSink: FlutterEventSink?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "com.flex.checkout/methods",
            binaryMessenger: registrar.messenger()
        )
        let eventChannel = FlutterEventChannel(
            name: "com.flex.checkout/events",
            binaryMessenger: registrar.messenger()
        )

        let instance = FlexCheckoutFlutterPlugin()
        instance.channel = channel

        registrar.addMethodCallDelegate(instance, channel: channel)
        eventChannel.setStreamHandler(instance)

        registrar.register(
            FlexSplitRentButtonFactory(),
            withId: "com.flex.checkout/split-rent-button"
        )

        registrar.register(
            FlexSplitPaymentButtonFactory(),
            withId: "com.flex.checkout/split-payment-button"
        )

        registrar.register(
            FlexStatusCardFactory(),
            withId: "com.flex.checkout/status-card"
        )
    }

    // MARK: - FlutterPlugin

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "initialize":
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "INVALID_ARGS", message: "Expected map", details: nil))
                return
            }
            handleInitialize(args, result: result)

        case "configureCheckout":
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "INVALID_ARGS", message: "Expected map", details: nil))
                return
            }
            handleConfigureCheckout(args, result: result)

        case "openCheckout":
            let productType = ((call.arguments as? [String: Any])?["productType"] as? String)
                .flatMap { ProductType(rawValue: $0) }
            Flex.instance.openCheckout(productType: productType)
            result(nil)

        case "closeCheckout":
            Flex.instance.closeCheckout()
            result(nil)

        case "logImpression":
            let data = (call.arguments as? [String: Any])?["data"] as? [String: Any] ?? [:]
            Flex.instance.logImpression(data: data)
            result(nil)

        case "cleanup":
            Flex.instance.cleanup()
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Initialize

    private func handleInitialize(_ args: [String: Any], result: @escaping FlutterResult) {
        let envString = args["environment"] as? String ?? "int"
        let e2e = args["e2e"] as? Bool ?? false
        let logs = args["logs"] as? Bool ?? false
        let remoteSandboxLogs = args["remoteSandboxLogs"] as? Bool ?? false

        let options = FlexOptions(
            logoUrl: args["logoUrl"] as? String,
            customComponents: args["customComponents"] as? Bool
        )

        let environment = FlexEnvironment(rawValue: envString) ?? .int
        let developer = (logs || e2e || remoteSandboxLogs)
            ? FlexDeveloperConfig(logs: logs, e2e: e2e, remoteSandboxLogs: remoteSandboxLogs)
            : nil
        let config: FlexConfig
        if let clientIds = args["clientIds"] as? [String: String] {
            // The default product has to be one that has a client ID, so a payment-only
            // integration makes payment the default.
            let paymentOnly = (clientIds["rent"] ?? "").isEmpty && !(clientIds["payment"] ?? "").isEmpty
            config = FlexConfig(
                clientId: [
                    .rent: clientIds["rent"] ?? "",
                    .payment: clientIds["payment"] ?? "",
                ],
                type: paymentOnly ? .payment : .rent,
                environment: environment,
                developer: developer,
                options: options
            )
        } else {
            config = FlexConfig(
                clientId: args["clientId"] as? String ?? "",
                environment: environment,
                developer: developer,
                options: options
            )
        }

        // Attribute analytics events to the Flutter wrapper (SDK-1146); nil falls
        // back to the native iOS defaults.
        let wrapper = (args["sdkVersion"] as? String).map {
            FlexWrapperInfo(platform: .flutter, version: $0)
        }

        let sdk = Flex.initialize(config: config, wrapper: wrapper)

        // Register one token loader per product; each calls back into Dart when
        // a token is needed.
        for productType in [ProductType.rent, ProductType.payment] {
            sdk.loadToken({ [weak self] in
                guard let self else { throw FlexError.emptyToken }
                return try await self.requestTokenFromDart(productType: productType)
            }, productType: productType)
        }

        result(nil)
    }

    private func requestTokenFromDart(productType: ProductType) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async { [weak self] in
                guard let self else {
                    continuation.resume(throwing: FlexError.emptyToken)
                    return
                }
                self.channel.invokeMethod("tokenLoader", arguments: ["productType": productType.rawValue]) { response in
                    if let token = response as? String, !token.isEmpty {
                        continuation.resume(returning: token)
                    } else {
                        continuation.resume(throwing: FlexError.emptyToken)
                    }
                }
            }
        }
    }

    // MARK: - Configure Checkout

    private func handleConfigureCheckout(_ args: [String: Any], result: @escaping FlutterResult) {
        let interstitial = args["interstitial"] as? Bool ?? true

        Flex.instance.checkout(CheckoutConfig(
            interstitial: interstitial,
            onClose: { [weak self] productType in
                self?.eventSink?(["type": "close", "productType": productType.rawValue])
            },
            onError: { [weak self] error, productType in
                self?.eventSink?([
                    "type": "error",
                    "error": error,
                    "productType": productType.rawValue,
                ])
            },
            onEvent: { [weak self] event in
                self?.eventSink?([
                    "type": "event",
                    "eventType": event.type.rawValue,
                    "data": ["autopayEnabled": event.data.autopayEnabled],
                    "productType": event.productType.rawValue,
                ])
            },
            onOpen: { [weak self] productType in
                self?.eventSink?(["type": "open", "productType": productType.rawValue])
            }
        ))

        result(nil)
    }

    // MARK: - FlutterStreamHandler

    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }
}
