import core from '../../server/key-core.cjs';

// Modern Netlify Request/Response API: avoids Lambda compatibility's 4KB env cap.
const handler=core.createHandler();
export default async function(request){
 const url=new URL(request.url),headers=Object.fromEntries(request.headers.entries());headers.host=url.host;
 const contentLength=Number(headers['content-length']||0);
 if(contentLength>8192)return Response.json({ok:false,message:'Dữ liệu gửi quá lớn.'},{status:413,headers:{'Cache-Control':'no-store'}});
 let body=null;
 if(request.method!=='GET'&&request.method!=='HEAD'){
  const reader=request.body?.getReader(),chunks=[];let size=0;
  if(reader)try{for(;;){const {done,value}=await reader.read();if(done)break;size+=value.byteLength;if(size>8192){await reader.cancel();return Response.json({ok:false,message:'Dữ liệu gửi quá lớn.'},{status:413,headers:{'Cache-Control':'no-store'}});}chunks.push(value);}}finally{reader.releaseLock();}
  body=Buffer.concat(chunks).toString('utf8');
 }
 const result=await handler({httpMethod:request.method,path:url.pathname,headers,body,isBase64Encoded:false});
 return new Response(result.body,{status:result.statusCode,headers:result.headers});
}
