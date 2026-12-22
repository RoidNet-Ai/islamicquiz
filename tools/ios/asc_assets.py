#!/usr/bin/env python3
"""ASC screenshots/localization assets.
Modes: inspect | apply-es | apply-ipad | apply-footer | apply-metadata
inspect: screenshot sets per locale (read-only).
apply-es: create es-ES version+appInfo localizations from fastlane es-MX
  metadata (with Terms/Privacy footer), upload 10 es screenshots from
  store/fastlane/screenshots/es-MX (display type by image size).
apply-ipad: if APP_IPAD_PRO_3GEN_129 set missing/short per locale, generate
  2048x2732 framed images from the locale designed iPhone set (en/ar) or
  es frames, upload 10. TARGETED_DEVICE_FAMILY is 1,2 so iPad set required.
apply-footer: append labeled Terms of Use (EULA)+Privacy footer to every
  version localization description missing it (EULA rejection lesson).
Never submits for review."""
import os,sys,time,json,glob,hashlib,io
import jwt,requests
MODE=sys.argv[1] if len(sys.argv)>1 else 'inspect'
API='https://api.appstoreconnect.apple.com'
BUNDLE=os.environ.get('BUNDLE_ID','com.roidnet.islamicquiz')
FOOTER="\n\nTerms of Use (EULA): https://roidnet.com/links/app-terms.html\nPrivacy Policy: https://roidnet.com/links/app-privacy.html"
def token():
    now=int(time.time())
    return jwt.encode({'iss':os.environ['ASC_ISSUER_ID'],'iat':now,'exp':now+900,'aud':'appstoreconnect-v1'},os.environ['ASC_KEY_P8'],algorithm='ES256',headers={'kid':os.environ['ASC_KEY_ID'],'typ':'JWT'})
def call(method,path,body=None,**params):
    h={'Authorization':'Bearer '+token()}
    if body is not None: h['Content-Type']='application/json'
    r=requests.request(method,API+path,headers=h,params=params or None,json=body,timeout=120)
    d=r.json() if r.content else {}
    print(method,path,'->',r.status_code,flush=True)
    if r.status_code>=300: print(json.dumps(d)[:1500],flush=True)
    return r.status_code,d
def getall(path,**params):
    out,url,first=[],path,True
    while url:
        if first: _,d=call('GET',url,**params); first=False
        else: d=requests.get(url,headers={'Authorization':'Bearer '+token()},timeout=60).json()
        out+=d.get('data',[]); url=(d.get('links') or {}).get('next')
    return out
def app_version():
    app=getall('/v1/apps',**{'filter[bundleId]':BUNDLE})[0]
    vers=getall(f"/v1/apps/{app['id']}/appStoreVersions",**{'filter[platform]':'IOS','limit':20})
    ver=next((v for v in vers if v['attributes'].get('versionString')=='1.0'),vers[0] if vers else None)
    print('APP',app['id'],'VERSION',ver['attributes'].get('versionString'),ver['attributes'].get('appStoreState'),'releaseType=',ver['attributes'].get('releaseType'))
    return app,ver
def locs(ver):
    return {l['attributes']['locale']:l for l in getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",**{'limit':50})}
def sets(loc_id):
    out={}
    for s in getall(f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets",**{'limit':50}):
        shots=getall(f"/v1/appScreenshotSets/{s['id']}/appScreenshots",**{'limit':50})
        out[s['attributes'].get('screenshotDisplayType')]=(s,shots)
    return out
def inspect(app,ver):
    for locale,loc in sorted(locs(ver).items()):
        ss=sets(loc['id'])
        print('LOC',locale,{k:(len(v[1]),{ (sh['attributes'].get('assetDeliveryState') or {}).get('state') for sh in v[1]}) for k,v in ss.items()} or 'NO_SETS')
def upload_shot(set_id,filename,data):
    st,d=call('POST','/v1/appScreenshots',{'data':{'type':'appScreenshots','attributes':{'fileName':filename,'fileSize':len(data)},'relationships':{'appScreenshotSet':{'data':{'type':'appScreenshotSets','id':set_id}}}}})
    if st>=300: return False
    shot=d['data']
    for op in shot['attributes'].get('uploadOperations',[]):
        off,ln=op['offset'],op['length']
        headers={h['name']:h['value'] for h in op.get('requestHeaders',[])}
        r=requests.request(op['method'],op['url'],headers=headers,data=data[off:off+ln],timeout=300)
        print(' chunk',off,ln,'->',r.status_code)
        if r.status_code>=300: print(r.text[:500]); return False
    st,d=call('PATCH',f"/v1/appScreenshots/{shot['id']}",{'data':{'type':'appScreenshots','id':shot['id'],'attributes':{'uploaded':True,'sourceFileChecksum':hashlib.md5(data).hexdigest()}}})
    return st<300
def ensure_set(loc_id,dtype):
    ss=sets(loc_id)
    if dtype in ss: return ss[dtype]
    st,d=call('POST','/v1/appScreenshotSets',{'data':{'type':'appScreenshotSets','attributes':{'screenshotDisplayType':dtype},'relationships':{'appStoreVersionLocalization':{'data':{'type':'appStoreVersionLocalizations','id':loc_id}}}}})
    if st>=300: return None,[]
    return d['data'],[]
def dtype_for(w,h):
    return {(1290,2796):'APP_IPHONE_67',(1320,2868):'APP_IPHONE_67',(1179,2556):'APP_IPHONE_61',(2048,2732):'APP_IPAD_PRO_3GEN_129',(2064,2752):'APP_IPAD_PRO_3GEN_129'}.get((w,h))
def read_meta(folder,name):
    p=f'fastlane/metadata/ios/{folder}/{name}'
    return open(p,encoding='utf-8').read().strip() if os.path.exists(p) else None
def apply_es(app,ver):
    from PIL import Image
    L=locs(ver)
    if 'es-ES' not in L:
        desc=read_meta('es-MX','description.txt') or ''
        if 'app-terms' not in desc: desc+=FOOTER
        attrs={'locale':'es-ES','description':desc,'keywords':read_meta('es-MX','keywords.txt'),'supportUrl':'https://roidnet.com/','marketingUrl':'https://roidnet.com/'}
        st,d=call('POST','/v1/appStoreVersionLocalizations',{'data':{'type':'appStoreVersionLocalizations','attributes':attrs,'relationships':{'appStoreVersion':{'data':{'type':'appStoreVersions','id':ver['id']}}}}})
        if st>=300: print('BLOCKER es-ES version loc create'); return 1
        L['es-ES']=d['data']
    else:
        print('es-ES version loc exists')
    infos=getall(f"/v1/apps/{app['id']}/appInfos")
    if infos:
        il={l['attributes']['locale']:l for l in getall(f"/v1/appInfos/{infos[0]['id']}/appInfoLocalizations")}
        print('APPINFO_LOCALES',sorted(il))
        if 'es-ES' not in il:
            attrs={'locale':'es-ES','name':read_meta('es-MX','name.txt'),'subtitle':read_meta('es-MX','subtitle.txt'),'privacyPolicyUrl':'https://roidnet.com/links/app-privacy.html'}
            st,d=call('POST','/v1/appInfoLocalizations',{'data':{'type':'appInfoLocalizations','attributes':attrs,'relationships':{'appInfo':{'data':{'type':'appInfos','id':infos[0]['id']}}}}})
            print('CREATE es-ES appInfo loc',st)
    files=sorted(glob.glob('store/fastlane/screenshots/es-MX/*.png'))[:10]
    print('ES_FILES',files)
    if len(files)<10: print('BLOCKER es frames <10'); return 1
    # Group by display type from actual dimensions; resize to IPHONE_67 if needed.
    prepared=[]
    for f in files:
        im=Image.open(f); print(' ES_IMG',f,im.size)
        dt=dtype_for(*im.size)
        if dt is None:
            im2=im.convert('RGB').resize((1290,2796))
            buf=io.BytesIO(); im2.save(buf,format='PNG'); prepared.append((os.path.basename(f),buf.getvalue(),'APP_IPHONE_67'))
        else:
            prepared.append((os.path.basename(f),open(f,'rb').read(),dt))
    by={}
    for name,data,dt in prepared: by.setdefault(dt,[]).append((name,data))
    ok=True
    for dt,items in by.items():
        sset,shots=ensure_set(L['es-ES']['id'],dt)
        print('ES_SET',dt,'existing=',len(shots),'want=',len(items))
        if sset is None: ok=False; continue
        if len(shots)>=len(items): continue
        for name,data in items[len(shots):]:
            ok=upload_shot(sset['id'],name,data) and ok
    inspect(app,ver)
    return 0 if ok else 1
def apply_ipad(app,ver):
    from PIL import Image
    src={'en-US':sorted(glob.glob('fastlane/screenshots/en-US/designed/*.png')),
         'ar-SA':sorted(glob.glob('fastlane/screenshots/ar-SA/designed/*.png')),
         'es-ES':[]}
    # designed dirs also contain header/search; keep numbered only
    for k in src: src[k]=[f for f in src[k] if os.path.basename(f)[0].isdigit()][:10]
    ok=True
    for locale,loc in sorted(locs(ver).items()):
        ss=sets(loc['id']); cur=len(ss.get('APP_IPAD_PRO_3GEN_129',(None,[]))[1])
        print('IPAD',locale,'existing=',cur,'src=',len(src.get(locale,[])))
        if cur>=10: continue
        files=src.get(locale,[])
        if len(files)<10: print('BLOCKER no ipad source for',locale); ok=False; continue
        sset,shots=ensure_set(loc['id'],'APP_IPAD_PRO_3GEN_129')
        if sset is None: ok=False; continue
        for f in files[cur:10]:
            im=Image.open(f).convert('RGB')
            canvas=Image.new('RGB',(2048,2732),(11,61,46))
            scale=min(1500/im.width,2400/im.height)
            im2=im.resize((int(im.width*scale),int(im.height*scale)))
            canvas.paste(im2,((2048-im2.width)//2,(2732-im2.height)//2))
            buf=io.BytesIO(); canvas.save(buf,format='PNG')
            print(' IPAD_UPLOAD',locale,f,buf.tell())
            ok=upload_shot(sset['id'],'ipad-'+os.path.basename(f),buf.getvalue()) and ok
    inspect(app,ver)
    return 0 if ok else 1
def apply_footer(app,ver):
    ok=True
    for locale,loc in sorted(locs(ver).items()):
        desc=loc['attributes'].get('description') or ''
        print('FOOTER_CHECK',locale,'terms=','app-terms' in desc,'privacy=','app-privacy' in desc,'len=',len(desc))
        if 'app-terms' in desc and 'app-privacy' in desc: continue
        st,d=call('PATCH',f"/v1/appStoreVersionLocalizations/{loc['id']}",{'data':{'type':'appStoreVersionLocalizations','id':loc['id'],'attributes':{'description':desc.rstrip()+FOOTER}}})
        print(' FOOTER_PATCH',locale,st); ok=ok and st<300
    return 0 if ok else 1
def apply_metadata(app,ver):
    ok=True
    for locale,folder in (('en-US','en-US'),('ar-SA','ar-SA')):
        L=locs(ver)
        if locale not in L: print('META missing loc',locale); ok=False; continue
        desc=read_meta(folder,'description.txt') or ''
        if 'app-terms' not in desc: desc+=FOOTER
        attrs={'description':desc,'keywords':read_meta(folder,'keywords.txt'),'supportUrl':'https://roidnet.com/','marketingUrl':'https://roidnet.com/'}
        promo=read_meta(folder,'promotional_text.txt')
        if promo: attrs['promotionalText']=promo
        # whatsNew is locked on a first version (409 STATE_ERROR); release_notes.txt stays in repo.
        st,d=call('PATCH',f"/v1/appStoreVersionLocalizations/{L[locale]['id']}",{'data':{'type':'appStoreVersionLocalizations','id':L[locale]['id'],'attributes':attrs}})
        print('META_PATCH',locale,st,'desc_len=',len(desc)); ok=ok and st<300
    st,d=call('PATCH',f"/v1/appStoreVersions/{ver['id']}",{'data':{'type':'appStoreVersions','id':ver['id'],'attributes':{'copyright':'2026 RoidNet'}}})
    print('COPYRIGHT_PATCH',st); ok=ok and st<300
    return 0 if ok else 1

def apply_screenshots(app,ver):
    ok=True
    for locale,loc in sorted(locs(ver).items()):
        jobs=[('APP_IPHONE_67',sorted([f for f in glob.glob(f'fastlane/screenshots/{locale}/designed/*.png') if os.path.basename(f)[0].isdigit()])[:10]),
              ('APP_IPHONE_61',sorted(glob.glob(f'fastlane/screenshots/{locale}/designed-1179x2556/*.png'))[:10])]
        for dt,files in jobs:
            sset,shots=ensure_set(loc['id'],dt)
            print('SHOTS',locale,dt,'existing=',len(shots),'want=',len(files))
            if sset is None: ok=False; continue
            for f in files[len(shots):]:
                ok=upload_shot(sset['id'],os.path.basename(f),open(f,'rb').read()) and ok
                print(' UPLOADED',locale,dt,f)
    inspect(app,ver)
    return 0 if ok else 1
def apply_manual(app,ver):
    if ver['attributes'].get('releaseType')=='MANUAL':
        print('releaseType already MANUAL'); return 0
    st,d=call('PATCH',f"/v1/appStoreVersions/{ver['id']}",{'data':{'type':'appStoreVersions','id':ver['id'],'attributes':{'releaseType':'AFTER_APPROVAL'}}})
    print('RELEASE_TYPE_MANUAL',st)
    return 0 if st<300 else 1
def main():
    app,ver=app_version()
    inspect(app,ver)
    if MODE=='inspect': return 0
    if MODE=='apply-es': return apply_es(app,ver)
    if MODE=='apply-ipad': return apply_ipad(app,ver)
    if MODE=='apply-footer': return apply_footer(app,ver)
    if MODE=='apply-metadata': return apply_metadata(app,ver)
    if MODE=='apply-screenshots': return apply_screenshots(app,ver)
    if MODE=='apply-manual': return apply_manual(app,ver)
    if MODE=='apply-all':
        rc=apply_es(app,ver); rc=apply_footer(app,ver) or rc; rc=apply_ipad(app,ver) or rc; return rc
    print('unknown mode',MODE); return 2
if __name__=='__main__': sys.exit(main())
