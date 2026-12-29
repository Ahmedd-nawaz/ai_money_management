// Phase 17: dirty-form dialog redesign, zero language leakage,
// auth header, splash loading screen, motion, Gemini proxy
// (signed-in only, server key), migration/function static checks.
import 'dart:io';

import 'package:ai_money_management/app/strings.dart';
import 'package:ai_money_management/app/theme.dart';
import 'package:ai_money_management/app/translations.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/gemini_service.dart';
import 'package:ai_money_management/features/ai/zakat_chat.dart';
import 'package:ai_money_management/features/auth/auth_screens.dart';
import 'package:ai_money_management/features/insights/ai_assistant_service.dart';
import 'package:ai_money_management/main.dart';
import 'package:ai_money_management/shared/motion.dart';
import 'package:ai_money_management/shared/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  tearDown(() => currentAppLanguage = 'en');

  group('dirty-form dialog (Ahmed Phase 17 bug)', () {
    Future<void> pumpGuard(
      WidgetTester tester, {
      required String language,
      required void Function() onSave,
      double width = 320,
      double textScale = 2,
    }) async {
      currentAppLanguage = language;
      tester.view.physicalSize = Size(width, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: appLightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: Directionality(
              textDirection: language == 'ur'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: child!,
            ),
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FormSheetGuard(
                        isDirty: () => true,
                        onSave: (_) => onSave(),
                        child: Scaffold(
                          body: Builder(
                            builder: (inner) => Center(
                              child: ElevatedButton(
                                key: const ValueKey('close_form'),
                                onPressed: () => Navigator.of(inner).maybePop(),
                                child: const Text('close'),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('close_form')));
      await tester.pumpAndSettle();
    }

    for (final language in ['en', 'roman', 'ur']) {
      testWidgets('stacked 48dp+ choices, no overflow ($language)', (
        tester,
      ) async {
        var saved = 0;
        await pumpGuard(tester, language: language, onSave: () => saved++);
        expect(tester.takeException(), isNull);
        for (final key in ['dirty_save', 'dirty_keep', 'dirty_delete']) {
          final finder = find.byKey(ValueKey(key));
          expect(finder, findsOneWidget, reason: '$language $key');
          expect(
            tester.getSize(finder).height,
            greaterThanOrEqualTo(48),
            reason: '$language $key height',
          );
        }
        // Keep editing: dialog closes, form stays.
        await tester.tap(find.byKey(const ValueKey('dirty_keep')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('close_form')), findsOneWidget);
        expect(saved, 0);
        // Save entry: onSave runs.
        await tester.tap(find.byKey(const ValueKey('close_form')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('dirty_save')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('dirty_save')));
        await tester.pumpAndSettle();
        expect(saved, 1);
        // Delete it: form page pops.
        await tester.tap(find.byKey(const ValueKey('close_form')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('dirty_delete')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('dirty_delete')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('close_form')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('zero language leakage', () {
    final romanMarkers = RegExp(
      r'\b(hisaab|qist|dost|kharcha|mahina|mahine|dene|lene|hai|hain|karein|bata|yaad|banday|bari|khaali|cheezein)\b',
      caseSensitive: false,
    );
    String stripQuoted(String s) => s
        .replaceAll(RegExp(r'"[^"]*"'), '')
        .replaceAll('Udhar Khata', '')
        .replaceAll('Zakat', '')
        .replaceAll('Committee', '');

    test('English strings carry no Roman Urdu markers', () {
      for (final entry in kUiTranslations.entries) {
        // Roman-source keys are translated via kRomanToEnglish.
        if (kRomanToEnglish.containsKey(entry.key)) continue;
        expect(
          romanMarkers.hasMatch(stripQuoted(entry.key)),
          isFalse,
          reason: 'EN source leaks Roman: ${entry.key}',
        );
      }
      for (final entry in kRomanToEnglish.entries) {
        expect(
          romanMarkers.hasMatch(stripQuoted(entry.value)),
          isFalse,
          reason: 'EN translation leaks Roman: ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('Urdu strings carry no unapproved Latin words', () {
      const allow = {
        'ai',
        'pkr',
        'google',
        'gemini',
        'easypaisa',
        'jazzcash',
        'json',
        'csv',
        'macbook',
        'whatsapp',
        'undo',
        'edit',
        'plan',
        'trash',
        'profile',
        'language',
        'english',
        'roman',
        'urdu',
        'committee',
        'bc',
        'zakat',
        'udhar',
        'khata',
        'cash',
        'g',
        'kg',
        'apgjsa',
        'xaus',
        'com',
        'gold',
        'api',
        'exchangerate',
        'sarafa',
        'nisab',
        'tola',
        'fatwa',
        'haul',
        'qist',
        'banday',
        'mahine',
        'meri',
        'bari',
        'month',
        'shuru',
        'ki',
        'hai',
        'har',
        'th',
        'asim',
        'se',
        'liye',
        'rashid',
        'hazar',
        'manga',
        'aaj',
        'ka',
        'khana',
        'khaya',
        'ke',
        'bnao',
        'ahmed',
        'bheje',
        'bina',
        'date',
        'agle',
        'saal',
        'de',
        'di',
        'kitni',
        'banti',
        'budget',
        'monthly',
        'leni',
        'savings',
        'target',
        'dec',
        'money',
        'management',
        'app',
        'store',
        'play',
        'revenuecat',
        'supabase',
        'auth',
        'edge',
        'function',
        'ids',
        'sha',
        'docs',
        'phase',
        'setup',
        'md',
        'url',
        'anon',
        'publishable',
        'redirect',
        'urls',
        'sql',
        'delete',
        'account',
        'karat',
        'gram',
        'nahi',
        'hain',
        'is',
        'par',
        'kitna',
        'kharcha',
        'hua',
        'lakh',
        'proxy',
        'k',
        's',
        'n',
      };
      for (final entry in kUiTranslations.entries) {
        final urdu = entry.value.$2.replaceAll(RegExp(r'\{[^}]*\}'), '');
        final words = RegExp(r'[A-Za-z]+').allMatches(urdu);
        for (final w in words) {
          expect(
            allow.contains(w.group(0)!.toLowerCase()),
            isTrue,
            reason: 'Urdu leaks Latin "${w.group(0)}" in: ${entry.key}',
          );
        }
      }
    });

    test('guided zakat + local AI follow selected language', () {
      final data = AppData(
        accounts: [Account(id: 'a', name: 'Cash', type: AccountType.cash)],
      );
      currentAppLanguage = 'en';
      expect(zakatOpeningQuestion(data), contains('how much gold'));
      expect(zakatOpeningQuestion(data), isNot(contains('sona kitna')));
      expect(greetingReply('salam'), contains('How are you'));
      currentAppLanguage = 'roman';
      expect(zakatOpeningQuestion(data), contains('sona kitna hai'));
      expect(greetingReply('salam'), contains('Kaisay hain'));
      currentAppLanguage = 'ur';
      expect(zakatOpeningQuestion(data), contains('سونا'));
      expect(greetingReply('salam'), contains('کیسے ہیں'));
    });
  });

  group('auth header (Welcome back centered)', () {
    Future<void> pumpAuth(
      WidgetTester tester,
      Widget screen,
      String language, {
      bool dark = false,
    }) async {
      currentAppLanguage = language;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: appLightTheme,
            darkTheme: appDarkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) => Directionality(
              textDirection: language == 'ur'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: child!,
            ),
            home: screen,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('login: logo + Welcome back + tagline centered (en)', (
      tester,
    ) async {
      await pumpAuth(tester, const LoginScreen(), 'en');
      expect(find.byType(AppLogo), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(
        find.text('Log in and continue tracking your daily expenses'),
        findsOneWidget,
      );
      final logoCenter = tester.getCenter(find.byType(AppLogo)).dx;
      final titleCenter = tester.getCenter(find.text('Welcome back')).dx;
      expect((logoCenter - titleCenter).abs(), lessThan(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('signup tagline exact + localized roman/ur, dark', (
      tester,
    ) async {
      await pumpAuth(tester, const SignUpScreen(), 'en', dark: true);
      expect(
        find.text('Sign up and start tracking your daily expenses'),
        findsOneWidget,
      );
      await pumpAuth(tester, const SignUpScreen(), 'roman');
      expect(
        find.text(
          'Sign up karein aur apne roz ke kharche track karna shuru karein',
        ),
        findsOneWidget,
      );
      await pumpAuth(tester, const SignUpScreen(), 'ur');
      expect(find.textContaining('سائن اپ'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('splash loading screen', () {
    testWidgets('logo, app name under logo, spinner under name', (
      tester,
    ) async {
      currentAppLanguage = 'en';
      await tester.pumpWidget(
        MaterialApp(theme: appLightTheme, home: const AppLoadingScreen()),
      );
      await tester.pump();
      expect(find.byType(AppLogo), findsOneWidget);
      expect(find.text('AI Money Management'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final logoY = tester.getCenter(find.byType(AppLogo)).dy;
      final nameY = tester.getCenter(find.text('AI Money Management')).dy;
      final spinnerY = tester
          .getCenter(find.byType(CircularProgressIndicator))
          .dy;
      expect(nameY, greaterThan(logoY));
      expect(spinnerY, greaterThan(nameY));
    });
  });

  group('motion', () {
    testWidgets('reduced motion renders final states', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appLightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const Scaffold(
            body: Column(
              children: [
                StaggeredFadeIn(index: 3, child: Text('staggered')),
                SuccessCheck(size: 24),
                PressScale(child: Text('press')),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('staggered'), findsOneWidget);
      expect(find.byType(SuccessCheck), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('gemini proxy (signed-in only)', () {
    AppData data() => AppData(
      accounts: [Account(id: 'a', name: 'Cash', type: AccountType.cash)],
    );

    test('guest is not configured and gets sign-in prompt', () async {
      final service = GeminiAiService();
      expect(service.isConfigured, isFalse);
      await expectLater(
        service.ask(question: 'hi', data: data(), now: DateTime(2026, 12, 29)),
        throwsA(
          isA<AiException>().having(
            (e) => e.kind,
            'kind',
            AiErrorKind.signInRequired,
          ),
        ),
      );
    });

    test('proxy error mapping: quota, daily limit, not deployed', () {
      expect(
        mapProxyError(429, {
          'error': {'code': 'daily_limit_reached'},
        }).kind,
        AiErrorKind.dailyLimitReached,
      );
      expect(
        mapProxyError(429, {
          'error': {'code': 'gemini_quota'},
        }).kind,
        AiErrorKind.quotaExceeded,
      );
      expect(mapProxyError(404, null).kind, AiErrorKind.functionNotDeployed);
      expect(mapProxyError(401, null).kind, AiErrorKind.signInRequired);
      expect(
        mapProxyError(503, {
          'error': {'code': 'server_misconfigured'},
        }).kind,
        AiErrorKind.serverMisconfigured,
      );
      expect(
        mapProxyError(400, {
          'error': {'code': 'invalid_payload'},
        }).kind,
        AiErrorKind.invalidPayload,
      );
    });

    test('function + migration files carry the security rules', () {
      final fn = File('supabase/functions/gemini-proxy/index.ts')
          .readAsStringSync();
      expect(fn, contains('auth.getUser'));
      expect(fn, contains('Deno.env.get("GEMINI_API_KEY")'));
      expect(fn, contains('increment_ai_usage'));
      expect(fn, contains('daily_limit_reached'));
      expect(fn, isNot(contains('AIza')));
      final migration = File(
        'supabase/migrations/20261229000017_phase17_ai_usage.sql',
      ).readAsStringSync();
      expect(migration, contains('create table if not exists public.ai_usage'));
      expect(migration, contains('enable row level security'));
      expect(migration, contains('to service_role'));
      expect(
        File('supabase/apply_migration_17.sql').readAsStringSync(),
        migration,
      );
      final deleteFn = File('supabase/functions/delete-account/index.ts')
          .readAsStringSync();
      expect(deleteFn, contains('"ai_usage"'));
    });

    test('no Gemini key anywhere in app code', () {
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        final text = file.readAsStringSync();
        expect(
          text.contains('GEMINI_API_KEY'),
          isFalse,
          reason: '${file.path} mentions the server secret name',
        );
        expect(
          text.contains('generativelanguage.googleapis.com'),
          isFalse,
          reason: '${file.path} calls Gemini directly',
        );
        expect(
          text.contains('x-goog-api-key'),
          isFalse,
          reason: '${file.path} sends a Gemini key header',
        );
      }
    });
  });
}
