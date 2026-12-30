import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartspend_mobile/data/repositories/local_smartspend_repository.dart';
import 'package:smartspend_mobile/data/services/agent/agent_orchestrator.dart';
import 'package:smartspend_mobile/data/services/settings_storage.dart';
import 'package:smartspend_mobile/main.dart';
import 'package:smartspend_mobile/ui/core/state/app_scope.dart';

Future<AppContainer> _createTestContainer() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final repo = LocalSmartSpendRepository(prefs: prefs);
  final settings = SettingsStorage(prefs: prefs);
  final orchestrator = SmartSpendAgentOrchestrator(
    repository: repo,
    settingsStorage: settings,
  );
  final container = AppContainer(
    repository: repo,
    settingsStorage: settings,
    orchestrator: orchestrator,
    enableRealtimeGlass: false,
  );
  await container.authVm.initialize();
  return container;
}

void main() {
  testWidgets(
    'Welcome interactive demo proposal transitions and full demo E2E flow on mobile viewport',
    (WidgetTester tester) async {
      // Standard mobile viewport (390x844) to catch layout overflows.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = await _createTestContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(SmartSpendApp(container: container));
      await tester.pumpAndSettle();

      // 1. Verify Welcome screen hero & interactive demo proposal transitions
      expect(
        find.text('Kelola uang saku dan rencana budget kuliah dengan tenang.'),
        findsOneWidget,
      );
      expect(find.text('Menunggu persetujuan'), findsOneWidget);

      await tester.ensureVisible(find.text('Setujui'));
      await tester.tap(find.text('Setujui'));
      await tester.pumpAndSettle();
      expect(find.text('Diterapkan (contoh)'), findsOneWidget);

      await tester.ensureVisible(find.text('Ulangi'));
      await tester.tap(find.text('Ulangi'));
      await tester.pumpAndSettle();
      expect(find.text('Menunggu persetujuan'), findsOneWidget);

      // 2. Enter Demo Mode -> Dashboard
      await tester.ensureVisible(find.text('Coba Mode Demo'));
      await tester.tap(find.text('Coba Mode Demo'));
      await tester.pumpAndSettle();

      expect(find.byType(LiquidGlassScaffold), findsOneWidget);
      expect(find.byType(LiquidGlassAppBar), findsOneWidget);
      // LiquidGlassScaffold invokes nav.buildGlassPillBar(...) directly when
      // pillStyle.mode is `both`, mounting the dual-pipeline morph pill bar.
      expect(find.text('Ringkas'), findsWidgets);
      expect(find.text('Transaksi'), findsWidgets);
      expect(find.text('Budget'), findsWidgets);
      expect(find.text('AI'), findsWidgets);
      expect(find.text('Setujui'), findsWidgets);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Distribusi Pengeluaran'), findsOneWidget);
      expect(find.text('Pemasukan'), findsOneWidget);

      // 3. Switch to Transaksi tab and add a new expense
      await tester.tap(find.text('Transaksi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tambah Transaksi'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, '50000'), '45000');
      await tester.enterText(
        find.widgetWithText(TextField, 'Contoh: Makan siang di kantin'),
        'Kopi tugas akhir',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Kopi tugas akhir'), findsOneWidget);

      // 4. Switch to AI tab, approve the seeded pending proposal, and test sending a prompt
      await tester.tap(find.text('AI'));
      await tester.pumpAndSettle();

      expect(find.text('SmartSpend AI'), findsOneWidget);
      expect(find.text('Analisis Lokal'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Setujui & Terapkan').first,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Setujui & Terapkan').first);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Tanya analisis atau rencana budget...'),
        'Hitung berapa kapasitas tabungan saya bulan ini.',
      );
      await tester.tap(find.text('Kirim'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Kapasitas tabungan aman bulan ini'),
        findsOneWidget,
      );

      // 5. Navigate to Approvals tab and verify executed proposal exists
      await tester.tap(find.text('Setujui'));
      await tester.pumpAndSettle();

      expect(find.text('Persetujuan Proposal'), findsOneWidget);
      final executedChip = find.textContaining('Diterapkan (');
      await tester.ensureVisible(executedChip);
      await tester.pumpAndSettle();
      await tester.tap(executedChip);
      await tester.pumpAndSettle();
      expect(find.text('Diterapkan'), findsWidgets);

      // 6. Navigate to Budget tab and verify budgets render cleanly
      await tester.tap(find.text('Budget'));
      await tester.pumpAndSettle();
      expect(find.text('Budget Kategori'), findsOneWidget);
    },
  );
}
