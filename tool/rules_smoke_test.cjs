// Prueba local: no usa credenciales ni escribe en Firebase remoto.
const {spawn}=require('node:child_process');
const fs=require('node:fs');
const net=require('node:net');
const path=require('node:path');
(async()=>{
 const socket=net.createServer();await new Promise(r=>socket.listen(0,'127.0.0.1',r));const port=socket.address().port;await new Promise(r=>socket.close(r));
 const home=process.env.USERPROFILE;const java=process.env.JAVA_FOR_RULES||'C:/Program Files/Android/Android Studio/jbr/bin/java.exe';
 const jar=path.join(home,'.cache/firebase/emulators/cloud-firestore-emulator-v1.19.8.jar');
 const child=spawn(java,['-jar',jar,'--host=127.0.0.1','--port='+port,'--project_id=demo-negocios','--rules='+path.resolve('docs/firebase/firestore.proposed.txt')],{windowsHide:true,stdio:'ignore'});
 const root=`http://127.0.0.1:${port}/v1/projects/demo-negocios/databases/(default)/documents`;
 const str=v=>({stringValue:v});let passed=0;
 function token(uid){const now=Math.floor(Date.now()/1000);const enc=o=>Buffer.from(JSON.stringify(o)).toString('base64url');return enc({alg:'none',typ:'JWT'})+'.'+enc({sub:uid,user_id:uid,aud:'demo-negocios',iss:'https://securetoken.google.com/demo-negocios',iat:now,exp:now+3600,phone_number:uid==='other'?'+525599999999':'+525512345678',firebase:{sign_in_provider:'phone'}})+'.';}
 async function call(suffix,method,body,uid='owner',admin=false){return fetch(root+suffix,{method,headers:{'Content-Type':'application/json',Authorization:'Bearer '+(admin?'owner':token(uid))},body:body?JSON.stringify(body):undefined});}
 async function check(name,result,expected){if(result.status!==expected)throw Error(name+': '+result.status+' '+await result.text());console.log('PASS '+name);passed++;}
 try{
  let ready=false;for(let i=0;i<100;i++){try{await fetch(root);ready=true;break;}catch{await new Promise(r=>setTimeout(r,200));}}if(!ready)throw Error('El emulador no inició');

  await check('seed negocio',await call('/business/b','PATCH',{fields:{name:str('Negocio'),active:{booleanValue:false}}},'owner',true),200);
  await check('seed panel',await call('/users/SUPER_ADMIN','PATCH',{fields:{uid:str('panel')}},'owner',true),200);
  const phone='+525512345678';
  async function createProfile(uid,profilePhone=phone){return call(':commit','POST',{writes:[{update:{name:'projects/demo-negocios/databases/(default)/documents/usuarios/'+profilePhone,fields:{phone:str(profilePhone),name:str('Dueño Negocio'),firstName:str('Dueño'),lastName:str('Negocio'),businessId:str('b')}},updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'},{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}]}]},uid);}
  await check('usuario no puede crear acceso',await createProfile('owner'),403);
  await check('panel crea usuario',await createProfile('panel'),200);
  await check('usuario lee su perfil',await call('/usuarios/'+phone,'GET'),200);
  await check('otra cuenta no lee perfil',await call('/usuarios/'+phone,'GET',null,'other'),403);
  await check('panel lista usuarios por negocio',await call(':runQuery','POST',{structuredQuery:{from:[{collectionId:'usuarios'}],where:{fieldFilter:{field:{fieldPath:'businessId'},op:'EQUAL',value:str('b')}}}},'panel'),200);
  await check('usuario lee su negocio inactivo',await call('/business/b','GET'),200);
  await check('otro teléfono no lee negocio',await call('/business/b','GET',null,'other'),403);
  await check('no cambia negocio propio',await call('/usuarios/'+phone+'?updateMask.fieldPaths=businessId','PATCH',{fields:{businessId:str('otro')}}),403);
  async function write(uid='owner',app='business') {return call(':commit','POST',{writes:[{update:{name:'projects/demo-negocios/databases/(default)/documents/usuarios/'+phone+'/devices/business_12345678-1234-1234-1234-123456789012',fields:{app:str(app),token:str('fcm-test'),platform:str('android')}},updateTransforms:[{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}]}]},uid);}
  await check('token propio',await write(),200);
  await check('renueva token propio',await write(),200);
  await check('no escribe token ajeno',await write('other'),403);
  await check('no pisa token de otra app',await write('owner','taxi'),403);
  await check('borra token propio',await call('/usuarios/'+phone+'/devices/business_12345678-1234-1234-1234-123456789012','DELETE'),200);
  console.log(passed+' comprobaciones locales correctas');
 }finally{child.kill();}
})().catch(e=>{console.error(e.message);process.exitCode=1});
