import 'package:flutter_test/flutter_test.dart';
import 'package:yo_shorts/main.dart';
import 'package:yo_shorts/services/app_state.dart';
import 'package:yo_shorts/services/download_manager.dart';

void main() {
  testWidgets('YO shorts launches cleanly', (WidgetTester tester) async {
    final state = AppState(downloads: DownloadManager());
    await tester.pumpWidget(YoShortsApp(state: state));
    expect(find.text('YO shorts'), findsWidgets);
    expect(find.text('Shorts'), findsOneWidget);
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Downloads'), findsOneWidget);
  });
}
