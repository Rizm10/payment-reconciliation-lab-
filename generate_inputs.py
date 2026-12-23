"""Deterministic synthetic payment data, not real client/company information."""
from datetime import date, timedelta
import csv, random
from pathlib import Path
ROOT=Path(__file__).parent
DATA=ROOT/'data'
DATA.mkdir(exist_ok=True)
rng=random.Random(20261223)
cutoff=date(2026,12,10)
ids=list(range(1,1001))
rng.shuffle(ids)
types={}
for name, n in [('missing_overdue',12),('duplicate',10),('wrong_amount',12),('pending_not_due',15)]:
    for i in ids[:n]: types[i]=name
    del ids[:n]
ledger=[];provider=[];bank=[];truth=[]
for i in range(1,1001):
    label=types.get(i,'matched')
    amount=rng.randint(500,175000)
    payment_id=f'L{i:05d}'; ref=f'P{i:05d}'
    created=cutoff-timedelta(days=rng.randint(4,16))
    due=created+timedelta(days=2)
    if label=='pending_not_due':
        created=cutoff-timedelta(days=1);due=cutoff+timedelta(days=1)
    ledger.append([payment_id,created.isoformat(),amount,'GBP'])
    status='pending' if label in ('pending_not_due','missing_overdue') else 'settled'
    provider.append([payment_id,ref,due.isoformat(),status,amount,'GBP'])
    observed=0
    if label not in ('pending_not_due','missing_overdue'):
        booked=due+timedelta(days=rng.randint(0,1))
        value=amount
        if label=='wrong_amount':
            value += rng.choice([-1,1])*rng.randint(1,min(3000,amount-1))
        bank.append([f'B{len(bank)+1:06d}',ref,booked.isoformat(),value,'GBP'])
        observed=value
        if label=='duplicate':
            bank.append([f'B{len(bank)+1:06d}',ref,booked.isoformat(),value,'GBP'])
            observed+=value
    truth.append([ref,label,amount,observed,observed-amount])
for i in range(1,7):
    ref=f'X{i:05d}';amount=rng.randint(1000,50000)
    bank.append([f'B{len(bank)+1:06d}',ref,(cutoff-timedelta(days=rng.randint(0,2))).isoformat(),amount,'GBP'])
    truth.append([ref,'bank_only',0,amount,amount])
rng.shuffle(bank)
for name, header, rows in [
 ('ledger.csv',['ledger_id','created_date','expected_pence','currency'],ledger),
 ('provider.csv',['ledger_id','provider_ref','settlement_due','provider_status','expected_pence','currency'],provider),
 ('bank.csv',['bank_row_id','provider_ref','booking_date','actual_pence','currency'],bank),
 ('ground_truth.csv',['provider_ref','true_class','expected_pence','observed_pence','signed_difference_pence'],truth),
]:
    assert len(rows)==len({tuple(r) for r in rows})
    with (DATA/name).open('w',newline='') as f:
        w=csv.writer(f);w.writerow(header);w.writerows(rows)
print('Synthetic inputs written:',len(ledger),'ledger,',len(provider),'provider,',len(bank),'bank rows,',len(truth),'QA labels.')
