"""Independently created data-integrity edge cases."""
import sqlite3
from pathlib import Path
c=sqlite3.connect(':memory:')
c.executescript('''CREATE TABLE ledger(ledger_id TEXT PRIMARY KEY, created_date TEXT, expected_pence INTEGER, currency TEXT);
CREATE TABLE provider(ledger_id TEXT UNIQUE, provider_ref TEXT PRIMARY KEY, settlement_due TEXT, provider_status TEXT, expected_pence INTEGER, currency TEXT);
CREATE TABLE bank(bank_row_id TEXT PRIMARY KEY, provider_ref TEXT, booking_date TEXT, actual_pence INTEGER, currency TEXT);''')
c.executemany("INSERT INTO ledger VALUES (?,'2026-12-01',10000,'GBP')", [('AMOUNT',),('CCY',),('LEDGER_ONLY',),('BANK_CCY',)])
c.executemany("INSERT INTO provider VALUES (?,?,'2026-12-05','settled',?,?)", [('AMOUNT','A',9500,'GBP'),('CCY','C',10000,'EUR'),('PROVIDER_ONLY','P',10000,'GBP'),('BANK_CCY','BC',10000,'GBP')])
c.executemany("INSERT INTO bank VALUES (?,?,'2026-12-05',?,?)", [('1','A',9500,'GBP'),('2','C',10000,'EUR'),('3','P',10000,'GBP'),('4','BC',10000,'EUR'),('5',None,2000,'GBP'),('6','',2000,'GBP'),('7','UNKNOWN',5000,'GBP')])
for view,file in [('bank_agg','01_bank_aggregate.sql'),('expected','02_expected_reconcile.sql'),('comparison','03_bank_compare.sql'),('classified','04_classify.sql')]:
 c.execute('CREATE VIEW '+view+' AS '+Path('sql/'+file).read_text().strip().rstrip(';'))
rows=c.execute('SELECT provider_ref,ledger_id,currency,source_bank_row_id,classification,bank_count FROM classified').fetchall()
expected={('A','AMOUNT','GBP',None):'upstream_exception',('C','CCY','EUR',None):'upstream_exception',('P','PROVIDER_ONLY','GBP',None):'upstream_exception',(None,'LEDGER_ONLY','GBP',None):'upstream_exception',('BC','BANK_CCY','GBP',None):'overdue_missing',('BC',None,'EUR',None):'bank_currency_mismatch',(None,None,'GBP','5'):'missing_bank_reference',(None,None,'GBP','6'):'missing_bank_reference',('UNKNOWN',None,'GBP',None):'unmatched_bank_credit'}
actual={r[:4]:r[4] for r in rows}; assert actual==expected,(actual,expected)
assert sum(r[-1] for r in rows)==7
for r in rows: print('PASS:',r[:5])
print('9/9 integrity edge classifications correct; 7/7 bank rows preserved')
