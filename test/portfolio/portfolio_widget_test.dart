import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_financial_app/core/localizations/persian_localizations.dart';
import 'package:personal_financial_app/features/portfolio/domain/portfolio_models.dart';
import 'package:personal_financial_app/features/portfolio/domain/portfolio_repository.dart';
import 'package:personal_financial_app/features/portfolio/presentation/asset_detail_screen.dart';
import 'package:personal_financial_app/features/portfolio/presentation/asset_form_screen.dart';
import 'package:personal_financial_app/features/portfolio/presentation/holding_form_screen.dart';
import 'package:personal_financial_app/features/portfolio/presentation/net_worth_screen.dart';
import 'package:personal_financial_app/features/portfolio/presentation/portfolio_screen.dart';
import 'package:personal_financial_app/features/portfolio/presentation/valuation_form_screen.dart';
import 'package:personal_financial_app/features/portfolio/providers/portfolio_providers.dart';
import 'package:personal_financial_app/features/more/presentation/more_screen.dart';

void main() {
  testWidgets('English asset form creates a manual asset', (tester) async {
    final repository = _PortfolioFake();
    await _pumpForm(
      tester,
      repository,
      const Locale('en'),
      const AssetFormScreen(),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Gold');
    await tester.enterText(find.byType(TextFormField).at(1), 'gram');
    await _tapSave(tester);
    expect(repository.assets.values.single.name, 'Gold');
    expect(repository.assets.values.single.valuationCurrencyCode, 'IRR');
  });

  testWidgets('Persian asset form creates a manual asset', (tester) async {
    final repository = _PortfolioFake();
    await _pumpForm(
      tester,
      repository,
      const Locale('fa', 'IR'),
      const AssetFormScreen(),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'طلا');
    await tester.enterText(find.byType(TextFormField).at(1), 'گرم');
    await _tapSave(tester);
    expect(repository.assets.values.single.name, 'طلا');
  });

  testWidgets('Persian holding form stores exact localized quantity', (
    tester,
  ) async {
    final repository = _PortfolioFake()..addAsset(_asset('gold'));
    await _pumpForm(
      tester,
      repository,
      const Locale('fa', 'IR'),
      const HoldingFormScreen(assetId: 'gold'),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '۱۲٫۵');
    await _tapSave(tester);
    expect(repository.assets['gold']!.holdings.single.quantityValue, 1250);
    expect(repository.assets['gold']!.holdings.single.quantityScale, 2);
  });

  testWidgets('English holding form creates an exact quantity', (tester) async {
    final repository = _PortfolioFake()..addAsset(_asset('gold'));
    await _pumpForm(
      tester,
      repository,
      const Locale('en'),
      const HoldingFormScreen(assetId: 'gold'),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '12.5');
    await _tapSave(tester);
    expect(repository.assets['gold']!.holdings.single.quantityValue, 1250);
  });

  testWidgets('English valuation form records total value and date', (
    tester,
  ) async {
    final repository = _PortfolioFake()..addAsset(_asset('gold'));
    await _pumpForm(
      tester,
      repository,
      const Locale('en'),
      const ValuationFormScreen(assetId: 'gold'),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '1234');
    await _tapSave(tester);
    expect(repository.assets['gold']!.latestValuation!.totalValueMinor, 1234);
  });

  testWidgets('Persian valuation form parses localized digits', (tester) async {
    final repository = _PortfolioFake()..addAsset(_asset('gold'));
    await _pumpForm(
      tester,
      repository,
      const Locale('fa', 'IR'),
      const ValuationFormScreen(assetId: 'gold'),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '۱۲۳۴');
    await _tapSave(tester);
    expect(repository.assets['gold']!.latestValuation!.totalValueMinor, 1234);
  });

  testWidgets('archive requires confirmation and retains the asset', (
    tester,
  ) async {
    final repository = _PortfolioFake()..addAsset(_assetWithHolding('gold'));
    await _pumpScreen(
      tester,
      repository,
      const Locale('en'),
      const AssetDetailScreen(assetId: 'gold'),
      location: '/asset',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive asset'));
    await tester.pumpAndSettle();
    expect(find.textContaining('will leave active lists'), findsOneWidget);
    await tester.tap(find.text('Archive asset').last);
    await tester.pumpAndSettle();
    expect(repository.assets['gold']!.isArchived, isTrue);
    expect(repository.assets['gold']!.holdings, hasLength(1));
  });

  testWidgets('portfolio empty and error states are shown', (tester) async {
    final empty = _PortfolioFake();
    await _pumpScreen(
      tester,
      empty,
      const Locale('en'),
      const PortfolioScreen(),
      location: '/portfolio',
    );
    await tester.pumpAndSettle();
    expect(find.text('No assets yet.'), findsOneWidget);

    final failed = _PortfolioFake()..failLists = true;
    await _pumpScreen(
      tester,
      failed,
      const Locale('en'),
      const PortfolioScreen(),
      location: '/portfolio',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load portfolio.'), findsOneWidget);
  });

  testWidgets('summary groups currencies and discloses missing liabilities', (
    tester,
  ) async {
    final repository = _PortfolioFake()
      ..summary = PortfolioSummary(
        asOfDate: DateTime(2026, 1, 1),
        currencyTotals: [
          CurrencyAssetTotal(
            currencyCode: 'IRR',
            totalMinor: BigInt.from(100),
            assetValuationMinor: BigInt.from(70),
            cashBalanceMinor: BigInt.from(30),
          ),
          CurrencyAssetTotal(
            currencyCode: 'USD',
            totalMinor: BigInt.from(25),
            assetValuationMinor: BigInt.zero,
            cashBalanceMinor: BigInt.from(25),
          ),
        ],
      );
    await _pumpScreen(
      tester,
      repository,
      const Locale('fa', 'IR'),
      const NetWorthScreen(),
      location: '/net-worth',
    );
    await tester.pumpAndSettle();
    expect(find.text('IRR'), findsOneWidget);
    expect(find.text('USD'), findsOneWidget);
    expect(
      find.textContaining('بدهی‌ها در این نسخه پیگیری نمی‌شوند'),
      findsOneWidget,
    );
    expect(
      find.textContaining('با یکدیگر جمع یا تبدیل نمی‌شوند'),
      findsOneWidget,
    );
  });

  testWidgets('More exposes portfolio and scoped net-worth destinations', (
    tester,
  ) async {
    final repository = _PortfolioFake();
    await _pumpScreen(
      tester,
      repository,
      const Locale('en'),
      const MoreScreen(),
      location: '/more',
      routes: [
        GoRoute(path: '/more', builder: (context, state) => const MoreScreen()),
        GoRoute(
          path: '/portfolio',
          builder: (context, state) => const PortfolioScreen(),
        ),
        GoRoute(
          path: '/net-worth',
          builder: (context, state) => const NetWorthScreen(),
        ),
      ],
    );
    await tester.scrollUntilVisible(
      find.text('Portfolio'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Portfolio'));
    await tester.pumpAndSettle();
    expect(find.text('No assets yet.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tracked assets estimate'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Tracked assets estimate'));
    await tester.pumpAndSettle();
    expect(find.text('Tracked assets estimate'), findsOneWidget);
  });
}

Future<void> _pumpForm(
  WidgetTester tester,
  _PortfolioFake repository,
  Locale locale,
  Widget form,
) async {
  await _pumpScreen(
    tester,
    repository,
    locale,
    form,
    location: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => context.push('/form'),
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
      GoRoute(path: '/form', builder: (context, state) => form),
    ],
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  _PortfolioFake repository,
  Locale locale,
  Widget screen, {
  required String location,
  List<GoRoute>? routes,
}) async {
  final router = GoRouter(
    initialLocation: location,
    routes:
        routes ??
        [GoRoute(path: location, builder: (context, state) => screen)],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [portfolioRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('fa', 'IR')],
        localizationsDelegates: const [
          CustomPersianMaterialLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  final save = find.byType(FilledButton);
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
}

Asset _asset(String id) => Asset(
  id: id,
  name: id,
  assetClass: AssetClass.gold,
  quantityUnit: 'gram',
  valuationCurrencyCode: 'IRR',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Asset _assetWithHolding(String id) => Asset(
  id: id,
  name: id,
  assetClass: AssetClass.gold,
  quantityUnit: 'gram',
  valuationCurrencyCode: 'IRR',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  holdings: [_holdingForTest('h1', id)],
);

Holding _holdingForTest(String id, String assetId) =>
    Holding(id: id, assetId: assetId, quantityValue: 1, quantityScale: 0);

class _PortfolioFake implements PortfolioRepository {
  final Map<String, Asset> assets = {};
  bool failLists = false;
  PortfolioSummary summary = PortfolioSummary(
    asOfDate: DateTime(2026),
    currencyTotals: const [],
  );

  void addAsset(Asset asset) => assets[asset.id] = asset;

  @override
  Future<List<Asset>> getAssets({bool includeArchived = false}) async {
    if (failLists) throw StateError('test list failure');
    return assets.values
        .where((asset) => includeArchived || !asset.isArchived)
        .toList();
  }

  @override
  Future<Asset?> getAsset(String id, {DateTime? asOfDate}) async => assets[id];

  @override
  Future<void> createAsset(
    Asset asset, {
    Holding? initialHolding,
    AssetValuation? initialValuation,
  }) async {
    assets[asset.id] = Asset(
      id: asset.id,
      name: asset.name,
      assetClass: asset.assetClass,
      quantityUnit: asset.quantityUnit,
      valuationCurrencyCode: asset.valuationCurrencyCode,
      createdAt: asset.createdAt,
      updatedAt: asset.updatedAt,
      holdings: initialHolding == null ? [] : [initialHolding],
      valuations: initialValuation == null ? [] : [initialValuation],
      latestValuation: initialValuation,
    );
  }

  @override
  Future<void> updateAssetName(String id, String name) async {
    final previous = assets[id]!;
    assets[id] = Asset(
      id: previous.id,
      name: name,
      assetClass: previous.assetClass,
      quantityUnit: previous.quantityUnit,
      valuationCurrencyCode: previous.valuationCurrencyCode,
      createdAt: previous.createdAt,
      updatedAt: DateTime.now(),
      holdings: previous.holdings,
      valuations: previous.valuations,
      latestValuation: previous.latestValuation,
    );
  }

  @override
  Future<void> archiveAsset(String id) async {
    final previous = assets[id]!;
    assets[id] = Asset(
      id: previous.id,
      name: previous.name,
      assetClass: previous.assetClass,
      quantityUnit: previous.quantityUnit,
      valuationCurrencyCode: previous.valuationCurrencyCode,
      createdAt: previous.createdAt,
      updatedAt: DateTime.now(),
      isArchived: true,
      holdings: previous.holdings,
      valuations: previous.valuations,
      latestValuation: previous.latestValuation,
    );
  }

  @override
  Future<void> saveHolding(Holding holding) async {
    final previous = assets[holding.assetId]!;
    final holdings = [...previous.holdings];
    final index = holdings.indexWhere((item) => item.id == holding.id);
    if (index < 0) {
      holdings.add(holding);
    } else {
      holdings[index] = holding;
    }
    assets[holding.assetId] = _copy(previous, holdings: holdings);
  }

  @override
  Future<void> saveValuation(AssetValuation valuation) async {
    final previous = assets[valuation.assetId]!;
    assets[valuation.assetId] = _copy(
      previous,
      valuations: [valuation, ...previous.valuations],
      latestValuation: valuation,
    );
  }

  @override
  Future<PortfolioSummary> getSummary({DateTime? asOfDate}) async => summary;
}

Asset _copy(
  Asset source, {
  List<Holding>? holdings,
  List<AssetValuation>? valuations,
  AssetValuation? latestValuation,
}) => Asset(
  id: source.id,
  name: source.name,
  assetClass: source.assetClass,
  quantityUnit: source.quantityUnit,
  valuationCurrencyCode: source.valuationCurrencyCode,
  createdAt: source.createdAt,
  updatedAt: DateTime.now(),
  isArchived: source.isArchived,
  holdings: holdings ?? source.holdings,
  valuations: valuations ?? source.valuations,
  latestValuation: latestValuation ?? source.latestValuation,
);
