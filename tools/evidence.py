"""Collect test evidence after a full verification, build and movie capture."""
import json, re
from pathlib import Path
from shutil import copyfile

ROOT=Path(__file__).resolve().parents[1]
WORK=ROOT/'work'
SOURCE=WORK/'verification'
OUT=ROOT/'docs/checks'
OUT.mkdir(parents=True,exist_ok=True)
def read(p):
    return p.read_text(encoding='utf-8-sig')
def save(name,text):
    (OUT/name).write_text(text.strip()+'\n',encoding='utf-8')
summary=json.loads(read(SOURCE/'summary.json'))
assert all(summary.get(k) for k in ['full_year','additional_seeds','additional_routes','graphics','compatibility','soak'])
tests={row['test']:row for row in summary['results']}
assert len(tests)==len(summary['results'])
assert len([test for test in tests if test.startswith('route-')])==23
assert len([test for test in tests if test.startswith('journeys-')])==8
assert min((SOURCE/'summary.json').stat().st_mtime-(SOURCE/(run+'.log')).stat().st_mtime for run in tests)>=0
for run,row in tests.items():
    log=read(SOURCE/(run+'.log'))
    assert row['result']=='PASS' and row['output'] in log,run
    assert not re.search(r'(?mi)^\s*(?:ERROR|WARNING|FATAL|SCRIPT ERROR):|CHECK FAILED|Assertion failed',log),run
bench=json.loads(read(WORK/'benchmark.json'))
scenes=[sample for sample in bench['samples'] if 'scene' in sample]
assert len(scenes)==11
soak=json.loads(read(WORK/'soak.json'))
assert len(soak['samples'])==24 and not soak['errors']
for name in ['soak.json','benchmark.json','film-timing.log']:
    copyfile(WORK/name,OUT/name)
for name,out in {'summary.json':'summary.json','year.log':'season-route.log','journeys.log':'letters.log','listen.log':'audio.log','ui_run.log':'input.log','tides_run.log':'islands.log','resolutions.log':'windows.log','ground_run.log':'ground.log'}.items():
    copyfile(SOURCE/name,OUT/out)
save('renderer.log','\n'.join(l for l in read(SOURCE/'benchmark.log').splitlines() if l))
trip_lines=[]
for run in tests:
    if run in ['journeys','expedition','year'] or run.startswith(('journeys-','route-')):
        lines=read(SOURCE/(run+'.log')).splitlines()
        trip_lines.append('\n'.join([run]+[l for l in lines if l.startswith(('JOURNEYS ','EXPEDITION ','TRAIL STATS ','Calendar stats ')) or ' won in ' in l]))
save('routes.log','\n\n'.join(trip_lines))
capture=read(WORK/'video-inspection.log')
assert 'Subtitle: mov_text' in capture and 'Chapter #0:23:' in capture
assert read(WORK/'film/checked.srt').count(' --> ')==20
for new_name in ('directions','directions_run'):
    assert new_name in tests
    copyfile(SOURCE/(new_name+'.log'),OUT/(new_name+'.log'))
movie_lines=[re.sub(r'\[Parsed_volumedetect[^\]]+\]\s*','',l.strip()) for l in capture.splitlines() if re.search(r'Duration:|frame=|volume:|Stream #0:[012]\[|Chapter #0:',l)]
save('movie.log','\n'.join(dict.fromkeys(movie_lines)))
copyfile(WORK/'film/checked.srt',OUT/'Foldlight-gameplay.zh.srt')
if (WORK/'packed-ui.log').is_file():
    assert 'INPUT CHECKS 22 failed false' in read(WORK/'packed-ui.log')
    assert 'DIRECTIONS UI 35 failed false' in read(WORK/'packed-directions.log')
    for f in ['packed-ui.log','packed-directions.log','shipping.log','shipping-gl.log']:
        copyfile(WORK/f,OUT/f)
if (WORK/'first-night.json').is_file() and (WORK/'longplay/century.log').is_file():
    openings=json.loads(read(WORK/'first-night.json'))
    assert openings['failed']==0 and openings['passes']==48
    assert 'LONG RUN day=101' in read(WORK/'longplay/century.log') and 'failed=false' in read(WORK/'longplay/century.log')
    copyfile(WORK/'first-night.json',OUT/'first-night.json')
    copyfile(WORK/'longplay/century.log',OUT/'century.log')
    if (WORK/'longplay/camp.log').is_file():
        assert 'FIELD HIT TEST 3/3' in read(WORK/'longplay/camp.log')
        copyfile(WORK/'longplay/camp.log',OUT/'camp.log')
        for camp_shot in ('late_camp.png','late_bag.png'):
            copyfile(WORK/camp_shot,OUT/camp_shot)
if (WORK/'paths-revised-3.log').exists() and (WORK/'paths-baseline-1.log').exists():
    runs=[]
    for phase in ('baseline','revised'):
        for n in range(1,4):
            result=read(WORK/f'paths-{phase}-{n}.log').strip().splitlines()[-1]
            assert 'checks=64 blocked=0' in result
            runs.append(f'{phase} {n}  {result}')
    save('navigation.log','\n'.join(runs))
print(len(tests),'test processes,',round(sum(row['seconds'] for row in tests.values()),2),'seconds')
print('Render averages',min(x['fps'] for x in scenes),max(x['fps'] for x in scenes),'max p95',max(x['p95_ms'] for x in scenes))
print('Stress',soak['frames'],soak['checks'],soak['seconds'])
for k in ['nodes','orphans','resources','static_mb','graphics_mb']:
    values=[r[k] for r in soak['samples']]
    print(k,values[0],values[-1],min(values),max(values))
