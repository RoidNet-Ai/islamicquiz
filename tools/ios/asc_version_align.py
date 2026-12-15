#!/usr/bin/env python3
"""Align ASC version string with pubspec (1.0.0), copyright, category, MANUAL.

Inspect is read-only. Apply patches only: versionString of the single
editable version -> target, copyright -> "2026 RoidNet", releaseType MANUAL,
primaryCategory EDUCATION. Read-back after every patch. Never submits.
"""
import os, sys, time, json
import jwt, requests
MODE=sys.argv[1] if len(sys.argv)>1 else 'inspect'
TARGET=sys.argv[2] if len(sys.argv)>2 else '1.0.0'
API='https://api.appstoreconnect.apple.com'
def token():
    now=int(time.time())
    return jwt.encode({'iss':os.environ['ASC_ISSUER_ID'],'iat':now,'exp':now+900,'aud':'appstoreconnect-v1'},os.environ['ASC_KEY_P8'],algorithm='ES256',headers={'kid':os.environ['ASC_KEY_ID'],'typ':'JWT'})
def call(method,path,body=None,**params):
    h={'Authorization':'Bearer '+token()}
    if body is not None: h['Content-Type']='application/json'
    r=requests.request(method,API+path,headers=h,params=params,json=body)
    d=r.json() if r.content else {}
    print(method,path,'->',r.status_code)
    if r.status_code>=300: print(json.dumps(d)[:4000])
    return r.status_code,d
def getall(path,**params):
    out,url,first=[],path,True
    while url:
        if first: _,d=call('GET',url,**params); first=False
        else: d=requests.get(url,headers={'Authorization':'Bearer '+token()}).json()
        out+=d.get('data',[]); url=(d.get('links') or {}).get('next')
    return out
app=getall('/v1/apps',**{'filter[bundleId]':os.environ['BUNDLE_ID']})[0]['id']
print('APP',app)
versions=getall(f'/v1/apps/{app}/appStoreVersions',**{'filter[platform]':'IOS','limit':20})
ver=None
for v in versions:
    a=v['attributes']; print('VERSION',a.get('versionString'),a.get('appStoreState'),'releaseType=',a.get('releaseType'),'copyright=',repr(a.get('copyright')),v['id'])
    if a.get('appStoreState') in ('PREPARE_FOR_SUBMISSION','DEVELOPER_REJECTED','REJECTED','METADATA_REJECTED','INVALID_BINARY'):
        ver=v
infos=getall(f'/v1/apps/{app}/appInfos')
info=infos[0]
print('APPINFO',info['id'],info['attributes'])
for rel in ('primaryCategory','primarySubcategoryOne','primarySubcategoryTwo','secondaryCategory'):
    st,d=call('GET',f"/v1/appInfos/{info['id']}/{rel}")
    print('CATEGORY',rel,(d.get('data') or {}).get('id'))
if MODE=='apply':
    if not ver: print('BLOCKER no editable version'); sys.exit(1)
    attrs={}
    if ver['attributes'].get('versionString')!=TARGET: attrs['versionString']=TARGET
    if (ver['attributes'].get('copyright') or '')!='2026 RoidNet': attrs['copyright']='2026 RoidNet'
    if ver['attributes'].get('releaseType')!='MANUAL': attrs['releaseType']='MANUAL'
    if attrs:
        st,d=call('PATCH',f"/v1/appStoreVersions/{ver['id']}",{'data':{'type':'appStoreVersions','id':ver['id'],'attributes':attrs}})
        if st>=300: print('BLOCKER version patch rejected'); sys.exit(1)
    else: print('VERSION already aligned')
    st,d=call('GET',f"/v1/appInfos/{info['id']}/primaryCategory")
    prim=(d.get('data') or {}).get('id')
    st,d=call('GET',f"/v1/appInfos/{info['id']}/secondaryCategory")
    sec=(d.get('data') or {}).get('id')
    rels={}
    if prim!='EDUCATION': rels['primaryCategory']={'data':{'type':'appCategories','id':'EDUCATION'}}
    if sec=='EDUCATION': rels['secondaryCategory']={'data':None}
    if rels:
        st,d=call('PATCH',f"/v1/appInfos/{info['id']}",{'data':{'type':'appInfos','id':info['id'],'relationships':rels}})
        if st>=300: print('BLOCKER category patch rejected'); sys.exit(1)
    # read-back
    versions=getall(f'/v1/apps/{app}/appStoreVersions',**{'filter[platform]':'IOS','limit':20})
    for v in versions:
        a=v['attributes']; print('VERIFY_VERSION',a.get('versionString'),a.get('appStoreState'),'releaseType=',a.get('releaseType'),'copyright=',repr(a.get('copyright')))
    st,d=call('GET',f"/v1/appInfos/{info['id']}/primaryCategory")
    print('VERIFY_CATEGORY primaryCategory',(d.get('data') or {}).get('id'))
    st,d=call('GET',f"/v1/appInfos/{info['id']}/secondaryCategory")
    print('VERIFY_CATEGORY secondaryCategory',(d.get('data') or {}).get('id'))
print('DONE',MODE)
