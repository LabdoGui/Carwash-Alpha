/* Carwash — js/banco-supabase.js
   Sincroniza os dados com o Supabase (PostgreSQL + login), sem biblioteca: só fetch.
   SÓ FUNCIONA se SUPABASE_URL e SUPABASE_KEY (js/config.js) estiverem preenchidos; vazios, o app segue 100% local.
   Como funciona: o app continua lendo e gravando em D (cache no localStorage); este arquivo envia para o servidor
   só o que mudou (sbPush) e traz do servidor o que há de novo (sbPull). Esquema do banco: docs/banco-de-dados.sql. */
'use strict';
const SB = { on: !!(SUPABASE_URL && SUPABASE_KEY), ses: null, snap: {}, taken: [], busy: false, again: false, pulling: false };
const SB_SES = 'carwash.sb.ses',
  SB_SNAP = 'carwash.sb.snap',
  SB_UID = 'carwash.sb.uid';
const SB_TABLES = ['profiles', 'vehicles', 'bookings', 'booking_log', 'holds', 'requests'];
const SB_DELETABLE = ['vehicles', 'holds'];

const sbIso = t => (t ? new Date(t).toISOString() : null),
  sbMs = s => (s ? Date.parse(s) : null),
  sbNul = v => (v === '' || v === undefined ? null : v),
  sbHm = t => (t ? String(t).slice(0, 5) : t);
const sbLogId = (b, e) => b.id + '-' + e.at + '-' + e.st;
const sbIsStaff = () => !!SB.ses && (SB.ses.role === 'colaborador' || SB.ses.role === 'admin');
const sbEmailStaff = n => (n === 'admin' ? 'admin' : n.toLowerCase()) + '@' + STAFF_DOMAIN;

/* Tradução entre o formato do app (D) e as colunas do banco. to: app → banco; from: banco → app. */
const SBMAP = {
  profiles: {
    col: 'users',
    to: u => ({
      id: u.id,
      email: u.email,
      name: u.name,
      social_name: sbNul(u.socialName),
      use_social: !!u.useSocial,
      phone: sbNul(u.phone),
      terms_at: sbIso(u.termsAt),
      terms_v: sbNul(u.termsV),
      created_at: sbIso(u.createdAt)
    }),
    from: r => ({
      id: r.id,
      email: r.email,
      name: r.name,
      socialName: r.social_name || '',
      useSocial: !!r.use_social,
      phone: r.phone || '',
      termsAt: sbMs(r.terms_at),
      termsV: r.terms_v,
      createdAt: sbMs(r.created_at),
      role: r.role
    }),
    owner: u => u.id
  },
  vehicles: {
    col: 'vehicles',
    to: v => ({ id: v.id, user_id: v.userId, category: v.cat, subtype: v.sub, model: v.model, color: v.color, plate: v.plate }),
    from: r => ({ id: r.id, userId: r.user_id, cat: r.category, sub: r.subtype, model: r.model, color: r.color, plate: r.plate }),
    owner: v => v.userId
  },
  bookings: {
    col: 'bookings',
    to: b => ({
      id: b.id,
      code: b.code,
      user_id: b.userId,
      vehicle_id: b.vehicleId,
      service_id: b.serviceId,
      unit_id: b.unit,
      price: b.price,
      date: b.date,
      time: b.time,
      note: sbNul(b.obs),
      preferred_staff: sbNul(b.pref),
      status: b.status,
      staff: sbNul(b.staff),
      problem: sbNul(b.problem),
      arrived_at: sbIso(b.arrivedAt),
      pay: b.pay,
      paid: !!b.paid,
      paid_at: sbIso(b.paidAt),
      pix_txid: sbNul(b.pixTxid),
      card_brand: sbNul(b.cardBrand),
      card_last4: sbNul(b.cardLast4),
      created_at: sbIso(b.createdAt)
    }),
    from: r => ({
      id: r.id,
      code: r.code,
      userId: r.user_id,
      vehicleId: r.vehicle_id,
      serviceId: r.service_id,
      unit: r.unit_id,
      price: Number(r.price),
      date: r.date,
      time: sbHm(r.time),
      obs: r.note || '',
      pref: r.preferred_staff || '',
      status: r.status,
      staff: r.staff || undefined,
      problem: r.problem || undefined,
      arrivedAt: sbMs(r.arrived_at) || undefined,
      pay: r.pay,
      paid: !!r.paid,
      paidAt: sbMs(r.paid_at),
      pixTxid: r.pix_txid || undefined,
      cardBrand: r.card_brand || undefined,
      cardLast4: r.card_last4 || undefined,
      createdAt: sbMs(r.created_at)
    }),
    owner: b => b.userId
  },
  holds: {
    col: 'holds',
    to: h => ({ id: h.id, user_id: h.userId, unit_id: h.unit, date: h.date, time: h.time, expires_at: sbIso(h.exp) }),
    from: r => ({ id: r.id, userId: r.user_id, unit: r.unit_id, date: r.date, time: sbHm(r.time), exp: sbMs(r.expires_at) }),
    owner: h => h.userId
  },
  requests: {
    col: 'requests',
    to: q => ({
      id: q.id,
      booking_id: sbNul(q.bookingId),
      user_id: q.userId,
      type: q.type,
      text: sbNul(q.text),
      status: q.status,
      created_at: sbIso(q.at)
    }),
    from: r => ({ id: r.id, bookingId: r.booking_id, userId: r.user_id, type: r.type, text: r.text || '', status: r.status, at: sbMs(r.created_at) }),
    owner: q => q.userId
  }
};
/* o histórico (log) de cada agendamento vai para a tabela booking_log */
const sbLogTo = (b, e) => ({ id: sbLogId(b, e), booking_id: b.id, status: e.st, at: sbIso(e.at), by: e.by || 'Sistema', note: sbNul(e.note) });
const sbLogFrom = r => ({ st: r.status, at: sbMs(r.at), by: r.by, note: r.note || '' });

/* ============ sessão (login) ============ */
function sbLoadSes() {
  try {
    const r = sessionStorage.getItem(SB_SES) || localStorage.getItem(SB_SES);
    SB.ses = r ? JSON.parse(r) : null;
  } catch (e) {
    SB.ses = null;
  }
  try {
    SB.snap = JSON.parse(localStorage.getItem(SB_SNAP)) || {};
  } catch (e) {
    SB.snap = {};
  }
  SB_TABLES.forEach(t => (SB.snap[t] = SB.snap[t] || {}));
}
/* cliente fica em localStorage (continua logado); equipe em sessionStorage (some ao fechar a aba). Um não apaga o outro. */
function sbStoreSes(ses) {
  const old = SB.ses;
  SB.ses = ses;
  try {
    if (ses) (ses.persistent ? localStorage : sessionStorage).setItem(SB_SES, JSON.stringify(ses));
    else if (old) (old.persistent ? localStorage : sessionStorage).removeItem(SB_SES);
  } catch (e) {}
}
function sbSaveSnap() {
  try {
    localStorage.setItem(SB_SNAP, JSON.stringify(SB.snap));
  } catch (e) {}
}
const sbSaveLocal = () => {
  try {
    localStorage.setItem(KEY, JSON.stringify(D));
  } catch (e) {}
};
function sbReset() {
  SB.snap = {};
  SB_TABLES.forEach(t => (SB.snap[t] = {}));
  SB.taken = [];
  D = emptyDB();
  sbSaveLocal();
  sbSaveSnap();
}

async function sbAuth(path, body) {
  const r = await fetch(SUPABASE_URL + '/auth/v1/' + path, {
    method: 'POST',
    headers: { apikey: SUPABASE_KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify(body)
  });
  let j = {};
  try {
    j = await r.json();
  } catch (e) {}
  if (!r.ok) {
    const err = new Error(j.error_description || j.msg || j.message || 'erro');
    err.status = r.status;
    err.code = j.error_code || j.code || j.error || '';
    throw err;
  }
  return j;
}
const sbMakeSes = (j, persistent) => ({
  access: j.access_token,
  refresh: j.refresh_token,
  exp: Date.now() + (j.expires_in || 3600) * 1000,
  uid: j.user.id,
  email: j.user.email,
  persistent: !!persistent,
  role: 'cliente'
});
async function sbRefresh() {
  if (!SB.ses || !SB.ses.refresh) throw new Error('sem sessão');
  const j = await sbAuth('token?grant_type=refresh_token', { refresh_token: SB.ses.refresh });
  const old = SB.ses;
  sbStoreSes(Object.assign(sbMakeSes(j, old.persistent), { role: old.role }));
}

/* chamada ao banco (PostgREST). Renova o login sozinho quando vence. */
async function sbRest(method, path, body, rpc) {
  if (!SB.ses) throw new Error('sem sessão');
  if (SB.ses.exp - Date.now() < 30000) await sbRefresh();
  const go = () =>
    fetch(SUPABASE_URL + '/rest/v1/' + path, {
      method,
      headers: Object.assign(
        { apikey: SUPABASE_KEY, Authorization: 'Bearer ' + SB.ses.access, 'Content-Type': 'application/json' },
        method === 'GET' || rpc ? {} : { Prefer: 'return=minimal' }
      ),
      body: body === undefined ? undefined : JSON.stringify(body)
    });
  let r = await go();
  if (r.status === 401) {
    await sbRefresh();
    r = await go();
  }
  if (!r.ok) {
    let j = {};
    try {
      j = await r.json();
    } catch (e) {}
    const err = new Error(j.message || 'erro ' + r.status);
    err.status = r.status;
    err.code = j.code || '';
    throw err;
  }
  if (method === 'GET' || rpc) return r.json();
}

/* entra com e-mail e senha. persistent: clientes ficam logados; equipe só até fechar a aba. */
/* texto para o usuário conforme o erro: não chama de "sem conexão" o que é outro problema */
function sbMsg(e) {
  if (e.code === 'email_not_confirmed') return 'Seu e-mail ainda não foi confirmado. Abra a mensagem de confirmação ou peça ao administrador para liberar a conta.';
  if (e.code === 'invalid_credentials' || e.status === 400 || e.status === 401) return 'E-mail ou senha incorretos.';
  if (e.code === 'over_email_send_rate_limit') return 'O limite de e-mails de cadastro foi atingido. Espere alguns minutos e tente de novo.';
  if (e.status === 429) return 'Muitas tentativas seguidas. Espere alguns minutos e tente de novo.';
  if (e.status) return 'O servidor respondeu com erro ' + e.status + (e.code ? ' (' + e.code + ')' : '') + '. Tente de novo em instantes.';
  return 'Sem conexão com o servidor. Tente de novo.';
}
async function sbLogin(email, pw, persistent) {
  try {
    const j = await sbAuth('token?grant_type=password', { email, password: pw });
    return await sbStart(sbMakeSes(j, persistent));
  } catch (e) {
    return { ok: false, msg: sbMsg(e) };
  }
}
async function sbRegister(email, pw, meta) {
  try {
    const j = await sbAuth('signup', { email, password: pw, data: meta });
    if (!j.access_token) {
      console.warn('Carwash: o Supabase pediu confirmação de e-mail. Desligue "Confirm email" em Authentication > Providers > Email.');
      return { ok: false, msg: 'Enviamos um e-mail para confirmar o cadastro. Abra a mensagem, confirme e depois entre.' };
    }
    return await sbStart(sbMakeSes(j, true));
  } catch (e) {
    if (e.code === 'user_already_exists') return { ok: false, code: 'exists', msg: 'Este e-mail já está cadastrado. Tente entrar.' };
    return { ok: false, msg: sbMsg(e) };
  }
}
async function sbStart(ses) {
  let last = '';
  try {
    last = localStorage.getItem(SB_UID) || '';
  } catch (e) {}
  sbStoreSes(ses);
  if (last !== ses.uid) sbReset(); // outra pessoa neste aparelho: começa limpo
  try {
    localStorage.setItem(SB_UID, ses.uid);
  } catch (e) {}
  try {
    const me = await sbRest('GET', 'profiles?select=role&id=eq.' + ses.uid);
    ses.role = (me[0] && me[0].role) || 'cliente';
    sbStoreSes(ses);
    await sbPull(true);
    if (SB.err) throw SB.err;
  } catch (e) {
    sbStoreSes(null);
    return { ok: false, msg: sbMsg(e).replace(/^E-mail ou senha incorretos\.$/, 'Não foi possível carregar seus dados. Tente de novo.') };
  }
  return { ok: true, ses };
}
/* sai: envia o que faltava, esquece o login e limpa os dados que estavam em cache */
async function sbEnd() {
  try {
    await sbPushNow();
  } catch (e) {}
  const t = SB.ses && SB.ses.access;
  if (t)
    fetch(SUPABASE_URL + '/auth/v1/logout', { method: 'POST', headers: { apikey: SUPABASE_KEY, Authorization: 'Bearer ' + t } }).catch(() => {});
  sbStoreSes(null);
  sbReset();
  try {
    localStorage.removeItem(SB_UID);
  } catch (e) {}
  sbLoadSes(); // se havia outro login guardado (ex.: cliente), volta para ele
  if (SB.ses) sbPull(true).then(c => c && typeof render === 'function' && render());
}

/* ============ servidor → app ============ */
const sbOwned = (spec, row, uid) => spec.owner(row) === uid;
/* Traz os dados do servidor. O servidor vence, menos nas linhas que mudaram aqui e ainda não foram enviadas.
   Devolve true se algo mudou (para a tela se redesenhar). */
async function sbPull(force) {
  if (!SB.on || !SB.ses || SB.pulling || (SB.busy && !force)) return false;
  SB.pulling = true;
  SB.err = null;
  try {
    const staff = sbIsStaff(),
      uid = SB.ses.uid,
      before = JSON.stringify([D, SB.taken]);
    const [prof, veh, bk, lg, hd, rq, tk] = await Promise.all([
      sbRest('GET', 'profiles?select=*'),
      sbRest('GET', 'vehicles?select=*'),
      sbRest('GET', 'bookings?select=*&order=created_at'),
      sbRest('GET', 'booking_log?select=*&order=at'),
      sbRest('GET', 'holds?select=*'),
      sbRest('GET', 'requests?select=*&order=created_at'),
      staff ? [] : sbRest('POST', 'rpc/taken_slots', {}, true)
    ]);
    const rows = { profiles: prof.filter(r => r.role === 'cliente'), vehicles: veh, bookings: bk, holds: hd, requests: rq };
    const prev = SB.snap,
      snap = {},
      next = {};
    SB_TABLES.forEach(t => (snap[t] = {}));
    for (const t of Object.keys(rows)) {
      const spec = SBMAP[t],
        local = new Map(D[spec.col].map(x => [x.id, x])),
        out = [];
      for (const r of rows[t]) {
        const m = spec.from(r),
          l = local.get(m.id),
          was = prev[t][m.id],
          dirty = l && was !== undefined && JSON.stringify(spec.to(l)) !== was;
        local.delete(m.id);
        if (dirty) {
          snap[t][m.id] = was; // mudança local ainda não enviada: continua pendente
          out.push(l);
        } else {
          snap[t][m.id] = JSON.stringify(spec.to(m));
          out.push(l ? Object.assign(l, m) : m);
        }
      }
      // o que só existe aqui: fica se for do próprio usuário e nunca foi enviado
      local.forEach((l, id) => {
        if (!staff && sbOwned(spec, l, uid) && prev[t][id] === undefined) out.push(l);
      });
      next[spec.col] = out;
    }
    // histórico de cada agendamento (tabela booking_log)
    const byB = {};
    lg.forEach(r => (byB[r.booking_id] = byB[r.booking_id] || []).push(sbLogFrom(r)));
    next.bookings.forEach(b => {
      const srv = byB[b.id] || [],
        ids = new Set(srv.map(e => sbLogId(b, e))),
        pending = (b.log || []).filter(e => !ids.has(sbLogId(b, e)) && prev.booking_log[sbLogId(b, e)] === undefined);
      srv.forEach(e => (snap.booking_log[sbLogId(b, e)] = JSON.stringify(sbLogTo(b, e))));
      b.log = srv.concat(pending).sort((x, y) => x.at - y.at);
    });
    SB.snap = snap;
    D = Object.assign(emptyDB(), D, next);
    SB.taken = (tk || []).map(r => ({ unit: r.unit_id, date: r.date, time: sbHm(r.time) }));
    sbSaveLocal();
    sbSaveSnap();
    return JSON.stringify([D, SB.taken]) !== before;
  } catch (e) {
    SB.err = e;
    return false;
  } finally {
    SB.pulling = false;
  }
}

/* ============ app → servidor ============ */
function sbLocalRows(t) {
  const spec = SBMAP[t] || {},
    uid = SB.ses.uid,
    staff = sbIsStaff();
  if (t === 'booking_log')
    return D.bookings
      .filter(b => staff || b.userId === uid)
      .flatMap(b => (b.log || []).map(e => ({ id: sbLogId(b, e), row: sbLogTo(b, e), mine: b.userId === uid })));
  return D[spec.col].filter(x => staff || sbOwned(spec, x, uid)).map(x => ({ id: x.id, row: spec.to(x) }));
}
async function sbPushNow() {
  if (!SB.on || !SB.ses) return;
  if (SB.busy) {
    SB.again = true;
    return;
  }
  SB.busy = true;
  const staff = sbIsStaff();
  try {
    for (const t of SB_TABLES) {
      const rows = sbLocalRows(t),
        snap = SB.snap[t];
      for (const { id, row } of rows) {
        const js = JSON.stringify(row);
        if (snap[id] === js) continue;
        try {
          if (snap[id] !== undefined) {
            const rest = Object.assign({}, row);
            delete rest.id;
            if (t !== 'booking_log') await sbRest('PATCH', t + '?id=eq.' + encodeURIComponent(id), rest);
          } else if (!staff || t === 'booking_log') {
            if (t !== 'profiles') await sbRest('POST', t, row);
          }
          snap[id] = js;
        } catch (e) {
          if (t === 'bookings' && e.status === 409) {
            sbDropBooking(id); // outra pessoa pegou o horário primeiro
            continue;
          }
          throw e;
        }
      }
      if (SB_DELETABLE.includes(t) && !staff)
        for (const id of Object.keys(snap))
          if (!rows.some(r => r.id === id)) {
            await sbRest('DELETE', t + '?id=eq.' + encodeURIComponent(id));
            delete snap[id];
          }
    }
    sbSaveSnap();
    SB.warned = false;
  } catch (e) {
    if (!SB.warned && typeof toast === 'function') {
      SB.warned = true;
      toast(
        e.status
          ? 'O servidor não aceitou uma alteração. Atualize a página e tente de novo.'
          : 'Sem conexão com o servidor. Seus dados serão enviados quando voltar.'
      );
    }
  } finally {
    SB.busy = false;
    if (SB.again) {
      SB.again = false;
      sbSchedule();
    }
  }
}
function sbDropBooking(id) {
  D.bookings = D.bookings.filter(b => b.id !== id);
  sbSaveLocal();
  if (S.last && S.last.id === id) S.last = null;
  if (typeof toast === 'function') toast('Esse horário acabou de ser ocupado por outra pessoa. Escolha outro.');
  if (typeof go === 'function' && ['confirm', 'pix', 'card'].includes(S.screen)) {
    S.draft.time = null;
    go('time');
  }
}
let sbTimer = null;
function sbSchedule() {
  if (!SB.on || !SB.ses) return;
  clearTimeout(sbTimer);
  sbTimer = setTimeout(sbPushNow, 300);
}
/* a cada 10 s: envia o pendente e traz as novidades (as telas de admin, "Meus agendamentos" e horários se atualizam sozinhas) */
function sbInit() {
  sbLoadSes();
  if (!SB.on) return;
  const tick = async () => {
    if (!SB.ses || (typeof document !== 'undefined' && document.hidden)) return;
    await sbPushNow();
    if (await sbPull() && S.screen === 'time' && !S.modal) render();
  };
  if (SB.ses) tick().then(() => typeof render === 'function' && render());
  setInterval(tick, 10000);
}
