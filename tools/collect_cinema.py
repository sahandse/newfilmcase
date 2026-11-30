"""Public-source refresh. No anti-bot bypass, credentials or invented fallback data."""
from __future__ import annotations
import argparse, hashlib, html, json, os, re, time, calendar
from pathlib import Path
from datetime import date, datetime, timezone, timedelta
from urllib.parse import urljoin, urlparse
import requests
from bs4 import BeautifulSoup
import feedparser

ROOT=Path(__file__).resolve().parents[1]
SOURCES={'boxoffice':'https://www.imdb.com/chart/boxoffice/','calendar':'https://www.imdb.com/calendar','news':'https://www.imdb.com/news/movie'}
HEADERS={'User-Agent':'FilmcasePreview/1.0 (+https://github.com/sahandse/newfilmcase)'}
CACHE=ROOT/'data/translations.json'

def fetch(url):
    r=requests.get(url,headers=HEADERS,timeout=18)
    r.raise_for_status()
    return r.text

def uid(kind,source,title):
    return kind+'-'+hashlib.sha256((source+'|'+title).encode()).hexdigest()[:20]

def entry(kind,title,source,**extra):
    return dict(id=uid(kind,source,title),kind=kind,title=title,original_title=title,summary='',source_url=source,image_url='',event_date='',region='',status='published',revision=0,translation_status='pending',**extra)

def parse_widget(text,today):
    # The publishing widget is an explicitly documented, free syndication feed.
    pieces=re.findall(r"document\.write\('((?:\\.|[^'\\])*)'\s*\)",text)
    markup=''.join(x.replace("\\'","'").replace('\\n','\n') for x in pieces)
    soup=BeautifulSoup(markup,'html.parser');head=soup.select_one('.mojo_header')
    stamp=head.get_text(' ',strip=True) if head else ''
    match=re.search(r'([A-Za-z]{3})\s+(\d{1,2})[–-](\d{1,2})',stamp)
    if not match:raise ValueError('Widget has no recognizable reporting period')
    month=list(calendar.month_abbr).index(match[1]);year=today.year
    report=date(year,month,int(match[2]))
    if report>today+timedelta(days=5):report=date(year-1,month,int(match[2]))
    items=[]
    for row in soup.select('tr'):
        cells=row.select('td.mojo_row')
        if len(cells)!=2:continue
        label=cells[0].get_text(' ',strip=True);m=re.match(r'(\d+)\.\s+(.+)',label)
        money=re.search(r'\$([\d,.]+)\s*([MBK]?)',cells[1].get_text(' ',strip=True))
        if not m or not money:continue
        amount=round(float(money[1].replace(',',''))*{'M':1_000_000,'B':1_000_000_000,'K':1000,'':1}[money[2]])
        e=entry('boxoffice',m[2],'https://www.boxofficemojo.com/',rank_no=int(m[1]),gross_usd=amount)
        e.update(event_date=report.isoformat(),region='آمریکای شمالی',provider='Box Office Mojo • خوراک رسمی',summary='فروش آخر هفته؛ مبلغ گرد‌شده طبق خوراک رسمی منبع.')
        items.append(e)
    if not items:raise ValueError('No box office rows')
    return items

def parse_schedule(text,year,today):
    soup=BeautifulSoup(text,'html.parser');items=[]
    for h in soup.select('.schedcontent h4'):
        raw=h.get_text(' ',strip=True);m=re.match(r'([A-Za-z]+)\s+(\d{1,2})',raw)
        if not m:continue
        try:day=datetime.strptime(f'{m[1]} {m[2]} {year}','%B %d %Y').date()
        except ValueError:continue
        if day<today-timedelta(days=3):continue
        for node in h.next_siblings:
            if getattr(node,'name',None)=='h4':break
            if not getattr(node,'name',None):continue
            for link in node.select('a'):
                title=link.get_text(' ',strip=True)
                if not title or len(title)<2:continue
                source=urljoin('https://www.firstshowing.net',link.get('href',''))
                if urlparse(source).scheme!='https':continue
                e=entry('calendar',title,source)
                e['id']=uid('calendar',source+'|'+day.isoformat(),title)
                poster=link.get('data-url','')
                e['image_url']='https:'+poster if poster.startswith('//') else poster if poster.startswith('https://') else ''
                e.update(event_date=day.isoformat(),region='اکران آمریکا',provider='FirstShowing',summary='تاریخ اکران برنامه‌ریزی‌شده در آمریکا؛ احتمال تغییر برنامه وجود دارد.')
                items.append(e)
    unique={e['id']+'|'+e['event_date']:e for e in items}
    return sorted(unique.values(),key=lambda e:e['event_date'])[:24]

def parse_news(text,today):
    feed=feedparser.parse(text);items=[]
    for row in feed.entries:
        stamp=row.get('published_parsed')
        if not stamp:continue
        day=date(*stamp[:3])
        if day>today:continue
        title=html.unescape(row.get('title','')).strip();link=row.get('link','')
        if not title or urlparse(link).scheme!='https':continue
        content=' '.join(c.get('value','') for c in row.get('content',[]));soup=BeautifulSoup(content,'html.parser')
        image=soup.select_one('img');url=image.get('src','') if image else ''
        e=entry('news',title,link)
        e.update(event_date=day.isoformat(),region='FirstShowing',provider='FirstShowing RSS',summary='تازه‌ترین خبر و ویدیو از دنیای سینما؛ برای خواندن گزارش کامل، منبع اصلی را باز کنید.',image_url=url if url.startswith('https://') else '')
        items.append(e)
    if not items:raise ValueError('No news items')
    return items[:12]

def parse_imdb(text,kind,today):
    soup=BeautifulSoup(text,'html.parser');raw=soup.find('script',id='__NEXT_DATA__')
    if not raw:raise ValueError('IMDb schema unavailable; no guessing')
    data=json.loads(raw.string or raw.get_text());items=[]
    def walk(obj):
        if isinstance(obj,list):
            for x in obj:walk(x)
        elif isinstance(obj,dict):
            ident=obj.get('id','');title=obj.get('titleText',{}).get('text') if isinstance(obj.get('titleText'),dict) else None
            if isinstance(ident,str) and ident.startswith('tt') and title:
                source='https://www.imdb.com/title/'+ident+'/'
                e=entry(kind,title,source);image=obj.get('primaryImage') or {};e['image_url']=image.get('url','')
                d=obj.get('releaseDate') or {}
                if all(d.get(k) for k in ['year','month','day']):
                    try:e['event_date']=date(d['year'],d['month'],d['day']).isoformat()
                    except ValueError:pass
                # Only emit records when the required source fields are understood.
                if kind=='calendar' and e['event_date']:items.append(e)
            for v in obj.values():walk(v)
    walk(data)
    if not items:raise ValueError('IMDb data schema not supported for '+kind)
    return list({e['id']:e for e in items}.values())[:30]

class Translator:
    def __init__(self):
        try:self.cache=json.loads(CACHE.read_text())
        except (OSError,ValueError):self.cache={}
        self.used=0;self.failures=0
    def apply(self,e):
        text=e['original_title'];key=hashlib.sha256(text.encode()).hexdigest()
        translated=self.cache.get(key)
        if not translated and self.used+len(text)<=4300 and self.failures<3:
            self.used+=len(text)
            try:
                r=requests.get('https://api.mymemory.translated.net/get',params={'q':text,'langpair':'en|fa'},headers=HEADERS,timeout=12);r.raise_for_status();j=r.json()
                value=html.unescape(j.get('responseData',{}).get('translatedText',''))
                if int(j.get('responseStatus',0))==200 and re.search('[\u0600-\u06ff]',value):translated=value;self.cache[key]=value
                else:self.failures+=1
            except (ValueError,requests.RequestException):self.failures+=1
            time.sleep(.12)
        if translated:e.update(title=translated,translation_status='machine')
        return e
    def save(self):CACHE.parent.mkdir(exist_ok=True);CACHE.write_text(json.dumps(self.cache,ensure_ascii=False,indent=2))

def refresh(offline=False):
    today=datetime.now(timezone.utc).date();old={}
    path=ROOT/'assets/cinema/feed.json'
    if path.exists():
        try:old=json.loads(path.read_text())
        except ValueError:pass
    if not offline:
        try:
            published=json.loads(fetch('https://sahandse.github.io/newfilmcase/data/cinema.json'))
            if isinstance(published.get('items'),list) and published.get('generated_at','')>old.get('generated_at',''):old=published
        except Exception:pass
    result={'generated_at':datetime.now(timezone.utc).isoformat(),'items':[],'sources':{},'translation':'MyMemory • ترجمهٔ ماشینی'}
    translator=Translator()
    for kind,url in SOURCES.items():
        items=[];errors=[]
        if not offline:
            try:items=parse_imdb(fetch(url),kind,today)
            except Exception as ex:errors.append('IMDb: '+type(ex).__name__)
            if not items:
                try:
                    if kind=='boxoffice':items=parse_widget(fetch('https://www.boxofficemojo.com/data/js/wknd5.php'),today)
                    elif kind=='calendar':
                        items=parse_schedule(fetch(f'https://www.firstshowing.net/schedule{today.year}/'),today.year,today)
                        if len(items)<8:items+=parse_schedule(fetch(f'https://www.firstshowing.net/schedule{today.year+1}/'),today.year+1,today)
                    else:items=parse_news(fetch('https://www.firstshowing.net/feed/'),today)
                except Exception as ex:errors.append('Fallback: '+type(ex).__name__)
        if items:
            result['items'] += [translator.apply(e) for e in items]
            result['sources'][kind]={'status':'ok','requested_url':url,'provider':items[0].get('provider','IMDb'),'last_success':result['generated_at'],'notes':errors}
        else:
            saved=[e for e in old.get('items',[]) if e.get('kind')==kind]
            result['items']+=saved
            result['sources'][kind]={'status':'stale' if saved else 'unavailable','requested_url':url,'last_success':old.get('sources',{}).get(kind,{}).get('last_success'),'notes':errors}
    # Reuse poster metadata already provided by the accessible release schedule.
    try:
        schedule=BeautifulSoup(fetch(f'https://www.firstshowing.net/schedule{today.year}/'),'html.parser') if not offline else None
        posters={}
        for a in schedule.select('a[data-url]') if schedule else []:
            key=a.get_text(' ',strip=True).casefold();image=a.get('data-url','')
            if image.startswith('//'):image='https:'+image
            if image.startswith('https://'):posters[key]=image
        for e in result['items']:
            if not e['image_url']:e['image_url']=posters.get(e['original_title'].casefold(),'')
    except Exception:pass
    translator.save()
    override=ROOT/'data/editorial-overrides.json'
    if override.exists():
        values={e['id']:e for e in result['items']}
        for e in json.loads(override.read_text()):values[e['id']]=e
        result['items']=[e for e in values.values() if not e.get('deleted')]
    for path in [ROOT/'assets/cinema/feed.json',ROOT/'preview/public/data/cinema.json']:
        path.parent.mkdir(parents=True,exist_ok=True);path.write_text(json.dumps(result,ensure_ascii=False,indent=2))
    print(json.dumps({'counts':{k:sum(e['kind']==k for e in result['items']) for k in SOURCES},'sources':result['sources']},ensure_ascii=False))

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--offline',action='store_true');args=parser.parse_args();refresh(args.offline)
