// Shared client for Neon Data API + Neon Auth (Better Auth). Same pattern as
// the ACR Estruch ERP, adapted for the PaperTrail project (separate Neon
// project/DB, separate session key so it never collides with the ERP's).
const NEON_DATA_API_URL = 'https://ep-still-scene-bg0k5xsr.apirest.c-9.eu-central-1.aws.neon.tech/neondb/rest/v1';
const NEON_AUTH_URL = 'https://ep-still-scene-bg0k5xsr.neonauth.c-9.eu-central-1.aws.neon.tech/neondb/auth';

function decodeJwtExp(token){
  const b64 = token.split('.')[1].replace(/-/g,'+').replace(/_/g,'/');
  const payload = JSON.parse(atob(b64));
  return payload.exp;
}

function getSession(){
  try{
    const s = localStorage.getItem('pt_session');
    if(!s) return null;
    return JSON.parse(s);
  }catch(e){ return null; }
}

function saveSession(token, user){
  const prev = getSession();
  const sess = {
    access_token: token,
    expires_at: decodeJwtExp(token),
    user: user || (prev ? prev.user : null)
  };
  localStorage.setItem('pt_session', JSON.stringify(sess));
  return sess;
}

async function refreshSession(){
  try{
    const r = await fetch(`${NEON_AUTH_URL}/token`, { credentials:'include' });
    if(!r.ok){ localStorage.removeItem('pt_session'); return null; }
    const data = await r.json();
    return saveSession(data.token);
  }catch(e){ return null; }
}

async function ensureSession(){
  let s = getSession();
  if(s && Date.now()/1000 < s.expires_at - 30) return s;
  s = await refreshSession();
  return s;
}

async function authSignIn(email, password){
  const r = await fetch(`${NEON_AUTH_URL}/sign-in/email`, {
    method:'POST',
    headers:{'Content-Type':'application/json'},
    credentials:'include',
    body: JSON.stringify({ email, password })
  });
  const data = await r.json();
  if(!r.ok) throw new Error(data.message==='Invalid email or password' ? 'Invalid email or password.' : (data.message||'Sign-in error'));

  const tokenR = await fetch(`${NEON_AUTH_URL}/token`, { credentials:'include' });
  if(!tokenR.ok) throw new Error('Could not get session token.');
  const tokenData = await tokenR.json();
  return saveSession(tokenData.token, data.user);
}

async function authChangePassword(currentPassword, newPassword){
  const r = await fetch(`${NEON_AUTH_URL}/change-password`, {
    method:'POST',
    headers:{'Content-Type':'application/json'},
    credentials:'include',
    body: JSON.stringify({ currentPassword, newPassword, revokeOtherSessions:false })
  });
  let data = {}; try{ data = await r.json(); }catch(e){}
  if(!r.ok){
    const m = data.message || '';
    if(/invalid password|incorrect/i.test(m)) throw new Error('The current password is wrong.');
    if(/too short/i.test(m)) throw new Error('The new password is too short (at least 8 characters).');
    if(r.status===401) throw new Error('Session expired: sign out, sign in again and retry.');
    throw new Error(m || 'Could not change the password.');
  }
  return data;
}

async function doLogout(){
  try{ await fetch(`${NEON_AUTH_URL}/sign-out`, { method:'POST', credentials:'include' }); }catch(e){}
  localStorage.removeItem('pt_session');
  location.href = 'login.html';
}

function requireAuth(){
  const s = getSession();
  if(!s){ location.replace('login.html'); return false; }
  const el = document.getElementById('user-email');
  if(el) el.textContent = s.user ? s.user.email : '';
  return true;
}

function getHDR(){
  const s = getSession();
  const tok = s && s.access_token ? s.access_token : '';
  return { 'Content-Type':'application/json', 'Authorization':'Bearer '+tok, 'Prefer':'return=representation' };
}

async function sbGet(t,q=''){
  const s = await ensureSession();
  if(!s){ location.replace('login.html'); throw new Error('Session expired'); }
  const r = await fetch(`${NEON_DATA_API_URL}/${t}?${q}`, { headers:getHDR() });
  if(!r.ok) throw new Error(await r.text());
  return r.json();
}
async function sbPost(t,d){
  const s = await ensureSession();
  if(!s){ location.replace('login.html'); throw new Error('Session expired'); }
  const r = await fetch(`${NEON_DATA_API_URL}/${t}`, { method:'POST', headers:getHDR(), body:JSON.stringify(d) });
  if(!r.ok) throw new Error(await r.text());
  return r.json();
}
async function sbPatch(t,id,d){
  const s = await ensureSession();
  if(!s){ location.replace('login.html'); throw new Error('Session expired'); }
  const r = await fetch(`${NEON_DATA_API_URL}/${t}?id=eq.${id}`, { method:'PATCH', headers:getHDR(), body:JSON.stringify(d) });
  if(!r.ok) throw new Error(await r.text());
  return r.json();
}
async function sbRpc(fn,args){
  const s = await ensureSession();
  if(!s){ location.replace('login.html'); throw new Error('Session expired'); }
  const r = await fetch(`${NEON_DATA_API_URL}/rpc/${fn}`, { method:'POST', headers:getHDR(), body:JSON.stringify(args||{}) });
  if(!r.ok){
    const txt = await r.text();
    let msg = txt; try{ msg = JSON.parse(txt).message || txt; }catch(e){}
    throw new Error(msg);
  }
  const txt = await r.text();
  return txt ? JSON.parse(txt) : null;
}
async function sbDel(t,id){
  const s = await ensureSession();
  if(!s){ location.replace('login.html'); throw new Error('Session expired'); }
  const r = await fetch(`${NEON_DATA_API_URL}/${t}?id=eq.${id}`, { method:'DELETE', headers:getHDR() });
  if(!r.ok) throw new Error(await r.text());
}
