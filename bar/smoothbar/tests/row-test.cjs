const fs=require("fs"),a=require("assert"),D=__dirname+"/../",load=(f,n)=>new Function(fs.readFileSync(D+f,"utf8").replace(/^\.pragma.*/,"")+";return {"+n+"}")();
const {row,cornered,land,balance}=load("row.js","row,cornered,land,balance"), W=[["memory",150],["status",200],["pill",120],["apps",400]];
const r=row(W,1746,8,8,"",0); a.equal(r.memory.x,426); a.equal(r.pill.x,426+158+208);
const p=row(W,1746,8,8,"pill",120); for(const k in r) a.equal(p[k].x,r[k].x);            // at its own width nothing moves
const g=row(W,1746,8,8,"pill",640); a.equal(g.pill.x+320,r.pill.x+60); a.equal(g.apps.x,g.pill.x+648); a(!g.apps.out); a.equal(g.pill.rest,r.pill.x);
const q=row(W,1746,8,8,"status",384); a.equal(q.status.x+384,r.status.x+200); a.equal(q.pill.x,r.pill.x);   // away from the pill
a(row(W,1746,8,8,"pill",1500).apps.out); a.equal(row(W,300,8,8,"pill",600).pill.x,8);
a.deepEqual(balance(W,"pill"),["memory","status","pill","apps"]); a.deepEqual(balance(W,"apps"),["memory","apps","status","pill"]); a.deepEqual(balance(W,"gone"),W.map(i=>i[0]));
a.deepEqual(land({width:3000,height:200},{x:10,y:1000},{x:0,y:0,width:1000,height:942}),{x:0,y:742,width:1000,height:200});
const {seats,main,limit,limitName}=load("feeds.js","seats,main,limit,limitName"), P=(id,maker)=>({id,maker});
a.deepEqual(seats([P("a","x"),P("b","x"),P("c","y"),P("d","z"),P("e","w")],{b:"bar",c:"hidden"}),["bar","bar","hidden","bar","panel"]);
const L=[{label:"Opus",used:99,length:604800},{label:"",used:20,length:18000},{label:"",used:60,length:604800}];
a.equal(main(L,"most").used,60); a.equal(main(L,"session").used,20); a.equal(main(L,"week").used,60); a.equal(main(L.slice(0,1),"most").used,99);
a.equal(limit({used:50,length:100,resets:5},10).used,0); a.equal(limit({used:50,length:100,resets:0},10).used,50); a.equal(limit({used:50,length:100,resets:60},50).gone,.9); a.equal(limitName({length:18000}),"Session"); a.equal(limitName({length:0}),"Limit");
const C=W.concat([["desktop",40]]), k=(t,w,l=C)=>cornered(l,t,8,8,w?"pill":"",w||0), {desktop,...others}=k(1746);
a.equal(desktop.x,1698); a.deepEqual(others,r); a(!k(1746,300).desktop.out); a(k(1746,1500).desktop.out);      // in the corner, unless a panel needs the place
a.equal(k(960).desktop.x,k(960).apps.x+408); const f=k(1746,0,[C[4]].concat(W)); a.equal(f.desktop.x+48,f.memory.x); a.equal(k(1746,0,W).memory.x,426);
console.log("row ok");
