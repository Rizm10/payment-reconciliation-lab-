"""Independent fixtures: tests date boundaries, split/partial settlements and approved extensions."""
import sqlite3
from pathlib import Path

def check(cutoff, due, receipts, expected_class, late=0):
 c=sqlite3.connect(':memory:')
 c.execute('CREATE TABLE ledger(ledger_id TEXT PRIMARY KEY, created_date TEXT, expected_pence INTEGER, currency TEXT)')
 c.execute('CREATE TABLE provider(ledger_id TEXT UNIQUE, provider_ref TEXT PRIMARY KEY, settlement_due TEXT, provider_status TEXT, expected_pence INTEGER, currency TEXT)')
 c.execute('CREATE TABLE bank(bank_row_id TEXT PRIMARY KEY, provider_ref TEXT, booking_date TEXT, actual_pence INTEGER, currency TEXT)')
 c.execute("INSERT INTO ledger VALUES ('TEST','2026-12-01',10000,'GBP')")
 c.execute("INSERT INTO provider VALUES ('TEST','REF',?,'pending',10000,'GBP')",(due,))
 c.executemany("INSERT INTO bank VALUES (?,'REF',?,?,'GBP')",[(str(i),day,pence) for i,(day,pence) in enumerate(receipts)])
 for view,file in [('bank_agg','01_bank_aggregate.sql'),('expected','02_expected_reconcile.sql'),('comparison','03_bank_compare.sql'),('classified','04_classify.sql')]:
  sql=Path('sql/'+file).read_text().replace("'2026-12-10'",repr(cutoff)).strip().rstrip(';')
  c.execute('CREATE VIEW '+view+' AS '+sql)
 got=c.execute('SELECT classification, settled_late FROM classified').fetchone()
 assert got==(expected_class, late), (cutoff,due,receipts,got,expected_class,late)
 return got[0]

cases=[
 ('split payments fully settle','2026-12-10','2026-12-09',[('2026-12-08',6000),('2026-12-09',4000)],'matched',0),
 ('half unpaid but not due','2026-12-10','2026-12-11',[('2026-12-09',5000)],'partial_pending',0),
 ('half unpaid and overdue','2026-12-10','2026-12-09',[('2026-12-09',5000)],'underpaid',0),
 ('due today remains within deadline','2026-12-10','2026-12-10',[],'pending',0),
 ('paid after due date','2026-12-10','2026-12-08',[('2026-12-09',10000)],'matched',1),
 ('future receipt not visible at cutoff','2026-12-10','2026-12-11',[('2026-12-11',10000)],'pending',0),
 ('same receipt visible following day','2026-12-11','2026-12-11',[('2026-12-11',10000)],'matched',0),
 ('before approved extension: original due date crossed','2026-12-10','2026-12-09',[],'overdue_missing',0),
 ('after approved extension: revised due date not crossed','2026-12-10','2026-12-12',[],'pending',0),
 ('extension has expired','2026-12-13','2026-12-12',[],'overdue_missing',0),
]
for name,*args in cases:
 print('PASS:',name,'=>',check(*args))
print(f'{len(cases)}/{len(cases)} PASS')
