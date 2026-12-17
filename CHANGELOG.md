## 1.5.0

- Add payment, and rent and payment together: a `ProductType` enum, `FlexConfig.perProduct` for a separate client ID per product, `loadToken(loader, productType: ...)`, `openCheckout(productType: ...)`, `CheckoutConfig.perProduct` (callbacks receive the product), `ModalEvent.productType`, the `FlexSplitPaymentButton` widget, and an optional `productType` on `FlexStatusCard` (SDK-742).
- Add `FlexOptions` (`logoUrl`, `customComponents`) passed as `options`. The top-level `customComponents` is deprecated; `options.customComponents` wins when both are set.
- Token and checkout-load failures are now reported to Flex so they can be investigated without reproducing them. Messages are fixed text and only an allow-listed set of fields is sent. Reports are always sent against prod; outside prod nothing is sent unless `FlexDeveloperConfig(remoteSandboxLogs: true)` is set (SDK-430).
- Adopt Android SDK 1.10.0 and iOS SDK 1.9.0. CocoaPods Trunk no longer gets new FlexCheckout versions, so the app's iOS Podfile needs `pod 'FlexCheckout', :git => 'https://github.com/flexapp/flex-checkout-ios.git'`.

## 1.4.0

- Add `ModalEventType.additionalVerificationRequired` for the new non-terminal `MODAL_ADDITIONAL_VERIFICATION_REQUIRED` checkout event (SDK-1285).
- Adopt Android SDK 1.8.0 and iOS SDK 1.7.0.
- Align the Android empty-token error message with the native SDKs (SDK-326).

## 1.3.0

- Attribute analytics events to `flutter`: the plugin now passes `sdk_platform: flutter` and its own package version as `sdk_version` down into both native cores at init (SDK-1146).
- Add `FlexStatusCard` widget wrapping the new native Status Card component on both platforms (SDK-1243).
- Add `ModalEventType.autopayStatusUpdated` for the new non-terminal `MODAL_AUTOPAY_STATUS_UPDATED` checkout event.
- Adopt Android SDK 1.6.0 and iOS SDK 1.5.0.

## 1.2.6

- Adopt Android SDK 1.5.5: checkout lifecycle fixes — orphaned sheets after
  process death now self-dismiss instead of hanging, reopening checkout after
  `cleanup()` no longer stalls on the loading sheet, and the warm-reopen token
  race (token flag flipped on resolution rather than actual WebView delivery)
  is fixed.

## 1.2.5

- Adopt Android SDK 1.5.4 and iOS SDK 1.4.2.

## 1.2.4

- Adopt Android SDK 1.5.3 and iOS SDK 1.4.1.

## 1.2.3

- Fix: migrate Android `kotlinOptions.jvmTarget` to `compilerOptions` DSL, required by Kotlin Gradle plugin shipped with Flutter 3.41.x.

## 1.2.2

- Fix: route `e2e` flag through `FlexDeveloperConfig` on both iOS and Android to match native SDK 1.4.0 / 1.5.x API.

## 1.2.1

- Adopt Android SDK 1.5.1.

## 1.2.0

- Adopt Android SDK 1.5.0 and iOS SDK 1.4.0.

## 1.1.0

- Move `e2e` into `FlexDeveloperConfig`; adopt Android SDK 1.4.1 and iOS SDK 1.3.1.

## 1.0.0

- Initial release.
