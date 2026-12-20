/* Exercise the offline guide's filtering code against its compiled cards.
   No browser, UI automation, network or installed packages are used. */
import { readFileSync } from 'node:fs'
import { strict as assert } from 'node:assert'
import { runInNewContext } from 'node:vm'
const page=readFileSync(new URL('../docs/游玩手册.html', import.meta.url),'utf8')
const code=page.match(/<script>([\s\S]+?)<\/script>/)[1]
const data=JSON.parse(readFileSync(new URL('../work/catalog.json',import.meta.url),'utf8'))
const cards=[...page.matchAll(/<article class="card" data-group="([^"]+)">([\s\S]*?)<\/article>/g)].map(([,group,inside])=>({
  dataset:{group},textContent:inside.replace(/<[^>]+>/g,'').replaceAll('&nbsp;',' '),hidden:false
}))
function control() {
  return {value:'',addEventListener(k,fn){this[k]=fn},focus(){this.focused=true}}
}
const fields={query:control(),group:control(),reset:control(),results:control()}
const document={getElementById:k=>fields[k],querySelectorAll:k=>k==='#list article'?cards:[]}
runInNewContext(code,{document,window:{addEventListener(){}}},{timeout:500})
const shown=()=>cards.filter(card=>!card.hidden)
assert.equal(shown().length,data.recipes.length)
let n=0
for(const record of data.recipes){
  fields.query.value=record.title
  fields.query.input()
  assert.ok(shown().some(card=>card.textContent.includes(record.title)))
  n++
}
fields.query.value=''
for(const category of data.categories){
  fields.group.value=category
  fields.group.change()
  assert.equal(shown().length,data.recipes.filter(p=>p.group===category).length)
  n++
}
fields.group.value='牧场'
fields.query.value=' 木工台  牧铃 '
fields.query.input()
assert.equal(shown().length,1)
assert.match(shown()[0].textContent,/牧铃/)
fields.query.value='此物品在游戏中并不存在'
fields.query.input()
assert.match(fields.results.textContent,/没有符合条件/)
assert.equal(shown().length,0)
fields.reset.click()
assert.equal(shown().length,data.recipes.length)
assert.equal(fields.query.focused,true)
console.log('Manual lookup OK,',n,'individual names and categories plus multi-keyword, empty and reset checks')
