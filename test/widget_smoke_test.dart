import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirza_shop/core/models/product.dart';
import 'package:mirza_shop/core/providers/providers.dart';
import 'package:mirza_shop/core/services/app_services.dart';
import 'package:mirza_shop/features/screens/about_screen.dart';
import 'package:mirza_shop/features/screens/backup_screen.dart';
import 'package:mirza_shop/features/screens/cashier_screen.dart';
import 'package:mirza_shop/features/screens/categories_screen.dart';
import 'package:mirza_shop/features/screens/connection_screen.dart';
import 'package:mirza_shop/features/screens/logs_screen.dart';
import 'package:mirza_shop/features/screens/product_details_screen.dart';
import 'package:mirza_shop/features/screens/product_form_screen.dart';
import 'package:mirza_shop/features/screens/recycle_bin_screen.dart';
import 'package:mirza_shop/features/screens/settings_screen.dart';
import 'package:mirza_shop/main.dart';

late AppServices services;
late Directory tmp;

Future<void> _seed() async {
  final now = DateTime.now();
  final cats = services.categories.all();
  for (var i = 0; i < 30; i++) {
    services.products.insert(Product(
      name: 'محصول آزمایشی $i',
      price: 1000 * (i + 1),
      purchasePrice: 800 * (i + 1),
      barcode: '62600000${i.toString().padLeft(5, '0')}',
      categoryId: cats[i % cats.length].id,
      stock: i.toDouble(),
      minStock: 5,
      description: 'توضیحات $i',
      createdAt: now,
      updatedAt: now,
    ));
  }
}

Widget _app(Widget? home) => ProviderScope(
      overrides: [servicesProvider.overrideWithValue(services)],
      child: MirzaApp(home: home),
    );

Future<void> _pumpFrames(WidgetTester tester, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    tmp = await Directory.systemTemp.createTemp('mirza_widget_');
    services = await AppServices.init(rootOverride: tmp.path);
    services.settingsRepo.save(services.settingsRepo.load().merge({'onboardingDone': true, 'linkHostOnStart': false, 'linkAutoConnect': false}));
    await _seed();
  });

  tearDownAll(() async {
    services.closeDb();
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  for (final size in const [Size(400, 860), Size(1440, 900)]) {
    final label = size.width < 600 ? 'phone' : 'desktop';

    testWidgets('main shell renders ($label)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(null));
      await _pumpFrames(tester);
      // layout errors are reported by the test framework itself
      expect(find.textContaining('محصول آزمایشی'), findsWidgets);

      if (label == 'desktop') {
        // Select a product → details pane.
        await tester.tap(find.textContaining('محصول آزمایشی 0').first);
        await _pumpFrames(tester, 5);
        // layout errors are reported by the test framework itself
        expect(find.byType(ProductDetailsView), findsOneWidget);
      }

      // Visit POS, purchases and reports.
      for (final t in ['فروش', 'خرید', 'گزارش‌ها']) {
        final f = find.text(t);
        if (f.evaluate().isNotEmpty) {
          await tester.tap(f.first);
          await _pumpFrames(tester, 5);
          // layout errors are reported by the test framework itself
        }
      }
      await _unmount(tester);
    });

    final pages = <String, Widget>{
      'settings': const SettingsScreen(),
      'backup': const BackupScreen(),
      'connection': const ConnectionScreen(),
      'cashier': const CashierScreen(),
      'categories': const CategoriesScreen(),
      'recycle': const RecycleBinScreen(),
      'about': const AboutScreen(),
      'logs': const LogsScreen(),
      'form': const ProductFormScreen(),
    };
    pages.forEach((name, page) {
      testWidgets('$name page renders ($label)', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(_app(page));
        await _pumpFrames(tester, 8);
        // layout errors are reported by the test framework itself
        await _unmount(tester);
      });
    });

    testWidgets('english / LTR renders ($label)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      services.settingsRepo.save(services.settingsRepo.load().merge({'language': 'en'}));
      await tester.pumpWidget(_app(null));
      await _pumpFrames(tester);
      // layout errors are reported by the test framework itself
      expect(find.textContaining('محصول آزمایشی'), findsWidgets);
      await _unmount(tester);
      services.settingsRepo.save(services.settingsRepo.load().merge({'language': 'fa'}));
    });
  }
}
