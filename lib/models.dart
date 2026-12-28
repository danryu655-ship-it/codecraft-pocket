class Lesson {
  final String id, title, concept, code, quizQ, quizExplain, practiceTitle;
  final int minutes, answer;
  final List<String> explain, options, practiceSteps;
  const Lesson(
    this.id,
    this.title,
    this.minutes,
    this.concept,
    this.code,
    this.explain,
    this.quizQ,
    this.options,
    this.answer,
    this.quizExplain,
    this.practiceTitle,
    this.practiceSteps,
  );
}

class BugCase {
  final String id, title, code, question, explain, hint;
  final List<String> options;
  final int answer;
  const BugCase(
    this.id,
    this.title,
    this.code,
    this.question,
    this.options,
    this.answer,
    this.explain,
    this.hint,
  );
}

class Flash {
  final String id, front, back;
  const Flash(this.id, this.front, this.back);
}

class Track {
  final String id, name, tagline, glyph, setupTitle, projectTitle, projectGoal;
  final int colorValue;
  final List<Lesson> lessons;
  final List<BugCase> bugs;
  final List<Flash> cards;
  final List<String> setupSteps, projectSteps;
  const Track(
    this.id,
    this.name,
    this.tagline,
    this.glyph,
    this.colorValue,
    this.lessons,
    this.bugs,
    this.cards,
    this.setupTitle,
    this.setupSteps,
    this.projectTitle,
    this.projectGoal,
    this.projectSteps,
  );
}
