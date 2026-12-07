import 'package:flutter/material.dart';
import 'lesson.dart';
import 'training.dart';

void main() => runApp(const Enstudy());
const ink = Color(0xff183e36);
const mint = Color(0xffc8ebde);
const paper = Color(0xfffaf9f3);
const titles = ['상황', '사전', '복습', '기록'];

class Enstudy extends StatelessWidget {
  const Enstudy({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CES 회화 노트',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff26705d),
        surface: paper,
      ),
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xfffffef9),
        indicatorColor: mint,
      ),
    ),
    home: const Notebook(),
  );
}

class Notebook extends StatefulWidget {
  const Notebook({super.key});
  @override
  State<Notebook> createState() => _NotebookState();
}

class _NotebookState extends State<Notebook> {
  final book = StudyBook();
  late Future<LessonPack> ready = load();
  int tab = 0;
  bool opening = false;
  String search = '', kind = '전체';
  Future<LessonPack> load() async {
    await book.restore();
    return LessonPack.load();
  }

  @override
  void dispose() {
    book.dispose();
    super.dispose();
  }

  Future<void> start(
    LessonPack pack, {
    Phrase? selected,
    bool review = false,
  }) async {
    if (opening) return;
    opening = true;
    final options = [...pack.phrases]
      ..sort((a, b) => book.exposure(a.id).compareTo(book.exposure(b.id)));
    final phrase = selected ?? options.first;
    final isReview = review || book.exposure(phrase.id) >= 2;
    try {
      if (!isReview) await book.present(phrase.id);
      if (!mounted) return;
      final completed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => Training(
            pack: pack,
            book: book,
            initial: phrase,
            review: isReview,
          ),
        ),
      );
      if (mounted && completed == true) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('오늘의 대화를 기록했습니다.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('수업을 열지 못했습니다. 다시 시도해 주세요.')),
        );
      }
    } finally {
      opening = false;
    }
  }

  Widget heading(String s) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 9),
    child: Text(
      s,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: ink,
      ),
    ),
  );
  Widget pet(String species, int offset, double size) {
    final now = DateTime.now();
    final pose =
        (DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
                    Duration.millisecondsPerDay +
                offset) %
            4 +
        1;
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        'assets/characters/0${dayStyle(now)}-$species-0$pose.webp',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const Icon(Icons.pets_outlined, color: ink),
      ),
    );
  }

  Widget scenario(
    LessonPack pack,
    String photo,
    String name,
    String detail, {
    bool active = false,
  }) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: active ? () => start(pack) : null,
      child: Row(
        children: [
          SizedBox(
            width: 92,
            height: 98,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/photos/$photo.jpg',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const ColoredBox(color: mint),
                ),
                if (active)
                  Positioned(right: 0, bottom: 0, child: pet('cat', 1, 42)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  Text(detail),
                ],
              ),
            ),
          ),
          if (active)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right),
            ),
        ],
      ),
    ),
  );
  List<Widget> home(LessonPack pack) {
    final done = pack.phrases.where((p) => book.latest(p.id) != null).length;
    final exhausted = pack.phrases.every((p) => book.exposure(p.id) >= 2);
    return [
      Container(
        decoration: BoxDecoration(
          color: mint,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '오늘 할 공부',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        pack.title,
                        style: const TextStyle(
                          fontSize: 24,
                          color: ink,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('AMR 부스  ·  질문과 후속 질문'),
                    ],
                  ),
                ),
                pet('dog', 0, 76),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 9),
              child: Divider(color: Color(0xff9bc9b6)),
            ),
            FilledButton.icon(
              onPressed: () => start(pack),
              icon: const Icon(Icons.play_arrow),
              label: Text(exhausted ? '복습 시작' : '연습 시작'),
            ),
          ],
        ),
      ),
      heading('내 문장으로 연습'),
      const Text('누가 길을 막는지 골라 질문을 만들어 보세요.'),
      Wrap(
        spacing: 8,
        children: [
          for (final p in pack.phrases)
            ActionChip(
              label: Text(p.label),
              onPressed: () => start(pack, selected: p),
            ),
        ],
      ),
      heading('상황별 회화'),
      scenario(
        pack,
        'booth',
        'CES 부스',
        '로봇 · 장애물 대응  $done/${pack.phrases.length}',
        active: true,
      ),
      scenario(pack, 'dine', '식당 주문', '대화 추가 예정'),
      scenario(pack, 'shop', '쇼핑', '대화 추가 예정'),
    ];
  }

  List<Widget> dictionary(LessonPack pack) {
    final q = search.trim().toLowerCase();
    final found = pack.terms.where(
      (t) =>
          (kind == '전체' || t['kind'] == kind) &&
          '${t['word']} ${t['meaning']}'.toLowerCase().contains(q),
    );
    return [
      TextField(
        onChanged: (v) => setState(() => search = v),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: '영어나 한국어로 검색',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
      Wrap(
        spacing: 6,
        children: [
          for (final k in {'전체', ...pack.terms.map((v) => v['kind'] as String)})
            ChoiceChip(
              label: Text(k),
              selected: k == kind,
              onSelected: (_) => setState(() => kind = k),
            ),
        ],
      ),
      if (found.isEmpty) const ListTile(title: Text('검색 결과가 없습니다.')),
      for (final t in found)
        Card(
          child: ExpansionTile(
            title: Text(t['word']),
            subtitle: Text(t['meaning']),
            children: [
              ListTile(title: Text(t['example']), subtitle: Text(t['kind'])),
            ],
          ),
        ),
    ];
  }

  List<Widget> reviewList(LessonPack pack) {
    final now = DateTime.now();
    final items = pack.phrases
        .where(
          (p) =>
              book.saved.contains(p.id) ||
              book.exposure(p.id) > 0 ||
              book.latest(p.id) != null,
        )
        .toList();
    items.sort(
      (a, b) => (book.due(b.id, now) ? 1 : 0) - (book.due(a.id, now) ? 1 : 0),
    );
    return [
      Card(
        color: mint,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '오늘 복습할 표현 ${items.where((p) => book.due(p.id, now)).length}개',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              pet('cat', 2, 62),
            ],
          ),
        ),
      ),
      if (items.isEmpty) const ListTile(title: Text('첫 연습을 시작하면 여기에 표현이 쌓여요.')),
      for (final p in items)
        Card(
          child: ListTile(
            title: Text(p.ko),
            subtitle: Text(
              [
                if (book.saved.contains(p.id)) '저장한 표현',
                if (book.latest(p.id) case final e?) e['grade'] as String,
                if (book.due(p.id, now))
                  '오늘 복습'
                else if (book.latest(p.id) case final e?)
                  '다음 복습 ${(e['due'] as String).substring(0, 10)}',
              ].join(' · '),
            ),
            trailing: const Icon(Icons.replay),
            onTap: () => start(pack, selected: p, review: true),
          ),
        ),
    ];
  }

  List<Widget> history(LessonPack pack) {
    final log = book.log;
    final count = log.map((e) => e['question']).toSet().length;
    return [
      Card(
        color: mint,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            '완성한 문장 $count개\n연습 완료 ${log.length}회',
            style: const TextStyle(
              fontSize: 20,
              height: 1.6,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      heading('상황별 진도'),
      Text(
        'CES 부스   ${pack.phrases.where((p) => book.latest(p.id) != null).length} / ${pack.phrases.length}개 표현',
      ),
      heading('최근 말하기 연습'),
      if (log.isEmpty) const Text('첫 대화를 마치면 문장과 회상 결과가 표시됩니다.'),
      for (final e in log.reversed)
        Card(
          child: ListTile(
            title: Text(e['question']),
            subtitle: Text(
              "${(e['at'] as String).substring(0, 16).replaceAll('T', ' ')}  ·  ${e['grade']}",
            ),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<LessonPack>(
    future: ready,
    builder: (context, snap) {
      if (!snap.hasData) {
        return Scaffold(
          body: Center(
            child: snap.hasError
                ? FilledButton(
                    onPressed: () => setState(() => ready = load()),
                    child: const Text('학습 자료 다시 열기'),
                  )
                : const CircularProgressIndicator(),
          ),
        );
      }
      final pack = snap.requireData;
      return ListenableBuilder(
        listenable: book,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: Text(
              ['CES 회화 노트', 'CES 용어 사전', '복습 보관함', '학습 기록'][tab],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: SafeArea(
            child: ListView(
              key: ValueKey(tab),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: switch (tab) {
                0 => home(pack),
                1 => dictionary(pack),
                2 => reviewList(pack),
                _ => history(pack),
              },
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() {
              if (tab != i) {
                search = '';
                kind = '전체';
              }
              tab = i;
            }),
            destinations: [
              for (final (i, icon) in [
                Icons.explore_outlined,
                Icons.menu_book_outlined,
                Icons.bookmark_outline,
                Icons.bar_chart,
              ].indexed)
                NavigationDestination(icon: Icon(icon), label: titles[i]),
            ],
          ),
        ),
      );
    },
  );
}
