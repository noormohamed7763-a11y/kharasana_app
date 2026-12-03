# إرشادات المساهمة (Contributing Guidelines)

## لماذا تظهر أدوات الذكاء الاصطناعي (مثل GitHub Copilot أو Cloud Code) في قائمة المساهمين؟

في بعض الأحيان يتم إنشاء `commit` تلقائيًا بواسطة أدوات CI أو إضافات IDE التي لا تملك هوية مطور حقيقي. إذا لم يتم ضبط إعدادات **git** محليًا، يستخدم Git القيم الافتراضية (مثل `GitHub Actions <actions@github.com>` أو `cloud‑code[bot]`). وبالتالي تُظهر صفحة **Contributors** على GitHub هذه الأدوات كأنها مساهمين.

## خطوات إصلاح المشكلة وتفاديها مستقبلاً

1. **ضبط هوية git على جهازك**
   ```powershell
   cd path\to\kharasana_app
   git config --local user.name "اسمك الكامل"
   git config --local user.email "your.email@domain.com"
   ```
   - استخدم البريد المرتبط بحساب GitHub الخاص بك.
   - يمكنك أيضًا تعيين القيم على مستوى global إذا كنت تريدها لجميع المستودعات:
   ```bash
   git config --global user.name "اسمك الكامل"
   git config --global user.email "your.email@domain.com"
   ```

2. **تعديل إعدادات Cloud Code (إن كنت تستخدمه)**
   - في Android Studio / VS Code → **Preferences → Cloud Code → Sync**
   - ألغِ اختيار **“Automatically commit after sync”**.
   - إذا احتجت إلى حفظ التغييرات، قم بإنشاء فرع مؤقت يدويًا وابدأ **commit** يدويًا بعد تعديل الملفات.

3. **إعداد GitHub Actions**
   - إذا كان الـ workflow الخاص بالمستودع (مثل `flutter_ci.yml`) يقوم بإنشاء commits (مثلاً لتحديث رقم النسخة)، أضف الخطوات التالية قبل أي `git commit`:
   ```yaml
   - name: Set Git author for CI
     run: |
       git config --global user.name "${{ github.repository_owner }}"
       git config --global user.email "${{ github.repository_owner }}@users.noreply.github.com"
   ```
   - بهذه الطريقة سيظهر دائمًا **مالك المستودع** كمؤلف للـ commit الذي يتم إنشاؤه داخل الـ workflow.

4. **أدوات Copilot**
   - لا تقوم Copilot بإنشاء `commit` بشكل تلقائي؛ لكن إذا كنت تستخدم سكريبتًا يضيف تغييرات ثم يقوم بعملية `git commit`، تأكد من ضبط هوية git كما في الخطوة 1.

5. **إعادة كتابة الـ commits السابقة (اختياري)**
   - إذا رغبت في حذف المساهمات التي تم إنشاؤها بأسماء bots من السجل التاريخي، يمكنك تشغيل السكريبت التالي محليًا ثم دفع السجل بإجبار:
   ```bash
   # fix_git_authors.sh
   #! /usr/bin/env bash
   CORRECT_NAME="اسمك الكامل"
   CORRECT_EMAIL="your.email@domain.com"

   git filter-branch --env-filter '
   if [ "$GIT_AUTHOR_EMAIL" = "actions@github.com" ] ||
      [ "$GIT_AUTHOR_EMAIL" = "cloud-code[bot]@users.noreply.github.com" ] ||
      [ "$GIT_AUTHOR_NAME" = "GitHub Actions" ] ||
      [ "$GIT_AUTHOR_NAME" = "cloud-code[bot]" ]; then
       export GIT_AUTHOR_NAME="$CORRECT_NAME"
       export GIT_AUTHOR_EMAIL="$CORRECT_EMAIL"
       export GIT_COMMITTER_NAME="$CORRECT_NAME"
       export GIT_COMMITTER_EMAIL="$CORRECT_EMAIL"
   fi
   ' --tag-name-filter cat -- --branches --tags
   ```
   - بعد الانتهاء ادفع التاريخ المعدل:
   ```bash
   git push --force --tags origin main
   ```
   **تحذير:** إعادة كتابة التاريخ قد تتسبب في اضطراب للزملاء الذين سحبوا المستودع مسبقًا.

## ملخص
- ضبط هوية git محليًا لتجنب أسماء البوتات.
- إلغاء أي إعدادات تلقائية للـ commit في أدوات IDE.
- إضافة خطوة إعداد هوية في GitHub Actions إذا كان workflow يكتب commits.
- (اختياري) إعادة كتابة الـ commits السابقة باستخدام السكريبت أعلاه.

باتباع هذه الإرشادات، ستظهر فقط هوية المطور الحقيقي (أنت) في قائمة **Contributors** على GitHub.
