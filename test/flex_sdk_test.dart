import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flex_checkout_flutter/flex_checkout_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ModalEventType.fromRawValue', () {
    test('maps all native raw values', () {
      expect(
        ModalEventType.fromRawValue('MODAL_ONBOARDING_COMPLETED'),
        ModalEventType.onboardingCompleted,
      );
      expect(
        ModalEventType.fromRawValue('MODAL_PAYMENT_COMPLETED'),
        ModalEventType.paymentCompleted,
      );
      expect(
        ModalEventType.fromRawValue('MODAL_AUTOPAY_STATUS_UPDATED'),
        ModalEventType.autopayStatusUpdated,
      );
      expect(
        ModalEventType.fromRawValue('MODAL_ADDITIONAL_VERIFICATION_REQUIRED'),
        ModalEventType.additionalVerificationRequired,
      );
    });

    test('throws on unknown raw value', () {
      expect(
        () => ModalEventType.fromRawValue('MODAL_UNKNOWN'),
        throwsArgumentError,
      );
    });
  });

  group('ProductType', () {
    test('maps values both ways', () {
      expect(ProductType.rent.value, 'rent');
      expect(ProductType.payment.value, 'payment');
      expect(ProductType.fromValue('rent'), ProductType.rent);
      expect(ProductType.fromValue('payment'), ProductType.payment);
    });

    test('throws on unknown value', () {
      expect(() => ProductType.fromValue('other'), throwsArgumentError);
    });
  });

  group('FlexConfig.toMap', () {
    test('sends one clientId and no clientIds for the single constructor', () {
      final map = const FlexConfig(clientId: 'test-id').toMap();
      expect(map['clientId'], 'test-id');
      expect(map.containsKey('clientIds'), isFalse);
      expect(map['logoUrl'], isNull);
    });

    test('sends clientIds for perProduct', () {
      final map = const FlexConfig.perProduct(
        rentClientId: 'rent-id',
        paymentClientId: 'payment-id',
        options: FlexOptions(logoUrl: 'https://example.com/logo.png'),
      ).toMap();
      expect(map.containsKey('clientId'), isFalse);
      expect(map['clientIds'], {'rent': 'rent-id', 'payment': 'payment-id'});
      expect(map['logoUrl'], 'https://example.com/logo.png');
    });

    test('sends an empty string for a product left out', () {
      final map =
          const FlexConfig.perProduct(paymentClientId: 'payment-id').toMap();
      expect(map['clientIds'], {'rent': '', 'payment': 'payment-id'});
    });

    test('perProduct needs at least one client ID', () {
      expect(() => FlexConfig.perProduct(), throwsAssertionError);
    });

    test('defaults customComponents to false when not specified', () {
      final map = const FlexConfig(clientId: 'test-id').toMap();
      expect(map['customComponents'], isFalse);
    });

    test('sends options.logoUrl as logoUrl', () {
      final map = const FlexConfig(
        clientId: 'test-id',
        options: FlexOptions(logoUrl: 'https://example.com/logo.png'),
      ).toMap();
      expect(map['logoUrl'], 'https://example.com/logo.png');
    });

    test('sends options.customComponents', () {
      final map = const FlexConfig(
        clientId: 'test-id',
        options: FlexOptions(customComponents: true),
      ).toMap();
      expect(map['customComponents'], isTrue);
    });

    test('options without customComponents leave it false', () {
      final map = const FlexConfig(
        clientId: 'test-id',
        options: FlexOptions(logoUrl: 'https://example.com/logo.png'),
      ).toMap();
      expect(map['customComponents'], isFalse);
    });

    // ignore_for_file: deprecated_member_use_from_same_package
    test('still sends the deprecated top-level customComponents', () {
      expect(
        const FlexConfig(clientId: 'test-id', customComponents: true)
            .toMap()['customComponents'],
        isTrue,
      );
      expect(
        const FlexConfig(clientId: 'test-id', customComponents: false)
            .toMap()['customComponents'],
        isFalse,
      );
    });

    test('options.customComponents wins over the deprecated field, even false',
        () {
      expect(
        const FlexConfig(
          clientId: 'test-id',
          customComponents: true,
          options: FlexOptions(customComponents: false),
        ).toMap()['customComponents'],
        isFalse,
      );
      expect(
        const FlexConfig(
          clientId: 'test-id',
          customComponents: false,
          options: FlexOptions(customComponents: true),
        ).toMap()['customComponents'],
        isTrue,
      );
    });

    test('uses the deprecated customComponents when options leave it out', () {
      expect(
        const FlexConfig(
          clientId: 'test-id',
          customComponents: true,
          options: FlexOptions(),
        ).toMap()['customComponents'],
        isTrue,
      );
    });

    test('options work with perProduct too', () {
      final map = const FlexConfig.perProduct(
        rentClientId: 'rent-id',
        options: FlexOptions(customComponents: true),
      ).toMap();
      expect(map['customComponents'], isTrue);
    });
  });

  group('FlexSDK.create', () {
    const channel = MethodChannel('com.flex.checkout/methods');
    final List<MethodCall> calls = [];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('calls native initialize with clientId', () async {
      await FlexSDK.create(const FlexConfig(clientId: 'test-id'));
      expect(calls.first.method, equals('initialize'));
      expect((calls.first.arguments as Map)['clientId'], equals('test-id'));
    });

    test('passes options.customComponents to native initialize', () async {
      await FlexSDK.create(const FlexConfig(
        clientId: 'test-id',
        options: FlexOptions(customComponents: true),
      ));
      expect((calls.first.arguments as Map)['customComponents'], isTrue);
    });

    test('passes options.logoUrl to native initialize', () async {
      await FlexSDK.create(const FlexConfig(
        clientId: 'test-id',
        options: FlexOptions(logoUrl: 'https://example.com/logo.png'),
      ));
      expect((calls.first.arguments as Map)['logoUrl'],
          'https://example.com/logo.png');
    });

    test('passes the deprecated customComponents to native initialize',
        () async {
      await FlexSDK.create(
        const FlexConfig(clientId: 'test-id', customComponents: true),
      );
      expect((calls.first.arguments as Map)['customComponents'], isTrue);
    });

    test('passes full config with all fields to native initialize', () async {
      await FlexSDK.create(const FlexConfig(
        clientId: 'abc',
        environment: FlexEnvironment.qa,
        developer: FlexDeveloperConfig(logs: true),
        options: FlexOptions(customComponents: true),
      ));
      final args = calls.first.arguments as Map;
      expect(args['clientId'], equals('abc'));
      expect(args['environment'], equals('qa'));
      expect(args['customComponents'], isTrue);
      expect(args['logs'], isTrue);
    });

    test('passes remoteSandboxLogs to native initialize', () async {
      await FlexSDK.create(const FlexConfig(
        clientId: 'abc',
        developer: FlexDeveloperConfig(remoteSandboxLogs: true),
      ));
      final args = calls.first.arguments as Map;
      expect(args['remoteSandboxLogs'], isTrue);
      expect(args['logs'], isFalse);
      expect(args['e2e'], isFalse);
    });

    test('sends remoteSandboxLogs false by default', () async {
      await FlexSDK.create(const FlexConfig(clientId: 'abc'));
      expect((calls.first.arguments as Map)['remoteSandboxLogs'], isFalse);
    });

    test('still sends logs and e2e alongside remoteSandboxLogs', () async {
      await FlexSDK.create(const FlexConfig(
        clientId: 'abc',
        developer: FlexDeveloperConfig(
          logs: true,
          e2e: true,
          remoteSandboxLogs: true,
        ),
      ));
      final args = calls.first.arguments as Map;
      expect(args['logs'], isTrue);
      expect(args['e2e'], isTrue);
      expect(args['remoteSandboxLogs'], isTrue);
    });
  });

  group('FlexSDK products', () {
    const channel = MethodChannel('com.flex.checkout/methods');
    const eventChannel = EventChannel('com.flex.checkout/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final List<MethodCall> calls = [];
    MockStreamHandlerEventSink? sink;

    // Simulates the native side asking Dart for a token.
    Future<dynamic> requestToken([Map<String, Object?>? args]) {
      const codec = StandardMethodCodec();
      final completer = Completer<dynamic>();
      messenger.handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(MethodCall('tokenLoader', args)),
        (data) {
          try {
            completer.complete(codec.decodeEnvelope(data!));
          } catch (e) {
            completer.completeError(e);
          }
        },
      );
      return completer.future;
    }

    Future<FlexSDK> createSdk() =>
        FlexSDK.create(const FlexConfig(clientId: 'test-id'));

    setUp(() {
      calls.clear();
      sink = null;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      messenger.setMockStreamHandler(
        eventChannel,
        MockStreamHandler.inline(
            onListen: (arguments, events) => sink = events),
      );
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockStreamHandler(eventChannel, null);
    });

    test('the default loader serves both products', () async {
      final sdk = await createSdk();
      sdk.loadToken(() async => 'default-token');
      expect(await requestToken({'productType': 'rent'}), 'default-token');
      expect(await requestToken({'productType': 'payment'}), 'default-token');
    });

    test('a product loader wins over the default for that product only',
        () async {
      final sdk = await createSdk();
      sdk.loadToken(() async => 'default-token');
      sdk.loadToken(() async => 'payment-token',
          productType: ProductType.payment);
      expect(await requestToken({'productType': 'rent'}), 'default-token');
      expect(await requestToken({'productType': 'payment'}), 'payment-token');
    });

    test('a product loader works without a default', () async {
      final sdk = await createSdk();
      sdk.loadToken(() async => 'payment-token',
          productType: ProductType.payment);
      expect(await requestToken({'productType': 'payment'}), 'payment-token');
      await expectLater(
        requestToken({'productType': 'rent'}),
        throwsA(isA<PlatformException>()
            .having((e) => e.code, 'code', 'NO_TOKEN_LOADER')),
      );
    });

    test('errors with NO_TOKEN_LOADER when no loader is set', () async {
      await createSdk();
      await expectLater(
        requestToken({'productType': 'rent'}),
        throwsA(isA<PlatformException>()
            .having((e) => e.code, 'code', 'NO_TOKEN_LOADER')),
      );
    });

    test('openCheckout passes the product type', () async {
      final sdk = await createSdk();
      calls.clear();
      sdk.openCheckout(productType: ProductType.payment);
      sdk.openCheckout();
      await Future<void>.delayed(Duration.zero);
      expect(calls.map((c) => c.method), ['openCheckout', 'openCheckout']);
      expect((calls[0].arguments as Map)['productType'], 'payment');
      expect((calls[1].arguments as Map)['productType'], isNull);
    });

    Future<void> runEvents(CheckoutConfig config) async {
      final sdk = await createSdk();
      sdk.checkout(config);
      await Future<void>.delayed(Duration.zero);

      sink!.success({'type': 'open', 'productType': 'payment'});
      sink!.success({'type': 'error', 'error': 'boom', 'productType': 'rent'});
      sink!.success({'type': 'close', 'productType': 'payment'});
      await Future<void>.delayed(Duration.zero);
    }

    test('callbacks from the default constructor ignore the product', () async {
      final log = <String>[];
      await runEvents(CheckoutConfig(
        onOpen: () => log.add('open'),
        onClose: () => log.add('close'),
        onError: (error) => log.add('error:$error'),
      ));
      expect(log, ['open', 'error:boom', 'close']);
    });

    test('callbacks from CheckoutConfig.perProduct receive the product',
        () async {
      final log = <String>[];
      await runEvents(CheckoutConfig.perProduct(
        onOpen: (p) => log.add('open:${p.value}'),
        onClose: (p) => log.add('close:${p.value}'),
        onError: (error, p) => log.add('error:$error:${p.value}'),
      ));
      expect(log, ['open:payment', 'error:boom:rent', 'close:payment']);
    });

    test('onEvent receives the event with its product type', () async {
      final sdk = await createSdk();
      ModalEvent? received;
      sdk.checkout(CheckoutConfig(onEvent: (event) => received = event));
      await Future<void>.delayed(Duration.zero);

      sink!.success({
        'type': 'event',
        'eventType': 'MODAL_PAYMENT_COMPLETED',
        'data': {'autopayEnabled': true},
        'productType': 'payment',
      });
      await Future<void>.delayed(Duration.zero);

      expect(received?.type, ModalEventType.paymentCompleted);
      expect(received?.productType, ProductType.payment);
      expect(received?.data.autopayEnabled, isTrue);
    });

    test('ModalEvent defaults to rent when the product is absent', () {
      final event = ModalEvent.fromMap({
        'eventType': 'MODAL_ONBOARDING_COMPLETED',
        'data': <Object?, Object?>{},
      });
      expect(event.productType, ProductType.rent);
    });
  });
}
