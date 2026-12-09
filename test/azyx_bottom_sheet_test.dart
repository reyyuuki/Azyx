import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AzyxBottomSheet renders title, subtitle, and child visibly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                AzyxBottomSheet.show(
                  context,
                  title: 'Tracking Service',
                  subtitle: 'Choose where your library syncs',
                  icon: Icons.sync_rounded,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        ListTile(title: Text('AniList')),
                        ListTile(title: Text('MyAnimeList')),
                        ListTile(title: Text('SIMKL')),
                      ],
                    ),
                  ),
                );
              },
              child: const Text('Open Sheet'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    expect(find.text('Tracking Service'), findsOneWidget);
    expect(find.text('Choose where your library syncs'), findsOneWidget);
    expect(find.text('AniList'), findsOneWidget);
    expect(find.text('MyAnimeList'), findsOneWidget);
    expect(find.text('SIMKL'), findsOneWidget);

    final rect = tester.getRect(find.text('AniList'));
    expect(rect.height, greaterThan(0));
    expect(rect.width, greaterThan(0));
  });
}
