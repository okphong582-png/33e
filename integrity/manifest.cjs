'use strict';
const fs=require('fs'),path=require('path'),c=require('crypto');
const sha=b=>c.createHash('sha256').update(b).digest('hex');
const MIZZE_RUNTIME_MAGIC=0x5A91C4E72D8B30F6n;
const EXPECTED_BUNDLE_FILES=['Info.plist','MizzeFFVN','MizzeIntegrity.json','OFL-Tektur.txt','Tektur.ttf','icon.png'];

function layout(b){
 if(b.readUInt32LE(0)!==0xfeedfacf||b.readUInt32LE(4)!==0x100000c)throw Error('Expected arm64 Mach-O');
 const count=b.readUInt32LE(16),end=32+b.readUInt32LE(20);let cursor=32,regions=[],dylibs=[],ignore=[[24,4]],loaderRegions=[],limit;
 let textFileOff=0,textFileSize=0,sawTextSeg=false;const textSecs=[];
 function namePadding(offset){const end=b.subarray(offset,offset+16).indexOf(0);if(end>=0&&end<15)ignore.push([offset+end+1,15-end]);}
 if(count>512||end>b.length)throw Error('Invalid header');
 for(let i=0;i<count;i++){
  if(cursor+8>end)throw Error('Invalid command');const cmd=b.readUInt32LE(cursor),size=b.readUInt32LE(cursor+4);if(size<8||cursor+size>end)throw Error('Invalid command');
  if(cmd===0x1b){if(size!==24)throw Error('Invalid UUID');ignore.push([cursor+8,16]);}
  if(cmd===0x19){
   const segment=b.subarray(cursor+8,cursor+24).toString().replace(/\0.*$/s,'');const n=b.readUInt32LE(cursor+64);if(size<72+n*80)throw Error('Invalid sections');
   namePadding(cursor+8);
   if(segment==='__TEXT'){sawTextSeg=true;textFileOff=Number(b.readBigUInt64LE(cursor+40));textFileSize=Number(b.readBigUInt64LE(cursor+48));}
   if(segment==='__LINKEDIT')ignore.push([cursor+32,8],[cursor+48,8]);
   for(let j=0;j<n;j++){
    const q=cursor+72+j*80,name=b.subarray(q,q+16).toString().replace(/\0.*$/s,'');const length=Number(b.readBigUInt64LE(q+40)),offset=b.readUInt32LE(q+48),address=Number(b.readBigUInt64LE(q+32));
    namePadding(q);namePadding(q+16);
    const type=b.readUInt32LE(q+64)&0xff;
    if(segment==='__TEXT'&&length>0&&offset>0)textSecs.push({offset,size:length});
    if(length&&![1,12,18].includes(type)&&segment!=='__LINKEDIT'){
     if(!offset||offset+length>b.length)throw Error('Section out of bounds');regions.push({name:segment+'/'+name,size:length,offset,address,sha256:sha(b.subarray(offset,offset+length)),startupOnly:segment!=='__TEXT'});
    }
   }
  }
  if([0xc,0x80000018,0x8000001f,0x80000023].includes(cmd)){const offset=b.readUInt32LE(cursor+8);dylibs.push(b.subarray(cursor+offset,cursor+size).toString().replace(/\0.*$/s,''));}
  if(cmd===0x1d){limit=b.readUInt32LE(cursor+8);ignore.push([cursor+8,8]);}
  if([0x80000034,0x80000033,0x29].includes(cmd)){
   if(size!==16)throw Error('Invalid loader data command');const offset=b.readUInt32LE(cursor+8),length=b.readUInt32LE(cursor+12);
   if(length){if(offset>b.length||length>b.length-offset)throw Error('Loader region out of bounds');loaderRegions.push({name:'loader-'+cmd.toString(16),offset,size:length,sha256:sha(b.subarray(offset,offset+length))});}
  }
  if(cmd===0x80000022||cmd===0x22){if(size!==48)throw Error('Invalid dyld info');for(let j=0;j<5;j++){const offset=b.readUInt32LE(cursor+8+j*8),length=b.readUInt32LE(cursor+12+j*8);if(length){if(offset>b.length||length>b.length-offset)throw Error('Dyld info out of bounds');loaderRegions.push({name:'dyld-'+j,offset,size:length,sha256:sha(b.subarray(offset,offset+length))});}}}
  cursor+=size;
 }
 if(!sawTextSeg||textFileOff!==0||textFileSize<=end||textFileSize>b.length)throw Error('Invalid __TEXT segment');
 textSecs.sort((a,b)=>a.offset-b.offset);
 const textGaps=[],gh=c.createHash('sha256');
 let prev=end;
 for(const sec of textSecs){
  if(sec.offset>prev){
   const slice=b.subarray(prev,sec.offset);
   textGaps.push({offset:prev,size:sec.offset-prev,rva:prev-textFileOff,sha256:sha(slice)});
   gh.update(slice);
  }
  if(sec.offset+sec.size>prev)prev=sec.offset+sec.size;
 }
 if(textFileSize>prev){
  const slice=b.subarray(prev,textFileSize);
  textGaps.push({offset:prev,size:textFileSize-prev,rva:prev-textFileOff,sha256:sha(slice)});
  gh.update(slice);
 }
 const gapsSHA256=gh.digest('hex');
 if(!limit||limit>b.length||!regions.some(r=>r.name==='__TEXT/__text')||!regions.some(r=>r.name==='__TEXT/__cstring')||!regions.some(r=>r.name==='__DATA_CONST/__cfstring'))throw Error('Missing protected regions');
 const commands=Buffer.from(b.subarray(32,end));for(const [offset,length]of ignore)if(offset>=32){if(offset+length>end)throw Error('Mask outside commands');commands.fill(0,offset-32,offset-32+length);}
 return {regions,dylibs,ignore:ignore.sort((a,b)=>a[0]-b[0]),limit,commandSize:end-32,commandSHA256:sha(commands),commandBytes:commands.toString('base64'),loaderRegions,textGaps,gapsSHA256};
}

function normalized(b,descriptor){const h=c.createHash('sha256');let offset=0;for(const [start,length]of descriptor.ignore){if(start<offset||start+length>descriptor.limit||length>32)throw Error('Invalid normalized ranges');h.update(b.subarray(offset,start));h.update(Buffer.alloc(length));offset=start+length;}h.update(b.subarray(offset,descriptor.limit));return h.digest('hex');}

function computeSealMask(rawPayload,textSHA,gapsSHA,cstringSHA,cfstringSHA,infoSHA,iconSHA,fontSHA){
 const rawDigest=c.createHash('sha256').update(rawPayload).digest();
 const input=Buffer.concat([
  Buffer.from('mizze.seal.v5|','utf8'),
  rawDigest,
  Buffer.from(textSHA,'hex'),
  Buffer.from(gapsSHA,'hex'),
  Buffer.from(cstringSHA,'hex'),
  Buffer.from(cfstringSHA,'hex'),
  Buffer.from(infoSHA,'hex'),
  Buffer.from(iconSHA,'hex'),
  Buffer.from(fontSHA,'hex')
 ]);
 if(input.length!==270)throw Error('Invalid seal input size');
 return c.createHash('sha256').update(input).digest().readBigUInt64LE(0);
}

function extractPlistTag(xml,key){
 const re=new RegExp(`<key>\\s*${key}\\s*<\\/key>\\s*<string>([^<]*)<\\/string>`);
 const m=xml.match(re);return m?m[1]:'';
}
function hasPlistKey(xml,key){
 return new RegExp(`<key>\\s*${key}\\s*<\\/key>`).test(xml);
}
function canonicalInfoSHA256(infoBytes){
 const xml=infoBytes.toString('utf8');
 const disp=extractPlistTag(xml,'CFBundleDisplayName');
 const name=extractPlistTag(xml,'CFBundleName');
 const bid=extractPlistTag(xml,'CFBundleIdentifier');
 const exec=extractPlistTag(xml,'CFBundleExecutable');
 const ver=extractPlistTag(xml,'CFBundleVersion');
 const prin=extractPlistTag(xml,'NSPrincipalClass');
 const hasATS=(hasPlistKey(xml,'NSAppTransportSecurity')||xml.includes('NSAllowsArbitraryLoads'))?1:0;
 const hasEnv=hasPlistKey(xml,'LSEnvironment')?1:0;
 if(disp!=='Mizze MK29'||name!=='Mizze MK29'||bid!=='com.mizze.ffvn.kernel'||exec!=='MizzeFFVN'||prin!=='HUDMainApplication'||hasATS||hasEnv)
  throw Error('Untrusted Info.plist branding or ATS');
 const canon=`mizze.info.v5|${disp}|${name}|${bid}|${exec}|${ver}|${prin}|${hasATS}|${hasEnv}`;
 return sha(Buffer.from(canon,'utf8'));
}

function make(app,keyFile,build){
 const b=fs.readFileSync(path.join(app,'MizzeFFVN')),l=layout(b);
 const infoBytes=fs.readFileSync(path.join(app,'Info.plist'));
 const iconBytes=fs.readFileSync(path.join(app,'icon.png'));
 const fontBytes=fs.readFileSync(path.join(app,'Tektur.ttf'));
 const infoSHA256=canonicalInfoSHA256(infoBytes),iconSHA256=sha(iconBytes),fontSHA256=sha(fontBytes);
 const key=c.createPrivateKey(fs.readFileSync(keyFile)),der=c.createPublicKey(key).export({type:'pkcs1',format:'der'}),kid=sha(der);
 if(key.asymmetricKeyDetails.modulusLength!==3072)throw Error('RSA3072 required');
 const text=l.regions.find(r=>r.name==='__TEXT/__text');
 const cstr=l.regions.find(r=>r.name==='__TEXT/__cstring');
 const cfstr=l.regions.find(r=>r.name==='__DATA_CONST/__cfstring');
 const data={
  v:5,aud:'mizze.integrity.v5',policy:'signed-sections-assets-and-loader-v5',
  bundle:'com.mizze.ffvn.kernel',build,
  normalizationRanges:l.ignore,commandSize:l.commandSize,commandSHA256:l.commandSHA256,commandBytes:l.commandBytes,
  loaderRegions:l.loaderRegions,textSHA256:text.sha256,
  textGaps:l.textGaps,gapsSHA256:l.gapsSHA256,
  infoSHA256,iconSHA256,fontSHA256,bundleFiles:EXPECTED_BUNDLE_FILES,
  regions:l.regions,dylibs:l.dylibs
 };
 const raw=Buffer.from(JSON.stringify(data));
 const mask64=computeSealMask(raw,text.sha256,l.gapsSHA256,cstr.sha256,cfstr.sha256,infoSHA256,iconSHA256,fontSHA256);
 const seal=(MIZZE_RUNTIME_MAGIC^mask64).toString(16).padStart(16,'0');
 return {alg:'RS256',kid,payload:raw.toString('base64'),signature:c.sign('RSA-SHA256',raw,key).toString('base64'),seal};
}

function verify(b,envelope,publicKey,build,appDir=null){
 if(envelope.alg!=='RS256'||envelope.kid!==sha(publicKey.export({type:'pkcs1',format:'der'})))throw Error('Wrong signer');
 if(typeof envelope.seal!=='string'||!/^[0-9a-f]{16}$/.test(envelope.seal))throw Error('Missing or malformed runtime seal');
 const raw=Buffer.from(envelope.payload,'base64');if(!c.verify('RSA-SHA256',raw,publicKey,Buffer.from(envelope.signature,'base64')))throw Error('Signature rejected');
 const d=JSON.parse(raw);
 if(d.v!==5||d.aud!=='mizze.integrity.v5'||d.policy!=='signed-sections-assets-and-loader-v5'||d.bundle!=='com.mizze.ffvn.kernel'||d.build!==build)throw Error('Wrong build');
 const actual=layout(b);if(b.readUInt32LE(12)!==2)throw Error('Not executable');
 if(actual.commandSize!==d.commandSize||actual.commandSHA256!==d.commandSHA256||JSON.stringify(actual.ignore)!==JSON.stringify(d.normalizationRanges))throw Error('Loader commands modified');
 if(d.commandBytes&&(sha(Buffer.from(d.commandBytes,'base64'))!==d.commandSHA256||actual.commandBytes!==d.commandBytes))throw Error('Signed diagnostic commands inconsistent');
 if(JSON.stringify(actual.dylibs)!==JSON.stringify(d.dylibs))throw Error('Dependency list modified');
 if(JSON.stringify(actual.loaderRegions)!==JSON.stringify(d.loaderRegions))throw Error('Runtime loader data modified');
 if(JSON.stringify(actual.textGaps)!==JSON.stringify(d.textGaps)||actual.gapsSHA256!==d.gapsSHA256)throw Error('__TEXT inter-section gaps modified');
 if(actual.regions.length!==d.regions.length)throw Error('Region list modified');
 for(const r of d.regions){const a=actual.regions.find(a=>a.name===r.name);if(!a||a.size!==r.size||a.offset!==r.offset||a.address!==r.address||a.sha256!==r.sha256)throw Error('Region modified');}
 const text=d.regions.find(r=>r.name==='__TEXT/__text'),cstr=d.regions.find(r=>r.name==='__TEXT/__cstring'),cfstr=d.regions.find(r=>r.name==='__DATA_CONST/__cfstring');
 if(d.textSHA256!==text?.sha256)throw Error('Text digest mismatch');
 if(appDir){
  const files=fs.readdirSync(appDir);
  const allowedExtra=new Set(['_CodeSignature','_TrollStore','_TrollStoreLite','SC_Info','PkgInfo','embedded.mobileprovision']);
  for(const entry of files){
   if(entry.startsWith('.'))continue;
   const lower=entry.toLowerCase();
   if(lower.endsWith('.dylib')||lower.endsWith('.deb')||lower.endsWith('.so')||lower.endsWith('.framework')||['frameworks','plugins','dylibs','tweaks'].includes(lower))
    throw Error('Injected bundle payload rejected: '+entry);
   if(!EXPECTED_BUNDLE_FILES.includes(entry)&&!allowedExtra.has(entry))
    throw Error('Unexpected bundle file: '+entry);
  }
  for(const req of EXPECTED_BUNDLE_FILES)if(!files.includes(req))throw Error('Missing required bundle file: '+req);
  if(canonicalInfoSHA256(fs.readFileSync(path.join(appDir,'Info.plist')))!==d.infoSHA256)throw Error('Info.plist modified');
  if(sha(fs.readFileSync(path.join(appDir,'icon.png')))!==d.iconSHA256)throw Error('icon.png modified');
  if(sha(fs.readFileSync(path.join(appDir,'Tektur.ttf')))!==d.fontSHA256)throw Error('Tektur.ttf modified');
 }
 const mask64=computeSealMask(raw,text.sha256,d.gapsSHA256,cstr.sha256,cfstr.sha256,d.infoSHA256,d.iconSHA256,d.fontSHA256);
 if((BigInt('0x'+envelope.seal)^mask64)!==MIZZE_RUNTIME_MAGIC)throw Error('Runtime seal mismatch');
 return d;
}

if(require.main===module){
 const [app,keyFile,build]=process.argv.slice(2);
 if(!app||!keyFile||!build)throw Error('app, offline signing key and build required');
 const e=make(app,keyFile,build);
 fs.writeFileSync(path.join(app,'MizzeIntegrity.json'),JSON.stringify(e),{flag:'wx'});
 verify(fs.readFileSync(path.join(app,'MizzeFFVN')),e,c.createPublicKey(fs.readFileSync(keyFile)),build,app);
 console.log('Integrity manifest v5 signed, assets & __TEXT gaps pinned, and runtime seal verified.');
}
module.exports={layout,normalized,make,verify,MIZZE_RUNTIME_MAGIC};
