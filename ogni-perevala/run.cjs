process.chdir(__dirname)
for(const t of ['plan','content','routes','projection','caravan','save','combat','water','supplies','economy','test'])
 require('child_process').execFileSync(process.execPath,['tests/'+t+'.cjs','index.html'],{stdio:'inherit'})
