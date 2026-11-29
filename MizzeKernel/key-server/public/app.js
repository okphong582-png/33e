'use strict';
const $=id=>document.getElementById(id);let busy=false,info=null,latest=[],batch=null,allRows=[],searchId=0;
async function request(path,body){
 const r=await fetch('/.netlify/functions/key-api'+path,{method:body===undefined?'GET':'POST',credentials:'same-origin',cache:'no-store',headers:{'Content-Type':'application/json'},body:body===undefined?undefined:JSON.stringify(body)});
 let p;try{p=await r.json();}catch(_){throw Error('Backend Netlify chưa hoạt động. Cần deploy cả Functions, không chỉ thả thư mục web.');}
 if(r.status===202)return p;if(!r.ok)throw Error(p.message||'Yêu cầu chưa hoàn tất.');return p;
}
function plainKeys(keys){return keys.join('\n');}
function setKeys(keys){latest=keys.slice();$('result').value=plainKeys(latest);$('copy').disabled=$('download').disabled=!latest.length;}
function toggle(value){busy=value;$('create').disabled=value||!info||(!info.publicIssue&&!info.admin);$('recover').disabled=value;}
async function connect(){
 try{info=await request('/info');$('service').textContent=info.publicIssue?'Đã kết nối · tạo key trực tiếp, không cần đăng nhập.':'Đã kết nối · cần đăng nhập quản trị.';
  $('logout').hidden=!info.admin;$('catalog').hidden=!info.admin;$('login').hidden=info.admin;if(info.admin)await loadRows();toggle(false);
 }catch(e){$('service').textContent=e.message;info=null;toggle(false);}
}
function showBatch(p){
 if(p.pending){$('status').textContent=p.message;$('recover').hidden=false;return;}
 if(!Array.isArray(p.keys)||p.keys.length!==batch.count||p.keys.some(k=>typeof k!=='string'||!/^MZ-TIPA-[A-F0-9]{24}$/.test(k)))throw Error('Phản hồi lô không hợp lệ. Dùng Kiểm tra lại lô.');
 setKeys(p.keys);$('status').textContent='Đã tạo '+p.keys.length+' key.';$('batch-info').textContent=p.expiresAt===0?'Chưa sử dụng · '+batch.days+' ngày từ lần kích hoạt đầu':'Hết hạn: '+new Date(p.expiresAt).toLocaleString('vi-VN');$('recover').hidden=true;
}
$('create').onclick=async()=>{
 if(busy)return;const count=Number($('quantity').value),days=Number($('days').value);
 if(!Number.isInteger(count)||count<1||count>100){$('status').textContent='Mỗi lần tạo từ 1 đến 100 key.';return;}
 if(!Number.isInteger(days)||days<1||days>3650){$('status').textContent='Thời hạn phải từ 1 đến 3650 ngày.';return;}
 if(batch&&!$('recover').hidden){$('status').textContent='Kiểm tra lại lô đang chờ trước khi tạo lô mới.';return;}
 batch={count,days,requestId:crypto.randomUUID().replaceAll('-','')};setKeys([]);$('batch-info').textContent='';toggle(true);$('status').textContent='Đang tạo '+count+' key…';
 try{showBatch(await request('/create',batch));if(info?.admin)await loadRows();}catch(e){$('status').textContent=e.message;$('recover').hidden=false;}finally{toggle(false);}
};
$('recover').onclick=async()=>{
 if(busy||!batch)return;toggle(true);try{showBatch(await request('/recover',batch));if(info?.admin)await loadRows();}catch(e){$('status').textContent=e.message;}finally{toggle(false);}
};
$('copy').onclick=async()=>{if(!latest.length)return;try{await navigator.clipboard.writeText(plainKeys(latest));$('status').textContent='Đã sao chép '+latest.length+' key, mỗi dòng một key.';}catch(_){$('result').focus();$('result').select();$('status').textContent='Đã chọn toàn bộ key. Nhấn Ctrl+C để sao chép.';}};
$('select').onclick=()=>{$('result').focus();$('result').select();};
$('download').onclick=()=>{if(!latest.length)return;const url=URL.createObjectURL(new Blob([plainKeys(latest)],{type:'text/plain;charset=utf-8'})),a=document.createElement('a');a.href=url;a.download='Mizze-'+latest.length+'-keys-'+Date.now()+'.txt';a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);};
$('login').onclick=async()=>{const value=$('access').value;$('access').value='';try{await request('/login',{accessKey:value});$('admin-status').textContent='Đã đăng nhập quản trị.';await connect();}catch(e){$('admin-status').textContent=e.message;}};
$('logout').onclick=async()=>{try{await request('/logout',{});allRows=[];$('rows').replaceChildren();await connect();$('admin-status').textContent='Đã đăng xuất.';}catch(e){$('admin-status').textContent=e.message;}};
const fold=s=>String(s).normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/đ/g,'d').toLowerCase();
function state(row){return !row.enabled?'Đã thu hồi':row.expiresAt===0&&row.durationSeconds>0?'Chưa sử dụng':row.expiresAt<=Date.now()?'Hết hạn':'Đang mở';}
async function render(){
 const id=++searchId,query=$('search').value.trim(),digest=query?Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(query))),n=>n.toString(16).padStart(2,'0')).join(''):'';
 if(id!==searchId)return;const selected=allRows.filter(r=>!query||r.hash===digest||fold([r.key,r.hash,state(r),r.bound?'Đã gắn máy':'Chưa gắn'].join(' ')).includes(fold(query)));
 $('rows').replaceChildren();for(const row of selected){
  const tr=document.createElement('tr'),td=document.createElement('td'),code=document.createElement('code'),hash=document.createElement('small');code.textContent=row.key||'Key cũ · chỉ có mã băm';hash.textContent=row.hash;td.append(code,hash);tr.append(td);
  for(const text of [state(row),(row.expiresAt===0&&row.durationSeconds>0?'Chưa tính giờ':new Date(row.expiresAt).toLocaleString('vi-VN')),row.bound?'Đã gắn máy':'Chưa gắn']){const c=document.createElement('td');c.textContent=text;tr.append(c);}
  const actions=document.createElement('td');for(const [title,action]of [[row.enabled?'Thu hồi':'Mở lại',row.enabled?'revoke':'enable'],['Gỡ máy','unbind']]){const b=document.createElement('button');b.textContent=title;b.onclick=async()=>{b.disabled=true;try{await request('/update',{hash:row.hash,action});await loadRows();}catch(e){$('admin-status').textContent=e.message;b.disabled=false;}};actions.append(b);}tr.append(actions);$('rows').append(tr);
 }$('count').textContent='Hiển thị '+selected.length+' / '+allRows.length+' key. Key cũ chỉ có mã băm không thể khôi phục chuỗi gốc.';
}
async function loadRows(){try{const p=await request('/keys');allRows=p.items;await render();}catch(e){allRows=[];$('rows').replaceChildren();$('admin-status').textContent=e.message;}}
$('search').oninput=()=>render().catch(e=>{$('admin-status').textContent=e.message;});$('reload').onclick=loadRows;
connect();
