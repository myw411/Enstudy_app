import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const channel = MethodChannel('enstudy/offline');
typedef Json = Map<String, dynamic>;
const root = 'lesson-demos/amr-obstacle-response/';

class Phrase {
  Phrase(this.data);
  final Json data;
  String get id => data['id'];
  String get label => data['label'];
  String get ko => data['intentKo'];
  List<String> get chunks => List<String>.from(data['chunks']);
  List<Json> get answers => List<Json>.from(data['answers']);
  String question(int form) => answers[form]['text'];
  String questionFile(int form) =>
      data[form == 0 ? 'questionAudio' : 'conditionFirstAudio'];
  int match(List<int> picked) =>
      answers.indexWhere((a) => listEquals(List<int>.from(a['order']), picked));
  List<int> scrambled() {
    final order = List.generate(chunks.length, (i) => i)..shuffle();
    if (match(order) >= 0) {
      final first = order.removeAt(0);
      order.add(first);
    }
    return order;
  }
}

class LessonPack {
  LessonPack(Json json)
    : title = json['titleKo'],
      phrases = [Phrase(json), for (final v in json['variations']) Phrase(v)],
      terms = List<Json>.from(json['terms']),
      register = json['register'];
  final String title, register;
  final List<Phrase> phrases;
  final List<Json> terms;
  static Future<LessonPack> load() async =>
      LessonPack(jsonDecode(await rootBundle.loadString('${root}lesson.json')));
}

int dayStyle(DateTime date) {
  final day =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  final block = day ~/ 4;
  List<int> cycle(int b) => [2, 3, 4, 5]..shuffle(Random(b));
  final order = cycle(block);
  if (order.first == cycle(block - 1).last) {
    final temp = order[0];
    order[0] = order[1];
    order[1] = temp;
  }
  return order[day % 4];
}

class StudyBook extends ChangeNotifier {
  Json _state = {
    'exposure': <String, dynamic>{},
    'saved': <String>[],
    'log': <Json>[],
  };
  List<Json> get log => List<Json>.from(_state['log']);
  Set<String> get saved => Set<String>.from(_state['saved']);
  int exposure(String id) => (_state['exposure'][id] as int?) ?? 0;
  Json? latest(String id) => log.where((entry) => entry['id'] == id).lastOrNull;
  bool due(String id, DateTime now) {
    final entry = latest(id);
    return entry != null && !DateTime.parse(entry['due']).isAfter(now);
  }

  Future<void> restore() async {
    final raw = await channel.invokeMethod<String>('read');
    if (raw != null) {
      final decoded = jsonDecode(raw) as Json;
      if (decoded['log'] is! List ||
          decoded['saved'] is! List ||
          decoded['exposure'] is! Map) {
        throw const FormatException('학습 기록 형식');
      }
      _state = decoded;
    }
  }

  Future<void> _queue = Future.value();
  Future<void> _save(void Function(Json) change) {
    final task = _queue.then((_) async {
      final next = jsonDecode(jsonEncode(_state)) as Json;
      change(next);
      await channel.invokeMethod('write', {'json': jsonEncode(next)});
      _state = next;
      notifyListeners();
    });
    _queue = task.catchError((Object _) {});
    return task;
  }

  Future<void> present(String id) => _save((s) {
    s['exposure'][id] = (s['exposure'][id] ?? 0) + 1;
  });
  Future<void> bookmark(String id) => _save((s) {
    final list = s['saved'] as List;
    if (list.contains(id)) {
      list.remove(id);
    } else {
      list.add(id);
    }
  });
  Future<void> complete(Phrase phrase, int form, String grade, DateTime now) =>
      _save((s) {
        final prev = latest(phrase.id);
        final gap = grade == '혼자 말함' ? (prev?['grade'] == '혼자 말함' ? 7 : 3) : 1;
        s['log'].add({
          'id': phrase.id,
          'question': phrase.question(form),
          'grade': grade,
          'at': now.toIso8601String(),
          'due': DateTime(now.year, now.month, now.day + gap).toIso8601String(),
        });
      });
}
