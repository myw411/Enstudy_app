import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:enstudy_app/lesson.dart';
import 'package:enstudy_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  String? stored;
  final played = <String>[];
  setUp(() {
    stored = null;
    played.clear();
    // A browser test runner can supply the same JSON when it has no asset host.
    const lesson = String.fromEnvironment('TEST_LESSON_B64');
    if (lesson.isNotEmpty) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (request) async {
            final key = utf8.decode(
              request!.buffer.asUint8List(
                request.offsetInBytes,
                request.lengthInBytes,
              ),
            );
            if (key.endsWith('lesson.json')) {
              return ByteData.sublistView(base64Decode(lesson));
            }
            if (key == 'AssetManifest.bin.json') {
              final bytes = const StandardMessageCodec().encodeMessage(
                <String, dynamic>{},
              )!;
              return ByteData.sublistView(
                utf8.encode(
                  jsonEncode(base64Encode(bytes.buffer.asUint8List())),
                ),
              );
            }
            if (key.endsWith('.webp') || key.endsWith('.jpg')) {
              return ByteData.sublistView(
                base64Decode(
                  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGM48ewOAAUEAouhjnYsAAAAAElFTkSuQmCC',
                ),
              );
            }
            return null;
          });
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'read') return stored;
          if (call.method == 'write') stored = call.arguments['json'];
          if (call.method == 'play') played.add(call.arguments['file']);
          return null;
        });
  });
  test('Four daily styles rotate with no adjacent repeats', () {
    final start = DateTime.utc(2026, 1, 1);
    final styles = List.generate(
      400,
      (i) => dayStyle(start.add(Duration(days: i))),
    );
    expect(styles.toSet(), {2, 3, 4, 5});
    for (var i = 1; i < styles.length; i++) {
      expect(styles[i], isNot(styles[i - 1]));
    }
    for (var i = 0; i < 396; i++) {
      if ((start.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay + i) %
              4 ==
          0) {
        expect(styles.sublist(i, i + 4).toSet().length, 4);
      }
    }
  });
  testWidgets(
    'Offline lesson accepts condition first and restores the changed question after restart',
    (tester) async {
      tester.view.physicalSize = const Size(375, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<void> tap(String text) async {
        final item = find.text(text);
        await tester.ensureVisible(item.last);
        await tester.tap(item.last);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const Enstudy());
      await tester.pumpAndSettle();
      await tap('연습 시작');
      for (final token in [
        'if someone',
        'blocks its path',
        'what does',
        'the robot',
        'do',
      ]) {
        await tap(token);
      }
      await tap('어순 확인');
      await tap('다음 · 내 문장 만들기');
      await tap('카트가 통로를 막을 때');
      const question = 'If a cart blocks the aisle, what does the robot do?';
      expect(find.text(question), findsOneWidget);
      await tap('듣기');
      expect(played.last, 'cart-condition-first.wav');
      await tap('영어를 가리고 말하기');
      expect(find.text(question), findsNothing);
      await tap('담당자 답변 듣기');
      expect(played.last, 'cart-reply.wav');
      Future<void> scrollTap(String label) async {
        final item = find.text(label);
        await tester.scrollUntilVisible(
          item,
          230,
          scrollable: find.byType(Scrollable).first,
        );
        await tap(label);
      }

      await scrollTap('후속 질문 확인');
      await scrollTap('듣기');
      expect(played.last, 'cart-follow-up.wav');
      await scrollTap('혼자 말함');
      await scrollTap('완료 기록 저장');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const Enstudy());
      await tester.pumpAndSettle();
      await tap('기록');
      expect(find.text(question), findsOneWidget);
      expect(find.textContaining('연습 완료 1회'), findsOneWidget);
      await tap('복습');
      expect(find.text('카트가 통로를 막으면 로봇은 어떻게 하나요?'), findsOneWidget);
    },
  );
}
