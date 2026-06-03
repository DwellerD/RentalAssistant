import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:rentalassistant_flutter/features/landlord/landlord_scaffold.dart";
import "package:rentalassistant_flutter/features/shared/async_state_view.dart";

void main() {
  group("AsyncStateView", () {
    testWidgets("shows loading indicator when message is null", (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AsyncStateView()),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text("Retry"), findsNothing);
    });

    testWidgets("shows error message and retry action", (tester) async {
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AsyncStateView(
              message: "Load failed",
              onRetry: () {
                retried = true;
              },
            ),
          ),
        ),
      );

      expect(find.text("Load failed"), findsOneWidget);
      expect(find.text("Retry"), findsOneWidget);

      await tester.tap(find.text("Retry"));
      await tester.pump();

      expect(retried, isTrue);
    });
  });

  testWidgets("LandlordScaffold renders title and navigation drawer", (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LandlordScaffold(
            title: "Dashboard",
            child: Text("Body"),
          ),
        ),
      ),
    );

    expect(find.text("Dashboard"), findsOneWidget);

    await tester.tap(find.byTooltip("Open navigation menu"));
    await tester.pumpAndSettle();

    expect(find.text("Landlord Workspace"), findsOneWidget);
    expect(find.text("Properties"), findsOneWidget);
    expect(find.text("Requests"), findsOneWidget);
    expect(find.text("Reminders"), findsOneWidget);
    expect(find.text("Inventory"), findsOneWidget);
    expect(find.text("Quotes"), findsOneWidget);
  });
}
