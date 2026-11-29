'use strict';
const fs=require('fs'),path=require('path'),c=require('crypto');
const sha=b=>c.createHash('sha256').update(b).digest('hex');
function layout(b){
 if(b.readUInt32LE(0)!==0xfeedfacf||b.readUInt32LE(4)!==0x100000c)throw Error('Expected arm64 Mach-O');
 const count=b.readUInt32LE(16),end=32+b.readUInt32LE(20);let cursor=32,regions=[],dylibs=[],ignore=[[24,4]],loaderRegions=[],limit;
 function namePadding(offset){const end=b.subarray(offset,offset+16).indexOf(0);if(end>=0&&end<15)ignore.push([offset+end+1,15-end]);}
 if(count>512||end>b.length)throw Error('Invalid header');
 for(let i=0;i<count;i++){
  if(cursor+8>end)throw Error('Invalid command');const cmd=b.readUInt32LE(cursor),size=b.readUInt32LE(cursor+4);if(size<8||cursor+size>end)throw Error('Invalid command');
  if(cmd===0x1b){if(size!==24)throw Error('Invalid UUID');ignore.push([cursor+8,16]);}
  if(cmd===0x19){
   const segment=b.subarray(cursor+8,cursor+24).toString().replace(/\0.*$/s,'');const n=b.readUInt32LE(cursor+64);if(size<72+n*80)throw Error('Invalid sections');
   namePadding(cursor+8);
   if(segment==='__LINKEDIT')ignore.push([cursor+32,8],[cursor+48,8]);
   for(let j=0;j<n;j++){
    const q=cursor+72+j*80,name=b.subarray(q,q+16).toString().replace(/\0.*$/s,'');const length=Number(b.readBigUInt64LE(q+40)),offset=b.readUInt32LE(q+48),address=Number(b.readBigUInt64LE(q+32));
    namePadding(q);namePadding(q+16);
    const type=b.readUInt32LE(q+64)&0xff;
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
 if(!limit||limit>b.length||!regions.some(r=>r.name==='__TEXT/__text'))throw Error('Missing protected regions');
 const commands=Buffer.from(b.subarray(32,end));for(const [offset,length]of ignore)if(offset>=32){if(offset+length>end)throw Error('Mask outside commands');commands.fill(0,offset-32,offset-32+length);}
 return {regions,dylibs,ignore:ignore.sort((a,b)=>a[0]-b[0]),limit,commandSize:end-32,commandSHA256:sha(commands),commandBytes:commands.toString('base64'),loaderRegions};
}
function normalized(b,descriptor){const h=c.createHash('sha256');let offset=0;for(const [start,length]of descriptor.ignore){if(start<offset||start+length>descriptor.limit||length>32)throw Error('Invalid normalized ranges');h.update(b.subarray(offset,start));h.update(Buffer.alloc(length));offset=start+length;}h.update(b.subarray(offset,descriptor.limit));return h.digest('hex');}
function make(app,keyFile,build){const b=fs.readFileSync(path.join(app,'MizzeFFVN')),l=layout(b),key=c.createPrivateKey(fs.readFileSync(keyFile)),der=c.createPublicKey(key).export({type:'pkcs1',format:'der'}),kid=sha(der);if(key.asymmetricKeyDetails.modulusLength!==3072)throw Error('RSA3072 required');const text=l.regions.find(r=>r.name==='__TEXT/__text');const data={v:4,aud:'mizze.integrity.v4',policy:'signed-sections-and-loader-v4',bundle:'com.mizze.ffvn.kernel',build,normalizationRanges:l.ignore,commandSize:l.commandSize,commandSHA256:l.commandSHA256,commandBytes:l.commandBytes,loaderRegions:l.loaderRegions,textSHA256:text.sha256,regions:l.regions,dylibs:l.dylibs};const raw=Buffer.from(JSON.stringify(data));return {alg:'RS256',kid,payload:raw.toString('base64'),signature:c.sign('RSA-SHA256',raw,key).toString('base64')};}
function verify(b,envelope,publicKey,build){
 if(envelope.alg!=='RS256'||envelope.kid!==sha(publicKey.export({type:'pkcs1',format:'der'})))throw Error('Wrong signer');
 const raw=Buffer.from(envelope.payload,'base64');if(!c.verify('RSA-SHA256',raw,publicKey,Buffer.from(envelope.signature,'base64')))throw Error('Signature rejected');const d=JSON.parse(raw);
 if(d.v!==4||d.aud!=='mizze.integrity.v4'||d.policy!=='signed-sections-and-loader-v4'||d.bundle!=='com.mizze.ffvn.kernel'||d.build!==build)throw Error('Wrong build');
 const actual=layout(b);if(b.readUInt32LE(12)!==2)throw Error('Not executable');
 if(actual.commandSize!==d.commandSize||actual.commandSHA256!==d.commandSHA256||JSON.stringify(actual.ignore)!==JSON.stringify(d.normalizationRanges))throw Error('Loader commands modified');
 if(d.commandBytes&&(sha(Buffer.from(d.commandBytes,'base64'))!==d.commandSHA256||actual.commandBytes!==d.commandBytes))throw Error('Signed diagnostic commands inconsistent');
 if(JSON.stringify(actual.dylibs)!==JSON.stringify(d.dylibs))throw Error('Dependency list modified');
 if(JSON.stringify(actual.loaderRegions)!==JSON.stringify(d.loaderRegions))throw Error('Runtime loader data modified');
 if(actual.regions.length!==d.regions.length)throw Error('Region list modified');
 for(const r of d.regions){const a=actual.regions.find(a=>a.name===r.name);if(!a||a.size!==r.size||a.offset!==r.offset||a.address!==r.address||a.sha256!==r.sha256)throw Error('Region modified');}
 if(d.textSHA256!==d.regions.find(r=>r.name==='__TEXT/__text')?.sha256)throw Error('Text digest mismatch');return d;
}
if(require.main===module){const [app,keyFile,build]=process.argv.slice(2);if(!app||!keyFile||!build)throw Error('app, offline signing key and build required');const e=make(app,keyFile,build);fs.writeFileSync(path.join(app,'MizzeIntegrity.json'),JSON.stringify(e),{flag:'wx'});verify(fs.readFileSync(path.join(app,'MizzeFFVN')),e,c.createPublicKey(fs.readFileSync(keyFile)),build);console.log('Integrity manifest signed and verified.');}
module.exports={layout,normalized,make,verify};
