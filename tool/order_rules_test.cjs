// Prueba local: no usa credenciales ni escribe en Firebase remoto.
const {spawn}=require('node:child_process');
const fs=require('node:fs');
const net=require('node:net');
const path=require('node:path');
(async()=>{
 const socket=net.createServer();await new Promise(r=>socket.listen(0,'127.0.0.1',r));const port=socket.address().port;await new Promise(r=>socket.close(r));
 const home=process.env.USERPROFILE;const java=process.env.JAVA_FOR_RULES||'C:/Program Files/Android/Android Studio/jbr/bin/java.exe';
 const jar=path.join(home,'.cache/firebase/emulators/cloud-firestore-emulator-v1.19.8.jar');
 const child=spawn(java,['-jar',jar,'--host=127.0.0.1','--port='+port,'--project_id=demo-negocios','--rules='+path.resolve(process.argv[2] || '../taxi-ml-trafico/rules.js')],{windowsHide:true,stdio:'ignore'});
 const root=`http://127.0.0.1:${port}/v1/projects/demo-negocios/databases/(default)/documents`;
 const str=v=>({stringValue:v});let passed=0;
 function token(uid){const now=Math.floor(Date.now()/1000);const enc=o=>Buffer.from(JSON.stringify(o)).toString('base64url');return enc({alg:'none',typ:'JWT'})+'.'+enc({sub:uid,user_id:uid,aud:'demo-negocios',iss:'https://securetoken.google.com/demo-negocios',iat:now,exp:now+3600,phone_number:uid==='owner'?'+525512345678':'+525599999999',firebase:{sign_in_provider:'phone'}})+'.';}
 async function call(suffix,method,body,uid='owner',admin=false){return fetch(root+suffix,{method,headers:{'Content-Type':'application/json',Authorization:'Bearer '+(admin?'owner':token(uid))},body:body?JSON.stringify(body):undefined});}
 async function check(name,result,expected){if(result.status!==expected)throw Error(name+': '+result.status+' '+await result.text());console.log('PASS '+name);passed++;}
 try{
  let ready=false;for(let i=0;i<100;i++){try{await fetch(root);ready=true;break;}catch{await new Promise(r=>setTimeout(r,200));}}if(!ready)throw Error('El emulador no inició');


  const docName=id=>'projects/demo-negocios/databases/(default)/documents/'+id;
  const int=v=>({integerValue:String(v)});
  const fields={businessId:str('b'),customerId:str('customer'),status:str('pending'),statusPayment:str('pending'),paymentMethod:str('cash'),createdAt:{timestampValue:'2026-11-08T12:00:00Z'},subtotalCents:int(10000),deliveryCents:int(5000),totalCents:int(15000),lines:{arrayValue:{values:[]}}};
  await check('seed vínculo',await call('/usuarios/+525512345678','PATCH',{fields:{phone:str('+525512345678'),businessId:str('b')}},'owner',true),200);
  for(const id of ['o','spei','cancel','tamper'])await call('/orders/'+id,'PATCH',{fields:{...fields,...(id==='spei'?{statusPayment:str('pending_spei'),paymentMethod:str('transfer')}:{})}},'owner',true);

  const creation={...fields};delete creation.businessId;
  creation.lines={arrayValue:{values:[{mapValue:{fields:{businessId:str('b'),name:str('Platillo'),quantity:int(1),unitCents:int(10000)}}}]}};
  await check('crea pedido cash con contrato actual',await call('/orders/newcash','PATCH',{fields:creation},'customer'),200);
  await check('crea pedido SPEI pendiente',await call('/orders/newspei','PATCH',{fields:{...creation,paymentMethod:str('transfer'),statusPayment:str('pending_spei')}},'customer'),200);
  await check('no crea un pedido pagado desde cliente',await call('/orders/forgedpaid','PATCH',{fields:{...creation,statusPayment:str('paid')}},'customer'),403);
  await check('no inyecta businessId de servidor',await call('/orders/forgedbusiness','PATCH',{fields:{...creation,businessId:str('b')}},'customer'),403);
  await check('negocio lee pedido propio',await call('/orders/o','GET'),200);
  await check('otro teléfono no lee pedido',await call('/orders/o','GET',null,'other'),403);
  await check('cliente lee su pedido',await call('/orders/o','GET',null,'customer'),200);
  await check('consulta de listado por negocio',await call(':runQuery','POST',{structuredQuery:{from:[{collectionId:'orders'}],where:{fieldFilter:{field:{fieldPath:'businessId'},op:'EQUAL',value:str('b')}},orderBy:[{field:{fieldPath:'createdAt'},direction:'DESCENDING'}],limit:100}}),200);
  await check('consulta exacta de solicitudes pendientes',await call(':runQuery','POST',{structuredQuery:{from:[{collectionId:'orders'}],where:{compositeFilter:{op:'AND',filters:[{fieldFilter:{field:{fieldPath:'businessId'},op:'EQUAL',value:str('b')}},{fieldFilter:{field:{fieldPath:'status'},op:'EQUAL',value:str('pending')}},{fieldFilter:{field:{fieldPath:'statusPayment'},op:'IN',value:{arrayValue:{values:[str('pending'),str('paid')]}}}}]}},orderBy:[{field:{fieldPath:'createdAt'},direction:'ASCENDING'}],limit:50}}),200);
  await check('no modifica total',await call('/orders/o?updateMask.fieldPaths=totalCents','PATCH',{fields:{totalCents:int(1)}}),403);
  await check('cliente no modifica pago',await call('/orders/o?updateMask.fieldPaths=statusPayment','PATCH',{fields:{statusPayment:str('paid')}},'customer'),403);
  await check('cliente no modifica productos',await call('/orders/o?updateMask.fieldPaths=lines','PATCH',{fields:{lines:{arrayValue:{values:[]}}}},'customer'),403);
  await check('no salta a confirmado sin historial',await call('/orders/o?updateMask.fieldPaths=status','PATCH',{fields:{status:str('confirmed')}}),403);
  async function transition(id,from,to,role='business',uid='owner',reason='',extra={}){
   const event='e_'+to;
   const update={status:str(to),updatedByUid:str(uid),updatedByRole:str(role),statusReason:str(reason),lastStatusEventId:str(event),...extra};
   return call(':commit','POST',{writes:[{update:{name:docName('orders/'+id),fields:update},updateMask:{fieldPaths:Object.keys(update)},updateTransforms:[{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'},{fieldPath:'statusUpdatedAt',setToServerValue:'REQUEST_TIME'}]},{update:{name:docName('orders/'+id+'/statusHistory/'+event),fields:{fromStatus:str(from),toStatus:str(to),actorUid:str(uid),actorRole:str(role),reason:str(reason)}},updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'}]}]},uid);
  }
  await check('SPEI impide aceptar',await transition('spei','pending','confirmed'),403);
  await check('no permite rechazo sin motivo',await transition('cancel','pending','rejected'),403);
  await check('aceptación atómica',await transition('o','pending','confirmed'),200);
  await check('carrera de aceptación antigua rechazada',await transition('o','pending','rejected','business','owner','Sin stock'),403);
  await check('no permite salto de preparación',await transition('o','confirmed','ready_for_pickup'),403);
  await check('rechaza estimación fuera de rango',await transition('o','confirmed','preparing','business','owner','',{preparationMinutes:int(181)}),403);
  await check('comienza preparación con estimación',await transition('o','confirmed','preparing','business','owner','',{preparationMinutes:int(25)}),200);
  await check('no cambia la estimación al marcar listo',await transition('o','preparing','ready_for_pickup','business','owner','',{preparationMinutes:int(30)}),403);
  await check('marca listo',await transition('o','preparing','ready_for_pickup'),200);
  const readyOrder = await (await call('/orders/o','GET',null,'customer')).json();
  if(readyOrder.fields?.preparationMinutes?.integerValue !== '25') throw Error('El cliente no pudo leer la estimación guardada');
  await check('no cancela cuando está listo',await transition('o','ready_for_pickup','cancelled_by_business','business','owner','Sin stock'),403);
  await check('cliente cancela en pending con historial',await transition('cancel','pending','cancelled_by_customer','customer','customer','Cambio de planes'),200);
  await check('cliente no agrega tiempo durante su cancelación',await transition('tamper','pending','cancelled_by_customer','customer','customer','Cambio',{preparationMinutes:int(10)}),403);
  await check('historial no se puede editar',await call('/orders/o/statusHistory/e_confirmed?updateMask.fieldPaths=reason','PATCH',{fields:{reason:str('Alterado')}}),403);
  await check('negocio no puede tocar productos en la transición',await transition('tamper','pending','confirmed','business','owner','',{totalCents:int(1)}),403);
  await check('cliente no puede cambiar negocio',await call('/orders/tamper?updateMask.fieldPaths=businessId','PATCH',{fields:{businessId:str('otro')}},'customer'),403);
  await check('historial legible por negocio',await call('/orders/o/statusHistory/e_confirmed','GET'),200);

  process.env.FIRESTORE_EMULATOR_HOST='127.0.0.1:'+port;
  const backendRequire=require('node:module').createRequire(path.resolve('../cloud_functions/package.json'));
  const admin=backendRequire('firebase-admin/app');
  const firestore=backendRequire('firebase-admin/firestore');
  const app=admin.initializeApp({projectId:'demo-negocios'},'delivery-rules-tests');const db=firestore.getFirestore(app);
  const {prepareOrder}=require('../../cloud_functions/delivery_orders');
  await db.collection('business').doc('b').set({name:'Negocio de prueba local'});
  await db.collection('clientes').doc('customer').set({name:'Nombre real de prueba local',phone:'+525511111111'});
  const legacy=db.collection('orders').doc('legacy');
  await legacy.set({customerId:'customer',status:'pending',statusPayment:'pending',paymentMethod:'cash',lines:[{businessId:'b',businessName:'Negocio',name:'Platillo',quantity:1,unitCents:10000}],totalCents:15000,subtotalCents:10000,deliveryCents:5000});
  await prepareOrder(db,legacy);const prepared=(await legacy.get()).data();await prepareOrder(db,legacy);const repeated=(await legacy.get()).data();
  if(prepared.businessId!=='b'||prepared.customerPhone!=='+525511111111'||prepared.totalCents!==15000)throw Error('La preparación no preservó el contrato');
  console.log('PASS preparación server completa negocio y cliente sin alterar total');passed++;
  if((await legacy.collection('statusHistory').get()).size!==1||prepared.acceptanceExpiresAt.toMillis()!==repeated.acceptanceExpiresAt.toMillis())throw Error('La preparación no es idempotente');
  console.log('PASS reintento server conserva historial único y plazo original');passed++;
  const spei=db.collection('orders').doc('legacySpei');await spei.set({customerId:'customer',status:'pending',statusPayment:'pending_spei',paymentMethod:'transfer',lines:[{businessId:'b'}]});await prepareOrder(db,spei);if((await spei.get()).data().acceptanceExpiresAt)throw Error('El plazo SPEI comenzó antes del pago');
  console.log('PASS SPEI no inicia plazo antes de paid');passed++;
  await spei.update({statusPayment:'paid'});await prepareOrder(db,spei);if(!(await spei.get()).data().acceptanceExpiresAt)throw Error('SPEI pagado no inició plazo');
  console.log('PASS SPEI pagado inicia plazo server');passed++;
  await db.terminate();await admin.deleteApp(app);
  console.log(passed+' comprobaciones locales correctas');
 }finally{child.kill();}
})().catch(e=>{console.error(e.message);process.exitCode=1});
