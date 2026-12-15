#!/usr/bin/env python3
"""Inspect/create/activate Play products pro_weekly/monthly/yearly/lifetime.
Prices US base weekly 7.99 monthly 14.99 yearly 59.99 lifetime 89.99;
regional prices via pricing:convertRegionPrices. Modes: inspect|apply.
Never submits for review (product APIs are separate from edits)."""
import json,sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1] if len(sys.argv)>1 else 'com.roidnet.islamicquiz'
mode=sys.argv[2] if len(sys.argv)>2 else 'inspect'
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
TARGETS={'pro_weekly':2.99,'pro_monthly':5.99,'pro_yearly':24.99,'pro_lifetime':39.99,'pro_yearly_discount':14.99,'pro_lifetime_discount':24.99}
PERIODS={'pro_weekly':'P1W','pro_monthly':'P1M','pro_yearly':'P1Y','pro_yearly_discount':'P1Y'}
AR_TITLES={'pro_weekly':('Pro أسبوعي','افتح كل الأسئلة لمدة أسبوع'),'pro_monthly':('Pro شهري','افتح كل الأسئلة لمدة شهر'),'pro_yearly':('Pro سنوي','افتح كل الأسئلة لمدة سنة'),'pro_lifetime':('Pro مدى الحياة','افتح كل الأسئلة للأبد'),'pro_yearly_discount':('Pro سنوي مخفض','افتح كل الأسئلة لمدة سنة بسعر مخفض'),'pro_lifetime_discount':('Pro مدى الحياة مخفض','افتح كل الأسئلة للأبد بسعر مخفض')}
TITLES={'pro_weekly':('Pro Weekly','Unlock all questions for a week'),'pro_monthly':('Pro Monthly','Unlock all questions for a month'),'pro_yearly':('Pro Yearly','Unlock all questions for a year'),'pro_lifetime':('Pro Lifetime','Unlock all questions forever'),'pro_yearly_discount':('Pro Yearly Discount','Unlock all questions for a year, discounted'),'pro_lifetime_discount':('Pro Lifetime Discount','Unlock all questions forever, discounted')}
def money(v,cur='USD'):
    u=int(v); n=int(round((v-u)*1e9)); q={'currencyCode':cur,'units':str(u)}
    if n: q['nanos']=n
    return q
def val(p): return int(p.get('units','0'))+p.get('nanos',0)/1e9 if p else None
def convert(usd):
    r=s.post(B+'/pricing:convertRegionPrices',json={'price':money(usd)})
    print('CONVERT',usd,r.status_code, r.text[:500] if not r.ok else '')
    if not r.ok: return {},None
    d=r.json(); return d.get('convertedRegionPrices',{}),d.get('convertedOtherRegionsPrice',{})
def inspect():
    r=s.get(B+'/subscriptions'); print('SUBS',r.status_code)
    subs={x['productId']:x for x in r.json().get('subscriptions',[])} if r.ok and r.content else {}
    for pid,x in subs.items():
        for bp in x.get('basePlans',[]):
            rc={c2['regionCode']:val(c2.get('price')) for c2 in bp.get('regionalConfigs',[]) if c2['regionCode']=='US'}
            print('SUB',pid,bp['basePlanId'],bp.get('state'),'US=',rc.get('US'),'regions=',len(bp.get('regionalConfigs',[])))
    r=s.get(B+'/oneTimeProducts'); print('OTPS',r.status_code)
    otps={x['productId']:x for x in r.json().get('oneTimeProducts',[])} if r.ok and r.content else {}
    for pid,x in otps.items():
        for po in x.get('purchaseOptions',[]):
            rc={c2['regionCode']:val(c2.get('price')) for c2 in po.get('regionalPricingAndAvailabilityConfigs',[]) if c2['regionCode']=='US'}
            print('OTP',pid,po.get('purchaseOptionId'),po.get('state'),'US=',rc.get('US'),'regions=',len(po.get('regionalPricingAndAvailabilityConfigs',[])))
    return subs,otps
subs,otps=inspect()
if mode!='apply': sys.exit(0)
def sync_listings(pid, kind):
    title,desc=TITLES[pid]; atitle,adesc=AR_TITLES[pid]
    if kind=='sub':
        listings=[{'languageCode':'en-US','title':title,'description':desc,'benefits':['Unlock all questions and remove ads']},{'languageCode':'ar','title':atitle,'description':adesc,'benefits':['افتح كل الأسئلة وأزل الإعلانات']}]
        r=s.patch(f"{B}/subscriptions/{pid}",params={'updateMask':'listings','regionsVersion.version':'2026/01'},json={'productId':pid,'listings':listings})
    else:
        listings=[{'languageCode':'en-US','title':title,'description':desc},{'languageCode':'ar','title':atitle,'description':adesc}]
        r=s.patch(f"{B}/onetimeproducts/{pid}",params={'updateMask':'listings','regionsVersion.version':'2026/01'},json={'productId':pid,'listings':listings})
    print('SYNC_LISTINGS',pid,kind,r.status_code,r.text[:600] if not r.ok else 'OK')
    return r.ok
ok=True
for suf in ('pro_weekly','pro_monthly','pro_yearly','pro_yearly_discount'):
    pid=suf
    if pid in subs:
        print(suf,'exists'); ok=sync_listings(pid,'sub') and ok
        for bp in subs[pid].get('basePlans',[]):
            if bp.get('state')!='ACTIVE':
                r=s.post(f"{B}/subscriptions/{pid}/basePlans/{bp['basePlanId']}:activate",json={})
                print(' ACTIVATE',bp['basePlanId'],r.status_code,r.text[:500]); ok=ok and r.ok
        continue
    conv,other=convert(TARGETS[suf])
    regional=[{'regionCode':rc,'newSubscriberAvailability':True,'price':(price.get('price') if isinstance(price,dict) and 'price' in price else price)} for rc,price in conv.items()]
    if not any(x['regionCode']=='US' for x in regional):
        regional.append({'regionCode':'US','newSubscriberAvailability':True,'price':money(TARGETS[suf])})
    title,desc=TITLES[suf]
    body={'productId':pid,'listings':[{'languageCode':'en-US','title':title,'description':desc,'benefits':['Unlock all questions and remove ads']},{'languageCode':'ar','title':AR_TITLES[suf][0],'description':AR_TITLES[suf][1],'benefits':['افتح كل الأسئلة وأزل الإعلانات']}],'basePlans':[{'basePlanId':suf.replace('pro_','').replace('_','-'),'autoRenewingBasePlanType':{'billingPeriodDuration':PERIODS[suf],'gracePeriodDuration':'P3D','resubscribeState':'RESUBSCRIBE_STATE_ACTIVE'},'regionalConfigs':regional,'otherRegionsConfig':{'usdPrice':(other or {}).get('usdPrice',money(TARGETS[suf])),'eurPrice':(other or {}).get('eurPrice',money(round(TARGETS[suf]*0.92,2),'EUR')),'newSubscriberAvailability':True}}]}
    r=s.post(B+'/subscriptions',params={'productId':pid,'regionsVersion.version':'2026/01'},json=body)
    print('CREATE_SUB',pid,r.status_code,r.text[:1000]); ok=ok and r.ok
    if r.ok:
        bp_id=suf.replace('pro_','').replace('_','-')
        r=s.post(f'{B}/subscriptions/{pid}/basePlans/{bp_id}:activate',json={})
        print(' ACTIVATE',bp_id,r.status_code,r.text[:500]); ok=ok and r.ok
for pid in ('pro_lifetime','pro_lifetime_discount'):
    if pid in otps:
        print(pid,'exists'); ok=sync_listings(pid,'otp') and ok
        for po in otps[pid].get('purchaseOptions',[]):
            if po.get('state')!='ACTIVE':
                r=s.post(f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",json={'requests':[{'activatePurchaseOptionRequest':{'packageName':pkg,'productId':pid,'purchaseOptionId':po['purchaseOptionId']}}]})
                print(' ACTIVATE_OTP batchUpdateStates',po['purchaseOptionId'],r.status_code,r.text[:800]); ok=ok and r.ok
    else:
        conv,other=convert(TARGETS[pid])
        regional=[{'regionCode':rc,'price':(price.get('price') if isinstance(price,dict) and 'price' in price else price),'availability':'AVAILABLE'} for rc,price in conv.items()]
        if not any(x['regionCode']=='US' for x in regional):
            regional.append({'regionCode':'US','price':money(TARGETS[pid]),'availability':'AVAILABLE'})
        title,desc=TITLES[pid]
        body={'productId':pid,'listings':[{'languageCode':'en-US','title':title,'description':desc},{'languageCode':'ar','title':AR_TITLES[pid][0],'description':AR_TITLES[pid][1]}],'purchaseOptions':[{'purchaseOptionId':'buy','buyOption':{'legacyCompatible':True},'regionalPricingAndAvailabilityConfigs':regional,'newRegionsConfig':{'usdPrice':(other or {}).get('usdPrice',money(TARGETS[pid])),'eurPrice':(other or {}).get('eurPrice',money(round(TARGETS[pid]*0.92,2),'EUR')),'availability':'AVAILABLE'}}]}
        r=s.patch(B+'/onetimeproducts/'+pid,params={'allowMissing':'true','regionsVersion.version':'2026/01','updateMask':'listings,purchaseOptions,taxAndComplianceSettings'},json=body)
        print('CREATE_OTP',pid,r.status_code,r.text[:1000]); ok=ok and r.ok
        if r.ok:
            r=s.post(f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",json={'requests':[{'activatePurchaseOptionRequest':{'packageName':pkg,'productId':pid,'purchaseOptionId':'buy'}}]})
            print(' ACTIVATE_OTP buy batchUpdateStates',r.status_code,r.text[:800]); ok=ok and r.ok
print('--- AFTER ---'); inspect()
sys.exit(0 if ok else 1)
