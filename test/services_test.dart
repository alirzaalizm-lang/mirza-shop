import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirza_shop/core/config/app_paths.dart';
import 'package:mirza_shop/core/database/app_database.dart';
import 'package:mirza_shop/core/models/product.dart';
import 'package:mirza_shop/core/providers/providers.dart';
import 'package:mirza_shop/core/repositories/backup_repository.dart';
import 'package:mirza_shop/core/repositories/product_repository.dart';
import 'package:mirza_shop/core/services/backup_service.dart';
import 'package:mirza_shop/core/services/link_service.dart';
import 'package:mirza_shop/core/repositories/category_repository.dart';
import 'package:mirza_shop/core/services/maintenance_service.dart';
import 'package:mirza_shop/core/services/sync_service.dart';
import 'package:path/path.dart' as p;

Product _p(String name, int price, {String? barcode, double stock = 0}) {
  final now = DateTime.now();
  return Product(id: null, name: name, price: price, barcode: barcode, stock: stock, createdAt: now, updatedAt: now);
}

void main() {
  group('backup', () {
    late Directory tmp;
    late AppPaths paths;
    late AppDatabase db;
    late BackupService backups;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('mirza_test_');
      paths = AppPaths(p.join(tmp.path, 'MirzaShop'));
      await paths.ensure();
      db = AppDatabase.open(paths.databaseFile);
      backups = BackupService(paths, () => db);
    });

    tearDown(() async {
      try {
        db.close();
      } catch (_) {}
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    });

    test('create → modify → restore round trip (plain & encrypted)', () async {
      final seed = ProductRepository(db);
      seed.insert(_p('شیر کم‌چرب', 25000, barcode: '6260000000011'));
      seed.insert(_p('نان', 8000, barcode: '6260000000028'));
      await File(p.join(paths.images, 'p_1.jpg')).writeAsBytes(List.filled(200, 7));

      for (final password in [null, 'secret-123']) {
        final repo = ProductRepository(db);
        final rec = await backups.createBackup(password: password);
        expect(File(rec.filePath).existsSync(), isTrue);
        expect(rec.productCount, 2);
        expect(rec.encrypted, password != null);
        expect(p.basename(rec.filePath), matches(RegExp(r'^MirzaShop_manual_\d{8}_\d{6}\.msbak$')));

        // Change data after the backup.
        repo.insert(_p('چای', 120000, barcode: 'X-${password ?? 'plain'}'));
        expect(repo.count(), 3);

        if (password != null) {
          await expectLater(backups.prepareRestore(rec.filePath), throwsA(isA<BackupException>().having((e) => e.code, 'code', 'password-required')));
          await expectLater(
              backups.prepareRestore(rec.filePath, password: 'wrong'), throwsA(isA<BackupException>().having((e) => e.code, 'code', 'wrong-password')));
        }
        final prepared = await backups.prepareRestore(rec.filePath, password: password);
        expect(prepared.manifest.productCount, 2);
        db.close();
        await backups.applyRestore(prepared);
        db = AppDatabase.open(paths.databaseFile);
        final restored = ProductRepository(db);
        expect(restored.count(), 2);
        expect(restored.findByBarcode('6260000000011')?.name, 'شیر کم‌چرب');
        expect(File(p.join(paths.images, 'p_1.jpg')).existsSync(), isTrue);
        expect(MaintenanceService.check(db).fileOk, isTrue);
        backups.syncWithFolder();
      }
    });

    test('invalid file is rejected', () async {
      final f = File(p.join(tmp.path, 'bad.msbak'));
      await f.writeAsString('not a zip file at all, definitely not');
      await expectLater(backups.prepareRestore(f.path), throwsA(isA<BackupException>()));
    });

    test('retention keeps manual backups and limits automatic ones', () {
      final r = BackupRepository(db);
      final now = DateTime(2026, 12, 5, 12);
      for (var i = 0; i < 60; i++) {
        final f = File(p.join(paths.backup, 'MirzaShop_daily_$i.msbak'))..writeAsStringSync('x' * 100);
        r.add(
            createdAt: now.subtract(Duration(days: i)),
            filePath: f.path,
            appVersion: '1.0.0',
            productCount: 1,
            kind: BackupKind.daily,
            sizeBytes: 100,
            encrypted: false);
      }
      final m = File(p.join(paths.backup, 'MirzaShop_manual_old.msbak'))..writeAsStringSync('x' * 100);
      r.add(
          createdAt: now.subtract(const Duration(days: 400)),
          filePath: m.path,
          appVersion: '1.0.0',
          productCount: 1,
          kind: BackupKind.manual,
          sizeBytes: 100,
          encrypted: false);
      backups.pruneAutoBackups(now: now);
      final left = r.all();
      expect(left.where((b) => b.kind == BackupKind.manual).length, 1);
      final autos = left.where((b) => b.kind != BackupKind.manual).length;
      expect(autos, lessThanOrEqualTo(7 + 5 + 6));
      expect(autos, greaterThanOrEqualTo(7));
      // newest automatic backup must survive
      expect(left.any((b) => b.createdAt == now), isTrue);
    });

    test('isDue schedule', () {
      final now = DateTime(2026, 12, 5, 10);
      expect(BackupService.isDue(mode: 'off', lastAt: null, now: now), isFalse);
      expect(BackupService.isDue(mode: 'daily', lastAt: null, now: now), isTrue);
      expect(BackupService.isDue(mode: 'daily', lastAt: DateTime(2026, 12, 5, 8).millisecondsSinceEpoch, now: now), isFalse);
      expect(BackupService.isDue(mode: 'daily', lastAt: DateTime(2026, 12, 4, 23).millisecondsSinceEpoch, now: now), isTrue);
      expect(BackupService.isDue(mode: 'weekly', lastAt: DateTime(2026, 12, 1).millisecondsSinceEpoch, now: now), isFalse);
      expect(BackupService.isDue(mode: 'weekly', lastAt: DateTime(2026, 11, 27).millisecondsSinceEpoch, now: now), isTrue);
    });
  });

  group('link', () {
    test('pairing uri round trip', () {
      const pairing = LinkPairing(host: '192.168.1.20', port: 47800, code: '123456', name: 'Shop PC', deviceId: 'abc123');
      final uri = pairing.toUri();
      expect(uri, startsWith('mirzashop://link?'));
      final back = LinkPairing.parse(uri)!;
      expect(back.host, '192.168.1.20');
      expect(back.port, 47800);
      expect(back.code, '123456');
      expect(back.name, 'Shop PC');
      expect(back.deviceId, 'abc123');
      expect(LinkPairing.parse('https://example.com'), isNull);
      expect(LinkPairing.parse('mirzashop://link?h=1.2.3.4'), isNull);
      expect(LinkService.newCode().length, 6);
    });

    test('host ↔ client over loopback: hello, scan → result, wrong code denied', () async {
      final host = LinkService(deviceId: 'pc1', deviceName: 'PC');
      host.lookup = (code) async => code == '111' ? {'name': 'شیر', 'price': 25000} : null;
      await host.startHost(port: 47890, code: '654321');
      final client = LinkService(deviceId: 'ph1', deviceName: 'Phone');
      try {
        final bad = await client.connect(const LinkPairing(host: '127.0.0.1', port: 47890, code: '000000', name: 'PC', deviceId: 'pc1'));
        expect(bad, isFalse);
        final ok = await client.connect(const LinkPairing(host: '127.0.0.1', port: 47890, code: '654321', name: 'PC', deviceId: 'pc1'));
        expect(ok, isTrue);
        expect(client.status, LinkStatus.connected);
        expect(client.hostName, 'PC');

        final hostScan = host.events.firstWhere((e) => e is LinkScanEvent);
        final result = client.events.firstWhere((e) => e is LinkResultEvent);
        client.sendScan('111');
        final se = await hostScan.timeout(const Duration(seconds: 5)) as LinkScanEvent;
        expect(se.code, '111');
        final re = await result.timeout(const Duration(seconds: 5)) as LinkResultEvent;
        expect(re.code, '111');
        expect(re.product?['name'], 'شیر');
        expect(host.peers.length, 1);
      } finally {
        await client.disconnect();
        await host.stopHost();
      }
    });
  });

  group('sync', () {
    test('phone ↔ PC two-way product sync over loopback (merge, newest wins, images, idempotent)', () async {
      final tmp = await Directory.systemTemp.createTemp('mirza_sync_');
      final pcPaths = AppPaths(p.join(tmp.path, 'pc'));
      final phPaths = AppPaths(p.join(tmp.path, 'phone'));
      await pcPaths.ensure();
      await phPaths.ensure();
      final pcDb = AppDatabase.open(pcPaths.databaseFile);
      final phDb = AppDatabase.open(phPaths.databaseFile);
      final pcRepo = ProductRepository(pcDb), phRepo = ProductRepository(phDb);
      final pcCats = CategoryRepository(pcDb), phCats = CategoryRepository(phDb);

      // PC: an old copy of «شیر» + bread with an image.
      final milkPc = pcRepo.insert(_p('شیر', 20000, barcode: '111'));
      final old = DateTime.now().subtract(const Duration(days: 2)).millisecondsSinceEpoch;
      pcRepo.setTimestamps(milkPc.id!, createdAt: old, updatedAt: old);
      await File(p.join(pcPaths.images, 'pc_bread.jpg')).writeAsBytes([1, 2, 3, 4]);
      pcRepo.insert(_p('نان', 5000).copyWith(imagePath: 'images/pc_bread.jpg'));

      // Phone: a newer price for «شیر» + yoghurt in a custom category with an image.
      phRepo.insert(_p('شیر', 25000, barcode: '111'));
      final cat = phCats.create('دسته تست', icon: 3, color: 0xFF112233);
      await File(p.join(phPaths.images, 'p_yog.jpg')).writeAsBytes([9, 8, 7]);
      phRepo.insert(_p('ماست', 30000, barcode: '222').copyWith(categoryId: cat.id, imagePath: 'images/p_yog.jpg'));

      final host = LinkService(deviceId: 'pc1', deviceName: 'PC')
        ..sync = SyncService(products: () => pcRepo, categories: () => pcCats, paths: pcPaths);
      final phone = LinkService(deviceId: 'ph1', deviceName: 'Phone')
        ..autoSync = false
        ..sync = SyncService(products: () => phRepo, categories: () => phCats, paths: phPaths);
      await host.startHost(port: 47891, code: '112233');
      try {
        expect(await phone.connect(const LinkPairing(host: '127.0.0.1', port: 47891, code: '112233', name: 'PC', deviceId: 'pc1')), isTrue);

        // Computer → phone «open scanner» command.
        final open = phone.events.firstWhere((e) => e is LinkOpenScannerEvent);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(host.openScannerOnPhones(), 1);
        await open.timeout(const Duration(seconds: 5));

        final hostDone = host.events.firstWhere((e) => e is LinkSyncEvent);
        final sum = await phone.syncNow();
        expect(sum, isNotNull);
        await hostDone.timeout(const Duration(seconds: 5));

        // Computer received the yoghurt (+ category + image) and the newer milk price.
        expect(sum!.toComputer.added, 1);
        expect(sum.toComputer.updated, 1);
        expect(pcRepo.count(), 3);
        expect(pcRepo.findByBarcode('111')!.price, 25000);
        final yogPc = pcRepo.findByBarcode('222')!;
        expect(yogPc.categoryName, 'دسته تست');
        expect(File(p.join(pcPaths.images, 'p_yog.jpg')).readAsBytesSync(), [9, 8, 7]);

        // Phone received the bread and its image; its milk stays at the newer price.
        expect(sum.toPhone.added, 1);
        expect(phRepo.count(), 3);
        expect(phRepo.findByBarcode('111')!.price, 25000);
        expect(File(p.join(phPaths.images, 'pc_bread.jpg')).readAsBytesSync(), [1, 2, 3, 4]);

        // A second sync changes nothing.
        final again = await phone.syncNow();
        expect(again!.toComputer.changed, 0);
        expect(again.toPhone.changed, 0);
        expect(pcRepo.count(), 3);
        expect(phRepo.count(), 3);

        // Wrong code cannot use the sync endpoints.
        final c = HttpClient();
        final req = await c.getUrl(Uri.parse('http://127.0.0.1:47891/sync/pull'));
        req.headers.set('x-mirza-code', '000000');
        final res = await req.close();
        expect(res.statusCode, HttpStatus.forbidden);
        await res.drain<void>();
        c.close(force: true);
      } finally {
        await phone.disconnect();
        await host.stopHost();
        pcDb.close();
        phDb.close();
        try {
          await tmp.delete(recursive: true);
        } catch (_) {}
      }
    });
  });

  group('cart', () {
    test('CartNotifier add / qty / price / remove / totals', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(cartProvider.notifier);
      final now = DateTime.now();
      final a = Product(id: 1, name: 'A', price: 10000, purchasePrice: 7000, createdAt: now, updatedAt: now, stock: 5);
      final b = Product(id: 2, name: 'B', price: 2500, purchasePrice: 2000, createdAt: now, updatedAt: now);
      n.addProduct(a, purchase: false);
      n.addProduct(a, purchase: false);
      n.addProduct(b, purchase: false);
      expect(c.read(cartProvider).length, 2);
      expect(n.total, 2 * 10000 + 2500);
      expect(n.itemCount, 3);
      n.increment(2, 2);
      expect(n.total, 20000 + 7500);
      n.setPrice(1, 9000);
      expect(n.total, 18000 + 7500);
      n.setQuantity(2, 0);
      expect(c.read(cartProvider).length, 1);
      final line = c.read(cartProvider).first;
      n.remove(1);
      expect(c.read(cartProvider), isEmpty);
      n.restoreLine(line, 0);
      expect(c.read(cartProvider).single.productId, 1);
      final pn = c.read(purchaseCartProvider.notifier);
      pn.addProduct(a, purchase: true);
      expect(pn.total, 7000);
      expect(c.read(cartProvider).length, 1, reason: 'purchase list is separate from the sales cart');
    });
  });
}
