// خادم «البحث في مكتبة قاف» الدائم على Cloudflare Workers (كلاود فلير ووركرز).
// أمر الشيخ وحيد (٢٩ ديسمبر ٢٠٢٦ ١:١٥–١:١٨ م): «ادخل كل مكتبة قاف…» — «الخيار ب» — «نعم نقل البحث على خادم».
// فيبحث في مكتبة قاف كلها (بلا قائمة)، ويعمل ليلاً ونهاراً بدل خادم اللابتوب.
//
// المفتاح السري لا يُكتب هنا أبداً: يضعه صاحب الحساب بنفسه في إعدادات الخادم
// باسم QAF_API_KEY (نوع Secret)، فيقرؤه هذا البرنامج من env.QAF_API_KEY.
//
// الطرق التي يطلبها التطبيق (نفس طرق خادم اللابتوب، فلا يتغير شيء في التطبيق إلا العنوان):
//   GET  /turath/status  → {"open": true}
//   POST /turath  {"q": "...", "limit": 4..20}  → {"results": [...]}

// تنظيف المفتاح من الفراغات والأسطر والعلامات الخفية التي تدخل عند النسخ (مثل علامة الاتجاه العربية)
const cleanKey = (k) => String(k || '').replace(/[^\x21-\x7E]/g, '');

const API = 'https://api.qaf.ai/v1';
const WEEK = 7 * 86400;

const json = (obj, status = 200) =>
  new Response(JSON.stringify(obj), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', 'Access-Control-Allow-Origin': '*' },
  });

// إزالة وسوم HTML إن وُجدت، مع إبقاء النص كما هو حرفاً حرفاً
const plain = (t) =>
  String(t || '')
    .replace(/<br\s*\/?>|<\/p>/g, '\n')
    .replace(/<[^>]+>/g, '')
    .replace(/[ \t]+/g, ' ')
    .trim();

// توحيد الكتابة العربية لاكتشاف النص المكرر من طبعتين
const norm = (s) =>
  String(s || '')
    .replace(/[\u064B-\u0652\u0670\u0640]/g, '')
    .replace(/[إأآٱ]/g, 'ا')
    .replace(/ة/g, 'ه')
    .replace(/ى/g, 'ي')
    .replace(/[^\u0621-\u064A ]/g, '')
    .replace(/\s+/g, ' ')
    .trim();

function result(x) {
  const b = x.book || {};
  const a = x.author || {};
  const t = plain(x.title);
  return {
    id: x.id || '',
    text: plain(x.text),
    title: /[\u0600-\u06FF]/.test(t) ? t : '',
    book: b.titleArabic || b.title || '',
    bookId: b.id || '',
    author: a.nameArabic || a.name || '',
    authorId: a.id ?? null,
    pages: (x.pages || []).filter((p) => p && typeof p === 'object').map((p) => ({ vol: p.vol, page: p.page })),
    url: x.url || '',
    turathUrl: x.turathUrl || '',
  };
}

async function search(env, ctx, q, limit) {
  // الأسئلة المتكررة تُحفظ أسبوعاً، توفيراً لحصة قاف الأسبوعية
  const cache = caches.default;
  const ck = new Request('https://turath.cache/' + encodeURIComponent(limit + '|' + q));
  const hit = await cache.match(ck);
  if (hit) return hit;

  const r = await fetch(API + '/search', {
    method: 'POST',
    headers: { Authorization: 'Bearer ' + cleanKey(env.QAF_API_KEY), 'Content-Type': 'application/json' },
    body: JSON.stringify({ query: q, limit, locale: 'ar' }),
  });
  if (r.status === 401) return json({ detail: 'مفتاح مكتبة قاف غير صحيح' }, 503);
  if (r.status === 429) return json({ detail: 'بلغ البحث في كتب التراث حدّه الآن، حاول بعد قليل' }, 429);
  if (r.status === 400) return json({ results: [] });
  // رمز ردّ قاف (لا يكشف المفتاح) ليُعرف السبب: 403 حجب، 404 مسار، 5xx عطل عند قاف
  if (r.status !== 200) return json({ detail: 'تعذّر الاتصال بمكتبة قاف، حاول بعد قليل', upstream: r.status }, 502);

  const data = await r.json();
  const out = [];
  const seen = new Set();
  for (const x of data.results || []) {
    if (!x || typeof x !== 'object') continue;
    const it = result(x);
    const sig = norm(it.text).slice(0, 80);
    if (!it.text || seen.has(it.id) || seen.has(sig)) continue;
    seen.add(it.id);
    seen.add(sig);
    out.push(it);
  }
  const body = JSON.stringify({ results: out.slice(0, limit) });
  // نسخة الحفظ تُنشأ بترويستها كاملة (ترويسات الردّ المنسوخ لا تُعدَّل في كلاود فلير)
  const toCache = new Response(body, {
    headers: { 'Content-Type': 'application/json; charset=utf-8', 'Access-Control-Allow-Origin': '*', 'Cache-Control': 'public, max-age=' + WEEK },
  });
  ctx.waitUntil(cache.put(ck, toCache).catch(() => {}));
  return new Response(body, { headers: { 'Content-Type': 'application/json; charset=utf-8', 'Access-Control-Allow-Origin': '*' } });
}

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    if (request.method === 'OPTIONS') return json({});
    if (url.pathname === '/turath/status') return json({ open: !!env.QAF_API_KEY });
    // تجربة من المتصفح مباشرة: /turath/test?q=الصبر (لمعرفة ردّ قاف عند الخطأ)
    if (url.pathname === '/turath/test') {
      if (!env.QAF_API_KEY) return json({ detail: 'مفتاح مكتبة قاف لم يوضع على الخادم بعد' }, 503);
      const q = String(url.searchParams.get('q') || 'الصبر').slice(0, 300);
      try {
        return await search(env, ctx, q, 3);
      } catch (e) {
        return json({ detail: 'خطأ داخل الخادم', upstream: String((e && e.message) || e).slice(0, 200) }, 500);
      }
    }
    if (url.pathname === '/turath' && request.method === 'POST') {
      if (!env.QAF_API_KEY) return json({ detail: 'مفتاح مكتبة قاف لم يوضع على الخادم بعد' }, 503);
      let body = {};
      try {
        body = await request.json();
      } catch (_) {}
      const q = String(body.q || '').replace(/\s+/g, ' ').trim().slice(0, 300);
      if (q.length < 2) return json({ detail: 'اكتب كلمتين أو أكثر للبحث.' }, 400);
      const limit = Math.min(20, Math.max(1, parseInt(body.limit, 10) || 4));
      try {
        return await search(env, ctx, q, limit);
      } catch (e) {
        return json({ detail: 'تعذّر الاتصال بمكتبة قاف، حاول بعد قليل', upstream: String((e && e.message) || e).slice(0, 120) }, 502);
      }
    }
    return json({ detail: 'غير موجود' }, 404);
  },
};
