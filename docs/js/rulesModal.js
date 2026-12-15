/**
 * Moroccan Ronda - Interactive Multilingual Rules Modal (v3.0)
 * Clean typography, proper RTL/LTR direction switching per language.
 */

const RULES_CONTENT = {
  ar: {
    dir: 'rtl',
    title: 'قواعد الروندا المغربية الأصلية',
    sections: [
      {
        heading: 'نظام النقط: العواد (3oud) والحجرات (7ajra)',
        body: `
          في الروندا المغربية التقليدية الحساب كيكون بـ <strong>العواد والحجرات</strong>:
          <ul>
            <li><strong>الحجرة (7ajra):</strong> نقطة وحدة (+1). ملي كتجمع <strong>5 حجرات</strong> كيرجعو <strong>عود واحد (1 عود)</strong>.</li>
            <li><strong>العود (3oud):</strong> كيساوي <strong>5 حجرات (5 نقط)</strong>.</li>
          </ul>
        `
      },
      {
        heading: 'نظام الدفوع (الماتش في 41 نقطة)',
        body: `
          الماتش كيتلعب على جوج دفوعات:
          <ul>
            <li><strong>الدفوع الأول:</strong> الهدف ديالو هو <strong>4 عواد (20 نقطة)</strong>.</li>
            <li><strong>الدفوع الثاني:</strong> الهدف ديالو هو <strong>4 عواد وحجرة (21 نقطة)</strong>. أول فرقة كتوصل لـ <strong>41 نقطة</strong> كتربح الماتش!</li>
          </ul>
        `
      },
      {
        heading: 'نظام التفريقة لـ 4 لاعبين (4 ثم 3 ثم 3)',
        body: `
          الكارطة فيها <strong>40 ورقة</strong> مقسمة لـ 4 أنواع (ذهب، كؤوس، سيوف، عصي) والتفريقة كتكون على 3 دفعات:
          <ul>
            <li><strong>التفريقة الأولى:</strong> 4 أوراق لكل لاعب (16 ورقة).</li>
            <li><strong>التفريقة الثانية:</strong> 3 أوراق لكل لاعب (12 ورقة).</li>
            <li><strong>التفريقة الثالثة:</strong> 3 أوراق لكل لاعب (12 ورقة) — المجموع <strong>40 ورقة</strong>.</li>
          </ul>
        `
      },
      {
        heading: 'قاعدة القاعة بالشيخ (9a3a b\'12)',
        body: `
          <ul>
            <li><strong>القاعة:</strong> هي آخر رمية في اليد (الورقة رقم 40).</li>
            <li>إذا كليتي في القاعة بالرقم <strong>12 (الشيخ)</strong> كتربح <strong>عود كامل (+5 نقط)</strong> مباشرة.</li>
          </ul>
        `
      },
      {
        heading: 'الإعلانات والكومبوات (سرية الأرقام)',
        body: `
          في بداية كل تفريقة، اللعبة كتعلن الكومبوات بلا ما تفضح رقم الكارطة:
          <ul>
            <li><strong>روندا (2 أوراق):</strong> +1 حجرة. إذا تعارضو، مول أكبر كارطة كيدي نقاط الخصم كاملين.</li>
            <li><strong>ترينغا (3 أوراق):</strong> +1 عود (5 نقط). كتغلب الروندا وكتدي نقاطها.</li>
            <li><strong>كواطرو (4 أوراق):</strong> +2 عواد (10 نقط). كيغلب كلشي وكيدي جميع كومبوات الخصم.</li>
          </ul>
        `
      },
      {
        heading: 'الضربة، الخلاص، والميسة',
        body: `
          <ul>
            <li><strong>الضربة (Darb):</strong> ضربتي آخر كارطة تحطات ➔ <strong>+1 حجرة</strong>.</li>
            <li><strong>الخلاص (Khlis):</strong> رد الضربة المباشر ➔ <strong>+1 عود (5 نقط)</strong>.</li>
            <li><strong>زيد خلص:</strong> التالت رد الضربة ➔ <strong>+2 عواد (10 نقط)</strong>.</li>
            <li><strong>باستا (Basta):</strong> الرابع رد الضربة ➔ <strong>+3 عواد (15 نقطة)</strong>.</li>
            <li><strong>الميسة (Missa):</strong> مسحتي الطابلة كاملة ➔ <strong>+1 حجرة</strong>.</li>
          </ul>
        `
      },
      {
        heading: 'حساب الأوراق في نهاية اليد',
        body: `
          المعدل هو 20 ورقة. الفرقة لي جمعات أكثر من 20 ورقة كتاخد حجرة على كل ورقة زايدة: <code>النقط = عدد الأوراق - 20</code>.
        `
      }
    ]
  },

  fr: {
    dir: 'ltr',
    title: 'Règles de la Ronda Marocaine',
    sections: [
      {
        heading: 'Unités de score : 3oud et 7ajra',
        body: `
          <ul>
            <li><strong>1 7ajra (Pierre) = 1 point.</strong> 5 pierres se convertissent automatiquement en <strong>1 3oud</strong>.</li>
            <li><strong>1 3oud (Bâton) = 5 points.</strong></li>
          </ul>
        `
      },
      {
        heading: 'Les 2 Dfo3 (Match en 41 points)',
        body: `
          <ul>
            <li><strong>1er Dfo3 :</strong> Objectif de <strong>4 3ouds (20 points)</strong>.</li>
            <li><strong>2ème Dfo3 :</strong> Objectif de <strong>4 3ouds + 1 7ajra (21 points)</strong>. Total gagnant : <strong>41 points</strong>.</li>
          </ul>
        `
      },
      {
        heading: 'Distribution 4-3-3 (40 cartes)',
        body: `
          <ul>
            <li>1ère donne : <strong>4 cartes</strong> chacun (16 cartes).</li>
            <li>2ème donne : <strong>3 cartes</strong> chacun (12 cartes).</li>
            <li>3ème donne : <strong>3 cartes</strong> chacun (12 cartes) — Total : 40 cartes.</li>
          </ul>
        `
      },
      {
        heading: 'Combos, Prises & 9a3a au Roi (12)',
        body: `
          <ul>
            <li><strong>Ronda (paire) :</strong> +1 pt · <strong>Tringa (brelan) :</strong> +5 pts · <strong>Quarteto (carré) :</strong> +10 pts.</li>
            <li><strong>Darb :</strong> +1 pt · <strong>Khlis :</strong> +5 pts · <strong>Zid Khles :</strong> +10 pts · <strong>Basta :</strong> +15 pts.</li>
            <li><strong>9a3a au 12 (Roi) :</strong> Capturer sur le tout dernier pli avec un 12 rapporte <strong>1 3oud (+5 pts)</strong>.</li>
          </ul>
        `
      }
    ]
  },

  en: {
    dir: 'ltr',
    title: 'Authentic Moroccan Ronda Rules',
    sections: [
      {
        heading: 'Scoring Units: 3oud & 7ajra',
        body: `
          <ul>
            <li><strong>1 7ajra (Stone) = 1 point.</strong> Every 5 stones automatically convert into <strong>1 3oud</strong>.</li>
            <li><strong>1 3oud (Stick) = 5 points.</strong></li>
          </ul>
        `
      },
      {
        heading: 'The 2 Dfo3 Stages (41 Points Match)',
        body: `
          <ul>
            <li><strong>1st Dfo3:</strong> Target is <strong>4 3ouds (20 points)</strong>.</li>
            <li><strong>2nd Dfo3:</strong> Target is <strong>4 3ouds + 1 7ajra (21 points)</strong>. First team to <strong>41 points</strong> wins!</li>
          </ul>
        `
      },
      {
        heading: '4-3-3 Dealing Sequence (40 Cards)',
        body: `
          <ul>
            <li>Deal 1: <strong>4 cards</strong> each (16 cards).</li>
            <li>Deal 2: <strong>3 cards</strong> each (12 cards).</li>
            <li>Deal 3: <strong>3 cards</strong> each (12 cards) — Total 40 cards.</li>
          </ul>
        `
      },
      {
        heading: 'Combos, Streaks & 9a3a with King (12)',
        body: `
          <ul>
            <li><strong>Ronda (2 of a kind):</strong> +1 pt · <strong>Tringa (3):</strong> +5 pts · <strong>Quarteto (4):</strong> +10 pts.</li>
            <li><strong>Darb:</strong> +1 pt · <strong>Khlis:</strong> +5 pts · <strong>Zid Khles:</strong> +10 pts · <strong>Basta:</strong> +15 pts.</li>
            <li><strong>9a3a b'12:</strong> Capturing on the 40th and final trick with a <strong>12 (King)</strong> awards <strong>1 3oud (+5 pts)</strong>.</li>
          </ul>
        `
      }
    ]
  }
};

class RulesModalManager {
  constructor() {
    this.currentLang = 'ar';
  }

  renderRules(lang = 'ar') {
    this.currentLang = lang;
    const content = RULES_CONTENT[lang] || RULES_CONTENT.ar;
    const container = document.getElementById('rules-content-body');
    const titleEl = document.getElementById('rules-modal-title');

    if (titleEl) titleEl.textContent = content.title;
    if (!container) return;

    container.dir = content.dir || 'rtl';
    container.innerHTML = content.sections.map(sec => `
      <div class="rules-section">
        <h3>${sec.heading}</h3>
        <div class="rules-section-content">${sec.body}</div>
      </div>
    `).join('');

    document.querySelectorAll('.rules-tab').forEach(btn => {
      btn.classList.toggle('active', btn.dataset.lang === lang);
    });
  }
}

window.rulesModalManager = new RulesModalManager();
