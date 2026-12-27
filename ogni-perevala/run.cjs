process.chdir(__dirname)
for(const t of ['caravan','save','water','supplies','economy','test'])
 require('child_process').execFileSync(process.execPath,['tests/'+t+'.cjs','index.html'],{stdio:'inherit'})
