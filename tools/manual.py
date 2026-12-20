"""Compile the portable player handbook from Godot's current content data."""
from pathlib import Path
from html import escape as esc
from html.parser import HTMLParser
import json
import struct

ROOT = Path(__file__).resolve().parents[1]
BOOK = ROOT / 'docs' / '游玩手册.html'
DATA = ROOT / 'work' / 'catalog.json'
if not DATA.is_file():
    raise SystemExit('Run the Godot catalog check before preparing the book.')
C = json.loads(DATA.read_text(encoding='utf-8-sig'))

def person(p):
    life, food, calm = p['stats']
    v = p['talent']
    return f"""<article class="human">
    <h3>{esc(p['name'])}<small>{esc(p['role'])}</small></h3>
    <p class="score">体力 {life} <span>·</span> 饱腹 {food} <span>·</span> 心神 {calm}</p>
    <p>{esc(p['effect'])}</p>
    <p class="kit">随身带着 {esc(p['start'])}</p>
    <details><summary>{esc(v[0])} · {v[3]} 秒</summary><p>{esc(v[1])}</p>
      <p><strong>{esc(v[4])}</strong>　{esc(v[5])}</p>
      <p><strong>{esc(v[6])}</strong>　{esc(v[7])}</p></details></article>"""

def card(p):
    extra = ' ×'+str(p['output']) if p['output']>1 else ''
    lines = [f'<span>{esc(name)} <b data-amount="{n}">×{n}</b></span>' for name,n in p['ingredients']]
    kind = '安放' if p['site'] else ('可批量' if p['can_batch'] else '单件')
    return f"""<article class="card" data-group="{esc(p['group'])}">
      <div class="tag">{esc(p['group'])} &nbsp; / &nbsp; {esc(p['station'])}<span>{kind}</span></div>
      <h3>{esc(p['title'])}<em>{extra}</em></h3>
      <div class="needs">{''.join(lines)}</div><p>{esc(p['note'])}</p></article>"""

def trip(t):
    return f"""<article class="letter"><h3>{esc(t[0])} <small>{esc(t[2])}</small></h3>
    <p>{esc(t[1])}</p><div class="kit">初次回礼 &nbsp; {esc(t[3])}</div></article>"""

def row(fields):
    return '<tr>'+''.join(f'<td>{esc(str(v))}</td>' for v in fields)+'</tr>'

def compose():
    assert len(C['cast'])>=10 and len(C['trips'])==5 and len(C['temples'])==4
    assert set(C['categories'])=={p['group'] for p in C['recipes']}
    source=(ROOT/'tools'/'manual.template.html').read_text(encoding='utf-8')
    cells = {
        'version':C['version'], 'items':str(C['items']), 'kinds':str(C['kinds']),
        'recipe_count':str(len(C['recipes'])), 'medals':str(C['awards']),
        'building_count':str(sum(p['site'] for p in C['recipes'])),
        'cast':'\n'.join(map(person,C['cast'])),
        'recipes':'\n'.join(map(card,C['recipes'])),
        'categories':''.join('<option>'+esc(k)+'</option>' for k in C['categories']),
        'pot':'\n'.join(map(row,C['cooking'])),
        'shrines':'\n'.join(row([r[2],r[0],r[1],zone,r[3]]) for r,zone in zip(
            sorted(C['temples'],key=lambda r:['金秋','深冬','芳春','炎夏'].index(r[2])),
            ['西北 · 雾杉林','北边 · 霜铃雪岭','地下 · 墨晶洞窟东北','南边 · 流金沙原'])),
        'trips':'\n'.join(map(trip,C['trips'])),
    }
    for k,v in cells.items():
        token='%%'+k+'%%'
        assert token in source,token
        source=source.replace(token,v)
    assert '%%' not in source
    check=ManualCheck()
    check.feed(source)
    check.close()
    assert not set(check.links).difference(check.ids)
    assert not check.stack,check.stack
    assert len(check.imgs)>=6
    BOOK.write_text(source,encoding='utf-8')
    print('Player manual:',len(C['recipes']),'recipes,',len(C['cooking']),'meals,',len(check.imgs),'illustrations')

class ManualCheck(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids=set()
        self.links=[]
        self.imgs=set()
        self.stack=[]
    def handle_starttag(self,tag,attrs):
        m=dict(attrs)
        if tag not in ('br','meta','img','hr','input','link','source','wbr','col'):self.stack.append(tag)
        if 'id' in m:
            assert m['id'] not in self.ids
            self.ids.add(m['id'])
        if tag=='a':
            if m['href'].startswith('#'):self.links.append(m['href'][1:])
            else:assert (BOOK.parent/m['href']).is_file(),m
        if tag=='img':
            assert (BOOK.parent/m['src']).is_file() and m['alt']
            with (BOOK.parent/m['src']).open('rb') as png:
                header=png.read(24)
            assert header[:8]==b'\x89PNG\r\n\x1a\n'
            assert struct.unpack('>II',header[16:24])==(int(m['width']),int(m['height'])),m['src']
            self.imgs.add(m['src'])
    def handle_endtag(self,tag):
        assert self.stack.pop()==tag,tag

if __name__=='__main__':compose()
