# Flex Checkout Flutter SDK

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  flex_checkout_flutter: ^1.4.0
```

### iOS

Add the Flex iOS SDK to your `ios/Podfile` inside `target 'Runner'`, then install the pods:

```ruby
pod 'FlexCheckout', :git => 'https://github.com/flexapp/flex-checkout-ios.git'
```

```sh
cd ios && pod install
```

### Android

Add JitPack to the repositories in your `android/build.gradle.kts`:

```kotlin
allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://jitpack.io") }
    }
}
```

## Products

The plugin supports rent and payment, together or alone.

```dart
// One client ID for both products.
final sdk = await Flex.initialize(FlexConfig(clientId: 'your-client-id'));

// Or a client ID per product. A product left out has none.
final sdk = await Flex.initialize(FlexConfig.perProduct(
  rentClientId: 'rent-client-id',
  paymentClientId: 'payment-client-id',
));
```

Optional settings go in `options`, for example the logo shown on the payment screen:

```dart
FlexConfig(
  clientId: 'your-client-id',
  options: FlexOptions(logoUrl: 'https://example.com/logo.png'),
)
```

Token loaders:

```dart
sdk.loadToken(() async => fetchToken()); // both products
sdk.loadToken(() async => fetchPaymentToken(), productType: ProductType.payment); // payment only
```

Opening checkout:

```dart
sdk.openCheckout(); // rent
sdk.openCheckout(productType: ProductType.payment);
```

Asking for the other product while checkout is open switches to it.

Callbacks: `CheckoutConfig(onOpen: ..., onClose: ..., onError: ...)` callbacks don't take a product. Use `CheckoutConfig.perProduct(...)` for callbacks that receive the `ProductType`. `ModalEvent.productType` tells which product an event belongs to.

Components: `FlexSplitRentButton`, `FlexSplitPaymentButton` and `FlexStatusCard`. Pass `productType` to `FlexStatusCard` to choose the product it opens.

## Documentation

See the [Flex Checkout Flutter docs](https://checkout.int.getflex.com/v2/rent/docs/flutter/configuration/installation) for full setup and usage.
