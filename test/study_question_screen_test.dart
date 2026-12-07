import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gongji_quiz/models/question.dart';
import 'package:gongji_quiz/screens/study_question_screen.dart';
import 'package:gongji_quiz/services/storage_service.dart';

void main() {
  testWidgets('背题页能显示题目、答案和解析', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    const question = Question(
      id: 'test_001',
      chapter: '法理学',
      knowledgePoint: '测试知识点',
      type: QuestionType.single,
      stem: '这是一道测试题，题干应该完整显示。',
      options: <String>['选项 A', '选项 B', '选项 C', '选项 D'],
      answer: '选项 A',
      explanation: '这是解析内容。',
      source: '测试来源 第1页',
      sourcePage: 1,
      frequency: Frequency.high,
      baseWeight: 3,
    );
    await StorageService.init(<String, Question>{question.id: question});

    await tester.pumpWidget(
      const MaterialApp(
        home: StudyQuestionScreen(
          chapterTitle: '法理学',
          questions: <Question>[question],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('这是一道测试题，题干应该完整显示。'), findsOneWidget);
    expect(find.text('选项 A'), findsWidgets);
    expect(find.text('这是解析内容。'), findsOneWidget);
  });
}
