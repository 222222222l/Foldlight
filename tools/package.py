"""Create and verify portable ZIPs. Only documented paths are packaged."""
from hashlib import sha256
from pathlib import Path, PurePosixPath
import re
from zipfile import ZipFile,ZIP_DEFLATED
import os
import sys
import json
import struct

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build'
GAME=OUT/'Foldlight'
ZIP_GAME=OUT/'Foldlight-Windows-x64.zip'
ZIP_SOURCE=OUT/'Foldlight-Godot-source.zip'
EXCLUDE={'.godot','.git','__pycache__','.secrets','.vs','.vscode','node_modules'}
BANNED={'.pyc','.log.old','.mp4','.avi','.zip','.tmp','.pck','.exe','.sav','.bak','.pfx','.pem','.env','.key'}
PRIVATE={'desktop.ini','thumbs.db','override.cfg','export_credentials.cfg'}
WIN_FILES={'Foldlight-OpenGL.cmd','Foldlight.exe','Foldlight.pck','开始游戏.txt','游玩手册.html'}
WIN_LICENSES={'GODOT-LICENSE.txt','GODOT-COPYRIGHT.txt','NotoSerifSC-LICENSE.txt','NotoSansSC-LICENSE.txt'}

def win_files():
    for name in sorted(WIN_FILES):yield GAME/name
    for name in sorted(WIN_LICENSES):yield GAME/'licenses'/name
    for picture in sorted((ROOT/'docs'/'screens').glob('*.png')):
        yield GAME/'screens'/picture.name

def code_files():
    for f in ['.gitignore','README.md']:yield ROOT/f
    for d in ['game','plans','tools','docs']:
        for f in sorted((ROOT/d).rglob('*')):
            if f.is_symlink() or f.is_dir() or EXCLUDE.intersection(f.relative_to(ROOT).parts):continue
            if f.name.lower() in PRIVATE or f.suffix.lower() in BANNED:continue
            if f.name.startswith('.') or f.suffix=='.log' and d!='docs':continue
            yield f

def check_manual_links(names,prefix):
    files={name[len(prefix)+1:] for name in names if name.startswith(prefix+'/')}
    for document in ['README.md','docs/验收记录.md','plans/foldlight/gameplay.md','docs/art/prompts.md']:
        src=ROOT/document
        content=src.read_text(encoding='utf-8')
        assert not re.search(r'@@[A-Z_]{2,}@@',content), 'Incomplete evidence in '+document
        for link in re.findall(r'\[[^\]]*\]\(([^)]+)\)',content):
            if link.startswith(('https://','http://','#')):continue
            dest=(src.parent/link.split('#')[0]).resolve()
            rel=dest.relative_to(ROOT.resolve()).as_posix()
            if dest.is_dir():
                assert any(f.startswith(rel+'/') for f in files),f'Missing folder {rel}'
            else:
                assert rel in files,f'Missing link in {document}: {rel}'
    print('Local links in the project guide, design notes, art and QA records resolve inside the source package.')

def check_project():
    game=ROOT/'game'
    version=re.search(r'(?m)^config/version="([\d.]+)"',(game/'project.godot').read_text(encoding='utf-8'))[1]
    for name in ['README.md','docs/开始游戏.txt','docs/验收记录.md','docs/游玩手册.html','game/export_presets.cfg']:
        if version not in (ROOT/name).read_text(encoding='utf-8'):
            raise RuntimeError(f'Expected version {version} in {name}')
    rects=json.loads((game/'art/rects.json').read_text(encoding='utf-8'))
    sheet_sizes={}
    for file in (game/'art/atlas').glob('*.png'):
        if file.stem=='crest':continue
        with file.open('rb') as fp:
            header=fp.read(24)
        assert header[:8]==b'\x89PNG\r\n\x1a\n'
        sheet_sizes[file.stem]=struct.unpack('>II',header[16:24])
    used=set()
    for sprite,(x,y,w,h) in rects.items():
        key=re.sub(r'\d+$','',sprite)
        used.add(key)
        sw,sh=sheet_sizes[key]
        if not (0<=x<x+w<=sw and 0<=y<y+h<=sh):
            raise RuntimeError(f'Invalid sprite extent {sprite}.')
    assert used==set(sheet_sizes)
    refs=set()
    for file in list(game.rglob('*.gd'))+list(game.rglob('*.tscn'))+[game/'project.godot']:
        if '.godot' in file.parts:continue
        for name in re.findall(r'"res://([^"%\n]+\.(?:gd|gdshader|ttf|otf|tscn|svg|json|ogg|wav|png))"',file.read_text(encoding='utf-8')):
            if name.startswith('../'):continue
            refs.add(name)
            if not (game/name).is_file():
                raise RuntimeError(f'{file.name} references missing resource {name}.')
    print('Project',version,':',len(refs),'static resource paths,',len(rects),'sprites in',len(sheet_sizes),'sheets verified.')

def sha(p):
    with p.open('rb') as fh:
        h=sha256()
        for block in iter(lambda:fh.read(1024*1024),b''):h.update(block)
    return h.hexdigest()

def make(destination,base,prefix,files):
    temp=destination.with_suffix('.zip.tmp')
    entries={}
    with ZipFile(temp,'w',compression=ZIP_DEFLATED,compresslevel=6) as arc:
        for f in files:
            if not f.is_file() or f.stat().st_size<1:raise RuntimeError('Missing or empty file '+str(f))
            f.resolve().relative_to(base.resolve())
            name=prefix+'/'+f.relative_to(base).as_posix()
            if name.lower() in entries:raise RuntimeError('Duplicate '+name)
            entries[name.lower()]=f.stat().st_size
            arc.write(f,name)
    with ZipFile(temp) as archive:
        broken=archive.testzip()
        if broken:raise RuntimeError('CRC check failed on '+broken)
        assert len(archive.namelist())==len(entries)>8
        for item in archive.infolist():
            posix=PurePosixPath(item.filename)
            assert not posix.is_absolute() and '..' not in posix.parts and ':' not in item.filename
            assert item.file_size==entries[item.filename.lower()]
        if destination==ZIP_SOURCE:
            names=set(archive.namelist())
            check_manual_links(names,prefix)
            for rel in ('game/project.godot','game/main.gd','game/art/atlas/cast.png','game/art/atlas/pasture.png','game/art/atlas/tide.png','game/core/mariner.gd','game/core/talents.gd','game/art/rects.json','game/test/expedition.gd','tools/verify.ps1','docs/游玩手册.html'):
                assert prefix+'/'+rel in names,rel
    os.replace(temp,destination)
    print(destination.name,'files',len(entries),'compressed',destination.stat().st_size,'unpacked',sum(entries.values()))

def manifest():
    rows=[]
    for f in [ZIP_GAME,ZIP_SOURCE,OUT/'Foldlight-gameplay.mp4',GAME/'Foldlight.exe',GAME/'Foldlight.pck']:
        if f.is_file():rows.append(f'{sha(f)}  {f.relative_to(OUT).as_posix()}')
    (OUT/'SHA256SUMS.txt').write_text('\n'.join(rows)+'\n',encoding='ascii')
    print('Checked',len(rows),'files in SHA256SUMS.txt')

if __name__=='__main__':
    if '--manifest' not in sys.argv:
        check_project()
        if '--source-only' not in sys.argv:make(ZIP_GAME,GAME,'Foldlight',win_files())
        if '--windows-only' not in sys.argv:make(ZIP_SOURCE,ROOT,'Foldlight-source',code_files())
    manifest()
