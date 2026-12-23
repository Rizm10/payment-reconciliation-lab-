# The validation oracle is separate from the SQL detection logic.
import csv, collections
from run_checks import c,pathlib
c.execute('CREATE VIEW classified AS '+pathlib.Path('sql/04_classify.sql').read_text().strip().rstrip(';'))
labels={'matched':'matched','pending':'pending_not_due','partial_pending':'pending_not_due','overdue_missing':'missing_overdue','possible_duplicate_or_overpayment':'duplicate','overpaid':'wrong_amount','underpaid':'wrong_amount','unmatched_bank_credit':'bank_only'}
with open('data/ground_truth.csv') as f:
 truth={r['provider_ref']:r for r in csv.DictReader(f)}
rows=list(c.execute('select provider_ref, classification, provider_pence, received_pence from classified'))
assert len(rows)==len({r[0] for r in rows})==len(truth)
assert set(truth)=={r[0] for r in rows}
cm=collections.Counter(); bad_amounts=[]
for ref, clas, expected, observed in rows:
 t=truth[ref]; actual=t['true_class']; pred=labels.get(clas,clas); cm[actual,pred]+=1
 if (expected or 0)!=int(t['expected_pence']) or observed!=int(t['observed_pence']): bad_amounts.append(ref)
classes=sorted({k for a,b in cm for k in (a,b)})
for k in classes:
 tp=cm[k,k]; pred=sum(n for (a,b),n in cm.items() if b==k); actual=sum(n for (a,b),n in cm.items() if a==k)
 print(k,'correct',tp,'actual',actual,'predicted',pred,'precision',tp/pred if pred else 0,'recall',tp/actual if actual else 0)
print('Accuracy',sum(n for (a,b),n in cm.items() if a==b), '/',len(rows));print('Amount check mismatches',len(bad_amounts));print('Confusion',dict(cm))

assert not bad_amounts, bad_amounts
assert all(a == b for a,b in cm), cm
