import 'dart:async';
import 'package:flutter/material.dart';
import 'lesson.dart';

class Training extends StatefulWidget {
  const Training({
    super.key,
    required this.pack,
    required this.book,
    required this.initial,
    required this.review,
  });
  final LessonPack pack;
  final StudyBook book;
  final Phrase initial;
  final bool review;
  @override
  State<Training> createState() => _TrainingState();
}

class _TrainingState extends State<Training> {
  late Phrase phrase = widget.initial;
  late final List<int> pool = phrase.scrambled();
  final picked = <int>[];
  late final seen = {widget.initial.id};
  int step = 0, form = 0;
  bool checked = false,
      showQuestion = false,
      showReply = false,
      showFollow = false,
      loop = false,
      busy = false;
  String feedback = '', grade = '';
  Future<void> stop() async {
    try {
      await channel.invokeMethod('stop');
    } catch (_) {}
  }

  @override
  void dispose() {
    unawaited(stop());
    super.dispose();
  }

  void message(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> play(String name) async {
    try {
      await channel.invokeMethod('play', {'file': name, 'loop': loop});
    } catch (_) {
      message('음성을 열지 못했습니다. 다시 눌러 주세요.');
    }
  }

  Widget listen(String file) => TextButton.icon(
    onPressed: () => play(file),
    icon: const Icon(Icons.volume_up_outlined),
    label: const Text('듣기'),
  );
  Widget card(String label, List<Widget> items) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 10),
          ...items,
        ],
      ),
    ),
  );
  Widget big(String s) => Text(
    s,
    style: const TextStyle(
      fontSize: 20,
      height: 1.4,
      fontWeight: FontWeight.w700,
    ),
  );
  void choose(int i) {
    setState(() {
      pool.remove(i);
      picked.add(i);
      feedback = '';
    });
  }

  void undo(int i) {
    setState(() {
      picked.remove(i);
      pool.add(i);
      feedback = '';
    });
  }

  Future<void> switchPhrase(Phrase next) async {
    if (busy || next.id == phrase.id) return;
    setState(() => busy = true);
    try {
      await stop();
      if (!widget.review && seen.add(next.id)) {
        try {
          await widget.book.present(next.id);
        } catch (_) {
          seen.remove(next.id);
          rethrow;
        }
      }
      if (mounted) setState(() => phrase = next);
    } catch (_) {
      message('표현을 열지 못했습니다. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void validate() {
    final found = phrase.match(picked);
    setState(() {
      checked = found >= 0;
      if (checked) {
        form = found;
        feedback = '';
      } else {
        feedback = 'does 뒤에는 주어와 동사원형이, if 뒤에는 주어와 동사가 와요.';
      }
    });
  }

  void advance() {
    unawaited(stop());
    setState(() {
      step++;
      feedback = '';
    });
  }

  Future<void> finish() async {
    if (busy || grade.isEmpty) return;
    setState(() => busy = true);
    try {
      await widget.book.complete(phrase, form, grade, DateTime.now());
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      message('기록을 저장하지 못했습니다. 다시 시도해 주세요.');
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    try {
      await widget.book.bookmark(phrase.id);
      if (mounted) setState(() {});
    } catch (_) {
      message('표현을 저장하지 못했습니다.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['어순 조립', '내 문장 만들기', '듣고 되묻기'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[step]),
        actions: [
          IconButton(
            tooltip: '복습함 저장 또는 해제',
            onPressed: save,
            icon: Icon(
              widget.book.saved.contains(phrase.id)
                  ? Icons.bookmark
                  : Icons.bookmark_outline,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Text(
              '${widget.review ? '복습' : 'CES 부스'}  ·  ${widget.pack.title}  ·  ${step + 1}/3',
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (step + 1) / 3,
              borderRadius: BorderRadius.circular(5),
            ),
            const SizedBox(height: 15),
            if (step == 0) ...[
              card('한국어 의도', [big(phrase.ko)]),
              DragTarget<int>(
                onWillAcceptWithDetails: (item) => pool.contains(item.data),
                onAcceptWithDetails: (item) => choose(item.data),
                builder: (context, candidates, _) =>
                    card('조립한 블록 · ${picked.length}/${phrase.chunks.length}', [
                      if (picked.isEmpty) const Text('블록을 누르거나 여기로 끌어오세요.'),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final i in picked)
                            ActionChip(
                              label: Text(phrase.chunks[i]),
                              onPressed: checked ? null : () => undo(i),
                            ),
                        ],
                      ),
                      if (feedback.isNotEmpty)
                        Text(
                          feedback,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      if (checked) ...[
                        big(phrase.question(form)),
                        listen(phrase.questionFile(form)),
                      ],
                    ]),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 5,
                children: [
                  for (final i in pool)
                    Draggable<int>(
                      data: i,
                      feedback: Material(
                        color: Colors.transparent,
                        child: Chip(label: Text(phrase.chunks[i])),
                      ),
                      child: ActionChip(
                        label: Text(phrase.chunks[i]),
                        onPressed: () => choose(i),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: checked
                    ? advance
                    : picked.length == phrase.chunks.length
                    ? validate
                    : null,
                child: Text(checked ? '다음 · 내 문장 만들기' : '어순 확인'),
              ),
            ] else if (step == 1) ...[
              card('묻고 싶은 상황을 골라 보세요', [
                Wrap(
                  spacing: 7,
                  children: [
                    for (final option in widget.pack.phrases)
                      ChoiceChip(
                        label: Text(option.label),
                        selected: option.id == phrase.id,
                        onSelected:
                            !busy &&
                                (widget.review ||
                                    seen.contains(option.id) ||
                                    widget.book.exposure(option.id) < 2)
                            ? (_) => switchPhrase(option)
                            : null,
                      ),
                  ],
                ),
                const Divider(),
                big(phrase.question(form)),
                Text(phrase.ko),
                listen(phrase.questionFile(form)),
                Text(widget.pack.register),
              ]),
              FilledButton(
                onPressed: busy ? null : advance,
                child: const Text('영어를 가리고 말하기'),
              ),
            ] else ...[
              card('① 한국어만 보고 질문하세요', [
                big(phrase.ko),
                TextButton(
                  onPressed: () => setState(() => showQuestion = !showQuestion),
                  child: Text(showQuestion ? '질문 가리기' : '영어 질문 확인'),
                ),
                if (showQuestion) ...[
                  Text(phrase.question(form)),
                  listen(phrase.questionFile(form)),
                ],
              ]),
              card('② 담당자는 어떻게 답했나요?', [
                FilledButton.tonalIcon(
                  onPressed: () => play(phrase.data['reply']['audio']),
                  icon: const Icon(Icons.headphones),
                  label: const Text('담당자 답변 듣기'),
                ),
                TextButton(
                  onPressed: () => setState(() => showReply = !showReply),
                  child: Text(showReply ? '답변 가리기' : '답변과 뜻 확인'),
                ),
                if (showReply) ...[
                  big(phrase.data['reply']['text']),
                  Text(phrase.data['replyKo']),
                ],
              ]),
              card('③ 후속 질문을 말해 보세요', [
                big(phrase.data['followUp']['intentKo']),
                TextButton(
                  onPressed: () => setState(() => showFollow = !showFollow),
                  child: Text(showFollow ? '후속 질문 가리기' : '후속 질문 확인'),
                ),
                if (showFollow) ...[
                  Text(phrase.data['followUp']['text']),
                  listen(phrase.data['followUp']['audio']),
                ],
              ]),
              card('오늘 이 대화를 얼마나 떠올렸나요?', [
                Wrap(
                  spacing: 6,
                  children: [
                    for (final g in ['혼자 말함', '힌트로 말함', '못 말함'])
                      ChoiceChip(
                        label: Text(g),
                        selected: grade == g,
                        onSelected: (_) => setState(() => grade = g),
                      ),
                  ],
                ),
              ]),
              FilledButton(
                onPressed: grade.isEmpty || busy ? null : finish,
                child: Text(busy ? '저장 중…' : '완료 기록 저장'),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  selected: loop,
                  label: const Text('반복 재생'),
                  onSelected: (v) {
                    unawaited(stop());
                    setState(() => loop = v);
                  },
                ),
                TextButton.icon(
                  onPressed: stop,
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('음성 정지'),
                ),
              ],
            ),
            const Text('미국 영어 합성음', textAlign: TextAlign.end),
          ],
        ),
      ),
    );
  }
}
