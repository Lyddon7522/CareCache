import 'package:carecache/core/cqrs/mediator.dart';
import 'package:carecache/features/scanner/barcode_scanner_screen.dart';
import 'package:carecache/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('manual barcode dialog owns its controller through the exit animation', (
    tester,
  ) async {
    await _pumpScanner(tester);
    await tester.tap(find.text('Enter manually'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0123456789012');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('denying camera access still allows manual entry', (tester) async {
    await _pumpScanner(tester);
    expect(find.byType(BarcodeScanner), findsNothing);

    await tester.tap(find.text('Open scanner'));
    await tester.pump();
    final scanner = tester.widget<BarcodeScanner>(find.byType(BarcodeScanner));
    scanner.controller!.value = const ScannerState(
      status: ScannerStatus.error,
      error: CameraPermissionException(),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('The scanner could not start. You can enter the barcode manually.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Enter manually'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Enter manually'), findsOneWidget);
  });

  test('the decoder preserves saved UPC digits including leading zeroes', () async {
    for (final (format, digits) in [
      (BarcodeFormat.upcA, '042426262624'),
      (BarcodeFormat.upcE, '04242666'),
    ]) {
      final symbol = await BarcodeWriter(format).encode(digits);
      final image = await symbol.toPng(moduleSize: 3);
      final code = await const BarcodeReader().read(image);
      expect(code?.text, digits);
    }
  });
}

Future<void> _pumpScanner(WidgetTester tester) async {
  final router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (context, state) => BarcodeScannerScreen(mediator: Mediator()),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MaterialApp.router(
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}
