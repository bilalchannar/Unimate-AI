from datetime import datetime
from typing import Annotated, Literal
from pydantic import BaseModel, ConfigDict, Field, StringConstraints, model_validator

Text = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=8000)]
Label = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=256)]
Language = Literal['English', 'Urdu', 'Roman Urdu']


class Data(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)


class Message(Data):
    role: Literal['user', 'assistant']
    message: Text


class Chat(Data):
    message: Text
    language: Language = 'English'
    history: list[Message] = Field(default_factory=list, max_length=20)
    courseContext: list[Text] = Field(default_factory=list, max_length=100)


class Reply(Data):
    reply: Text


class Subject(Data):
    courseId: Label
    name: Label
    weak: list[Label] = Field(max_length=50)


class Deadline(Data):
    courseId: Label
    title: Label
    kind: Label
    due: datetime
    priority: Label


class Plan(Data):
    subjects: list[Subject] = Field(min_length=1, max_length=60)
    deadlines: list[Deadline] = Field(max_length=100)
    slots: list[datetime] = Field(min_length=1, max_length=40)
    language: Language = 'English'

    @model_validator(mode='after')
    def check_slots(self):
        if any(t.tzinfo for t in self.slots) or any(
            (b-a).total_seconds() < 3600 for a, b in zip(self.slots, self.slots[1:])
        ):
            raise ValueError('Expected ordered local hours')
        return self


class Block(Data):
    courseId: Label
    topic: Label
    priority: Literal['High', 'Medium', 'Low']


class Schedule(Data):
    blocks: list[Block] = Field(min_length=1, max_length=40)
    priorities: list[Label] = Field(min_length=1, max_length=5)


class Material(Data):
    courseId: Label
    courseName: Label
    resourceName: Label
    resourceId: Label | None = None
    language: Language = 'English'
    questionCount: int = Field(default=10, ge=1, le=20)
    difficulty: Literal['Easy','Medium','Hard'] = 'Medium'
    summaryType: Literal['Short','Detailed'] = 'Short'
    topic: Text | None = None
    mode: Literal['summary','notes','mcq']


class Definition(Data):
    term: Label
    definition: Text


class Section(Data):
    title: Label
    points: list[Text] = Field(min_length=1, max_length=12)
    definitions: list[Definition] = Field(max_length=10)


class Notes(Data):
    documentTitle: Label
    shortNotes: list[Section] = Field(min_length=1, max_length=15)
    detailedNotes: list[Section] = Field(min_length=1, max_length=20)


class Summary(Data):
    documentTitle: Label
    shortSummary: Text
    detailedSummary: Text
    keyPoints: list[Text] = Field(min_length=1, max_length=20)
    definitions: list[Definition] = Field(max_length=20)


class Question(Data):
    questionText: Text
    topic: Label
    options: list[Text] = Field(min_length=4, max_length=4)
    correctAnswer: int = Field(strict=True, ge=0, le=3)
    explanation: Text

    @model_validator(mode='after')
    def distinct(self):
        if len(set(map(str.casefold, self.options))) != 4:
            raise ValueError('Duplicate options')
        return self


class Quiz(Data):
    topic: Label
    questions: list[Question] = Field(min_length=1, max_length=20)

    @model_validator(mode='after')
    def unique(self):
        if len({q.questionText.casefold() for q in self.questions}) != len(self.questions):
            raise ValueError('Duplicate questions')
        return self


class Purchase(Data):
    plan: Literal['plus', 'pro']
    months: Literal[1, 5]
    target: Literal['web', 'app']


class WeekQuiz(Data):
    course: Label
    title: Label
    score: int = Field(ge=0, le=100)


class WeekAttendance(Data):
    course: Label
    percent: int = Field(ge=0, le=100)
    required: int = Field(ge=1, le=100)


class WeekTask(Data):
    title: Label
    kind: Label
    course: Label
    due: datetime


class Week(Data):
    language: Language = 'English'
    quizzes: list[WeekQuiz] = Field(max_length=50)
    weakTopics: list[Label] = Field(max_length=30)
    finished: list[WeekTask] = Field(max_length=50)
    missed: list[WeekTask] = Field(max_length=50)
    upcoming: list[WeekTask] = Field(max_length=50)
    attendance: list[WeekAttendance] = Field(max_length=60)


class Report(Data):
    headline: Label
    summary: Text
    wentWell: list[Text] = Field(min_length=1, max_length=6)
    needsWork: list[Text] = Field(min_length=1, max_length=6)
    nextSteps: list[Text] = Field(min_length=1, max_length=6)
