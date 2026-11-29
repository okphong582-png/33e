'use strict';
const crypto=require('node:crypto');
const PROJECT='vghgfhf-7000b',DB='https://vghgfhf-7000b-default-rtdb.firebaseio.com';
const SIGNER_SHA='09db083bcfb444c6da4e1b7ff9d8f2f670d2a5e17c54736cf21243bb160f5b9e';
class Fault extends Error{constructor(status,message){super(message);this.status=status;}}
const need=(ok,status,message)=>{if(!ok)throw new Fault(status,message);};
const sha=value=>crypto.createHash('sha256').update(value).digest('hex');
const cookieName='__Host-mizze_admin';
function settings(env){
 try{
  const account=JSON.parse(Buffer.from(env.FIREBASE_SERVICE_ACCOUNT_B64||'','base64').toString());
  need(account.project_id===PROJECT&&typeof account.client_email==='string'&&typeof account.private_key==='string',503,'Cấu hình chưa đầy đủ.');
  const signer=crypto.createPrivateKey(Buffer.from(env.TIPA_SIGNING_KEY_B64||'','base64'));
  need(sha(crypto.createPublicKey(signer).export({format:'der',type:'spki'}))===SIGNER_SHA,503,'Khóa ký không khớp ứng dụng.');
  need(/^[a-f0-9]{64}$/.test(env.ADMIN_ACCESS_HASH||'')&&/^[a-f0-9]{64,128}$/.test(env.ADMIN_SESSION_SECRET||''),503,'Chưa cấu hình quyền quản trị.');
  return {account,signer,accessHash:env.ADMIN_ACCESS_HASH,secret:env.ADMIN_SESSION_SECRET,publicIssue:env.PUBLIC_ISSUANCE!=='false'};
 }catch(e){if(e instanceof Fault)throw e;throw new Fault(503,'Dịch vụ chưa được cấu hình trên Netlify.');}
}
function createDatabase(account,fetcher){
 let cache=null,pending=null;
 async function token(){
  if(cache&&cache.until>Date.now()+60000)return cache.value;if(pending)return pending;
  pending=(async()=>{
   const now=Math.floor(Date.now()/1000),head=Buffer.from(JSON.stringify({alg:'RS256',typ:'JWT'})).toString('base64url');
   const body=Buffer.from(JSON.stringify({iss:account.client_email,scope:'https://www.googleapis.com/auth/firebase.database https://www.googleapis.com/auth/userinfo.email',aud:'https://oauth2.googleapis.com/token',iat:now,exp:now+3600})).toString('base64url');
   const input=head+'.'+body,sig=crypto.sign('sha256',Buffer.from(input),account.private_key).toString('base64url');
   const r=await fetcher('https://oauth2.googleapis.com/token',{method:'POST',headers:{'Content-Type':'application/x-www-form-urlencoded'},body:new URLSearchParams({grant_type:'urn:ietf:params:oauth:grant-type:jwt-bearer',assertion:input+'.'+sig}),signal:AbortSignal.timeout(9000)});
   need(r.ok,503,'Không kết nối được quyền quản trị.');const p=await r.json();need(typeof p.access_token==='string',503,'Phiên backend không hợp lệ.');cache={value:p.access_token,until:Date.now()+Math.min(3600,Number(p.expires_in)||3600)*1000};return cache.value;
  })();try{return await pending;}finally{pending=null;}
 }
 async function call(path,method='GET',value,create=false){
  need(/^[A-Za-z0-9_\/-]*$/.test(path),400,'Đường dẫn không hợp lệ.');
  const headers={Authorization:'Bearer '+await token(),'Content-Type':'application/json'};if(create)headers['if-match']='null_etag';
  const r=await fetcher(DB+'/'+path+'.json',{method,headers,body:value===undefined?undefined:JSON.stringify(value),signal:AbortSignal.timeout(12000)});
  if(r.status===412)return {conflict:true};need(r.ok,503,'Không cập nhật được cơ sở dữ liệu.');return r.json();
 }
 return {get:path=>call(path),putNew:(path,value)=>call(path,'PUT',value,true),patch:value=>call('','PATCH',value)};
}
function createHandler({env=process.env,fetcher=fetch,database=null,now=Date.now,verifyIdentity=null}={}){
 let configured=null,db=null;
 function config(){if(!configured){configured=settings(env);db=database||createDatabase(configured.account,fetcher);}return configured;}
 function signature(value){return crypto.createHmac('sha256',config().secret).update(value).digest('base64url');}
 function admin(headers){
  try{const cookie=headers.cookie||'',part=cookie.split(';').map(x=>x.trim()).find(x=>x.startsWith(cookieName+'='));if(!part)return false;
   const value=part.slice(cookieName.length+1),[payload,mac,...extra]=value.split('.');if(extra.length||!payload||!mac||payload.length>1024)return false;
   const expected=signature(payload);if(mac.length!==expected.length||!crypto.timingSafeEqual(Buffer.from(mac),Buffer.from(expected)))return false;
   const p=JSON.parse(Buffer.from(payload,'base64url'));return p.v===1&&p.exp>now()&&p.exp-now()<=8*3600000;
  }catch(_){return false;}
 }
 const response=(status,value,headers={})=>({statusCode:status,headers:{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer',...headers},body:JSON.stringify(value)});
 function readBody(event){need(!event.isBase64Encoded&&typeof event.body==='string'&&event.body.length<=8192,400,'Dữ liệu gửi không hợp lệ.');try{return JSON.parse(event.body);}catch(_){throw new Fault(400,'JSON không hợp lệ.');}}
 function batchAnswer(record,count,days){
  if(record.count!==count||record.days!==days)throw new Fault(409,'Mã lô đã dùng với số lượng hoặc thời hạn khác.');
  if(record.status!=='ready')return response(202,{ok:false,pending:true,message:'Lô đang xử lý hoặc chưa được xác nhận. Kiểm tra lại lô này.'});
  need(Array.isArray(record.keys)&&record.keys.length===count,503,'Lô thiếu dữ liệu.');return response(200,{ok:true,keys:record.keys,count,expiresAt:record.expiresAt});
 }
 return async function handler(event){
  try{
   const headers=Object.fromEntries(Object.entries(event.headers||{}).map(([k,v])=>[k.toLowerCase(),v]));
   const method=event.httpMethod,path=(event.path||'').split('/key-api')[1]||'/info';
   const cfg=config();
   if(method==='POST'&&path!=='/activate'){
    let origin;try{origin=new URL(headers.origin).host;}catch(_){}
    const host=headers.host;need(host&&origin===host,403,'Yêu cầu phải gửi từ chính trang quản trị.');
    need((headers['content-type']||'').startsWith('application/json'),415,'Cần gửi JSON.');
   }

   if(method==='POST'&&path==='/activate'){
    need((headers['content-type']||'').startsWith('application/json'),415,'Cần gửi JSON.');
    const p=readBody(event);need(/^[a-f0-9]{64}$/.test(p.keyHash||'')&&/^[a-f0-9]{64}$/.test(p.nonce||'')&&typeof p.idToken==='string'&&p.idToken.length>=64&&p.idToken.length<=7000,400,'Dữ liệu kích hoạt không hợp lệ.');
    let identity;
    if(verifyIdentity)identity=await verifyIdentity(p.idToken);
    else{
     let claims;try{claims=JSON.parse(Buffer.from(p.idToken.split('.')[1]||'','base64url'));}catch(_){}
     need(claims?.aud===PROJECT&&claims?.iss==='https://securetoken.google.com/'+PROJECT&&typeof claims?.sub==='string'&&claims.exp*1000>now(),401,'Phiên thiết bị không hợp lệ.');
     const response=await fetcher('https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=AIzaSyAPZWU0csFUXn4CHw0I-zlq0LItn1b7Omk',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({idToken:p.idToken}),signal:AbortSignal.timeout(9000)});
     need(response.ok,401,'Phiên thiết bị không hợp lệ.');const account=await response.json();const user=account.users?.[0];
     need(user&&user.localId===claims.sub&&!user.disabled&&(!user.validSince||Number(claims.auth_time)>=Number(user.validSince)),401,'Phiên thiết bị đã bị thu hồi.');identity=user.localId;
    }
    need(typeof identity==='string'&&/^[A-Za-z0-9_-]{8,128}$/.test(identity),401,'Phiên thiết bị không hợp lệ.');
    need(!await db.get('tipaDirectV6/revocations/'+identity),403,'Phiên thiết bị đã kết thúc.');
    const hash=p.keyHash,row=await db.get('licensesV4/'+hash);
    need(row?.protocol===4&&row.enabled===true&&typeof row.tipaSignature==='string',403,'Key sai hoặc đã thu hồi.');
    if(row.lock)need(Number.isFinite(row.lock.until)&&row.lock.until>0&&row.lock.until<=now(),403,'Key đang khóa.');
    const binding=await db.get('tipaDirectV6/bindings/'+hash);need(!binding||binding.uid===identity,403,'Key đã gắn thiết bị khác.');
    const answer=expiresAt=>response(200,{ok:true,keyHash:hash,nonce:p.nonce,expiresAt});
    if(Number.isFinite(row.expiresAt)&&row.expiresAt>0){need(row.expiresAt>now(),403,'Key đã hết hạn.');return answer(row.expiresAt);}
    need(row.expiresAt===0&&Number.isInteger(row.durationSeconds)&&row.durationSeconds>=86400&&row.durationSeconds<=3650*86400,403,'Thời lượng key không hợp lệ.');
    const raw=Buffer.from(row.tipaPayload||'','base64');let signed;try{signed=JSON.parse(raw);}catch(_){}
    need(signed?.v===1&&signed.aud==='mizze-ffvn-tipa'&&signed.keyHash===hash&&signed.expiresAt===0&&signed.durationSeconds===row.durationSeconds&&crypto.verify('sha256',raw,crypto.createPublicKey(cfg.signer),Buffer.from(row.tipaSignature,'base64')),403,'Chữ ký key không hợp lệ.');
    const activationPath='tipaDirectV6/firstActivations/'+hash;
    let activation=await db.get(activationPath);
    if(!activation){
     const started=now(),claim={v:1,keyHash:hash,uid:identity,activatedAt:started,expiresAt:started+row.durationSeconds*1000,durationSeconds:row.durationSeconds};
     const result=await db.putNew(activationPath,claim);activation=result?.conflict?await db.get(activationPath):claim;
    }
    need(activation?.v===1&&activation.keyHash===hash&&activation.uid===identity&&activation.durationSeconds===row.durationSeconds&&Number.isFinite(activation.activatedAt)&&activation.activatedAt>0&&activation.expiresAt===activation.activatedAt+row.durationSeconds*1000&&activation.expiresAt>now(),403,'Key đã được dùng hoặc đã hết hạn.');
    const expiresAt=activation.expiresAt,payload=Buffer.from(JSON.stringify({v:1,aud:'mizze-ffvn-tipa',keyHash:hash,expiresAt,activatedAt:activation.activatedAt,durationSeconds:row.durationSeconds}));
    // One atomic multipath update installs the signed expiry AND owner binding.
    // Never overwrite enabled: a concurrent admin revocation must stay revoked.
    await db.patch({
     ['licensesV4/'+hash+'/expiresAt']:expiresAt,
     ['licensesV4/'+hash+'/activatedAt']:activation.activatedAt,
     ['licensesV4/'+hash+'/tipaPayload']:payload.toString('base64'),
     ['licensesV4/'+hash+'/tipaSignature']:crypto.sign('sha256',payload,cfg.signer).toString('base64'),
     ['tipaDirectV6/bindings/'+hash]:{uid:identity,version:6,claimedAt:activation.activatedAt},
     ['tipaDirectV6/adminKeyCatalog/'+hash+'/expiresAt']:expiresAt,
     ['tipaDirectV6/adminKeyCatalog/'+hash+'/activatedAt']:activation.activatedAt
    });return answer(expiresAt);
   }

   if(method==='GET'&&path==='/info')return response(200,{ok:true,publicIssue:cfg.publicIssue,admin:admin(headers),maxBatch:100});
   if(method==='POST'&&path==='/login'){
    const p=readBody(event);need(typeof p.accessKey==='string'&&p.accessKey.length<=128,401,'Mã quản trị không hợp lệ.');
    const hash=sha(p.accessKey);need(crypto.timingSafeEqual(Buffer.from(hash),Buffer.from(cfg.accessHash)),401,'Mã quản trị không hợp lệ.');
    const payload=Buffer.from(JSON.stringify({v:1,exp:now()+8*3600000,nonce:crypto.randomBytes(16).toString('hex')})).toString('base64url');
    return response(200,{ok:true},{'Set-Cookie':cookieName+'='+payload+'.'+signature(payload)+'; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=28800'});
   }
   if(method==='POST'&&path==='/logout')return response(200,{ok:true},{'Set-Cookie':cookieName+'=; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=0'});
   if(method==='POST'&&(path==='/create'||path==='/recover')){
    need(cfg.publicIssue||admin(headers),401,'Cần đăng nhập quản trị.');const p=readBody(event);
    need(typeof p.requestId==='string'&&/^[a-f0-9]{32}$/.test(p.requestId),400,'Mã lô không hợp lệ.');
    need(Number.isInteger(p.count)&&p.count>=1&&p.count<=100,400,'Mỗi lần chỉ tạo từ 1 đến 100 key.');
    need(Number.isInteger(p.days)&&p.days>=1&&p.days<=3650,400,'Thời hạn phải từ 1 đến 3650 ngày.');
    const batchPath='tipaDirectV6/adminBatches/'+p.requestId,old=await db.get(batchPath);if(old)return batchAnswer(old,p.count,p.days);
    if(path==='/recover')return response(404,{ok:false,message:'Chưa tìm thấy lô này. Bạn có thể thử lại với cùng mã lô.'});
    const active=await db.get('androidPayloadV1/active');let seed=null;
    if(active){need(/^[a-f0-9]{64}$/.test(active.artifactId||''),503,'Cấu hình dữ liệu ứng dụng không hợp lệ.');seed=await db.get('androidPayloadV1/artifacts/'+active.artifactId+'/grantSeed');need(seed&&seed.v===1&&seed.artifactId===active.artifactId&&typeof seed.key==='string'&&Buffer.from(seed.key,'base64').length===32,503,'Chưa có dữ liệu cấp quyền ứng dụng.');}
    const createdAt=now(),expiresAt=0,durationSeconds=p.days*86400;
    const claim=await db.putNew(batchPath,{status:'pending',count:p.count,days:p.days,createdAt});
    if(claim?.conflict){const existing=await db.get(batchPath);need(existing,503,'Chưa đọc lại được lô đang tạo.');return batchAnswer(existing,p.count,p.days);}
    const update={},keys=[],unique=new Set();
    for(let i=0;i<p.count;i++){
     let key;do{key='MZ-TIPA-'+crypto.randomBytes(12).toString('hex').toUpperCase();}while(unique.has(key));unique.add(key);
     const hash=sha(key),payload=Buffer.from(JSON.stringify({v:1,aud:'mizze-ffvn-tipa',keyHash:hash,expiresAt,durationSeconds}));
     const signature=crypto.sign('sha256',payload,cfg.signer).toString('base64');
     update['licensesV4/'+hash]={protocol:4,enabled:true,expiresAt,durationSeconds,tipaPayload:payload.toString('base64'),tipaSignature:signature};
     update['tipaDirectV6/adminKeyCatalog/'+hash]={key,createdAt,expiresAt,durationSeconds};keys.push(key);
     if(seed)update['androidPayloadV1/grants/'+hash+'/'+active.artifactId]=seed;
    }
    const done={status:'ready',count:p.count,days:p.days,createdAt,expiresAt,keys};update[batchPath]=done;
    try{await db.patch(update);}catch(e){
     const recovered=await db.get(batchPath).catch(()=>null);if(recovered?.status==='ready')return batchAnswer(recovered,p.count,p.days);
     throw new Fault(503,'Chưa xác nhận được lô. Dùng Kiểm tra lại lô; không tạo lặp ngay.');
    }
    return batchAnswer(done,p.count,p.days);
   }
   need(admin(headers),401,'Cần mã quản trị để xem toàn bộ key hoặc thay đổi trạng thái.');
   if(method==='GET'&&path==='/keys'){
    const [rows,catalog,bindings]=await Promise.all([db.get('licensesV4'),db.get('tipaDirectV6/adminKeyCatalog'),db.get('tipaDirectV6/bindings')]);
    const items=[];for(const [hash,r]of Object.entries(rows||{})){
     if(!/^[a-f0-9]{64}$/.test(hash)||!r||typeof r!=='object')continue;
     const entry=catalog?.[hash],key=typeof entry?.key==='string'&&sha(entry.key.trim())===hash?entry.key.trim():'';
     items.push({hash,key,enabled:r.enabled===true,expiresAt:r.expiresAt,durationSeconds:r.durationSeconds||0,activatedAt:r.activatedAt||0,createdAt:entry?.createdAt||0,bound:Boolean(bindings?.[hash]||r.binding)});
    }
    items.sort((a,b)=>b.createdAt-a.createdAt||a.hash.localeCompare(b.hash));return response(200,{ok:true,items});
   }
   if(method==='POST'&&path==='/update'){
    const p=readBody(event);need(typeof p.hash==='string'&&/^[a-f0-9]{64}$/.test(p.hash),400,'Mã key không hợp lệ.');
    need(['revoke','enable','unbind'].includes(p.action),400,'Thao tác không hợp lệ.');
    const row=await db.get('licensesV4/'+p.hash);need(row&&row.tipaSignature,404,'Không tìm thấy key TIPA.');
    const patch={};if(p.action==='unbind'){patch['licensesV4/'+p.hash+'/binding']=null;patch['tipaDirectV6/bindings/'+p.hash]=null;patch['tipaDirectV6/sessions/'+p.hash]=null;}
    else patch['licensesV4/'+p.hash+'/enabled']=p.action==='enable';await db.patch(patch);return response(200,{ok:true});
   }
   throw new Fault(404,'Không có thao tác này.');
  }catch(e){return response(e instanceof Fault?e.status:503,{ok:false,message:e instanceof Fault?e.message:'Dịch vụ tạm thời chưa hoàn tất. Thử kiểm tra lại lô.'});}
 };
}
exports.handler=createHandler();exports.createHandler=createHandler;exports.createDatabase=createDatabase;
