> دليل طريقة العمل بالمواصفات. للتعريف بالمشروع انظر [README](../README.md).

# ملفات Spec Kit — منصة المدرسة القرآنية

هذه الملفات جاهزة ليبني منها Claude Code المرحلة 0 (الأساس) والمرحلة 1 (السجل اليومي).

## المحتوى

```text
CLAUDE.md                              # تعليمات دائمة لـ Claude Code
.specify/memory/constitution.md        # الدستور: 11 مادة تحكم كل شيء
specs/001-foundation/                  # المرحلة 0
  spec.md · plan.md · data-model.md · research.md · quickstart.md · contracts/api.md · tasks.md
specs/002-daily-record/                # المرحلة 1 (النواة)
  spec.md · plan.md · data-model.md · tasks.md
```

## طريقة الاستعمال

1. أنشئ مجلد المشروع، وثبّت Spec Kit فيه:
   ```bash
   uvx --from git+https://github.com/github/spec-kit.git specify init --here
   ```
   واختر Claude عند السؤال عن المساعد.
2. انسخ محتويات هذا الملف المضغوط فوق المجلد، واستبدل `constitution.md` الافتراضي بهذا.
3. افتح Claude Code في المجلد، وشغّل:
   ```text
   /speckit.analyze
   ```
   للتأكد من اتساق المواصفات والخطط والمهام مع الدستور.
4. احسم الأسئلة المعلّمة بـ `[NEEDS CLARIFICATION]` في `specs/001-foundation/research.md`.
5. ابدأ التنفيذ على فرع `001-foundation`:
   ```text
   /speckit.implement
   ```
6. بعد اكتمال 001، انتقل إلى فرع `002-daily-record` وكرر الخطوتين 3 و5.

## الميزات القادمة

لكل ميزة جديدة (الاختبارات المستقلة، الجهة المشرفة، الرسوم…):

```text
/speckit.specify <وصف الميزة>
/speckit.clarify
/speckit.plan
/speckit.tasks
/speckit.analyze
/speckit.implement
```

كل ميزة جديدة تُشحن مطفأة خلف مفتاح ميزة، وتُفعَّل لمدرسة تجريبية أولاً (المادة 7 من الدستور).
