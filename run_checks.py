import csv, sqlite3, pathlib, collections
c=sqlite3.connect(':memory:')
c.execute('CREATE TABLE ledger(ledger_id TEXT PRIMARY KEY, created_date TEXT, expected_pence INTEGER, currency TEXT)')
c.execute('CREATE TABLE provider(ledger_id TEXT UNIQUE, provider_ref TEXT PRIMARY KEY, settlement_due TEXT, provider_status TEXT, expected_pence INTEGER, currency TEXT)')
c.execute('CREATE TABLE bank(bank_row_id TEXT PRIMARY KEY, provider_ref TEXT, booking_date TEXT, actual_pence INTEGER, currency TEXT)')
for table in ('ledger','provider','bank'):
 with open('data/'+table+'.csv') as f:
  rows=list(csv.DictReader(f))
  c.executemany('INSERT INTO '+table+' VALUES('+','.join('?'*len(rows[0]))+')',[tuple(int(v) if k.endswith('_pence') else v or None for k,v in r.items()) for r in rows])
for view,path in [('bank_agg','01_bank_aggregate.sql'),('expected','02_expected_reconcile.sql'),('comparison','03_bank_compare.sql')]:
 c.execute('CREATE VIEW '+view+' AS '+pathlib.Path('sql/'+path).read_text().strip().rstrip(';'))
print('Union rows',c.execute('select count(*) from comparison').fetchone()[0]); print('Expected rows and bank-only rows:',c.execute('select sum(provider_pence is not null),sum(provider_pence is null) from comparison').fetchone());print('Expected references absent from bank:',c.execute('select count(*) from comparison where provider_pence is not null and bank_count=0').fetchone()[0]);print('Known refs with nonzero amount differences:',c.execute('select count(*) from comparison where outstanding_pence<>0').fetchone()[0]);print('Bank rows accounted for:',c.execute('select sum(bank_count) from comparison').fetchone()[0]); print('Sample 3:',c.execute("select provider_ref,provider_pence,received_pence,outstanding_pence,bank_count,settlement_due from comparison where provider_ref in ('P00168','P00043','P00337')").fetchall())
