import 'package:flutter_test/flutter_test.dart';
import 'package:gongji_quiz/models/question.dart';
import 'package:gongji_quiz/models/session.dart';
import 'package:gongji_quiz/services/quiz_engine.dart';

Question _question(String id) => Question(
      id: id,
      chapter: '法理学',
      knowledgePoint: '测试知识点',
      type: QuestionType.single,
      stem: '测试题干？',
      options: const <String>['A', 'B', 'C', 'D'],
      answer: 'A',
      explanation: '依据：测试。易错点：测试。',
      source: '《公共基础知识学霸笔记》法理学 第2页 · 测试',
      sourcePage: 2,
      frequency: Frequency.high,
      baseWeight: 3,
    );

void main() {
  test('连续两轮答对后掌握，本次任务结束', () {
    final q = _question('q1');
    final bank = <String, Question>{q.id: q};
    final session = QuizEngine.createSession(
      bank: bank,
      questionIds: <String>[q.id],
      mode: QuizMode.all,
    );
    final engine = QuizEngine(bank: bank, session: session);

    expect(engine.start()?.id, q.id);
    final first = engine.submit('A');
    expect(first?.correct, isTrue);
    expect(session.states[q.id]?.streak, 1);
    expect(session.reviewPool, contains(q.id));
    expect(session.states[q.id]?.mastered, isFalse);

    // streak = 1 的题优先再次出现
    expect(engine.next()?.id, q.id);
    final second = engine.submit('A');
    expect(second?.correct, isTrue);
    expect(session.states[q.id]?.mastered, isTrue);
    expect(session.states[q.id]?.streak, 2);

    // 两个池都为空，任务结束
    expect(engine.next(), isNull);
    expect(session.completed, isTrue);
    expect(session.answeredCount, 2);
    expect(session.correctCount, 2);
  });

  test('答错重置 streak、动态权重 +2，并重新回到待出题池', () {
    final q = _question('q2');
    final bank = <String, Question>{q.id: q};
    final session = QuizEngine.createSession(
      bank: bank,
      questionIds: <String>[q.id],
      mode: QuizMode.all,
    );
    final engine = QuizEngine(bank: bank, session: session);
    engine.start();

    final wrong = engine.submit('B');
    expect(wrong?.correct, isFalse);
    final state = session.states[q.id]!;
    expect(state.streak, 0);
    expect(state.wrongCount, 1);
    expect(state.dynamicWeight, 5.0); // 基础 3 + 答错 2
    expect(session.pool, contains(q.id));
    expect(session.reviewPool, isEmpty);

    // 答错后仍会再次出现，必须连续两轮答对才掌握
    expect(engine.next()?.id, q.id);
    expect(engine.submit('A')?.correct, isTrue);
    expect(session.states[q.id]?.streak, 1);
    expect(engine.next()?.id, q.id);
    expect(engine.submit('A')?.correct, isTrue);
    expect(session.states[q.id]?.mastered, isTrue);
    expect(engine.next(), isNull);
    expect(session.completed, isTrue);
  });
}
