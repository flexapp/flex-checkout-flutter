/// Deployment environment for the Flex Checkout SDK.
enum FlexEnvironment {
  dev,
  int,
  local,
  pi,
  prod,
  qa,
  stg;

  String get value => name;
}

/// The Flex product a checkout, token loader or event belongs to.
enum ProductType {
  rent,
  payment;

  String get value => name;

  static ProductType fromValue(String value) {
    return switch (value) {
      'rent' => ProductType.rent,
      'payment' => ProductType.payment,
      _ => throw ArgumentError('Unknown ProductType: $value'),
    };
  }
}

/// Event types emitted during the checkout flow.
enum ModalEventType {
  onboardingCompleted,
  paymentCompleted,

  /// The user updated their autopay status mid-flow. Non-terminal: the
  /// checkout stays open after this event.
  autopayStatusUpdated,

  /// Additional verification is required before the flow can proceed.
  /// Non-terminal: the checkout stays open after this event.
  additionalVerificationRequired;

  static ModalEventType fromRawValue(String value) {
    return switch (value) {
      'MODAL_ONBOARDING_COMPLETED' => ModalEventType.onboardingCompleted,
      'MODAL_PAYMENT_COMPLETED' => ModalEventType.paymentCompleted,
      'MODAL_AUTOPAY_STATUS_UPDATED' => ModalEventType.autopayStatusUpdated,
      'MODAL_ADDITIONAL_VERIFICATION_REQUIRED' =>
        ModalEventType.additionalVerificationRequired,
      _ => throw ArgumentError('Unknown ModalEventType: $value'),
    };
  }
}

/// Visual layout of [FlexSplitRentButton].
///
/// - [defaultVariant]: the standard pill / rounded purple Flex button.
/// - [listItem]: a card-style row with a purple logo box on the left, the
///   "Split into 2 payments" label, and a right-aligned chevron. Intended for
///   placement inside a list or menu.
/// - [logo]: a circular icon-only button, suited for grid UIs (e.g. a payment
///   method picker). Android 1.4.0+ / iOS 1.2.0+.
enum SplitRentButtonVariant {
  defaultVariant,
  listItem,
  logo;

  String get value => switch (this) {
        SplitRentButtonVariant.defaultVariant => 'default',
        SplitRentButtonVariant.listItem => 'list_item',
        SplitRentButtonVariant.logo => 'logo',
      };
}

/// Visual layout of [FlexSplitPaymentButton]. Same styles as
/// [SplitRentButtonVariant].
typedef SplitPaymentButtonVariant = SplitRentButtonVariant;

/// Corner radius of the [SplitRentButtonVariant.defaultVariant] button.
///
/// Ignored for [SplitRentButtonVariant.listItem].
enum SplitRentButtonRadius {
  square,
  rounded,
  pill;

  String get value => name;
}

/// Corner radius of [FlexSplitPaymentButton]. Same values as
/// [SplitRentButtonRadius].
typedef SplitPaymentButtonRadius = SplitRentButtonRadius;

/// Color scheme of the [SplitRentButtonVariant.defaultVariant] button.
///
/// - [purple]: purple fill, white label and logo (the original style).
/// - [white]: white fill, purple border, purple label and logo.
///
/// Ignored for [SplitRentButtonVariant.listItem].
enum SplitRentButtonColor {
  purple,
  white;

  String get value => name;
}

/// Color scheme of [FlexSplitPaymentButton]. Same values as
/// [SplitRentButtonColor].
typedef SplitPaymentButtonColor = SplitRentButtonColor;

/// Developer-only configuration options for the Flex Checkout SDK.
///
/// Pass an instance to [FlexConfig.developer] to opt in to debug behaviours.
/// All options default to `false`.
class FlexDeveloperConfig {
  /// End-to-end testing mode.
  final bool e2e;

  /// Enable verbose SDK logging. Only active in non-production environments.
  final bool logs;

  /// Opt-in to sending remote error logs to the Flex backend outside prod.
  /// Defaults to false.
  final bool remoteSandboxLogs;

  const FlexDeveloperConfig({
    this.e2e = false,
    this.logs = false,
    this.remoteSandboxLogs = false,
  });
}

/// Optional settings for the SDK. Only include what you want to change.
class FlexOptions {
  /// The address of your logo, shown on the payment screen next to the Flex
  /// logo. Must be `https`. Leave `null` to show the default.
  final String? logoUrl;

  /// Enable custom component overrides (e.g. LD-gated split rent button
  /// label). When it is not set, it is `false`.
  final bool? customComponents;

  const FlexOptions({this.logoUrl, this.customComponents});
}

/// SDK initialization configuration.
class FlexConfig {
  /// The client ID used for both products. `null` when the config was built
  /// with [FlexConfig.perProduct].
  final String? clientId;

  /// The client ID for rent. Set only by [FlexConfig.perProduct].
  final String? rentClientId;

  /// The client ID for payment. Set only by [FlexConfig.perProduct].
  final String? paymentClientId;

  /// The target environment. Defaults to [FlexEnvironment.int].
  final FlexEnvironment environment;

  /// Enable custom component overrides (e.g. LD-gated split rent button label).
  /// Defaults to false.
  @Deprecated('Pass it as options: FlexOptions(customComponents: ...) instead.')
  final bool customComponents;

  /// Optional settings. See [FlexOptions].
  final FlexOptions? options;

  /// Developer-only configuration options (e2e mode, verbose logging, remote sandbox logs).
  ///
  /// Leave `null` (the default) in production builds.
  final FlexDeveloperConfig? developer;

  /// Uses one client ID for both products.
  const FlexConfig({
    required String this.clientId,
    this.environment = FlexEnvironment.int,
    @Deprecated('Pass it as options: FlexOptions(customComponents: ...) instead.')
    this.customComponents = false,
    this.developer,
    this.options,
  })  : rentClientId = null,
        paymentClientId = null;

  /// Uses a separate client ID for each product. A product left out has no
  /// client ID, so opening it reports an error. Give at least one.
  const FlexConfig.perProduct({
    this.rentClientId,
    this.paymentClientId,
    this.environment = FlexEnvironment.int,
    @Deprecated('Pass it as options: FlexOptions(customComponents: ...) instead.')
    this.customComponents = false,
    this.developer,
    this.options,
  })  : clientId = null,
        assert(
          rentClientId != null || paymentClientId != null,
          'Give at least one of rentClientId and paymentClientId.',
        );

  Map<String, dynamic> toMap() => {
        if (clientId != null)
          'clientId': clientId
        else
          'clientIds': {
            'rent': rentClientId ?? '',
            'payment': paymentClientId ?? '',
          },
        'environment': environment.value,
        'e2e': developer?.e2e ?? false,
        'logs': developer?.logs ?? false,
        'remoteSandboxLogs': developer?.remoteSandboxLogs ?? false,
        // `options` wins over the deprecated top-level field.
        // ignore: deprecated_member_use_from_same_package
        'customComponents': options?.customComponents ?? customComponents,
        'logoUrl': options?.logoUrl,
      };
}

/// Checkout lifecycle callbacks.
///
/// The default constructor takes callbacks that ignore the product. Use
/// [CheckoutConfig.perProduct] for callbacks that are told which product the
/// checkout is for. Give one or the other.
class CheckoutConfig {
  /// Show an interstitial loading screen while the checkout loads. Defaults to true.
  final bool interstitial;

  /// Called when the checkout modal is presented.
  final void Function()? onOpen;

  /// Called when the checkout modal is dismissed.
  final void Function()? onClose;

  /// Called when an error occurs during checkout.
  final void Function(String error)? onError;

  /// Called when a checkout event occurs (e.g. onboarding or payment completed).
  /// The event carries its [ModalEvent.productType].
  final void Function(ModalEvent event)? onEvent;

  final void Function(ProductType productType)? _onOpenForProduct;
  final void Function(ProductType productType)? _onCloseForProduct;
  final void Function(String error, ProductType productType)?
      _onErrorForProduct;

  const CheckoutConfig({
    this.interstitial = true,
    this.onOpen,
    this.onClose,
    this.onError,
    this.onEvent,
  })  : _onOpenForProduct = null,
        _onCloseForProduct = null,
        _onErrorForProduct = null;

  /// Like the default constructor, but [onOpen], [onClose] and [onError] are
  /// told which product the checkout is for.
  const CheckoutConfig.perProduct({
    this.interstitial = true,
    void Function(ProductType productType)? onOpen,
    void Function(ProductType productType)? onClose,
    void Function(String error, ProductType productType)? onError,
    this.onEvent,
  })  : onOpen = null,
        onClose = null,
        onError = null,
        _onOpenForProduct = onOpen,
        _onCloseForProduct = onClose,
        _onErrorForProduct = onError;

  /// Calls the open callback. Used by the plugin.
  void notifyOpen(ProductType productType) {
    onOpen?.call();
    _onOpenForProduct?.call(productType);
  }

  /// Calls the close callback. Used by the plugin.
  void notifyClose(ProductType productType) {
    onClose?.call();
    _onCloseForProduct?.call(productType);
  }

  /// Calls the error callback. Used by the plugin.
  void notifyError(String error, ProductType productType) {
    onError?.call(error);
    _onErrorForProduct?.call(error, productType);
  }
}

/// Optional sizing for the [FlexSplitRentButton].
class ButtonStyles {
  /// Fixed height of the button in logical pixels.
  final double? height;

  const ButtonStyles({this.height});
}

/// Data payload included with a [ModalEvent].
class ModalEventData {
  /// Whether autopay was enabled during the checkout flow.
  final bool autopayEnabled;

  const ModalEventData({this.autopayEnabled = false});

  factory ModalEventData.fromMap(Map<Object?, Object?> map) {
    return ModalEventData(
      autopayEnabled: map['autopayEnabled'] as bool? ?? false,
    );
  }
}

/// An event emitted by the checkout flow.
class ModalEvent {
  final ModalEventType type;
  final ModalEventData data;

  /// The product this event belongs to. Defaults to [ProductType.rent].
  final ProductType productType;

  const ModalEvent({
    required this.type,
    required this.data,
    this.productType = ProductType.rent,
  });

  factory ModalEvent.fromMap(Map<Object?, Object?> map) {
    return ModalEvent(
      type: ModalEventType.fromRawValue(map['eventType'] as String? ?? ''),
      data: ModalEventData.fromMap(map['data'] as Map<Object?, Object?>? ?? {}),
      productType:
          ProductType.fromValue(map['productType'] as String? ?? 'rent'),
    );
  }
}
