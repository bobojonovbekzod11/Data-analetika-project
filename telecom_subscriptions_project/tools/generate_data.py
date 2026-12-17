import random, math, csv, os, json
from datetime import date, timedelta
random.seed(42)
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
for d in ['sql','data','charts','docs']:
    os.makedirs(f'{ROOT}/{d}',exist_ok=True)
AS_OF=date(2025,12,31)

def wc(items,weights): return random.choices(items,weights)[0]
def mstart(d): return date(d.year,d.month,1)
def addm(d,n):
    y=d.year+(d.month-1+n)//12; m=(d.month-1+n)%12+1
    return date(y,m,1)
def poisson(lam):
    L=math.exp(-lam);k=0;p=1.0
    while True:
        p*=random.random()
        if p<=L: return k
        k+=1

regions=[(1,"Toshkent shahri",18),(2,"Toshkent viloyati",8),(3,"Samarqand",11),(4,"Buxoro",6),(5,"Andijon",9),
(6,"Farg'ona",10),(7,"Namangan",8),(8,"Qashqadaryo",7),(9,"Surxondaryo",5),(10,"Xorazm",5),
(11,"Navoiy",3),(12,"Jizzax",3),(13,"Sirdaryo",2),(14,"Qoraqalpog'iston",5)]
remote={9:0.06,14:0.06,11:0.04,12:0.03,8:0.02}

# plan_id,name,type,fee,data_gb,minutes,sms
plans=[(1,"Mobil Start","Mobile",29000,5,200,50),
(2,"Mobil Standart","Mobile",49000,15,500,100),
(3,"Mobil Premium","Mobile",89000,40,1500,300),
(4,"Mobil Cheksiz","Mobile",129000,100,3000,500),
(5,"Uy Interneti 50","Internet",119000,None,0,0),
(6,"Uy Interneti 100","Internet",149000,None,0,0),
(7,"Uy Interneti 200","Internet",199000,None,0,0),
(8,"TV Paket","TV",59000,None,0,0),
(9,"Oila Bundle","Bundle",249000,30,1000,200),
(10,"Biznes Mobil","Mobile",99000,60,2000,300)]
P={p[0]:p for p in plans}
net_base={5:250,6:450,7:800}
base_h={1:.030,2:.022,3:.015,4:.012,5:.025,6:.018,7:.012,8:.035,9:.010,10:.010}
W_ind=[18,24,12,5,9,8,3,6,7,0]
W_bus=[0,5,10,10,0,15,20,5,5,30]
plan_ids=[p[0] for p in plans]

first_m=["Aziz","Jasur","Sardor","Bobur","Dilshod","Otabek","Javohir","Sherzod","Shahzod","Akmal","Rustam","Timur","Eldor","Humoyun","Farrux","Ulug'bek","Nodir","Sanjar","Abdulla","Behzod","Doniyor","Jamshid","Kamol","Mirzo","Nurbek"]
first_f=["Malika","Dilnoza","Madina","Zilola","Nargiza","Gulnora","Shahnoza","Sevara","Nilufar","Feruza","Durdona","Kamola","Lola","Mohira","Nigora","Ozoda","Sitora","Zarina","Munisa","Hilola","Sabina","Yulduz","Barno","Iroda"]
sur=["Karimov","Rahimov","Yusupov","Abdullayev","Tursunov","Ismoilov","Umarov","Nazarov","Saidov","Aliyev","Xolmatov","Qodirov","Mirzayev","Sobirov","Rasulov","Normatov","Ergashev","Hasanov","Mamatov","Sharipov"]
comp=["Oltin Vodiy","Mega Savdo","Sharq Logistika","Nur Servis","Zamin Qurilish","Turon Market","Bahor Tekstil","Sifat Print","Yangi Asr","Ipak Yo'li","Baraka Food","Silk Road Tour","Dilnoza Atelye","Registon Cafe","Quyosh Energo"]
channels=["Offis","Onlayn","Do'st tavsiyasi","Reklama"]
ch_w=[30,30,18,22]
ch_mult={"Offis":1.0,"Onlayn":1.0,"Do'st tavsiyasi":0.75,"Reklama":1.3}

N=1200
customers=[];cinfo={}
for cid in range(1,N+1):
    seg="Business" if random.random()<0.12 else "Individual"
    span=(date(2025,11,15)-date(2023,1,1)).days
    signup=date(2023,1,1)+timedelta(days=int(span*random.random()**0.8))
    reg=wc([r[0] for r in regions],[r[2] for r in regions])
    if seg=="Individual":
        g=random.choice(["Erkak","Ayol"])
        name=(random.choice(first_m)+" "+random.choice(sur)) if g=="Erkak" else (random.choice(first_f)+" "+random.choice(sur)+"a")
        age=min(72,max(16,random.gauss(33,11)))
        birth=signup-timedelta(days=int(age*365.25))
        d=random.betavariate(2,5)
    else:
        g=None;birth=None
        name=random.choice(comp)+" MChJ-"+str(random.randint(1,99))
        d=random.betavariate(2,6)
    d=min(0.95,d+remote.get(reg,0))
    ch=wc(channels,ch_w)
    customers.append((cid,name,g,birth,reg,seg,signup,ch))
    cinfo[cid]=dict(d=d,seg=seg,signup=signup,ch=ch,
        method=wc(["Payme","Click","Naqd pul","Karta","Bank o'tkazma"],
                  [35,30,15,12,8] if seg=="Individual" else [10,10,10,25,45]))

reasons=["Narx qimmat","Tarmoq sifati","Raqobatchi taklifi","Xizmat ko'rsatish sifati","Ko'chib ketish","Boshqa"]
subs=[];usage=[];pays=[];sid=1;uid=1;payid=1
fail_p={"Payme":.04,"Click":.05,"Naqd pul":.02,"Karta":.08,"Bank o'tkazma":.03}
late_p={"Payme":.07,"Click":.07,"Naqd pul":.05,"Karta":.08,"Bank o'tkazma":.12}
methods=list(fail_p)
cust_end={}
for c in customers:
    cid=c[0];ci=cinfo[cid]
    if ci['seg']=="Individual": n=wc([1,2,3],[65,28,7]);W=W_ind
    else: n=wc([1,2,3],[40,40,20]);W=W_bus
    chosen=[]
    while len(chosen)<n:
        p=wc(plan_ids,W)
        if p not in chosen: chosen.append(p)
    for i,p in enumerate(chosen):
        if i==0: start=ci['signup']
        else: start=ci['signup']+timedelta(days=random.randint(0,(AS_OF-ci['signup']).days))
        end=None;reason=None
        m=addm(start,1)
        while m<=date(2025,12,1):
            h=base_h[p]*0.7*math.exp(2.0*(ci['d']-0.29))*ch_mult[ci['ch']]
            if random.random()<h:
                day=m+timedelta(days=random.randint(0,27))
                day=min(AS_OF,max(day,start+timedelta(days=30)))
                end=day
                w=[28,10+40*ci['d'],20,10,12,8]
                reason=wc(reasons,w);break
            m=addm(m,1)
        status="Cancelled" if end else "Active"
        subs.append((sid,cid,p,start,end,status,reason))
        # monthly usage + payments (2025 only)
        pl=P[p];u=random.lognormvariate(-0.55,0.45);u2=random.lognormvariate(-0.6,0.4)
        sm=max(mstart(start),date(2025,1,1))
        em=mstart(end) if end else date(2025,12,1)
        em=min(em,date(2025,12,1))
        m=sm
        while m<=em:
            noise=random.lognormvariate(0,0.15)
            if pl[2]=="TV": data=mins=sms=None
            elif pl[2]=="Internet":
                data=round(net_base[p]*u*noise*1.2,2);mins=0;sms=0
            else:
                data=round(pl[4]*u*noise,2);mins=int(pl[5]*u2*noise);sms=int(pl[6]*random.lognormvariate(-0.5,0.6))
            if data is not None:
                usage.append((uid,sid,m,data,mins,sms));uid+=1
            over=0
            if pl[4] is not None and data is not None and data>pl[4]:
                over=math.ceil(data-pl[4])
            amount=pl[3]+over*3000
            meth=ci['method'] if random.random()<0.85 else random.choice(methods)
            r=random.random()
            if r<fail_p[meth]: st="Failed";pd=m+timedelta(days=random.randint(1,10))
            elif r<fail_p[meth]+late_p[meth]: st="Late";pd=m+timedelta(days=random.randint(12,28))
            else: st="Paid";pd=m+timedelta(days=random.randint(1,10))
            pd=min(pd,AS_OF)
            pays.append((payid,sid,m,pd,amount,meth,st));payid+=1
            m=addm(m,1)
        sid+=1
# tickets
sub_by_c={}
for s in subs: sub_by_c.setdefault(s[1],[]).append(s)
tickets=[];tid=1
cat=["Tarmoq sifati","To'lov muammosi","Tarif savoli","Texnik nosozlik","Boshqa"]
for c in customers:
    cid=c[0];ci=cinfo[cid];ss=sub_by_c[cid]
    last=max((s[4] or AS_OF) for s in ss)
    first=ci['signup']
    yrs=max(0.1,min((last-first).days/365,2))
    k=poisson((0.3+2.2*ci['d'])*yrs)
    for _ in range(k):
        dd=first+timedelta(days=random.randint(0,max(0,(last-first).days)))
        cw=[10+40*ci['d'],18,18,18,10]
        category=wc(cat,cw)
        hrs=round(min(120,random.lognormvariate(2.6,0.7)),1)
        sat=int(round(min(5,max(1,4.3-3*ci['d']-0.015*hrs+random.gauss(0,0.7)))))
        tickets.append((tid,cid,dd,category,hrs,sat));tid+=1

# ---------- write CSV + SQL ----------
def q(s): return "N'"+str(s).replace("'","''")+"'"
def v(x):
    if x is None: return 'NULL'
    if isinstance(x,date): return f"'{x.isoformat()}'"
    if isinstance(x,str): return q(x)
    return str(x)
HDR="USE TelecomSubscriptionsDB;\nGO\nSET NOCOUNT ON;\nGO\n\n"
def out(table,cols,rows,sqlname):
    with open(f'{ROOT}/data/{table}.csv','w',newline='',encoding='utf-8-sig') as f:
        w=csv.writer(f);w.writerow(cols)
        for r in rows: w.writerow(['' if x is None else (x.isoformat() if isinstance(x,date) else x) for x in r])
    with open(f'{ROOT}/sql/{sqlname}','w',encoding='utf-8-sig') as f:
        f.write(f"-- {table}: {len(rows)} qator\n"+HDR)
        for i in range(0,len(rows),1000):
            ch=rows[i:i+1000]
            f.write(f"INSERT INTO dbo.{table} ({', '.join(cols)}) VALUES\n")
            f.write(",\n".join("("+", ".join(v(x) for x in r)+")" for r in ch)+";\nGO\n\n")
        f.write(f"PRINT '{table}: {len(rows)} qator kiritildi';\nGO\n")
out('regions',['region_id','region_name'],[(r[0],r[1]) for r in regions],'02_insert_regions.sql')
out('plans',['plan_id','plan_name','plan_type','monthly_fee','data_gb','minutes','sms'],plans,'03_insert_plans.sql')
out('customers',['customer_id','full_name','gender','birth_date','region_id','segment','signup_date','acquisition_channel'],customers,'04_insert_customers.sql')
out('subscriptions',['subscription_id','customer_id','plan_id','start_date','end_date','status','cancel_reason'],subs,'05_insert_subscriptions.sql')
out('usage_monthly',['usage_id','subscription_id','usage_month','data_used_gb','minutes_used','sms_used'],usage,'06_insert_usage_monthly.sql')
out('payments',['payment_id','subscription_id','billing_month','payment_date','amount','payment_method','payment_status'],pays,'07_insert_payments.sql')
out('support_tickets',['ticket_id','customer_id','created_date','category','resolution_hours','satisfaction_score'],tickets,'08_insert_support_tickets.sql')
print({k:len(x) for k,x in dict(customers=customers,subs=subs,usage=usage,pays=pays,tickets=tickets).items()})
