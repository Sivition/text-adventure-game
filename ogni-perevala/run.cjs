process.chdir(__dirname)
for(const t of ['routes','caravan','save','combat','water','supplies','economy','test'])
 require('child_process').execFileSync(process.execPath,['tests/'+t+'.cjs','index.html'],{stdio:'inherit'})
