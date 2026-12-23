import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { supabase } from './supabase.js';
import { kGovernorates, kMarkaz } from './data.js';

const STATUS = { pending: 'مستني ممرض', accepted: 'اتاخد', completed: 'خلص', cancelled: 'ملغي' };

function Login({ onDone }) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);

  async function submit(e) {
    e.preventDefault();
    setBusy(true);
    setError('');
    const { error: authError } = await supabase.auth.signInWithPassword({ email, password });
    if (authError) {
      setError('الإيميل أو كلمة السر غلط.');
      setBusy(false);
      return;
    }
    const { data: isAdmin } = await supabase.rpc('is_admin');
    if (!isAdmin) {
      await supabase.auth.signOut();
      setError('مش مصرح. اللوحة دي للمشرف بس.');
      setBusy(false);
      return;
    }
    setBusy(false);
    onDone();
  }

  return (
    <div className="login-wrap">
      <form className="card login" onSubmit={submit}>
        <h1>لوحة المشرف</h1>
        <p className="muted">دخول بحساب المشرف بس.</p>
        <label>الإيميل</label>
        <input dir="ltr" value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="username" />
        <label>كلمة السر</label>
        <input dir="ltr" type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" />
        {error && <div className="error">{error}</div>}
        <button disabled={busy}>{busy ? 'بندخل…' : 'دخول'}</button>
      </form>
    </div>
  );
}

function Stat({ label, value }) {
  return (
    <div className="stat">
      <div className="stat-value">{value}</div>
      <div className="stat-label">{label}</div>
    </div>
  );
}

function Dashboard({ data }) {
  if (!data) return <p className="muted">بنحمّل…</p>;
  const govs = data.by_governorate || [];
  const max = govs.reduce((m, g) => Math.max(m, g.c), 1);
  return (
    <>
      <div className="stats">
        <Stat label="طلبات النهارده" value={data.today_total ?? 0} />
        <Stat label="مفتوحة" value={data.open_pending ?? 0} />
        <Stat label="شغالة" value={data.accepted ?? 0} />
        <Stat label="مكتملة" value={data.completed ?? 0} />
        <Stat label="متوسط التقييم" value={data.ratings_count ? `${data.avg_rating} من ٥` : '—'} />
        <Stat label="ممرضين معتمدين" value={data.nurses_approved ?? 0} />
        <Stat label="مستنيين موافقة" value={data.nurses_pending ?? 0} />
      </div>
      <h2>آخر الطلبات</h2>
      <table>
        <thead>
          <tr><th>المريض</th><th>المكان</th><th>الخدمة</th><th>الإجمالي</th>
            <th>مين يجي</th><th>الدفع</th><th>الحالة</th></tr>
        </thead>
        <tbody>
          {(data.recent || []).map((r) => (
            <tr key={r.id}>
              <td>{r.patient_name || 'مريض'}</td>
              <td>{r.governorate}{r.markaz ? ` · ${r.markaz}` : ''}</td>
              <td>{r.service_type}</td>
              <td>{r.total_amount ?? r.service_price ?? 0}</td>
              <td>{r.preferred_gender === 'male' ? 'ممرض' : r.preferred_gender === 'female' ? 'ممرضة' : 'أي حد'}</td>
              <td>{r.payment_method === 'wallet' ? 'محفظة' : r.payment_method === 'instapay' ? 'إنستا باي' : r.payment_method === 'visa' ? 'فيزا' : 'كاش'}</td>
              <td>{STATUS[r.status] || r.status}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <h2>طلبات النهارده حسب المحافظة</h2>
      {govs.length === 0 ? <p className="muted">مفيش طلبات النهارده.</p> : (
        <div className="bars">
          {govs.map((g) => (
            <div className="bar-row" key={g.governorate}>
              <span className="bar-label">{g.governorate}</span>
              <span className="bar"><span style={{ width: `${(g.c / max) * 100}%` }} /></span>
              <span className="bar-count">{g.c}</span>
            </div>
          ))}
        </div>
      )}
    </>
  );
}

function Requests({ rows, onAction }) {
  const [status, setStatus] = useState('');
  const [gov, setGov] = useState('');
  const [markaz, setMarkaz] = useState('');
  const [day, setDay] = useState('');

  const filtered = useMemo(() => rows.filter((r) => {
    if (status && r.status !== status) return false;
    if (gov && r.governorate !== gov) return false;
    if (markaz && r.markaz !== markaz) return false;
    if (day && !(r.created_at || '').startsWith(day)) return false;
    return true;
  }), [rows, status, gov, markaz, day]);

  return (
    <>
      <div className="filters">
        <select value={status} onChange={(e) => setStatus(e.target.value)}>
          <option value="">كل الحالات</option>
          {Object.entries(STATUS).map(([k, v]) => <option key={k} value={k}>{v}</option>)}
        </select>
        <select value={gov} onChange={(e) => { setGov(e.target.value); setMarkaz(''); }}>
          <option value="">كل المحافظات</option>
          {kGovernorates.map((g) => <option key={g} value={g}>{g}</option>)}
        </select>
        <select value={markaz} onChange={(e) => setMarkaz(e.target.value)}>
          <option value="">كل المراكز</option>
          {(kMarkaz[gov] || []).map((m) => <option key={m} value={m}>{m}</option>)}
        </select>
        <input type="date" value={day} onChange={(e) => setDay(e.target.value)} />
        <span className="muted">{filtered.length} طلب</span>
      </div>
      <table>
        <thead>
          <tr><th>المريض</th><th>التليفون</th><th>المكان</th><th>الخدمة</th><th>الحالة</th><th>التقييم</th><th>إجراءات</th></tr>
        </thead>
        <tbody>
          {filtered.map((r) => (
            <tr key={r.id}>
              <td>{r.patient_name || 'مريض'}</td>
              <td dir="ltr">{r.phone}</td>
              <td>{r.governorate}{r.markaz ? ` · ${r.markaz}` : ''}</td>
              <td>{r.service_type}</td>
              <td>{r.preferred_gender === 'male' ? 'ممرض' : r.preferred_gender === 'female' ? 'ممرضة' : 'أي حد'}</td>
              <td>{r.payment_method === 'wallet' ? 'محفظة' : r.payment_method === 'instapay' ? 'إنستا باي' : r.payment_method === 'visa' ? 'فيزا' : 'كاش'}</td>
              <td>{STATUS[r.status] || r.status}</td>
              <td>{r.rating ? `${r.rating}★` : '—'}</td>
              <td className="actions">
                <button onClick={() => onAction('edit', r)}>تعديل</button>
                {r.status === 'completed' && <button onClick={() => onAction('reopen', r)}>رجّع</button>}
                <button className="danger" onClick={() => onAction('delete', r)}>مسح</button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </>
  );
}

function Nurses({ rows, stats, dues, onAction }) {
  const [form, setForm] = useState({
    full_name: '', phone: '', email: '', password: '',
    governorate: 'القاهرة', markaz: '', gender: 'female',
  });
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });
  return (
    <>
    <div className="nurse-form">
      <h2>أضف ممرض</h2>
      <p>الحساب بيتعمل معتمد على طول، والممرضة تدخل بيه على طول. الصور تتضاف بعدين من كارتّها.</p>
      <div className="row">
        <input placeholder="الاسم" value={form.full_name} onChange={set('full_name')} />
        <input placeholder="التليفون" value={form.phone} onChange={set('phone')} dir="ltr" />
        <input placeholder="الإيميل" value={form.email} onChange={set('email')} dir="ltr" />
        <input placeholder="الباسورد (٦ حروف على الأقل)" value={form.password} onChange={set('password')} dir="ltr" />
      </div>
      <div className="row">
        <select value={form.governorate} onChange={set('governorate')}>
          {kGovernorates.map((g) => <option key={g} value={g}>{g}</option>)}
        </select>
        <input placeholder="المركز" value={form.markaz} onChange={set('markaz')} />
        <select value={form.gender} onChange={set('gender')}>
          <option value="female">ممرضة</option>
          <option value="male">ممرض</option>
        </select>
        <button onClick={() => onAction('createNurse', form)}>إنشاء الحساب</button>
      </div>
    </div>
    <table>
      <thead>
        <tr><th>الصورة</th><th>الاسم</th><th>التليفون</th><th>المكان</th><th>الحالة</th><th>مستحقات</th><th>التقييم</th><th>الكارنيه</th><th>إجراءات</th></tr>
      </thead>
      <tbody>
        {rows.map((n) => {
          const st = stats[n.user_id];
          return (
            <tr key={n.user_id}>
              <td><Avatar path={n.avatar_path} /></td>
              <td>{n.full_name || n.email}</td>
              <td dir="ltr">{n.phone}</td>
              <td>{n.governorate}{n.markaz ? ` · ${n.markaz}` : ''}</td>
              <td>{n.status === 'approved' ? 'معتمد' : n.status === 'pending' ? 'منتظر' : n.status === 'suspended' ? 'موقوف' : 'مرفوض'}</td>
              <td>
                {(() => {
                  const d = dues[n.user_id];
                  if (!d || !(Number(d.total_due) > 0)) return <span>—</span>;
                  return (
                    <span>
                      {Number(d.total_due).toFixed(0)} ج.م
                      {d.due_date ? <small> · مستحق {d.due_date}</small> : null}
                      {Number(d.days_late) > 0 ? <small> · متأخر {d.days_late} يوم</small> : null}
                      {Number(d.undated_amount) > 0 ? <small> · منها {Number(d.undated_amount).toFixed(0)} ج.م تاريخ غير معروف ({d.undated_count})</small> : null}
                      {d.last_closed_at ? <small> · آخر زيارة مقفولة {new Date(d.last_closed_at).toLocaleDateString('ar-EG')}</small> : null}
                      <br />
                      <button onClick={() => onAction('settleDues', n)}>تم السداد</button>
                    </span>
                  );
                })()}
              </td>
              <td>{st && st[1] ? `${st[0]} من ٥ (${st[1]})` : '—'}</td>
              <td className="docs">
                <Doc path={n.id_card_path} label="كارنيه" />
                <Doc path={n.national_id_path} label="بطاقة" />
                <Doc path={n.cv_path} label="CV" />
              </td>
              <td className="actions">
                {n.status !== 'approved' && <button onClick={() => onAction('approve', n)}>قبول</button>}
                {n.status !== 'suspended' && <button onClick={() => onAction('suspend', n)}>إيقاف</button>}
                <button onClick={() => onAction('edit', n)}>تعديل</button>
                <button onClick={() => onAction('password', n)}>باسورد</button>
                <button className="danger" onClick={() => onAction('delete', n)}>حذف</button>
              </td>
            </tr>
          );
        })}
      </tbody>
    </table>
    </>
  );
}

function Team({ rows, onAction }) {
  const [form, setForm] = useState({ full_name: '', phone: '', email: '', password: '' });
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });
  const roleLabel = (r) => (r === 'support' ? 'خدمة العملاء' : r === 'admin' ? 'مشرف' : 'ممرض');
  const statusLabel = (st) => (st === 'approved' ? 'شغال' : st === 'pending' ? 'منتظر'
    : st === 'suspended' ? 'موقوف' : 'مرفوض');
  return (
    <>
      <div className="nurse-form">
        <h2>أضف خدمة عملاء</h2>
        <p>بتشوف الطلبات وتكلم المريض والممرض. مفيش أسعار ولا حسابات ولا ممرضين ولا إعدادات.</p>
        <div className="row">
          <input placeholder="الاسم" value={form.full_name} onChange={set('full_name')} />
          <input placeholder="التليفون" value={form.phone} onChange={set('phone')} dir="ltr" />
          <input placeholder="الإيميل" value={form.email} onChange={set('email')} dir="ltr" />
          <input placeholder="الباسورد (٦ حروف على الأقل)" value={form.password} onChange={set('password')} dir="ltr" />
          <button onClick={() => onAction('createSupport', form)}>إنشاء الحساب</button>
        </div>
      </div>
      <table>
        <thead>
          <tr><th>الاسم</th><th>الدور</th><th>التليفون</th><th>الإيميل</th><th>الحالة</th><th>CV</th><th>إجراءات</th></tr>
        </thead>
        <tbody>
          {rows.map((n) => (
            <tr key={n.user_id}>
              <td>{n.full_name || n.email}</td>
              <td>{roleLabel(n.role)}</td>
              <td dir="ltr">{n.phone}</td>
              <td dir="ltr">{n.email}</td>
              <td>{statusLabel(n.status)}</td>
              <td className="docs"><Doc path={n.cv_path} label="اعرض الـCV" /></td>
              <td className="actions">
                {n.status !== 'approved' && <button onClick={() => onAction('approve', n)}>قبول</button>}
                {n.status !== 'suspended' && <button onClick={() => onAction('suspend', n)}>إيقاف</button>}
                <button onClick={() => onAction('edit', n)}>تعديل</button>
                <button onClick={() => onAction('password', n)}>باسورد</button>
                <button className="danger" onClick={() => onAction('delete', n)}>حذف</button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </>
  );
}

function Avatar({ path }) {
  const [url, setUrl] = useState(null);
  useEffect(() => {
    let alive = true;
    if (!path) return undefined;
    supabase.storage.from('nurse-ids').createSignedUrl(path, 300).then(({ data }) => {
      if (alive && data) setUrl(data.signedUrl);
    });
    return () => { alive = false; };
  }, [path]);
  return url ? <img className="avatar" src={url} alt="" /> : <span className="avatar empty">؟</span>;
}

function Doc({ path, label }) {
  const [url, setUrl] = useState(null);
  useEffect(() => {
    let alive = true;
    if (!path) return undefined;
    supabase.storage.from('nurse-ids').createSignedUrl(path, 300).then(({ data }) => {
      if (alive && data) setUrl(data.signedUrl);
    });
    return () => { alive = false; };
  }, [path]);
  if (!path) return <span className="muted">مفيش</span>;
  return url ? <a href={url} target="_blank" rel="noreferrer">{label}</a> : <span className="muted">…</span>;
}

function Accounts({ data, services, products, closed, onAction }) {
  if (!data) return <p className="muted">بنحمّل…</p>;
  return (
    <>
      <div className="stats">
        <Stat label="النهارده" value={data.today} />
        <Stat label="الشهر" value={data.month} />
        <Stat label="الإجمالي" value={data.all_time} />
        <Stat label="مستحق للممرضين" value={data.owed_to_nurses} />
        <Stat label="لسه ما اتحصلش" value={data.uncollected} />
      </div>
      <p className="muted">السعر للخدمة فقط — الأدوية والمستلزمات على المريض.</p>
      <h2>أسعار الخدمات</h2>
      <table>
        <thead><tr><th>الخدمة</th><th>النوع</th><th>السعر</th><th>نصيب الممرض</th><th>متاحة</th><th>إجراءات</th></tr></thead>
        <tbody>
          {services.map((s) => (
            <tr key={s.id}>
              <td>{s.name}</td>
              <td>{s.section === 'lab' ? 'تحليل' : s.section === 'elderly' ? 'كبار السن' : 'تمريض عام'}</td>
              <td>{s.price}</td>
              <td>{s.nurse_share_type === 'fixed' ? `${s.nurse_share_value} جنيه` : `${s.nurse_share_value}%`}</td>
              <td>{s.active ? 'أيوه' : 'لأ'}</td>
              <td className="actions"><button onClick={() => onAction('service', s)}>تعديل</button></td>
            </tr>
          ))}
        </tbody>
      </table>
      <h2>المرضى</h2>
      <table>
        <thead><tr><th>الاسم</th><th>التليفون</th><th>المحافظة</th><th>المركز</th><th>عدد الطلبات</th><th>آخر طلب</th></tr></thead>
        <tbody>
          {(patients || []).map((p) => (
            <tr key={p.id}>
              <td>{p.name || '—'}</td>
              <td>{p.phone || '—'}</td>
              <td>{p.governorate || '—'}</td>
              <td>{p.markaz || '—'}</td>
              <td>{p.requests_count}</td>
              <td>{p.last_at ? new Date(p.last_at).toLocaleDateString('ar-EG') : '—'}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <h2>الأدوية والمستلزمات</h2>
      <p className="muted">الأسعار قابلة للتعديل. <button onClick={() => onAction('product-new', {})}>إضافة بند</button></p>
      <table>
        <thead><tr><th>البند</th><th>الفئة</th><th>السعر</th><th>متاح</th><th>إجراءات</th></tr></thead>
        <tbody>
          {(products || []).map((p) => (
            <tr key={p.id}>
              <td>{p.name}</td>
              <td>{p.category}</td>
              <td>{p.price}</td>
              <td>{p.active ? 'أيوه' : 'لأ'}</td>
              <td className="actions"><button onClick={() => onAction('product', p)}>تعديل</button></td>
            </tr>
          ))}
        </tbody>
      </table>
      <h2>الزيارات المكتملة</h2>
      <table>
        <thead><tr><th>المريض</th><th>الخدمة</th><th>المكان</th><th>الممرض</th><th>السعر</th><th>الدفع</th><th>للممرض</th><th>للمنصة</th><th>اتقفلت في</th><th>اتحصّل</th><th>اتدفع</th></tr></thead>
        <tbody>
          {(data.rows || []).map((r) => (
            <tr key={r.id}>
              <td>{r.patient_name || 'مريض'}</td>
              <td>{r.service_type}</td>
              <td>{r.preferred_gender === 'male' ? 'ممرض' : r.preferred_gender === 'female' ? 'ممرضة' : 'أي حد'}</td>
              <td>{r.payment_method === 'wallet' ? 'محفظة' : r.payment_method === 'instapay' ? 'إنستا باي' : r.payment_method === 'visa' ? 'فيزا' : 'كاش'}</td>
              <td>{r.governorate}{r.markaz ? ` · ${r.markaz}` : ''}</td>
              <td>{r.nurse_name || '—'}</td>
              <td>{r.service_price ?? 0}</td>
              <td>{r.payment_method === 'wallet' ? 'محفظة' : r.payment_method === 'instapay' ? 'إنستا باي' : r.payment_method === 'visa' ? 'فيزا' : 'كاش'}</td>
              <td>{r.nurse_share_amount ?? 0}</td>
              <td>{r.platform_share_amount ?? 0}</td>
              <td>{(() => {
                const c = closed[r.id];
                if (!c) return <span title="اتقفلت قبل ما نسجّل وقت الإقفال">تاريخ غير معروف</span>;
                const d = new Date(c);
                return `${d.getDate()}/${d.getMonth() + 1}/${d.getFullYear()}`;
              })()}</td>
              <td><button onClick={() => onAction('collected', r)}>{r.collected_at ? 'اتحصّل ✓' : 'علّم'}</button></td>
              <td><button onClick={() => onAction('paid', r)}>{r.paid_nurse_at ? 'اتدفع ✓' : 'علّم'}</button></td>
            </tr>
          ))}
        </tbody>
      </table>
    </>
  );
}

const SWITCHES = [
  ['section_nursing', 'قسم: تمريض عام'],
  ['section_lab', 'قسم: تحاليل منزلية'],
  ['section_elderly', 'قسم: رعاية كبار السن'],
  ['section_products', 'قسم: الأدوية والأدوات'],
  ['feature_rating', 'التقييم بعد الزيارة'],
  ['feature_gender', 'تفضيل ممرض / ممرضة'],
  ['feature_payments', 'طرق الدفع (المفتاح الرئيسي)'],
  ['pay_cash', 'الدفع: كاش'],
  ['pay_wallet', 'الدفع: محفظة موبايل'],
  ['pay_instapay', 'الدفع: إنستا باي'],
  ['pay_visa', 'الدفع: فيزا'],
  ['feature_map', 'الخريطة والدبوس'],
  ['feature_supplies', 'المستلزمات مع الطلب'],
  ['feature_nurse_signup', 'تسجيل ممرضين جدد'],
  ['nurse_dues_enforce', 'إيقاف الممرضين المتأخرين'],
  ['maintenance', 'إيقاف الخدمة مؤقتًا (صيانة)'],
];

function Control({ settings, graceDays, services, products, onAction }) {
  return (
    <>
      <h2>المفاتيح</h2>
      <table>
        <thead><tr><th>المفتاح</th><th>الحالة</th><th>إجراءات</th></tr></thead>
        <tbody>
          {SWITCHES.map(([key, label]) => (
            <tr key={key}>
              <td>{label}</td>
              <td>{(settings[key] ?? true) ? 'مفتوح' : 'مقفول'}</td>
              <td className="actions">
                <button onClick={() => onAction('setting', { key })}>
                  {(settings[key] ?? true) ? 'اقفل' : 'افتح'}
                </button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
      <h2>مستحقات الممرضين</h2>
      <table>
        <thead><tr><th>الإعداد</th><th>القيمة</th><th>إجراءات</th></tr></thead>
        <tbody>
          <tr>
            <td>مدة السماح قبل الإيقاف (أيام)</td>
            <td>{graceDays ?? 7} يوم</td>
            <td className="actions">
              <button onClick={() => onAction('grace', { value: graceDays ?? 7 })}>تعديل</button>
            </td>
          </tr>
        </tbody>
      </table>
      <p>الممرضة اللي عليها مستحقات (نصيب المنصة على زياراتها) متأخرة أكتر من مدة السماح بيتوقف حسابها تلقائيًا، وبيرجع معتمد أول ما تسجّل «تم السداد».</p>
      <h2>خدمات</h2>
      <table>
        <thead><tr><th>الخدمة</th><th>القسم</th><th>السعر</th><th>الحالة</th><th>إجراءات</th></tr></thead>
        <tbody>
          {services.map((s) => (
            <tr key={s.id}>
              <td>{s.name}</td>
              <td>{s.section === 'lab' ? 'تحاليل' : s.section === 'elderly' ? 'كبار السن' : 'تمريض'}</td>
              <td>{s.price}</td>
              <td>{s.active ? 'مفتوح' : 'مقفول'}</td>
              <td className="actions">
                <button onClick={() => onAction('service', s)}>تعديل</button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
      <h2>أدوية وأدوات</h2>
      <table>
        <thead><tr><th>البند</th><th>السعر</th><th>الحالة</th><th>إجراءات</th></tr></thead>
        <tbody>
          {products.map((p) => (
            <tr key={p.id}>
              <td>{p.name}</td>
              <td>{p.price}</td>
              <td>{p.active ? 'مفتوح' : 'مقفول'}</td>
              <td className="actions"><button onClick={() => onAction('product', p)}>تعديل</button></td>
            </tr>
          ))}
        </tbody>
      </table>
    </>
  );
}

export default function App() {
  const [session, setSession] = useState(null);
  const [tab, setTab] = useState('dashboard');
  const [dash, setDash] = useState(null);
  const [requests, setRequests] = useState([]);
  const [nurses, setNurses] = useState([]);
  const [dues, setDues] = useState({});
  const [graceDays, setGraceDays] = useState(7);
  const [closed, setClosed] = useState({});
  const [team, setTeam] = useState([]);
  const [stats, setStats] = useState({});
  const [accounts, setAccounts] = useState(null);
  const [services, setServices] = useState([]);
  const [products, setProducts] = useState([]);
  const [patients, setPatients] = useState([]);
  const [settings, setSettings] = useState({});
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => setSession(data.session));
    const { data: sub } = supabase.auth.onAuthStateChange((_e, s) => setSession(s));
    return () => sub.subscription.unsubscribe();
  }, []);

  const load = useCallback(async () => {
    setError('');
    const { data: dashData, error: dashError } = await supabase.rpc('admin_dashboard');
    if (dashError) { setError('مش قادرين نجيب الأرقام.'); return; }
    setDash(dashData);
    const { data: reqRows } = await supabase.from('requests').select('*').order('created_at', { ascending: false }).limit(200);
    setRequests(reqRows || []);
    const { data: nurseRows } = await supabase.from('profiles').select('*').eq('role', 'nurse').order('created_at', { ascending: false });
    setNurses(nurseRows || []);
    // مستحقات كل ممرضة (نصيب المنصة المتأخر) — من نفس مصدر الحقيقة على السيرفر.
    const duesMap = {};
    await Promise.all((nurseRows || []).map(async (n) => {
      const { data: d } = await supabase.rpc('admin_nurse_dues', { p_user_id: n.user_id });
      if (d) duesMap[n.user_id] = d;
    }));
    setDues(duesMap);
    const { data: teamRows } = await supabase.from('profiles').select('*').in('role', ['nurse', 'support']).order('created_at', { ascending: false });
    setTeam(teamRows || []);
    const { data: acct } = await supabase.rpc('admin_accounts');
    setAccounts(acct);
    const { data: closedMap } = await supabase.rpc('admin_visit_closed');
    setClosed(closedMap || {});
    const { data: svc } = await supabase.from('services').select('*').order('name');
    setServices(svc || []);
    const { data: prods } = await supabase.from('products').select('*').order('category');
    setProducts(prods || []);
    const { data: pts } = await supabase.rpc('admin_patients');
    setPatients(pts || []);
    const { data: sets } = await supabase.from('app_settings').select('*');
    const smap = {};
    (sets || []).forEach((r) => { smap[r.key] = r.value === true || r.value === 'true'; });
    setSettings(smap);
    const graceRow = (sets || []).find((r) => r.key === 'nurse_dues_grace_days');
    if (graceRow) setGraceDays(Number(graceRow.value) || 7);
    const { data: ratingRows } = await supabase.rpc('nurse_ratings');
    const map = {};
    (ratingRows || []).forEach((r) => { map[r.user_id] = [r.avg_rating, r.ratings_count]; });
    setStats(map);
  }, []);

  useEffect(() => {
    if (session) load();
  }, [session, load]);

  async function act(kind, row) {
    setNotice('');
    if (kind === 'collected') {
      await supabase.rpc('admin_mark_collected', { p_id: row.id, p_value: !row.collected_at });
      load();
      return;
    }
    if (kind === 'paid') {
      await supabase.rpc('admin_mark_paid', { p_id: row.id, p_value: !row.paid_nurse_at });
      load();
      return;
    }
    if (kind === 'settleDues') {
      if (!confirm(`تسجيل مستحقات ${row.full_name || row.email} كمدفوعة؟ الحساب هيرجع معتمد لو كان موقوف بسببها.`)) return;
      await supabase.rpc('admin_settle_nurse_dues', { p_user_id: row.user_id });
      setNotice('اتسجلت مدفوعة');
      load();
      return;
    }
    if (kind === 'grace') {
      const days = prompt('مدة السماح بالأيام قبل إيقاف الممرضة (0 = إيقاف فوري)', String(row.value ?? 7));
      if (days === null) return;
      const n = Number(days);
      if (!Number.isFinite(n) || n < 0) { setNotice('اكتب رقم صحيح'); return; }
      await supabase.rpc('admin_set_setting', { p_key: 'nurse_dues_grace_days', p_value: n });
      setNotice('اتحفظ');
      load();
      return;
    }
    if (kind === 'setting') {
      const turningOn = !settings[row.key];
      if (row.key === 'maintenance' && turningOn &&
        !confirm('تقفل الخدمة على المرضى والممرضين؟ إنت كمشرف بتفضل داخل وتقدر تقفلها من هنا في أي وقت.')) return;
      await supabase.rpc('admin_set_setting', { p_key: row.key, p_value: turningOn });
      load();
      return;
    }
    if (kind === 'product') {
      const price = prompt('سعر ' + row.name + ' بالجنيه', row.price ?? 0);
      if (price === null) return;
      await supabase.rpc('admin_upsert_product', {
        p_id: row.id, p_name: row.name, p_category: row.category,
        p_price: Number(price), p_active: row.active,
      });
      load();
      return;
    }
    if (kind === 'product-new') {
      const name = prompt('اسم البند الجديد');
      if (!name) return;
      const category = prompt('الفئة (أدوية / مستلزمات / محاليل / ضمادات)', 'مستلزمات');
      const price = prompt('السعر بالجنيه', 0);
      await supabase.rpc('admin_upsert_product', {
        p_name: name, p_category: category || 'مستلزمات', p_price: Number(price || 0), p_active: true,
      });
      load();
      return;
    }
    if (kind === 'items') {
      const count = Number(prompt('عدد بنود الطلب', '0') || 0);
      const items = [];
      for (let i = 0; i < count; i += 1) {
        const name = prompt('اسم البند ' + (i + 1));
        if (!name) break;
        const price = prompt('سعر الوحدة', 0);
        const qty = prompt('الكمية', 1);
        items.push({ name, unit_price: Number(price || 0), quantity: Number(qty || 1) });
      }
      await supabase.rpc('admin_set_request_items', { p_id: row.id, p_items: items });
      load();
      return;
    }
    if (kind === 'service') {
      const price = prompt('السعر بالجنيه', row.price ?? 0);
      if (price === null) return;
      const share = prompt('نصيب الممرض (% أو مبلغ)', row.nurse_share_value ?? 0);
      if (share === null) return;
      const active = confirm('متاحة للحجز؟ اضغط موافق لو أيوه');
      const svcSection = prompt('القسم: nursing_general أو lab أو elderly', row.section || 'nursing_general');
      if (svcSection === null) return;
      await supabase.rpc('admin_upsert_service', {
        p_id: row.id,
        p_name: row.name,
        p_price: Number(price) || 0,
        p_share_type: row.nurse_share_type || 'percent',
        p_share_value: Number(share) || 0,
        p_active: active,
        p_kind: svcSection === 'lab' ? 'lab' : 'nursing',
        p_section: svcSection,
      });
      load();
      return;
    }
    if (kind === 'createSupport') {
      const f = row;
      if (!f.full_name || !f.phone || !f.email || (f.password || '').length < 6) {
        alert('الاسم والتليفون والإيميل مطلوبين، والباسورد ٦ حروف على الأقل.');
        return;
      }
      const { data, error } = await supabase.functions.invoke('admin-nurse', {
        body: {
          action: 'create', role: 'support',
          full_name: f.full_name, phone: f.phone, email: f.email, password: f.password,
        },
      });
      if (error || !data?.ok) {
        const code = data?.code || '';
        alert(code === 'email_exists'
          ? 'الإيميل ده متسجل قبل كده — استخدم إيميل تاني.'
          : code === 'weak_password' ? 'الباسورد قصير.'
          : 'مش قادرين نعمل الحساب: ' + (data?.message || error?.message || code));
        return;
      }
      alert('اتعمل الحساب. تدخل بيه على طول، وقول للشخص الإيميل والباسورد.');
      load();
      return;
    }
    if (kind === 'createNurse') {
      const f = row;
      if (!f.full_name || !f.phone || !f.email || (f.password || '').length < 6) {
        alert('الاسم والتليفون والإيميل مطلوبين، والباسورد ٦ حروف على الأقل.');
        return;
      }
      const { data, error } = await supabase.functions.invoke('admin-nurse', {
        body: {
          action: 'create',
          full_name: f.full_name, phone: f.phone, email: f.email,
          password: f.password, governorate: f.governorate,
          markaz: f.markaz, gender: f.gender,
        },
      });
      if (error || !data?.ok) {
        const code = data?.code || '';
        alert(code === 'email_exists'
          ? 'الإيميل ده متسجل قبل كده — استخدم إيميل تاني أو رجّع لها باسورد جديد من كارتّها.'
          : code === 'weak_password' ? 'الباسورد قصير.'
          : 'مش قادرين نعمل الحساب: ' + (data?.message || error?.message || code));
        return;
      }
      alert('اتعمل الحساب. تدخل بيه على طول.');
      load();
      return;
    }
    if (kind === 'password' && row.user_id) {
      const pw = prompt('باسورد جديد (٦ حروف على الأقل)');
      if (!pw) return;
      if (pw.length < 6) { alert('الباسورد قصير.'); return; }
      const { data, error } = await supabase.functions.invoke('admin-nurse', {
        body: { action: 'reset', user_id: row.user_id, password: pw },
      });
      if (error || !data?.ok) { alert('مش قادرين نغير الباسورد: ' + (data?.code || error?.message || '')); return; }
      alert('الباسورد اتغير. قولها الباسورد ده: ' + pw);
      return;
    }
    if (kind === 'approve' || kind === 'suspend') {
      const status = kind === 'approve' ? 'approved' : 'suspended';
      const q = kind === 'approve'
        ? 'ترجّع/تقبل الممرض؟ الحساب هيرجع يشتغل عادي.'
        : 'توقف الممرض؟ الحساب هيتقفل ومش هيشوف طلبات. الملف والتقييمات والسجل بيفضلوا زي ما هم، وتقدر ترجّعه من نفس الشاشة.';
      if (!confirm(q)) return;
      await supabase.rpc('set_nurse_status', { p_user_id: row.user_id, p_status: status });
    } else if (kind === 'delete' && row.user_id) {
      if (!confirm('حذف نهائي: الملف بيتشال خالص والوصول بيتقطع — مش هيرجع بالترجيع. لو عايز توقفها مؤقتًا استخدم «إيقاف». تأكد؟')) return;
      await supabase.rpc('delete_nurse', { p_user_id: row.user_id });
    } else if (kind === 'delete' && row.id) {
      if (!confirm('تمسح الطلب؟')) return;
      await supabase.rpc('delete_request', { p_id: row.id });
    } else if (kind === 'reopen') {
      if (!confirm('ترجع الطلب لحالة اتاخد؟')) return;
      await supabase.rpc('reopen_request', { p_id: row.id });
    } else if (kind === 'edit' && row.user_id) {
      const full_name = prompt('الاسم', row.full_name || '');
      if (full_name === null) return;
      const phone = prompt('التليفون', row.phone || '');
      if (phone === null) return;
      await supabase.rpc('admin_update_nurse', { p_user_id: row.user_id, p_full_name: full_name, p_phone: phone });
    } else if (kind === 'edit' && row.id) {
      const address = prompt('العنوان', row.address || '');
      if (address === null) return;
      const status = prompt('الحالة (pending/accepted/completed/cancelled)', row.status);
      if (status === null) return;
      await supabase.rpc('admin_update_request', { p_id: row.id, p_address: address, p_status: status });
    }
    setNotice('اتحفظ');
    load();
  }

  if (!session) return <Login onDone={() => {}} />;

  return (
    <div className="app">
      <header>
        <h1>تمريضي — لوحة المشرف</h1>
        <nav>
          <button className={tab === 'dashboard' ? 'on' : ''} onClick={() => setTab('dashboard')}>لوحة التحكم</button>
          <button className={tab === 'requests' ? 'on' : ''} onClick={() => setTab('requests')}>الطلبات</button>
          <button className={tab === 'nurses' ? 'on' : ''} onClick={() => setTab('nurses')}>الممرضين</button>
          <button className={tab === 'team' ? 'on' : ''} onClick={() => setTab('team')}>الفريق</button>
          <button className={tab === 'accounts' ? 'on' : ''} onClick={() => setTab('accounts')}>الحسابات</button>
          <button className={tab === 'control' ? 'on' : ''} onClick={() => setTab('control')}>التحكم</button>
          <button onClick={() => supabase.auth.signOut()}>خروج</button>
        </nav>
      </header>
      {error && <div className="error">{error}</div>}
      {notice && <div className="notice">{notice}</div>}
      <main>
        {tab === 'dashboard' && <Dashboard data={dash} />}
        {tab === 'requests' && <Requests rows={requests} onAction={act} />}
        {tab === 'nurses' && <Nurses rows={nurses} stats={stats} dues={dues} onAction={act} />}
        {tab === 'team' && <Team rows={team} onAction={act} />}
        {tab === 'accounts' && <Accounts data={accounts} services={services} products={products} closed={closed} onAction={act} />}
        {tab === 'control' && <Control settings={settings} graceDays={graceDays} services={services} products={products} onAction={act} />}
      </main>
    </div>
  );
}
