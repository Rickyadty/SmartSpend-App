import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartspend_mobile/data/repositories/local_smartspend_repository.dart';
import 'package:smartspend_mobile/data/services/agent/agent_orchestrator.dart';
import 'package:smartspend_mobile/data/services/settings_storage.dart';
import 'package:smartspend_mobile/main.dart';
import 'package:smartspend_mobile/ui/core/routing/page_transitions.dart';
import 'package:smartspend_mobile/ui/core/state/app_scope.dart';

class _CounterBranch extends StatefulWidget {
  const _CounterBranch({required this.label, super.key});

  final String label;

  @override
  State<_CounterBranch> createState() => _CounterBranchState();
}

class _CounterBranchState extends State<_CounterBranch> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('${widget.label}: $_count'),
          TextButton(
            onPressed: () => setState(() => _count++),
            child: Text('Inc ${widget.label}'),
          ),
        ],
      ),
    );
  }
}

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

FractionalTranslation _translationForBranch(WidgetTester tester, String text) {
  return tester.widget<FractionalTranslation>(
    find
        .ancestor(
          of: find.text(text, skipOffstage: false),
          matching: find.byType(FractionalTranslation, skipOffstage: false),
        )
        .first,
  );
}

Offstage _offstageForBranch(WidgetTester tester, String text) {
  return tester.widget<Offstage>(
    find
        .ancestor(
          of: find.text(text, skipOffstage: false),
          matching: find.byType(Offstage, skipOffstage: false),
        )
        .first,
  );
}

void main() {
  testWidgets(
    'AnimatedBranchContainer animates directionally and preserves branch state',
    (WidgetTester tester) async {
      final branches = const <Widget>[
        _CounterBranch(key: ValueKey('b0'), label: 'Branch0'),
        _CounterBranch(key: ValueKey('b1'), label: 'Branch1'),
        _CounterBranch(key: ValueKey('b2'), label: 'Branch2'),
      ];

      Widget buildApp(int index) {
        return MaterialApp(
          home: Scaffold(
            body: AnimatedBranchContainer(
              currentIndex: index,
              children: branches,
            ),
          ),
        );
      }

      await tester.pumpWidget(buildApp(0));
      await tester.pumpAndSettle();

      // Mutate stateful counter in Branch0.
      await tester.tap(find.text('Inc Branch0'));
      await tester.pump();
      expect(find.text('Branch0: 1'), findsOneWidget);
      expect(_offstageForBranch(tester, 'Branch0: 1').offstage, isFalse);
      expect(_offstageForBranch(tester, 'Branch2: 0').offstage, isTrue);

      // Forward transition: 0 -> 2.
      await tester.pumpWidget(buildApp(2));
      await tester.pump(const Duration(milliseconds: 100));

      expect(_offstageForBranch(tester, 'Branch0: 1').offstage, isFalse);
      expect(_offstageForBranch(tester, 'Branch1: 0').offstage, isTrue);
      expect(_offstageForBranch(tester, 'Branch2: 0').offstage, isFalse);
      expect(
        _translationForBranch(tester, 'Branch2: 0').translation.dx,
        greaterThan(0),
      );
      expect(
        _translationForBranch(tester, 'Branch0: 1').translation.dx,
        lessThan(0),
      );

      await tester.pumpAndSettle();
      expect(_offstageForBranch(tester, 'Branch0: 1').offstage, isTrue);
      expect(_offstageForBranch(tester, 'Branch2: 0').offstage, isFalse);
      expect(
        _translationForBranch(tester, 'Branch2: 0').translation.dx,
        equals(0.0),
      );

      // Reverse transition: 2 -> 0, preserving Branch0's counter state.
      await tester.pumpWidget(buildApp(0));
      await tester.pump(const Duration(milliseconds: 100));

      expect(_offstageForBranch(tester, 'Branch0: 1').offstage, isFalse);
      expect(_offstageForBranch(tester, 'Branch2: 0').offstage, isFalse);
      expect(
        _translationForBranch(tester, 'Branch0: 1').translation.dx,
        lessThan(0),
      );
      expect(
        _translationForBranch(tester, 'Branch2: 0').translation.dx,
        greaterThan(0),
      );

      await tester.pumpAndSettle();
      expect(find.text('Branch0: 1'), findsOneWidget);
      expect(_offstageForBranch(tester, 'Branch0: 1').offstage, isFalse);
      expect(_offstageForBranch(tester, 'Branch2: 0').offstage, isTrue);
    },
  );

  testWidgets(
    'AnimatedBranchContainer switches immediately when animations are disabled',
    (WidgetTester tester) async {
      const branches = <Widget>[Text('Tab A'), Text('Tab B')];

      Widget buildApp(int index) {
        return MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: AnimatedBranchContainer(
                currentIndex: index,
                children: branches,
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildApp(0));
      await tester.pump();
      expect(_offstageForBranch(tester, 'Tab A').offstage, isFalse);
      expect(_offstageForBranch(tester, 'Tab B').offstage, isTrue);

      await tester.pumpWidget(buildApp(1));
      await tester.pump();
      expect(_offstageForBranch(tester, 'Tab A').offstage, isTrue);
      expect(_offstageForBranch(tester, 'Tab B').offstage, isFalse);
    },
  );

  testWidgets(
    'App router animates push/pop, demo entry, tab switches, and settings',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = await _createTestContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(SmartSpendApp(container: container));
      await tester.pumpAndSettle();

      // 1. Welcome -> Masuk (push slide+fade) and back pop.
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SlideTransition), findsWidgets);
      expect(find.byType(FadeTransition), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke Akun'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(
        find.text('Kelola uang saku dan rencana budget kuliah dengan tenang.'),
        findsOneWidget,
      );

      // 2. Welcome -> Demo Dashboard (fade+scale) mounts AnimatedBranchContainer.
      await tester.ensureVisible(find.text('Coba Mode Demo'));
      await tester.tap(find.text('Coba Mode Demo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.byType(AnimatedBranchContainer), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);

      // 3. Tab switch Dashboard -> Transaksi animates mid-flight without error.
      await tester.tap(find.text('Transaksi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Transaksi'), findsOneWidget);

      // 4. Push Settings from floating LiquidGlassAppBar and pop back cleanly.
      await tester.tap(find.byTooltip('Pengaturan profil'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.byType(AnimatedBranchContainer), findsOneWidget);
      expect(find.text('Tambah Transaksi'), findsOneWidget);
    },
  );
}
